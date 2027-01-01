[English](USAGE.md) | **Español** | [Français](USAGE.fr.md) <!-- langlinks -->

# Uso de v32tools

Dos interfaces, las mismas operaciones. Elige la que prefieras en cada invocación; pueden compartir las
herramientas descargadas (pero consulta "Árboles de compilación" más abajo).

## Pasos

| paso           | significado                                                                              |
|----------------|------------------------------------------------------------------------------------------|
| `build`        | compila la herramienta (el `all` de la herramienta)                                      |
| `debug`        | compilación de depuración (objetivo `debug` de la herramienta; backend CMake: tipo de compilación `Debug`). Se omite en las herramientas que no lo tienen |
| `test`         | objetivo `test` de la herramienta (o `check`); backend CMake: `ctest`. Algunas baterías de pruebas necesitan otras herramientas o las DevTools de Vircon32; consulta el README de cada herramienta |
| `clean`        | elimina los productos de la compilación                                                  |
| `distclean`    | `clean` + todo lo demás que se haya generado (el `distclean` de la herramienta si lo tiene; backend CMake: elimina su árbol de compilación) |
| `install`      | instalación **por usuario**                                                              |
| `uninstall`    | deshace `install`                                                                        |
| `sysinstall`   | instalación **para todo el sistema** (`/usr/local` por defecto; puede necesitar `sudo`)  |
| `sysuninstall` | deshace `sysinstall`                                                                     |

Las herramientas se procesan de una en una, en el orden de `tools.list`. El primer fallo detiene la
ejecución (`make -k` sigue adelante).

## Interfaz Makefile

Se requiere GNU make (`gmake` en BSD).

```
make [STEP]                    every selected tool        (default goal: help)
make <tool>                    build one tool
make <tool>-<step>             one step of one tool       make v32as-clean  make v32cc-sysinstall
make list | doctor | status | bootstrap | update | flex | import
```

| variable        | por defecto | efecto |
|-----------------|----------|--------|
| `TOOLS`         | `all`    | qué herramientas; separadas por comas o espacios: `TOOLS="v32as v32opt"` |
| `SKIP`          | vacío    | herramientas que se dejan fuera |
| `BACKEND`       | `make`   | `make`: el Makefile de cada herramienta. `cmake`/`auto`: el `CMakeLists.txt` de una herramienta cuando lo tiene (árboles de compilación en `build/cmake/<tool>`), y si no, su Makefile |
| `PREFIX`        | el de la herramienta | prefijo de instalación del sistema, para `sysinstall`/`sysuninstall` (y el `CMAKE_INSTALL_PREFIX` de las compilaciones con CMake) |
| `DESTDIR`       | vacío    | raíz de preparación para empaquetar |
| `USER_PREFIX`   | `$HOME`  | prefijo del `install` por usuario para las herramientas con **backend CMake** (así, `~/bin`, `~/share/man`, como los Makefiles) |
| `BUILD_TYPE`    | `Release`| backend CMake |
| `JOBS`          | vacío    | `-jN` dentro de cada herramienta. Consulta la nota sobre v32as más abajo |
| `FLEX`          | `auto`   | `off`: no compilar nunca el flex incluido |
| `V32T_MAKE_ARGS`, `V32T_CMAKE_ARGS`, `V32T_CMAKE_GENERATOR` | vacío | argumentos adicionales para el make / la configuración de las herramientas; generador para las herramientas que se compilan con CMake |

Cualquier otra variable (`DEST_LANG=es`, `COMPONENTS=both`, `CC=clang`, `CFLAGS=...`) llega a las
herramientas a través del **entorno**, no como redefinición en la línea de órdenes, de modo que los
valores por defecto `?=` propios de las herramientas la respetan y sus asignaciones internas no quedan
pisadas. (Por tanto, las variables que el Makefile de la herramienta asigna con un `=` simple la
ignoran: aquí es así por diseño; defínelas en la invocación propia de la herramienta.)

Otras órdenes:

