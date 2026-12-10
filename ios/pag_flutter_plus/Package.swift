// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "pag_flutter_plus",
    platforms: [
        .iOS("15.0")
    ],
    products: [
        .library(name: "pag-flutter-plus", targets: ["pag_flutter_plus"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
        .package(url: "https://github.com/libpag/pag-ios.git", exact: "4.5.106")
    ],
    targets: [
        .target(
            name: "pag_flutter_plus",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
                .product(name: "libpag", package: "pag-ios")
            ]
        )
    ]
)
