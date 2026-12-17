# The Hollow Crown — Character sprites and Chopin arrangement v007

## Character sprites
- The player, standard ash-revenant enemy, and Warden boss each use separate six-tile 16x24 sprite designs and separate palette assignments.
- OAM draws all six tiles per character; the attack spark is independent.
- `SPRITE_ATLAS_v006.png` is a decoded preview of the exact sprite tile data emitted by `tools/gen_assets.py`.

## Music
- `music/Chopin_Nocturne_Op9_No2_Game_Arrangement.mid` contains the editable MIDI game arrangement.
- `music/Chopin_Nocturne_Op9_No2_Game_Arrangement.wav` is the rendered stereo piano master (44.1 kHz, 16-bit).
- `music/create_chopin_op9_no2.py` regenerates both files.
- This is a game-length arrangement based on the theme and harmonic language of Chopin's public-domain Nocturne in E-flat major, Op. 9 No. 2. It is not a copied commercial recording and is not presented as a note-for-note complete performance.

## Important ROM audio limitation
The MIDI and WAV are included in the repository, but the SNES ROM does not yet play them. `audio.asm` uploads the existing placeholder SPC700 blob; the ROM still needs BRR instrument samples and a tested SPC700 sequence driver to perform the Nocturne in Delta. The soundtrack master should not be mistaken for embedded ROM music.

## Validation
- `python tools/gen_assets.py assets.asm`
- `python tools/validate_assets.py`
- Asset validation passes for 64 BG tiles and 25 sprite tiles (800 bytes).
- WLA-65816/WLAlink compilation and emulator verification remain outstanding.
