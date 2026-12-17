#!/usr/bin/env python3
"""Generates assets.asm for THE HOLLOW CROWN (palettes, tiles, font, rooms, text, SPC700 blob)."""
import sys

def hexrows(s):
    return [int(x, 16) for x in s.split()]

def tile(a, b):
    t = hexrows(a) + hexrows(b)
    assert len(t) == 32, len(t)
    return t

def solid(idx):
    rows01 = []
    rows23 = []
    for _ in range(8):
        rows01 += [0xFF if idx & 1 else 0, 0xFF if idx & 2 else 0]
        rows23 += [0xFF if idx & 4 else 0, 0xFF if idx & 8 else 0]
    return rows01 + rows23

# ---------------- palettes (BGR555) ----------------
WORLD_PAL = """
0000 1062 18A4 20E6 2D28 398B 41CD 4E30 5693 62F6 6B39 739C 1CC5 2507 3149 3DAC
0000 1062 18A4 20E6 2D28 396A 45CC 522F 5A91 62D4 6B38 739B 1CC4 2906 3568 45CC
0000 0422 0445 0488 04CB 090F 0D53 11B6 161A 1E7C 2AFE 437F 0886 0CCA 0D0E 1592
0000 18A4 20E6 2D28 356A 3DCD 4A0F 5272 5AB4 6717 6B59 739C 20C6 2D28 398A 45EE
"""
SPRITE_PAL = """
0000 0842 1084 18C6 2529 318C 4210 5294 6318 739C 7FFF 2108 2D6B 39CE 4E73 6739
0000 0802 1004 1806 2408 300A 3C0C 480E 5410 6012 6C14 780E 3C08 500C 6410 7FFF
0000 0408 0810 1018 1820 2028 2830 3038 3840 4048 4850 5058 5860 6068 6870 7FFF
0000 0008 0010 0018 0020 0028 0030 0038 0840 1050 1860 2070 2880 3090 38A0 7FFF
"""

# ---------------- BG tiles (4bpp, 32 bytes) ----------------
def pack4(pix):
    """Pack an 8x8 row-major 4bpp SNES tile (bitplanes 0/1 then 2/3)."""
    p01, p23 = [], []
    for row in pix:
        a = b = c = d = 0
        for x, v in enumerate(row):
            bit = 7 - x
            a |= (v & 1) << bit
            b |= ((v >> 1) & 1) << bit
            c |= ((v >> 2) & 1) << bit
            d |= ((v >> 3) & 1) << bit
        p01 += [a, b]
        p23 += [c, d]
    return p01 + p23

def make_tile(rows):
    return pack4([[int(ch, 16) for ch in row] for row in rows])

# 64 authored 8x8 4bpp tiles: eight visual variants for each of the eight
# collision/material IDs. The room map still stores the original 0..7 IDs;
# main.asm selects a deterministic visual variant per room coordinate.
import random

