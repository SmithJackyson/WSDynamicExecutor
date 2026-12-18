// swift-tools-version: 6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription
import CompilerPluginSupport

let package = Package(
  name: "WSDynamicExecutor",
  platforms: [
    .iOS(.v15),
    .macOS(.v12)
  ],
  products: [
    .library(
      name: "WSDynamicExecutor",
      type: .dynamic,
      targets: ["WSDynamicExecutor"]
    ),
    .library(
      name: "WSSwiftRegisterExecutor",
      type: .dynamic,
      targets: ["WSSwiftRegisterExecutor"]
    ),
  ],
  dependencies: [
    .package(url: "https://github.com/swiftlang/swift-syntax.git", from: "604.0.0-latest"),
    .package(url: "https://github.com/SmithJackyson/WSExecutorCore.git", from: "0.0.1"),
//    .package(name: "WSExecutorCore", path: "../WSExecutorCore")
  ],
  targets: [
    .target(
      name: "WSDynamicExecutor",
      dependencies: [
        "WSSwiftDynamicExecutor",
        .product(name: "WSExecutorCore", package: "WSExecutorCore"),
      ],
      path: "WSDynamicExecutor/Sources",
      publicHeadersPath: "public",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency"),
      ],
    ),
    .target(
      name: "WSSwiftDynamicExecutor",
      dependencies: [
        .product(name: "WSExecutorCore", package: "WSExecutorCore"),
      ],
      path: "WSDynamicExecutor/SwiftSources/internal",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency"),
      ],
    ),


    .macro(
      name: "WSSwiftRegisterExecutorMacros",
      dependencies: [
        .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
        .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
        .product(name: "SwiftSyntax", package: "swift-syntax"),
        .product(name: "SwiftSyntaxBuilder", package: "swift-syntax"),
        .product(name: "WSStaticExecutorCore", package: "WSExecutorCore")
      ],
      path: "WSSwiftRegisterExecutor/Sources/WSSwiftRegisterExecutorMacros",
    ),
    .target(
      name: "WSSwiftRegisterExecutor",
      dependencies: [
        "WSSwiftRegisterExecutorMacros",
        .product(name: "WSExecutorCore", package: "WSExecutorCore"),
      ],
      path: "WSSwiftRegisterExecutor/Sources/WSSwiftRegisterExecutor",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency"),
      ],
    ),
    .testTarget(
      name: "WSSwiftRegisterExecutorTests",
      dependencies: [
        "WSSwiftRegisterExecutorMacros",
        .product(name: "SwiftSyntaxMacrosTestSupport", package: "swift-syntax"),
      ],
      path: "WSSwiftRegisterExecutor/WSSwiftRegisterExecutorTests",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency"),
      ],
    ),
  ]
)
