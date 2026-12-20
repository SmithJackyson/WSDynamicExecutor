//
//  WSSwiftRegisterExecutor.swift
//  WSSwiftRegisterExecutor
//
//  Created by SmithJackyson on 2026/11/22.
//

import SwiftSyntax
import WSSwiftExecutorCore

extension FunctionCallExprSyntax {
  
  var argumentCount: Int { arguments.count }
  
  func wsArgValue<T>(_ argName: String, _ valueType: T.Type) -> T? {
    for argument in arguments {
      guard let label = argument.label?.text, label == argName else {
        continue
      }
      if let literalExpr = argument.expression.as(StringLiteralExprSyntax.self) {
        return literalExpr.representedLiteralValue as? T
      } else if let memberExpr = argument.expression.as(MemberAccessExprSyntax.self) {
        let string = memberExpr.declName.baseName.text
        if valueType is UInt8.Type {
          return string.wsUInt8Value as? T
        } else if valueType is UInt32.Type {
          return string.wsUInt32Value as? T
        } else if valueType is UInt64.Type {
          return string.wsUInt64Value as? T
        }
        return string as? T
      } else if let integerExpr = argument.expression.as(IntegerLiteralExprSyntax.self) {
        let string = integerExpr.literal.text
        if valueType is UInt8.Type {
          return string.wsUInt8Value as? T
        } else if valueType is UInt32.Type {
          return string.wsUInt32Value as? T
        } else if valueType is UInt64.Type {
          return string.wsUInt64Value as? T
        }
        return string as? T
      } else if let declExpr = argument.expression.as(DeclReferenceExprSyntax.self) {
        let string = declExpr.baseName.text
        if valueType is UInt8.Type {
          return string.wsUInt8Value as? T
        } else if valueType is UInt32.Type {
          return string.wsUInt32Value as? T
        } else if valueType is UInt64.Type {
          return string.wsUInt64Value as? T
        }
        return string as? T
      } else if argument.expression.as(NilLiteralExprSyntax.self) != nil {
        return nil
      } else if let arrayExpr = argument.expression.as(ArrayExprSyntax.self) {
        if valueType is UInt8.Type {
          let array = arrayExpr.wsArray(UInt8.self)
          let value = array?.reduce(0) { $0 + $1 }
          return value as? T
        } else if valueType is UInt32.Type {
          let array = arrayExpr.wsArray(UInt32.self)
          let value = array?.reduce(0) { $0 + $1 }
          return value as? T
        } else if valueType is UInt64.Type {
          let array = arrayExpr.wsArray(UInt64.self)
          let value = array?.reduce(0) { $0 + $1 }
          return value as? T
        } else if valueType is [String].Type {
          let array = arrayExpr.wsArray(String.self)
          return array as? T
        } else if valueType is [WSSwiftExecutorOptions.Experiment].Type {
          let array = arrayExpr.wsArray(WSSwiftExecutorOptions.Experiment.self)
          return array as? T
        }
        return nil
      } else if let boolExpr = argument.expression.as(BooleanLiteralExprSyntax.self) {
        let boolString = boolExpr.literal.text
        let boolValue = boolString == "true" ? true : false
        return boolValue as? T
      }
      // support more type in future
      return nil
    }
    return nil
  }
}

extension ArrayExprSyntax {
  func wsArray<T>(_ valueType: T.Type) -> [T]? {
    guard elements.count > 0 else { return nil }
    
    if valueType is String.Type {
      var array: [String] = []
      for element in elements {
        if let literal = element.expression.as(StringLiteralExprSyntax.self),
           let value = literal.representedLiteralValue,
           !value.isEmpty {
          array.append(value)
        }
      }
      return array as? [T]
    } else if valueType is UInt8.Type || valueType is UInt32.Type || valueType is UInt64.Type {
      guard elements.count > 0 else { return nil }
      
      var array: [UInt64] = []
      for element in elements {
        if let integerExpr = element.expression.as(IntegerLiteralExprSyntax.self) {
          let value = integerExpr.literal.text
          array.append(UInt64(value.wsUInt64Value))
        } else if let memberExpr = element.expression.as(MemberAccessExprSyntax.self) {
          let value = memberExpr.declName.baseName.text
          array.append(UInt64(value.wsUInt64Value))
        }
      }
      if valueType is UInt8.Type {
        let result = array.map { UInt8($0) }
        return result as? [T]
      } else if valueType is UInt32.Type {
        let result = array.map { UInt32($0) }
        return result as? [T]
      } else {
        let result = array.map { UInt64($0) }
        return result as? [T]
      }
    } else if valueType is WSSwiftExecutorOptions.Experiment.Type {
      var array: [WSSwiftExecutorOptions.Experiment] = []
      for element in elements {
        if let callExpr = element.expression.as(FunctionCallExprSyntax.self) {
          let arguments = callExpr.arguments
          let keyExpr = arguments[arguments.index(at: 0)].expression
          let groupExpr = arguments[arguments.index(at: 1)].expression
          if let key = keyExpr.as(StringLiteralExprSyntax.self),
             let group = groupExpr.as(StringLiteralExprSyntax.self) {
            let experiment = WSSwiftExecutorOptions.Experiment(key: key.representedLiteralValue ?? "", group: group.representedLiteralValue ?? "")
            array.append(experiment)
          }
        }
      }
      return array as? [T]
    }
    assert(false)
    return nil
  }
}

