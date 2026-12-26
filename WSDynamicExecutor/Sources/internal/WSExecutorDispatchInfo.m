//
//  WSExecutorDispatchInfo.m
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/12/4.
//

#import "WSExecutorDispatchInfo.h"

NS_ASSUME_NONNULL_BEGIN

@implementation WSExecutorDispatchInfo

- (void)setState:(WSDispatchState)state {
  _prevState = _state;
  _state = state;
}

- (BOOL)isCompleted {
  return self.state == WSDispatchStateSucceed || self.state == WSDispatchStateFailed || self.state == WSDispatchStateSkipped || self.state == WSDispatchStateCanceled;
}

@end

NS_ASSUME_NONNULL_END
