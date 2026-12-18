//
//  WSDynamicExecutorManager.h
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/11/14.
//

#import <Foundation/Foundation.h>
#import "WSExecutorConditionDelegate.h"
#import "WSDynamicExecutorConfig.h"
@import WSExecutorCore;

NS_ASSUME_NONNULL_BEGIN

@interface WSDynamicExecutorManager : NSObject

@property (nonatomic, strong) WSDynamicExecutorConfig *config;

+ (instancetype)shared;
- (void)validateExecutors;
- (void)runExecutorsInPeriod:(WSExecutorPeriod)period target:(nullable NSObject *)target;
- (void)removeDispatchsWhenDealloc:(void *)targetPointer;

@end

NS_ASSUME_NONNULL_END
