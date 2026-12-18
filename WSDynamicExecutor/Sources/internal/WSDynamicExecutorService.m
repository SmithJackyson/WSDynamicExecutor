//
//  WSDynamicExecutorService.m
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/11/19.
//

#import "WSDynamicExecutorService.h"
#import "WSDynamicExecutorManager.h"

NS_ASSUME_NONNULL_BEGIN

@implementation WSDynamicExecutorService

+ (void)initWithConfig:(WSDynamicExecutorConfig *)config {
  WSDynamicExecutorManager.shared.config = config;
}

+ (void)runLoadExecutors {
  [WSDynamicExecutorManager.shared runExecutorsInPeriod:WSExecutorLoadPeriod target:nil];
}

+ (void)runConstructorExecutors {
  [WSDynamicExecutorManager.shared runExecutorsInPeriod:WSExecutorConstructorPeriod target:nil];
}

@end

NS_ASSUME_NONNULL_END
