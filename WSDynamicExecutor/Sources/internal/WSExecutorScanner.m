//
//  WSExecutorScanner.m
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/11/23.
//

#import "WSExecutorScanner.h"
#import "WSDynamicExecutorDefine.h"
#import <mach-o/getsect.h>
#import <mach-o/dyld.h>
#import <mach-o/loader.h>
@import WSExecutorCore;
@import WSSwiftDynamicExecutor;

NS_ASSUME_NONNULL_BEGIN

@implementation WSExecutorScanner

- (instancetype)init {
  self = [super init];
  if (self) {
    self.groupTasks = [[NSMutableDictionary alloc] init];
    self.tasksMapTable = [[NSMutableDictionary alloc] init];
  }
  return self;
}

- (void)loadExecutors {
  uint32_t image_count = _dyld_image_count();
  for (uint32_t i = 0; i < image_count; i++) {
    const struct mach_header_64 *header = (const struct mach_header_64 *)_dyld_get_image_header(i);
    [self loadExecutorsInImage:header];
    [self loadSwiftExecutorsInImage:header];
  }
  [self buildTaskGraph];
}

- (void)loadExecutorsInImage:(const struct mach_header_64 *)header {
  if (!header) { return; }
  
  unsigned long sectionSize = 0;
  uint8_t *sectionData = getsectiondata(header, "__DATA_CONST", "__ws_executors", &sectionSize);
  if (!sectionData || sectionSize == 0) { return; }
  
  if (sectionSize % sizeof(WSExecutorDescriptor) != 0) {
    NSCAssert(false, @"[WSDynamicExecutor]: section data is missing");
    return;
  }
  
  size_t count = sectionSize / sizeof(WSExecutorDescriptor);
  WSExecutorDescriptor *descriptor = (WSExecutorDescriptor *)sectionData;
  for (NSInteger i = 0; i < count; i++) {
    WSExecutorTask *task = [[WSExecutorTask alloc] initWithExecDesc:*descriptor];
    descriptor++;
    if (task.name.length == 0) {
      @throw [NSException exceptionWithName:kWSExceptionName reason:@"task name is empty" userInfo:nil];
      continue;
    }
    if (task.execDesc.options.disable) {
      continue;
    }
    if ([self.tasksMapTable objectForKey:task.name] != nil) {
      @throw [NSException exceptionWithName:kWSExceptionName reason:@"task name is duplicated" userInfo:nil];
      continue;
    }
    
    WSExecutorPeriod period = descriptor->options.period;
    NSMutableArray<WSExecutorTask *> *tasks = [self.groupTasks objectForKey:[NSNumber numberWithUnsignedChar:period]];
    if (!tasks) {
      tasks = [[NSMutableArray alloc] init];
      [self.groupTasks setObject:tasks forKey:[NSNumber numberWithUnsignedChar:period]];
    }
    [tasks addObject:task];
    [self.tasksMapTable setObject:task forKey:task.name];
  }
}

- (void)loadSwiftExecutorsInImage:(const struct mach_header_64 *)header {
  if (!header) { return; }
  
  NSDictionary<NSNumber *, NSArray<WSExecutorTask *> *> *groupTasks = [WSSwiftExecutorScanner loadExecutorsInImage:header];
  NSArray<NSNumber *> *keys = groupTasks.allKeys;
  for (NSInteger i = 0; i < keys.count; i++) {
    NSArray<WSExecutorTask *> *swiftTasks = groupTasks[keys[i]];
    NSMutableArray<WSExecutorTask *> *tasks = [self.groupTasks objectForKey:keys[i]];
    if (!tasks) {
      tasks = [[NSMutableArray alloc] init];
      [self.groupTasks setObject:tasks forKey:keys[i]];
    }
    for (NSInteger j = 0; j < swiftTasks.count; j++) {
      WSExecutorTask *task = swiftTasks[j];
      if (task.name.length == 0) {
        @throw [NSException exceptionWithName:kWSExceptionName reason:@"task name is empty" userInfo:nil];
        continue;
      }
      if (task.execDesc.options.disable) {
        continue;
      }
      if ([self.tasksMapTable objectForKey:task.name] != nil) {
        @throw [NSException exceptionWithName:kWSExceptionName reason:@"task name is duplicated" userInfo:nil];
        continue;
      }
      [tasks addObject:task];
      [self.tasksMapTable setObject:task forKey:task.name];
    }
  }
}

- (void)buildTaskGraph {
  [self.groupTasks enumerateKeysAndObjectsUsingBlock:^(NSNumber * _Nonnull key, NSMutableArray<WSExecutorTask *> * _Nonnull tasks, BOOL * _Nonnull stop) {
    [tasks enumerateObjectsUsingBlock:^(WSExecutorTask * _Nonnull task, NSUInteger idx, BOOL * _Nonnull stop) {
      const WSExecutorStringList dependencies = task.execDesc.dependencies;
      for (NSInteger i = 0; i < task.execDesc.dependencies.count; i++) {
        const char *dependency = *(dependencies.items + i);
        NSString *dependencyName = [NSString stringWithCString:dependency encoding:NSUTF8StringEncoding];
        WSExecutorTask *dependencyTask = self.tasksMapTable[dependencyName];
        if (dependencyTask != nil) {
          [task.dependencies addObject:dependencyTask];
          [dependencyTask.dependents addObject:task];
        } else {
          NSString *reason = [NSString stringWithFormat:@"%@'s dependency %@ is not exist", task.name, dependencyName];
          @throw [NSException exceptionWithName:kWSExceptionName reason:reason userInfo:nil];
          return;
        }
      }
    }];
  }];
}

@end

NS_ASSUME_NONNULL_END