def pixel_tile(kind, variant):
    """Hand-authored low-noise stonework. Each tile has a clear material read."""
    if kind == 0:
        return [[0]*8 for _ in range(8)]
    p = [[0]*8 for _ in range(8)]
    # Small deterministic variation only; avoid the random static/noise of v004.
    if kind == 1:  # worn flagstone: broad slabs, restrained highlights
        base = 4 + (variant % 3 == 1)
        p = [[base]*8 for _ in range(8)]
        seam_y = [0, 3, 6, 2, 5, 1, 4, 7][variant]
        seam_x = [0, 5, 2, 7, 4, 1, 6, 3][variant]
        for x in range(8):
            p[seam_y][x] = 2
            if seam_y+1 < 8: p[seam_y+1][x] = 3
        for y in range(8):
            p[y][seam_x] = 2
            if seam_x+1 < 8: p[y][seam_x+1] = 3
        # chipped corner / soft reflected edge
        p[(variant*3+2)%8][(variant*5+1)%8] = 7
        p[(variant*3+3)%8][(variant*5+2)%8] = 5
    elif kind == 2:  # broken flagstone, a few large readable fractures
        p = [[4]*8 for _ in range(8)]
        for x in range(8): p[0][x] = 2 if variant%2 else 3
        paths = [[(1,1),(2,2),(3,2),(4,3),(5,4)],[(6,0),(5,1),(5,2),(4,3),(3,4)],
                 [(0,5),(1,4),(2,4),(3,3),(4,2)],[(7,2),(6,3),(5,3),(4,4),(3,5)]]
        for x,y in paths[variant%4]: p[y][x]=1
        for x,y in paths[(variant+1)%4][::2]: p[y][x]=6
        p[7][variant%8]=3
    elif kind == 3:  # ashlar wall: large staggered blocks and mortar
        p = [[9]*8 for _ in range(8)]
        for y in (0,4):
            for x in range(8): p[y][x]=6
        seam = (variant*3+1)%8
        for y in range(1,4): p[y][seam]=6
        for y in range(5,8): p[y][(seam+4)%8]=6
        p[1][(seam+1)%8]=11; p[5][(seam+5)%8]=11
        p[2][(seam+2)%8]=10; p[6][(seam+6)%8]=10
    elif kind == 4:  # carved pilaster with bevel and central groove
        p = [[9]*8 for _ in range(8)]
        for y in range(8):
            p[y][0]=5; p[y][1]=11; p[y][6]=8; p[y][7]=5
        for x in range(2,6): p[0][x]=12; p[7][x]=6
        for x in range(2,6): p[1][x]=10; p[6][x]=8
        motif = variant%4
        p[2+motif%2][3]=13; p[3+motif%2][4]=12
        p[4][2]=8; p[4][5]=8
    elif kind == 5:  # iron-bound arch / dark timber
        p = [[3]*8 for _ in range(8)]
        for x in range(8): p[0][x]=12; p[1][x]=10
        for y in range(2,8): p[y][0]=12; p[y][1]=8; p[y][6]=8; p[y][7]=12
        p[2][2:6]=[9,10,10,9]
        p[3][2:6]=[8,9,9,8]
        if variant%2: p[5][3:5]=[13,13]
    elif kind == 6:  # brazier, compact flame and iron bowl
        p = [[0]*8 for _ in range(8)]
        flame = [[0,0,0,13,0,0,0,0],[0,0,13,14,13,0,0,0],[0,13,14,15,14,13,0,0]]
        for y,row in enumerate(flame):
            for x,v in enumerate(row): p[y][x]=v
        for y in range(3,7):
            for x in range(2,6): p[y][x]=[7,8,9,10][(x+y+variant)%4]
        p[7][1:7]=[6,7,8,8,7,6]
    elif kind == 7:  # sealed reliquary / inset crest
        p = [[0]*8 for _ in range(8)]
        for y in range(1,7):
            for x in range(1,7): p[y][x]=8
        for x in range(1,7): p[1][x]=12; p[6][x]=5
        for y in range(2,6): p[y][1]=5; p[y][6]=5
        p[2][2:6]=[9,10,10,9]
        p[3][3]=13; p[3][4]=14; p[4][3]=14; p[4][4]=13
        p[5][2:6]=[7,8,8,7]
    return p

BG_TILES = [pack4(pixel_tile(kind, variant)) for variant in range(8) for kind in range(8)]


# ---------------- Distinct 16x24 character sprite sheets ----------------
def canvas(): return [[0 for _ in range(16)] for _ in range(24)]
def rect(c,x0,y0,x1,y1,v):
    for y in range(max(0,y0),min(24,y1)):
        for x in range(max(0,x0),min(16,x1)): c[y][x]=v
def line(c,pts,v):
    for x,y in pts:
        if 0<=x<16 and 0<=y<24: c[y][x]=v

