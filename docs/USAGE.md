# Using v32tools

**English** | [Español](USAGE.es.md) | [Français](USAGE.fr.md) <!-- langlinks -->

Two front ends, same operations. Pick whichever you like per invocation; they can share the
checked-out tools (but see "Build trees" below).

## Steps

| step           | meaning                                                                                  |
|----------------|------------------------------------------------------------------------------------------|
| `build`        | build the tool (the tool's `all`)                                                        |
| `debug`        | debug build (tool's `debug` target; CMake backend: `Debug` build type). Skipped by tools without one |
| `test`         | tool's `test` target (or `check`); CMake backend: `ctest`. Some suites need other tools or the Vircon32 DevTools, see each tool's README |
| `clean`        | remove build products                                                                    |
| `distclean`    | `clean` + everything else generated (tool's `distclean` if it has one; CMake backend: remove its build tree) |
| `install`      | **per-user** install                                                                     |
| `uninstall`    | undo `install`                                                                           |
| `sysinstall`   | **system-wide** install (`/usr/local` by default; may need `sudo`)                       |
| `sysuninstall` | undo `sysinstall`                                                                        |

Tools are processed one at a time, in `tools.list` order. The first failure stops the run
(`make -k` keeps going).

## Makefile front end

GNU make required (`gmake` on BSD).

```
make [STEP]                    every selected tool        (default goal: help)
make <tool>                    build one tool
make <tool>-<step>             one step of one tool       make v32as-clean  make v32cc-sysinstall
make list | doctor | status | bootstrap | update | flex | import
```

| variable        | default  | effect |
|-----------------|----------|--------|
| `TOOLS`         | `all`    | which tools; comma or space separated: `TOOLS="v32as v32opt"` |
| `SKIP`          | empty    | tools to leave out |
| `BACKEND`       | `make`   | `make`: each tool's Makefile. `cmake`/`auto`: a tool's `CMakeLists.txt` where it has one (build trees in `build/cmake/<tool>`), its Makefile otherwise |
| `PREFIX`        | tool's own | system install prefix, for `sysinstall`/`sysuninstall` (and CMake builds' `CMAKE_INSTALL_PREFIX`) |
| `DESTDIR`       | empty    | staging root for packaging |
| `USER_PREFIX`   | `$HOME`  | prefix of the per-user `install` for **CMake-backend** tools (so `~/bin`, `~/share/man`, like the Makefiles) |
| `BUILD_TYPE`    | `Release`| CMake backend |
| `JOBS`          | empty    | `-jN` inside each tool. See the note on v32as below |
| `FLEX`          | `auto`   | `off`: never build the vendored flex |
| `V32T_MAKE_ARGS`, `V32T_CMAKE_ARGS`, `V32T_CMAKE_GENERATOR` | empty | extra arguments for the tools' make / configure; generator for CMake-built tools |

Any other variable (`DEST_LANG=es`, `COMPONENTS=both`, `CC=clang`, `CFLAGS=...`) reaches the tools
through the **environment**, not as a command-line override, so the tools' own `?=` defaults honor
it and their internal assignments are not clobbered. (Variables whose tool Makefile uses a plain `=`
therefore ignore it: that is by design here; set those in the tool's own invocation.)

Other commands:

* `make bootstrap [TOOLS=...]`: `git clone` every tool whose directory is empty (uses the URL column
  of `tools.list`; `V32T_URL_<name>=...` overrides one, `V32T_BRANCH_<name>` picks a branch). Existing
  directories are left alone. A tool recorded as a git submodule of this repository is initialised
  (`git submodule update --init`) instead of cloned. Other clones in `tools/` are ignored by this repository: commit and push inside each tool.
* A leftover `.gitmodules` entry (a submodule removed by hand) is ignored with a warning; delete it
  with `git config -f .gitmodules --remove-section submodule.tools/NAME` and commit.
* `make update [TOOLS=...]`: `git pull --ff-only` in every tool's clone.
* `make status`: `describe`/branch of each tool.
* `make clean` / `distclean` also run each tool's own clean, which may delete that tool's `*.zip`,
  `*.patch` and archives: move any you want to keep first.
* `make import ARCHIVE=v32as-project.zip [TOOL=v32as] [FORCE=1]`: unpack a snapshot (zip, tar.gz) into
  `tools/<name>/`, for tools you only have as an archive.
* `make flex` / `make flex-rebuild`: build the vendored flex into `build/deps`.
* `make archive [ARCHDATE=YYYYMMDD]`: a snapshot of this repository (without the tools' sources) as
  `../v32tools-project-YYYYMMDD.zip`, dated today by default. Each tool has its own `make archive`
  (`../<tool>-project-YYYYMMDD.zip`, dated from its version) and `make version VERSION=YYYYMMDD-status`.
  The platform zips of that date (or of `STAMP=`) that `make release-build` left in `build/dist` are copied to `../` too.
* `make release-build`, `make release-upload`: see "Release zips on your own computer" below.
* `make doctor`: which host programs exist; which tool lacks what.
* `make i18ncheck`: check that the Spanish and French pages of this repository (`README.es.md`,
  `docs/USAGE.fr.md` ...) keep the English pages' language line, headings and code blocks (needs python3).

## CMake front end

```
cmake -S . -B build [options]
cmake --build build [--target T]
cmake --install build [--prefix DIR]       = system install of the selected tools
```

Targets: `v32t-<step>` for all selected tools (`v32t-build` is the default target),
`<tool>` (build), `<tool>-<step>`, plus `v32t-flex`, `v32t-doctor`, `v32t-list`.
(`install` itself is reserved by CMake, hence the `v32t-` prefix; `v32t-install` is the *per-user* one,
`cmake --install` and `v32t-sysinstall` the system one.)

| cache option           | default | effect |
|------------------------|---------|--------|
| `V32T_TOOLS`           | `all`   | `-DV32T_TOOLS="v32as;v32opt"` |
| `V32T_SKIP`            | empty   | tools to leave out |
| `V32T_BACKEND`         | `auto`  | `auto`/`cmake`: CMake where a tool has `CMakeLists.txt`; `make`: always the Makefiles |
| `CMAKE_INSTALL_PREFIX` | tools' defaults | system prefix; if you do not set it, each tool keeps its own platform default (they differ on Windows) |
| `V32T_USER_PREFIX`     | `$HOME` | per-user install prefix for CMake-built tools |
| `V32T_BUILD_TYPE`      | `Release` | |
| `V32T_JOBS`            | empty   | parallelism inside each tool |
| `V32T_FLEX`            | `AUTO`  | `OFF`: never build the vendored flex |
| `V32T_MAKE_ARGS`, `V32T_CMAKE_ARGS` | empty | extra arguments for tool make / tool configure |
| `V32T_CMAKE_GENERATOR` | empty   | generator for CMake-built tools, e.g. `"MinGW Makefiles"`, `Ninja` |

`DESTDIR` is honored from the environment: `DESTDIR=/stage cmake --install build --prefix /usr`.
`tools.list` is a configure dependency, so adding a tool re-configures automatically.

## Where things go

| step         | Makefile backend (tool's own targets)                                   | CMake backend |
|--------------|--------------------------------------------------------------------------|---------------|
| `install`    | v32as `~/bin` + `~/man`; v32opt/v32sim/v32lua/v32cxx `~/bin` (v32sim also `~/share/v32sim`); v32cc `~/.local/lib/v32cc` linked from `~/bin`; v32io = `sysinstall`; MEDIAtoVIRCON `~/bin` + `~/man`; V32BASIC `~/bin` + `~/man`, its run time in `~/share/V32BASIC/lib`; v32csharp `~/bin` + `~/man`, its run time and C# library in `~/share/v32csharp/lib`; v32emu `~/bin`, its data in `~/.local/lib/v32emu` | `<USER_PREFIX>/bin`, `/share/man`, ... |
| `sysinstall` | `/usr/local/bin`, `/usr/local/share/man`; v32cc, v32lua, v32cxx, v32io, V32BASIC and v32csharp also put headers/libraries/docs under `<prefix>/Vircon32/v32tools/...` (V32BASIC: its run time in `include/V32BASIC`; v32csharp: in `include/v32csharp`) | same layout under `PREFIX` |

The per-user `install` of every tool creates `~/bin` when it does not exist (v32opt, v32lua and
v32sim skipped instead before their 20261126-dev snapshots).

### Tool-specific knobs

* MEDIAtoVIRCON: `ALIASES="PNGtoVTEX WAVtoVSND"` picks the `<FMT>toVTEX` / `<FMT>toVSND` aliases (Makefile backend; `ALIASES=` for none).
* v32io: `COMPONENTS=v32io|v32dev|both` (system install).
* every tool: `DEST_LANG=en|es|fr` for the documentation language (`all` too for v32cxx, v32sim and v32io).
  v32as, v32cc, V32BASIC and v32csharp install the translated README, user manual and section-1 manual pages under the
  usual names; their other manual pages (sections 3 and 7) and design notes are English only.
  v32sim's `DEST_LANG` picks the installed manual page; its user manual ships in the release zips.
* v32cc, v32sim: `V32SIM_HOME`, `V32AS`, ... for their test suites; with this layout their defaults
  (`../v32sim`, `../v32as/bin/v32as`) resolve correctly because the tools are siblings under `tools/`.
* V32BASIC: `V32CC`, `V32AS`, `V32SIM` for its test suite; otherwise it uses the ones on `PATH`, then the
  builds of its siblings `tools/v32cc`, `tools/v32as` and `tools/v32sim` (both backends). Its `test`
  only translates the programs to C when one of them (or python3) is missing; its `check` needs them all.
* v32csharp: the same as V32BASIC (`V32CC`, `V32AS`, `V32SIM`, the sibling builds, `test` against `check`). It needs v32cc 20261217-dev or later (`--hosted`, `--long-long=64`).
* v32emu: `SDL3=PREFIX` for an SDL3 that pkg-config does not find. Its `test` is a short one; `V32SIM` defaults to its sibling. The web version and the IDE are targets of its own Makefile (`make -C tools/v32emu web ide`), whose defaults find the other tools here; they need Emscripten.

### Staged installs and tools that ignore `PREFIX`/`DESTDIR`

Before running a Makefile's `sysinstall` with `PREFIX` or `DESTDIR` set, the front ends check that the
tool's Makefile mentions that variable at all. If not, they **refuse** instead of writing outside
your staging root; use `BACKEND=cmake` for that tool, or set `V32T_FORCE=1` to override. Every tool
in the 20261126-dev snapshots honours both (v32as and v32cxx did not before), so the check only
matters for older snapshots.

## Build trees

Makefile-backend tools build **in their source tree** (`tools/<n>/bin`, `build`, `obj`, ...); each
tool's `.gitignore` keeps that out of git. CMake-backend tools build in `build/cmake/<tool>`
(Make front end) or `<your build dir>/cmake/<tool>` (CMake front end). A tool built both ways
keeps two independent trees; `distclean` removes the one for the backend selected.

## Release zips on your own computer

`make release-build` makes what the release workflow makes, with the same script: one zip with every
tool's programs, `build/dist/v32tools-YYYYMMDD-<os>-<arch>.zip`. Run `make bootstrap` (or `make update`)
first: the versions in `tools/` say which releases are taken. For example, when GitHub had no Mac and some
macOS zips are missing, on a Mac:

```sh
make release-build         # published zips, and what has none is built here; then tried out
make release-upload        # into the v32tools release on GitHub; asks first
```

| variable   | default   | effect |
|------------|-----------|--------|
| `BUILD`    | `missing` | `missing`: build the tools that have no published zip for this system. `all`: build every one. `none`: none, leave them out |
| `TARGET`   | this system | other platforms, from published zips only: `TARGET="windows-x86_64 linux-arm64"`, or `all` |
| `ZIPS`     | empty     | a folder with zips of the tools made elsewhere (`v32emu-VERSION-macos-arm64.zip` ...), used before the published ones |
| `SKIP`     | empty     | tools to leave out |
| `STAMP`    | date in `VERSION` | the date in the name, which is also the release (`v<STAMP>`) that `release-upload` looks for |
| `MAC_ARCH` | this Mac's | `x86_64` or `arm64`: the other kind of Mac. Not for v32sim and MEDIAtoVIRCON, whose Homebrew libraries are of one kind |
| `FILES`    | all of `STAMP` in `build/dist` | `release-upload`: these zips only |

* A tool is built by its own `make release-build`, which also runs its tests. That builds a copy of
  `tools/<name>`, changes that are not committed included (it says so); your own builds stay as they are. It needs
  what docs/PLATFORMS.md lists for the tool.
* v32emu takes its IDE's pages from the release's web zip if there is one;
  `WEBFILES=`, `WITHOUT_IDE=1` and `SDL3=` work as in its docs/BUILD.md.
* Programs built on Linux need the C library of that system or a later one.
* `make release-upload` needs GitHub's `gh`, signed in, and a release that exists already, a draft too. It also
  brings `SHA256SUMS.txt` and the table on the release page up to date. `YES=1`: without asking.
* This fills the v32tools zip only. The tool's own zip is in `tools/<name>/build/dist`:
  `make -C tools/v32as release-upload` puts it into the tool's release.

## Parallel builds

`JOBS=n` / `V32T_JOBS` is passed to each tool, and `make -jN` on the meta Makefile reaches the
tools too (the meta Makefile itself still runs them one at a time). Every tool builds correctly in
parallel; v32as and v32sim snapshots older than 20261126-dev could run bison twice at once under
`-j` (see docs/DESIGN.md), so build those serially.
