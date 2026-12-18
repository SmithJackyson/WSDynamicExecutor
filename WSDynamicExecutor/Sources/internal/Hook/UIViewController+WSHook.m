//
//  UIViewController+WSHook.m
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/11/17.
//

#import "UIViewController+WSHook.h"
#import "WSRuntimeUtils.h"
#import "../WSDynamicExecutorManager.h"

static NSMutableSet<NSString *> *addMethods = NULL;

@implementation UIViewController (WSHook)

+ (void)load {
  addMethods = [[NSMutableSet alloc] init];
  [self hookMethod:self selector:@selector(loadView)];
  [self hookMethod:self selector:@selector(viewDidLoad)];
  [self hookMethod:self selector:@selector(viewWillAppear:)];
  [self hookMethod:self selector:@selector(viewIsAppearing:)];
  [self hookMethod:self selector:@selector(viewDidAppear:)];
  [self hookMethod:self selector:@selector(viewWillDisappear:)];
  [self hookMethod:self selector:@selector(viewDidDisappear:)];
  [self hookMethod:self selector:NSSelectorFromString(@"dealloc")];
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

- (void)ws_loadView {
  NSString *selector = NSStringFromSelector(@selector(loadView));
  if (![addMethods containsObject:selector]) {
    [self ws_loadView];
  }
  [WSDynamicExecutorManager.shared runExecutorsInPeriod:WSExecutorLoadViewPeriod target:self];
}

- (void)ws_viewDidLoad {
  NSString *selector = NSStringFromSelector(@selector(viewDidLoad));
  if (![addMethods containsObject:selector]) {
    [self ws_viewDidLoad];
  }
  [WSDynamicExecutorManager.shared runExecutorsInPeriod:WSExecutorViewDidLoadPeriod target:self];
}

- (void)ws_viewWillAppear:(BOOL)animated {
  NSString *selector = NSStringFromSelector(@selector(viewWillAppear:));
  if (![addMethods containsObject:selector]) {
    [self ws_viewWillAppear:animated];
  }
  [WSDynamicExecutorManager.shared runExecutorsInPeriod:WSExecutorViewWillAppearPeriod target:self];
}

- (void)ws_viewIsAppearing:(BOOL)animated {
  NSString *selector = NSStringFromSelector(@selector(viewIsAppearing:));
  if (![addMethods containsObject:selector]) {
    [self ws_viewIsAppearing:animated];
  }
  [WSDynamicExecutorManager.shared runExecutorsInPeriod:WSExecutorViewIsAppearingPeriod target:self];
}

- (void)ws_viewDidAppear:(BOOL)animated {
  NSString *selector = NSStringFromSelector(@selector(viewDidAppear:));
  if (![addMethods containsObject:selector]) {
    [self ws_viewDidAppear:animated];
  }
  [WSDynamicExecutorManager.shared runExecutorsInPeriod:WSExecutorViewDidAppearPeriod target:self];
}

- (void)ws_viewWillDisappear:(BOOL)animated {
  NSString *selector = NSStringFromSelector(@selector(viewWillDisappear:));
  if (![addMethods containsObject:selector]) {
    [self ws_viewWillDisappear:animated];
  }
  [WSDynamicExecutorManager.shared runExecutorsInPeriod:WSExecutorViewWillDisappearPeriod target:self];
}

- (void)ws_viewDidDisappear:(BOOL)animated {
  NSString *selector = NSStringFromSelector(@selector(viewDidDisappear:));
  if (![addMethods containsObject:selector]) {
    [self ws_viewDidDisappear:animated];
  }
  [WSDynamicExecutorManager.shared runExecutorsInPeriod:WSExecutorViewDidDisappearPeriod target:self];
}

- (void)ws_dealloc {
  NSString *selector = @"dealloc";
  if (![addMethods containsObject:selector]) {
    [self ws_dealloc];
  }
  [WSDynamicExecutorManager.shared removeDispatchsWhenDealloc:(__bridge void *)self];
}

@end
