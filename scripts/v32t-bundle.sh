#!/bin/sh
# v32t-bundle.sh [options] OUTDIR [TARGET...] -- one zip per platform with every tool's binaries.
#
# `make release-build` and the release workflow both run this. Each tool publishes its own zips,
# tested on each platform, and they all share one folder layout. This downloads them, checks them against the SHA256SUMS.txt of their
# release, and merges them into OUTDIR/v32tools-STAMP-TARGET.zip (TARGET: linux-x86_64, ...),
# to be unpacked in the Vircon32 folder:
#     v32tools/    the programs, include/, library/, docs/, tools/, and TOOLS.md (what is in it)
#     DevTools/    v32io's headers, where the official compiler looks for them
# It also writes OUTDIR/BINARIES.md: what each zip holds and lacks, for the release page.
#
# The release used for a tool is v<VERSION>, VERSION being the one in tools/<name> (so run
# `make bootstrap` first): binaries and sources then belong together. A draft release does not
# count: nobody but its owner can download from it.
#
#   --strict        a tool without that release is an error. Otherwise its latest published
#                   release is used, or the tool is left out, with a warning.
#   --partial       with --strict: go on without such a tool, or one whose zips do not download,
#                   and say so in OUTDIR/PROBLEMS.txt (the release is a draft then)
#   --stamp STAMP   for the names of the zips (default: today, YYYYMMDD)
#   --skip LIST     tools to leave out (comma separated)
#   --zips DIR      zips made locally (<tool>-VERSION-TARGET.zip) go before published ones
#   --build WHICH   for this system's platform, build from tools/ (scripts/v32t-package.sh):
#                   missing (what has no zip to download), all, or none (the default)
#   --check         try this system's zip: unpack it and run v32t-bundle-check.sh on it
#   TARGET...       only these platforms; `here`: this system's (default: every one that some
#                   tool has a published zip for)
#
# A tool with no zip for a platform is left out of that platform's zip, unless another
# platform's build runs there (stand_in, below). Needs curl, zip and unzip.
#
# It works in a new temporary folder, which it names at the end and does not delete.
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
. "$ROOT/scripts/lib.sh"

strict=0 stamp=$(date -u +%Y%m%d) skip= zips= build=none check=0 partial=0
while [ $# -gt 0 ]; do
    case $1 in
        --strict) strict=1; shift ;;
        --partial) partial=1; shift ;;
        --stamp)  [ $# -ge 2 ] || die "--stamp needs a value"; stamp=$2; shift 2 ;;
        --skip)   [ $# -ge 2 ] || die "--skip needs a value"; skip=$(printf '%s' "$2" | tr -s ' ,' ','); shift 2 ;;
        --zips)   [ -d "${2:-}" ] || die "--zips needs a folder"; zips=$(cd "$2" && pwd); shift 2 ;;
        --build)  build=${2:-}; case $build in missing|all|none) ;; *) die "--build is missing, all or none" ;; esac; shift 2 ;;
        --check)  check=1; shift ;;
        -*)       die "unknown option $1 (see the top of this script)" ;;
        *)        break ;;
    esac
done
[ $# -ge 1 ] || die "usage: v32t-bundle.sh [--strict] [--stamp STAMP] [--skip LIST] OUTDIR [TARGET...]"
mkdir -p "$1"; OUT=$(cd "$1" && pwd); shift
HERE=$(host_target)
targets=
for t in "$@"; do if [ "$t" = here ]; then t=$HERE; fi; targets="$targets${targets:+ }$t"; done
for p in curl zip unzip; do have $p || die "$p not found"; done
for t in $(printf '%s' "$skip" | tr ',' ' '); do
    [ -n "$(manifest_field "$t" 1)" ] || die "--skip: '$t' is not in tools.list"
done

# the same message, also as an annotation on the page of a GitHub run
note() { # error|warning TEXT
    if [ -n "${GITHUB_ACTIONS:-}" ]; then printf '::%s::%s\n' "$1" "$2"; else printf 'v32tools: %s: %s\n' "$1" "$2" >&2; fi
}
sha256() { if have sha256sum; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d' ' -f1; }

# the platform whose build also runs on $1, for a tool that has none of its own there:
# v32sim has no Windows arm64 build, v32emu none named armv8-rpi; their release pages name these
stand_in() {
    case $1 in
        windows-arm64)   echo windows-x86_64 ;;
        linux-armv8-rpi) echo linux-arm64 ;;
    esac
}

