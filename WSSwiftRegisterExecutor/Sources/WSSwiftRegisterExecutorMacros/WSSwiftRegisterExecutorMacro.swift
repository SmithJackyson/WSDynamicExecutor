import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros
import WSExecutorCore
import WSSwiftExecutorCore

/// Implementation of the `stringify` macro, which takes an expression
/// of any type and produces a tuple containing the value of that expression
/// and the source code that produced the value. For example
///
///     #stringify(x + y)
///
///  will expand to
///
///     (x + y, "x + y")
//public struct StringifyMacro: ExpressionMacro {
//    public static func expansion(
//        of node: some FreestandingMacroExpansionSyntax,
//        in context: some MacroExpansionContext
//    ) -> ExprSyntax {
//        guard let argument = node.arguments.first?.expression else {
//            fatalError("compiler bug: the macro does not have any arguments")
//        }
//
//        return "(\(argument), \(literal: argument.description))"
//    }
//}

enum WSMacroError: Error, CustomStringConvertible {
  case invalidArgumentCount
  case missingTaskName
  case missingTaskOptions
  case missingExecutorClosure
  case invalidOptionsArgument
  
  var description: String {
    switch self {
      case .invalidArgumentCount:
        return "missing argument"
      case .missingTaskName:
        return "missing taskName argument, length = 0"
      case .missingTaskOptions:
        return "missing taskOptions argument"
      case .missingExecutorClosure:
        return "missing executor closure"
      case .invalidOptionsArgument:
        return "missing or invalid taskOptions argument"
    }
  }
}

public struct WSSwiftRegisterExecutor: DeclarationMacro {
  public static func expansion(of node: some SwiftSyntax.FreestandingMacroExpansionSyntax, in context: some SwiftSyntaxMacros.MacroExpansionContext) throws -> [SwiftSyntax.DeclSyntax] {
    let arguments = node.arguments
    
    guard arguments.count >= 3, arguments.count <= 4 else {
      throw WSMacroError.invalidArgumentCount
    }
    
    var trailingClosure: ClosureExprSyntax
    if arguments.count == 4 {
      guard let closure = arguments[arguments.index(at: 3)].expression.as(ClosureExprSyntax.self) else {
        throw WSMacroError.missingExecutorClosure
      }
      trailingClosure = closure
    } else {
      guard let closure = node.trailingClosure else {
        throw WSMacroError.missingExecutorClosure
      }
      trailingClosure = closure
    }
    
    // parse taskName argument
    
    let nameExpr = arguments[arguments.index(at: 0)].expression
    guard let stringLiteral = nameExpr.as(StringLiteralExprSyntax.self),
          let taskName = stringLiteral.representedLiteralValue,
          !taskName.isEmpty else {
      throw WSMacroError.missingTaskName
    }
    
    // parse taskOptions argument
    
    let optionsExpr = arguments[arguments.index(at: 1)].expression.as(FunctionCallExprSyntax.self)
    guard let optionsExpr = optionsExpr,
          let period = try optionsExpr.wsArgValue("period", UInt8.self),
          let priority = try optionsExpr.wsArgValue("priority", UInt8.self) else {
      throw WSMacroError.invalidOptionsArgument
    }
    
    let group = try optionsExpr.wsArgValue("group", String.self)
    let targetClass = try optionsExpr.wsArgValue("targetClass", String.self)
    let delayTime = try optionsExpr.wsArgValue("delayTime", UInt64.self) ?? 0
    let timeout = try optionsExpr.wsArgValue("timeout", UInt64.self) ?? 0
    let flagArray = try optionsExpr.wsArgValue("flag", [WSExecutorFlag].self) ?? []
    let flag = flagArray.reduce(0) { $0 + $1.rawValue }
    let conditionArray = try optionsExpr.wsArgValue("condition", [WSExecutorCondition].self) ?? []
    let condition = conditionArray.reduce(0) { $0 + $1.rawValue }
    let featureKey = try optionsExpr.wsArgValue("featureKey", [String].self)
    let experiment = try optionsExpr.wsArgValue("experiment", [WSSwiftExecutorOptions.Experiment].self)
    let retryCount = try optionsExpr.wsArgValue("retryCount", UInt8.self) ?? 0
    let retryDelayTime = try optionsExpr.wsArgValue("retryDelayTime", UInt64.self) ?? 0
    let disable = try optionsExpr.wsArgValue("disable", Bool.self) ?? false
    
    // parse dependencies argument
    
    var dependencyCount = 0
    var dependencies: [String]? = nil
    let dependenciesExpr = arguments[arguments.index(at: 2)].expression.as(ArrayExprSyntax.self)
    if let dependenciesExpr = dependenciesExpr {
      dependencies = try dependenciesExpr.wsArrayValue("dependencies", String.self)
      dependencyCount = dependencies?.count ?? 0
    }
    
    // construct
    
    let taskNameStorage = context.makeUniqueName("__var_taskName")
    let groupStorage = context.makeUniqueName("__var_group")
    let targetClassStorage = context.makeUniqueName("__var_targetClass")
    let dependenciesStorage = context.makeUniqueName("__var_dependencies")
    let featureKeyStorage = context.makeUniqueName("__var_featureKey")
    let experimentStorage = context.makeUniqueName("__var_experiment")
    let taskDescriptor = context.makeUniqueName("__descriptor_\(taskName)")
    
    let taskNameDecl: DeclSyntax = """
    fileprivate let \(taskNameStorage): WSExecutorString = "\(raw: taskName)".withCString { WSExecutorString(strdup($0))! }
    """
    let groupDecl: DeclSyntax = createStringDecl(group, groupStorage)
    let targetClassDecl: DeclSyntax = createStringDecl(targetClass, targetClassStorage)
    let dependenciesDecl: DeclSyntax = createStringsDecl(dependencies, dependenciesStorage)
    let featureKeyDecl: DeclSyntax = createStringsDecl(featureKey, featureKeyStorage)
    let experimentDecl: DeclSyntax = createExperimentDecl(experiment, experimentStorage)
    
    let mappedClosure = mapSourceLocation(of: trailingClosure, in: context)
    let closureExpr = ExprSyntax(mappedClosure)
    
    let descriptorDecl: DeclSyntax = """
    @used
    @section("__DATA_CONST,__ws_swift_exec")
    private let \(raw: taskDescriptor): WSSwiftExecutorDescriptor = (name: { return \(taskNameStorage) }, options: (period: \(raw: period), priority: \(raw: priority), group: { return \(groupStorage) }, targetClass: { return \(targetClassStorage) }, delayTime: \(raw: delayTime), timeout: \(raw: timeout), flag: \(raw: flag), condition: \(raw: condition), featureKey: { return WSExecutorStringList(items: \(featureKeyStorage), count: \(raw: featureKey?.count ?? 0)) }, experiment: { return WSExecutorExperimentList(items: \(experimentStorage), count: \(raw: experiment?.count ?? 0)) }, retryCount: \(raw: retryCount), retryDelayTime: \(raw: retryDelayTime), disable: \(raw: disable)), dependencies: { return WSExecutorStringList(items: \(dependenciesStorage), count: \(raw: dependencyCount)) }, executor: \(closureExpr))
    """
    return [taskNameDecl, groupDecl, targetClassDecl, dependenciesDecl, featureKeyDecl, experimentDecl, descriptorDecl]
  }
  
