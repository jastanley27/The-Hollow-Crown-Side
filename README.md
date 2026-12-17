# Chopin — Nocturne in E-flat major, Op. 9 No. 2

This repository now includes a game-length piano arrangement of Frédéric Chopin's public-domain Nocturne Op. 9 No. 2:

- `Chopin_Nocturne_Op9_No2_Game_Arrangement.mid` — editable MIDI arrangement.
- `Chopin_Nocturne_Op9_No2_Game_Arrangement.wav` — rendered stereo piano master (44.1 kHz, 16-bit).
- `create_chopin_op9_no2.py` — reproducible MIDI/WAV generation script.

The score basis is the public-domain composition, using a CC0 educational edition based on the 1880 Breitkopf & Härtel source. This is a newly rendered arrangement, not a recording copied from a commercial performance.

**SNES integration status:** the MIDI and WAV are included as source/master assets, but are not yet played by the ROM. The current SPC700 blob in `gen_assets.py` is still a placeholder tone driver. A verified BRR sample bank and SPC700 sequencer are still required before the Nocturne can be heard in Delta from the ROM itself.

Score/source reference: https://noctavepiano.com/en/sheet-music/chopin-nocturne-op9-2-facile/
Original work: Frédéric Chopin (1810–1849), public domain.