def player_art():
    c=canvas()
    # black silhouette / legs
    rect(c,4,16,7,22,2); rect(c,9,16,12,22,2)
    rect(c,3,21,8,23,3); rect(c,8,21,13,23,3)
    # indigo lamellar skirt and cuirass
    rect(c,3,11,13,18,5); rect(c,4,12,12,17,6)
    for y in (13,15,17): line(c,[(x,y) for x in range(4,13)],7)
    # shoulders, arms, hands
    rect(c,1,10,4,14,8); rect(c,12,10,15,14,8)
    rect(c,2,13,4,17,3); rect(c,12,13,14,17,3)
    # neck and face
    rect(c,6,7,10,11,9); rect(c,5,4,11,10,10)
    rect(c,6,6,10,9,11); rect(c,6,8,10,9,2)
    # kabuto helmet with crest
    rect(c,4,2,12,6,6); rect(c,3,4,13,6,7); rect(c,6,0,10,3,12)
    rect(c,7,0,9,2,13); rect(c,5,5,11,6,3)
    # red sash and gold chest lacing
    rect(c,5,11,11,12,14)
    line(c,[(6,12),(7,13),(8,12),(9,13),(10,12),(7,14),(9,15)],12)
    # sword sheath at left hip
    line(c,[(2,14),(1,17),(0,20)],11)
    return c

def revenant_art():
    c=canvas()
    # ragged lower robe, skeletal limbs
    rect(c,4,14,12,22,2); rect(c,3,18,13,23,3)
    line(c,[(5,16),(4,19),(3,22),(11,16),(12,19),(13,22)],8)
    # ribs / exposed bone torso
    rect(c,4,9,12,17,3); rect(c,5,10,11,16,2)
    for y in (11,13,15): line(c,[(5,y),(6,y-1),(7,y),(8,y-1),(9,y),(10,y-1),(11,y)],10)
    rect(c,2,10,5,15,8); rect(c,11,10,14,15,8)
    # skull face and hood
    rect(c,5,3,11,10,9); rect(c,4,2,12,7,3)
    rect(c,6,4,10,8,11); rect(c,6,5,7,6,13); rect(c,9,5,10,6,13)
    rect(c,7,8,9,9,2)
    # torn hood spikes
    line(c,[(4,3),(3,1),(5,2),(11,2),(13,0),(12,4)],7)
    # hooked rust blade
    line(c,[(13,11),(14,9),(15,7),(14,6),(13,8)],12)
    return c

def warden_art():
    c=canvas()
    # massive armored legs
    rect(c,2,17,7,23,3); rect(c,9,17,14,23,3)
    rect(c,1,21,8,24,6); rect(c,8,21,15,24,6)
    # broad black-gold plate armor
    rect(c,1,8,15,19,2); rect(c,2,9,14,17,8)
    rect(c,0,9,4,14,7); rect(c,12,9,16,14,7)
    rect(c,4,10,12,17,6)
    line(c,[(5,10),(8,13),(11,10),(8,16),(5,10)],12)
    rect(c,7,11,9,15,14)
    # crown-like helm, glowing eyes
    rect(c,4,2,12,9,3); rect(c,3,4,13,8,8)
    line(c,[(4,4),(3,1),(6,3),(8,0),(10,3),(13,1),(12,5)],12)
    rect(c,5,5,7,6,15); rect(c,9,5,11,6,15)
    rect(c,6,7,10,8,2)
    # dark mantle and huge sword edge
    rect(c,1,13,3,20,4); rect(c,13,13,15,20,4)
    line(c,[(14,13),(15,10),(15,7),(14,5),(13,7)],11)
    return c

def split_sprite(c):
    out=[]
    for ty in range(3):
        for tx in range(2):
            out.append(pack4([row[tx*8:(tx+1)*8] for row in c[ty*8:(ty+1)*8]]))
    return out

SPR_TILES=[]
SPR_TILES += split_sprite(player_art())       # 0..5: unmistakable samurai
SPR_TILES += split_sprite(revenant_art())     # 6..11: skeletal revenant
SPR_TILES += split_sprite(warden_art())       # 12..17: broad crowned boss
SPR_TILES += [make_tile(["00000000","00011000","00111100","01111110","11111111","01111110","00111100","00011000"])] # 18 soul slash spark
SPR_TILES += [solid(3), solid(0), solid(4), solid(6)] # 19..22 HUD fills/frame
SPR_TILES += [tile("99 00 DB 81 FF DB FF FF FF E7 7E 3C 00 00 00 00", "00 99 81 DB DB FF FF FF E7 FF 3C 7E 00 00 00 00")] # 23 crown
SPR_TILES += [solid(6)] # 24 empty HUD

