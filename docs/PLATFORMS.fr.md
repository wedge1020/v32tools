[English](PLATFORMS.md) | [Español](PLATFORMS.es.md) | **Français** <!-- langlinks -->

# Notes sur les plateformes

Les prérequis de chaque outil figurent dans le tableau du README ; `make doctor` (ou `cmake --build build
--target v32t-doctor`) indique ce qui manque à votre hôte.

## Linux

Installez un compilateur C, GNU make, `git` ; `bison` ; `flex` (ou laissez v32tools compiler celui qui est fourni,
qui nécessite `m4`) ; les fichiers de développement de GNU readline pour v32sim ; `cmake` ≥ 3.16 pour l'interface
CMake (les compilations CMake propres aux outils demandent ≥ 3.13).

* Debian/Ubuntu : `sudo apt install build-essential git cmake bison flex m4 libreadline-dev`
* Fedora : `sudo dnf install gcc make git cmake bison flex m4 readline-devel`
* Arch : `sudo pacman -S base-devel git cmake bison flex m4 readline`

### Les bibliothèques de MEDIAtoVIRCON

Il nécessite aussi `pkg-config` et les fichiers de développement de FFmpeg (5.1+) :

* Debian/Ubuntu : `sudo apt install pkg-config libavformat-dev libavcodec-dev libswscale-dev libswresample-dev libavutil-dev`
* Fedora : `sudo dnf install pkgconf ffmpeg-free-devel`
* macOS : `brew install pkgconf ffmpeg`
* MSYS2 : `pacman -S mingw-w64-ucrt-x86_64-pkgconf mingw-w64-ucrt-x86_64-ffmpeg` (UCRT64 shell)
* FreeBSD : `pkg install pkgconf ffmpeg` ; OpenBSD : `pkg_add ffmpeg`
* Haiku : `pkgman install ffmpeg6_devel pkgconfig`

Sans eux, laissez-le de côté avec `SKIP=MEDIAtoVIRCON`.

### La SDL3 de v32emu

v32emu a besoin de `pkg-config` et de SDL3 (3.2 ou plus récente), et des sources de v32sim, qui sont à côté de lui dans `tools/` :

* Debian 13, Ubuntu 25.04 et suivantes : `sudo apt install pkg-config libsdl3-dev`
* Fedora : `sudo dnf install pkgconf SDL3-devel`
* Arch : `sudo pacman -S pkgconf sdl3`
* macOS : `brew install pkgconf sdl3`
* MSYS2 (UCRT64) : `pacman -S mingw-w64-ucrt-x86_64-pkgconf mingw-w64-ucrt-x86_64-sdl3`
* OpenBSD : `pkg_add sdl3` ; FreeBSD : `pkg install pkgconf sdl3`

Sur des systèmes plus anciens, `tools/sdl3-native.sh` de v32emu en fait une à partir des sources de SDL ; on la nomme avec `SDL3=PREFIX`. Sans SDL3, seul
`v32emu-headless`, son programme de test, est construit, et la construction le dit.

## FreeBSD / OpenBSD / NetBSD

Les Makefiles sont pour GNU make : `pkg install gmake` puis lancez `gmake ...` (l'interface utilise `$(MAKE)`,
donc rien d'autre ne change). Installez `bison`, `flex` (le lex de BSD n'est pas flex), `cmake`, `git`, `readline`.
L'usage que font les outils de `install -d`/`install -m` est portable ; l'emplacement des pages de manuel diffère
selon le système, préférez donc `PREFIX=` (par ex. `/usr/local`) et vérifiez `MANPATH`.

L'émulateur officiel de Vircon32 et les DevTools (ComputerSoftware) ne se compilent pas tels quels sous les BSD :
[../patches/bsd/README.md](../patches/bsd/README.md) contient le correctif, les paquets à installer
(`cmake gmake pkgconf sdl2 gtk3 png xdg-utils` ou leurs noms locaux) et ce qui a été testé.

## macOS

Les outils en ligne de commande de Xcode fournissent `cc`, `make` (GNU make 3.81, **ancien** : installez
`brew install make` et utilisez `gmake`) et `git`. `brew install cmake bison flex readline` ; le bison d'Apple est
en version 2.3, trop ancienne pour certaines grammaires ; placez celui de Homebrew en premier dans le `PATH`
(`export PATH="$(brew --prefix bison)/bin:$PATH"`). Si v32sim ne trouve pas readline, passez
`CFLAGS`/`LDFLAGS`... dans l'environnement comme le décrit le README de cet outil.

## Windows

Utilisez **MSYS2** (https://www.msys2.org/) avec la chaîne d'outils **MinGW-w64**, le même environnement que
celui que documentent les outils eux-mêmes ; MSVC n'est pas pris en charge par les outils (ils ont besoin de
`getopt_long`, etc.).

1. Dans un shell *UCRT64* de MSYS2 (MSYS2 retire *MinGW64* ; les versions publiées utilisent UCRT64) :
   `pacman -S git make mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-cmake bison flex m4 mingw-w64-ucrt-x86_64-readline`
2. Ensuite, tout fonctionne comme sous Linux : `make bootstrap && make build` (l'interface Makefile a besoin des
   `sh`, `awk` et `sed` que fournit MSYS2).
3. Interface CMake depuis ce shell : `cmake -G "MSYS Makefiles" -S . -B build` (ou
   `-DV32T_CMAKE_GENERATOR="MinGW Makefiles"` / `Ninja` pour le générateur utilisé par les compilations CMake
   propres aux outils). Depuis un simple `cmd`/PowerShell avec MinGW et CMake dans le `PATH`, l'interface CMake
   fonctionne aussi pour les outils compilés avec CMake ; les outils compilés avec un Makefile ont besoin de `make`
   (`mingw32-make` est trouvé automatiquement). Le flex fourni nécessite un `sh` de MSYS2 ; sinon installez flex et
   placez-le dans le `PATH`.
4. Emplacements d'installation : les compilations CMake propres aux outils utilisent par défaut
   `<Program Files>\Vircon32\v32tools\...` sauf si vous indiquez `-DCMAKE_INSTALL_PREFIX` ; les interfaces ne
   touchent pas au préfixe sauf si vous le définissez. Le `~/bin` de `make install` est le répertoire personnel de
   MSYS2 (`/home/<you>`), et non `%USERPROFILE%`.

## Mises en garde multiplateformes

* L'`install` par utilisateur diffère selon le backend (voir USAGE.fr.md, « Où vont les fichiers »).
* Les liens symboliques (le lien de v32cc dans `~/bin`, les alias de pages de manuel de v32cxx) nécessitent le
  mode développeur ou des réglages de MSYS2 sous Windows (`export MSYS=winsymlinks:nativestrict`).
