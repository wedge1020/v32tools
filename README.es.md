[English](README.md) | **Español** | [Français](README.fr.md) <!-- langlinks -->

# v32tools

Un metarrepositorio para las herramientas de la comunidad de Vircon32. No contiene el código de las
herramientas: **las descarga** (como clones de git independientes en `tools/`) y te da un único lugar
para **compilar, probar, instalar y desinstalar** cualquier selección de ellas, en Linux, BSD, macOS y
Windows (MSYS2/MinGW), mediante un `Makefile` o `cmake`.

| herramienta | qué es                                       | compilación nativa | necesita para compilar  |
|--------|---------------------------------------------------|-----------------|----------------------------|
| v32as  | ensamblador + enlazador                           | Makefile, CMake | cc, flex, bison            |
| v32opt | optimizador de ensamblador                        | Makefile, CMake | cc                         |
| v32sim | depurador / simulador en modo texto               | Makefile        | cc, flex, bison, readline  |
| v32emu | emulador para el escritorio; como página web, con un IDE (`make web ide` en él, ver su docs/BUILD.md) | Makefile | cc, pkg-config, SDL3; las fuentes de v32sim al lado |
| v32cc  | compilador de C + biblioteca de C                 | Makefile, CMake | cc                         |
| v32lua | traductor de un subconjunto de Lua                | Makefile, CMake | cc (flex, bison para regenerar su analizador sintáctico incluido en el repositorio) |
| v32cxx | transpilador de un subconjunto de C++ (`v32c++`, `v32c`) | Makefile, CMake | cc (flex, bison para regenerar su analizador sintáctico incluido en el repositorio) |
| V32BASIC | traductor de BASIC al estilo de QBasic a C (para v32cc) | Makefile, CMake | cc                  |
| v32csharp  | traductor de un subconjunto de C# a C (para v32cc) | Makefile, CMake | cc                        |
| v32io  | bibliotecas v32io / v32dev, manuales, demos       | Makefile, CMake | (ninguna; las demos necesitan las DevTools)|
| MEDIAtoVIRCON | conversor de medios (imágenes, sonidos)    | Makefile, CMake | cc, pkg-config, FFmpeg |

Cada herramienta incluye su README, su manual de usuario y sus páginas de manual de comandos en inglés,
español y francés (`DEST_LANG=en|es|fr` elige el idioma que se instala), una regla `make version` que
estampa una versión `YYYYMMDD-status` en todos los lugares donde aparece, y una regla `make archive`
que escribe `../<tool>-project-YYYYMMDD.zip` (con la fecha tomada de esa versión).

La lista (y el orden en que se procesan las herramientas) está en un único archivo,
[`tools.list`](tools.list), que leen ambas interfaces.

## Inicio rápido

```sh
git clone <this repo> v32tools && cd v32tools
make bootstrap            # git clone every tool in tools.list (a submodule: git submodule update --init)
make doctor               # what is missing on this host?
make                      # = make help
make build                # build everything
make test                 # run the tools' own test targets
make install              # per-user install  (~/bin, ...)
sudo make sysinstall      # system-wide install (/usr/local)
```

Lo mismo con CMake:

```sh
cmake -S . -B build
cmake --build build                         # build everything
cmake --build build --target v32t-test
cmake --build build --target v32t-install   # per-user
cmake --install build                       # system-wide  (add --prefix DIR)
```

Seleccionar herramientas: `make  build   TOOLS="v32as  v32opt"`, `make  v32opt`,
`make v32opt-clean`, `SKIP=v32io`; con CMake: `-DV32T_TOOLS="v32as;v32opt"`,
`--target v32opt`, `--target v32opt-clean`.

No hace falta ningún compilador para *configurar* el metaproyecto; cada herramienta trae sus propios
requisitos (consulta [docs/PLATFORMS.es.md](docs/PLATFORMS.es.md)). Si el sistema no tiene `flex`,
el `deps/flex-2.6.4.tar.gz` incluido en el repositorio se compila automáticamente en `build/deps`
(necesita `m4`), sin tocar el sistema.

## Versiones publicadas

