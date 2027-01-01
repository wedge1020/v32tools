#!/bin/sh
# v32t-release-upload.sh [ZIP...], by `make release-upload [FILES=...]`: put platform zips into the
# v32tools release on GitHub (a draft too), their checksums into its SHA256SUMS.txt, and their lines
# into the table of its text. Files of the same name there are replaced.
# Without ZIP: those in build/dist with today's stamp (STAMP=, default: the date in VERSION).
# It asks before it changes anything; YES=1: does not. REPO=owner/name: another repository.
# Needs GitHub's program: https://cli.github.com, `gh auth login` once.
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
. "$ROOT/scripts/lib.sh"
S=${STAMP:-$(head -n 1 "$ROOT/VERSION" | cut -c1-8)} REPO=${REPO:-wedge1020/v32tools}
for p in gh unzip; do have $p || die "release-upload: $p is needed (gh: https://cli.github.com, then gh auth login)"; done
if [ $# = 0 ]; then
    for z in "$ROOT/build/dist/v32tools-$S"-*.zip; do [ ! -f "$z" ] || set -- "$@" "$z"; done
    [ $# -gt 0 ] || die "release-upload: no zip of $S in build/dist. make release-build makes it (STAMP= for another date)"
fi
for z in "$@"; do
    [ -f "$z" ] || die "release-upload: no $z. make release-build makes it"
    case $(basename "$z") in
        *-test-*) die "release-upload: $z is of a test run" ;;
        "v32tools-$S-"*) ;;
        *) die "release-upload: $z is not of $S (STAMP=...)" ;;
    esac
    unzip -p "$z" v32tools/TOOLS.md >/dev/null 2>&1 || die "release-upload: $z is not a platform zip (no TOOLS.md in it)"
done
T=$(mktemp -d)
gh release view "v$S" -R "$REPO" --json body -q .body > "$T/body" ||
    die "release-upload: $REPO has no release v$S. The workflow makes it (Actions, Release Bundles, release). Another date: STAMP="
echo "Into the release v$S of $REPO:"
for z in "$@"; do binaries_row "$z" | tee -a "$T/rows"; done
if [ -z "${YES:-}" ]; then printf 'Go on? [y/N] '; read -r a; case $a in y|Y|yes) ;; *) exit 1 ;; esac; fi

# the checksums that are there, with these replaced. A failed download must not lose the others'
if gh release view "v$S" -R "$REPO" --json assets -q '.assets[].name' | grep -qx SHA256SUMS.txt; then
    gh release download "v$S" -R "$REPO" -p SHA256SUMS.txt -O "$T/sums"
else : > "$T/sums"; fi
for z in "$@"; do
    n=$(basename "$z")
    awk -v n="$n" '$2 != n && $2 != "*" n' "$T/sums" > "$T/x"; mv "$T/x" "$T/sums"
    printf '%s  %s\n' "$( (sha256sum "$z" 2>/dev/null || shasum -a 256 "$z") | cut -d' ' -f1)" "$n" >> "$T/sums"
done
sort -k2 "$T/sums" > "$T/SHA256SUMS.txt"
gh release upload "v$S" -R "$REPO" --clobber "$@" "$T/SHA256SUMS.txt"

# the table between the two marks that release-builds.yml puts around it
if grep -q '<!-- binaries -->' "$T/body" && grep -q '<!-- /binaries -->' "$T/body"; then
    tr -d '\r' < "$T/body" | awk -F'`' -v rows="$T/rows" '
        BEGIN { while ((getline r < rows) > 0) { split(r, p, "`"); new[p[2]] = r; order[++k] = p[2] } }
        /^<!-- \/binaries -->/ { for (i = 1; i <= k; i++) if (order[i] in new) print new[order[i]] }
        /^\| `/ && ($2 in new) { print new[$2]; delete new[$2]; next }
        { print }' > "$T/notes"
    gh release edit "v$S" -R "$REPO" --notes-file "$T/notes" >/dev/null
else
    warn "the release's text has no table of the zips to bring up to date"
fi
cat "$T/SHA256SUMS.txt"
