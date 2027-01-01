# v32tools -- meta Makefile
#
# Builds, tests, installs and removes the Vircon32 tools under tools/ from one place,
# each with its own native build system. The tool list and build order live in
# tools.list; docs/USAGE.md has the full manual, `make help` the short one.
#
# Needs GNU make (on BSD/macOS-without-GNU: `gmake`; on Windows: MSYS2/MinGW).

.DEFAULT_GOAL := help
SHELL         := /bin/sh
.NOTPARALLEL:   # tools are processed one after the other; -j still reaches each tool's own make

# ---- keep our selectors out of the tools' builds -----------------------------------------
# Command-line variables normally reach every sub-make through MAKEFLAGS and would
# OVERRIDE the tools' own assignments (v32io has `TOOLS = tools`, for example). Clear
# that channel; PREFIX, DESTDIR, DEST_LANG, ... still arrive through the environment,
# where the tools' `?=` defaults honour them.
MAKEOVERRIDES =

# ---- user-facing knobs -------------------------------------------------------------------
TOOLS       ?= all
SKIP        ?=
BACKEND     ?= make
BUILD_TYPE  ?= Release
USER_PREFIX ?= $(HOME)
JOBS        ?=
FLEX        ?= auto
# release-build, release-upload
TARGET      ?=
BUILD       ?= missing
ZIPS        ?=
STAMP       ?=
FILES       ?=

# (after the defaults: unexport on an undefined variable would define it, empty)
unexport TOOLS SKIP BACKEND BUILD_TYPE USER_PREFIX JOBS ARCHIVE TOOL FORCE TARGET BUILD ZIPS STAMP FILES

comma := ,
empty :=
space := $(empty) $(empty)

# ---- the manifest ------------------------------------------------------------------------
MANIFEST  := tools.list
# a literal "#" for awk inside $(shell): spelled out there, make versions disagree on it
HASH      := \#
ALL_TOOLS := $(shell awk '!/^[ \t]*($(HASH)|$$)/ { print $$1 }' $(MANIFEST))
tool_field = $(shell awk -v t='$(1)' '!/^[ \t]*$(HASH)/ && $$1 == t { print $$$(2); exit }' $(MANIFEST))

$(foreach t,$(ALL_TOOLS),\
  $(eval PRESENT_$(t) := $(if $(or $(wildcard tools/$(t)/Makefile),$(wildcard tools/$(t)/CMakeLists.txt)),yes)))

# ---- which tools -------------------------------------------------------------------------
_want := $(subst $(comma),$(space),$(TOOLS))
ifneq ($(filter all,$(_want)),)
  _want := $(ALL_TOOLS)
endif
_unknown := $(filter-out $(ALL_TOOLS),$(_want))
ifneq ($(_unknown),)
  $(error unknown tool(s): $(_unknown). Known: $(ALL_TOOLS))
endif
SEL    := $(filter-out $(subst $(comma),$(space),$(SKIP)),$(filter $(_want),$(ALL_TOOLS)))
RUNSEL := $(foreach t,$(SEL),$(if $(PRESENT_$(t)),$(t)))
ABSENT := $(filter-out $(RUNSEL),$(SEL))

# ---- environment for scripts/v32t-run.sh -------------------------------------------------
export V32T_BACKEND     = $(BACKEND)
export V32T_BUILD_TYPE  = $(BUILD_TYPE)
export V32T_USER_PREFIX = $(USER_PREFIX)
export V32T_JOBS        = $(JOBS)
export V32T_FLEX        = $(FLEX)
export MAKE

RUN := scripts/v32t-run.sh

# ---- targets -----------------------------------------------------------------------------
ACTIONS := build debug clean distclean test install uninstall sysinstall sysuninstall

.PHONY: help list doctor status bootstrap update import flex flex-rebuild all $(ACTIONS) \
        $(ALL_TOOLS) $(foreach a,$(ACTIONS),$(foreach t,$(ALL_TOOLS),$(t)-$(a)))

help:
	@sed -n '/^#HELP/,/^#ENDHELP/{/^#HELP/d;/^#ENDHELP/d;s/^# \{0,1\}//;p;}' $(firstword $(MAKEFILE_LIST))

