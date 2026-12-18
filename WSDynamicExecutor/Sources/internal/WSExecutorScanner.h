//
//  WSExecutorScanner.h
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/11/23.
//

#import <Foundation/Foundation.h>
@import WSSwiftDynamicExecutor;

NS_ASSUME_NONNULL_BEGIN

@interface WSExecutorScanner : NSObject

@property (nonatomic,
           strong) NSMutableDictionary<NSNumber *, NSMutableArray<WSExecutorTask *> *> *groupTasks;
@property (nonatomic, strong) NSMutableDictionary<NSString *, WSExecutorTask *> *tasksMapTable;

- (void)loadExecutors;

@end

NS_ASSUME_NONNULL_END
