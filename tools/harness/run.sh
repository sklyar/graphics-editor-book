#!/bin/sh
# Compiles a chapter's app sources (without the @main file) together with a harness script and runs
# it. Used to check views offscreen: send synthetic events, render the view into a PNG.
# Usage: tools/harness/run.sh chNN path/to/harness.swift [args...]
set -eu
root="$(cd "$(dirname "$0")/../.." && pwd)"
ch="$1"; script="$2"; shift 2
work="$root/build/harness-$ch"
rm -rf "$work/Sources"; mkdir -p "$work/Sources/Harness"
for f in "$root/code/$ch/Kraska/"*.swift; do
  case "$(basename "$f")" in KraskaApp.swift) ;; *) ln -s "$f" "$work/Sources/Harness/" ;; esac
done
cp "$script" "$work/Sources/Harness/main.swift"
cat > "$work/Package.swift" <<PKG
// swift-tools-version: 6.2
import PackageDescription
import Foundation
let package = Package(name: "Harness", platforms: [.macOS(.v26)],
  dependencies: [.package(path: "$root/code/$ch/KraskaEngine")],
  targets: [.executableTarget(name: "Harness",
    dependencies: [.product(name: "Raster", package: "KraskaEngine")] + (FileManager.default.fileExists(atPath: "$root/code/$ch/KraskaEngine/Sources/RasterPlatform") ? [.product(name: "RasterPlatform", package: "KraskaEngine")] : []),
    swiftSettings: [.defaultIsolation(MainActor.self)])])
PKG
# A failed build must stop the script, not run an old binary.
rm -f "$work/.build/debug/Harness"
(cd "$work" && swift build -q)
"$work/.build/debug/Harness" "$@"
