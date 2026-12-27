//
//  WSSwiftRegisterExecutor.swift
//  WSSwiftRegisterExecutor
//
//  Created by SmithJackyson on 2026/11/22.
//

import SwiftSyntax
import WSExecutorCore
import WSSwiftExecutorCore
import Darwin.Mach.clock_types

extension FunctionCallExprSyntax {
  
  var argumentCount: Int { arguments.count }
  
  func wsArgValue<T>(_ argName: String, _ valueType: T.Type) throws -> T? {
    for argument in arguments {
      guard let label = argument.label?.text, label == argName else {
        continue
      }
      if let literalExpr = argument.expression.as(StringLiteralExprSyntax.self) {
        if let result = literalExpr.representedLiteralValue as? T {
          return result
        }
        throw WSMacroParseError.parseExpressionFailed(argName)
      } else if let memberExpr = argument.expression.as(MemberAccessExprSyntax.self) {
        let string = memberExpr.declName.baseName.text
        if let valueType = valueType as? any FixedWidthInteger.Type,
           let result = try string.wsIntegerValue(argName, valueType) as? T {
          return result
        }
        throw WSMacroParseError.parseExpressionFailed(argName)
      } else if let integerExpr = argument.expression.as(IntegerLiteralExprSyntax.self) {
        let string = integerExpr.literal.text
        if let valueType = valueType as? any FixedWidthInteger.Type,
           let result = try string.wsIntegerValue(argName, valueType) as? T {
          return result
        }
        throw WSMacroParseError.parseExpressionFailed(argName)
      } else if let declExpr = argument.expression.as(DeclReferenceExprSyntax.self) {
        let string = declExpr.baseName.text
        if let valueType = valueType as? any FixedWidthInteger.Type,
          let result = try string.wsIntegerValue(argName, valueType) as? T {
          return result
        } else if let valueType = valueType as? any (FloatingPoint & LosslessStringConvertible).Type,
                  let result = try string.wsFloatValue(argName, valueType) as? T {
          return result
        }
        throw WSMacroParseError.parseExpressionFailed(argName)
      } else if let _ = argument.expression.as(NilLiteralExprSyntax.self) {
        return nil
      } else if let arrayExpr = argument.expression.as(ArrayExprSyntax.self) {
        if let valueType = valueType as? [String].Type,
           let result = try arrayExpr.wsArrayValue(argName, valueType.Element.self) as? T {
          return result
        } else if let valueType = valueType as? [any FixedWidthInteger].Type,
                  let result = try arrayExpr.wsArrayValue(argName, valueType.Element.self) as? T {
          return result
        } else if let valueType = valueType as? [any FloatingPoint & LosslessStringConvertible].Type,
                  let result = try arrayExpr.wsArrayValue(argName, valueType.Element.self) as? T {
          return result
        } else if let valueType = valueType as? [WSExecutorFlag].Type,
                  let result = try arrayExpr.wsArrayValue(argName, valueType.Element.self) as? T {
          return result
        } else if let valueType = valueType as? [WSExecutorCondition].Type,
                  let result = try arrayExpr.wsArrayValue(argName, valueType.Element.self) as? T {
          return result
        } else if let valueType = valueType as? [WSSwiftExecutorOptions.Experiment].Type,
                  let result = try arrayExpr.wsArrayValue(argName, valueType.Element.self) as? T {
          return result
        }
        throw WSMacroParseError.parseExpressionFailed(argName)
      } else if let boolExpr = argument.expression.as(BooleanLiteralExprSyntax.self) {
        let boolString = boolExpr.literal.text
        let boolValue = boolString == "true" ? true : (boolString == "false" ? false : nil)
        if valueType is Bool.Type, let result = boolValue as? T {
          return result
        }
        throw WSMacroParseError.parseExpressionFailed(argName)
      } else if let infixExpr = argument.expression.as(InfixOperatorExprSyntax.self) {
        if let valueType = valueType as? any FixedWidthInteger.Type,
           let result = try infixExpr.wsIntegerValue(argName, valueType) as? T {
          return result
        } else if let valueType = valueType as? any (FloatingPoint & LosslessStringConvertible).Type,
                  let result = try infixExpr.wsFloatValue(argName, valueType) as? T {
          return result
        }
        throw WSMacroParseError.parseExpressionFailed(argName)
      }
      throw WSMacroParseError.parseExpressionFailed(argName)
    }
    return nil
  }
}