# ---------------- Font (2bpp, glyph in both planes -> colour 3) ----------------
CHARSET = " 0123456789ABCDEFGHIKLMNOPRSTUVWY"
GLYPHS = {
    ' ': "00 00 00 00 00 00 00",
    '0': "3C 66 6E 76 66 66 3C", '1': "18 38 18 18 18 18 7E", '2': "3C 66 06 0C 18 30 7E",
    '3': "3C 66 06 1C 06 66 3C", '4': "0C 1C 3C 6C 7E 0C 0C", '5': "7E 60 7C 06 06 66 3C",
    '6': "3C 66 60 7C 66 66 3C", '7': "7E 06 0C 18 30 30 30", '8': "3C 66 66 3C 66 66 3C",
    '9': "3C 66 66 3E 06 66 3C",
    'A': "3C 66 66 7E 66 66 66", 'B': "7C 66 66 7C 66 66 7C", 'C': "3C 66 60 60 60 66 3C",
    'D': "78 6C 66 66 66 6C 78", 'E': "7E 60 60 7C 60 60 7E", 'F': "7E 60 60 7C 60 60 60",
    'G': "3C 66 60 6E 66 66 3E", 'H': "66 66 66 7E 66 66 66", 'I': "3C 18 18 18 18 18 3C",
    'K': "66 6C 78 70 78 6C 66", 'L': "60 60 60 60 60 60 7E", 'M': "63 77 7F 6B 63 63 63",
    'N': "66 76 7E 7E 6E 66 66", 'O': "3C 66 66 66 66 66 3C", 'P': "7C 66 66 7C 60 60 60",
    'R': "7C 66 66 7C 6C 66 66", 'S': "3C 66 60 3C 06 66 3C", 'T': "7E 18 18 18 18 18 18",
    'U': "66 66 66 66 66 66 3C", 'V': "66 66 66 66 3C 3C 18", 'W': "63 63 63 6B 7F 77 63",
    'Y': "66 66 66 3C 18 18 18",
}
FONT = []
for ch in CHARSET:
    rows = hexrows(GLYPHS[ch])
    assert len(rows) == 7
    rows.append(0)
    t = []
    for b in rows:
        t += [b, b]
    FONT += t
assert len(FONT) == len(CHARSET) * 16

