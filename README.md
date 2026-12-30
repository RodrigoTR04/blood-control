# Blood Control

A Linux desktop system monitor written in [Blood](https://github.com/anomalyco/blood). The window is drawn on the graphics card by Blood's own `ui` package, without GTK or another toolkit, and animations follow the refresh rate of the display. Sliding graphs, which are off by default, move 60 times a second. It reads Linux procfs and sysfs directly and uses system tools for additional device information and service management.

Blood Control is an independent rewrite of Mission Center, based on its commit 480f2c0. It is not affiliated with or supported by the Mission Center developers, so please report problems [here](https://github.com/RodrigoTR04/blood-control/issues) and not to them. The application code is new. The icons, translations and GPL license text come from Mission Center. Application detection is ported from its app-rummage library, see [the license](vendor/app-rummage/LICENSE). Copyright belongs to the respective contributors. Distributed under GPL-3.0-or-later, see [COPYING](COPYING).

## Build and run

Use Linux with a Vulkan driver, glibc 2.36 or newer for the pidfd functions, Blood 0.0.26, Clang 19+, GNU Make, curl and unzip. Install the development packages of Wayland, XCB, xkbcommon, FreeType, HarfBuzz, Fontconfig, libdrm, GBM and udev.

Blood's `ui` package draws through [wgpu-native](https://github.com/gfx-rs/wgpu-native). The build downloads a pinned release once and verifies the checksums of the archive and the library. Blood only accepts such libraries from the system, so the compiler runs in a user namespace that shows the download on top of `/usr/local`. Nothing outside the cache directory changes. Where user namespaces are not allowed, copy the library to `/usr/local` as the message says. Run `make prepare` before invoking Blood directly on a new checkout.

```sh
make
./control
./control --snapshot
```

The snapshot option samples twice and prints a summary, including the running applications and their PIDs, without opening a display. Run `make install` to install the program with its graphics library, desktop launcher, icons and licenses under `~/.local`. Set `PREFIX` and `DESTDIR` to override the installation paths. Include the installation's bin directory on your PATH.

## Using the monitor

- **Performance** charts CPU, memory, drives, networks, GPUs, NPUs, fans and batteries. The right panel lists current readings. A solid or dashed marker beside a reading matches its trace. The pencil above the device list reorders and hides devices, also by dragging.
- **Apps** lists running desktop applications by the same rules as Mission Center, followed by all processes. An application is a visible desktop entry. It counts as running when its systemd unit has processes, or when a process runs the executable that its entry launches. Its numbers cover the whole process subtree. Hidden entries, such as autostarted helpers, only appear as processes. New and replaced entries are noticed with the next sample, entries edited in place within a few seconds. The process list starts below the first process, so it leaves out the service manager itself and kernel threads. CPU usage counts 100% per fully occupied logical CPU unless scaled to the core count in Preferences.
- **Services** lists user and system services, sockets and mounts from systemd, or OpenRC services, with their processes nested below. The buttons above the table filter by state.
- Right-click a graph to change what the CPU, memory and GPU pages plot. Drives with SMART support show their attributes through UDisks. If a drive cannot be ejected, a dialog lists the programs that keep it busy.
- Click a column title to sort. Right-click it to move or hide the column. **View** switches the tree and picks columns. Columns that do not fit are left out. Right-click a row for every action, double-click it for details.
- **Usage Log** in the main menu (Ctrl+U) shows what used the most CPU, memory, drive, network, GPU and GPU memory over the last hour to 30 days, with a chart, the heaviest applications and programs, and the busiest moments with their culprit. Recording is off until you turn it on there or in Preferences, Usage Log.
- **Summary** in the main menu shows only the device list. The pause button or Ctrl+P stops updates. The menu lists the other shortcuts.

Preferences are stored under `$XDG_CONFIG_HOME/blood-control` or `~/.config/blood-control`.

The desktop draws the title bar. Compositors that leave this to applications, such as GNOME's on Wayland, show the window without one.

The size of the window is remembered, but not whether it was maximized, as Blood's `ui` package cannot tell yet.

The colours follow the desktop's light or dark style unless the main menu says otherwise. Icons of applications come from the desktop's icon theme.

Actions that stop, pause or disable something ask for confirmation. Process signals use pidfds and a start-time check, and a group that changed while the prompt was open is left alone. System services go through polkit, which may ask for your password. Eject unmounts a removable drive and powers it off through UDisks.

Drive, network and battery details come from UDisks, NetworkManager and UPower over D-Bus, with sysfs as the fallback. Fan readings can be corrected with files in `~/.config/blood-control/fans/<chip>/`.

For more readings install NetHogs, iproute2, iw, lsblk, smartctl and vendor tools such as nvidia-smi. Without NetHogs, per-process network usage comes from TCP socket counters and misses UDP and short connections. Access restrictions can hide readings, particularly SMART reports and other users' I/O. The application never invokes sudo.

**Additional Setup** in the main menu, which also opens on the first start, shows which readings are available: CPU temperature, CPU power draw, per-process network usage and fans. **Run Additional Setup** enables what is missing. It runs [a script](vendor/magpie/blood-control-setup) through polkit's `pkexec`, so the desktop asks for an administrator password, and new readings appear without a restart. The menu beside the button reverts the setup, shows the script, or copies the command for a terminal, which helps on desktops without a polkit agent. When the script is not installed under `/usr` or `/usr/local`, its text is passed to the root shell instead of its path, so no other program can replace it while the prompt is open.

Service states refresh every four seconds, because listing units is expensive for systemd itself.

## Usage log

While Blood Control is open and recording is on, every interval of 10 seconds to 5 minutes adds one entry for the whole system and one for each of the five heaviest users of every resource. Applications count with all the processes they started. Other programs are grouped by name. CPU, drive, network and GPU values are averages over the interval, memory is its highest value. Encrypted, logical and RAID volumes as well as virtual networks are left out of the system totals, because their drives and interfaces already count. A process that belongs to two applications counts in both. Consumers that were never among the heaviest are missing, so totals are a lower bound.

**CSV** and **JSON** in the log write the selected time range to the Downloads folder, with the same fields:

| Field | Meaning |
|---|---|
| `time`, `seconds` | End of the interval in ISO 8601 with offset, and its length |
| `kind` | `system`, `app` or `process` |
| `name`, `id` | Display name, and the desktop ID or program name |
| `processes`, `pid` | How many processes, and the main or heaviest one |
| `cpu_percent`, `cpu_peak_percent` | Share of all processors together |
| `memory_bytes` | For the system what is not available, otherwise with shared files divided between the processes using them |
| `swap_bytes` | Swapped-out memory |
| `drive_bytes_per_second`, `network_bytes_per_second` | Reads plus writes, and received plus sent |
| `gpu_percent`, `gpu_memory_bytes` | Graphics load and memory |

The log is one CSV file per day in `$XDG_STATE_HOME/blood-control/usage` or `~/.local/state/blood-control/usage`, readable only by you and with times in Unix seconds. While recording, files of days beyond the chosen limit are deleted. If two windows are open, only the first one records.

In CSV exports, names that start like a formula begin with an apostrophe, so that spreadsheets treat them as text.

## Code layout

Samplers live in `linux`, `devices`, `hardware`, `accounting`, `sharing`, `desktop`, `bus`, `nvtop` and `tasks`. They describe devices as text facts. `model` holds the logic between them and the interface, `system` reads time zones and translations.

The interface consists of `window` with the state, messages and main loop, `performance` and `graph`, `table`, `dialogs`, `look` with colours and controls, and `icons`. Every frame is drawn from the state, and messages change it. Everything slow runs in worker tasks that answer through channels: samples, service lists, NetHogs, the usage log, icons, the setup and other commands.

Two parts are not Blood: NVTOP, which reads graphics cards, and wgpu-native, which draws. Signals to processes use the kernel's pidfds directly, because a plain process number can come to mean another process.

## Releases

```sh
packaging/release-appimage.sh
```

This writes `dist/blood-control-VERSION-ARCH.AppImage` and its SHA-256 checksum. It builds the current commit in a temporary copy, so uncommitted changes are left out, and runs the tests and the finished AppImage. The result works on any x86-64 or ARM64 processor, depending on where it is built. `appimagetool` and the AppImage runtime are pinned downloads, verified by checksum.

The AppImage contains wgpu-native. It uses the Vulkan driver, font and window system libraries and glibc of the system it runs on, and needs at least the glibc version printed at the end. Build on the oldest distribution you want to support. To release a new version, update it in `package.blood`, `dialogs.blood` and `packaging/snap.yaml`, commit and tag the commit `vVERSION`. The script refuses to build when they disagree.

## Verification and limitations

```sh
make test
blood check
blood lint
make build
desktop-file-validate blood-control.desktop
```

`make appimage`, `make flatpak` and `make snap` build packages from the working directory for this computer. `packaging/release-appimage.sh` builds an AppImage to publish, see [Releases](#releases). Tested on x86-64 Linux with AMD graphics and systemd, with the interface driven under Xvfb and measured in a virtual KWin session at 240 Hz. NVIDIA, Intel and NPU readings, SATA SMART tables, OpenRC, fan controllers, system service authorization and drive ejection have not been tested on real systems. Interface text missing from the translation catalogs appears in English.

Blood's `ui` package does not support screen readers or, on Wayland, input methods on Linux yet. Scripts that need them, such as Chinese or Japanese, cannot be typed into the search field there.
