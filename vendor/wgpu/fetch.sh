#!/bin/sh
# Prints the directory with wgpu-native, the library that Blood's ui package
# draws with. Downloads the pinned release once and checks it on every use.
set -eu
version=v29.0.1.1
arch=$(uname -m)
case $arch in
	x86_64) sum=95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a ;;
	aarch64) sum=015fcdf1dbae82e614a783cc38017e5399ae0927a889fe9b69c9b664bc61b47a ;;
	*) echo "error: no wgpu-native is pinned for $arch" >&2; exit 1 ;;
esac
cache="${XDG_CACHE_HOME:-$HOME/.cache}/blood-control/wgpu"
file="$cache/wgpu-$version-$arch.zip"
dir="$cache/$version-$arch"
mkdir -p "$cache"
if ! echo "$sum  $file" | sha256sum -c --status 2>/dev/null; then
	echo "Downloading wgpu-native $version" >&2
	curl -fsSL --proto '=https' --retry 3 -o "$file.part" "https://github.com/gfx-rs/wgpu-native/releases/download/$version/wgpu-linux-$arch-release.zip"
	echo "$sum  $file.part" | sha256sum -c --status || { echo "error: wgpu-native does not match its checksum" >&2; exit 1; }
	mv "$file.part" "$file"
fi
if ! [ -f "$dir/ready" ]; then
	unzip -qo "$file" 'include/*' lib/libwgpu_native.so -d "$dir"
	touch "$dir/ready"
fi
echo "$dir"
