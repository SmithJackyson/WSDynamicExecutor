//
//  WSExecutorMetricInfo+Extension.h
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/12/24.
//

#import "WSExecutorMetricInfo.h"

NS_ASSUME_NONNULL_BEGIN

@interface WSExecutorMetricInfo ()

@property (nonatomic, assign, readwrite) WSExecutorDescriptor task;
@property (nonatomic, strong, readwrite) NSDate *startTime;
@property (nonatomic, strong, readwrite) NSDate *endTime;

@property (nonatomic, assign, readwrite) NSUInteger dispatchCount;
@property (nonatomic, assign, readwrite) NSUInteger pendingCount;
@property (nonatomic, assign, readwrite) NSUInteger scheduledCount;
@property (nonatomic, assign, readwrite) NSUInteger runningCount;
@property (nonatomic, assign, readwrite) NSUInteger retryingCount;
@property (nonatomic, assign, readwrite) NSUInteger succeedCount;
@property (nonatomic, assign, readwrite) NSUInteger failedCount;
@property (nonatomic, assign, readwrite) NSUInteger skippedCount;
@property (nonatomic, assign, readwrite) NSUInteger canceledCount;

@property (nonatomic, assign, readwrite) NSUInteger completedCount;
@property (nonatomic, assign, readwrite) NSTimeInterval totalSpendTime;

@end

NS_ASSUME_NONNULL_END
