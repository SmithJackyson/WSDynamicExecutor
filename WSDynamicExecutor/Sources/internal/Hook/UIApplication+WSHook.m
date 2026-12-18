//
//  UIApplication+WSHook.m
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/11/16.
//

#import "UIApplication+WSHook.h"
#import "WSRuntimeUtils.h"
#import "WSAppDelegateHook.h"
#import <objc/runtime.h>

static NSMutableSet<NSString *> *hookedSet = NULL;

@implementation UIApplication (WSHook)

+ (void)load {
  hookedSet = [[NSMutableSet alloc] init];
  [WSRuntimeUtils hookMethod:self originalSEL:@selector(setDelegate:) implClass:self implSEL:@selector(ws_setDelegate:)];
}

- (void)ws_setDelegate:(id<UIApplicationDelegate>)delegate {
  [self ws_setDelegate:delegate];
  Class delegateClass = object_getClass(delegate);
  NSString *className = NSStringFromClass(delegateClass);
  if ([hookedSet containsObject:className]) { return; }
  
  [hookedSet addObject:className];
  [WSAppDelegateHook hookAppDelegateMethods:delegate];
}

@end
