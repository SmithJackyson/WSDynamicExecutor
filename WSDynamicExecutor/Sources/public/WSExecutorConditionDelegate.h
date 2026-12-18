//
//  WSExecutorConditionDelegate.h
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/11/19.
//

#import <Foundation/Foundation.h>
@import WSExecutorCore;

NS_ASSUME_NONNULL_BEGIN

@protocol WSExecutorConditionDelegate <NSObject>

@optional
- (BOOL)wsFetchLoginCondition:(const WSExecutorDescriptor *)descriptor;
- (BOOL)wsFetchDebugOnlyCondition:(const WSExecutorDescriptor *)descriptor;
- (BOOL)wsFetchReleaseOnlyCondition:(const WSExecutorDescriptor *)descriptor;
- (BOOL)wsFetchNetworkAvailableCondition:(const WSExecutorDescriptor *)descriptor;
- (BOOL)wsFetchFeatureEnabledCondition:(const WSExecutorDescriptor *)descriptor
                               feature:(NSArray<NSString *> *)feature;
- (BOOL)wsFetchExperimentCondition:(const WSExecutorDescriptor *)descriptor
                        experiment:(NSArray<WSExperimentItem *> *)experiment;

@end

NS_ASSUME_NONNULL_END
