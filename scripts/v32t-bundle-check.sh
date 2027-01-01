#!/bin/sh
# v32t-bundle-check.sh DIR -- do the programs of an unpacked platform zip run here, together?
#
# DIR is its v32tools folder (see v32t-bundle.sh). Every program must report the version that
# TOOLS.md gives, and a BASIC and a C# program must become cartridge binaries with the v32cc and
# v32as that are beside the translators. MEDIAtoVIRCON only gets a warning: it runs where the
# FFmpeg it was linked against is installed; so does v32sim on Windows, where it is experimental (its
# MSYS runtime may not like the one of the shell that runs this). Writes to a new temporary folder, not to DIR.
set -eu
[ $# -eq 1 ] && [ -f "$1/TOOLS.md" ] || { echo "usage: v32t-bundle-check.sh DIR (the v32tools folder of an unpacked zip)" >&2; exit 2; }
D=$(cd "$1" && pwd)
cd "$(mktemp -d)"
bad=0
note() { # error|warning TEXT
    if [ -n "${GITHUB_ACTIONS:-}" ]; then printf '::%s::%s\n' "$1" "$2"; else printf '%s: %s\n' "$1" "$2"; fi
    [ "$1" = warning ] || bad=1
}
# the version in TOOLS.md's row "| [TOOL](URL) | VERSION | ..."
version() { awk -F'|' -v t=" [$1](" 'index($2, t) == 1 { gsub(/ /, "", $3); print $3 }' "$D/TOOLS.md"; }
prog() { if [ -f "$D/$1.exe" ]; then echo "$D/$1.exe"; else echo "$D/$1"; fi; }

for p in v32as:v32as v32as:v32asld v32opt:v32opt v32sim:v32sim v32emu:v32emu-headless v32cc:v32cc \
         v32lua:v32lua v32cxx:v32c++ V32BASIC:V32BASIC v32csharp:v32csharp MEDIAtoVIRCON:MEDIAtoVIRCON; do
    tool=${p%%:*} name=${p#*:}
    v=$(version "$tool")
    [ -n "$v" ] || { echo "--     $name: not in this zip"; continue; }
    level=error
    case $tool:$(prog "$name") in MEDIAtoVIRCON:*|v32sim:*.exe) level=warning ;; esac
    if out=$("$(prog "$name")" --version 2>&1 </dev/null); then
        case $out in
            *"$v"*) echo "ok     $name $v" ;;
            *)      note $level "$name --version does not say $v: $(echo "$out" | head -n 1)" ;;
        esac
    else
        note $level "$name does not run here: $(echo "$out" | head -n 1)"
    fi
done

if [ -n "$(version v32cc)" ] && [ -n "$(version v32as)" ]; then
    V32CC= V32AS=; unset V32CC V32AS
    printf 'PRINT "HELLO"\n' > hello.bas
    printf 'using System;\nclass Hello { static void Main() { Console.WriteLine("HELLO"); } }\n' > hello.cs
    for p in V32BASIC:bas v32csharp:cs; do
        name=${p%%:*} ext=${p#*:}
        [ -n "$(version "$name")" ] || continue
        if "$(prog "$name")" hello.$ext -o $ext.vbin > $ext.log 2>&1 </dev/null && [ -s $ext.vbin ]; then
            echo "ok     hello.$ext to a cartridge binary: $name, v32cc, v32as"
        else
            note error "$name made no cartridge binary with the v32cc and v32as beside it: $(tail -n 3 $ext.log | tr '\n' ' ')"
        fi
    done
fi
exit $bad
