[English](README.md) | [Español](README.es.md) | **Français** <!-- langlinks -->

# v32tools

Un méta-dépôt pour les outils de la communauté Vircon32. Il ne contient pas le code des outils : il
**les récupère** (sous forme de clones git indépendants dans `tools/`) et vous offre un seul endroit
pour **compiler, tester, installer et désinstaller** n'importe quelle sélection d'entre eux, sous Linux,
BSD, macOS et Windows (MSYS2/MinGW), au moyen d'un `Makefile` ou de `cmake`.

| outil  | rôle                                              | compilation native | requis pour compiler      |
|--------|---------------------------------------------------|-----------------|----------------------------|
| v32as  | assembleur + éditeur de liens                     | Makefile, CMake | cc, flex, bison            |
| v32opt | optimiseur d'assembleur                           | Makefile, CMake | cc                         |
| v32sim | débogueur / simulateur en mode texte              | Makefile        | cc, flex, bison, readline  |
| v32emu | émulateur pour le bureau ; en page web, avec un IDE (`make web ide` dedans, voir son docs/BUILD.md) | Makefile | cc, pkg-config, SDL3 ; les sources de v32sim à côté |
| v32cc  | compilateur C + bibliothèque C                    | Makefile, CMake | cc                         |
| v32lua | traducteur d'un sous-ensemble de Lua              | Makefile, CMake | cc (flex, bison pour régénérer son analyseur syntaxique versionné) |
| v32cxx | transpileur d'un sous-ensemble de C++ (`v32c++`, `v32c`) | Makefile, CMake | cc (flex, bison pour régénérer son analyseur syntaxique versionné) |
| V32BASIC | traducteur de BASIC à la QBasic vers C (pour v32cc) | Makefile, CMake | cc                     |
| v32csharp  | traducteur d'un sous-ensemble de C# vers C (pour v32cc) | Makefile, CMake | cc                   |
| v32io  | bibliothèques v32io / v32dev, manuels, démos      | Makefile, CMake | (aucun ; les démos nécessitent les DevTools)|
| MEDIAtoVIRCON | convertisseur de médias (images, sons)     | Makefile, CMake | cc, pkg-config, FFmpeg |

Chaque outil fournit son README, son manuel de l'utilisateur et ses pages de manuel de commandes en
anglais, en espagnol et en français (`DEST_LANG=en|es|fr` choisit la langue installée), une règle
`make version` qui inscrit une version `YYYYMMDD-status` partout où elle apparaît, et une règle
`make archive` qui écrit `../<tool>-project-YYYYMMDD.zip` (la date étant tirée de cette version).

