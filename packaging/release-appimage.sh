#!/bin/sh
# Builds a release AppImage from the current commit.
#
#   packaging/release-appimage.sh [--output DIR] [--skip-tests]
#
# The build runs in a temporary copy of the committed files, so local changes
# and leftovers never end up in a release. It writes
# blood-control-VERSION-ARCH.AppImage and its .sha256 to DIR (default: dist).
#
# APPIMAGETOOL and APPIMAGE_RUNTIME use local files instead of the pinned
# downloads, which are kept in the cache directory.
set -eu

tool_version=1.9.1
runtime_version=20251108

die() { echo "error: $*" >&2; exit 1; }
step() { echo "==> $*"; }

output=dist
tests=yes
while [ $# -gt 0 ]; do
	case $1 in
		--output) [ $# -ge 2 ] || die "--output needs a directory"; output=$2; shift ;;
		--output=*) output=${1#*=} ;;
		--skip-tests) tests=no ;;
		-h|--help) sed -n '2,/^set /{/^set /d;s/^# \{0,1\}//;p;}' "$0"; exit 0 ;;
		*) die "unknown option $1, see --help" ;;
	esac
	shift
done
[ -n "$output" ] || die "--output needs a directory"

for command in git tar blood clang make msgfmt pkg-config curl sha256sum objdump unzip; do
	command -v "$command" >/dev/null 2>&1 || die "$command is not installed"
done

arch=$(uname -m)
case $arch in
	x86_64)
		tool_sum=ed4ce84f0d9caff66f50bcca6ff6f35aae54ce8135408b3fa33abfc3cb384eb0
		runtime_sum=2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d ;;
	aarch64)
		tool_sum=f0837e7448a0c1e4e650a93bb3e85802546e60654ef287576f46c71c126a9158
		runtime_sum=00cbdfcf917cc6c0ff6d3347d59e0ca1f7f45a6df1a428a0d6d8a78664d87444 ;;
	*) die "no AppImage tools are pinned for $arch" ;;
esac

mkdir -p "$output"
output=$(cd "$output" && pwd)
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
git rev-parse --verify -q HEAD >/dev/null || die "$root is not a git checkout"
commit=$(git rev-parse --short HEAD)
[ -z "$(git status --porcelain)" ] || echo "note: uncommitted changes are not part of this build" >&2

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
source="$work/source"
mkdir "$source"
git archive HEAD | tar -x -C "$source"
cd "$source"

# One version, everywhere it is shown.
version=$(sed -n 's/^ *version: "\(.*\)"$/\1/p' package.blood)
case $version in ''|*[!0-9A-Za-z.+-]*) die "no usable version in package.blood" ;; esac
grep -q "^priv fn version() -> str { \"$version\" }$" dialogs.blood || die "the About dialog does not show version $version"
grep -q "^version: '$version'$" packaging/snap.yaml || die "packaging/snap.yaml does not say version $version"
tag=$(git -C "$root" tag --points-at HEAD | grep -Fx "v$version" || true)
[ -n "$tag" ] || echo "note: this commit is not tagged v$version" >&2
name="blood-control-$version-$arch.AppImage"
step "Building $name from $commit"

# fetch FILE SUM URL: a pinned download, checked every time it is used.
cache="${XDG_CACHE_HOME:-$HOME/.cache}/blood-control/appimage"
fetch() {
	if ! echo "$2  $cache/$1" | sha256sum -c --status 2>/dev/null; then
		step "Downloading $1"
		mkdir -p "$cache"
		curl -fsSL --proto '=https' --retry 3 -o "$work/download" "$3"
		echo "$2  $work/download" | sha256sum -c --status || die "$1 does not match its checksum"
		mv "$work/download" "$cache/$1"
	fi
}
releases=https://github.com/AppImage
if [ -z "${APPIMAGETOOL:-}" ]; then
	file="appimagetool-$tool_version-$arch.AppImage"
	fetch "$file" "$tool_sum" "$releases/appimagetool/releases/download/$tool_version/appimagetool-$arch.AppImage"
	APPIMAGETOOL="$work/appimagetool"
	install -m755 "$cache/$file" "$APPIMAGETOOL"
fi
if [ -z "${APPIMAGE_RUNTIME:-}" ]; then
	file="runtime-$runtime_version-$arch"
	fetch "$file" "$runtime_sum" "$releases/type2-runtime/releases/download/$runtime_version/runtime-$arch"
	APPIMAGE_RUNTIME="$cache/$file"
fi

# Blood targets recent processors unless told otherwise. A release has to run
# on any of them.
export BLOOD_CPU=generic
SOURCE_DATE_EPOCH=$(git -C "$root" log -1 --format=%ct)
export SOURCE_DATE_EPOCH

make --no-print-directory build
if [ "$tests" = yes ]; then
	step "Testing"
	blood check
	blood test
fi

step "Packaging"
make --no-print-directory install PREFIX=/usr DESTDIR="$work/AppDir" >/dev/null
install -m755 packaging/AppRun "$work/AppDir/AppRun"
cp blood-control.desktop "$work/AppDir/io.github.rodrigotr04.bloodcontrol.desktop"
cp icons/hicolor/scalable/apps/io.github.rodrigotr04.bloodcontrol.svg "$work/AppDir/"
# The tools are AppImages themselves. Unpacking them works without FUSE.
APPIMAGE_EXTRACT_AND_RUN=1 ARCH=$arch VERSION=$version "$APPIMAGETOOL" --no-appstream \
	--runtime-file "$APPIMAGE_RUNTIME" "$work/AppDir" "$work/$name" >"$work/log" 2>&1 || { cat "$work/log" >&2; die "appimagetool failed"; }

step "Trying it out"
chmod 755 "$work/$name"
APPIMAGE_EXTRACT_AND_RUN=1 timeout 60 "$work/$name" --snapshot >"$work/snapshot" 2>"$work/log" || { cat "$work/log" >&2; die "the AppImage does not run"; }
grep -q '^CPU ' "$work/snapshot" || die "the AppImage reports no CPU"
glibc=$(objdump -T "$work/AppDir/usr/libexec/blood-control/blood-control" "$work/AppDir/usr/lib/blood-control/libwgpu_native.so" | grep -o 'GLIBC_[0-9.]*' | sort -Vu | tail -1)

(cd "$work" && sha256sum "$name" >"$name.sha256")
mv "$work/$name" "$work/$name.sha256" "$output/"
step "Done"
echo "$output/$name"
echo "Needs a Vulkan driver and glibc ${glibc#GLIBC_} or newer on the user's system."