enum WSMacroParseError: Error, CustomStringConvertible {
  case parseExpressionFailed(String)
  case convertNumericFailed(String)
  case arithmeticOverflow(String)
  case arithmeticUpwardOverflow(String)
  case arithmeticDownwardOverflow(String)
  case arithmeticDivideByZero(String)
  case arithmeticOperator‌Unsupported(String)
  
  var description: String {
    switch self {
      case let .parseExpressionFailed(argName):
        return "parse expression to the type of \(argName) parameter failed"
      case let .convertNumericFailed(argName):
        return "numerical literal is not the type of \(argName) parameter"
      case let .arithmeticOverflow(argName):
        return "arithmetic expression of \(argName) parameter calculate overflow"
      case let .arithmeticUpwardOverflow(argName):
        return "arithmetic expression of \(argName) parameter calculate upward overflow"
      case let .arithmeticDownwardOverflow(argName):
        return "arithmetic expression of \(argName) parameter calculate downward overflow"
      case let .arithmeticDivideByZero(argName):
        return "arithmetic expression of \(argName) parameter divide by zero"
      case let .arithmeticOperator‌Unsupported(argName):
        return "arithmetic operator of \(argName) parameter is ‌unsupported"
    }
  }
}

extension InfixOperatorExprSyntax {
  func wsIntegerValue<T: FixedWidthInteger>(_ argName: String, _ valueType: T.Type,) throws -> T {
    guard let op = `operator`.as(BinaryOperatorExprSyntax.self) else {
      throw WSMacroParseError.arithmeticOperator‌Unsupported(argName)
    }
    
    var leftValue: T
    if let leftExpr = leftOperand.as(InfixOperatorExprSyntax.self) {
      leftValue = try leftExpr.wsIntegerValue(argName, valueType)
    } else if let leftExpr = leftOperand.as(IntegerLiteralExprSyntax.self) {
      leftValue = try leftExpr.literal.text.wsIntegerValue(argName, valueType)
    } else if let leftExpr = leftOperand.as(DeclReferenceExprSyntax.self) {
      leftValue = try leftExpr.baseName.text.wsIntegerValue(argName, valueType)
    } else if let leftExpr = leftOperand.as(MemberAccessExprSyntax.self) {
      leftValue = try leftExpr.declName.baseName.text.wsIntegerValue(argName, valueType)
    } else if let prefixExpr = leftOperand.as(PrefixOperatorExprSyntax.self),
              prefixExpr.operator.text == "+" || prefixExpr.operator.text == "-" {
      let prefixOp = prefixExpr.operator.text
      let multiplier = prefixOp == "+" ? "1" : "-1"
      if let integerExpr = prefixExpr.expression.as(IntegerLiteralExprSyntax.self),
         let multiplier = T(multiplier) {
        leftValue = try integerExpr.literal.text.wsIntegerValue(argName, valueType) * multiplier
      } else if let integerExpr = prefixExpr.expression.as(DeclReferenceExprSyntax.self),
                let multiplier = T(multiplier) {
        leftValue = try integerExpr.baseName.text.wsIntegerValue(argName, valueType) * multiplier
      } else if let integerExpr = prefixExpr.expression.as(MemberAccessExprSyntax.self),
                let multiplier = T(multiplier) {
        leftValue = try integerExpr.declName.baseName.text.wsIntegerValue(argName, valueType)
        let result = leftValue.multipliedReportingOverflow(by: multiplier)
        if result.overflow {
          throw WSMacroParseError.arithmeticOverflow(argName)
        } else {
          leftValue = result.partialValue
        }
      } else {
        throw WSMacroParseError.parseExpressionFailed(argName)
      }
    } else {
      throw WSMacroParseError.convertNumericFailed(argName)
    }
    
    var rightValue: T
    if let rightExpr = rightOperand.as(InfixOperatorExprSyntax.self) {
      rightValue = try rightExpr.wsIntegerValue(argName, valueType)
    } else if let rightExpr = rightOperand.as(IntegerLiteralExprSyntax.self) {
      rightValue = try rightExpr.literal.text.wsIntegerValue(argName, valueType)
    } else if let rightExpr = rightOperand.as(DeclReferenceExprSyntax.self) {
      rightValue = try rightExpr.baseName.text.wsIntegerValue(argName, valueType)
    } else if let rightExpr = rightOperand.as(MemberAccessExprSyntax.self) {
      rightValue = try rightExpr.declName.baseName.text.wsIntegerValue(argName, valueType)
    } else if let prefixExpr = rightOperand.as(PrefixOperatorExprSyntax.self),
              prefixExpr.operator.text == "+" || prefixExpr.operator.text == "-" {
      let prefixOp = prefixExpr.operator.text
      let multiplier = prefixOp == "+" ? "1" : "-1"
      if let integerExpr = prefixExpr.expression.as(IntegerLiteralExprSyntax.self),
         let multiplier = T(multiplier) {
        rightValue = try integerExpr.literal.text.wsIntegerValue(argName, valueType) * multiplier
      } else if let integerExpr = prefixExpr.expression.as(DeclReferenceExprSyntax.self),
                let multiplier = T(multiplier) {
        rightValue = try integerExpr.baseName.text.wsIntegerValue(argName, valueType) * multiplier
      } else if let integerExpr = prefixExpr.expression.as(MemberAccessExprSyntax.self),
                let multiplier = T(multiplier) {
        rightValue = try integerExpr.declName.baseName.text.wsIntegerValue(argName, valueType)
        let result = rightValue.multipliedReportingOverflow(by: multiplier)
        if result.overflow {
          throw WSMacroParseError.arithmeticOverflow(argName)
        } else {
          rightValue = result.partialValue
        }
      } else {
        throw WSMacroParseError.parseExpressionFailed(argName)
      }
    } else {
      throw WSMacroParseError.convertNumericFailed(argName)
    }
    
    var value: T
    if op.operator.text == "+" {
      let result = leftValue.addingReportingOverflow(rightValue)
      if result.overflow {
        throw WSMacroParseError.arithmeticOverflow(argName)
      } else {
        value = result.partialValue
      }
    } else if op.operator.text == "-" {
      let result = leftValue.subtractingReportingOverflow(rightValue)
      if result.overflow {
        throw WSMacroParseError.arithmeticOverflow(argName)
      } else {
        value = result.partialValue
      }
    } else if op.operator.text == "*" {
      let result = leftValue.multipliedReportingOverflow(by: rightValue)
      if result.overflow {
        throw WSMacroParseError.arithmeticOverflow(argName)
      } else {
        value = result.partialValue
      }
    } else if op.operator.text == "/" {
      let result = leftValue.dividedReportingOverflow(by: rightValue)
      if result.overflow {
        throw WSMacroParseError.arithmeticOverflow(argName)
      } else {
        value = result.partialValue
      }
    } else if op.operator.text == "%" {
      let result = leftValue.remainderReportingOverflow(dividingBy: rightValue)
      if result.overflow {
        throw WSMacroParseError.arithmeticOverflow(argName)
      } else {
        value = result.partialValue
      }
    } else {
      throw WSMacroParseError.arithmeticOperator‌Unsupported(argName)
    }
    
    return value
  }
  
