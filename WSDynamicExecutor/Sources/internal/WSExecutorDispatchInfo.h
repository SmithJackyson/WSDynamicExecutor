//
//  WSExecutorDispatchInfo.h
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/12/4.
//

#import <Foundation/Foundation.h>
#import "WSDynamicExecutorDefine.h"
@import WSSwiftDynamicExecutor;

NS_ASSUME_NONNULL_BEGIN

@interface WSExecutorDispatchInfo : NSObject

@property (nonatomic, strong) WSExecutorTask *task;
@property (nonatomic, weak, nullable) NSObject *target;
@property (nonatomic, assign) void *targetPointer;
@property (nonatomic, assign) NSUInteger triggerID;
@property (nonatomic, copy) NSString *dispatchID;
@property (nonatomic, assign) uint8_t retryCount;
@property (nonatomic, assign) WSDispatchState prevState;
@property (nonatomic, assign) WSDispatchState state;
@property (nonatomic, assign) WSDispatchReason reason;
@property (nonatomic, assign, readonly) BOOL isCompleted;
@property (nonatomic, copy, nullable) NSString *dependDispatchID;
@property (nonatomic, strong, nullable) NSError *error;

@end

NS_ASSUME_NONNULL_END
