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
  case invalidExperiment
  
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
      case .invalidExperiment:
        return "experiment argument is empty"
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
          let period = optionsExpr.wsArgValue("period", UInt8.self),
          let priority = optionsExpr.wsArgValue("priority", UInt8.self) else {
      throw WSMacroError.invalidOptionsArgument
    }
    
    let group = optionsExpr.wsArgValue("group", String.self)
    let targetClass = optionsExpr.wsArgValue("targetClass", String.self)
    let delayTime = optionsExpr.wsArgValue("delayTime", UInt64.self) ?? 0
    let timeout = optionsExpr.wsArgValue("timeout", UInt64.self) ?? 0
    let flags = optionsExpr.wsArgValue("flags", UInt32.self) ?? 0
    let condition = optionsExpr.wsArgValue("condition", UInt32.self) ?? 0
    let featureKey = optionsExpr.wsArgValue("featureKey", [String].self)
    let experiment = optionsExpr.wsArgValue("experiment", [WSSwiftExecutorOptions.Experiment].self)
    
    try experiment?.forEach {
      if $0.key.isEmpty || $0.group.isEmpty {
        throw WSMacroError.invalidExperiment
      }
    }
    
    // parse dependencies argument
    
    var dependencyCount = 0
    var dependencies: [String]? = nil
    let dependenciesExpr = arguments[arguments.index(at: 2)].expression.as(ArrayExprSyntax.self)
    if let dependenciesExpr = dependenciesExpr {
      dependencies = dependenciesExpr.wsArray(String.self)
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
    
    var groupDecl: DeclSyntax
    if let group = group, !group.isEmpty {
      groupDecl = """
    fileprivate let \(groupStorage): WSExecutorString? = "\(raw: group)".withCString { WSExecutorString(strdup($0))! }
    """
    } else {
      groupDecl = """
    fileprivate let \(groupStorage): WSExecutorString? = nil
    """
    }
    
    var targetClassDecl: DeclSyntax
    if let targetClass = targetClass, !targetClass.isEmpty {
      targetClassDecl = """
    fileprivate let \(targetClassStorage): WSExecutorString? = "\(raw: targetClass)".withCString { WSExecutorString(strdup($0))! }
    """
    } else {
      targetClassDecl = """
    fileprivate let \(targetClassStorage): WSExecutorString? = nil
    """
    }
    
    var dependenciesDecl: DeclSyntax
    if let dependencies = dependencies,
       dependencies.count > 0 {
      dependenciesDecl = """
    fileprivate let \(dependenciesStorage): UnsafePointer<WSExecutorString>? = {
      let dependencies = \(raw: dependencies).map { $0.withCString { strdup($0)! } }
      let buffer = UnsafeMutablePointer<WSExecutorString>.allocate(capacity: dependencies.count)
      for (index, pointer) in dependencies.enumerated() {
        buffer[index] = UnsafePointer(pointer)
      }
      return UnsafePointer(buffer)
    }()
    """
    } else {
      dependenciesDecl = """
    fileprivate let \(dependenciesStorage): UnsafePointer<WSExecutorString>? = nil
    """
    }
    
    var featureKeyDecl: DeclSyntax
    if let featureKey = featureKey,
       featureKey.count > 0 {
      featureKeyDecl = """
    fileprivate let \(featureKeyStorage): UnsafePointer<WSExecutorString>? = {
      let featureKey = \(raw: featureKey).map { $0.withCString { strdup($0)! } }
      let buffer = UnsafeMutablePointer<WSExecutorString>.allocate(capacity: featureKey.count)
      for (index, pointer) in featureKey.enumerated() {
        buffer[index] = UnsafePointer(pointer)
      }
      return UnsafePointer(buffer)
    }()
    """
    } else {
      featureKeyDecl = """
    fileprivate let \(featureKeyStorage): UnsafePointer<WSExecutorString>? = nil
    """
    }
    
    var experimentDecl: DeclSyntax
    if let experiment = experiment,
       experiment.count > 0 {
      experimentDecl = """
    fileprivate let \(experimentStorage): UnsafePointer<WSExecutorExperiment>? = {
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
    fileprivate let \(experimentStorage): UnsafePointer<WSExecutorExperiment>? = nil
    """
    }
    
    let mappedClosure = mapSourceLocation(of: trailingClosure, in: context)
    let closureExpr = ExprSyntax(mappedClosure)
    
    let descriptorDecl: DeclSyntax = """
    @used
    @section("__DATA_CONST,__ws_swift_exec")
    private let \(raw: taskDescriptor): WSSwiftExecutorDescriptor = (name: { return \(taskNameStorage) }, options: (period: \(raw: period), priority: \(raw: priority), group: { return \(groupStorage) }, targetClass: { return \(targetClassStorage) }, delayTime: \(raw: delayTime), timeout: \(raw: timeout), flags: \(raw: flags), condition: \(raw: condition), featureKey: { return WSExecutorStringList(items: \(featureKeyStorage), count: \(raw: featureKey?.count ?? 0)) }, experiment: { return WSExecutorExperimentList(items: \(experimentStorage), count: \(raw: experiment?.count ?? 0)) }), dependencies: { return WSExecutorStringList(items: \(dependenciesStorage), count: \(raw: dependencyCount)) }, executor: \(closureExpr))
    """
    return [taskNameDecl, groupDecl, targetClassDecl, dependenciesDecl, featureKeyDecl, experimentDecl, descriptorDecl]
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
