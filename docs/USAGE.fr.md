[English](USAGE.md) | [Español](USAGE.es.md) | **Français** <!-- langlinks -->

# Utiliser v32tools

Deux interfaces, les mêmes opérations. Choisissez celle que vous préférez à chaque appel ; elles
peuvent partager les outils récupérés (mais voir « Arborescences de compilation » plus bas).

## Étapes

| étape          | signification                                                                            |
|----------------|------------------------------------------------------------------------------------------|
| `build`        | compile l'outil (le `all` de l'outil)                                                    |
| `debug`        | compilation de débogage (cible `debug` de l'outil ; backend CMake : type de compilation `Debug`). Ignorée par les outils qui n'en ont pas |
| `test`         | cible `test` de l'outil (ou `check`) ; backend CMake : `ctest`. Certaines suites de tests nécessitent d'autres outils ou les DevTools de Vircon32, voir le README de chaque outil |
| `clean`        | supprime les produits de la compilation                                                  |
| `distclean`    | `clean` + tout ce qui a été généré par ailleurs (le `distclean` de l'outil s'il en a un ; backend CMake : supprime son arborescence de compilation) |
| `install`      | installation **par utilisateur**                                                         |
| `uninstall`    | annule `install`                                                                         |
| `sysinstall`   | installation **pour tout le système** (`/usr/local` par défaut ; peut nécessiter `sudo`) |
| `sysuninstall` | annule `sysinstall`                                                                      |

Les outils sont traités un par un, dans l'ordre de `tools.list`. Le premier échec arrête l'exécution
(`make -k` continue malgré tout).

## Interface Makefile

GNU make est requis (`gmake` sous BSD).

```
make [STEP]                    every selected tool        (default goal: help)
make <tool>                    build one tool
make <tool>-<step>             one step of one tool       make v32as-clean  make v32cc-sysinstall
make list | doctor | status | bootstrap | update | flex | import
```

| variable        | défaut   | effet |
|-----------------|----------|--------|
| `TOOLS`         | `all`    | quels outils ; séparés par des virgules ou des espaces : `TOOLS="v32as v32opt"` |
| `SKIP`          | vide     | outils à laisser de côté |
| `BACKEND`       | `make`   | `make` : le Makefile de chaque outil. `cmake`/`auto` : le `CMakeLists.txt` d'un outil s'il en a un (arborescences de compilation dans `build/cmake/<tool>`), sinon son Makefile |
| `PREFIX`        | celui de l'outil | préfixe d'installation système, pour `sysinstall`/`sysuninstall` (et le `CMAKE_INSTALL_PREFIX` des compilations CMake) |
| `DESTDIR`       | vide     | racine de préparation pour l'empaquetage |
| `USER_PREFIX`   | `$HOME`  | préfixe de l'`install` par utilisateur pour les outils au **backend CMake** (donc `~/bin`, `~/share/man`, comme les Makefiles) |
| `BUILD_TYPE`    | `Release`| backend CMake |
| `JOBS`          | vide     | `-jN` à l'intérieur de chaque outil. Voir la remarque sur v32as plus bas |
| `FLEX`          | `auto`   | `off` : ne jamais compiler le flex fourni |
| `V32T_MAKE_ARGS`, `V32T_CMAKE_ARGS`, `V32T_CMAKE_GENERATOR` | vide | arguments supplémentaires pour le make / la configuration des outils ; générateur pour les outils compilés avec CMake |

Toute autre variable (`DEST_LANG=es`, `COMPONENTS=both`, `CC=clang`, `CFLAGS=...`) parvient aux outils
par l'**environnement**, et non comme une redéfinition en ligne de commande, de sorte que les valeurs
par défaut `?=` propres aux outils la respectent et que leurs affectations internes ne sont pas écrasées.
(Les variables que le Makefile de l'outil affecte avec un simple `=` l'ignorent donc : c'est voulu ici ;
définissez-les dans l'appel propre à l'outil.)

Autres commandes :

* `make bootstrap [TOOLS=...]` : fait un `git clone` de chaque outil dont le répertoire est vide (utilise la
  colonne d'URL de `tools.list` ; `V32T_URL_<name>=...` en remplace une, `V32T_BRANCH_<name>` choisit une branche).
  Les répertoires existants ne sont pas touchés. Un outil enregistré comme sous-module git de ce dépôt est
  initialisé (`git submodule update --init`) au lieu d'être cloné. Les autres clones de `tools/` sont ignorés par ce dépôt : faites vos commits et vos push dans chaque outil.
* Une entrée résiduelle de `.gitmodules` (un sous-module supprimé à la main) est ignorée avec un avertissement ;
  supprimez-la avec `git config -f .gitmodules --remove-section submodule.tools/NAME` et faites un commit.
* `make update [TOOLS=...]` : `git pull --ff-only` dans le clone de chaque outil.
* `make status` : `describe`/branche de chaque outil.
* `make clean` / `distclean` lancent aussi le nettoyage propre à chaque outil, qui peut supprimer les `*.zip`,
  `*.patch` et archives de cet outil : déplacez d'abord ceux que vous voulez garder.
* `make import ARCHIVE=v32as-project.zip [TOOL=v32as] [FORCE=1]` : décompresse un instantané (zip, tar.gz) dans
  `tools/<name>/`, pour les outils que vous n'avez que sous forme d'archive.
* `make flex` / `make flex-rebuild` : compile le flex fourni dans `build/deps`.
* `make archive [ARCHDATE=YYYYMMDD]` : un instantané de ce dépôt (sans les sources des outils) sous le nom
  `../v32tools-project-YYYYMMDD.zip`, daté du jour par défaut. Chaque outil a son propre `make archive`
  (`../<tool>-project-YYYYMMDD.zip`, daté d'après sa version) et `make version VERSION=YYYYMMDD-status`.
  Il copie aussi dans `../` les zips de plateforme de cette date (ou de `STAMP=`) que `make release-build` a laissés dans `build/dist`.
* `make release-build`, `make release-upload` : voir « Zips de publication sur votre propre ordinateur » plus bas.
* `make doctor` : quels programmes de l'hôte existent ; ce qui manque à chaque outil.
* `make i18ncheck` : vérifie que les pages espagnoles et françaises de ce dépôt (`README.es.md`,
  `docs/USAGE.fr.md` ...) conservent la ligne de langues, les titres et les blocs de code des pages anglaises (nécessite python3).

## Interface CMake

```
cmake -S . -B build [options]
cmake --build build [--target T]
cmake --install build [--prefix DIR]       = system install of the selected tools
```

Cibles : `v32t-<step>` pour tous les outils sélectionnés (`v32t-build` est la cible par défaut),
`<tool>` (compilation), `<tool>-<step>`, ainsi que `v32t-flex`, `v32t-doctor`, `v32t-list`.
(`install` lui-même est réservé par CMake, d'où le préfixe `v32t-` ; `v32t-install` est l'installation
*par utilisateur*, `cmake --install` et `v32t-sysinstall` l'installation système.)

| option de cache        | défaut  | effet |
|------------------------|---------|--------|
| `V32T_TOOLS`           | `all`   | `-DV32T_TOOLS="v32as;v32opt"` |
| `V32T_SKIP`            | vide    | outils à laisser de côté |
| `V32T_BACKEND`         | `auto`  | `auto`/`cmake` : CMake quand un outil a un `CMakeLists.txt` ; `make` : toujours les Makefiles |
| `CMAKE_INSTALL_PREFIX` | ceux des outils | préfixe système ; si vous ne le définissez pas, chaque outil garde sa propre valeur par défaut selon la plateforme (elles diffèrent sous Windows) |
| `V32T_USER_PREFIX`     | `$HOME` | préfixe d'installation par utilisateur pour les outils compilés avec CMake |
| `V32T_BUILD_TYPE`      | `Release` | |
| `V32T_JOBS`            | vide    | parallélisme à l'intérieur de chaque outil |
| `V32T_FLEX`            | `AUTO`  | `OFF` : ne jamais compiler le flex fourni |
| `V32T_MAKE_ARGS`, `V32T_CMAKE_ARGS` | vide | arguments supplémentaires pour le make / la configuration des outils |
| `V32T_CMAKE_GENERATOR` | vide    | générateur pour les outils compilés avec CMake, par ex. `"MinGW Makefiles"`, `Ninja` |

`DESTDIR` est pris en compte depuis l'environnement : `DESTDIR=/stage cmake --install build --prefix /usr`.
`tools.list` est une dépendance de la configuration, si bien qu'ajouter un outil relance automatiquement la configuration.

## Où vont les fichiers

| étape        | backend Makefile (cibles propres à l'outil)                              | backend CMake |
|--------------|--------------------------------------------------------------------------|---------------|
| `install`    | v32as `~/bin` + `~/man` ; v32opt/v32sim/v32lua/v32cxx `~/bin` (v32sim aussi `~/share/v32sim`) ; v32cc `~/.local/lib/v32cc` lié depuis `~/bin` ; v32io = `sysinstall` ; MEDIAtoVIRCON `~/bin` + `~/man` ; V32BASIC `~/bin` + `~/man`, son environnement d'exécution dans `~/share/V32BASIC/lib` ; v32csharp `~/bin` + `~/man`, son environnement d'exécution et sa bibliothèque C# dans `~/share/v32csharp/lib`; v32emu `~/bin`, ses données dans `~/.local/lib/v32emu` | `<USER_PREFIX>/bin`, `/share/man`, ... |
| `sysinstall` | `/usr/local/bin`, `/usr/local/share/man` ; v32cc, v32lua, v32cxx, v32io, V32BASIC et v32csharp placent aussi en-têtes/bibliothèques/documentation sous `<prefix>/Vircon32/v32tools/...` (V32BASIC : son environnement d'exécution dans `include/V32BASIC` ; v32csharp : dans `include/v32csharp`) | même organisation sous `PREFIX` |

L'`install` par utilisateur de chaque outil crée `~/bin` s'il n'existe pas (avant leurs instantanés
20261126-dev, v32opt, v32lua et v32sim étaient au contraire ignorés dans ce cas).

### Réglages propres à chaque outil

* MEDIAtoVIRCON : `ALIASES="PNGtoVTEX WAVtoVSND"` choisit les alias `<FMT>toVTEX` / `<FMT>toVSND` (backend Makefile ; `ALIASES=` pour aucun).
* v32io : `COMPONENTS=v32io|v32dev|both` (installation système).
* tous les outils : `DEST_LANG=en|es|fr` pour la langue de la documentation (aussi `all` pour v32cxx, v32sim et v32io).
  v32as, v32cc, V32BASIC et v32csharp installent le README, le manuel de l'utilisateur et les pages de manuel de la section 1 traduits sous
  les noms habituels ; leurs autres pages de manuel (sections 3 et 7) et leurs notes de conception n'existent qu'en anglais.
  Le `DEST_LANG` de v32sim choisit la page de manuel installée ; son manuel de l'utilisateur est livré dans les zips des versions publiées.
* v32cc, v32sim : `V32SIM_HOME`, `V32AS`, ... pour leurs suites de tests ; avec cette organisation, leurs valeurs par défaut
  (`../v32sim`, `../v32as/bin/v32as`) se résolvent correctement parce que les outils sont voisins dans `tools/`.
* V32BASIC : `V32CC`, `V32AS`, `V32SIM` pour sa suite de tests ; sinon il utilise ceux du `PATH`, puis les
  compilations de ses voisins `tools/v32cc`, `tools/v32as` et `tools/v32sim` (avec les deux backends). Son `test`
  se contente de traduire les programmes en C quand l'un d'eux (ou python3) manque ; son `check` a besoin de tous.
* v32csharp : comme V32BASIC (`V32CC`, `V32AS`, `V32SIM`, les compilations voisines, `test` par rapport à `check`). Il nécessite v32cc 20261217-dev ou plus récent (`--hosted`, `--long-long=64`).
* v32emu : `SDL3=PREFIX` pour une SDL3 que pkg-config ne trouve pas. Son `test` est court ; `V32SIM` désigne par défaut l'outil d'à côté. La version web et l'IDE sont des cibles de son propre Makefile (`make -C tools/v32emu web ide`), dont les valeurs par défaut trouvent ici les autres outils ; elles ont besoin d'Emscripten.

### Installations préparées et outils qui ignorent `PREFIX`/`DESTDIR`

Avant de lancer le `sysinstall` d'un Makefile avec `PREFIX` ou `DESTDIR` définis, les interfaces vérifient que
le Makefile de l'outil mentionne bien cette variable. Sinon, elles **refusent** au lieu d'écrire en dehors de
votre racine de préparation ; utilisez `BACKEND=cmake` pour cet outil, ou définissez `V32T_FORCE=1` pour passer
outre. Tous les outils des instantanés 20261126-dev respectent les deux (v32as et v32cxx ne le faisaient pas
auparavant), donc la vérification ne compte que pour les instantanés plus anciens.

## Arborescences de compilation

Les outils au backend Makefile se compilent **dans leur arborescence de sources** (`tools/<n>/bin`, `build`, `obj`, ...) ;
le `.gitignore` de chaque outil tient cela hors de git. Les outils au backend CMake se compilent dans
`build/cmake/<tool>` (interface Make) ou dans `<your build dir>/cmake/<tool>` (interface CMake). Un outil
compilé des deux façons garde deux arborescences indépendantes ; `distclean` supprime celle du backend sélectionné.

## Zips de publication sur votre propre ordinateur

`make release-build` crée la même chose que le workflow de publication, avec le même script : un zip avec les
programmes de tous les outils, `build/dist/v32tools-YYYYMMDD-<os>-<arch>.zip`. Lancez d'abord
`make bootstrap` (ou `make update`) : les versions présentes dans `tools/` décident des publications utilisées. Par
exemple, si GitHub n'avait pas de Mac et que des zips macOS manquent, sur un Mac :

```sh
make release-build         # published zips, and what has none is built here; then tried out
make release-upload        # into the v32tools release on GitHub; asks first
```

| variable   | par défaut | effet |
|------------|------------|-------|
| `BUILD`    | `missing` | `missing` : compile les outils qui n'ont pas de zip publié pour ce système. `all` : les compile tous. `none` : aucun, ils sont laissés de côté |
| `TARGET`   | ce système | d'autres plateformes, seulement avec des zips publiés : `TARGET="windows-x86_64 linux-arm64"`, ou `all` |
| `ZIPS`     | vide      | un dossier de zips des outils faits ailleurs (`v32emu-VERSION-macos-arm64.zip` ...), utilisés avant ceux qui sont publiés |
| `SKIP`     | vide      | outils à laisser de côté |
| `STAMP`    | la date de `VERSION` | la date du nom, qui est aussi la version publiée (`v<STAMP>`) que cherche `release-upload` |
| `MAC_ARCH` | celle de ce Mac | `x86_64` ou `arm64` : l'autre type de Mac. Pas pour v32sim ni MEDIAtoVIRCON, dont les bibliothèques Homebrew sont d'un seul type |
| `FILES`    | tous ceux de `STAMP` dans `build/dist` | `release-upload` : ces zips seulement |

* Chaque outil est compilé par son propre `make release-build`, qui lance aussi ses tests. Celui-ci compile une copie
  de `tools/<nom>`, y compris les modifications non validées (il le signale) ; vos propres compilations ne changent
  pas. Il faut ce que docs/PLATFORMS.fr.md indique pour cet outil.
* v32emu prend les pages de son IDE dans le zip web de la version publiée,
  s'il existe ; `WEBFILES=`, `WITHOUT_IDE=1` et `SDL3=` fonctionnent comme dans son docs/BUILD.md.
* Les programmes compilés sous Linux ont besoin de la bibliothèque C de ce système ou d'une plus récente.
* `make release-upload` a besoin de `gh`, le programme de GitHub, avec une session ouverte, et d'une version qui
  existe déjà, même en brouillon. Il met aussi à jour `SHA256SUMS.txt` et le tableau de la page. `YES=1` : sans demander.
* Cela ne complète que le zip de v32tools. Le zip de l'outil lui-même est dans `tools/<nom>/build/dist` :
  `make -C tools/v32as release-upload` l'ajoute à la version publiée de l'outil.

## Compilations en parallèle

`JOBS=n` / `V32T_JOBS` est transmis à chaque outil, et `make -jN` sur le méta-Makefile atteint aussi les outils
(le méta-Makefile lui-même les lance toujours un par un). Tous les outils se compilent correctement en parallèle ;
les instantanés de v32as et v32sim antérieurs à 20261126-dev pouvaient lancer bison deux fois en même temps avec
`-j` (voir docs/DESIGN.md), compilez-les donc en série.
