//
//  WSExecutorTraceEvent.m
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/12/20.
//

#import "WSExecutorTraceEvent.h"
#import "WSExecutorTraceEvent+Extension.h"

NS_ASSUME_NONNULL_BEGIN

@implementation WSExecutorTraceEvent

- (nonnull id)copyWithZone:(nullable NSZone *)zone {
  WSExecutorTraceEvent *event = [[WSExecutorTraceEvent alloc] init];
  event.task = self.task;
  event.dispatchID = self.dispatchID;
  event.prevState = self.prevState;
  event.state = self.state;
  event.reason = self.reason;
  event.retryCount = self.retryCount;
  event.spendTime = self.spendTime;
  event.dependDispatchID = self.dependDispatchID;
  event.startTime = self.startTime;
  return event;
}

@end

NS_ASSUME_NONNULL_END
