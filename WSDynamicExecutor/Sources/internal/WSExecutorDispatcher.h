//
//  WSExecutorDispatcher.h
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/12/3.
//

#import <Foundation/Foundation.h>
#import "WSDynamicExecutorConfig.h"
@import WSSwiftDynamicExecutor;

NS_ASSUME_NONNULL_BEGIN

@interface WSExecutorDispatcher : NSObject

@property (nonatomic,
           strong) NSMutableDictionary<NSNumber *, NSMutableArray<WSExecutorTask *> *> *groupTasks;
@property (nonatomic, strong) NSMutableDictionary<NSString *, WSExecutorTask *> *tasksMapTable;
@property (nonatomic, strong) WSDynamicExecutorConfig *config;

- (instancetype)initWithTasks:(NSMutableDictionary<NSString *, WSExecutorTask *> *)tasksMapTable
                   groupTasks:(NSMutableDictionary<NSNumber *, NSMutableArray<WSExecutorTask *> *> *)groupTasks;
- (void)sortExecutors;
- (void)runExecutorsInPeriod:(WSExecutorPeriod)period target:(nullable NSObject *)target;
- (void)removeDispatchsWhenDealloc:(void *)targetPointer;

@end

NS_ASSUME_NONNULL_END
