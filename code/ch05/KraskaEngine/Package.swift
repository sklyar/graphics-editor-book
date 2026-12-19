// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "KraskaEngine",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "Raster", targets: ["Raster"]),
        .library(name: "RasterPlatform", targets: ["RasterPlatform"]),
    ],
    targets: [
        .target(
            name: "Raster",
            // Движок всегда собирается с оптимизацией, даже в Debug:
            // без неё циклы по пикселям медленнее в десятки, а то и в сотни раз.
            swiftSettings: [.unsafeFlags(["-O"], .when(configuration: .debug))]
        ),
        // Мосты к фреймворкам Apple: CGImage, файлы изображений.
        .target(
            name: "RasterPlatform",
            dependencies: ["Raster"],
            swiftSettings: [.unsafeFlags(["-O"], .when(configuration: .debug))]
        ),
        .testTarget(
            name: "RasterTests",
            dependencies: ["Raster", "RasterPlatform"],
            // Эталонные картинки тесты читают прямо из исходников, это не ресурсы пакета.
            exclude: ["Golden"]
        ),
    ]
)
