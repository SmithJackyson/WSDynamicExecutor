//
//  WSDynamicExecutorConfig.h
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/11/27.
//

#import <Foundation/Foundation.h>
#import "WSExecutorConditionDelegate.h"

NS_ASSUME_NONNULL_BEGIN

@interface WSDynamicExecutorConfig : NSObject

@property (nonatomic, strong, nullable) id<WSExecutorConditionDelegate> condDelegate;

@end

NS_ASSUME_NONNULL_END
