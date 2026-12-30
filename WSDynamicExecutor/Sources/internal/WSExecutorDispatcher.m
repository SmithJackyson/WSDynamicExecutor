//
//  WSExecutorDispatcher.m
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/12/3.
//

#import "WSExecutorDispatcher.h"
#import "WSDynamicExecutorInternal.h"
#import "NSObject+WSHelper.h"
#import "WSExecutorDispatchInfo.h"
#import "WSDynamicExecutorDefine.h"
#import "WSExecutorMonitorHandler.h"
@import WSSwiftDynamicExecutor;

NS_ASSUME_NONNULL_BEGIN

@interface WSExecutorDispatcher ()

@property (nonatomic, strong) dispatch_semaphore_t semaphore;
@property (nonatomic, strong) dispatch_queue_t dispatchQueue;
@property (nonatomic, strong) dispatch_queue_t timeoutQueue;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSMutableArray<WSExecutorDispatchInfo *> *> *dispatchTasks;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSMutableArray<WSExecutorDispatchInfo *> *> *observeDispatchs;
@property (nonatomic, strong) WSExecutorMonitorHandler *monitor;

@end

@implementation WSExecutorDispatcher

- (instancetype)initWithTasks:(NSMutableDictionary<NSString *,WSExecutorTask *> *)tasksMapTable
                   groupTasks:(NSMutableDictionary<NSNumber *,NSMutableArray<WSExecutorTask *> *> *)groupTasks {
  self = [super init];
  if (self) {
    self.tasksMapTable = [tasksMapTable mutableCopy];
    self.groupTasks = [groupTasks mutableCopy];
    self.dispatchTasks = [NSMutableDictionary dictionary];
    self.observeDispatchs = [NSMutableDictionary dictionary];
    dispatch_queue_attr_t attr = dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_CONCURRENT, QOS_CLASS_USER_INTERACTIVE, 0);
    self.semaphore = dispatch_semaphore_create(1);
    self.dispatchQueue = dispatch_queue_create("com.wsExecutorDispatcher.queue", attr);
    self.timeoutQueue = dispatch_queue_create("com.wsExecutorDispatcher.timeoutQueue", attr);
    self.monitor = [[WSExecutorMonitorHandler alloc] init];
  }
  return self;
}

- (void)setConfig:(WSDynamicExecutorConfig *)config {
  _config = config;
  self.monitor.monitorDelegate = config.monitorDelegate;
}

- (BOOL)satisfyCondition:(WSExecutorTask *)task {
  WSExecutorCondition condition = task.execDesc.options.condition;
  BOOL satisfy = YES;
  if ((condition & WSExecutorConditionLogin) && [self.config.condDelegate respondsToSelector:@selector(wsFetchLoginCondition:)]) {
    satisfy &= [self.config.condDelegate wsFetchLoginCondition:task.execDesc];
  }
  if ((condition & WSExecutorConditionDebugOnly) && [self.config.condDelegate respondsToSelector:@selector(wsFetchDebugOnlyCondition:)]) {
    satisfy &= [self.config.condDelegate wsFetchDebugOnlyCondition:task.execDesc];
  }
  if ((condition & WSExecutorConditionReleaseOnly) && [self.config.condDelegate respondsToSelector:@selector(wsFetchReleaseOnlyCondition:)]) {
    satisfy &= [self.config.condDelegate wsFetchReleaseOnlyCondition:task.execDesc];
  }
  if ((condition & WSExecutorConditionNetworkAvailable) && [self.config.condDelegate respondsToSelector:@selector(wsFetchNetworkAvailableCondition:)]) {
    satisfy &= [self.config.condDelegate wsFetchNetworkAvailableCondition:task.execDesc];
  }
  if ((condition & WSExecutorConditionFeatureEnabled) && [self.config.condDelegate respondsToSelector:@selector(wsFetchFeatureEnabledCondition:feature:)]) {
    satisfy &= [self.config.condDelegate wsFetchFeatureEnabledCondition:task.execDesc feature:task.featureKey];
  }
  if ((condition & WSExecutorConditionExperiment) && [self.config.condDelegate respondsToSelector:@selector(wsFetchExperimentCondition:experiment:)]) {
    satisfy &= [self.config.condDelegate wsFetchExperimentCondition:task.execDesc experiment:task.experiment];
  }
  return satisfy;
}

