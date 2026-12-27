[English](PLATFORMS.md) | **Español** | [Français](PLATFORMS.fr.md) <!-- langlinks -->

# Notas sobre las plataformas

Los requisitos previos de cada herramienta están en la tabla del README; `make doctor` (o `cmake --build build
--target v32t-doctor`) informa de lo que le falta a tu sistema.

## Linux

Instala un compilador de C, GNU make, `git`; `bison`; `flex` (o deja que v32tools compile el que viene incluido,
que necesita `m4`); los archivos de desarrollo de GNU readline para v32sim; `cmake` ≥ 3.16 para la interfaz CMake
(las compilaciones con CMake propias de las herramientas piden ≥ 3.13).

* Debian/Ubuntu: `sudo apt install build-essential git cmake bison flex m4 libreadline-dev`
* Fedora: `sudo dnf install gcc make git cmake bison flex m4 readline-devel`
* Arch: `sudo pacman -S base-devel git cmake bison flex m4 readline`

### Las bibliotecas de MEDIAtoVIRCON

También necesita `pkg-config` y los archivos de desarrollo de FFmpeg (5.1+):

* Debian/Ubuntu: `sudo apt install pkg-config libavformat-dev libavcodec-dev libswscale-dev libswresample-dev libavutil-dev`
* Fedora: `sudo dnf install pkgconf ffmpeg-free-devel`
* macOS: `brew install pkgconf ffmpeg`
* MSYS2: `pacman -S mingw-w64-ucrt-x86_64-pkgconf mingw-w64-ucrt-x86_64-ffmpeg` (UCRT64 shell)
* FreeBSD: `pkg install pkgconf ffmpeg`; OpenBSD: `pkg_add ffmpeg`
* Haiku: `pkgman install ffmpeg6_devel pkgconfig`

Sin ellos, déjala fuera con `SKIP=MEDIAtoVIRCON`.

### La SDL3 de v32emu

v32emu necesita `pkg-config` y SDL3 (3.2 o posterior), y las fuentes de v32sim, que están a su lado en `tools/`:

* Debian 13, Ubuntu 25.04 y posteriores: `sudo apt install pkg-config libsdl3-dev`
* Fedora: `sudo dnf install pkgconf SDL3-devel`
* Arch: `sudo pacman -S pkgconf sdl3`
* macOS: `brew install pkgconf sdl3`
* MSYS2 (UCRT64): `pacman -S mingw-w64-ucrt-x86_64-pkgconf mingw-w64-ucrt-x86_64-sdl3`
* OpenBSD: `pkg_add sdl3`; FreeBSD: `pkg install pkgconf sdl3`

En sistemas más antiguos, `tools/sdl3-native.sh` de v32emu hace una a partir de las fuentes de SDL; se indica con `SDL3=PREFIX`. Sin SDL3 solo se construye
`v32emu-headless`, su programa de pruebas, y la construcción lo dice.

## FreeBSD / OpenBSD / NetBSD

Los Makefiles son de GNU make: `pkg install gmake` y ejecuta `gmake ...` (la interfaz usa `$(MAKE)`, así que
no cambia nada más). Instala `bison`, `flex` (el lex de BSD no es flex), `cmake`, `git`, `readline`.
El uso de `install -d`/`install -m` en las herramientas es portable; la ubicación de las páginas de manual
varía según el sistema, así que es preferible usar `PREFIX=` (p. ej. `/usr/local`) y comprobar `MANPATH`.

El emulador oficial de Vircon32 y las DevTools (ComputerSoftware) no se compilan en los BSD tal como están:
[../patches/bsd/README.md](../patches/bsd/README.md) tiene el parche, los paquetes que hay que instalar
(`cmake gmake pkgconf sdl2 gtk3 png xdg-utils` o los nombres locales) y lo que se ha probado.

## macOS

Las herramientas de línea de órdenes de Xcode proporcionan `cc`, `make` (GNU make 3.81, **antiguo**: instala
`brew install make` y usa `gmake`) y `git`. `brew install cmake bison flex readline`; el bison de Apple es la
versión 2.3, demasiado antigua para algunas gramáticas; pon el de Homebrew primero en el `PATH`
(`export PATH="$(brew --prefix bison)/bin:$PATH"`). Si v32sim no encuentra readline, pasa
`CFLAGS`/`LDFLAGS`... en el entorno como describe el README de esa herramienta.

## Windows

Usa **MSYS2** (https://www.msys2.org/) con la cadena de herramientas **MinGW-w64**, el mismo entorno que
documentan las propias herramientas; las herramientas no admiten MSVC (necesitan `getopt_long`, etc.).

1. En una shell *UCRT64* de MSYS2 (MSYS2 está retirando *MinGW64*; las versiones publicadas usan UCRT64):
   `pacman -S git make mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-cmake bison flex m4 mingw-w64-ucrt-x86_64-readline`
2. A partir de ahí todo funciona como en Linux: `make bootstrap && make build` (la interfaz Makefile necesita
   los `sh`, `awk` y `sed` que proporciona MSYS2).
3. Interfaz CMake desde esa shell: `cmake -G "MSYS Makefiles" -S . -B build` (o
   `-DV32T_CMAKE_GENERATOR="MinGW Makefiles"` / `Ninja` para el generador que usan las compilaciones con CMake
   propias de las herramientas). Desde un `cmd`/PowerShell normal con MinGW y CMake en el `PATH`, la interfaz CMake
   también funciona para las herramientas que se compilan con CMake; las que se compilan con Makefile necesitan
   `make` (`mingw32-make` se encuentra automáticamente). El flex incluido necesita un `sh` de MSYS2; o bien instala
   flex y ponlo en el `PATH`.
4. Ubicaciones de instalación: las compilaciones con CMake propias de las herramientas usan por defecto
   `<Program Files>\Vircon32\v32tools\...` salvo que indiques `-DCMAKE_INSTALL_PREFIX`; las interfaces no tocan el
   prefijo salvo que lo definas. El `~/bin` de `make install` es el directorio personal de MSYS2 (`/home/<you>`),
   no `%USERPROFILE%`.

## Advertencias multiplataforma

* El `install` por usuario varía según el backend (consulta "Dónde va cada cosa" en USAGE.es.md).
* Los enlaces simbólicos (el enlace de v32cc en `~/bin`, los alias de páginas de manual de v32cxx) necesitan el
  modo de desarrollador o ajustes de MSYS2 en Windows (`export MSYS=winsymlinks:nativestrict`).