* `make bootstrap [TOOLS=...]`: hace `git clone` de cada herramienta cuyo directorio esté vacío (usa la
  columna de URL de `tools.list`; `V32T_URL_<name>=...` sustituye una, `V32T_BRANCH_<name>` elige una rama).
  Los directorios existentes no se tocan. Una herramienta registrada como submódulo de git de este repositorio
  se inicializa (`git submodule update --init`) en lugar de clonarse. Este repositorio ignora los demás clones de `tools/`: haz commit y push dentro de cada herramienta.
* Una entrada sobrante de `.gitmodules` (un submódulo eliminado a mano) se ignora con una advertencia; bórrala
  con `git config -f .gitmodules --remove-section submodule.tools/NAME` y haz commit.
* `make update [TOOLS=...]`: `git pull --ff-only` en el clon de cada herramienta.
* `make status`: `describe`/rama de cada herramienta.
* `make clean` / `distclean` también ejecutan la limpieza propia de cada herramienta, que puede borrar los `*.zip`,
  `*.patch` y archivos comprimidos de esa herramienta: mueve antes los que quieras conservar.
* `make import ARCHIVE=v32as-project.zip [TOOL=v32as] [FORCE=1]`: descomprime una instantánea (zip, tar.gz) en
  `tools/<name>/`, para las herramientas que solo tienes como archivo comprimido.
* `make flex` / `make flex-rebuild`: compila el flex incluido en `build/deps`.
* `make archive [ARCHDATE=YYYYMMDD]`: una instantánea de este repositorio (sin las fuentes de las herramientas) como
  `../v32tools-project-YYYYMMDD.zip`, con la fecha de hoy por defecto. Cada herramienta tiene su propio `make archive`
  (`../<tool>-project-YYYYMMDD.zip`, con la fecha de su versión) y `make version VERSION=YYYYMMDD-status`.
  También copia a `../` los zips de plataforma de esa fecha (o de `STAMP=`) que `make release-build` dejó en `build/dist`.
* `make release-build`, `make release-upload`: consulta "Zips de publicación en tu propio ordenador" más abajo.
* `make doctor`: qué programas del sistema existen; qué le falta a cada herramienta.
* `make i18ncheck`: comprueba que las páginas en español y en francés de este repositorio (`README.es.md`,
  `docs/USAGE.fr.md` ...) conservan la línea de idiomas, los encabezados y los bloques de código de las páginas en inglés (necesita python3).

## Interfaz CMake

```
cmake -S . -B build [options]
cmake --build build [--target T]
cmake --install build [--prefix DIR]       = system install of the selected tools
```

Objetivos: `v32t-<step>` para todas las herramientas seleccionadas (`v32t-build` es el objetivo por defecto),
`<tool>` (compilación), `<tool>-<step>`, además de `v32t-flex`, `v32t-doctor`, `v32t-list`.
(CMake reserva el propio `install`, de ahí el prefijo `v32t-`; `v32t-install` es el *por usuario*,
y `cmake --install` y `v32t-sysinstall` son los del sistema.)

| opción de caché        | por defecto | efecto |
|------------------------|---------|--------|
| `V32T_TOOLS`           | `all`   | `-DV32T_TOOLS="v32as;v32opt"` |
| `V32T_SKIP`            | vacío   | herramientas que se dejan fuera |
| `V32T_BACKEND`         | `auto`  | `auto`/`cmake`: CMake cuando una herramienta tiene `CMakeLists.txt`; `make`: siempre los Makefiles |
| `CMAKE_INSTALL_PREFIX` | los de las herramientas | prefijo del sistema; si no lo defines, cada herramienta mantiene su propio valor por defecto según la plataforma (difieren en Windows) |
| `V32T_USER_PREFIX`     | `$HOME` | prefijo de instalación por usuario para las herramientas que se compilan con CMake |
| `V32T_BUILD_TYPE`      | `Release` | |
| `V32T_JOBS`            | vacío   | paralelismo dentro de cada herramienta |
| `V32T_FLEX`            | `AUTO`  | `OFF`: no compilar nunca el flex incluido |
| `V32T_MAKE_ARGS`, `V32T_CMAKE_ARGS` | vacío | argumentos adicionales para el make / la configuración de las herramientas |
| `V32T_CMAKE_GENERATOR` | vacío   | generador para las herramientas que se compilan con CMake, p. ej. `"MinGW Makefiles"`, `Ninja` |

