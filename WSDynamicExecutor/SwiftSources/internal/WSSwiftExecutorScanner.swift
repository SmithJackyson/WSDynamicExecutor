//
//  WSSwiftExecutorScanner.swift
//  WSDynamicExecutor
//
//  Created by SmithJackyson on 2026/11/23.
//

import WSExecutorCore
import WSSwiftExecutorCore
import MachO

@objcMembers
public class WSSwiftExecutorScanner: NSObject {
  
  public static func loadExecutorsInImage(_ header: UnsafePointer<mach_header_64>) -> [NSNumber: [WSExecutorTask]] {
    var groupTasks: [NSNumber: [WSExecutorTask]] = [:]
    var sectionSize: UInt = 0
    let sectionData = "__DATA_CONST".withCString { segmentName in
      "__ws_swift_exec".withCString { sectionName in
        getsectiondata(header, segmentName, sectionName, &sectionSize)
      }
    }
    guard let sectionData = sectionData, sectionSize > 0 else {
      return groupTasks
    }
    
    let size = UInt(MemoryLayout<WSSwiftExecutorDescriptor>.stride)
    guard sectionSize % size == 0 else {
      assert(false, "[WSDynamicExecutor]: swift section data is missing")
      return groupTasks
    }
    
    let sectionPointer = UnsafeMutableRawPointer(sectionData)
    let count = sectionSize / UInt(size)
    
    let descriptorBuffer = UnsafeMutablePointer<WSExecutorDescriptor>.allocate(capacity: Int(count))
    var position = 0
    
    for i in 0..<count {
      let offset = i * size
      let curPointer = sectionPointer.advanced(by: Int(offset))
      let tuplePointer = curPointer.bindMemory(
        to: WSSwiftExecutorDescriptor.self,
        capacity: 1
      )
      let descriptor = convert(tuplePointer.pointee)
      let slot = descriptorBuffer.advanced(by: position)
      slot.initialize(to: descriptor)
      position += 1
      
      let task = WSExecutorTask(execDesc: slot.pointee)
      let key = NSNumber(value: descriptor.options.period.rawValue)
      var tasks = groupTasks[key] ?? []
      tasks.append(task)
      groupTasks[key] = tasks
    }
    return groupTasks
  }
  
  private static func convert(_ swiftDescriptor: WSSwiftExecutorDescriptor) -> WSExecutorDescriptor {
    let name = swiftDescriptor.name()
    let period = WSExecutorPeriod(rawValue: swiftDescriptor.options.period)!
    let priority = swiftDescriptor.options.priority
    let group = swiftDescriptor.options.group()
    let targetClass = swiftDescriptor.options.targetClass()
    let flag = WSExecutorFlag(rawValue: swiftDescriptor.options.flag)
    let dependencies = swiftDescriptor.dependencies()
    let condition = WSExecutorCondition(rawValue: swiftDescriptor.options.condition)
    let featureKey = swiftDescriptor.options.featureKey()
    let experiment = swiftDescriptor.options.experiment()
    let retryCount = swiftDescriptor.options.retryCount
    let retryDelayTime = swiftDescriptor.options.retryDelayTime
    let disable = swiftDescriptor.options.disable
    
    let descriptor = WSExecutorDescriptor(
      name: name,
      options: WSExecutorOptions(
        period: period,
        priority: priority,
        group: group,
        targetClass: targetClass,
        delayTime: swiftDescriptor.options.delayTime,
        timeout: swiftDescriptor.options.timeout,
        flag: flag,
        condition: condition,
        featureKey: WSExecutorStringList(items: featureKey.items, count: featureKey.count),
        experiment: WSExecutorExperimentList(items: experiment.items, count: experiment.count),
        retryCount: retryCount,
        retryDelayTime: retryDelayTime,
        disable: disable,
      ),
      dependencies: dependencies,
      executor: swiftDescriptor.executor
    )
    return descriptor
  }
}
