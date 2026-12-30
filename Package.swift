// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "ZaminSDK", platforms: [.iOS(.v15), .macOS(.v12)],
 products: [.library(name: "ZaminSDK", targets: ["ZaminSDK"])],
 targets: [.target(name: "ZaminSDK", path: ".", exclude: ["README.md", "LICENSE"], sources: ["Zamin.swift", "ZaminPush.swift"])])