#HELP
# v32tools -- build / test / install the Vircon32 tools in tools/
#
#   make build | clean | distclean | test | install | uninstall |
#        sysinstall | sysuninstall | debug         the step, for every tool
#   make <tool>                                    build one tool
#   make <tool>-<step>                             one step of one tool   (make v32as-clean)
#
#   TOOLS="v32as v32opt"   only these (comma or space separated; default: all)
#   SKIP=v32io             leave these out
#   BACKEND=make|cmake|auto  tool build system (default make; cmake/auto use a tool's
#                          CMakeLists.txt when it has one)
#   PREFIX=/opt/vircon32   system install location (sysinstall); DESTDIR=... for packaging
#   USER_PREFIX=~/x        CMake backend's user-level `install` prefix (default $HOME)
#   BUILD_TYPE=Release     CMake backend only
#   JOBS=8                 parallel jobs inside each tool
#   FLEX=off               never build the vendored flex
#   (other variables, e.g. DEST_LANG=es or COMPONENTS=both, reach the tools unchanged)
#
#   install      per-user install (the tools' own ~/bin convention)
#   sysinstall   system-wide install (default /usr/local; may need sudo)
#
#   make list        tools, state and descriptions
#   make doctor      check the host for compilers, flex, bison, cmake, ...
#   make bootstrap   clone the missing tools into tools/ (TOOLS=... for some)
#   make update      fast-forward every tool's clone from its remote
#   make status      git state of every tool
#   make import ARCHIVE=v32as-project.zip [TOOL=v32as]   unpack a snapshot into tools/
#   make flex        build the vendored flex into build/deps (done automatically if needed)
#   make release-build   this system's v32tools-YYYYMMDD-<os>-<arch>.zip with every tool's programs, in
#                    build/dist: the tools' published zips, and what has none is built here (BUILD=all:
#                    everything, BUILD=none: nothing). TARGET="windows-x86_64 ..." or all: other systems
#   make release-upload  put it into the release on GitHub, with its checksum (needs gh)
#   make archive     snapshot of this repository (not the tools) as ../v32tools-project-YYYYMMDD.zip;
#                    the zips that release-build made are copied there too
#   make version     stamp the VERSION file (VERSION=YYYYMMDD-status to change it)
#   make i18ncheck   check the Spanish and French pages of this repository against the English (python3)
#
# See docs/USAGE.md. CMake users: the same operations are `cmake --build build --target ...`.
#ENDHELP

list:
	@printf '%-8s %-8s %-11s %s\n' TOOL STATE BACKENDS DESCRIPTION
	@for t in $(ALL_TOOLS); do \
	    if [ -f tools/$$t/Makefile ] || [ -f tools/$$t/CMakeLists.txt ]; then s=present; else s=absent; fi; \
	    b=; [ -f tools/$$t/Makefile ] && b=make; [ -f tools/$$t/CMakeLists.txt ] && b=$${b:+$$b,}cmake; \
	    d=$$(awk -v t=$$t '!/^[ \t]*#/ && $$1==t { $$1=$$2=$$3=$$4=""; sub(/^ +/,""); print; exit }' $(MANIFEST)); \
	    printf '%-8s %-8s %-11s %s\n' $$t $$s "$${b:--}" "$$d"; \
	done

doctor:
	@scripts/v32t-doctor.sh

status:
	@for t in $(ALL_TOOLS); do [ -e tools/$$t/.git ] || continue; \
	    printf '%-8s %s\n' $$t "$$(git -C tools/$$t describe --always --dirty 2>/dev/null) ($$(git -C tools/$$t rev-parse --abbrev-ref HEAD 2>/dev/null))"; done

bootstrap:
	@scripts/v32t-bootstrap.sh $(if $(filter-out all,$(TOOLS)),$(SEL))

update:
	@rc=0; for t in $(SEL); do \
	    if git ls-files --stage -- tools/$$t 2>/dev/null | grep -q '^160000 '; then \
	        git submodule update --init --remote --merge tools/$$t || rc=1; \
	    elif [ -e tools/$$t/.git ]; then \
	        echo "==> $$t"; git -C tools/$$t pull --ff-only || rc=1; \
	    else echo "$$t: not a git checkout, skipped"; fi; \
	done; exit $$rc

import:
	@test -n "$(ARCHIVE)" || { echo "usage: make import ARCHIVE=path/to/v32as-project.zip [TOOL=name] [FORCE=1]"; exit 2; }
	@FORCE="$(FORCE)" scripts/v32t-import.sh "$(ARCHIVE)" $(TOOL)

flex:
	@scripts/v32t-flex.sh
flex-rebuild:
	@scripts/v32t-flex.sh --force

