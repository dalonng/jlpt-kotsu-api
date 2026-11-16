// swift-tools-version: 6.4
import PackageDescription

let package = Package(
  name: "JLPTKotsuAPI",
  platforms: [.macOS("26.2")],
  products: [
    .executable(name: "jlpt-api", targets: ["Run"]),
    .library(name: "App", targets: ["App"]),
  ],
  dependencies: [
    .package(
      url: "https://github.com/vapor/vapor.git", exact: "5.0.0-beta.4", traits: ["MacroRouting"]),
    .package(url: "https://github.com/apple/swift-log.git", from: "1.14.0"),
    .package(url: "https://github.com/swift-server/swift-service-lifecycle.git", from: "2.6.3"),
    .package(url: "https://github.com/apple/swift-http-types.git", from: "1.7.0"),
    .package(url: "https://github.com/apple/swift-configuration.git", from: "1.0.0"),
  ],
  targets: [
    .target(
      name: "App",
      dependencies: [
        .product(name: "Vapor", package: "vapor"),
        .product(name: "VaporMacros", package: "vapor"),
        .product(name: "Logging", package: "swift-log"),
        .product(name: "ServiceLifecycle", package: "swift-service-lifecycle"),
        .product(name: "HTTPTypes", package: "swift-http-types"),
        .product(name: "Configuration", package: "swift-configuration"),
      ]),
    .executableTarget(
      name: "Run", dependencies: ["App", .product(name: "Vapor", package: "vapor")]),
    .testTarget(
      name: "AppTests",
      dependencies: [
        "App", .product(name: "VaporTesting", package: "vapor"),
        .product(name: "HTTPTypes", package: "swift-http-types"),
      ],
      resources: [.copy("Fixtures")]
    ),
  ],
  swiftLanguageModes: [.v6]
)