  func wsFloatValue<T: FloatingPoint & LosslessStringConvertible>(_ argName: String, _ valueType: T.Type) throws -> T {
    guard let op = `operator`.as(BinaryOperatorExprSyntax.self) else {
      throw WSMacroParseError.arithmeticOperator‌Unsupported(argName)
    }
    
    var leftValue: T
    if let leftExpr = leftOperand.as(InfixOperatorExprSyntax.self) {
      leftValue = try leftExpr.wsFloatValue(argName, valueType)
    } else if let leftExpr = leftOperand.as(FloatLiteralExprSyntax.self) {
      leftValue = try leftExpr.literal.text.wsFloatValue(argName, valueType)
    } else if let leftExpr = leftOperand.as(DeclReferenceExprSyntax.self) {
      leftValue = try leftExpr.baseName.text.wsFloatValue(argName, valueType)
    } else if let leftExpr = leftOperand.as(MemberAccessExprSyntax.self) {
      leftValue = try leftExpr.declName.baseName.text.wsFloatValue(argName, valueType)
    } else if let prefixExpr = leftOperand.as(PrefixOperatorExprSyntax.self),
              prefixExpr.operator.text == "+" || prefixExpr.operator.text == "-" {
      let prefixOp = prefixExpr.operator.text
      let multiplier = prefixOp == "+" ? "1.0" : "-1.0"
      if let floatExpr = prefixExpr.expression.as(FloatLiteralExprSyntax.self),
         let multiplier = T(multiplier) {
        leftValue = try floatExpr.literal.text.wsFloatValue(argName, valueType) * multiplier
      } else if let floatExpr = prefixExpr.expression.as(DeclReferenceExprSyntax.self),
                let multiplier = T(multiplier) {
        leftValue = try floatExpr.baseName.text.wsFloatValue(argName, valueType) * multiplier
      } else if let floatExpr = prefixExpr.expression.as(MemberAccessExprSyntax.self),
                let multiplier = T(multiplier) {
        leftValue = try floatExpr.declName.baseName.text.wsFloatValue(argName, valueType) * multiplier
      } else {
        throw WSMacroParseError.parseExpressionFailed(argName)
      }
    } else {
      throw WSMacroParseError.convertNumericFailed(argName)
    }
    
    var rightValue: T
    if let rightExpr = rightOperand.as(InfixOperatorExprSyntax.self) {
      rightValue = try rightExpr.wsFloatValue(argName, valueType)
    } else if let rightExpr = rightOperand.as(FloatLiteralExprSyntax.self) {
      rightValue = try rightExpr.literal.text.wsFloatValue(argName, valueType)
    } else if let rightExpr = rightOperand.as(DeclReferenceExprSyntax.self) {
      rightValue = try rightExpr.baseName.text.wsFloatValue(argName, valueType)
    } else if let rightExpr = rightOperand.as(MemberAccessExprSyntax.self) {
      rightValue = try rightExpr.declName.baseName.text.wsFloatValue(argName, valueType)
    } else if let prefixExpr = rightOperand.as(PrefixOperatorExprSyntax.self),
              prefixExpr.operator.text == "+" || prefixExpr.operator.text == "-" {
      let prefixOp = prefixExpr.operator.text
      let multiplier = prefixOp == "+" ? "1.0" : "-1.0"
      if let floatExpr = prefixExpr.expression.as(FloatLiteralExprSyntax.self),
         let multiplier = T(multiplier) {
        rightValue = try floatExpr.literal.text.wsFloatValue(argName, valueType) * multiplier
      } else if let floatExpr = prefixExpr.expression.as(DeclReferenceExprSyntax.self),
                let multiplier = T(multiplier) {
        rightValue = try floatExpr.baseName.text.wsFloatValue(argName, valueType) * multiplier
      } else if let floatExpr = prefixExpr.expression.as(MemberAccessExprSyntax.self),
                let multiplier = T(multiplier) {
        rightValue = try floatExpr.declName.baseName.text.wsFloatValue(argName, valueType) * multiplier
      } else {
        throw WSMacroParseError.parseExpressionFailed(argName)
      }
    } else {
      throw WSMacroParseError.convertNumericFailed(argName)
    }
    
    var value: T
    if op.operator.text == "+" {
      value = leftValue + rightValue
    } else if op.operator.text == "-" {
      value = leftValue - rightValue
    } else if op.operator.text == "*" {
      value = leftValue * rightValue
    } else if op.operator.text == "/" {
      if rightValue == 0 {
        throw WSMacroParseError.arithmeticDivideByZero(argName)
      } else {
        value = leftValue / rightValue
      }
    } else {
      throw WSMacroParseError.arithmeticOperator‌Unsupported(argName)
    }
    
    if value == T.infinity {
      throw WSMacroParseError.arithmeticUpwardOverflow(argName)
    } else if value == -T.infinity {
      throw WSMacroParseError.arithmeticDownwardOverflow(argName)
    }
    
    return value
  }
}

