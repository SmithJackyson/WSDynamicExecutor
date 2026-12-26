//
//  WSExecutorTraceEvent+Extension.h
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/12/21.
//

#import "WSExecutorTraceEvent.h"

NS_ASSUME_NONNULL_BEGIN

@interface WSExecutorTraceEvent ()

@property (nonatomic, assign, readwrite) WSExecutorDescriptor task;
@property (nonatomic, copy, readwrite) NSString *dispatchID;
@property (nonatomic, assign, readwrite) WSDispatchState prevState;
@property (nonatomic, assign, readwrite) WSDispatchState state;
@property (nonatomic, assign, readwrite) WSDispatchReason reason;
@property (nonatomic, assign, readwrite) NSUInteger retryCount;
@property (nonatomic, assign, readwrite) NSTimeInterval spendTime;

@property (nonatomic, copy, readwrite, nullable) NSString *dependDispatchID;
@property (nonatomic, strong, readwrite, nullable) NSError *error;

@property (nonatomic, strong) NSDate *startTime;

@end

NS_ASSUME_NONNULL_END
