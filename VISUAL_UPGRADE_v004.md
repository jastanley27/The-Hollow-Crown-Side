# THE HOLLOW CROWN — visual foundation v005

This update replaces the previous eight-background-tile set with 64 native SNES 4bpp 8x8 tiles: eight visual variants for each of the eight existing material/collision IDs, using authored low-noise stone patterns and a stronger slate/iron/ember palette. The room data remains 16x14 and retains IDs 0–7, so gameplay collision, chest logic, room progression and entity placement are not rewritten. The room renderer selects a deterministic variant from room/row/column and retains the material's existing palette/priority attributes.

## What changed

- 64 4bpp background tiles (2,048 bytes), loaded into BG VRAM.
- Material families: empty, worn flagstone, broken rubble, ashlar masonry, carved pillar, iron/stone arch, brazier/ember, reliquary.
- Eight per-material variants reduce obvious repeated checkerboard tiling across each room. Floor seams and wall courses now read as deliberate stonework rather than randomized static; the palette separates cool stone from warm fire/reliquary accents.
- Room renderer chooses variants while preserving the original logical tile ID for collision and chest state.
- Added a structural asset validator and tile-sheet preview.

## What did not change

- Character sprites remain the existing 8x8 tile set and OAM composition; this is a background/environment upgrade, not yet a full character-animation overhaul.
- The SPC700 audio blob remains a test tone/driver stub. No Chopin performance is claimed in this build.
- The code has not been assembled or emulator-tested in this environment. The included GitHub Actions workflow remains the authoritative WLA-DX build path.

## Build

```sh
python3 tools/gen_assets.py assets.asm
python3 tools/validate_assets.py
wla-65816 -v -o main.o main.asm
printf "[objects]\\nmain.o\\n" > linkfile
wlalink -v -r linkfile THE_HOLLOW_CROWN.sfc
```
