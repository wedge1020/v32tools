#!/bin/sh
# v32t-package.sh TOOL OUTDIR -- build tools/TOOL here and put its release zip for this system in
# OUTDIR: for when the tool's own release lacks it (say, GitHub had no Mac). `make release-build` calls it.
#
# It runs the tool's own `make release-build`, which builds a copy of the sources, tests it, and writes
# tools/TOOL/build/dist/<name>-VERSION-<os>-<arch>.zip. v32io has nothing to compile: its
# tools/stage-package.sh lays out its one zip for every system.
#
#   MAC_ARCH=x86_64|arm64   on a Mac, the other kind. v32sim and MEDIAtoVIRCON link Homebrew's
#                           libraries, which are of one kind: make those on that kind of Mac
#   CC=, MAKE=, JOBS=       compiler, GNU make, parallel jobs
#   WEBFILES=, WITHOUT_IDE=1, SDL3=   for v32emu: see its docs/BUILD.md
#
# Exit status 3: this tool cannot be built on this system.
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
. "$ROOT/scripts/lib.sh"
[ $# -eq 2 ] || die "usage: v32t-package.sh TOOL OUTDIR"
tool=$1
mkdir -p "$2"; OUT=$(cd "$2" && pwd)
tool_present "$tool" || die "tools/$tool is empty -- run 'make bootstrap'"
V=$(tool_version "$tool"); [ -n "$V" ] || die "$tool: no version found"
target=$(host_target)
# MSYS2's own environment is the only one on Windows that v32sim builds in, and none of the others do
if [ "$tool" = v32sim ]; then
    case $target:${MSYSTEM:-} in windows-*:MSYS) ;; windows-*) warn "v32sim for Windows is made in an MSYS shell, not this one"; exit 3 ;; esac
fi
# named from where this was started
if [ -n "${WEBFILES:-}" ]; then
    [ -e "$WEBFILES" ] || die "WEBFILES: no $WEBFILES"
    WEBFILES=$(cd "$(dirname "$WEBFILES")" && pwd)/$(basename "$WEBFILES"); export WEBFILES
else unset WEBFILES; fi
unset MAKEFLAGS MFLAGS MAKELEVEL MAKEOVERRIDES VERSION DESTDIR PREFIX DEST_LANG DISTNAME 2>/dev/null || :
mk=${MAKE:-make}; have "$mk" || mk=gmake

if [ "$tool" = v32io ]; then
    have zip || die "zip not found"
    P=$(mktemp -d)/package
    (cd "$ROOT/tools/v32io" && sh tools/stage-package.sh "$P")
    zip=v32io-$V.zip
    (cd "$P" && zip -qry "../$zip" .)
    mv -f "$P/../$zip" "$OUT/$zip"
else
    grep -q '^release-build:' "$ROOT/tools/$tool/Makefile" ||
        die "$tool has no 'release-build' rule in its Makefile: is tools/$tool up to date (make update)?"
    # with the vendored flex, if it has been built, or is needed (v32as)
    if [ "$tool" = v32as ] && ! have flex; then
        [ -x "$ROOT/build/deps/bin/flex" ] || "$ROOT/scripts/v32t-flex.sh"
        PATH=$PATH:$ROOT/build/deps/bin; export PATH
    fi
    zip=$tool-$V-$target.zip
    "$mk" -C "$ROOT/tools/$tool" release-build
    # v32cxx has gone by v32c++ too
    [ "$tool" != v32cxx ] || [ -f "$ROOT/tools/$tool/build/dist/$zip" ] || zip=v32c++-$V-$target.zip
    [ -f "$ROOT/tools/$tool/build/dist/$zip" ] || die "$tool: make release-build made no $zip"
    cp "$ROOT/tools/$tool/build/dist/$zip" "$OUT/$zip"
fi
info "made $zip"
