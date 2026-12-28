// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "hull",
    platforms: [.macOS(.v27), .iOS(.v27), .tvOS(.v27), .watchOS(.v27), .visionOS(.v27)],
    products: [.library(name: "Hull", targets: ["Hull"])],
    traits: [.trait(name: "Mesh", description: "Mesh integration")],
    dependencies: [
        .package(url: "https://github.com/rule-codes/mesh", branch: "main"),
        .package(url: "https://github.com/rule-codes/point", branch: "main"),
        .package(url: "https://github.com/rule-codes/polygon", branch: "main"),
        .package(url: "https://github.com/rule-codes/random", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/segment",
            branch: "main",
            traits: [.trait(name: "Point", condition: .when(traits: ["Mesh"]))]
        ),
        .package(url: "https://github.com/rule-codes/vector", branch: "main"),
    ],
    targets: [
        .target(
            name: "Hull",
            dependencies: [
                .product(name: "Mesh", package: "mesh", condition: .when(traits: ["Mesh"])),
                .product(name: "Point", package: "point"),
                .product(name: "Polygon", package: "polygon"),
                .product(name: "Segment", package: "segment"),
                .product(name: "Vector", package: "vector"),
            ]
        ),
        .testTarget(
            name: "Hull Tests",
            dependencies: [
                .target(name: "Hull"),
                .product(name: "Random", package: "random"),
            ]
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
