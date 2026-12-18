//
//  UIScene+WSHook.m
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/11/18.
//

#import "UIScene+WSHook.h"
#import "WSRuntimeUtils.h"
#import "../WSDynamicExecutorManager.h"
#import <objc/runtime.h>

static NSMutableSet<NSString *> *hookedSet = NULL;
static NSMutableSet<NSString *> *addMethods = NULL;

@implementation UIScene (WSHook)

+ (void)load {
  hookedSet = [[NSMutableSet alloc] init];
  addMethods = [[NSMutableSet alloc] init];
  [WSRuntimeUtils hookMethod:self originalSEL:@selector(initWithSession:connectionOptions:) implClass:self implSEL:@selector(ws_initWithSession:connectionOptions:)];
  [WSRuntimeUtils hookMethod:self originalSEL:@selector(setDelegate:) implClass:self implSEL:@selector(ws_setDelegate:)];
  [UIScene hookMethod:UIScene.class selector:NSSelectorFromString(@"dealloc")];
}

- (instancetype)ws_initWithSession:(UISceneSession *)session connectionOptions:(UISceneConnectionOptions *)connectionOptions {
  UIScene *scene = [self ws_initWithSession:session connectionOptions:connectionOptions];
  [self ws_installHook:scene.delegate];
  return scene;
}

- (void)ws_setDelegate:(nullable id<UISceneDelegate>)delegate {
  [self ws_setDelegate:delegate];
  [self ws_installHook:delegate];
}

- (void)ws_installHook:(nullable id<UISceneDelegate>)delegate {
  if (delegate == nil) { return; }
  Class delegateClass = object_getClass(delegate);
  NSString *className = NSStringFromClass(delegateClass);
  if ([hookedSet containsObject:className]) { return; }
  
  [hookedSet addObject:className];
  [UIScene hookMethod:delegateClass selector:@selector(scene:willConnectToSession:options:)];
  [UIScene hookMethod:delegateClass selector:@selector(sceneWillEnterForeground:)];
  [UIScene hookMethod:delegateClass selector:@selector(sceneDidBecomeActive:)];
  [UIScene hookMethod:delegateClass selector:@selector(sceneWillResignActive:)];
  [UIScene hookMethod:delegateClass selector:@selector(sceneDidEnterBackground:)];
  [UIScene hookMethod:delegateClass selector:@selector(sceneDidDisconnect:)];
}

+ (void)hookMethod:(Class)originalClass selector:(SEL)selector {
  NSString *string = NSStringFromSelector(selector);
  NSString *targetString = [@"ws_" stringByAppendingString:string];
  SEL targetSelector = NSSelectorFromString(targetString);
  
  if ([WSRuntimeUtils instanceMethod:originalClass selector:selector] == NULL) {
    BOOL success = [WSRuntimeUtils addMethod:originalClass selector:selector implClass:self implSEL:targetSelector];
    if (success) {
      [addMethods addObject:NSStringFromSelector(selector)];
    }
    return;
  }
  
  [WSRuntimeUtils hookMethod:originalClass originalSEL:selector implClass:self implSEL:targetSelector];
}

- (void)ws_scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
  NSString *selector = NSStringFromSelector(@selector(scene:willConnectToSession:options:));
  if (![addMethods containsObject:selector]) {
    [self ws_scene:scene willConnectToSession:session options:connectionOptions];
  }
  [WSDynamicExecutorManager.shared runExecutorsInPeriod:WSExecutorSceneWillConnectPeriod target:scene];
}

- (void)ws_sceneWillEnterForeground:(UIScene *)scene {
  NSString *selector = NSStringFromSelector(@selector(sceneWillEnterForeground:));
  if (![addMethods containsObject:selector]) {
    [self ws_sceneWillEnterForeground:scene];
  }
  [WSDynamicExecutorManager.shared runExecutorsInPeriod:WSExecutorSceneWillEnterForegroundPeriod target:scene];
}

- (void)ws_sceneDidBecomeActive:(UIScene *)scene {
  NSString *selector = NSStringFromSelector(@selector(sceneDidBecomeActive:));
  if (![addMethods containsObject:selector]) {
    [self ws_sceneDidBecomeActive:scene];
  }
  [WSDynamicExecutorManager.shared runExecutorsInPeriod:WSExecutorSceneDidBecomeActivePeriod target:scene];
}

- (void)ws_sceneWillResignActive:(UIScene *)scene {
  NSString *selector = NSStringFromSelector(@selector(sceneWillResignActive:));
  if (![addMethods containsObject:selector]) {
    [self ws_sceneWillResignActive:scene];
  }
  [WSDynamicExecutorManager.shared runExecutorsInPeriod:WSExecutorSceneWillResignActivePeriod target:scene];
}

- (void)ws_sceneDidEnterBackground:(UIScene *)scene {
  NSString *selector = NSStringFromSelector(@selector(sceneDidEnterBackground:));
  if (![addMethods containsObject:selector]) {
    [self ws_sceneDidEnterBackground:scene];
  }
  [WSDynamicExecutorManager.shared runExecutorsInPeriod:WSExecutorSceneDidEnterBackgroundPeriod target:scene];
}

- (void)ws_sceneDidDisconnect:(UIScene *)scene {
  NSString *selector = NSStringFromSelector(@selector(sceneDidDisconnect:));
  if (![addMethods containsObject:selector]) {
    [self ws_sceneDidDisconnect:scene];
  }
  [WSDynamicExecutorManager.shared runExecutorsInPeriod:WSExecutorSceneDidDisconnectPeriod target:scene];
}

- (void)ws_dealloc {
  NSString *selector = @"dealloc";
  if (![addMethods containsObject:selector]) {
    [self ws_dealloc];
  }
  [WSDynamicExecutorManager.shared removeDispatchsWhenDealloc:(__bridge void *)self];
}

@end
