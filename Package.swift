// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "nist-fips-197",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "NIST FIPS 197", targets: ["NIST FIPS 197"])
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/nist-fips", branch: "main"),
        .package(url: "https://github.com/rule-codes/cpu", branch: "main"),
    ],
    targets: [
        .target(
            name: "NIST FIPS 197",
            dependencies: [
                .product(name: "NIST FIPS", package: "nist-fips"),
                .product(name: "CPU", package: "cpu"),
            ]
        ),
        .testTarget(
            name: "NIST FIPS 197 Tests",
            dependencies: [
                .target(name: "NIST FIPS 197")
            ],
            exclude: ["Fixtures"]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
