# The Hollow Crown — Character and music pass v006

## Character silhouettes
- Player is now a six-tile (16x24) samurai: kabuto crest, face, lamellar cuirass, red sash, split skirt, boots, and sheathed blade.
- Standard enemies use a separate six-tile skeletal ash-revenant design with skull, rib cage, ragged hood, and hooked blade.
- The Warden boss uses a separate six-tile broad armored silhouette with crown horns and luminous eyes.
- OAM construction now draws all six tiles per character; attack spark is independent. The old shared placeholder tile was removed from character rendering.
- HUD tiles have dedicated indices after the character art.

## Music
- Added `music/The_Hollow_Crown_Main_Theme.wav`: an original ~53-second dark-Romantic nocturne-style theme with piano arpeggios, a plaintive upper melody, low bass, and sustained string-like harmony.
- It is inspired by the broad Romantic/nocturne idiom, not a Chopin recording or transcription.
- The WAV is included as the soundtrack master. It is **not yet played by the SNES ROM**. The SPC700 blob in this source is still a placeholder; ROM playback needs a BRR sample set and a tested SPC700 sequencer/driver. Do not mistake the WAV's presence in the repository for in-ROM audio integration.

## Validation
- Asset generator emits 64 BG tiles and 25 sprite tiles (800 bytes).
- Run `python tools/gen_assets.py assets.asm` before building.
- Run `python tools/validate_assets.py` for structural asset checks.
- WLA-65816/WLAlink build and emulator verification are still required; neither is available in this environment.
