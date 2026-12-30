#!/bin/sh
# Runs a command that can compile against wgpu-native. Blood accepts headers
# for its packages only from the system. If the library is not installed in
# /usr/local, the command sees it there, in a mount namespace of its own.
set -eu
if [ -f /usr/local/include/webgpu/wgpu.h ] || [ -f /usr/include/webgpu/wgpu.h ]; then exec "$@"; fi
dir=$(sh "$(dirname "$0")/fetch.sh")
if ! unshare -rm true 2>/dev/null; then
	echo "error: this system does not allow user namespaces. Copy $dir/include and $dir/lib to /usr/local instead." >&2
	exit 1
fi
exec unshare -rm sh -c 'mount --bind "$1" /usr/local && shift && exec "$@"' sh "$dir" "$@"
