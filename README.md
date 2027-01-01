# v32tools

**English** | [Español](README.es.md) | [Français](README.fr.md) <!-- langlinks -->

A meta repository  for the Vircon32 community tools. It  does not contain
the tools' code; it **fetches  them** (as independent git clones under `tools/`)
and gives  you one place  to **build,  test, install and  uninstall** any
selection  of  them, on  Linux,  BSD,  macOS and  Windows  (MSYS2/MinGW),
through either a `Makefile` or `cmake`.

| tool   | what                                              | native build    | needs to build             |
|--------|---------------------------------------------------|-----------------|----------------------------|
| v32as  | assembler + linker                                | Makefile, CMake | cc, flex, bison            |
| v32opt | assembly optimizer                                | Makefile, CMake | cc                         |
| v32sim | text debugger / simulator                         | Makefile        | cc, flex, bison, readline  |
| v32emu | emulator for the desktop; as a web page, with an IDE (`make web ide` in it, see its docs/BUILD.md) | Makefile | cc, pkg-config, SDL3; v32sim's sources beside it |
| v32cc  | C compiler + C library                            | Makefile, CMake | cc                         |
| v32lua | Lua-subset translator                             | Makefile, CMake | cc (flex, bison to regenerate its committed parser) |
| v32cxx | C++-subset transpiler (`v32c++`, `v32c`)          | Makefile, CMake | cc (flex, bison to regenerate its committed parser) |
| V32BASIC | QBasic-style BASIC to C translator (for v32cc)  | Makefile, CMake | cc                         |
| v32csharp  | C#-subset to C translator (for v32cc)             | Makefile, CMake | cc                         |
| v32io  | v32io / v32dev libraries, manuals, demos          | Makefile, CMake | (none; demos need DevTools)|
| MEDIAtoVIRCON | media converter (images, sounds)     | Makefile, CMake | cc, pkg-config, FFmpeg |

Every tool ships its README, user manual and command manual pages in English,
Spanish and French (`DEST_LANG=en|es|fr` picks the installed language),
a `make version` rule that stamps a `YYYYMMDD-status` version
everywhere it appears, and a `make archive` rule that writes
`../<tool>-project-YYYYMMDD.zip` (the date taken from that version).

The  list (and  the order  tools  are processed  in) lives  in one  file,
[`tools.list`](tools.list), read by both front ends.

## Quick start

```sh
git clone <this repo> v32tools && cd v32tools
make bootstrap            # git clone every tool in tools.list (a submodule: git submodule update --init)
make doctor               # what is missing on this host?
make                      # = make help
make build                # build everything
make test                 # run the tools' own test targets
make install              # per-user install  (~/bin, ...)
sudo make sysinstall      # system-wide install (/usr/local)
```

The same with CMake:

```sh
cmake -S . -B build
cmake --build build                         # build everything
cmake --build build --target v32t-test
cmake --build build --target v32t-install   # per-user
cmake --install build                       # system-wide  (add --prefix DIR)
```

Select  tools:   `make  build   TOOLS="v32as  v32opt"`,   `make  v32opt`,
`make v32opt-clean`,  `SKIP=v32io`; CMake: `-DV32T_TOOLS="v32as;v32opt"`,
`--target v32opt`, `--target v32opt-clean`.

No compiler is  needed to *configure* the meta project;  each tool brings
its own requirements (see [docs/PLATFORMS.md](docs/PLATFORMS.md)). If the
host has no  `flex`, the vendored `deps/flex-2.6.4.tar.gz`  is built into
`build/deps` automatically (needs `m4`), without touching the system.

## Releases

