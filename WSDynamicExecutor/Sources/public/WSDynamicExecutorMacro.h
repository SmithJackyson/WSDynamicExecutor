//
//  WSDynamicExecutorMacro.h
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/11/10.
//

#ifndef WSDynamicExecutorMacro_h
#define WSDynamicExecutorMacro_h

NS_ASSUME_NONNULL_BEGIN

#define WSExecOptions(...) { __VA_ARGS__ }
#define WSExecStrings(...) { \
  .items = (const WSExecutorString[]){ __VA_ARGS__ }, \
  .count = sizeof((const WSExecutorString[]){ __VA_ARGS__ }) / sizeof(WSExecutorString) \
}
#define WSExperiment(keyValue, groupValue) { \
  .key = #keyValue, \
  .group = #groupValue, \
}
#define WSExperimentList(...) { \
  .items = (const WSExecutorExperiment[]){ __VA_ARGS__ }, \
  .count = sizeof((const WSExecutorExperiment[]){ __VA_ARGS__ }) / sizeof(WSExecutorExperiment) \
}

#define WSRegisterExecutor(taskName, taskOptions) \
static void _ws_##taskName(WSExecutorContext *context); \
__attribute__((used, section("__DATA_CONST,__ws_executors"))) \
static const WSExecutorDescriptor __descriptor_##taskName = { \
  .name = #taskName, \
  .options = taskOptions, \
  .dependencies = { .items = NULL, .count = 0 }, \
  .executor = _ws_##taskName, \
}; \
static void _ws_##taskName(WSExecutorContext *context) \


#define WSRegisterExecutorWithDependencies(taskName, taskOptions, taskDeps) \
static const WSExecutorStringList __dependencies_##taskName = taskDeps; \
static void _ws_##taskName(WSExecutorContext *context); \
__attribute__((used, section("__DATA_CONST,__ws_executors"))) \
static const WSExecutorDescriptor __descriptor_##taskName = { \
  .name = #taskName, \
  .options = taskOptions, \
  .dependencies = __dependencies_##taskName, \
  .executor = _ws_##taskName, \
}; \
static void _ws_##taskName(WSExecutorContext *context) \

NS_ASSUME_NONNULL_END

#endif /* WSDynamicExecutorMacro_h */
