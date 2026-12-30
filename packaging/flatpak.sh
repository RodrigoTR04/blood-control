#!/bin/sh
set -eu
id=io.github.rodrigotr04.bloodcontrol
runtime=${FREEDESKTOP_RUNTIME:-25.08}
out="$PWD/build"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
flatpak build-init "$work/app" "$id" org.freedesktop.Platform org.freedesktop.Platform "$runtime"
make install PREFIX=/app DESTDIR="$work/stage"
cp -r "$work/stage/app/." "$work/app/files/"
install -Dm755 packaging/flatpak-launch "$work/app/files/bin/launch"
flatpak build-finish "$work/app" --command=launch --talk-name=org.freedesktop.Flatpak
flatpak build-export "$work/repo" "$work/app"
flatpak build-bundle "$work/repo" "$out/blood-control.flatpak" "$id"
