from pathlib import Path
p=Path('/mnt/data/hcfix005/main.asm'); s=p.read_text()
a=s.index('BuildOAMSprites_pdraw:')
b=s.index('BuildOAMSprites_enext:',a)
new='''BuildOAMSprites_pdraw:
  ; Player: six distinct 8x8 tiles forming a 16x24 armored samurai.
  LDA #$0020
  STA SprAttr
  LDA PlayerX
  STA SprX
  LDA PlayerY
  STA SprY
  LDA #$0000
  STA SprTile
  JSR PutSprite
  LDA PlayerX
  CLC
  ADC #$0008
  STA SprX
  LDA #$0001
  STA SprTile
  JSR PutSprite
  LDA PlayerX
  STA SprX
  LDA PlayerY
  CLC
  ADC #$0008
  STA SprY
  LDA #$0002
  STA SprTile
  JSR PutSprite
  LDA PlayerX
  CLC
  ADC #$0008
  STA SprX
  LDA #$0003
  STA SprTile
  JSR PutSprite
  LDA PlayerX
  STA SprX
  LDA PlayerY
  CLC
  ADC #$0010
  STA SprY
  LDA #$0004
  STA SprTile
  JSR PutSprite
  LDA PlayerX
  CLC
  ADC #$0008
  STA SprX
  LDA #$0005
  STA SprTile
  JSR PutSprite

  ; Attack slash spark is separate from the character silhouette.
  LDA PlayerState
  CMP #$0002
  BEQ BuildOAMSprites_slash
  CMP #$0003
  BEQ BuildOAMSprites_slash
  BRA BuildOAMSprites_ents
BuildOAMSprites_slash:
  LDA PlayerX
  CLC
  ADC #$0010
  STA SprX
  LDA PlayerY
  CLC
  ADC #$0008
  STA SprY
  LDA #$0012
  STA SprTile
  LDA #$0026
  STA SprAttr
  JSR PutSprite

  ; ---- enemies and boss ----
BuildOAMSprites_ents:
  LDX #$0000
BuildOAMSprites_eloop:
  LDA EntTable+8,X
  BNE BuildOAMSprites_ealive
  JMP BuildOAMSprites_enext
BuildOAMSprites_ealive:
  LDA EntTable+0,X
  STA SprX
  LDA EntTable+2,X
  STA SprY
  LDA EntTable+12,X
  CMP #$0002
  BEQ BuildOAMSprites_eboss
  ; Ash revenant: bone/ash palette, six tiles 6..11.
  LDA #$0040
  STA SprAttr
  LDA #$0006
  STA SprTile
  JSR PutSprite
  LDA EntTable+0,X
  CLC
  ADC #$0008
  STA SprX
  LDA #$0007
  STA SprTile
  JSR PutSprite
  LDA EntTable+0,X
  STA SprX
  LDA EntTable+2,X
  CLC
  ADC #$0008
  STA SprY
  LDA #$0008
  STA SprTile
  JSR PutSprite
  LDA EntTable+0,X
  CLC
  ADC #$0008
  STA SprX
  LDA #$0009
  STA SprTile
  JSR PutSprite
  LDA EntTable+0,X
  STA SprX
  LDA EntTable+2,X
  CLC
  ADC #$0010
  STA SprY
  LDA #$000A
  STA SprTile
  JSR PutSprite
  LDA EntTable+0,X
  CLC
  ADC #$0008
  STA SprX
  LDA #$000B
  STA SprTile
  JSR PutSprite
  JMP BuildOAMSprites_enext
BuildOAMSprites_eboss:
  ; Warden: broad gold-black crowned armor, separate six-tile silhouette.
  LDA #$0060
  STA SprAttr
  LDA EntTable+0,X
  STA SprX
  LDA EntTable+2,X
  STA SprY
  LDA #$000C
  STA SprTile
  JSR PutSprite
  LDA EntTable+0,X
  CLC
  ADC #$0008
  STA SprX
  LDA #$000D
  STA SprTile
  JSR PutSprite
  LDA EntTable+0,X
  STA SprX
  LDA EntTable+2,X
  CLC
  ADC #$0008
  STA SprY
  LDA #$000E
  STA SprTile
  JSR PutSprite
  LDA EntTable+0,X
  CLC
  ADC #$0008
  STA SprX
  LDA #$000F
  STA SprTile
  JSR PutSprite
  LDA EntTable+0,X
  STA SprX
  LDA EntTable+2,X
  CLC
  ADC #$0010
  STA SprY
  LDA #$0010
  STA SprTile
  JSR PutSprite
  LDA EntTable+0,X
  CLC
  ADC #$0008
  STA SprX
  LDA #$0011
  STA SprTile
  JSR PutSprite
'''
s=s[:a]+new+s[b:]
# Update HUD tile IDs: HP=19, stamina=21, soul=22, empty=20
s=s.replace('LDA #$0006\n  BRA DrawBar_put','LDA #$0014\n  BRA DrawBar_put')
s=s.replace('LDA #$0005\n  STA BarTile','LDA #$0013\n  STA BarTile')
s=s.replace('LDA #$0008\n  STA BarTile','LDA #$0015\n  STA BarTile')
s=s.replace('LDA #$0009\n  STA BarTile','LDA #$0016\n  STA BarTile')
p.write_text(s)