The [releases](https://github.com/wedge1020/v32tools/releases) have one zip per platform with every
tool in it, `v32tools-YYYYMMDD-<os>-<arch>.zip` (Windows, macOS, Linux, Raspberry Pi; OpenBSD and Haiku
with the tools that build there). Unpack it in your `Vircon32` folder and put `Vircon32/v32tools` on your
`PATH`. `v32tools-YYYYMMDD-src.zip` has v32tools and every tool's sources.

`.github/workflows/release-builds.yml` makes them. It compiles nothing: it merges the zips that each tool
publishes from its own "Generate Global Binaries" workflow, so the tools are released first. To make a
platform's zip on your own computer, for example when GitHub had no Mac, and put it into the release:

```sh
make release-build        # this system's zip, in build/dist; what has no published zip is built here
make release-upload
```

See [docs/USAGE.md](docs/USAGE.md). `.github/workflows/ci.yml` builds everything on Linux, macOS and
Windows (MSYS2) for every push, and `make archive` snapshots this repository alone as
`../v32tools-project-YYYYMMDD.zip`.

## Documentation

* [docs/USAGE.md](docs/USAGE.md): every target, variable and option, for both front ends; where each
  tool installs; per-tool knobs (`DEST_LANG`, `COMPONENTS`, ...).
* [docs/PLATFORMS.md](docs/PLATFORMS.md): Linux, BSD, macOS, Windows (MSYS2/MinGW) notes and prerequisites.
* [docs/ADDING-A-TOOL.md](docs/ADDING-A-TOOL.md): adding a tool, importing an archive, giving a
  Make-only tool a CMake build later.
* [docs/DESIGN.md](docs/DESIGN.md): why independent clones, how the pieces fit, known issues found in the tools.

This README, docs/USAGE.md and docs/PLATFORMS.md are also in Spanish and French (`README.es.md`,
`README.fr.md`, `docs/*.es.md`, `docs/*.fr.md`); `make i18ncheck` checks that the translations keep
the English pages' headings and code blocks. ADDING-A-TOOL.md, DESIGN.md and the patches' READMEs are
English only.

## Building the official DevTools without SDL2

The  official  Vircon32  DevTools (`assemble`,  `compile`,  `png2vircon`,
`wav2vircon`,    `packrom`,   ...)    require    SDL2,   although    only
`wav2vircon`   really  used   it  (to   read  and   convert  WAV   files;
the   assembler  and   C   compiler   only  asked   it   for  their   own
folder).  [patches/devtools-no-sdl2.diff](patches/README.md) removes  the
dependency, so every tool builds with a C++17 compiler, CMake and libpng:

```sh
cd ComputerSoftware && patch -p1 < /path/to/v32tools/patches/devtools-no-sdl2.diff
cmake -S DevelopmentTools -B build && cmake --build build -j8
```

See [patches/README.md](patches/README.md) for what  changes and what was
tested.

## Building the official emulator and DevTools on BSD

The stock ComputerSoftware build only knows Windows, Linux and macOS.
[patches/bsd/bsd-support.diff](patches/bsd/README.md) adds OpenBSD, FreeBSD and NetBSD
(DragonFly too, in principle) to the `DesktopEmulator` and `DevelopmentTools` CMake builds. It
is meant for upstream; the README has the prerequisites, what was tested (OpenBSD first, the
others only in simulation) and how it combines with the other emulator patches:

```sh
cd ComputerSoftware && patch -p0 < /path/to/v32tools/patches/bsd/bsd-support.diff
cmake -S DesktopEmulator -B build-emu && cmake --build build-emu -j4
```

## tiled2vircon with maps that are not CSV

The stock `tiled2vircon` reads a map only if its *Tile Layer Format* in Tiled is CSV; for Base64 it
writes a wrong `.vmap` and reports success.
[patches/tiled2vircon/tiled2vircon-formats.diff](patches/tiled2vircon/README.md) adds Base64 (uncompressed)
and XML, and makes the formats it cannot read an error. It is meant for upstream; the README explains it in
detail.

```sh
cd ComputerSoftware && patch -p0 < /path/to/v32tools/patches/tiled2vircon/tiled2vircon-formats.diff
```

## Layout

```
tools.list            the manifest: tools, build order, host dependencies, git URLs
Makefile              make front end (GNU make)
CMakeLists.txt        CMake front end
cmake/                manifest reader + the CMake driver script (v32t-run.cmake)
.github/              CI (build every tool) and the release workflow (one zip per platform, and the sources)
scripts/              POSIX sh helpers: v32t-run.sh (the make front end's driver), bootstrap,
                      add-tool, import, flex, doctor; v32t-checki18n.py (make i18ncheck)
deps/                 vendored third-party sources (flex 2.6.4 release tarball)
patches/              devtools-no-sdl2.diff: build the official DevTools without SDL2;
                      bsd/: OpenBSD / FreeBSD / NetBSD support for the official emulator and DevTools;
                      tiled2vircon/: tiled2vircon reads Base64 and XML maps
tools/<name>/         the tools (git clones, ignored here)
build/                everything this repository builds itself (ignored by git)
```
