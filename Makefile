.DEFAULT_GOAL := build
.PHONY: build prepare test run clean
build/lib/libbc-nvtop.a: $(wildcard vendor/nvtop/* vendor/nvtop/patches/*)
	sh vendor/nvtop/build.sh
prepare: build/lib/libbc-nvtop.a
# The program itself is build/control. ./control starts it with the graphics
# library that Blood's ui package draws with.
build: prepare translations
	sh vendor/wgpu/with.sh blood build -o build/control
	install -m755 packaging/run control
test: prepare
	blood test
run: build
	./control
clean:
	rm -f control
	rm -rf build

PREFIX ?= $(HOME)/.local
.PHONY: install
install: build
	install -Dm755 packaging/launch "$(DESTDIR)$(PREFIX)/bin/blood-control"
	install -Dm755 build/control "$(DESTDIR)$(PREFIX)/libexec/blood-control/blood-control"
	install -Dm755 "$$(sh vendor/wgpu/fetch.sh)/lib/libwgpu_native.so" "$(DESTDIR)$(PREFIX)/lib/blood-control/libwgpu_native.so"
	install -Dm644 vendor/wgpu/LICENSE "$(DESTDIR)$(PREFIX)/share/licenses/blood-control/wgpu-native"
	install -Dm755 vendor/magpie/blood-control-setup "$(DESTDIR)$(PREFIX)/libexec/blood-control/blood-control-setup"
	# The window carries this name, and the desktop finds its icon by it.
	install -Dm644 blood-control.desktop "$(DESTDIR)$(PREFIX)/share/applications/io.github.rodrigotr04.bloodcontrol.desktop"
	install -d "$(DESTDIR)$(PREFIX)/share/icons"
	cp -R icons/. "$(DESTDIR)$(PREFIX)/share/icons/"
	install -Dm644 COPYING "$(DESTDIR)$(PREFIX)/share/licenses/blood-control/COPYING"
	install -Dm644 vendor/app-rummage/LICENSE "$(DESTDIR)$(PREFIX)/share/licenses/blood-control/app-rummage"
	install -Dm644 vendor/nvtop/COPYING "$(DESTDIR)$(PREFIX)/share/licenses/blood-control/NVTOP"
	install -Dm644 packaging/io.github.rodrigotr04.bloodcontrol.metainfo.xml "$(DESTDIR)$(PREFIX)/share/metainfo/io.github.rodrigotr04.bloodcontrol.metainfo.xml"
	install -d "$(DESTDIR)$(PREFIX)/share/locale"
	cp -R build/locale/. "$(DESTDIR)$(PREFIX)/share/locale/"

.PHONY: translations
translations:
	@set -e; for lang in $$(cat po/LINGUAS); do \
		dir=build/locale/$$lang/LC_MESSAGES; mkdir -p $$dir; \
		msgfmt "po/$$lang.po" -o "$$dir/blood-control.mo"; done

APPIMAGETOOL ?= appimagetool
MKSQUASHFS ?= mksquashfs
.PHONY: appimage flatpak snap
appimage: build
	$(MAKE) install PREFIX=/usr DESTDIR="$(CURDIR)/build/AppDir"
	install -Dm755 packaging/AppRun build/AppDir/AppRun
	cp blood-control.desktop build/AppDir/io.github.rodrigotr04.bloodcontrol.desktop
	cp icons/hicolor/scalable/apps/io.github.rodrigotr04.bloodcontrol.svg build/AppDir/io.github.rodrigotr04.bloodcontrol.svg
	ARCH=$$(uname -m) $(APPIMAGETOOL) --no-appstream build/AppDir build/blood-control.AppImage
flatpak: build
	sh packaging/flatpak.sh
snap: build
	$(MAKE) install PREFIX=/usr DESTDIR="$(CURDIR)/build/snap"
	install -Dm644 packaging/snap.yaml build/snap/meta/snap.yaml
	install -Dm644 blood-control.desktop build/snap/meta/gui/blood-control.desktop
	install -Dm644 icons/hicolor/scalable/apps/io.github.rodrigotr04.bloodcontrol.svg build/snap/meta/gui/icon.svg
	$(MKSQUASHFS) build/snap build/blood-control.snap -noappend -comp xz -no-xattrs -all-root
