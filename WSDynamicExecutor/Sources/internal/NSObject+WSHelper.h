//
//  NSObject+WSHelper.h
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/12/4.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface NSObject (WSHelper)

@property (nonatomic, strong) NSMutableSet<NSString *> *wsDispatchedTasks;
@property (nonatomic, strong) NSMutableDictionary<NSNumber *, NSNumber *> *wsTriggerIDs;

@end

NS_ASSUME_NONNULL_END