`DESTDIR` se respeta desde el entorno: `DESTDIR=/stage cmake --install build --prefix /usr`.
`tools.list` es una dependencia de la configuración, así que añadir una herramienta vuelve a configurar automáticamente.

## Dónde va cada cosa

| paso         | backend Makefile (objetivos propios de la herramienta)                  | backend CMake |
|--------------|--------------------------------------------------------------------------|---------------|
| `install`    | v32as `~/bin` + `~/man`; v32opt/v32sim/v32lua/v32cxx `~/bin` (v32sim también `~/share/v32sim`); v32cc `~/.local/lib/v32cc` enlazado desde `~/bin`; v32io = `sysinstall`; MEDIAtoVIRCON `~/bin` + `~/man`; V32BASIC `~/bin` + `~/man`, su entorno de ejecución en `~/share/V32BASIC/lib`; v32csharp `~/bin` + `~/man`, su entorno de ejecución y su biblioteca de C# en `~/share/v32csharp/lib`; v32emu `~/bin`, sus datos en `~/.local/lib/v32emu` | `<USER_PREFIX>/bin`, `/share/man`, ... |
| `sysinstall` | `/usr/local/bin`, `/usr/local/share/man`; v32cc, v32lua, v32cxx, v32io, V32BASIC y v32csharp también colocan cabeceras/bibliotecas/documentación en `<prefix>/Vircon32/v32tools/...` (V32BASIC: su entorno de ejecución en `include/V32BASIC`; v32csharp: en `include/v32csharp`) | la misma estructura bajo `PREFIX` |

El `install` por usuario de cada herramienta crea `~/bin` cuando no existe (antes de sus instantáneas
20261126-dev, v32opt, v32lua y v32sim, en cambio, se omitían en ese caso).

### Ajustes propios de cada herramienta

* MEDIAtoVIRCON: `ALIASES="PNGtoVTEX WAVtoVSND"` elige los alias `<FMT>toVTEX` / `<FMT>toVSND` (backend Makefile; `ALIASES=` para ninguno).
* v32io: `COMPONENTS=v32io|v32dev|both` (instalación del sistema).
* todas las herramientas: `DEST_LANG=en|es|fr` para el idioma de la documentación (también `all` para v32cxx, v32sim y v32io).
  v32as, v32cc, V32BASIC y v32csharp instalan el README, el manual de usuario y las páginas de manual de la sección 1 traducidos con los
  nombres habituales; sus demás páginas de manual (secciones 3 y 7) y sus notas de diseño están solo en inglés.
  El `DEST_LANG` de v32sim elige la página de manual que se instala; su manual de usuario se distribuye en los zips de las versiones publicadas.
* v32cc, v32sim: `V32SIM_HOME`, `V32AS`, ... para sus baterías de pruebas; con esta estructura sus valores por defecto
  (`../v32sim`, `../v32as/bin/v32as`) se resuelven correctamente porque las herramientas son hermanas dentro de `tools/`.
* V32BASIC: `V32CC`, `V32AS`, `V32SIM` para su batería de pruebas; si no, usa los que haya en el `PATH`, y después las
  compilaciones de sus hermanas `tools/v32cc`, `tools/v32as` y `tools/v32sim` (con ambos backends). Su `test`
  solo traduce los programas a C cuando falta alguno de ellos (o python3); su `check` los necesita todos.
* v32csharp: lo mismo que V32BASIC (`V32CC`, `V32AS`, `V32SIM`, las compilaciones hermanas, `test` frente a `check`). Necesita v32cc 20261217-dev o posterior (`--hosted`, `--long-long=64`).
* v32emu: `SDL3=PREFIX` para una SDL3 que pkg-config no encuentra. Su `test` es corto; `V32SIM` es por defecto la herramienta de al lado. La versión web y el IDE son objetivos de su propio Makefile (`make -C tools/v32emu web ide`), cuyos valores por defecto encuentran aquí las demás herramientas; necesitan Emscripten.

### Instalaciones preparadas y herramientas que ignoran `PREFIX`/`DESTDIR`

