//
//  WSExecutorMetricInfo.h
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/12/20.
//

#import <Foundation/Foundation.h>
#import "WSDynamicExecutorDefine.h"
@import WSExecutorCore;

NS_ASSUME_NONNULL_BEGIN

@interface WSExecutorMetricInfo : NSObject <NSCopying>

@property (nonatomic, assign, readonly) WSExecutorDescriptor task;
@property (nonatomic, strong, readonly) NSDate *startTime;
@property (nonatomic, strong, readonly) NSDate *endTime;

@property (nonatomic, assign, readonly) NSUInteger dispatchCount;
@property (nonatomic, assign, readonly) NSUInteger pendingCount;
@property (nonatomic, assign, readonly) NSUInteger scheduledCount;
@property (nonatomic, assign, readonly) NSUInteger runningCount;
@property (nonatomic, assign, readonly) NSUInteger retryingCount;
@property (nonatomic, assign, readonly) NSUInteger succeedCount;
@property (nonatomic, assign, readonly) NSUInteger failedCount;
@property (nonatomic, assign, readonly) NSUInteger skippedCount;
@property (nonatomic, assign, readonly) NSUInteger canceledCount;

// execute spend time and count
@property (nonatomic, assign, readonly) NSUInteger completedCount;
@property (nonatomic, assign, readonly) NSTimeInterval totalSpendTime;

@end

NS_ASSUME_NONNULL_END
