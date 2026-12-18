//
//  WSExecutorValidator.h
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/12/1.
//

#import <Foundation/Foundation.h>
@import WSSwiftDynamicExecutor;

NS_ASSUME_NONNULL_BEGIN

@interface WSExecutorValidator : NSObject

@property (nonatomic,
           strong) NSMutableDictionary<NSNumber *, NSMutableArray<WSExecutorTask *> *> *groupTasks;
@property (nonatomic, strong) NSMutableDictionary<NSString *, WSExecutorTask *> *tasksMapTable;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSMutableArray<NSMutableArray<NSString *> *> *> *cycleDependencies;
@property (nonatomic, strong) NSMutableSet<NSString *> *cycleTaskSet;

- (instancetype)initWithTasks:(NSMutableDictionary<NSString *, WSExecutorTask *> *)tasksMapTable
                   groupTasks:(NSMutableDictionary<NSNumber *, NSMutableArray<WSExecutorTask *> *> *)groupTasks;
- (void)startValidate;

@end

NS_ASSUME_NONNULL_END
