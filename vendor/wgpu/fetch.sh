#!/bin/sh
# Prints the directory with wgpu-native, the library that Blood's ui package
# draws with. Downloads the pinned release once. The library itself is checked
# on every use, not only the archive it came from.
set -eu
version=v29.0.1.1
arch=$(uname -m)
case $arch in
	x86_64)
		sum=95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a
		library=be0d8270dd9d78e1039eeb413ee21be8a89776a752e56d6b0f57eefbbc2d749c ;;
	aarch64)
		sum=015fcdf1dbae82e614a783cc38017e5399ae0927a889fe9b69c9b664bc61b47a
		library=51d8a711c9a687f824712c42a206800b69f14eff8667a88f2f86936cdef0ebd0 ;;
	*) echo "error: no wgpu-native is pinned for $arch" >&2; exit 1 ;;
esac
cache="${XDG_CACHE_HOME:-$HOME/.cache}/blood-control/wgpu"
file="$cache/wgpu-$version-$arch.zip"
dir="$cache/$version-$arch"

matches() { echo "$1  $2" | sha256sum -c --status 2>/dev/null; }

if ! matches "$library" "$dir/lib/libwgpu_native.so" || ! [ -f "$dir/include/webgpu/wgpu.h" ]; then
	mkdir -p "$cache"
	# One at a time. Whoever waited finds the work done.
	exec 9>"$cache/lock"
	flock 9
fi
if ! matches "$library" "$dir/lib/libwgpu_native.so" || ! [ -f "$dir/include/webgpu/wgpu.h" ]; then
	if ! matches "$sum" "$file"; then
		echo "Downloading wgpu-native $version" >&2
		trap 'rm -f "$file.$$"' EXIT
		curl -fsSL --proto '=https' --retry 3 -o "$file.$$" "https://github.com/gfx-rs/wgpu-native/releases/download/$version/wgpu-linux-$arch-release.zip"
		matches "$sum" "$file.$$" || { echo "error: wgpu-native does not match its checksum" >&2; exit 1; }
		mv "$file.$$" "$file"
	fi
	unzip -qo "$file" 'include/*' lib/libwgpu_native.so -d "$dir"
	matches "$library" "$dir/lib/libwgpu_native.so" || { echo "error: the unpacked wgpu-native does not match its checksum" >&2; exit 1; }
fi
echo "$dir"
