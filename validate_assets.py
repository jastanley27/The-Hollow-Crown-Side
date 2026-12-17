#!/usr/bin/env python3
"""Structural checks for The Hollow Crown's SNES graphics asset contract."""
import re
from pathlib import Path
s = Path('assets.asm').read_text()
assert '.DEFINE BGTilesSize 2048' in s, 'Expected 64 x 32-byte 4bpp BG tiles'
assert '.DEFINE SpriteTilesSize 800' in s
assert s.count('BGTiles4bpp:') == 1
assert s.count('SpriteTiles4bpp:') == 1
# 64 tiles * 32 bytes; generator output is 16 bytes per .DB line.
section = s.split('BGTiles4bpp:',1)[1].split('SpriteTiles4bpp:',1)[0]
assert len(re.findall(r'\.DB', section)) == 128, 'BG tile data must be exactly 2048 bytes'
# Room map IDs remain 0..7; the renderer expands them to 8 variants per material.
main = Path('main.asm').read_text()
assert 'variant * 8' in main
assert 'LDA #$0007' in main
assert 'BGTilesSize' in main
print('PASS: 64 BG tiles (8 variants x 8 materials), 25 sprite tiles, original 0..7 room IDs preserved.')
