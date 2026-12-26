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

@end

@implementation WSExecutorMonitorHandler

- (instancetype)init {
  self = [super init];
  if (self) {
    self.metricMapTable = [NSMutableDictionary dictionary];
    self.eventMapTable = [NSMutableDictionary dictionary];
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
  dispatch_async(dispatch_get_main_queue(), ^{
    [self.monitorDelegate wsExecutorDidUpdateTraceEvent:event];
    if (isCompleted) {
      [self.monitorDelegate wsExecutorDidUpdateMetricInfo:metricInfo];
    }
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