public extension String {
  var wsUInt8Value: UInt8 {
    if self == "max" {
      return UInt8.max
    } else if self == "min" {
      return UInt8.min
    } else if self == "zero" {
      return UInt8.zero
    } else if self == "none" {
      return 0
    } else if self == "loadPeriod" {
      return 0
    } else if self == "constructorPeriod" {
      return 1
    } else if self == "willFinishLaunchPeriod" {
      return 2
    } else if self == "didFinishLaunchPeriod" {
      return 3
    } else if self == "didBecomeActivePeriod" {
      return 4
    } else if self == "willResignActivePeriod" {
      return 5
    } else if self == "didEnterBackgroundPeriod" {
      return 6
    } else if self == "willEnterForegroundPeriod" {
      return 7
    } else if self == "receiveMemoryWarningPeriod" {
      return 8
    } else if self == "willTerminatePeriod" {
      return 9
    } else if self == "sceneWillConnectPeriod" {
      return 10
    } else if self == "sceneDidBecomeActivePeriod" {
      return 11
    } else if self == "sceneWillResignActivePeriod" {
      return 12
    } else if self == "sceneDidEnterBackgroundPeriod" {
      return 13
    } else if self == "sceneDidDisconnectPeriod" {
      return 14
    } else if self == "loadViewPeriod" {
      return 15
    } else if self == "viewDidLoadPeriod" {
      return 16
    } else if self == "viewWillAppearPeriod" {
      return 17
    } else if self == "viewIsAppearingPeriod" {
      return 18
    } else if self == "viewDidAppearPeriod" {
      return 19
    } else if self == "viewWillDisappearPeriod" {
      return 20
    } else if self == "viewDidDisappearPeriod" {
      return 21
    } else if self == "WSExecutorPriorityLow" {
      return 0
    } else if self == "WSExecutorPriorityDefault" {
      return 63
    } else if self == "WSExecutorPriorityHigh" {
      return 255
    } else if let value = UInt8(self) {
      return value
    }
    return 0
  }
  
  var wsUInt32Value: UInt32 {
    if self == "max" {
      return UInt32.max
    } else if self == "min" {
      return UInt32.min
    } else if self == "zero" {
      return UInt32.zero
    } else if self == "none" {
      return 0
    } else if self == "async" {
      return 1 << 0
    } else if self == "once" {
      return 1 << 1
    } else if self == "inherit" {
      return 1 << 2
    } else if self == "login" {
      return 1 << 0
    } else if self == "debugOnly" {
      return 1 << 1
    } else if self == "releaseOnly" {
      return 1 << 2
    } else if self == "networkAvailable" {
      return 1 << 3
    } else if self == "featureEnabled" {
      return 1 << 4
    } else if self == "experiment" {
      return 1 << 5
    } else if let value = UInt32(self) {
      return value
    }
    return 0
  }
  
  var wsUInt64Value: UInt64 {
    if self == "max" {
      return UInt64.max
    } else if self == "min" {
      return UInt64.min
    } else if self == "zero" {
      return UInt64.zero
    } else if self == "none" {
      return 0
    } else if self == "async" {
      return 1 << 0
    } else if self == "once" {
      return 1 << 1
    } else if self == "inherit" {
      return 1 << 2
    } else if self == "login" {
      return 1 << 0
    } else if self == "debugOnly" {
      return 1 << 1
    } else if self == "releaseOnly" {
      return 1 << 2
    } else if self == "networkAvailable" {
      return 1 << 3
    } else if self == "featureEnabled" {
      return 1 << 4
    } else if self == "experiment" {
      return 1 << 5
    } else if let value = UInt64(self) {
      return value
    }
    return 0
  }
}