Antes de ejecutar el `sysinstall` de un Makefile con `PREFIX` o `DESTDIR` definidos, las interfaces comprueban
que el Makefile de la herramienta menciona esa variable en algún sitio. Si no, se **niegan** en lugar de escribir
fuera de tu raíz de preparación; usa `BACKEND=cmake` para esa herramienta, o define `V32T_FORCE=1` para forzarlo.
Todas las herramientas de las instantáneas 20261126-dev respetan ambas (v32as y v32cxx no lo hacían antes), así que
la comprobación solo importa con instantáneas más antiguas.

## Árboles de compilación

Las herramientas con backend Makefile se compilan **en su árbol de fuentes** (`tools/<n>/bin`, `build`, `obj`, ...);
el `.gitignore` de cada herramienta lo mantiene fuera de git. Las herramientas con backend CMake se compilan en
`build/cmake/<tool>` (interfaz Make) o en `<your build dir>/cmake/<tool>` (interfaz CMake). Una herramienta
compilada de las dos maneras mantiene dos árboles independientes; `distclean` elimina el del backend seleccionado.

## Zips de publicación en tu propio ordenador

`make release-build` crea lo mismo que el flujo de trabajo de publicación, con el mismo script: un zip con los
programas de todas las herramientas, `build/dist/v32tools-YYYYMMDD-<os>-<arch>.zip`. Ejecuta antes
`make bootstrap` (o `make update`): las versiones que hay en `tools/` deciden qué publicaciones se usan. Por
ejemplo, si GitHub no tenía un Mac y faltan algunos zips de macOS, en un Mac:

```sh
make release-build         # published zips, and what has none is built here; then tried out
make release-upload        # into the v32tools release on GitHub; asks first
```

| variable   | por defecto | efecto |
|------------|-------------|--------|
| `BUILD`    | `missing` | `missing`: compila las herramientas que no tienen un zip publicado para este sistema. `all`: las compila todas. `none`: ninguna, se quedan fuera |
| `TARGET`   | este sistema | otras plataformas, solo con zips publicados: `TARGET="windows-x86_64 linux-arm64"`, o `all` |
| `ZIPS`     | vacío     | una carpeta con zips de las herramientas hechos en otro sitio (`v32emu-VERSION-macos-arm64.zip` ...), que se usan antes que los publicados |
| `SKIP`     | vacío     | herramientas que se dejan fuera |
| `STAMP`    | la fecha de `VERSION` | la fecha del nombre, que es también la versión publicada (`v<STAMP>`) que busca `release-upload` |
| `MAC_ARCH` | la de este Mac | `x86_64` o `arm64`: el otro tipo de Mac. No sirve para v32sim ni MEDIAtoVIRCON, cuyas bibliotecas de Homebrew son de un solo tipo |
| `FILES`    | todos los de `STAMP` en `build/dist` | `release-upload`: solo estos zips |

* Cada herramienta se compila con su propio `make release-build`, que también ejecuta sus pruebas. Este compila una
  copia de `tools/<nombre>`, incluidos los cambios sin confirmar (lo avisa); tus propias compilaciones no se tocan.
  Necesita lo que docs/PLATFORMS.es.md indica para esa herramienta.
* v32emu toma las páginas de su IDE del zip web de la versión publicada,
  si lo hay; `WEBFILES=`, `WITHOUT_IDE=1` y `SDL3=` funcionan como en su docs/BUILD.md.
* Los programas compilados en Linux necesitan la biblioteca de C de ese sistema o una posterior.
* `make release-upload` necesita `gh`, el programa de GitHub, con la sesión iniciada, y una versión que ya exista,
  aunque sea un borrador. También actualiza `SHA256SUMS.txt` y la tabla de la página. `YES=1`: sin preguntar.
* Esto completa solo el zip de v32tools. El zip de la propia herramienta está en `tools/<nombre>/build/dist`:
  `make -C tools/v32as release-upload` lo añade a la versión publicada de la herramienta.

## Compilaciones en paralelo

`JOBS=n` / `V32T_JOBS` se pasa a cada herramienta, y `make -jN` sobre el Makefile principal también llega a las
herramientas (el propio Makefile principal sigue ejecutándolas de una en una). Todas las herramientas se compilan
correctamente en paralelo; las instantáneas de v32as y v32sim anteriores a 20261126-dev podían ejecutar bison dos
veces a la vez con `-j` (consulta docs/DESIGN.md), así que compílalas en serie.
