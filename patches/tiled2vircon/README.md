# tiled2vircon: maps whose layers are not CSV

Patch `tiled2vircon-formats.diff`, for the official `ComputerSoftware`, v26.11.05. One file changes:
`DevelopmentTools/Tiled2Vircon/Tiled2Vircon.cpp`. No new library, no change to the command line, to the
CMake files or to what is written for a CSV map.

    cd ComputerSoftware          # the folder that contains DevelopmentTools/
    patch -p0 < /path/to/tiled2vircon-formats.diff

## The problem

Tiled can store the tiles of a layer in several ways. The user chooses one for the whole map, *Tile
Layer Format* in *Map > Map Properties*, and the `<data>` element says which it is:

| Tile Layer Format | in the file |
|---|---|
| CSV | `<data encoding="csv">1,2,3,...</data>` |
| Base64 (uncompressed) | `<data encoding="base64">AQAAAAIAAAAD...</data>` |
| Base64 (gzip, zlib or Zstandard compressed) | the same, with `compression="gzip"`, `"zlib"` or `"zstd"` |
| XML (deprecated) | `<data><tile gid="1"/><tile gid="2"/>...</data>` |

`tiled2vircon` does not look at `encoding`: it splits the text at the commas and gives each part to `atoi()`.
That is right for CSV only. For the others, with a map of 20 x 15 tiles:

| format | v26.11.05 | with the patch |
|---|---|---|
| CSV | right, 1200 bytes | the same file, byte for byte |
| Base64 | **a wrong file of 4 bytes** (one tile, 0), a warning, and exit code 0: a build script goes on | right: the same file as from CSV |
| Base64, compressed | the same wrong file, exit code 0 | an error that says which formats to choose; no file |
| XML | `basic_string: construction from null is not valid`, and an empty file | right: the same file as from CSV |
| infinite map | the same message, and an empty file | an error that says what to change; no file |

Base64 text has no commas, so all of it is one part, and `atoi()` of letters is 0.

## What the patch does

A new section, "Reading tile data", has one function for each format. All of them return the same thing, a
`vector<uint32_t>` with the tile IDs as Tiled stores them:

- `ReadTilesFromCSV()` is the loop that was in `main()`, moved. It still uses `atoi()`.
- `ReadTilesFromBase64()` is the new part. Tiled takes the tile IDs as 32-bit little endian integers, puts their
  bytes in a row, and writes them as Base64: a text in which each character stands for 6 bits. The function goes
  the other way. It collects 6 bits per character and takes out a byte whenever it has 8 or more; then each
  4 bytes are a tile ID. Example: `AQAAAAIAAAA=` gives the bytes `01 00 00 00 02 00 00 00`, which are the tiles 1 and 2.
- `ReadTilesFromXML()` reads the `gid` of each `<tile>`. Tiled writes `<tile/>` for an empty one, so without `gid` it is 0.
- `ReadTiles()` looks at `encoding` and `compression` and calls one of the three, or throws an error for a
  format that is not supported.

In `main()`, the loop over the layers now reads the tiles first and creates the `.vmap` afterwards, so that an error
does not leave a wrong file behind. Subtracting `firstgid`, writing, and the check of the number of tiles are as before.

## Compressed layers

They are an error, not supported, on purpose. Reading them needs zlib, which `tiled2vircon` does not use
today (it reaches the DevTools only through libpng), and Zstandard would be one more library. Someone who gets the
error can choose another format in Tiled and lose nothing. If they are wanted, the place is `ReadTilesFromBase64()`:
decompress `Bytes` between its two steps.

## Not changed: flipped tiles

Tiled marks a flipped or rotated tile in the highest 4 bits of its ID, and `tiled2vircon` does not remove
those marks: a tile flipped vertically or diagonally gives a very large number, and one flipped horizontally gives 0
(on Linux and macOS; what `atoi()` does with a number that large is not defined, so it may differ elsewhere). The patch
keeps this as it is, for all formats, since what should happen is a decision: remove the marks, warn, or stop.
Tiles without flips are not affected.

## Tested

Linux x86-64, gcc: the same random map of 20 x 15 tiles in every format (the table above); a map with invalid Base64
text; an infinite map; and the test map of the repository, `Tiled2Vircon/Tests/TileMap.tmx`, whose output is the same
as before. The maps were made with a script after Tiled's documentation of the format, not saved by Tiled itself.
Windows and macOS were not built. The code is standard C++11.