- (void)handleThreadOfCompletedDispatch:(WSExecutorDispatchInfo *)dispatchInfo
                           block:(dispatch_block_t)block {
  WSExecutorTask *task = dispatchInfo.task;
  WSExecutorFlag flag = task.execDesc.options.flag;
  if (flag & WSExecutorFlagAsync) {
    dispatch_async(dispatch_get_main_queue(), ^{
      block();
    });
  } else {
    block();
  }
}

- (void)sortExecutors {
  [self.groupTasks enumerateKeysAndObjectsUsingBlock:^(NSNumber * _Nonnull key, NSMutableArray<WSExecutorTask *> * _Nonnull tasks, BOOL * _Nonnull stop) {
    [tasks sortWithOptions:NSSortStable usingComparator:^NSComparisonResult(WSExecutorTask *task1, WSExecutorTask *task2) {
      const WSExecutorDescriptor descriptor1 = task1.execDesc;
      const WSExecutorDescriptor descriptor2 = task2.execDesc;
      if (descriptor1.options.priority > descriptor2.options.priority) {
        return NSOrderedAscending;
      } else if (descriptor1.options.priority == descriptor2.options.priority) {
        return NSOrderedSame;
      } else {
        return NSOrderedDescending;
      }
    }];
  }];
}

- (void)removeDispatchsWhenDealloc:(void *)targetPointer {
  dispatch_async(dispatch_get_main_queue(), ^{
    NSString *address = [NSString stringWithFormat:@"%p", targetPointer];
    NSMutableArray<WSExecutorDispatchInfo *> *dispatchs = self.observeDispatchs[address];
    if (dispatchs.count <= 0) { return; }
    
    NSMutableArray<WSExecutorDispatchInfo *> *pendingDispatchs = [NSMutableArray array];
    NSMutableSet<NSString *> *taskNames = [NSMutableSet set];
    NSMutableSet<NSString *> *dispatchIDs = [NSMutableSet set];
    [dispatchs enumerateObjectsUsingBlock:^(WSExecutorDispatchInfo *info, NSUInteger idx, BOOL * _Nonnull stop) {
      if (info.isCompleted) {
        [taskNames addObject:info.task.name];
        [dispatchIDs addObject:info.dispatchID];
      } else if (info.state == WSDispatchStatePending) {
        [pendingDispatchs addObject:info];
      }
    }];
    
    [pendingDispatchs enumerateObjectsUsingBlock:^(WSExecutorDispatchInfo *info, NSUInteger idx, BOOL * _Nonnull stop) {
      [self handleCanceledDispatch:info];
    }];
    
    [taskNames.allObjects enumerateObjectsUsingBlock:^(NSString *name, NSUInteger idx, BOOL * _Nonnull stop) {
      NSMutableIndexSet *indexs = [NSMutableIndexSet indexSet];
      NSMutableArray<WSExecutorDispatchInfo *> *dispatchInfos = self.dispatchTasks[name];
      [dispatchInfos enumerateObjectsUsingBlock:^(WSExecutorDispatchInfo *info, NSUInteger idx, BOOL * _Nonnull stop) {
        if ([dispatchIDs containsObject:info.dispatchID]) {
          [indexs addIndex:idx];
        }
      }];
      [dispatchInfos removeObjectsAtIndexes:indexs];
    }];
    self.observeDispatchs[address] = nil;
  });
}

- (void)runExecutorsInPeriod:(WSExecutorPeriod)period target:(nullable NSObject *)target {
  assert(NSThread.isMainThread);
  if (period > WSExecutorConstructorPeriod && target == nil) {
    NSCAssert(false, @"target should not be nil if period is later than WSExecutorConstructorPeriod");
    return;
  }
  
  NSUInteger triggerID = [target.wsTriggerIDs[@(period)] unsignedIntegerValue];
  triggerID++;
  target.wsTriggerIDs[@(period)] = @(triggerID);
  NSMutableArray<WSExecutorTask *> *tasks = [self.groupTasks objectForKey:[NSNumber numberWithUnsignedChar:period]];
  [tasks enumerateObjectsUsingBlock:^(WSExecutorTask *task, NSUInteger idx, BOOL * _Nonnull stop) {
    const WSExecutorDescriptor descriptor = task.execDesc;
    WSExecutorFlag flag = descriptor.options.flag;
    
    if (descriptor.options.period > WSExecutorWillTerminatePeriod) {
      BOOL isTarget = NO;
      if (target != nil && task.targetClassType != nil) {
        Class objectClass = target.class;
        Class targetClass = task.targetClassType;
        if (flag & WSExecutorFlagInherit) {
          isTarget = [target isKindOfClass:targetClass];
        } else {
          isTarget = (objectClass == targetClass);
        }
      } else {
        isTarget = YES;
      }
      if (isTarget) {
        [self dispatchExecutor:task target:target triggerID:triggerID];
      }
    } else {
      [self dispatchExecutor:task target:target triggerID:triggerID];
    }
  }];
}

