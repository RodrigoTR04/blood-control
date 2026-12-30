# Mission Center in Blood

A Linux desktop system monitor written in [Blood](https://github.com/anomalyco/blood). The application calls GTK 4 and libadwaita through Blood's native FFI. It reads Linux procfs and sysfs directly and uses system tools for additional device information and service management.

This independent port follows [Mission Center at 480f2c0](https://gitlab.com/mission-center-devs/mission-center/-/tree/480f2c0c82439e9d026717f2b0368e492e4e0674). The application code is new. The icons, translations and GPL license text come from Mission Center. Application detection is ported from its app-rummage library, see [the license](vendor/app-rummage/LICENSE). Copyright belongs to the respective contributors. Distributed under GPL-3.0-or-later, see [COPYING](COPYING).

## Build and run

Use Linux with glibc 2.36 or newer for the pidfd functions, Blood 0.0.26, Clang 16+, GNU Make and ldconfig. Install the GTK 4.14, libadwaita 1.6 and GLib runtime libraries or newer. The Makefile generates linker scripts in `build/lib` from the system library cache. Run `make prepare` before invoking Blood directly on a new checkout.

```sh
make
./control
./control --snapshot
```

The snapshot option samples twice and prints a summary, including the running applications and their PIDs, without opening a display. Run `make install` to install the executable, desktop launcher, icon and license under `~/.local`. Set `PREFIX` and `DESTDIR` to override the installation paths. Include the installation's bin directory on your PATH.

## Using the monitor

- **Performance** charts CPU, memory, drives, networks, GPUs, NPUs, fans and batteries. The right panel lists current readings. A solid or dashed marker beside a reading matches its trace. The pencil above the device list reorders and hides devices, also by dragging.
- **Apps** lists running desktop applications by the same rules as upstream, followed by all processes. An application is a visible desktop entry. It counts as running when its systemd unit has processes, or when a process runs the executable that its entry launches. Its numbers cover the whole process subtree. Hidden entries, such as autostarted helpers, only appear as processes. New and changed entries are noticed right away. The process list starts below the first process, so it leaves out the service manager itself and kernel threads. CPU usage counts 100% per fully occupied logical CPU unless scaled to the core count in Preferences.
- **Services** lists user and system services, sockets and mounts from systemd, or OpenRC services, with their processes nested below. The buttons above the table filter by state.
- Right-click a graph to change what the CPU, memory and GPU pages plot. Drives with SMART support show their attributes through UDisks. If a drive cannot be ejected, a dialog lists the programs that keep it busy.
- Click a column title to sort. Drag it to reorder. **View** switches the tree and picks columns. Right-click a row for every action, double-click it for details.
- **Summary View** in the main menu shrinks the window to the device list. Hold Ctrl to pause updates. The menu lists the other shortcuts.

Preferences are stored under `$XDG_CONFIG_HOME/blood-control` or `~/.config/blood-control`.

The title bar follows the desktop. Where the window manager draws title bars, such as on KDE Plasma or Xfce, the window uses its theme and buttons. Elsewhere, such as on GNOME, the buttons sit inside the window in the order set there. On Wayland this depends on what the compositor offers GTK, and `GTK_CSD` is honoured. Tiling window managers often draw frames without buttons. Preferences, General, Title Bar can keep the buttons inside the window instead.

Actions that stop, pause or disable something ask for confirmation. Process signals use pidfds and a start-time check, and a group that changed while the prompt was open is left alone. System services go through polkit, which may ask for your password. Eject unmounts a removable drive and powers it off through UDisks.

Drive, network and battery details come from UDisks, NetworkManager and UPower over D-Bus, with sysfs as the fallback. Fan readings can be corrected with files in `~/.config/missioncenter/fans/<chip>/`, as upstream does.

For more readings install NetHogs, iproute2, iw, lsblk, smartctl and vendor tools such as nvidia-smi. Without NetHogs, per-process network usage comes from TCP socket counters and misses UDP and short connections. Access restrictions can hide readings, particularly SMART reports and other users' I/O. The application never invokes sudo.

Service states refresh every four seconds, because listing units is expensive for systemd itself.

## Code layout

Samplers live in `linux`, `devices`, `hardware`, `accounting`, `sharing`, `desktop`, `bus`, `nvtop` and `tasks`. They describe devices as text facts, which `facts.blood` turns into widgets. `table` and `rows` drive the virtualized process and service tables, `performance` and `charts` the graphs. `main` runs the window while two worker tasks take the samples.

## Verification and limitations

```sh
make test
blood check
blood lint
make build
desktop-file-validate blood-control.desktop
```

`make appimage`, `make flatpak` and `make snap` build packages. Tested on x86-64 Linux with AMD graphics and systemd, with the interface driven under Xvfb. NVIDIA, Intel and NPU readings, SATA SMART tables, OpenRC, fan controllers, system service authorization and drive ejection have not been tested on real systems. Interface text missing from the upstream catalogs appears in English.
