//
//  WSDynamicExecutorInternal.h
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/11/19.
//

#ifndef WSDynamicExecutorInternal_h
#define WSDynamicExecutorInternal_h

#define WSWeakify(object) \
    @try {} @finally {} \
    __weak typeof(object) weak_##object = object;

#define WSStrongify(object) \
    @try {} @finally {} \
    __strong typeof(object) strong_##object = weak_##object; \
    if (!strong_##object) { return; }

FOUNDATION_EXTERN NSExceptionName const kWSExceptionName;

#endif /* WSDynamicExecutorInternal_h */