# fetch URL FILE: 0 done, 1 there is no such file; anything else ends the script
fetch() {
    _code=$(curl -sSL --retry 5 --retry-delay 2 -o "$2.part" -w '%{http_code}' "$1") || die "could not download $1"
    case $_code in
        200) mv "$2.part" "$2" ;;
        404) return 1 ;;
        *)   die "could not download $1 (HTTP $_code)" ;;
    esac
}

WORK=$(mktemp -d)
mkdir "$WORK/sums" "$WORK/zips" "$WORK/built"
: > "$OUT/PROBLEMS.txt"
problem() { echo "- $*" >> "$OUT/PROBLEMS.txt"; }

# local_zip TOOL VERSION TARGET: one from --zips, if it is there
local_zip() {
    [ -n "$zips" ] || return 0
    _b=$1; [ "$1" != v32cxx ] || _b=v32c++
    for _f in "$zips/$1-$2-$3.zip" "$zips/$_b-$2-$3.zip" "$zips/$1-$2.zip"; do
        if [ -f "$_f" ]; then echo "$_f"; return 0; fi
    done
}
# made_here TOOL VERSION: every platform asked for can have TOOL without a release of it
made_here() {
    [ -n "$targets" ] || return 1
    for _t in $targets; do
        [ -n "$(local_zip "$1" "$2" "$_t")" ] || { [ "$_t" = "$HERE" ] && [ $build != none ]; } || return 1
    done
}

# ---- which release of each tool ------------------------------------------------------
# $WORK/releases: NAME VERSION URL; $WORK/sums/NAME: that release's SHA256SUMS.txt
: > "$WORK/releases"; : > "$WORK/absent"
bad=0
for t in $(manifest_tools); do
    if in_list "$t" "$skip"; then echo "$t" >> "$WORK/absent"; continue; fi
    url=$(manifest_field "$t" 4); url=${url%.git}
    v=$(tool_version "$t")
    if [ -z "$v" ]; then
        note error "$t: no version found in tools/$t (make bootstrap?)"; bad=1; continue
    fi
    if fetch "$url/releases/download/v$v/SHA256SUMS.txt" "$WORK/sums/$t"; then :
    elif made_here "$t" "$v"; then
        info "$t v$v is not published: made here"; : > "$WORK/sums/$t"
    elif [ $strict = 1 ]; then
        note error "$t has no published release v$v with a SHA256SUMS.txt: publish it first (a draft does not count)"
        if [ $partial = 1 ]; then problem "$t is left out: it has no published release v$v"; echo "$t" >> "$WORK/absent"; else bad=1; fi
        continue
    elif fetch "$url/releases/latest/download/SHA256SUMS.txt" "$WORK/sums/$t"; then
        new=$v
        v=$(sed -n 's/^.*-\([0-9]\{8\}-[A-Za-z0-9]*\).*\.zip$/\1/p' "$WORK/sums/$t" | head -n 1)
        [ -n "$v" ] || die "$t: no version in the file names of its latest release"
        note warning "$t v$new is not published: using $v, its latest release"
    else
        note warning "$t has no published release: left out"
        echo "$t" >> "$WORK/absent"; continue
    fi
    echo "$t $v $url" >> "$WORK/releases"
done
[ $bad = 0 ] || exit 1
[ -s "$WORK/releases" ] || die "no tool has a published release"

