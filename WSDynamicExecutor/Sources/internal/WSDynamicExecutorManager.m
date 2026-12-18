//
//  WSDynamicExecutorManager.m
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/11/14.
//

#import "WSDynamicExecutorManager.h"
#import "WSExecutorScanner.h"
#import "WSExecutorValidator.h"
#import "WSExecutorDispatcher.h"
#import <objc/runtime.h>
@import WSSwiftDynamicExecutor;

NS_ASSUME_NONNULL_BEGIN

@interface WSDynamicExecutorManager ()

@property (nonatomic, strong) WSExecutorScanner *scanner;
@property (nonatomic, strong) WSExecutorValidator *validator;
@property (nonatomic, strong) WSExecutorDispatcher *dispatcher;
@property (nonatomic, assign) BOOL hasRunLoad;
@property (nonatomic, assign) BOOL hasRunConstructor;

@end

@implementation WSDynamicExecutorManager

+ (void)load {
  [WSDynamicExecutorManager.shared loadExecutors];
  [WSDynamicExecutorManager.shared validateExecutors];
  [WSDynamicExecutorManager.shared sortExecutors];
}

+ (instancetype)shared {
  static dispatch_once_t onceToken;
  static WSDynamicExecutorManager *manager = NULL;
  dispatch_once(&onceToken, ^{
    manager = [[WSDynamicExecutorManager alloc] init];
  });
  return manager;
}

- (void)loadExecutors {
  self.scanner = [[WSExecutorScanner alloc] init];
  [self.scanner loadExecutors];
}

- (void)validateExecutors {
  self.validator = [[WSExecutorValidator alloc] initWithTasks:self.scanner.tasksMapTable
                                                   groupTasks:self.scanner.groupTasks];
  [self.validator startValidate];
}

- (void)sortExecutors {
  self.dispatcher = [[WSExecutorDispatcher alloc] initWithTasks:self.validator.tasksMapTable
                                                     groupTasks:self.validator.groupTasks];
  [self.dispatcher sortExecutors];
}

#pragma mark - Setter

- (void)setConfig:(WSDynamicExecutorConfig *)config {
  _config = config;
  self.dispatcher.config = config;
}

#pragma mark - public methods

- (void)runExecutorsInPeriod:(WSExecutorPeriod)period target:(nullable NSObject *)target {
  if (period == WSExecutorLoadPeriod) {
    if (self.hasRunLoad) { return; }
    self.hasRunLoad = YES;
  } else if (period == WSExecutorConstructorPeriod) {
    if (self.hasRunConstructor) { return; }
    self.hasRunConstructor = YES;
  }
  [self.dispatcher runExecutorsInPeriod:period target:target];
}

- (void)removeDispatchsWhenDealloc:(void *)targetPointer {
  [self.dispatcher removeDispatchsWhenDealloc:targetPointer];
}

@end

NS_ASSUME_NONNULL_END