# ---------------- Rooms (16x14 each) ----------------
ROOMS = {
"Room0_AshenGallows": """
3,3,3,3,3,3,3,5,5,3,3,3,3,3,3,3
3,4,1,1,1,2,1,1,1,1,2,1,1,1,4,3
3,1,1,2,1,1,1,1,1,1,1,1,2,1,1,3
3,1,2,2,1,1,6,1,1,6,1,1,2,2,1,3
3,1,1,1,1,1,1,1,1,1,1,1,1,1,1,3
3,2,1,1,1,2,2,1,1,2,2,1,1,1,2,3
3,1,1,1,1,2,4,1,1,4,2,1,1,1,1,3
3,1,1,1,1,1,1,1,1,1,1,1,1,1,1,3
3,1,6,1,1,1,1,1,1,1,1,1,1,6,1,3
3,1,1,1,2,1,1,1,1,1,1,2,1,1,1,3
3,1,1,1,1,1,1,1,1,1,1,1,1,1,1,3
3,4,1,1,1,1,1,1,1,1,1,1,1,1,7,3
3,1,1,1,1,1,1,1,1,1,1,1,1,1,1,3
3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3
""",
"Room1_OuterBailey": """
3,3,3,3,3,3,3,5,5,3,3,3,3,3,3,3
3,4,2,2,1,1,1,1,1,1,1,1,2,2,4,3
3,2,6,1,1,1,2,2,2,2,1,1,1,6,2,3
3,1,1,1,1,1,1,1,1,1,1,1,1,1,1,3
3,1,1,3,3,1,1,4,4,1,1,3,3,1,1,3
3,1,1,3,7,1,1,1,1,1,1,1,3,1,1,3
3,2,1,1,1,1,2,2,2,2,1,1,1,1,2,3
3,1,1,1,1,1,1,1,1,1,1,1,1,1,1,3
3,1,6,1,1,2,1,1,1,1,2,1,1,6,1,3
3,1,1,1,1,1,1,1,1,1,1,1,1,1,1,3
3,2,1,1,1,1,1,1,1,1,1,1,1,1,2,3
3,4,1,1,1,1,1,1,1,1,1,1,1,1,4,3
3,1,1,1,1,1,1,1,1,1,1,1,1,1,1,3
3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3
""",
"Room2_GatehouseChapel": """
3,3,3,3,3,3,3,5,5,3,3,3,3,3,3,3
3,4,2,6,2,1,1,1,1,1,1,2,6,2,4,3
3,2,2,2,1,1,1,4,4,1,1,1,2,2,2,3
3,1,1,1,1,1,1,1,1,1,1,1,1,1,1,3
3,1,6,1,1,2,2,2,2,2,2,1,1,6,1,3
3,1,1,1,1,1,1,1,1,1,1,1,1,1,1,3
3,1,1,1,1,1,1,7,1,1,1,1,1,1,1,3
3,1,6,1,1,1,1,1,1,1,1,1,1,6,1,3
3,2,1,1,1,2,1,1,1,1,2,1,1,1,2,3
3,1,1,1,1,1,1,1,1,1,1,1,1,1,1,3
3,4,1,1,1,1,1,1,1,1,1,1,1,1,4,3
3,2,2,1,1,1,1,1,1,1,1,1,1,2,2,3
3,1,1,1,1,1,1,1,1,1,1,1,1,1,1,3
3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3
""",
"Room3_WardenArena": """
3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3
3,0,0,6,0,0,0,0,0,0,0,0,6,0,0,3
3,0,0,6,0,0,0,0,0,0,0,0,6,0,0,3
3,4,0,6,0,0,0,0,0,0,0,0,6,0,4,3
3,0,0,6,0,0,0,0,0,0,0,0,6,0,0,3
3,0,0,6,0,0,0,0,0,0,0,0,6,0,0,3
3,0,0,6,0,0,0,0,0,0,0,0,6,0,0,3
3,0,0,6,0,0,0,0,0,0,0,0,6,0,0,3
3,0,0,6,0,0,0,0,0,0,0,0,6,0,0,3
3,0,0,6,0,0,0,0,0,0,0,0,6,0,0,3
3,4,0,6,0,0,0,0,0,0,0,0,6,0,4,3
3,2,2,2,2,2,2,2,2,2,2,2,2,2,2,3
3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3
3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3
""",
}
room_bytes = []
for name, txt in ROOMS.items():
    rows = [r for r in txt.strip().splitlines()]
    assert len(rows) == 14, name
    flat = []
    for r in rows:
        cells = [int(c) for c in r.split(',')]
        assert len(cells) == 16, (name, r)
        flat += cells
    assert len(flat) == 224
    room_bytes.append((name, flat))

# Sanity: spawn points and start position must be on walkable tiles.
SOLID = {3, 4, 6}
def walkable(room, x, y):
    flat = room_bytes[room][1]
    for cx, cy in ((x+1, y+8), (x+6, y+8), (x+1, y+15), (x+6, y+15)):
        if cx >= 256 or cy >= 224 or flat[(cy >> 4) * 16 + (cx >> 4)] in SOLID:
            return False
    return True
SPAWNS = {0: [(48,112),(192,112)], 1: [(40,112),(120,112),(200,112)], 2: [(72,112),(168,112),(120,64)]}
for r, pts in SPAWNS.items():
    for p in pts:
        assert walkable(r, *p), (r, p)
    assert walkable(r, 120, 176), r

# ---------------- Text ----------------
def tiles_of(s):
    return [CHARSET.index(c) for c in s]
