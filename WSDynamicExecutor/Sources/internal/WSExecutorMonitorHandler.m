//
//  WSExecutorMonitorHandler.m
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/12/25.
//

#import "WSExecutorMonitorHandler.h"

NS_ASSUME_NONNULL_BEGIN

@interface WSExecutorMonitorHandler ()

@property (nonatomic, strong) NSMutableDictionary<NSString *, WSExecutorMetricInfo *> *metricMapTable;
@property (nonatomic, strong) NSMutableDictionary<NSString *, WSExecutorTraceEvent *> *eventMapTable;
@property (nonatomic, strong) dispatch_queue_t monitorQueue;
@property (nonatomic, strong) dispatch_semaphore_t semaphore;

@end

@implementation WSExecutorMonitorHandler

- (instancetype)init {
  self = [super init];
  if (self) {
    self.metricMapTable = [NSMutableDictionary dictionary];
    self.eventMapTable = [NSMutableDictionary dictionary];
    dispatch_queue_attr_t attr = dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_USER_INTERACTIVE, 0);
    self.monitorQueue = dispatch_queue_create("com.wsExecutorDispatcher.monitorQueue", attr);
    self.semaphore = dispatch_semaphore_create(1);
  }
  return self;
}

- (void)createWithDispatchInfo:(WSExecutorDispatchInfo *)info {
  NSDate *date = [NSDate date];
  WSExecutorMetricInfo *metricInfo = self.metricMapTable[info.task.name];
  if (metricInfo == NULL) {
    metricInfo = [[WSExecutorMetricInfo alloc] init];
    metricInfo.task = info.task.execDesc;
    metricInfo.startTime = date;
    self.metricMapTable[info.task.name] = metricInfo;
  }
  metricInfo.dispatchCount++;
  
  WSExecutorTraceEvent *event = [[WSExecutorTraceEvent alloc] init];
  event.task = info.task.execDesc;
  event.dispatchID = info.dispatchID;
  event.startTime = date;
  self.eventMapTable[info.dispatchID] = event;
}

- (void)updateWithDispatchInfo:(WSExecutorDispatchInfo *)info {
  NSDate *date = [NSDate date];
  dispatch_semaphore_wait(self.semaphore, DISPATCH_TIME_FOREVER);
  WSExecutorMetricInfo *metricInfo = self.metricMapTable[info.task.name];
  WSExecutorTraceEvent *event = self.eventMapTable[info.dispatchID];
  metricInfo.endTime = date;
  [self updateCountWithMetricInfo:metricInfo state:info.prevState increase:NO];
  [self updateCountWithMetricInfo:metricInfo state:info.state increase:YES];
  BOOL isCompleted = info.isCompleted;
  if (isCompleted) {
    metricInfo.completedCount++;
    if (info.prevState == WSDispatchStateRunning) {
      NSTimeInterval interval = [date timeIntervalSinceDate:event.startTime];
      metricInfo.totalSpendTime += interval;
    }
    if (info.task.dispatchOnce) {
      self.metricMapTable[info.task.name] = nil;
    }
  }
  
  event.prevState = info.prevState;
  event.state = info.state;
  event.reason = info.reason;
  event.retryCount = info.retryCount;
  event.dependDispatchID = info.dependDispatchID;
  event.error = info.error;
  if (info.state == WSDispatchStatePending) {
    event.spendTime = 0;
  } else {
    event.spendTime = [date timeIntervalSinceDate:event.startTime];
  }
  event.startTime = date;
  if (isCompleted) {
    self.eventMapTable[info.dispatchID] = nil;
  }
  
  metricInfo = [metricInfo copy];
  event = [event copy];
  dispatch_semaphore_signal(self.semaphore);
  
  dispatch_async(self.monitorQueue, ^{
    [self.monitorDelegate wsExecutorDidUpdateTraceEvent:event];
    if (isCompleted) {
      [self.monitorDelegate wsExecutorDidUpdateMetricInfo:metricInfo];
    }
  });
}

- (void)reportTimeoutEvent:(WSExecutorDispatchInfo *)info {
  NSDate *date = [NSDate date];
  dispatch_semaphore_wait(self.semaphore, DISPATCH_TIME_FOREVER);
  WSExecutorTraceEvent *event = self.eventMapTable[info.dispatchID];
  event = [event copy];
  BOOL isCompleted = info.isCompleted;
  event.prevState = info.prevState;
  event.state = info.state;
  event.reason = WSDispatchReasonTimeout;
  event.retryCount = info.retryCount;
  event.dependDispatchID = info.dependDispatchID;
  event.error = info.error;
  event.spendTime = [date timeIntervalSinceDate:event.startTime];
  dispatch_semaphore_signal(self.semaphore);
  
  if (event == NULL) { return; }
  dispatch_async(self.monitorQueue, ^{
    [self.monitorDelegate wsExecutorDidUpdateTraceEvent:event];
  });
}

- (void)updateCountWithMetricInfo:(WSExecutorMetricInfo *)metricInfo
                            state:(WSDispatchState)state
                         increase:(BOOL)increase {
  NSInteger count = increase ? 1 : -1;
  if (state == WSDispatchStatePending) {
    metricInfo.pendingCount += count;
  } else if (state == WSDispatchStateScheduled) {
    metricInfo.scheduledCount += count;
  } else if (state == WSDispatchStateRunning) {
    metricInfo.runningCount += count;
  } else if (state == WSDispatchStateRetrying) {
    metricInfo.retryingCount += count;
  } else if (state == WSDispatchStateSucceed) {
    metricInfo.succeedCount += count;
  } else if (state == WSDispatchStateFailed) {
    metricInfo.failedCount += count;
  } else if (state == WSDispatchStateSkipped) {
    metricInfo.skippedCount += count;
  } else if (state == WSDispatchStateCanceled) {
    metricInfo.canceledCount += count;
  }
}

@end

NS_ASSUME_NONNULL_END
