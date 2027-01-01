**v32tools** is one place to build, test, install and uninstall the Vircon32 community tools: the assembler and linker (v32as), the C compiler and C library (v32cc), the C++-subset transpiler (v32cxx), the Lua-subset compiler (v32lua), the QBasic-style BASIC translator (V32BASIC), the C#-subset translator (v32csharp), the assembly optimizer (v32opt), the text debugger/simulator (v32sim), the emulator for the desktop and the web, with its IDE (v32emu), the v32io/v32dev libraries (v32io) and the media converter (MEDIAtoVIRCON). It clones each tool and drives each tool's own build, through either a `Makefile` or CMake, on Linux, BSD, macOS and Windows (MSYS2/MinGW).

## What's in this release

- **`v32tools-@STAMP@-<os>-<arch>.zip`**: every tool, ready to run, in one zip for your system: the programs, their headers and libraries, the documents and the manual pages. See "Downloads" below.
- **`v32tools-@STAMP@-src.zip`**: v32tools together with the sources of every tool at the commits listed below, for building everything without git.
- Every tool's documentation is available in English, Spanish and French (README, user manual and manual pages; `DEST_LANG=en|es|fr` picks the installed language).
- **Patches for the official ComputerSoftware**, in `patches/`: building the DevTools without SDL2, building the emulator and the DevTools on OpenBSD, FreeBSD and NetBSD, and `tiled2vircon` with Base64 and XML maps.

## Downloads

| System | Zip |
| --- | --- |
| Windows | `windows-x86_64`, `windows-arm64` |
| macOS | `macos-arm64` (Apple silicon), `macos-x86_64` (Intel) |
| Linux | `linux-x86_64`, `linux-arm64` |
| Raspberry Pi | `linux-armv8-rpi` (64-bit system), `linux-armv7-rpi` (32-bit system) |
| OpenBSD, Haiku | with the tools whose (optional) builds succeeded |

Unpack the zip into your `Vircon32` folder (`/usr/local/Vircon32`, or `C:\Program Files\Vircon32` on Windows), or anywhere else, and put the `v32tools` folder it makes on your `PATH`. The tools find each other there: `V32BASIC game.bas -o game.vbin` runs the `v32cc` and `v32as` beside it. `DevTools/include` has the v32io headers for the official compiler. `v32tools/TOOLS.md` lists the tools and their versions, and the table "The platform zips" below says what a platform lacks.

These are the files that each tool released, unchanged, so what its own page says about a system holds here too:

- **MEDIAtoVIRCON** needs FFmpeg's libraries, of the version its [release page](https://github.com/wedge1020/MEDIAtoVIRCON/releases) names for your system.
- **v32sim** needs GNU readline: `libreadline8` on Debian and Ubuntu, `brew install readline` on macOS. On Windows it is experimental and brings what it needs.
- The programs are not signed. If macOS refuses to open them: `xattr -dr com.apple.quarantine v32tools`. On Windows: *More info*, *Run anyway*.

## What's new since 20261207-release

- **One zip per platform** with every tool in it. Before, each tool's zip had to be fetched from its own page.
- **Three more tools**: V32BASIC, v32csharp (C#) and v32emu, the emulator with an IDE in the browser.
- **Music and tile maps in every compiler and in v32as**: all of them read the same V32SYNTH `.tone` files and the same [Tiled](https://www.mapeditor.org) maps (`.tmx`, or `.vmap` with its width). MEDIAtoVIRCON converts MIDI files and maps.
- **New patch**: the stock `tiled2vircon` reads only maps saved as CSV; `patches/tiled2vircon/` adds Base64 (uncompressed) and XML, and a clear error for the rest.
- `make bootstrap` also takes tools that are git submodules of this repository. On Windows, the instructions use MSYS2's UCRT64 shell.

What changed in each tool is on its own release page. Use the tools of one release together: v32csharp and V32BASIC, for example, do not work with the v32cc of `20261207-release`.

## Building from source

```sh
unzip v32tools-@STAMP@-src.zip && cd v32tools
make doctor            # what does this host lack?
make build             # every tool (TOOLS="v32as v32opt" for some)
make test
sudo make sysinstall   # or: make install (per user)
```

With CMake: `cmake -S . -B build && cmake --build build && cmake --install build`. If the host has no `flex`, the vendored flex 2.6.4 is built automatically. See [docs/USAGE.md](https://github.com/wedge1020/v32tools/blob/main/docs/USAGE.md) and [docs/PLATFORMS.md](https://github.com/wedge1020/v32tools/blob/main/docs/PLATFORMS.md). Check downloads against `SHA256SUMS.txt`.
