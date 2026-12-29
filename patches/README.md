# Vircon32 DevTools without SDL2

Patch `devtools-no-sdl2.diff` removes the SDL2 prerequisite from the official
Vircon32 DevelopmentTools. All tools then build with only a C++ compiler
(the tools themselves ask for C++11/17), CMake and libpng.

Made against ComputerSoftware at commit `70ed768` (Thu Nov 5 18:06:30 2026 +0100),
DevTools v26.11.05.

## What it changes

- `DevelopmentTools/CMakeLists.txt`: no `find_package(SDL2)`, no SDL include
  dir, no SDL library in the compiler/assembler/wav2vircon link lists
  (`CMAKE_DL_LIBS` kept). `BasePath.cpp` is added to the compiler and assembler sources.
- `DevelopmentTools/CMakeModules/FindSDL2.cmake`: removed (unused now).
- New `DevToolsInfrastructure/BasePath.hpp/.cpp`: `GetProgramBasePath(argv0)`,
  replacement for `SDL_GetBasePath()`; returns the executable's folder with a
  trailing separator. Linux/others: `/proc/self/exe` (readlink);
  FreeBSD/DragonFly/NetBSD: `sysctl KERN_PROC_PATHNAME` (then procfs links);
  macOS: `_NSGetExecutablePath` + `realpath`; Windows: `GetModuleFileNameW`
  (converted to UTF-8); fallback: argv[0] (resolved, searched in PATH if it
  has no slash), then the current directory.
- `Assembler/Main.cpp`, `CCompiler/Main.cpp`: use it instead of SDL.
- `WAV2Vircon/wav2vircon.cpp`: SDL replaced by a self-contained RIFF/WAVE reader
  and converter. Command line, messages and output format are unchanged.
  - Input: PCM 8-bit unsigned, PCM 16/24/32-bit signed, float 32/64-bit, plain
    or inside WAVE_FORMAT_EXTENSIBLE (standard subformat GUIDs). Unknown chunks
    are skipped, odd chunk padding is handled, chunk sizes past EOF are clamped.
  - Channels: mono is duplicated to both channels, stereo is kept, and with
    more than 2 channels only the first two are used (no mixdown).
  - Bit depth to 16 bit: 8-bit `(x-128)*256`; 24/32-bit keep the top 16 bits
    (truncation); float is clamped to [-1,1] and scaled by 32767 (as SDL did).
  - `-r` rate: if it differs from the input rate, linear interpolation is used
    (output frames = floor(in_frames * out_rate / in_rate)). `-r 0` keeps the input rate.
  - If a WAV cannot be parsed the message is the same as before
    (`failed to load file "..." as a WAV file`); the specific reason is only
    printed with `-v`.

No other build blocker was found on Linux (gcc, CMake 3.x).

## Apply and build

    cd ComputerSoftware          # folder that contains DevelopmentTools/ and VirconDefinitions/
    patch -p1 < /path/to/devtools-no-sdl2.diff
    cmake -S DevelopmentTools -B build
    cmake --build build -j8

(`compile` and `assemble` still look for `include/` next to their own executable,
as before; copy `DevelopmentTools/Data/*` next to them.)

## Tested (Linux x86-64, gcc, libpng 1.6)

- Patch applies with `patch -p1` to a fresh copy of the repo and builds all 11 tools.
- `--version` of every tool; `compile` of a C file including `video.h` from another
  cwd, through a symlink, and via PATH (same output each time; fails to find
  `video.h` when the `include` folder is not beside the binary); `assemble` of the
  result; `disassemble`; `png2vircon` + `vircon2png`.
- `wav2vircon` on generated WAVs, checked with a Python script (header `V32-VSND`,
  sample count, samples): 16-bit stereo and 16-bit mono at 44100 Hz are
  byte-exact against the expected output; 8-bit mono 22050 -> 44100 (and `-r 0`);
  8-bit with odd data size and trailing chunk; 24-bit mono; float32 mono with a LIST
  chunk; float64 stereo; extensible 24-bit stereo; 3-channel 16-bit; 44100 -> 11025;
  error cases (missing file, garbage, empty file).

## Caveats

- Resampled output is not bit-identical to SDL2's resampler. Linear interpolation,
  no low-pass filter when downsampling (aliasing possible).
- Not identical to SDL for >2 channels (SDL mixes down specific layouts) and
  possibly for 24/32-bit/float rounding (we truncate); the 16-bit
  same-rate paths are exact.
- The original SDL build could not be built here (no SDL2 installed), so the
  "bit-identical" claim is checked against the expected bytes, not against an SDL binary.
- Windows, macOS and BSD code paths in `BasePath.cpp` were written but not compiled or run.
- `ADPCM`/other WAV compression formats (that SDL could load) are rejected.

## Other patches

- [bsd/](bsd/README.md): OpenBSD, FreeBSD and NetBSD support for the official emulator and DevTools.
  It applies together with this one in either order (`patch -p0` for that one, `patch -p1` for this).
- [tiled2vircon/](tiled2vircon/README.md): the official `tiled2vircon` reads maps whose Tile Layer Format is Base64 or XML,
  and stops with an error for the formats it cannot read, instead of writing a wrong `.vmap` (`patch -p0`).
  It touches no file of the other two.