La liste (et l'ordre dans lequel les outils sont traités) se trouve dans un seul fichier,
[`tools.list`](tools.list), lu par les deux interfaces.

## Démarrage rapide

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

La même chose avec CMake :

```sh
cmake -S . -B build
cmake --build build                         # build everything
cmake --build build --target v32t-test
cmake --build build --target v32t-install   # per-user
cmake --install build                       # system-wide  (add --prefix DIR)
```

Choisir des outils : `make  build   TOOLS="v32as  v32opt"`, `make  v32opt`,
`make v32opt-clean`, `SKIP=v32io` ; avec CMake : `-DV32T_TOOLS="v32as;v32opt"`,
`--target v32opt`, `--target v32opt-clean`.

Aucun compilateur n'est nécessaire pour *configurer* le méta-projet ; chaque outil apporte ses propres
prérequis (voir [docs/PLATFORMS.fr.md](docs/PLATFORMS.fr.md)). Si l'hôte n'a pas `flex`, le
`deps/flex-2.6.4.tar.gz` fourni avec le dépôt est compilé automatiquement dans `build/deps`
(nécessite `m4`), sans toucher au système.

## Versions publiées

Les [versions publiées](https://github.com/wedge1020/v32tools/releases) ont un zip par plateforme avec tous
les outils, `v32tools-YYYYMMDD-<os>-<arch>.zip` (Windows, macOS, Linux, Raspberry Pi ; OpenBSD et Haiku avec
les outils qui s'y compilent). Décompressez-le dans votre dossier `Vircon32` et ajoutez `Vircon32/v32tools` à
votre `PATH`. `v32tools-YYYYMMDD-src.zip` contient v32tools et les sources de chaque outil.

C'est `.github/workflows/release-builds.yml` qui les crée. Il ne compile rien : il réunit les zips que chaque
outil publie depuis son propre workflow « Generate Global Binaries » ; les outils sont donc publiés d'abord.
Pour créer le zip d'une plateforme sur votre propre ordinateur, par exemple quand GitHub n'avait pas de Mac,
et l'ajouter à la version publiée :

```sh
make release-build        # this system's zip, in build/dist; what has no published zip is built here
make release-upload
```

Voir [docs/USAGE.fr.md](docs/USAGE.fr.md). `.github/workflows/ci.yml` compile tout sous Linux, macOS et
Windows (MSYS2) à chaque push, et `make archive` enregistre un instantané de ce dépôt seul sous le nom
`../v32tools-project-YYYYMMDD.zip`.

## Documentation

* [docs/USAGE.fr.md](docs/USAGE.fr.md) : toutes les cibles, variables et options, pour les deux
  interfaces ; l'emplacement d'installation de chaque outil ; les réglages propres à chaque outil
  (`DEST_LANG`, `COMPONENTS`, ...).
* [docs/PLATFORMS.fr.md](docs/PLATFORMS.fr.md) : notes et prérequis pour Linux, BSD, macOS et Windows (MSYS2/MinGW).
* [docs/ADDING-A-TOOL.md](docs/ADDING-A-TOOL.md) : ajouter un outil, importer une archive, doter plus tard
  d'une compilation CMake un outil qui n'a que Make.
* [docs/DESIGN.md](docs/DESIGN.md) : pourquoi des clones indépendants, comment les pièces s'assemblent, problèmes connus trouvés dans les outils.

Ce README, docs/USAGE.md et docs/PLATFORMS.md existent aussi en espagnol et en français (`README.es.md`,
`README.fr.md`, `docs/*.es.md`, `docs/*.fr.md`) ; `make i18ncheck` vérifie que les traductions
conservent les titres et les blocs de code des pages anglaises. ADDING-A-TOOL.md, DESIGN.md et les
README des correctifs n'existent qu'en anglais.

## Compiler les DevTools officielles sans SDL2

Les DevTools officielles de Vircon32 (`assemble`, `compile`, `png2vircon`, `wav2vircon`, `packrom`,
...) exigent SDL2, alors que seul `wav2vircon` s'en servait vraiment (pour lire et convertir des
fichiers WAV ; l'assembleur et le compilateur C ne lui demandaient que leur propre dossier).
[patches/devtools-no-sdl2.diff](patches/README.md) supprime cette dépendance, si bien que tous les
outils se compilent avec un compilateur C++17, CMake et libpng :

```sh
cd ComputerSoftware && patch -p1 < /path/to/v32tools/patches/devtools-no-sdl2.diff
cmake -S DevelopmentTools -B build && cmake --build build -j8
```

Voir [patches/README.md](patches/README.md) pour ce qui change et ce qui a été testé.

## Compiler l'émulateur officiel et les DevTools sous BSD

La compilation d'origine de ComputerSoftware ne connaît que Windows, Linux et macOS.
[patches/bsd/bsd-support.diff](patches/bsd/README.md) ajoute OpenBSD, FreeBSD et NetBSD
(ainsi que DragonFly, en principe) aux compilations CMake de `DesktopEmulator` et `DevelopmentTools`.
Il est destiné au projet amont ; le README donne les prérequis, ce qui a été testé (d'abord OpenBSD,
les autres seulement en simulation) et la façon dont il se combine avec les autres correctifs de
l'émulateur :

```sh
cd ComputerSoftware && patch -p0 < /path/to/v32tools/patches/bsd/bsd-support.diff
cmake -S DesktopEmulator -B build-emu && cmake --build build-emu -j4
```

## tiled2vircon avec des cartes qui ne sont pas en CSV

Le `tiled2vircon` d'origine ne lit une carte que si son *Format de calque de tuiles* dans Tiled est CSV ; avec
Base64, il écrit un `.vmap` faux et annonce une réussite.
[patches/tiled2vircon/tiled2vircon-formats.diff](patches/tiled2vircon/README.md) ajoute Base64 (non compressé)
et XML, et fait une erreur des formats qu'il ne sait pas lire. Il est destiné au projet d'origine ; son README
(en anglais) l'explique en détail.

```sh
cd ComputerSoftware && patch -p0 < /path/to/v32tools/patches/tiled2vircon/tiled2vircon-formats.diff
```

## Organisation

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