- (void)dispatchExecutor:(WSExecutorTask *)task
                  target:(nullable NSObject *)target
               triggerID:(NSUInteger)triggerID {
  assert(NSThread.isMainThread);
  WSExecutorFlag flag = task.execDesc.options.flag;
  NSString *dispatchID = [task dispatchID:(__bridge void *)target triggerID:triggerID];
  if (task.dispatchOnce || (flag & WSExecutorFlagOnce)) {
    if ([target.wsDispatchedTasks containsObject:dispatchID]) { return; }
    [target.wsDispatchedTasks addObject:dispatchID];
  }
  
  WSExecutorDispatchInfo *dispatchInfo = [[WSExecutorDispatchInfo alloc] init];
  dispatchInfo.task = task;
  dispatchInfo.target = target;
  dispatchInfo.targetPointer = (__bridge void *)target;
  dispatchInfo.triggerID = triggerID;
  dispatchInfo.dispatchID = dispatchID;
  
  WSExecutorPeriod period = task.execDesc.options.period;
  if (period >= WSExecutorSceneWillConnectPeriod) {
    NSString *address = [NSString stringWithFormat:@"%p", target];
    NSMutableArray<WSExecutorDispatchInfo *> *dispatchs = self.observeDispatchs[address];
    if (dispatchs == nil) {
      dispatchs = [NSMutableArray array];
      self.observeDispatchs[address] = dispatchs;
    }
    [dispatchs addObject:dispatchInfo];
  }
  
  NSMutableArray<WSExecutorDispatchInfo *> *dispatchInfos = self.dispatchTasks[task.name];
  if (dispatchInfos == nil) {
    dispatchInfos = [[NSMutableArray alloc] init];
    self.dispatchTasks[task.name] = dispatchInfos;
  }
  [dispatchInfos addObject:dispatchInfo];
  [self.monitor createWithDispatchInfo:dispatchInfo];
  [self handlePendingDispatch:dispatchInfo reCheck:NO];
}

- (void)handlePendingDispatch:(WSExecutorDispatchInfo *)dispatchInfo
                      reCheck:(BOOL)reCheck {
  assert(NSThread.isMainThread);
  dispatchInfo.state = WSDispatchStatePending;
  if (!reCheck) {
    [self.monitor updateWithDispatchInfo:dispatchInfo];
  }
  WSExecutorTask *task = dispatchInfo.task;
  if (task.dependencies.count > 0) {
    __block WSDispatchState state = WSDispatchStateScheduled;
    for (WSExecutorTask *dependencyTask in task.dependencies) {
      NSMutableArray<WSExecutorDispatchInfo *> *dispatchInfos = self.dispatchTasks[dependencyTask.name];
      if (dispatchInfos.count <= 0) {
        state = WSDispatchStatePending;
        break;
      }
      
      NSString *dispatchID = [dependencyTask dispatchID:dispatchInfo.targetPointer triggerID:dispatchInfo.triggerID];
      __block BOOL hasDispatch = NO;
      [dispatchInfos enumerateObjectsUsingBlock:^(WSExecutorDispatchInfo *info, NSUInteger idx, BOOL * _Nonnull stop) {
        if (![info.dispatchID isEqualToString:dispatchID]) { return; }
        hasDispatch = YES;
        
        if (!info.isCompleted) {
          state = WSDispatchStatePending;
          *stop = YES;
          return;
        }
        if (info.state == WSDispatchStateFailed || info.state == WSDispatchStateSkipped) {
          state = WSDispatchStateSkipped;
          dispatchInfo.reason = (info.state == WSDispatchStateFailed) ? WSDispatchReasonDependencyFailed : WSDispatchReasonDependencySkipped;
          dispatchInfo.dependDispatchID = info.dispatchID;
          *stop = YES;
          return;
        }
        if (info.state == WSDispatchStateCanceled) {
          state = WSDispatchStateCanceled;
          dispatchInfo.reason = WSDispatchReasonDependencyCanceled;
          dispatchInfo.dependDispatchID = info.dispatchID;
          *stop = YES;
          return;
        }
      }];
      
      if (!hasDispatch) {
        state = WSDispatchStatePending;
        break;
      }
      if (state != WSDispatchStateScheduled) {
        break;
      }
    }
    if (state == WSDispatchStateScheduled) {
      [self handleScheduledDispatch:dispatchInfo];
    } else if (state == WSDispatchStateSkipped) {
      [self handleSkippedDispatch:dispatchInfo];
    } else if (state == WSDispatchStateCanceled) {
      [self handleCanceledDispatch:dispatchInfo];
    }
  } else {
    [self handleScheduledDispatch:dispatchInfo];
  }
}

