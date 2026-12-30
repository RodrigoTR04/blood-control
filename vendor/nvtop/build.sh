#!/bin/sh
set -eu
root=$(pwd)
vendor="$root/vendor/nvtop"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
echo "4b9a706b0cb78d0039b59fa1bd6c9ab21b180e3439929a8358e274c7e693b6c6  $vendor/source.tar.gz" | sha256sum -c -
tar -xzf "$vendor/source.tar.gz" --strip-components=1
while read -r patch; do git apply --whitespace=nowarn "$vendor/$patch"; done < "$vendor/series"
flags=$(pkg-config --cflags gbm libudev libdrm)
clang -x c -std=gnu11 -fsyntax-only -Iinclude "$vendor/layout.h"
# Match Magpie's Linux extraction build. No terminal UI or Rust components.
xargs -P 4 -n 1 clang -O2 -fPIC -DUSING_LIBUDEV -D_GNU_SOURCE -Isrc -Iinclude $flags -Wno-pointer-sign -Wno-return-type -c < "$vendor/sources"
ar rcs libmc-nvtop.a ./*.o
install -Dm644 libmc-nvtop.a "$root/build/lib/libmc-nvtop.a"
