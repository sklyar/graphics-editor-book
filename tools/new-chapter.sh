#!/bin/sh
# Creates code/chNN as a copy of the previous snapshot, with region markers removed.
# Usage: tools/new-chapter.sh 04
set -eu
cd "$(dirname "$0")/.."
n=$(printf "%02d" "$((10#$1))")
prev=$(printf "%02d" "$((10#$1 - 1))")
src="code/ch$prev"
dst="code/ch$n"
[ -d "$src" ] || { echo "no $src" >&2; exit 1; }
[ -e "$dst" ] && { echo "$dst already exists" >&2; exit 1; }
rsync -a --exclude '.build' --exclude '.swiftpm' --exclude 'xcuserdata' --exclude '*.xcuserstate' "$src/" "$dst/"
find "$dst" \( -name '*.swift' -o -name '*.metal' \) -print0 |
  xargs -0 sed -i '' -E '/^[[:space:]]*\/\/[<>][[:space:]]*[A-Za-z0-9_.-]+[[:space:]]*$/d'
echo "created $dst from $src"
