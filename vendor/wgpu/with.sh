#!/bin/sh
# Runs a command that can compile against the pinned wgpu-native. Blood accepts
# headers for its packages only from the system, so the command sees the
# download on top of /usr/local, in a mount namespace of its own.
set -eu
dir=$(sh "$(dirname "$0")/fetch.sh")
if ! unshare -rm true 2>/dev/null; then
	if cmp -s "$dir/include/webgpu/wgpu.h" /usr/local/include/webgpu/wgpu.h && cmp -s "$dir/include/webgpu/webgpu.h" /usr/local/include/webgpu/webgpu.h && cmp -s "$dir/lib/libwgpu_native.so" /usr/local/lib/libwgpu_native.so; then exec "$@"; fi
	echo "error: this system does not allow user namespaces. Copy $dir/include and $dir/lib to /usr/local first." >&2
	exit 1
fi
# An overlay keeps what is installed in /usr/local visible. Where it is not
# available, the download takes the place of /usr/local. The path is given as
# the current directory because mount options cannot hold every character.
exec unshare -rm sh -ec '
	here=$PWD
	cd "$1"
	mount -t overlay overlay -o lowerdir=.:/usr/local /usr/local 2>/dev/null || mount --bind . /usr/local
	cd "$here"
	shift
	exec "$@"' sh "$dir" "$@"