# zip_name TOOL VERSION TARGET: the tool's zip for TARGET, or its one zip for every system
# (v32io); looked up by its ending, as v32cxx's files are called v32c++-...
zip_name() {
    tr -d '*\r' < "$WORK/sums/$1" | awk -v a="-$2-$3.zip" -v b="-$2.zip" '
        function ends(s, e) { return length(s) > length(e) && substr(s, length(s) - length(e) + 1) == e }
        !f && (ends($2, a) || ends($2, b)) { print $2; f = 1 }'
}

if [ -z "$targets" ]; then
    # every platform in the file names; `web` is v32emu's pages for a web server
    targets=$(while read -r t v url; do
        tr -d '*\r' < "$WORK/sums/$t" | awk '{ print $2 }' | sed -n "s/^.*-$v-\(.*\)\.zip$/\1/p"
    done < "$WORK/releases" | grep -v '^web$' | sort -u)
fi

# get TOOL VERSION URL FILE: download once, and check
get() {
    [ ! -f "$WORK/zips/$4" ] || return 0
    fetch "$3/releases/download/v$2/$(printf '%s' "$4" | sed 's/+/%2B/g')" "$WORK/zips/$4" ||
        die "$1: $4 is in SHA256SUMS.txt but not in the release"
    want=$(tr -d '*\r' < "$WORK/sums/$1" | awk -v f="$4" '$2 == f { print $1 }')
    [ "$(sha256 "$WORK/zips/$4")" = "$want" ] || { mv "$WORK/zips/$4" "$WORK/bad.zip"; die "$1: $4 does not match its SHA256SUMS.txt"; }
}

# add TOOL ZIP DIR: unpack ZIP into DIR/stage. A zip with a v32tools/ folder is laid out for the
# Vircon32 folder (v32io), any other for v32tools/ itself. Two tools may not bring the same
# file, upper and lower case being the same on Windows and macOS. Only LICENSE is in all of them:
# one copy stays at the top, and one that reads differently goes to docs/TOOL/.
add() {
    from=$3/$1
    mkdir "$from"
    if unzip -l "$2" | grep -q ' v32tools/'; then unzip -q "$2" -d "$from"
    else unzip -q "$2" -d "$from/v32tools"; fi
    l=$from/v32tools/LICENSE
    if [ -f "$l" ] && [ -f "$3/stage/v32tools/LICENSE" ]; then
        tr -d '\r' < "$l" > "$3/l1"; tr -d '\r' < "$3/stage/v32tools/LICENSE" > "$3/l2"
        if cmp -s "$3/l1" "$3/l2"; then mv "$l" "$3/$1.LICENSE"
        else mkdir -p "$from/v32tools/docs/$1"; mv "$l" "$from/v32tools/docs/$1/LICENSE"; fi
    fi
    (cd "$from" && find . ! -type d) | tr 'A-Z' 'a-z' | sort > "$3/new"
    twice=$(sort "$3/files" "$3/new" | uniq -d | tr '\n' ' ')
    [ -z "$twice" ] || die "$1: $(basename "$2") has files that another tool brought already: $twice"
    cat "$3/new" >> "$3/files"
    (cd "$from" && tar cf - .) | (cd "$3/stage" && tar xf -)
}

