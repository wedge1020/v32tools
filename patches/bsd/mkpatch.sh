#!/bin/bash
# usage: mkpatch.sh <pristine ComputerSoftware> <patched ComputerSoftware> > bsd-support.diff
A=$1; B=$2
for p in DesktopEmulator/CMakeLists.txt DesktopEmulator/Emulator/Main.cpp DesktopEmulator/Emulator/GUI.cpp DevelopmentTools/CMakeLists.txt; do
  diff -u --label "$p" --label "$p" "$A/$p" "$B/$p"
done
true
