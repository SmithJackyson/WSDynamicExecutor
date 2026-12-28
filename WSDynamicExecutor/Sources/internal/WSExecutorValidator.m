//
//  WSExecutorValidator.m
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/12/1.
//

#import "WSExecutorValidator.h"
#import "WSDynamicExecutorInternal.h"
@import WSExecutorCore;

NS_ASSUME_NONNULL_BEGIN

@interface WSExecutorValidator ()

@property (nonatomic, strong) NSMutableSet<NSString *> *visitedSet;

@end

@implementation WSExecutorValidator

- (instancetype)initWithTasks:(NSMutableDictionary<NSString *, WSExecutorTask *> *)tasksMapTable
                   groupTasks:(NSMutableDictionary<NSNumber *, NSMutableArray<WSExecutorTask *> *> *)groupTasks {
  self = [super init];
  if (self) {
    self.tasksMapTable = [tasksMapTable mutableCopy];
    self.groupTasks = [groupTasks mutableCopy];
    self.cycleDependencies = [[NSMutableDictionary alloc] init];
    self.cycleTaskSet = [[NSMutableSet alloc] init];
    self.visitedSet = [[NSMutableSet alloc] init];
  }
  return self;
}

- (void)startValidate {
  [self.tasksMapTable enumerateKeysAndObjectsUsingBlock:^(NSString * _Nonnull taskName, WSExecutorTask * _Nonnull task, BOOL * _Nonnull stop) {
    if ([self.visitedSet containsObject:taskName]) { return; }
    
    NSMutableArray<NSString *> *path = [[NSMutableArray alloc] init];
    [self visitorTask:task path:path];
  }];
  
  [self removeCycleTasks];
}

- (void)visitorTask:(WSExecutorTask *)task
               path:(NSMutableArray<NSString *> *)path {
  [self validateTask:task];
  [self validateDependencies:task];
  
  NSInteger index = [path indexOfObject:task.name];
  if (index != NSNotFound) {
    NSMutableArray<NSString *> *newPath = [path mutableCopy];
    NSMutableArray<NSString *> *cyclePath = [[newPath subarrayWithRange:NSMakeRange(index, newPath.count - index)] mutableCopy];
    [newPath addObject:task.name];
    NSArray<NSString *> *sortedArray = [cyclePath sortedArrayUsingSelector:@selector(compare:)];
    NSString *cycleKey = [sortedArray componentsJoinedByString:@","];
    NSMutableArray<NSMutableArray<NSString *> *> *cycleArray = self.cycleDependencies[cycleKey];
    if (cycleArray == NULL) {
      cycleArray = [[NSMutableArray alloc] init];
      [cycleArray addObject:[sortedArray mutableCopy]];
      [self.cycleDependencies setObject:cycleArray forKey:cycleKey];
      [self.cycleTaskSet addObjectsFromArray:sortedArray];
    }
    if (index > 0) {
      [cycleArray removeObjectAtIndex:0];
      [cycleArray addObject:newPath];
      [self.cycleTaskSet addObjectsFromArray:newPath];
      
      NSMutableSet<NSString *> *subPathSet = [[NSMutableSet alloc] initWithArray:[path subarrayWithRange:NSMakeRange(1, index - 1)]];
      if (subPathSet.count > 0) {
        NSMutableIndexSet *indexSet = [NSMutableIndexSet indexSet];
        [cycleArray enumerateObjectsUsingBlock:^(NSMutableArray<NSString *> * _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
          NSString *name = obj[0];
          if ([subPathSet containsObject:name]) {
            [indexSet addIndex:idx];
          }
        }];
        [cycleArray removeObjectsAtIndexes:indexSet];
      }
    }
    return;
  }
  
  NSMutableArray<NSString *> *newPath = [path mutableCopy];
  [newPath addObject:task.name];
  
  for (WSExecutorTask *dependencyTask in task.dependencies) {
    [self visitorTask:dependencyTask path:newPath];
  }
  
  [self.visitedSet addObject:task.name];
}

- (void)removeCycleTasks {
  [self.tasksMapTable removeObjectsForKeys:self.cycleTaskSet.allObjects];
  
  NSMutableDictionary<NSNumber *, NSMutableArray<WSExecutorTask *> *> *groupTasks = self.groupTasks;
  NSArray<NSNumber *> *keys = groupTasks.allKeys;
  for (NSInteger i = 0; i < keys.count; i++) {
    NSNumber *key = keys[i];
    NSMutableArray<WSExecutorTask *> *tasks = groupTasks[key];
    NSMutableArray<WSExecutorTask *> *newTasks = [[NSMutableArray alloc] init];
    for (NSInteger j = 0; j < tasks.count; j++) {
      WSExecutorTask *task = tasks[j];
      if ([self.cycleTaskSet containsObject:task.name]) {
        continue;
      }
      [newTasks addObject:task];
    }
    self.groupTasks[key] = newTasks;
  }
}