extension ArrayExprSyntax {
  func wsArrayValue<T>(_ argName: String, _ valueType: T.Type) throws -> [T] {
    guard elements.count > 0 else { return [] }
    
    var result: [T] = []
    for element in elements {
      if valueType is String.Type,
         let literal = element.expression.as(StringLiteralExprSyntax.self),
         let value = literal.representedLiteralValue, !value.isEmpty,
         let value = value as? T {
        result.append(value)
        continue
      } else if let valueType = valueType as? any FixedWidthInteger.Type {
        if let integerExpr = element.expression.as(IntegerLiteralExprSyntax.self),
           let value = try integerExpr.literal.text.wsIntegerValue(argName, valueType) as? T {
          result.append(value)
          continue
        } else if let memberExpr = element.expression.as(MemberAccessExprSyntax.self),
                  let value = try memberExpr.declName.baseName.text.wsIntegerValue(argName, valueType) as? T {
          result.append(value)
          continue
        }
      } else if let valueType = valueType as? any (FloatingPoint & LosslessStringConvertible).Type {
        if let floatExpr = element.expression.as(FloatLiteralExprSyntax.self),
           let value = try floatExpr.literal.text.wsFloatValue(argName, valueType) as? T {
          result.append(value)
          continue
        }
      } else if valueType is WSExecutorFlag.Type {
        if let flagExpr = element.expression.as(MemberAccessExprSyntax.self),
           let value = WSExecutorFlag(rawValue: try flagExpr.declName.baseName.text.wsUInt32Value(argName)) as? T {
          result.append(value)
          continue
        }
      } else if valueType is WSExecutorCondition.Type {
        if let conditionExpr = element.expression.as(MemberAccessExprSyntax.self),
           let value = WSExecutorCondition(rawValue: try conditionExpr.declName.baseName.text.wsUInt32Value(argName)) as? T {
          result.append(value)
          continue
        }
      } else if valueType is WSSwiftExecutorOptions.Experiment.Type {
        if let callExpr = element.expression.as(FunctionCallExprSyntax.self) {
          let arguments = callExpr.arguments
          let keyExpr = arguments[arguments.index(at: 0)].expression.as(StringLiteralExprSyntax.self)
          let groupExpr = arguments[arguments.index(at: 1)].expression.as(StringLiteralExprSyntax.self)
          if let key = keyExpr?.representedLiteralValue,
             let group = groupExpr?.representedLiteralValue,
             !key.isEmpty, !group.isEmpty,
             let value = WSSwiftExecutorOptions.Experiment(key: key, group: group) as? T {
            result.append(value)
            continue
          }
        }
      }
      throw WSMacroParseError.parseExpressionFailed(argName)
    }
    return result
  }
}

