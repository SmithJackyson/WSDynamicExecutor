//
//  WSExecutorMetricInfo.m
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/12/20.
//

#import "WSExecutorMetricInfo.h"
#import "WSExecutorMetricInfo+Extension.h"

NS_ASSUME_NONNULL_BEGIN

@implementation WSExecutorMetricInfo

- (nonnull id)copyWithZone:(nullable NSZone *)zone { 
  WSExecutorMetricInfo *metricInfo = [[WSExecutorMetricInfo alloc] init];
  metricInfo.task = self.task;
  metricInfo.startTime = self.startTime;
  metricInfo.endTime = self.endTime;
  metricInfo.dispatchCount = self.dispatchCount;
  metricInfo.pendingCount = self.pendingCount;
  metricInfo.scheduledCount = self.scheduledCount;
  metricInfo.runningCount = self.runningCount;
  metricInfo.retryingCount = self.retryingCount;
  metricInfo.succeedCount = self.succeedCount;
  metricInfo.failedCount = self.failedCount;
  metricInfo.skippedCount = self.skippedCount;
  metricInfo.canceledCount = self.canceledCount;
  metricInfo.completedCount = self.completedCount;
  metricInfo.totalSpendTime = self.totalSpendTime;
  return metricInfo;
}

@end

NS_ASSUME_NONNULL_END
