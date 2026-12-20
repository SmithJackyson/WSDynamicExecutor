//
//  WSExecutorDispatchInfo.h
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/12/4.
//

#import <Foundation/Foundation.h>
@import WSSwiftDynamicExecutor;

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(uint8_t, WSDispatchState) {
  WSDispatchStatePending,
  WSDispatchStateScheduled,
  WSDispatchStateRunning,
  WSDispatchStateSucceed,
  WSDispatchStateFailed,
  WSDispatchStateSkipped,
  WSDispatchStateCanceled
};

@interface WSExecutorDispatchInfo : NSObject

@property (nonatomic, strong) WSExecutorTask *task;
@property (nonatomic, weak, nullable) NSObject *target;
@property (nonatomic, assign) void *targetPointer;
@property (nonatomic, assign) NSUInteger triggerID;
@property (nonatomic, copy) NSString *dispatchID;
@property (nonatomic, assign) uint8_t retryCount;
@property (nonatomic, assign, readonly) NSTimeInterval retryTime;
@property (nonatomic, assign) WSDispatchState state;
@property (nonatomic, strong, nullable) NSError *error;

- (void)updateRetryTime;

@end

NS_ASSUME_NONNULL_END