public extension String {
  func wsIntegerValue<T: FixedWidthInteger>(_ argName: String, _ valueType: T.Type) throws -> T {
    if valueType is UInt8.Type, let result = try wsUInt8Value(argName) as? T {
      return result
    } else if valueType is UInt16.Type, let result = try wsUInt8Value(argName) as? T {
      return result
    } else if valueType is UInt32.Type, let result = try wsUInt32Value(argName) as? T {
      return result
    } else if valueType is UInt64.Type, let result = try wsUInt64Value(argName) as? T {
      return result
    } else if valueType is Int8.Type, let result = try wsInt8Value(argName) as? T {
      return result
    } else if valueType is Int16.Type, let result = try wsInt16Value(argName) as? T {
      return result
    } else if valueType is Int32.Type, let result = try wsInt32Value(argName) as? T {
      return result
    } else if valueType is Int.Type, let result = try wsIntValue(argName) as? T {
      return result
    } else if valueType is Int64.Type, let result = try wsInt64Value(argName) as? T {
      return result
    }
    throw WSMacroParseError.convertNumericFailed(argName)
  }
  
  func wsFloatValue<T: FloatingPoint & LosslessStringConvertible>(_ argName: String, _ valueType: T.Type) throws -> T {
    if valueType is Float16.Type, let result = try wsFloat16Value(argName) as? T {
      return result
    } else if valueType is Float.Type, let result = try wsFloatValue(argName) as? T {
      return result
    } else if valueType is Double.Type, let result = try wsDoubleValue(argName) as? T {
      return result
    }
    throw WSMacroParseError.convertNumericFailed(argName)
  }
  