- (void)handleScheduledDispatch:(WSExecutorDispatchInfo *)dispatchInfo {
  assert(NSThread.isMainThread);
  dispatchInfo.state = WSDispatchStateScheduled;
  [self.monitor updateWithDispatchInfo:dispatchInfo];
  WSExecutorTask *task = dispatchInfo.task;
  WSExecutorFlag flag = task.execDesc.options.flag;
  if (flag & WSExecutorFlagAsync) {
    WSWeakify(self)
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, task.execDesc.options.delayTime), self.dispatchQueue, ^{
      WSStrongify(self)
      [strong_self handleRunningDispatch:dispatchInfo];
    });
  } else {
    [self handleRunningDispatch:dispatchInfo];
  }
}

- (void)handleRunningDispatch:(WSExecutorDispatchInfo *)dispatchInfo {
  WSExecutorTask *task = dispatchInfo.task;
  NSObject *target = dispatchInfo.target;
  if (task.execDesc.options.disable) {
    dispatchInfo.reason = WSDispatchReasonDisable;
    [self handleThreadOfCompletedDispatch:dispatchInfo block:^{
      [self handleSkippedDispatch:dispatchInfo];
    }];
    return;
  }
  if ((task.objDispatchOnce || !task.dispatchOnce) && target == nil) {
    dispatchInfo.reason = WSDispatchReasonTargetReleased;
    [self handleThreadOfCompletedDispatch:dispatchInfo block:^{
      [self handleCanceledDispatch:dispatchInfo];
    }];
    return;
  }
  if (![self satisfyCondition:task]) {
    dispatchInfo.reason = WSDispatchReasonConditionUnsatisfied;
    [self handleThreadOfCompletedDispatch:dispatchInfo block:^{
      [self handleSkippedDispatch:dispatchInfo];
    }];
    return;
  }
  
  dispatchInfo.state = WSDispatchStateRunning;
  [self.monitor updateWithDispatchInfo:dispatchInfo];
  
  WSWeakify(self)
  WSWeakify(dispatchInfo)
  WSCompletion completion = ^(bool success, NSError * _Nullable error) {
    WSStrongify(self)
    WSStrongify(dispatchInfo)
    if (success) {
      [strong_self handleSucceedDispatch:strong_dispatchInfo];
    } else {
      if (strong_dispatchInfo.retryCount < strong_dispatchInfo.task.execDesc.options.retryCount) {
        [strong_self handleRetryDispatch:strong_dispatchInfo];
      } else {
        strong_dispatchInfo.error = error;
        [strong_self handleFailedDispatch:strong_dispatchInfo];
      }
    }
  };
  
  __block BOOL completed = NO;
  WSExecutorContext *context = [[WSExecutorContext alloc] init];
  context.target = target;
  context.completion = ^(bool success, NSError * _Nullable error) {
    WSStrongify(self)
    WSStrongify(dispatchInfo)
    dispatch_semaphore_wait(strong_self.semaphore, DISPATCH_TIME_FOREVER);
    if (completed) {
      dispatch_semaphore_signal(strong_self.semaphore);
      return;
    }
    completed = YES;
    dispatch_semaphore_signal(strong_self.semaphore);
    [strong_self handleThreadOfCompletedDispatch:strong_dispatchInfo block:^{
      completion(success, error);
    }];
  };
  if (task.execDesc.options.timeout > 0) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, task.execDesc.options.timeout), self.timeoutQueue, ^{
      WSStrongify(self)
      WSStrongify(dispatchInfo)
      BOOL timeout = NO;
      dispatch_semaphore_wait(strong_self.semaphore, DISPATCH_TIME_FOREVER);
      if (completed == NO) {
        timeout = YES;
      }
      dispatch_semaphore_signal(strong_self.semaphore);
      if (timeout) {
        [strong_self.monitor reportTimeoutEvent:strong_dispatchInfo];
      }
    });
  }
  task.execDesc.executor(context);
}

