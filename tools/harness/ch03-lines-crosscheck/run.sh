#!/bin/sh
# Checks that the JS line rasterizers used by the book's widgets (book/.vitepress/theme/lib/lines.mjs)
# paint exactly the same pixels as the Swift code of chapter 3, for every segment in a 24x16 grid.
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
work="$root/build/ch03-lines-crosscheck"
mkdir -p "$work"
swiftc -O -o "$work/cross" "$root"/code/ch03/KraskaEngine/Sources/Raster/*.swift "$here/main.swift"
"$work/cross" > "$work/swift.txt"
node "$here/lines.mjs" > "$work/js.txt"
cmp "$work/swift.txt" "$work/js.txt" && echo "JS and Swift agree on $(wc -l < "$work/swift.txt" | tr -d ' ') segments"
