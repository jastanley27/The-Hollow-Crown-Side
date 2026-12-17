; ============================================================================
; THE HOLLOW CROWN - entry point, NMI, graphics upload, rooms, OAM, HUD
; Conventions: routines are entered and left with A=16-bit, X/Y=16-bit,
; D=0, DB=0, unless they begin with PHP/SEP (then they restore via PLP).
; ============================================================================
.INCLUDE "header.inc"
.INCLUDE "assets.asm"
.INCLUDE "audio.asm"
.INCLUDE "game.asm"

.SECTION "Main" BANK 0 SLOT 0 FREE

ZeroByte:
  .DB $00

EmptyHandler:
  RTI

ResetHandler:
  SEI
  CLC
  XCE
  REP #$38
  .ACCU 16
  .INDEX 16
  LDX #$1FFF
  TXS
  LDA #$0000
  TCD
  PHK
  PLB
  SEP #$20
  .ACCU 8
  LDA #$8F
  STA INIDISP
  STZ NMITIMEN
  STZ HDMAEN
  STZ MDMAEN

  ; --- clear WRAM $0000-$1DFF with DMA (never run over the stack) ---
  STZ $2181
  STZ $2182
  STZ $2183
  LDA #$08
  STA $4300
  LDA #$80
  STA $4301
  LDX #ZeroByte
  STX $4302
  LDA #:ZeroByte
  STA $4304
  LDX #$1E00
  STX $4305
  LDA #$01
  STA MDMAEN

  ; --- clear all of VRAM ---
  LDA #$80
  STA VMAIN
  LDX #$0000
  STX VMADDL
  LDA #$09
  STA $4300
  LDA #$18
  STA $4301
  LDX #ZeroByte
  STX $4302
  LDX #$0000
  STX $4305
  LDA #$01
  STA MDMAEN

  ; --- clear CGRAM ---
  STZ CGADD
  LDA #$08
  STA $4300
  LDA #$22
  STA $4301
  LDX #ZeroByte
  STX $4302
  LDX #$0200
  STX $4305
  LDA #$01
  STA MDMAEN

  ; --- PPU setup: Mode 1, BG3 priority; BG1 map $1000, BG3 map $1400 ---
  LDA #$09
  STA BGMODE
  LDA #$10
  STA BG1SC
  LDA #$14
  STA BG3SC
  LDA #$00
  STA BG12NBA
  LDA #$02
  STA BG34NBA
  LDA #$02
  STA OBJSEL
  LDA #$15
  STA TM
  STZ TS
  STZ SETINI
  STZ CGWSEL
  LDA #$20
  STA CGADSUB
  STZ BG1HOFS
  STZ BG1HOFS
  STZ BG1VOFS
  STZ BG1VOFS
  STZ BG3HOFS
  STZ BG3HOFS
  STZ BG3VOFS
  STZ BG3VOFS

  JSR LoadGraphics
  JSR InitSPC700          ; C=0 success, C=1 timeout (game remains playable)
  BCC AudioInitDone
  ; Audio boot failed: leave the game running silently instead of hanging.
AudioInitDone:

  ; --- HDMA channel 7: backdrop colour gradient into COLDATA ($2132) ---
  LDA #$00
  STA $4370
  LDA #$32
  STA $4371
  LDX #HDMAAtmosphereTable
  STX $4372
  LDA #:HDMAAtmosphereTable
  STA $4374
  LDA #$80
  STA HDMAEN

  REP #$30
  .ACCU 16
  .INDEX 16
  JSR InitPlayer
  STZ RoomID
  STZ ChestMask
  LDA #$0000
  JSR ChangeMode
  JSR ClearOAM

  SEP #$20
  .ACCU 8
  LDA #$81
  STA NMITIMEN
  REP #$20
  .ACCU 16

MainLoop:
  JSR ReadControllers
  JSR GameFrame
  INC FrameCount
  SEP #$20
  .ACCU 8
  LDA #$01
  STA FrameReady
MainLoop_wait:
  WAI
  LDA FrameReady
  BNE MainLoop_wait
  REP #$20
  .ACCU 16
  BRA MainLoop

