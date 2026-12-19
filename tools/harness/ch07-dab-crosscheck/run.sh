#!/bin/sh
# Checks that the JS dab coverage used by the book's widgets (book/.vitepress/theme/lib/brush.mjs)
# gives bit-for-bit the same coverage as Bitmap.stamp of chapter 7.
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
work="$root/build/ch07-dab-crosscheck"
mkdir -p "$work"
swiftc -O -o "$work/cross" "$root"/code/ch07/KraskaEngine/Sources/Raster/*.swift "$here/main.swift"
"$work/cross" > "$work/swift.txt"
node "$here/brush.mjs" > "$work/js.txt"
cmp "$work/swift.txt" "$work/js.txt" && echo "JS and Swift agree on $(wc -l < "$work/swift.txt" | tr -d ' ') dabs"
