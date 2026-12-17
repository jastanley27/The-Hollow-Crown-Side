from pathlib import Path
p=Path(__file__).resolve().parent/'gen_assets.py'
s=p.read_text()
start=s.index('# ---------------- Sprite tiles ----------------')
end=s.index('# ---------------- Font', start)
new=r'''# ---------------- Distinct 16x24 character sprite sheets ----------------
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

'''
s=s[:start]+new+s[end:]
p.write_text(s)