- (void)validateTask:(WSExecutorTask *)task {
  WSExecutorCondition condition = task.execDesc.options.condition;
  if ((condition & WSExecutorConditionDebugOnly) && (condition & WSExecutorConditionReleaseOnly)) {
    NSString *reason = [NSString stringWithFormat:@"%@'s condition contains DebugOnly and ReleaseOnly, can't be satisfied at the same time", task.name];
    @throw [NSException exceptionWithName:kWSExceptionName reason:reason userInfo:nil];
    return;
  }
  if (((condition & WSExecutorConditionFeatureEnabled) && task.featureKey.count <= 0) || (!(condition & WSExecutorConditionFeatureEnabled) && task.featureKey.count > 0)) {
    NSString *reason = [NSString stringWithFormat:@"%@'s FeatureEnabled condition and featureKey option should be matched", task.name];
    @throw [NSException exceptionWithName:kWSExceptionName reason:reason userInfo:nil];
    return;
  }
  if (((condition & WSExecutorConditionExperiment) && task.experiment.count <= 0) || (!(condition & WSExecutorConditionExperiment) && task.experiment.count > 0)) {
    NSString *reason = [NSString stringWithFormat:@"%@'s Experiment condition and experiment option should be matched", task.name];
    @throw [NSException exceptionWithName:kWSExceptionName reason:reason userInfo:nil];
    return;
  }
  if (task.execDesc.options.delayTime > INT64_MAX || task.execDesc.options.timeout > INT64_MAX || task.execDesc.options.retryDelayTime > INT64_MAX) {
    NSString *reason = [NSString stringWithFormat:@"%@'s delayTime, timeout or retryDelayTime should be between 0 to INT64_MAX", task.name];
    @throw [NSException exceptionWithName:kWSExceptionName reason:reason userInfo:nil];
    return;
  }
}

- (void)validateDependencies:(WSExecutorTask *)task {
  WSExecutorPeriod period = task.execDesc.options.period;
  [task.dependencies enumerateObjectsUsingBlock:^(WSExecutorTask *dependencyTask, NSUInteger idx, BOOL * _Nonnull stop) {
    WSExecutorPeriod dependencyPeriod = dependencyTask.execDesc.options.period;
    if (period >= dependencyPeriod) {
      WSExecutorFlag flag = task.execDesc.options.flag & WSExecutorFlagInherit;
      if (dependencyTask.objDispatchOnce && (![task.targetClass isEqualToString:dependencyTask.targetClass] || flag != 0)) {
        NSString *reason = [NSString stringWithFormat:@"%@ depend on %@ which is dispatch one in every object, targetClass should be the same and not include inherit flag", task.name, dependencyTask.name];
        @throw [NSException exceptionWithName:kWSExceptionName reason:reason userInfo:nil];
        *stop = YES;
        return;
      }
      
      if (!dependencyTask.dispatchOnce && task.dispatchOnce) {
        NSString *reason = [NSString stringWithFormat:@"%@ is dispatch one task, can not depend on %@ which is not dispatch one task", task.name, dependencyTask.name];
        @throw [NSException exceptionWithName:kWSExceptionName reason:reason userInfo:nil];
        *stop = YES;
        return;
      }
      
      if (!dependencyTask.dispatchOnce && !task.dispatchOnce && (period != dependencyPeriod || ![task.targetClass isEqualToString:dependencyTask.targetClass] || flag != 0)) {
        NSString *reason = [NSString stringWithFormat:@"%@ and %@ boths not dispatch one task, not only period and targetClass should be the same, but also not include inherit flag", task.name, dependencyTask.name];
        @throw [NSException exceptionWithName:kWSExceptionName reason:reason userInfo:nil];
        *stop = YES;
        return;
      }
    } else {
      NSString *reason = [NSString stringWithFormat:@"%@'s period should later than %@'s period", task.name, dependencyTask.name];
      @throw [NSException exceptionWithName:kWSExceptionName reason:reason userInfo:nil];
      *stop = YES;
      return;
    }
  }];
}

@end

NS_ASSUME_NONNULL_END
