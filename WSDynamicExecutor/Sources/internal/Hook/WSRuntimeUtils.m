//
//  WSRuntimeUtils.m
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/11/16.
//

#import "WSRuntimeUtils.h"

NS_ASSUME_NONNULL_BEGIN

@implementation WSRuntimeUtils

+ (nullable Method)instanceMethod:(Class)className
                         selector:(SEL)selector {
  unsigned int count = 0;
  Method *methods = class_copyMethodList(className, &count);
  Method method = NULL;
  for (unsigned int i = 0; i < count; i++) {
    if (method_getName(methods[i]) == selector) {
      method = methods[i];
      break;
    }
  }
  free(methods);
  return method;
}

+ (BOOL)hookMethod:(Class)originalClass
       originalSEL:(SEL)originalSEL
         implClass:(Class)implClass
           implSEL:(SEL)implSEL {
  if (originalSEL == implSEL) { return NO; }
  if (originalClass != implClass && [self instanceMethod:originalClass selector:implSEL]) {
    NSAssert(false, @"original class has same method(%@)", NSStringFromSelector(implSEL));
    return NO;
  }
  Method originalMethod = [self instanceMethod:originalClass selector:originalSEL];
  Method implMethod = [self instanceMethod:implClass selector:implSEL];
  if (!originalMethod || !implMethod) {
    NSAssert(false, @"selector of original class or impl class has no implementation");
    return NO;
  }
  
  if (originalClass != implClass) {
    [self addMethod:originalClass selector:implSEL implClass:implClass];
  }
  implMethod = [self instanceMethod:originalClass selector:implSEL];
  if (!implMethod) {
    NSAssert(false, @"original class has no implSEL method");
    return NO;
  }
  method_exchangeImplementations(originalMethod, implMethod);
  return YES;
}

+ (BOOL)addMethod:(Class)className
         selector:(SEL)selector
        implClass:(Class)implClass {
  return [self addMethod:className
                selector:selector
               implClass:implClass
                 implSEL:selector];
}

+ (BOOL)addMethod:(Class)className
         selector:(SEL)selector
        implClass:(Class)implClass
          implSEL:(SEL)implSEL {
  Method implMethod = [self instanceMethod:implClass selector:implSEL];
  if (!implMethod) {
    NSAssert(false, @"impl class has no implSEL method");
    return NO;
  }
  
  BOOL success = class_addMethod(className,
                                 selector,
                                 method_getImplementation(implMethod),
                                 method_getTypeEncoding(implMethod));
  return success;
}

@end

NS_ASSUME_NONNULL_END
