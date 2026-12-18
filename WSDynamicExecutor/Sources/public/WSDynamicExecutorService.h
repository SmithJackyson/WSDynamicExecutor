//
//  WSDynamicExecutorService.h
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/11/19.
//

#import <Foundation/Foundation.h>
#import "WSDynamicExecutorConfig.h"

NS_ASSUME_NONNULL_BEGIN

@interface WSDynamicExecutorService : NSObject

+ (void)initWithConfig:(WSDynamicExecutorConfig *)config;
+ (void)runLoadExecutors;
+ (void)runConstructorExecutors;

@end

NS_ASSUME_NONNULL_END
