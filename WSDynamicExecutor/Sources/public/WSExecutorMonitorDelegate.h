//
//  WSExecutorMonitorDelegate.h
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/12/20.
//

#import <Foundation/Foundation.h>
#import "WSExecutorTraceEvent.h"
#import "WSExecutorMetricInfo.h"

NS_ASSUME_NONNULL_BEGIN

@protocol WSExecutorMonitorDelegate <NSObject>

@optional
- (void)wsExecutorDidUpdateTraceEvent:(WSExecutorTraceEvent *)event;
- (void)wsExecutorDidUpdateMetricInfo:(WSExecutorMetricInfo *)info;

@end

NS_ASSUME_NONNULL_END
