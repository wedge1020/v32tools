# BSD support for the official Vircon32 software (OpenBSD, FreeBSD, NetBSD)

The stock `ComputerSoftware` build knows three systems: Windows, Linux and macOS. On a BSD,
`DesktopEmulator` stops at configure time (`Cannot find source file: osdialog/osdialog_.c`) and
`DevelopmentTools` configures but cannot find `png.h`. `bsd-support.diff` teaches both CMake
files about the BSDs, reusing the code path Linux already has. It changes four files, about
70 added lines, and nothing else. On a Linux host the build is unchanged: the generated compile
and link commands are identical to stock.

It started as the changes found by building on OpenBSD (`obsddiff`), cleaned up so that it can go
upstream. Made against `ComputerSoftware` v26.11.05 (the `DesktopEmulator` and `DevelopmentTools`
sources of the 2026-12-02 snapshot).

## Status: read this first

| system | state |
|--------|-------|
| OpenBSD | the original changes were built and run on a real OpenBSD host. **This cleaned-up patch has not yet been built on one**: please run the checklist below |
| FreeBSD, NetBSD | configure logic checked in a simulation, **never built on the real systems** |
| DragonFly BSD | accepted by the same code (a FreeBSD relative) and covered by the same simulation, **never built** |
| Linux (gcc 13, clang 18 + libc++) | stock and patched trees both build; the generated compile and link lines of the patched emulator are identical to stock |

What "checked in a simulation" means: on a Linux host, CMake was told it was OpenBSD, FreeBSD,
NetBSD and DragonFly in turn (compiler checks forced, nothing built). All four configure to
`Target OS: bsd`, pick GTK3 and the `osdialog_gtk.c` backend, and give the same result for the
emulator, the DevTools, and the emulator with every other patch of this family applied. A
clang + libc++ build on Linux (the standard library of the BSDs) also passes, for stock and
patched sources. None of this replaces a build on a real BSD.

## What it changes

| file | change |
|------|--------|
| `DesktopEmulator/CMakeLists.txt` | `FreeBSD`, `OpenBSD`, `NetBSD`, `DragonFly` become `TARGET_OS` `bsd`; a new `TARGET_UNIX` (Linux or BSD) gates the Linux-only parts: `-Wall` flags, GTK detection and linking, install permissions. The GTK folders reported by pkg-config (`GTK_LIBRARY_DIRS`) are now given to the linker. libpng's include folder is found with `find_package(PNG)`. On BSD the desktop entry and icon are installed under `<prefix>/share` instead of `/usr/share`. An unknown system now stops with a clear message |
| `DevelopmentTools/CMakeLists.txt` | the same `bsd` detection and `TARGET_UNIX`; libpng include folder; install permissions |
| `DesktopEmulator/Emulator/Main.cpp` | `<gtk/gtk.h>` and `gtk_init()` are used on the BSDs as on Linux (macro `GTK_OS`) |
| `DesktopEmulator/Emulator/GUI.cpp` | *Help > Show Readme file* uses `xdg-open` on the BSDs too (it was an `#error`) |

Not changed on purpose: CPack packages (the DEB/RPM generators stay Linux only), the bundled
libraries, `ExternalLibraries/CMakeLists.txt` and the `FindSDL2.cmake` modules.

### What happened to the original OpenBSD changes

| original change | now |
|-----------------|-----|
| `ExternalLibraries/CMakeLists.txt`: `set(OSDIALOG_TARGET "gtk")`, a GTK3 lookup (done twice), `include_directories(/usr/local/include)` | **dropped.** `OSDIALOG_TARGET` is chosen once, with the other systems, in the top-level file, and the GTK headers already reach the library through `ALL_INCLUDE_DIRS` |
| `include_directories(/usr/local/include /usr/X11R6/include)` | **dropped.** CMake already searches `/usr/local`, `/usr/X11R6` and `/usr/pkg` for its `find_*` commands, and SDL2, OpenGL and GTK hand over their own include folders. What was really missing was only libpng's, which is now looked up |
| `link_directories(/usr/local/lib /usr/X11R6/lib)` (placed after the targets, so it had no effect on them) and the two `target_link_directories(...)` | **replaced** by the real cause: pkg-config splits GTK into library *names* and library *folders*, and only the names were used, so `-lgtk-3` was not found outside the linker's default path. The folders now go to `link_directories()` before the targets are created. Same fix for GTK2. Libraries found by full path (SDL2, OpenGL, libpng) never needed a folder |
| `find_package(PNG REQUIRED)` | kept, but optional (see below) |
| `GUI.cpp`: `__OpenBSD__` | now every BSD |

`find_package(PNG QUIET)` is deliberately not `REQUIRED`: the existing `find_library` already
makes libpng mandatory, and `FindPNG` also insists on zlib, which would be a new way for a
Windows or macOS configure to fail.

## One difference from the changes you tested

`Main.cpp` now calls `gtk_init()` on the BSDs, as on Linux. The original OpenBSD changes did not
(`osdialog` initializes GTK by itself, the first time a dialog opens). I followed Linux so that
all the systems with a GTK build behave the same, but it is the one place where the patch does
more than what was proven on OpenBSD. If it misbehaves (for example the emulator exits at
start on a system with no X display, because `gtk_init()` aborts when it cannot open one),
remove the `Main.cpp` hunk: everything else stands on its own.

## Build