; ----------------------------------------------------------------------------
; NMI: only DMA the finished OAM shadow buffer (channel 1; channel 0 is main's)
; ----------------------------------------------------------------------------
VBlankHandler:
  REP #$30
  .ACCU 16
  .INDEX 16
  PHA
  PHX
  PHY
  SEP #$20
  .ACCU 8
  LDA RDNMI
  LDA FrameReady
  BEQ VBlankHandler_nmidone
  STZ FrameReady
  LDX #$0000
  STX OAMADDL
  LDA #$00
  STA $4310
  LDA #$04
  STA $4311
  LDX #OAMBuffer
  STX $4312
  STZ $4314
  LDX #$0220
  STX $4315
  LDA #$02
  STA MDMAEN
VBlankHandler_nmidone:
  REP #$30
  .ACCU 16
  .INDEX 16
  PLY
  PLX
  PLA
  RTI

; ----------------------------------------------------------------------------
ReadControllers:
  .ACCU 16
  .INDEX 16
  SEP #$20
  .ACCU 8
ReadControllers_busy:
  LDA HVBJOY
  AND #$01
  BNE ReadControllers_busy
  REP #$20
  .ACCU 16
  LDA Joy1Raw
  STA Joy1Prev
  LDA JOY1L
  STA Joy1Raw
  EOR Joy1Prev
  AND Joy1Raw
  STA Joy1Trig
  RTS

; ----------------------------------------------------------------------------
LoadGraphics:
  PHP
  SEP #$20
  REP #$10
  .ACCU 8
  .INDEX 16
  STZ CGADD
  LDA #$00
  STA $4300
  LDA #$22
  STA $4301
  LDX #WorldPalettes
  STX $4302
  LDA #:WorldPalettes
  STA $4304
  LDX #128
  STX $4305
  LDA #$01
  STA MDMAEN

  LDA #$80
  STA CGADD
  LDX #SpritePalettes
  STX $4302
  LDX #128
  STX $4305
  LDA #$01
  STA MDMAEN

  LDA #$80
  STA VMAIN
  LDA #$01
  STA $4300
  LDA #$18
  STA $4301

  LDX #$0000
  STX VMADDL
  LDX #BGTiles4bpp
  STX $4302
  LDX #BGTilesSize
  STX $4305
  LDA #$01
  STA MDMAEN

  LDX #$2000
  STX VMADDL
  LDX #FontTiles2bpp
  STX $4302
  LDX #FontTilesSize
  STX $4305
  LDA #$01
  STA MDMAEN

  LDX #$4000
  STX VMADDL
  LDX #SpriteTiles4bpp
  STX $4302
  LDX #SpriteTilesSize
  STX $4305
  LDA #$01
  STA MDMAEN
  PLP
  RTS

; ----------------------------------------------------------------------------
; Mode switching. A = new mode. EnterMode runs next frame (forced blank).
; ----------------------------------------------------------------------------
ChangeMode:
  .ACCU 16
  .INDEX 16
  STA GameMode
  LDA #$0001
  STA ModeFresh
  RTS

GameFrame:
  .ACCU 16
  .INDEX 16
  LDA ModeFresh
  BEQ GameFrame_run
  STZ ModeFresh
  JSR EnterMode
GameFrame_run:
  LDA GameMode
  BEQ GameFrame_title
  CMP #$0001
  BEQ GameFrame_play
  CMP #$0002
  BEQ GameFrame_play
  LDA Joy1Trig
  AND #BTN_START
  BEQ GameFrame_idleend
  LDA #$0000
  JSR ChangeMode
GameFrame_idleend:
  JSR ClearOAM
  RTS
GameFrame_title:
  LDA Joy1Trig
  AND #BTN_START
  BEQ GameFrame_idleend
  JSR InitPlayer
  STZ RoomID
  STZ ChestMask
  LDA #$0001
  JSR ChangeMode
  JMP GameFrame_idleend
GameFrame_play:
  JSR UpdatePlayer
  LDA ModeFresh
  BNE GameFrame_idleend
  JSR UpdateEntities
  JSR BuildOAMSprites
  RTS

EnterMode:
  .ACCU 16
  .INDEX 16
  SEP #$20
  .ACCU 8
  LDA #$8F
  STA INIDISP
  REP #$20
  .ACCU 16
  LDA #$1400
  STA Tmp0
  JSR ClearVRAM2K
  LDA GameMode
  CMP #$0001
  BEQ EnterMode_room
  CMP #$0002
  BEQ EnterMode_room
  LDA #$1000
  STA Tmp0
  JSR ClearVRAM2K
  LDA GameMode
  BEQ EnterMode_title
  CMP #$0004
  BEQ EnterMode_victory
  LDA #TextDied
  JSR DrawText
  LDA #TextPress
  JSR DrawText
  BRA EnterMode_finish
EnterMode_title:
  LDA #TextTitle
  JSR DrawText
  LDA #TextPress
  JSR DrawText
  BRA EnterMode_finish
EnterMode_victory:
  LDA #TextVictory1
  JSR DrawText
  LDA #TextVictory2
  JSR DrawText
  LDA #TextVictory3
  JSR DrawText
  LDA #TextPress
  JSR DrawText
  BRA EnterMode_finish
EnterMode_room:
  JSR LoadRoomMap
  JSR LoadRoomEntities
EnterMode_finish:
  SEP #$20
  .ACCU 8
  LDA #$0F
  STA INIDISP
  REP #$20
  .ACCU 16
  RTS

; Tmp0 = VRAM word address; clears 2 KB (one 32x32 tilemap)
ClearVRAM2K:
  .ACCU 16
  .INDEX 16
  SEP #$20
  .ACCU 8
  LDA #$80
  STA VMAIN
  REP #$20
  .ACCU 16
  LDA Tmp0
  STA VMADDL
  LDA #$1809
  STA $4300
  LDA #ZeroByte
  STA $4302
  SEP #$20
  .ACCU 8
  LDA #:ZeroByte
  STA $4304
  REP #$20
  .ACCU 16
  LDA #$0800
  STA $4305
  SEP #$20
  .ACCU 8
  LDA #$01
  STA MDMAEN
  REP #$20
  .ACCU 16
  RTS

; A = label of a text record in bank 1: [word vram addr][tile bytes...][$FF]
DrawText:
  .ACCU 16
  .INDEX 16
  STA TextPtr
  SEP #$20
  .ACCU 8
  LDA #:TextStrings
  STA TextPtr+2
  LDA #$80
  STA VMAIN
  REP #$20
  .ACCU 16
  LDY #$0000
  LDA [TextPtr],Y
  STA VMADDL
  INY
  INY
  SEP #$20
  .ACCU 8
DrawText_chr:
  LDA [TextPtr],Y
  CMP #$FF
  BEQ DrawText_end
  STA VMDATAL
  LDA #$2C
  STA VMDATAH
  INY
  BRA DrawText_chr
DrawText_end:
  REP #$20
  .ACCU 16
  RTS

; ----------------------------------------------------------------------------
; Room tile access (rooms live in bank 1, 224 bytes each)
; ----------------------------------------------------------------------------
GetTile:                       ; in: TileIdx  out: A = tile id  (clobbers X)
  .ACCU 16
  .INDEX 16
  LDA RoomID
  ASL A
  TAX
  LDA.W RoomOffsets,X
  CLC
  ADC TileIdx
  TAX
  LDA.L Rooms,X
  AND #$00FF
  RTS

TileAtPoint:                   ; in: Tmp0=px Tmp1=py  out: A = tile or $FFFF
  .ACCU 16
  .INDEX 16
  LDA Tmp0
  CMP #$0100
  BCS TileAtPoint_oob
  LDA Tmp1
  CMP #$00E0
  BCS TileAtPoint_oob
  AND #$00F0
  STA Tmp2
  LDA Tmp0
  LSR A
  LSR A
  LSR A
  LSR A
  ORA Tmp2
  STA TileIdx
  JSR GetTile
  RTS
TileAtPoint_oob:
  LDA #$FFFF
  RTS

LoadRoomMap:                   ; call in forced blank
  .ACCU 16
  .INDEX 16
  SEP #$20
  .ACCU 8
  LDA #$8F
  STA INIDISP
  LDA #$80
  STA VMAIN
  REP #$20
  .ACCU 16
  STZ LoopA
LoadRoomMap_ty:
  LDA LoopA
  ASL A
  ASL A
  ASL A
  ASL A
  ASL A
  ASL A
  CLC
  ADC #$1000
  STA Tmp1
  STZ LoopC
LoadRoomMap_pass:
  LDA Tmp1
  LDX LoopC
  BEQ LoadRoomMap_p0
  CLC
  ADC #$0020
LoadRoomMap_p0:
  STA VMADDL
  STZ LoopB
LoadRoomMap_tx:
  LDA LoopA
  ASL A
  ASL A
  ASL A
  ASL A
  CLC
  ADC LoopB
  STA TileIdx
  JSR GetTile
  CMP #$0007
  BNE LoadRoomMap_w
  LDA RoomID
  ASL A
  TAY
  LDA.W RoomBits,Y
  AND ChestMask
  BEQ LoadRoomMap_chest
  LDA #$0001
  BRA LoadRoomMap_w
LoadRoomMap_chest:
  LDA #$0007
LoadRoomMap_w:
  STA Tmp2                         ; preserve collision/material ID 0..7
  ASL A
  TAY
  LDA.W TileAttr,Y
  STA Tmp3                         ; palette/priority attributes follow base ID
  LDA Tmp2
  BEQ LoadRoomMap_variant_done     ; keep empty cells truly blank
  ; Variant = (row*3 + column*5 + room) & 7. This decorrelates repeated
  ; floor/wall cells without changing the room collision map contract.
  LDA LoopA
  ASL A
  CLC
  ADC LoopA
  STA Tmp0                         ; row * 3
  LDA LoopB
  ASL A
  ASL A
  CLC
  ADC LoopB                         ; column * 5
  CLC
  ADC Tmp0
  CLC
  ADC RoomID
  LDX LoopC
  BEQ LoadRoomMap_variant_row0
  CLC
  ADC #$0002                       ; lower quadrants use a different texture variant
LoadRoomMap_variant_row0:
  AND #$0007
  ASL A
  ASL A
  ASL A                            ; variant * 8
  CLC
  ADC Tmp2
  STA Tmp0                         ; first 8x8 quadrant tile ID
  BRA LoadRoomMap_attr
LoadRoomMap_variant_done:
  STZ Tmp0
LoadRoomMap_attr:
  LDA Tmp0
  ORA Tmp3
  STA VMDATAL
  LDA Tmp0
  BEQ LoadRoomMap_blank_right
  CLC
  ADC #$0008                       ; adjacent 8x8 quadrant uses next variant
  CMP #$0040
  BCC LoadRoomMap_write_right
  SEC
  SBC #$0040                       ; wrap variant 7 back to variant 0
  BRA LoadRoomMap_write_right
LoadRoomMap_blank_right:
  LDA #$0000
LoadRoomMap_write_right:
  ORA Tmp3
  STA VMDATAL
  INC LoopB
  LDA LoopB
  CMP #$0010
  BEQ LoadRoomMap_tx_done
  JMP LoadRoomMap_tx             ; long backward loop; BNE is limited to +/-127 bytes
LoadRoomMap_tx_done:
  INC LoopC
  LDA LoopC
  CMP #$0002
  BEQ LoadRoomMap_passdone
  JMP LoadRoomMap_pass
LoadRoomMap_passdone:
  INC LoopA
  LDA LoopA
  CMP #$000E
  BEQ LoadRoomMap_end
  JMP LoadRoomMap_ty
LoadRoomMap_end:
  RTS

LoadRoomEntities:
  .ACCU 16
  .INDEX 16
  LDX #$0000
LoadRoomEntities_clr:
  STZ EntTable,X
  INX
  INX
  CPX #$0040
  BNE LoadRoomEntities_clr
  STZ AliveCount
  LDA RoomID
  CMP #$0003
  BEQ LoadRoomEntities_boss
  ASL A
  TAX
  LDA.W SpawnPtr,X
  TAX
  LDY #$0000
LoadRoomEntities_sp:
  LDA.W $0000,X
  CMP #$FFFF
  BEQ LoadRoomEntities_done
  STA.W EntTable+0,Y
  LDA.W $0002,X
  STA.W EntTable+2,Y
  LDA #45
  STA.W EntTable+4,Y
  LDA #40
  STA.W EntTable+6,Y
  LDA #$0001
  STA.W EntTable+8,Y
  STA.W EntTable+12,Y
  INC AliveCount
  INX
  INX
  INX
  INX
  TYA
  CLC
  ADC #$0010
  TAY
  BRA LoadRoomEntities_sp
LoadRoomEntities_done:
  RTS
LoadRoomEntities_boss:
  LDA #184
  STA EntTable+0
  LDA #160
  STA EntTable+2
  LDA #220
  STA EntTable+4
  LDA #100
  STA EntTable+6
  LDA #$0001
  STA EntTable+8
  LDA #$0002
  STA EntTable+12
  LDA #100
  STA EntTable+14
  INC AliveCount
  RTS

; ----------------------------------------------------------------------------
; OAM shadow buffer
; ----------------------------------------------------------------------------
ClearOAM:
  .ACCU 16
  .INDEX 16
  LDX #$0000
  LDA #$F000
ClearOAM_c:
  STA OAMBuffer,X
  STZ OAMBuffer+2,X
  INX
  INX
  INX
  INX
  CPX #$0200
  BNE ClearOAM_c
  STZ OAMIdx
  RTS

PutSprite:                     ; SprX SprY SprTile SprAttr  (clobbers Y)
  .ACCU 16
  .INDEX 16
  LDA SprX
  CMP #$0100
  BCS PutSprite_skip
  LDA SprY
  CMP #$00E0
  BCS PutSprite_skip
  LDY OAMIdx
  CPY #$0200
  BCS PutSprite_skip
  LDA SprY
  XBA
  ORA SprX
  STA OAMBuffer,Y
  LDA SprAttr
  XBA
  ORA SprTile
  STA OAMBuffer+2,Y
  INY
  INY
  INY
  INY
  STY OAMIdx
PutSprite_skip:
  RTS

DrawBar:                       ; BarX BarY BarCur BarMax BarTile, 8 segments
  .ACCU 16
  .INDEX 16
  LDA BarCur
  ASL A
  ASL A
  ASL A
  STA Tmp0
  STZ Tmp1
  STZ Tmp2
DrawBar_seg:
  LDA Tmp0
  CMP Tmp1
  BEQ DrawBar_empty
  BCC DrawBar_empty
  LDA BarTile
  BRA DrawBar_put
DrawBar_empty:
  LDA #$0014
DrawBar_put:
  STA SprTile
  LDA Tmp2
  ASL A
  ASL A
  ASL A
  CLC
  ADC BarX
  STA SprX
  LDA BarY
  STA SprY
  LDA #$0036
  STA SprAttr
  JSR PutSprite
  LDA Tmp1
  CLC
  ADC BarMax
  STA Tmp1
  INC Tmp2
  LDA Tmp2
  CMP #$0008
  BNE DrawBar_seg
  RTS

BuildOAMSprites:
  .ACCU 16
  .INDEX 16
  JSR ClearOAM

  ; ---- player (flickers while invulnerable) ----
  LDA InvulnTimer
  BEQ BuildOAMSprites_pdraw
  LDA FrameCount
  AND #$0002
  BEQ BuildOAMSprites_pdraw
  JMP BuildOAMSprites_ents
BuildOAMSprites_pdraw:
  ; Player palette 1 + priority 2. Bit 6 alone mirrors horizontally.
  LDA PlayerDir
  CMP #$0002
  BNE BuildOAMSprites_playerattr
  LDA #$0062
  BRA BuildOAMSprites_playerattr_done
BuildOAMSprites_playerattr:
  LDA #$0022
BuildOAMSprites_playerattr_done:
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
  LDA #$0024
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
  LDA #$0026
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
BuildOAMSprites_enext:
  TXA
  CLC
  ADC #$0010
  TAX
  CPX #$0040
  BEQ BuildOAMSprites_hud
  JMP BuildOAMSprites_eloop

  ; ---- HUD ----
BuildOAMSprites_hud:
  LDA #$0008
  STA BarX
  STA BarY
  LDA PlayerHP
  STA BarCur
  LDA PlayerMaxHP
  STA BarMax
  LDA #$0013
  STA BarTile
  JSR DrawBar

  LDA #$0010
  STA BarY
  LDA PlayerStam
  STA BarCur
  LDA #100
  STA BarMax
  LDA #$0015
  STA BarTile
  JSR DrawBar

  LDA #$0018
  STA BarY
  LDA PlayerSoul
  STA BarCur
  LDA #$0016
  STA BarTile
  JSR DrawBar

  LDA GameMode
  CMP #$0002
  BNE BuildOAMSprites_hudend
  LDA EntTable+8
  BEQ BuildOAMSprites_hudend
  LDA #176
  STA BarX
  LDA #$0008
  STA BarY
  LDA EntTable+4
  STA BarCur
  LDA #220
  STA BarMax
  LDA #$0013
  STA BarTile
  JSR DrawBar
BuildOAMSprites_hudend:
  RTS

; ----------------------------------------------------------------------------
; Data tables (bank 0)
; ----------------------------------------------------------------------------
RoomOffsets:
  .DW 0, 224, 448, 672
RoomBits:
  .DW 1, 2, 4, 8
TileAttr:
  .DW $0000, $0000, $0000, $0C00, $0800, $0C00, $0C00, $0800
DirDX:
  .DW 0, 0, -2, 2
DirDY:
  .DW -2, 2, 0, 0
SlashDX:
  .DW 0, 0, -8, 8
SlashDY:
  .DW -8, 16, 4, 4
SlashAttr:
  .DW $0026, $00A6, $0066, $0026
SpawnPtr:
  .DW Spawn0, Spawn1, Spawn2
Spawn0:
  .DW 48, 112, 192, 112, $FFFF
Spawn1:
  .DW 40, 112, 120, 112, 200, 112, $FFFF
Spawn2:
  .DW 72, 112, 168, 112, 120, 64, $FFFF

; COLDATA gradient: count, value (R=$2x, G=$4x, B=$8x + intensity)
HDMAAtmosphereTable:
  .DB 32, $2D
  .DB 40, $2A
  .DB 48, $27
  .DB 56, $24
  .DB 48, $22
  .DB $00

.ENDS