  private static func createStringDecl(_ string: String?, _ token: TokenSyntax) -> DeclSyntax {
    var stringDecl: DeclSyntax
    if let string = string, !string.isEmpty {
      stringDecl = """
    fileprivate let \(token): WSExecutorString? = "\(raw: string)".withCString { WSExecutorString(strdup($0)) }
    """
    } else {
      stringDecl = """
    fileprivate let \(token): WSExecutorString? = nil
    """
    }
    return stringDecl
  }
  
  private static func createStringsDecl(_ strings: [String]?, _ token: TokenSyntax) -> DeclSyntax {
    var stringsDecl: DeclSyntax
    if let strings = strings, !strings.isEmpty {
      stringsDecl = """
    fileprivate let \(token): UnsafePointer<WSExecutorString>? = {
      let strings = \(raw: strings).map { $0.withCString { strdup($0)! } }
      let buffer = UnsafeMutablePointer<WSExecutorString>.allocate(capacity: strings.count)
      for (index, pointer) in strings.enumerated() {
        buffer[index] = UnsafePointer(pointer)
      }
      return UnsafePointer(buffer)
    }()
    """
    } else {
      stringsDecl = """
    fileprivate let \(token): UnsafePointer<WSExecutorString>? = nil
    """
    }
    return stringsDecl
  }
  
  private static func createExperimentDecl(_ experiment: [WSSwiftExecutorOptions.Experiment]?, _ token: TokenSyntax) -> DeclSyntax {
    var experimentDecl: DeclSyntax
    if let experiment = experiment, !experiment.isEmpty {
      experimentDecl = """
    fileprivate let \(token): UnsafePointer<WSExecutorExperiment>? = {
      let experiment = \(raw: experiment).map {
        WSExecutorExperiment(key: $0.key.withCString { strdup($0)! }, 
                             group: $0.group.withCString { strdup($0)! }) 
      }
      let buffer = UnsafeMutablePointer<WSExecutorExperiment>.allocate(capacity: experiment.count)
      for (index, pointer) in experiment.enumerated() {
        buffer[index] = pointer
      }
      return UnsafePointer(buffer)
    }()
    """
    } else {
      experimentDecl = """
    fileprivate let \(token): UnsafePointer<WSExecutorExperiment>? = nil
    """
    }
    return experimentDecl
  }
  
  private static func mapSourceLocation(of closure: ClosureExprSyntax,
                                 in context: some MacroExpansionContext) -> ClosureExprSyntax {
    guard let firstStatement = closure.statements.first,
          let location = context.location(of: firstStatement,
                                          at: .afterLeadingTrivia,
                                          filePathMode: .filePath) else {
      return closure
    }
    
    var mappedClosure = closure
    mappedClosure.statements = CodeBlockItemListSyntax {
      "#sourceLocation(file: \(location.file), line: \(location.line))"
      for statement in closure.statements {
        statement
      }
      "#sourceLocation()"
    }
    return mappedClosure
  }
}

@main
struct WSSwiftRegisterExecutorPlugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [
//        StringifyMacro.self,
      WSSwiftRegisterExecutor.self,
    ]
}
