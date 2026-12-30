.DEFAULT_GOAL := build
.PHONY: build prepare test run clean
build/lib/libmc-nvtop.a: $(wildcard vendor/nvtop/* vendor/nvtop/patches/*)
	sh vendor/nvtop/build.sh
prepare: build/lib/libmc-nvtop.a
	@mkdir -p build/lib
	@for lib in gio-2.0.so.0 gtk-4.so.1 adwaita-1.so.0 glib-2.0.so.0 gobject-2.0.so.0; do \
		path=$$(ldconfig -p | awk -v name="lib$$lib" '$$1 == name {print $$NF; exit}'); \
		test -n "$$path" || { echo "Missing $$lib"; exit 1; }; \
		printf "INPUT ( %s )\n" "$$path" > "build/lib/lib$${lib%.?}"; done
build: prepare translations
	blood build -o control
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
	install -Dm755 control "$(DESTDIR)$(PREFIX)/bin/blood-control"
	install -Dm755 vendor/magpie/missioncenter-magpie-setup-linux "$(DESTDIR)$(PREFIX)/libexec/blood-control/missioncenter-magpie-setup-linux"
	install -Dm644 blood-control.desktop "$(DESTDIR)$(PREFIX)/share/applications/io.missioncenter.Blood.desktop"
	install -d "$(DESTDIR)$(PREFIX)/share/icons"
	cp -R icons/. "$(DESTDIR)$(PREFIX)/share/icons/"
	install -Dm644 COPYING "$(DESTDIR)$(PREFIX)/share/licenses/blood-control/COPYING"
	install -Dm644 vendor/app-rummage/LICENSE "$(DESTDIR)$(PREFIX)/share/licenses/blood-control/app-rummage"
	install -Dm644 vendor/nvtop/COPYING "$(DESTDIR)$(PREFIX)/share/licenses/blood-control/NVTOP"
	install -Dm644 packaging/io.missioncenter.Blood.metainfo.xml "$(DESTDIR)$(PREFIX)/share/metainfo/io.missioncenter.Blood.metainfo.xml"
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
	cp blood-control.desktop build/AppDir/io.missioncenter.Blood.desktop
	cp icons/hicolor/scalable/apps/io.missioncenter.Blood.svg build/AppDir/io.missioncenter.Blood.svg
	ARCH=$$(uname -m) $(APPIMAGETOOL) --no-appstream build/AppDir build/blood-control.AppImage
flatpak: build
	sh packaging/flatpak.sh
snap: build
	$(MAKE) install PREFIX=/usr DESTDIR="$(CURDIR)/build/snap"
	install -Dm644 packaging/snap.yaml build/snap/meta/snap.yaml
	install -Dm644 blood-control.desktop build/snap/meta/gui/blood-control.desktop
	install -Dm644 icons/hicolor/scalable/apps/io.missioncenter.Blood.svg build/snap/meta/gui/icon.svg
	$(MKSQUASHFS) build/snap build/blood-control.snap -noappend -comp xz -no-xattrs -all-root
