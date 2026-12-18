//
//  NSObject+WSHelper.m
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/12/4.
//

#import "NSObject+WSHelper.h"
#import <objc/runtime.h>

@implementation NSObject (WSHelper)

- (void)setWsDispatchedTasks:(NSMutableSet<NSString *> *)wsDispatchedTasks {
  objc_setAssociatedObject(self, @selector(wsDispatchedTasks), wsDispatchedTasks, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (NSMutableSet<NSString *> *)wsDispatchedTasks {
  NSMutableSet<NSString *> *dispatchedTasks = objc_getAssociatedObject(self, @selector(wsDispatchedTasks));
  if (dispatchedTasks == nil) {
    dispatchedTasks = [[NSMutableSet alloc] init];
    objc_setAssociatedObject(self, @selector(wsDispatchedTasks), dispatchedTasks, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  }
  return dispatchedTasks;
}

- (void)setWsTriggerIDs:(NSMutableDictionary<NSNumber *, NSNumber *> *)wsTriggerIDs {
  objc_setAssociatedObject(self, @selector(wsTriggerIDs), wsTriggerIDs, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (NSMutableDictionary<NSNumber *, NSNumber *> *)wsTriggerIDs {
  NSMutableDictionary<NSNumber *, NSNumber *> *triggerIDs = objc_getAssociatedObject(self, @selector(wsTriggerIDs));
  return triggerIDs;
}

@end
