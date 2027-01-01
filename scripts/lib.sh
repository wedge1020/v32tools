# lib.sh -- shared helpers for the v32tools scripts (POSIX sh; source it, do not run it)
#
# Needs $ROOT (the repository root) to be set by the caller.

MANIFEST=${V32T_MANIFEST:-$ROOT/tools.list}

die()  { printf 'v32tools: error: %s\n' "$*" >&2; exit 1; }
warn() { printf 'v32tools: warning: %s\n' "$*" >&2; }
info() { printf '%s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }

# manifest_tools: the tool names, in build order
manifest_tools() {
    awk '!/^[ \t]*(#|$)/ { print $1 }' "$MANIFEST"
}

# manifest_field NAME N: column N (1-based) of NAME's row; empty if there is no such tool
manifest_field() {
    awk -v t="$1" -v n="$2" '!/^[ \t]*#/ && $1 == t { print $n; exit }' "$MANIFEST"
}

# manifest_desc NAME: the description column (everything after the 4th)
manifest_desc() {
    awk -v t="$1" '!/^[ \t]*#/ && $1 == t { $1 = $2 = $3 = $4 = ""; sub(/^ +/, ""); print; exit }' "$MANIFEST"
}

# in_list ITEM COMMA,LIST
in_list() {
    case ",$2," in *",$1,"*) return 0 ;; esac
    return 1
}

# tool_present NAME: does tools/NAME hold a buildable tree?
tool_present() {
    [ -f "$ROOT/tools/$1/Makefile" ] || [ -f "$ROOT/tools/$1/CMakeLists.txt" ]
}

# is_submodule NAME: is tools/NAME a real submodule (a gitlink in this repository)?
# A leftover .gitmodules entry without one does not count.
is_submodule() {
    git -C "$ROOT" ls-files --stage -- "tools/$1" 2>/dev/null | grep -q '^160000 '
}

# have_cc: any C compiler
have_cc() { have cc || have gcc || have clang || have "${CC:-cc}"; }

# tool_version NAME: the version tools/NAME's sources carry (YYYYMMDD-status), empty if none is
# found: the version #define of its header, or its VERSION file (v32io)
tool_version() {
    _v=$(grep -rhoE '^#define[[:space:]]+([A-Z0-9]+_)?VERSION[[:space:]]+"[^"]+"' \
             "$ROOT/tools/$1/inc" "$ROOT/tools/$1/host/version.h" 2>/dev/null | head -n 1 | sed 's/.*"\(.*\)"/\1/')
    [ -n "$_v" ] || _v=$(head -n 1 "$ROOT/tools/$1/VERSION" 2>/dev/null | tr -d '[:space:]')
    printf '%s' "$_v"
}

# host_target: this system as the release zips name it (macos-arm64, linux-x86_64, windows-x86_64 ...).
# On a Mac, MAC_ARCH=x86_64 or arm64 names the other kind
host_target() {
    case $(uname -s) in
        Darwin) _o=macos ;; MINGW*|MSYS*|UCRT*|CLANG*|CYGWIN*) _o=windows ;;
        *) _o=$(uname -s | tr 'A-Z' 'a-z') ;;
    esac
    _a=$(uname -m | sed 's/^aarch64$/arm64/; s/^amd64$/x86_64/; s/^armv7.*/armv7-rpi/')
    # MSYS2's uname can name the emulated machine on ARM: its environment says what it compiles for
    [ "${MSYSTEM:-}" != CLANGARM64 ] || _a=arm64
    if [ $_o = macos ]; then _a=${MAC_ARCH:-$_a}; fi
    echo "$_o-$_a"
}

# binaries_row ZIP: a platform zip's line in the release page's table, from the TOOLS.md in it
binaries_row() {
    unzip -p "$1" v32tools/TOOLS.md | awk -v z="$(basename "$1")" -v all="$(manifest_tools | wc -l | tr -d ' ')" '
        /^\| \[/ { n++ }
        sub(/^Not in this zip: /, "") { sub(/\.$/, ""); lacks = $0 }
        END { printf "| `%s` | %d of %d | %s |\n", z, n, all, lacks == "" ? "-" : lacks }'
}
