//
//  WSDynamicExecutorDefine.h
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/12/20.
//

typedef NS_ENUM(uint8_t, WSDispatchState) {
  WSDispatchStateInit,
  WSDispatchStatePending,
  WSDispatchStateScheduled,
  WSDispatchStateRunning,
  WSDispatchStateRetrying,
  WSDispatchStateSucceed,
  WSDispatchStateFailed,
  WSDispatchStateSkipped,
  WSDispatchStateCanceled
};

typedef NS_ENUM(uint8_t, WSDispatchReason) {
  WSDispatchReasonNone,
  WSDispatchReasonDisable,
  WSDispatchReasonTargetReleased,
  WSDispatchReasonConditionUnsatisfied,
  WSDispatchReasonTimeout,
  WSDispatchReasonDependencyFailed,
  WSDispatchReasonDependencySkipped,
  WSDispatchReasonDependencyCanceled,
};