TEXTS = [
    ("TextTitle",    9, 8,  "THE HOLLOW CROWN"),
    ("TextPress",   17, 10, "PRESS START"),
    ("TextDied",    12, 12, "YOU DIED"),
    ("TextVictory1",10, 12, "VICTORY"),
    ("TextVictory2",12, 8,  "THE WARDEN FALLS"),
    ("TextVictory3",14, 8,  "TO BE CONTINUED"),
]

# ---------------- SPC700 driver ----------------
def wr(reg, val):
    return [0x8F, reg, 0xF2, 0x8F, val, 0xF3]   # mov $F2,#reg ; mov $F3,#val
code = []
for reg, val in [
    (0x6C, 0x20), (0x0C, 0x7F), (0x1C, 0x7F), (0x5D, 0x03), (0x4D, 0x00),
    (0x2D, 0x00), (0x3D, 0x00), (0x5C, 0x00),
    (0x00, 0x70), (0x01, 0x70), (0x02, 0x96), (0x03, 0x00),
    (0x04, 0x00), (0x05, 0xFF), (0x06, 0xE0),
    (0x4C, 0x01),
]:
    code += wr(reg, val)
code += [0x2F, 0xFE]          # bra $ (spin forever)
assert len(code) < 0x100
blob = code + [0] * (0x100 - len(code))
blob += [0x10, 0x03, 0x10, 0x03]            # DIR[0]: start $0310, loop $0310
blob += [0] * (0x110 - len(blob))
blob += [0xC3, 0x03, 0x57, 0x75, 0x30, 0x0D, 0xB9, 0x9B, 0xD0]   # looped BRR sine-ish block
BLOBLEN = len(blob)
START_CMD = ((BLOBLEN - 1) + 2) & 0xFF
assert START_CMD != 0

# ---------------- emit ----------------
def dw_lines(vals, per=8):
    out = []
    for i in range(0, len(vals), per):
        out.append("  .DW " + ", ".join("$" + v for v in vals[i:i+per]))
    return out
def db_lines(vals, per=16):
    out = []
    for i in range(0, len(vals), per):
        out.append("  .DB " + ",".join("$%02X" % v for v in vals[i:i+per]))
    return out

L = []
L.append("; GENERATED by tools/gen_assets.py - do not edit by hand")
L.append('.SECTION "Assets" BANK 1 SLOT 0 FREE')
L.append("WorldPalettes:");  L += dw_lines(WORLD_PAL.split())
L.append("SpritePalettes:"); L += dw_lines(SPRITE_PAL.split())
L.append("BGTiles4bpp:")
for t in BG_TILES: L += db_lines(t)
L.append("SpriteTiles4bpp:")
for t in SPR_TILES: L += db_lines(t)
L.append("FontTiles2bpp:"); L += db_lines(FONT)
L.append("Rooms:")
for name, flat in room_bytes:
    L.append(name + ":")
    for i in range(0, 224, 16):
        L.append("  .DB " + ",".join(str(v) for v in flat[i:i+16]))
L.append("TextStrings:")
for name, row, col, s in TEXTS:
    addr = 0x1400 + row * 32 + col
    L.append(name + ":")
    L.append("  .DW $%04X" % addr)
    L += db_lines(tiles_of(s) + [0xFF])
L.append("SPCBlob:"); L += db_lines(blob)
L.append(".ENDS")
L.append(".DEFINE BGTilesSize %d" % (len(BG_TILES) * 32))
L.append(".DEFINE SpriteTilesSize %d" % (len(SPR_TILES) * 32))
L.append(".DEFINE FontTilesSize %d" % len(FONT))
L.append(".DEFINE SPCBlobLen %d" % BLOBLEN)
L.append(".DEFINE SPCStartCmd %d" % START_CMD)

out = "\n".join(L) + "\n"
path = sys.argv[1] if len(sys.argv) > 1 else "assets.asm"
open(path, "w").write(out)
print("wrote", path, "bg", len(BG_TILES), "spr", len(SPR_TILES), "font", len(FONT), "spc", BLOBLEN, "startcmd", START_CMD)