Las [versiones publicadas](https://github.com/wedge1020/v32tools/releases) tienen un zip por plataforma con
todas las herramientas, `v32tools-YYYYMMDD-<os>-<arch>.zip` (Windows, macOS, Linux, Raspberry Pi; OpenBSD y
Haiku con las herramientas que se compilan allí). Descomprímelo en tu carpeta `Vircon32` y añade
`Vircon32/v32tools` a tu `PATH`. `v32tools-YYYYMMDD-src.zip` tiene v32tools y las fuentes de cada herramienta.

Los crea `.github/workflows/release-builds.yml`. No compila nada: reúne los zips que cada herramienta publica
desde su propio flujo de trabajo "Generate Global Binaries", así que primero se publican las herramientas.
Para crear el zip de una plataforma en tu propio ordenador, por ejemplo cuando GitHub no tenía un Mac, y
añadirlo a la versión publicada:

```sh
make release-build        # this system's zip, in build/dist; what has no published zip is built here
make release-upload
```

Consulta [docs/USAGE.es.md](docs/USAGE.es.md). `.github/workflows/ci.yml` compila todo en Linux, macOS y
Windows (MSYS2) en cada push, y `make archive` guarda una instantánea solo de este repositorio como
`../v32tools-project-YYYYMMDD.zip`.

## Documentación

* [docs/USAGE.es.md](docs/USAGE.es.md): todos los objetivos, variables y opciones, para ambas interfaces;
  dónde se instala cada herramienta; ajustes propios de cada herramienta (`DEST_LANG`, `COMPONENTS`, ...).
* [docs/PLATFORMS.es.md](docs/PLATFORMS.es.md): notas y requisitos previos para Linux, BSD, macOS y Windows (MSYS2/MinGW).
* [docs/ADDING-A-TOOL.md](docs/ADDING-A-TOOL.md): añadir una herramienta, importar un archivo comprimido y dar más
  adelante una compilación con CMake a una herramienta que solo tiene Make.
* [docs/DESIGN.md](docs/DESIGN.md): por qué clones independientes, cómo encajan las piezas y problemas conocidos encontrados en las herramientas.

Este README, docs/USAGE.md y docs/PLATFORMS.md también están en español y en francés (`README.es.md`,
`README.fr.md`, `docs/*.es.md`, `docs/*.fr.md`); `make i18ncheck` comprueba que las traducciones conservan
los encabezados y los bloques de código de las páginas en inglés. ADDING-A-TOOL.md, DESIGN.md y los README
de los parches están solo en inglés.

## Compilar las DevTools oficiales sin SDL2

Las DevTools oficiales de Vircon32 (`assemble`, `compile`, `png2vircon`, `wav2vircon`, `packrom`, ...)
requieren SDL2, aunque solo `wav2vircon` la usaba realmente (para leer y convertir archivos WAV; el
ensamblador y el compilador de C solo le pedían su propia carpeta).
[patches/devtools-no-sdl2.diff](patches/README.md) elimina la dependencia, de modo que todas las
herramientas se compilan con un compilador de C++17, CMake y libpng:

```sh
cd ComputerSoftware && patch -p1 < /path/to/v32tools/patches/devtools-no-sdl2.diff
cmake -S DevelopmentTools -B build && cmake --build build -j8
```

Consulta [patches/README.md](patches/README.md) para saber qué cambia y qué se ha probado.

## Compilar el emulador oficial y las DevTools en BSD

La compilación original de ComputerSoftware solo conoce Windows, Linux y macOS.
[patches/bsd/bsd-support.diff](patches/bsd/README.md) añade OpenBSD, FreeBSD y NetBSD
(también DragonFly, en principio) a las compilaciones con CMake de `DesktopEmulator` y `DevelopmentTools`.
Está pensado para el proyecto original; el README tiene los requisitos previos, lo que se ha probado
(primero OpenBSD, los demás solo en simulación) y cómo se combina con los otros parches del emulador:

```sh
cd ComputerSoftware && patch -p0 < /path/to/v32tools/patches/bsd/bsd-support.diff
cmake -S DesktopEmulator -B build-emu && cmake --build build-emu -j4
```

## tiled2vircon con mapas que no son CSV

El `tiled2vircon` original solo lee un mapa si su *Formato de capa de patrones* en Tiled es CSV; con Base64
escribe un `.vmap` erróneo e indica que todo ha ido bien.
[patches/tiled2vircon/tiled2vircon-formats.diff](patches/tiled2vircon/README.md) añade Base64 (sin comprimir)
y XML, y convierte en error los formatos que no puede leer. Está pensado para el proyecto original; su README
(en inglés) lo explica en detalle.

```sh
cd ComputerSoftware && patch -p0 < /path/to/v32tools/patches/tiled2vircon/tiled2vircon-formats.diff
```

## Estructura

```
tools.list            the manifest: tools, build order, host dependencies, git URLs
Makefile              make front end (GNU make)
CMakeLists.txt        CMake front end
cmake/                manifest reader + the CMake driver script (v32t-run.cmake)
.github/              CI (build every tool) and the release workflow (one zip per platform, and the sources)
scripts/              POSIX sh helpers: v32t-run.sh (the make front end's driver), bootstrap,
                      add-tool, import, flex, doctor; v32t-checki18n.py (make i18ncheck)
deps/                 vendored third-party sources (flex 2.6.4 release tarball)
patches/              devtools-no-sdl2.diff: build the official DevTools without SDL2;
                      bsd/: OpenBSD / FreeBSD / NetBSD support for the official emulator and DevTools;
                      tiled2vircon/: tiled2vircon reads Base64 and XML maps
tools/<name>/         the tools (git clones, ignored here)
build/                everything this repository builds itself (ignored by git)
```