  func wsUInt8Value(_ argName: String) throws -> UInt8 {
    if self == "max" {
      return UInt8.max
    } else if self == "min" {
      return UInt8.min
    } else if self == "zero" {
      return UInt8.zero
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
    throw WSMacroParseError.convertNumericFailed(argName)
  }
  
  func wsUInt16Value(_ argName: String) throws -> UInt16 {
    if self == "max" {
      return UInt16.max
    } else if self == "min" {
      return UInt16.min
    } else if self == "zero" {
      return UInt16.zero
    } else if let value = UInt16(self) {
      return value
    }
    throw WSMacroParseError.convertNumericFailed(argName)
  }
  
  func wsUInt32Value(_ argName: String) throws -> UInt32 {
    if self == "max" {
      return UInt32.max
    } else if self == "min" {
      return UInt32.min
    } else if self == "zero" {
      return UInt32.zero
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
    throw WSMacroParseError.convertNumericFailed(argName)
  }
  
  func wsUInt64Value(_ argName: String) throws -> UInt64 {
    if self == "max" {
      return UInt64.max
    } else if self == "min" {
      return UInt64.min
    } else if self == "zero" {
      return UInt64.zero
    } else if self == "NSEC_PER_USEC" {
      return NSEC_PER_USEC
    } else if self == "USEC_PER_SEC" {
      return USEC_PER_SEC
    } else if self == "NSEC_PER_SEC" {
      return NSEC_PER_SEC
    } else if self == "NSEC_PER_MSEC" {
      return NSEC_PER_MSEC
    } else if let value = UInt64(self) {
      return value
    }
    throw WSMacroParseError.convertNumericFailed(argName)
  }
  
  func wsInt8Value(_ argName: String) throws -> Int8 {
    if self == "max" {
      return Int8.max
    } else if self == "min" {
      return Int8.min
    } else if self == "zero" {
      return Int8.zero
    } else if let value = Int8(self) {
      return value
    }
    throw WSMacroParseError.convertNumericFailed(argName)
  }
  
  func wsInt16Value(_ argName: String) throws -> Int16 {
    if self == "max" {
      return Int16.max
    } else if self == "min" {
      return Int16.min
    } else if self == "zero" {
      return Int16.zero
    } else if let value = Int16(self) {
      return value
    }
    throw WSMacroParseError.convertNumericFailed(argName)
  }
  
  func wsInt32Value(_ argName: String) throws -> Int32 {
    if self == "max" {
      return Int32.max
    } else if self == "min" {
      return Int32.min
    } else if self == "zero" {
      return Int32.zero
    } else if let value = Int32(self) {
      return value
    }
    throw WSMacroParseError.convertNumericFailed(argName)
  }
  
  func wsIntValue(_ argName: String) throws -> Int {
    if self == "max" {
      return Int.max
    } else if self == "min" {
      return Int.min
    } else if self == "zero" {
      return Int.zero
    } else if let value = Int(self) {
      return value
    }
    throw WSMacroParseError.convertNumericFailed(argName)
  }
  
  func wsInt64Value(_ argName: String) throws -> Int64 {
    if self == "max" {
      return Int64.max
    } else if self == "min" {
      return Int64.min
    } else if self == "zero" {
      return Int64.zero
    } else if let value = Int64(self) {
      return value
    }
    throw WSMacroParseError.convertNumericFailed(argName)
  }
  
  func wsFloat16Value(_ argName: String) throws -> Float16 {
    if self == "greatestFiniteMagnitude" {
      return Float16.greatestFiniteMagnitude
    } else if self == "leastNormalMagnitude" {
      return Float16.leastNormalMagnitude
    } else if self == "leastNonzeroMagnitude" {
      return Float16.leastNonzeroMagnitude
    } else if self == "zero" {
      return Float16.zero
    } else if let value = Float16(self) {
      return value
    }
    throw WSMacroParseError.convertNumericFailed(argName)
  }
  
  func wsFloatValue(_ argName: String) throws -> Float {
    if self == "greatestFiniteMagnitude" {
      return Float.greatestFiniteMagnitude
    } else if self == "leastNormalMagnitude" {
      return Float.leastNormalMagnitude
    } else if self == "leastNonzeroMagnitude" {
      return Float.leastNonzeroMagnitude
    } else if self == "zero" {
      return Float.zero
    } else if let value = Float(self) {
      return value
    }
    throw WSMacroParseError.convertNumericFailed(argName)
  }
  
  func wsDoubleValue(_ argName: String) throws -> Double {
    if self == "greatestFiniteMagnitude" {
      return Double.greatestFiniteMagnitude
    } else if self == "leastNormalMagnitude" {
      return Double.leastNormalMagnitude
    } else if self == "leastNonzeroMagnitude" {
      return Double.leastNonzeroMagnitude
    } else if self == "zero" {
      return Double.zero
    } else if let value = Double(self) {
      return value
    }
    throw WSMacroParseError.convertNumericFailed(argName)
  }
}
