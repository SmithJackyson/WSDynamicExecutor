//
//  WSExecutorTraceEvent.h
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/12/20.
//

#import <Foundation/Foundation.h>
#import "WSDynamicExecutorDefine.h"
@import WSExecutorCore;

NS_ASSUME_NONNULL_BEGIN

@interface WSExecutorTraceEvent : NSObject <NSCopying>

@property (nonatomic, assign, readonly) WSExecutorDescriptor task;
@property (nonatomic, copy, readonly) NSString *dispatchID;
@property (nonatomic, assign, readonly) WSDispatchState prevState;
@property (nonatomic, assign, readonly) WSDispatchState state;
@property (nonatomic, assign, readonly) WSDispatchReason reason;
@property (nonatomic, assign, readonly) NSUInteger retryCount;
@property (nonatomic, assign, readonly) NSTimeInterval spendTime; // spend time in previous state

@property (nonatomic, copy, readonly, nullable) NSString *dependDispatchID;
@property (nonatomic, strong, readonly, nullable) NSError *error;

@end

NS_ASSUME_NONNULL_END