Prerequisites: a C++11 compiler, CMake, **GNU make** (CMake's makefiles need it), pkg-config,
SDL2, libpng, GTK 3 (or GTK 2), OpenGL (with a driver that gives OpenGL 3), and `xdg-utils` for
the readme menu entry.

    OpenBSD:   pkg_add cmake gmake pkgconf sdl2 gtk+3 png xdg-utils
    FreeBSD:   pkg install cmake gmake pkgconf sdl2 gtk3 png xdg-utils
    NetBSD:    pkgin install cmake gmake pkgconf SDL2 gtk3 png xdg-utils

(Package names as found in each system's ports collection; check with `pkg_info -Q`,
`pkg search` or `pkgin search` if one has been renamed. On OpenBSD libpng also comes with the X
sets, in `/usr/X11R6`: either copy works. The DevTools alone need only SDL2 and libpng, or just
libpng with `patches/devtools-no-sdl2.diff`.)

    cd ComputerSoftware                       # the folder with DesktopEmulator/ and DevelopmentTools/
    patch -p0 --dry-run < /path/to/v32tools/patches/bsd/bsd-support.diff    # check first
    patch -p0 < /path/to/v32tools/patches/bsd/bsd-support.diff

    cmake -S DesktopEmulator -B build-emu
    cmake --build build-emu -j4
    cmake -S DevelopmentTools -B build-dev
    cmake --build build-dev -j4

The configure output should say `Target OS: bsd 64bit` and report `GTK3 found`. As root,
`cmake --install build-emu` puts the emulator in `/usr/local/Vircon32/Emulator` (the BSD
default prefix, which also matches the path in the `.desktop` file), and the same for the
DevTools. `patch -R -p0 < bsd-support.diff` takes the patch out again.

If the link step complains about a missing `-l` library, tell the linker where the ports live
(`cmake -S DesktopEmulator -B build-emu -DCMAKE_EXE_LINKER_FLAGS="-L/usr/local/lib -L/usr/X11R6/lib"`;
NetBSD: `-L/usr/pkg/lib -Wl,-R/usr/pkg/lib`). If pkg-config cannot find GTK, set `PKG_CONFIG_PATH`
(NetBSD with pkgsrc and the base X: `/usr/pkg/lib/pkgconfig:/usr/X11R7/lib/pkgconfig`).

## Please check on a real system

1. `patch -p0 --dry-run` is clean, and the configure line says `Target OS: bsd`.
2. Both builds end without errors (the `-Wall` warnings should be the ones Linux gives, nothing new).
3. `Vircon32` starts, opens a cartridge from **Cartridge > Load cartridge...** (this is the GTK file
   dialog), and plays sound and video.
4. **Help > Show Readme file** opens the readme (needs `xdg-open`).
5. `EditControls` starts and can open and save the controls.
6. `compile`, `assemble`, `png2vircon` and `wav2vircon` run (`--version` is enough).
7. If all is well: `cmake --install` as root, then start the emulator from the menu entry.

## Other patches

Each combination below was applied to a clean tree in every possible order, and the results built on
Linux with gcc and with clang + libc++ (one pair, v32io with v32trace, needs a hand merge: see below).

| patch | result |
|-------|--------|
| `biosmenu`, `v32dev`, `v32dev-server`, `v32io`, `v32trace` | the BSD patch applies cleanly in every order: no rejects, and no fuzz caused by it (only offsets). Its hunks are far from theirs in `CMakeLists.txt`, `Main.cpp` and `GUI.cpp` |
| `devtools-no-sdl2.diff` (`-p1`) | applies in either order, offsets only. (They touch the same CMake lines, which is why the PNG include folder is added with its own `include_directories()` and not in the `ALL_INCLUDE_DIRS` list.) The result builds all 11 tools |
| the code those patches add | portable as written: sockets, `poll`, `MSG_NOSIGNAL` and `SO_NOSIGPIPE` are guarded, directory listing is POSIX, the trace recorder only uses `mkdir` and `localtime`. Nothing there is Linux specific |

**A conflict that exists without this patch:** `v32trace` and `v32io` cannot both be applied
with `patch` alone. In `Main.cpp` they edit the same few lines of the frame loop, and the last
hunk of whichever goes second is rejected. It is a one-spot merge: keep v32io's two calls first,
then the trace's timing around `RunNextFrame()`:

    int FramesInBurst = 0;

    while( PendingFrames >= 0.9 )
    {
        // v32kbd reports 1 key event per frame
        Gamepads.UpdateV32Kbd();

        // v32mouse reports buttons and movement every frame
        Gamepads.UpdateV32Mouse();

        // run another frame (the trace recorder, when on, notes how long it took)
        auto FrameStart = std::chrono::steady_clock::now();
        Emulator.RunNextFrame();
        auto FrameUs = std::chrono::duration_cast< std::chrono::microseconds >( std::chrono::steady_clock::now() - FrameStart ).count();
        Console.Trace.HostFrame( (uint32_t)FrameUs, FramesInBurst > 0 );
        FramesInBurst++;
        PendingFrames -= 1;
    }

With that merge, all of biosmenu, v32io, v32dev, v32dev-server, v32trace and this patch build together.

## Known gaps

* No package generation for the BSDs (CPack there only makes DEB/RPM on Linux); use the system's ports.
* `install(CODE ...)` runs `chmod 777` on the install folders without `DESTDIR`, as it does on Linux,
  so staged installs for a port need that line patched. Not changed here.
* The emulator needs a GL 3 capable driver (it asks for GLSL 130), which on some older BSD
  hardware or VMs is not available.
* The `SimplifiedEmulator` and `ExtendedDevTools` folders of ComputerSoftware are not covered.

`mkpatch.sh <pristine ComputerSoftware> <patched ComputerSoftware> > bsd-support.diff`
regenerates the patch (the file is `.diff`, not `.patch`, because this repository ignores `*.patch`).
