//
//  WSExecutorTask.swift
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/11/26.
//

import WSExecutorCore
import ObjectiveC.runtime

@objcMembers
public class WSExecutorTask: NSObject {
  public let execDesc: UnsafePointer<WSExecutorDescriptor>
  public let name: String
  public let group: String?
  public let targetClass: String?
  public let targetClassType: AnyClass?
  public var dependencies: NSMutableArray = []
  public var dependents: NSMutableArray = []
  public var featureKey: NSMutableArray = []
  public var experiment: NSMutableArray = []
  
  public var dispatchOnce: Bool {
    let period = execDesc.pointee.options.period
    switch period {
      case .loadPeriod, .constructorPeriod, .willFinishLaunchPeriod, .didFinishLaunchPeriod:
        return true
      case .loadViewPeriod, .viewDidLoadPeriod:
        let flags = execDesc.pointee.options.flags
        return targetClass != nil && !flags.contains(.inherit)
      default:
        return false
    }
  }
  
  public var objDispatchOnce: Bool {
    let period = execDesc.pointee.options.period
    return dispatchOnce && (period == .loadViewPeriod || period == .viewDidLoadPeriod)
  }
  
  public init(execDesc: UnsafePointer<WSExecutorDescriptor>) {
    self.execDesc = execDesc
    
    let name = execDesc.pointee.name.withMemoryRebound(to: UInt8.self, capacity: 1) { pointer in
      String(cString: pointer)
    }
    self.name = name
    
    let group = execDesc.pointee.options.group?.withMemoryRebound(to: UInt8.self, capacity: 1) { pointer in
      String(cString: pointer)
    }
    self.group = group
    
    let targetClass = execDesc.pointee.options.targetClass?.withMemoryRebound(to: UInt8.self, capacity: 1) { pointer in
      String(cString: pointer)
    }
    self.targetClass = targetClass
    if let targetClass = targetClass {
      self.targetClassType = objc_getClass(targetClass.withCString { strdup($0)! }) as? AnyClass
    } else {
      self.targetClassType = nil
    }
    
    let featureKey = NSMutableArray()
    if let items = UnsafeMutablePointer.init(mutating: execDesc.pointee.options.featureKey.items) {
      for i in 0..<execDesc.pointee.options.featureKey.count {
        let item = items.advanced(by: Int(i))
        let key = item.pointee.withMemoryRebound(to: UInt8.self, capacity: 1) {
          String(cString: $0)
        }
        featureKey.add(key)
      }
    }
    self.featureKey = featureKey
    
    let experiment = NSMutableArray()
    if let items = UnsafeMutablePointer.init(mutating: execDesc.pointee.options.experiment.items) {
      for i in 0..<execDesc.pointee.options.experiment.count {
        let item = items.advanced(by: Int(i))
        let key = item.pointee.key.withMemoryRebound(to: UInt8.self, capacity: 1) {
          String(cString: $0)
        }
        let group = item.pointee.group.withMemoryRebound(to: UInt8.self, capacity: 1) {
          String(cString: $0)
        }
        let experimentItem = WSExperimentItem()
        experimentItem.key = key
        experimentItem.group = group
        experiment.add(experimentItem)
      }
    }
    self.experiment = experiment
  }
  
  public func dispatchID(_ pointer: UnsafeRawPointer, triggerID: UInt) -> String {
    var dispatchID: String
    if dispatchOnce {
      dispatchID = "\(name)"
      if objDispatchOnce {
        dispatchID += "##\(pointer)"
      }
    } else {
      dispatchID = "\(name)"
      dispatchID += "##\(pointer)"
      let flags = execDesc.pointee.options.flags
      if !flags.contains(.once) {
        dispatchID += "##\(triggerID)"
      }
    }
    return dispatchID
  }
}
