// swift-tools-version: 5.9
import PackageDescription

// The same domain source and XCTest cases run on macOS without a simulator.
let package = Package(
    name: "FinlyCore",
    platforms: [.macOS(.v13)],
    products: [.library(name: "FinlyCore", targets: ["FinlyCore"])],
    targets: [
        .target(name: "FinlyCore", path: "Finly/Core"),
        .testTarget(name: "FinlyCoreTests", dependencies: ["FinlyCore"], path: "FinlyTests",
                    exclude: ["AuthViewModelTest.swift"], sources: ["FinanceTests.swift"])
    ]
)