- (void)handleRetryDispatch:(WSExecutorDispatchInfo *)dispatchInfo {
  assert(NSThread.isMainThread);
  
  dispatchInfo.retryCount++;
  dispatchInfo.state = WSDispatchStateRetrying;
  [self.monitor updateWithDispatchInfo:dispatchInfo];
  
  WSExecutorTask *task = dispatchInfo.task;
  WSExecutorFlag flag = task.execDesc.options.flag;
  WSWeakify(self)
  if (flag & WSExecutorFlagAsync) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, task.execDesc.options.retryDelayTime), self.dispatchQueue, ^{
      WSStrongify(self)
      [strong_self handleRunningDispatch:dispatchInfo];
    });
  } else {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, task.execDesc.options.retryDelayTime), dispatch_get_main_queue(), ^{
      WSStrongify(self)
      [strong_self handleRunningDispatch:dispatchInfo];
    });
  }
}

- (void)handleSucceedDispatch:(WSExecutorDispatchInfo *)dispatchInfo {
  assert(NSThread.isMainThread);
  dispatchInfo.state = WSDispatchStateSucceed;
  [self.monitor updateWithDispatchInfo:dispatchInfo];
  [self handlePendingDispatchOfDependents:dispatchInfo];
  [self removeUselessDependencyDispatchs:dispatchInfo];
  [self removeUselessDispatch:dispatchInfo];
}

- (void)handleFailedDispatch:(WSExecutorDispatchInfo *)dispatchInfo {
  assert(NSThread.isMainThread);
  dispatchInfo.state = WSDispatchStateFailed;
  [self.monitor updateWithDispatchInfo:dispatchInfo];
  [self handlePendingDispatchOfDependents:dispatchInfo];
  [self removeUselessDependencyDispatchs:dispatchInfo];
  [self removeUselessDispatch:dispatchInfo];
}

- (void)handleSkippedDispatch:(WSExecutorDispatchInfo *)dispatchInfo {
  assert(NSThread.isMainThread);
  dispatchInfo.state = WSDispatchStateSkipped;
  [self.monitor updateWithDispatchInfo:dispatchInfo];
  [self handlePendingDispatchOfDependents:dispatchInfo];
  [self removeUselessDependencyDispatchs:dispatchInfo];
  [self removeUselessDispatch:dispatchInfo];
}

- (void)handleCanceledDispatch:(WSExecutorDispatchInfo *)dispatchInfo {
  assert(NSThread.isMainThread);
  dispatchInfo.state = WSDispatchStateCanceled;
  [self.monitor updateWithDispatchInfo:dispatchInfo];
  [self handlePendingDispatchOfDependents:dispatchInfo];
  [self removeUselessDependencyDispatchs:dispatchInfo];
  [self removeUselessDispatch:dispatchInfo];
}

- (void)handlePendingDispatchOfDependents:(WSExecutorDispatchInfo *)dispatchInfo {
  assert(NSThread.isMainThread);
  
  NSMutableArray<WSExecutorDispatchInfo *> *pendingDispatchs = [NSMutableArray array];
  WSExecutorTask *task = dispatchInfo.task;
  for (WSExecutorTask *dependentTask in task.dependents) {
    NSString *dispatchID = [dependentTask dispatchID:dispatchInfo.targetPointer triggerID:dispatchInfo.triggerID];
    NSMutableArray<WSExecutorDispatchInfo *> *dispatchInfos = self.dispatchTasks[dependentTask.name];
    [dispatchInfos enumerateObjectsUsingBlock:^(WSExecutorDispatchInfo *info, NSUInteger idx, BOOL * _Nonnull stop) {
      if (task.objDispatchOnce && info.targetPointer != dispatchInfo.targetPointer) {
        return;
      }
      if (!task.dispatchOnce && ![info.dispatchID isEqualToString:dispatchID]) {
        return;
      }
      if (info.state != WSDispatchStatePending) { return; }
      [pendingDispatchs addObject:info];
    }];
  }
  
  [pendingDispatchs enumerateObjectsUsingBlock:^(WSExecutorDispatchInfo *info, NSUInteger idx, BOOL * _Nonnull stop) {
    [self handlePendingDispatch:info reCheck:YES];
  }];
}