# ---- per-step aggregates and per-tool rules ----------------------------------------------
.PHONY: _note
_note:
	@$(if $(ABSENT),echo "note: skipping $(ABSENT): tools/<name> is empty (make bootstrap | make import)",:)

all: build

define AGGREGATE
$(1): _note $$(foreach t,$$(RUNSEL),$$(t)-$(1))
endef
$(foreach a,$(ACTIONS),$(eval $(call AGGREGATE,$(a))))

define TOOL_RULE
$(1)-$(2):
	+@$$(RUN) $(1) $(2)
endef
$(foreach t,$(ALL_TOOLS),$(foreach a,$(ACTIONS),$(eval $(call TOOL_RULE,$(t),$(a)))))
$(foreach t,$(ALL_TOOLS),$(eval $(t): $(t)-build))

# `make clean` also runs every tool's clean (the aggregate above); this part removes
# this repository's own leftovers: snapshots and patches.
clean:
	@rm -f *.zip *.patch ../v32tools-project.zip ../v32tools-project-[0-9]*.zip

# `make archive`: a snapshot of THIS repository (not the tools' sources: tools/<name>
# are separate repositories with their own `make archive`) as ../v32tools-project-YYYYMMDD.zip,
# YYYYMMDD being the date part of the version in the VERSION file. The platform zips of that date
# (or of STAMP=) that `make release-build` has put in build/dist are copied beside it.
# `make version` shows it; `make version VERSION=YYYYMMDD-status` (or V=) sets it.
V32T_VERSION := $(shell head -n 1 VERSION 2>/dev/null)
ifeq ($(origin VERSION),command line)
  V32T_VERSION := $(VERSION)
endif
ifeq ($(origin V),command line)
  V32T_VERSION := $(V)
endif
unexport VERSION V
ARCHDATE ?= $(shell echo '$(V32T_VERSION)' | sed 's/^\([0-9]\{8\}\).*/\1/')
SNAPSHOT := ../v32tools-project-$(ARCHDATE).zip

.PHONY: version
version:
	@v='$(V32T_VERSION)'; \
	case "$$v" in ''|*[!A-Za-z0-9._+-]*) echo "make version: '$$v' is not a valid version" >&2; exit 1 ;; esac; \
	echo "$$v" >VERSION; echo "v32tools $$v"

# `make i18ncheck`: README.es.md, docs/USAGE.fr.md ... keep the English pages' language line,
# headings, code blocks and links (scripts/v32t-checki18n.py; the tools check their own)
PYTHON ?= python3
.PHONY: i18ncheck
i18ncheck:
	@$(PYTHON) -I scripts/v32t-checki18n.py

# `make release-build`: the platform zips that .github/workflows/release-builds.yml makes, with the
# same script (scripts/v32t-bundle.sh), e.g. when GitHub had no Mac; tried out before it is done.
# `make release-upload`: into that release. See docs/USAGE.md, "Release zips on your own computer".
V32T_STAMP = $(if $(STAMP),$(STAMP),$(ARCHDATE))
.PHONY: release-build release-upload
release-build:
	@JOBS="$(JOBS)" scripts/v32t-bundle.sh --strict --check --build $(BUILD) --stamp $(V32T_STAMP) \
	    $(if $(strip $(SKIP)),--skip "$(SKIP)") $(if $(ZIPS),--zips "$(ZIPS)") build/dist $(if $(filter all,$(TARGET)),,$(or $(subst $(comma),$(space),$(TARGET)),here))
	@echo "in build/dist. Into the release v$(V32T_STAMP) on GitHub: make release-upload$(if $(STAMP), STAMP=$(STAMP))"
release-upload:
	@STAMP="$(V32T_STAMP)" scripts/v32t-release-upload.sh $(FILES)

.PHONY: archive
archive:
	@rm -f *.zip *.patch ../v32tools-project.zip ../v32tools-project-[0-9]*.zip
	@zip -qr $(SNAPSHOT) . -x '.git' '.git/*' 'build/*' 'tools/*/*' '*.zip' '*.patch' '*~' '.*.sw[op]'
	@echo "wrote $(SNAPSHOT)"
	@for z in build/dist/v32tools-$(V32T_STAMP)-*.zip; do \
	    [ -f "$$z" ] || continue; n=$${z##*/}; \
	    cp -p "$$z" "../$$n.part" && mv -f "../$$n.part" "../$$n" || exit 1; echo "copied ../$$n"; \
	done