# build_here: for this system's platform, sets f to a zip of $t made from tools/$t
build_here() {
    [ "$target" = "$HERE" ] || return 0
    _web=${WEBFILES:-}
    if [ "$t" = v32emu ] && [ -z "$_web" ] && [ -z "${WITHOUT_IDE:-}" ]; then
        # its IDE's pages: the same files for every system, in the release's web zip
        _w=$(zip_name v32emu "$v" web)
        if [ -n "$_w" ]; then get v32emu "$v" "$url" "$_w"; _web=$WORK/zips/$_w; fi
    fi
    _rc=0
    WEBFILES=$_web "$ROOT/scripts/v32t-package.sh" "$t" "$WORK/built/$t" </dev/null || _rc=$?
    case $_rc in
        0) ;;
        3) return 0 ;;
        *) die "$t could not be built here (above). To go on without it: SKIP=$t" ;;
    esac
    f=$(ls "$WORK/built/$t"/*.zip)
    [ -f "$f" ] || die "$t: no zip came out of its build"
}

# ---- one zip per platform ------------------------------------------------------------
{
    echo "| zip | tools | not in it |"
    echo "| --- | --- | --- |"
} > "$OUT/BINARIES.md"
for target in $targets; do
    B=$WORK/$target; mkdir -p "$B/stage/v32tools"; : > "$B/files"; : > "$B/rows"
    missing=$(tr '\n' ' ' < "$WORK/absent"); n=0
    while read -r t v url; do
        # in this order: a local zip, a build (--build all), the published zip, the published
        # one of a platform whose programs run here too, a build (--build missing)
        f=$(local_zip "$t" "$v" "$target") how=", made locally"
        if [ -z "$f" ] && [ $build = all ]; then build_here; fi
        if [ -z "$f" ]; then
            z=$(zip_name "$t" "$v" "$target")
            if [ -z "$z" ]; then
                other=$(stand_in "$target")
                [ -z "$other" ] || z=$(zip_name "$t" "$v" "$other")
            fi
            if [ -n "$z" ]; then
                if (get "$t" "$v" "$url" "$z"); then f=$WORK/zips/$z how=
                elif [ $partial = 1 ]; then problem "$target: $z did not download as it should"
                else exit 1; fi
            fi
        fi
        if [ -z "$f" ] && [ $build = missing ]; then build_here; fi
        if [ -z "$f" ]; then
            missing="$missing$t "; note warning "$target: $t $v has no zip for it"; continue
        fi
        add "$t" "$f" "$B"
        n=$((n + 1))
        echo "| [$t]($url/releases/tag/v$v) | $v | \`$(basename "$f")\`$how |" >> "$B/rows"
    done < "$WORK/releases"
    if [ $n = 0 ] && [ $partial = 1 ]; then problem "$target: no tool has a zip for it"; continue; fi
    [ $n -gt 0 ] || die "$target: no tool has a zip for it"
    missing=$(printf '%s' "$missing" | sed 's/ $//; s/ /, /g')
    {
        echo "# v32tools $stamp, $target"
        echo
        echo "The Vircon32 community tools, as each of them released it. Unpack this zip in your"
        echo "\`Vircon32\` folder (\`/usr/local/Vircon32\`, or \`C:\\Program Files\\Vircon32\` on Windows), or in"
        echo "any other: the programs find their files beside themselves. Put the \`v32tools\` folder on"
        echo "your \`PATH\`. \`DevTools/include\` has v32io's headers, for the official DevTools' compiler."
        echo
        echo "| tool | version | from |"
        echo "| --- | --- | --- |"
        cat "$B/rows"
        [ -z "$missing" ] || { echo; echo "Not in this zip: $missing."; }
        echo
        echo "v32sim needs GNU readline (included on Windows), and MEDIAtoVIRCON needs FFmpeg's"
        echo "libraries; their pages say which. Documents and manual pages are in \`docs/\`, by tool."
    } > "$B/stage/v32tools/TOOLS.md"
    zip=v32tools-$stamp-$target.zip
    (cd "$B/stage" && zip -qry "$B/$zip" .)   # -y: keep links (MEDIAtoVIRCON's other names)
    mv -f "$B/$zip" "$OUT/$zip"
    binaries_row "$OUT/$zip" >> "$OUT/BINARIES.md"
    info "$zip: $n tools${missing:+ (without $missing)}"
    if [ $check = 1 ] && [ "$target" = "$HERE" ]; then
        mkdir "$B/try"; unzip -q "$OUT/$zip" -d "$B/try"
        "$ROOT/scripts/v32t-bundle-check.sh" "$B/try/v32tools" || die "$zip: the programs in it do not work here (above)"
    fi
done
info "done; the downloads and unpacked files are still in $WORK"
