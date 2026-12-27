// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "QingJie",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "QingJie", targets: ["QingJie"])
    ],
    targets: [
        .executableTarget(
            name: "QingJie",
            path: "Sources/QingJie"
        )
    ]
)
