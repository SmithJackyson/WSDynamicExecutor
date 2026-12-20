//
//  WSExecutorDispatchInfo.m
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/12/4.
//

#import "WSExecutorDispatchInfo.h"

NS_ASSUME_NONNULL_BEGIN

@interface WSExecutorDispatchInfo ()

@property (nonatomic, assign, readwrite) NSTimeInterval retryTime;

@end

@implementation WSExecutorDispatchInfo

- (void)updateRetryTime {
  if (self.retryTime == 0) {
    self.retryTime = 0.1;
  } else if (self.retryTime <= 1.6f) {
    self.retryTime = self.retryTime * 2;
  } else {
    self.retryTime = 2;
  }
}

@end

NS_ASSUME_NONNULL_END
