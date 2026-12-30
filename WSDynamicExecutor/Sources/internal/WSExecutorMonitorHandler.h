//
//  WSExecutorMonitorHandler.h
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/12/25.
//

#import <Foundation/Foundation.h>
#import "WSExecutorDispatchInfo.h"
#import "WSExecutorMetricInfo+Extension.h"
#import "WSExecutorTraceEvent+Extension.h"
#import "WSExecutorMonitorDelegate.h"

NS_ASSUME_NONNULL_BEGIN

@interface WSExecutorMonitorHandler : NSObject

@property (nonatomic, strong, nullable) id<WSExecutorMonitorDelegate> monitorDelegate;

- (void)createWithDispatchInfo:(WSExecutorDispatchInfo *)info;
- (void)updateWithDispatchInfo:(WSExecutorDispatchInfo *)info;
- (void)reportTimeoutEvent:(WSExecutorDispatchInfo *)info;

@end

NS_ASSUME_NONNULL_END