- (void)removeUselessDependencyDispatchs:(WSExecutorDispatchInfo *)dispatchInfo {
  assert(NSThread.isMainThread);
  
  // A dispatch taskA may not remove immediately when succeed,
  // because dependent dispatch taskB may still be running.
  // so when taskB end, it should check taskA if it can remove.
  WSExecutorTask *task = dispatchInfo.task;
  if (task.dependencies.count <= 0) { return; }
  
  NSMutableArray<WSExecutorDispatchInfo *> *completeDispatchs = [NSMutableArray array];
  [task.dependencies enumerateObjectsUsingBlock:^(WSExecutorTask *dependencyTask, NSUInteger idx, BOOL * _Nonnull stop) {
    NSString *dispatchID = [dependencyTask dispatchID:dispatchInfo.targetPointer triggerID:dispatchInfo.triggerID];
    NSMutableArray<WSExecutorDispatchInfo *> *dispatchInfos = self.dispatchTasks[dependencyTask.name];
    [dispatchInfos enumerateObjectsUsingBlock:^(WSExecutorDispatchInfo *info, NSUInteger idx, BOOL * _Nonnull stop) {
      if ([info.dispatchID isEqualToString:dispatchID]) { return; }
      if (info.state == WSDispatchStateSucceed) {
        [completeDispatchs addObject:info];
      }
    }];
  }];
  
  [completeDispatchs enumerateObjectsUsingBlock:^(WSExecutorDispatchInfo *info, NSUInteger idx, BOOL * _Nonnull stop) {
    [self removeUselessDispatch:info];
  }];
}

- (void)removeUselessDispatch:(WSExecutorDispatchInfo *)dispatchInfo {
  assert(NSThread.isMainThread);
  
  // A dispatch can be remove when all dependent dispatch are complete.
  WSExecutorTask *task = dispatchInfo.task;
  if (task.dispatchOnce && !task.objDispatchOnce) {
    if (task.dependents.count <= 0) {
      self.dispatchTasks[task.name] = nil;
    }
    return;
  }
  
  __block NSUInteger index = NSNotFound;
  NSMutableArray<WSExecutorDispatchInfo *> *dispatchInfos = self.dispatchTasks[task.name];
  [dispatchInfos enumerateObjectsUsingBlock:^(WSExecutorDispatchInfo *info, NSUInteger idx, BOOL * _Nonnull stop) {
    if ([info.dispatchID isEqualToString:dispatchInfo.dispatchID]) {
      index = idx;
      *stop = YES;
    }
  }];
  if (index == NSNotFound) { return; }
  
  if (task.dependents.count <= 0) {
    [dispatchInfos removeObjectAtIndex:index];
    return;
  }
  
  if (task.objDispatchOnce) {
    if (dispatchInfo.target == nil) {
      [dispatchInfos removeObjectAtIndex:index];
    }
    return;
  }
  
  __block BOOL completed = YES;
  [task.dependents enumerateObjectsUsingBlock:^(WSExecutorTask *dependentTask, NSUInteger idx, BOOL * _Nonnull stop) {
    NSMutableArray<WSExecutorDispatchInfo *> *dispatchInfos = self.dispatchTasks[dependentTask.name];
    [dispatchInfos enumerateObjectsUsingBlock:^(WSExecutorDispatchInfo *info, NSUInteger idx, BOOL * _Nonnull stop) {
      NSString *dispatchID = [info.task dispatchID:dispatchInfo.targetPointer triggerID:dispatchInfo.triggerID];
      if ([info.dispatchID isEqualToString:dispatchID] && !info.isCompleted) {
        completed = NO;
        *stop = YES;
        return;
      }
    }];
  }];
  
  if (completed) {
    [dispatchInfos removeObjectAtIndex:index];
  }
}

@end

NS_ASSUME_NONNULL_END
