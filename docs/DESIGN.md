# Design notes

## Why independent clones

Each tool is its own repository, with its own history, releases and (in some cases) its own
`make archive`/`cpack` flows. `tools/<name>` is an ordinary clone that `v32tools` ignores, so work in
a tool never shows up in this repository's `git status`, and nothing is added twice. The price: this
repository does not record which commit of each tool it was tested with. The source bundle workflow
lists the commits it packaged.

## The platform zips are merged, not compiled

`v32tools-YYYYMMDD-<os>-<arch>.zip` is made of the zips that the tools released, checked against their
`SHA256SUMS.txt`. Compiling everything again here would mean a copy of every tool's release workflow
(SDL3 inside v32emu, containers for the Raspberry Pi, virtual machines for OpenBSD and Haiku) to keep in step,
and programs that differ from the ones the tools tested and published. The price: the tools have to be released
first. `scripts/v32t-bundle.sh` has the details, and `make release-build` runs the same script; there, what a
tool's release lacks for the computer's own platform can be built, by the tool's own `make release-build` (`scripts/v32t-package.sh`).

## One manifest, two front ends

`tools.list` is read by `Makefile` (awk), `scripts/*.sh` and `cmake/V32ToolsManifest.cmake`. It is
deliberately a flat whitespace-separated file so no front end needs a parser dependency.

## Each tool keeps its own build system

The front ends never merge the tools into one build (`add_subdirectory` would collide on target
names such as `uninstall`/`man`/`test`, `project()` variables and options). They *drive* each tool's
native build with the same step vocabulary:

* `scripts/v32t-run.sh TOOL STEP` is the logic for the Makefile front end.
* `cmake/v32t-run.cmake` is the same logic in CMake script mode, so the CMake front end needs no
  POSIX shell (except to build flex) and works on Windows with only MinGW + CMake.
* Backend choice per tool is by file presence, so a tool gains CMake support the moment it ships a
  `CMakeLists.txt`.

Variables passed on the meta `make` command line are *not* forwarded as command-line overrides
(`MAKEOVERRIDES` is cleared): they would override assignments inside the tools' Makefiles
(v32io has `TOOLS = tools`; the selector of the same name would break it). They travel via the environment.

## Findings in the tool snapshots

Found while writing v32tools; all fixed in the 20261126-dev snapshots, kept here because older
snapshots still behave this way:

1. **v32as / v32sim: `make -j` race** (two-output bison rule run twice). Fixed: the header depends on
   the `.c`, the recipe is only on the `.c`.
2. **v32cxx: `sysinstall` ignored `PREFIX` and `DESTDIR`.** Fixed (`PREFIX ?= /usr/local`, `DESTDIR` throughout).
   The front ends still refuse a staged install with a Makefile that never mentions them.
3. **v32as: `sysinstall` hard-wired `/usr/local`.** Fixed: `PREFIX` and `DESTDIR` are honoured.
4. **v32opt/v32lua/v32sim per-user `install` skipped when `~/bin` did not exist.** Fixed: it is created.
5. v32as and v32cc now have CMake builds (laid out after v32lua's), so `BACKEND=cmake|auto` covers every
   tool but v32sim and v32emu, which are Makefile-only.

## Release conventions shared by the tools

* One version string, `YYYYMMDD-status` (`-dev` for snapshots), in one `#define` per tool;
  `make version VERSION=...` stamps it into the header, the man pages (English, Spanish, French,
  with localized dates) and any document that quotes it; plain `make version` reads it from the header and re-stamps everything from it.
* `make archive` writes `../<tool>-project-YYYYMMDD.zip`, the date taken from the version, with
  `.github/` and `.gitignore`; every `.gitignore` ignores `*.zip` and `*.patch`.
* `.github/workflows/release-builds.yml` ("Generate Global Binaries"): a manual `test` / `release` run
  builds Windows, macOS, Linux and Raspberry Pi zips (OpenBSD and Haiku optional) laid out for the shared
  `Vircon32/v32tools` folder, and drafts the GitHub release `v<VERSION>` from `.github/release-notes.md`.
* README, user manual and section-1 manual pages in English, Spanish and French.

## Not done / ideas

* Dependency edges between tools (e.g. v32cc's tests wanting v32as/v32sim built first) are expressed
  only by order in `tools.list`.
* No packaging (`cpack`) at the meta level; the tools that have `cpack` keep it
  (`cd build/cmake/<tool> && cpack`).
* `bison` is not vendored (flex is, because it was supplied); on a host without it, install it.
