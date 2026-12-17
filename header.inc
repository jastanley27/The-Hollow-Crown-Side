; ============================================================================
; THE HOLLOW CROWN - LoROM header, hardware registers, RAM map
; ============================================================================
.MEMORYMAP
  DEFAULTSLOT 0
  SLOTSIZE $8000
  SLOT 0 $8000
.ENDME

.ROMBANKSIZE $8000
.ROMBANKS 8

.EMPTYFILL $00

.SNESHEADER
  ID "SNES"
  NAME "THE HOLLOW CROWN     "
  SLOWROM
  LOROM
  CARTRIDGETYPE $02
  ROMSIZE $08
  SRAMSIZE $03
  COUNTRY $01
  LICENSEECODE $00
  VERSION $00
.ENDSNES

.SNESNATIVEVECTOR
  COP EmptyHandler
  BRK EmptyHandler
  ABORT EmptyHandler
  NMI VBlankHandler
  IRQ EmptyHandler
.ENDNATIVEVECTOR

.SNESEMUVECTOR
  COP EmptyHandler
  ABORT EmptyHandler
  NMI EmptyHandler
  RESET ResetHandler
  IRQBRK EmptyHandler
.ENDEMUVECTOR

; --- PPU / CPU registers ---
.DEFINE INIDISP     $2100
.DEFINE OBJSEL      $2101
.DEFINE OAMADDL     $2102
.DEFINE OAMADDH     $2103
.DEFINE BGMODE      $2105
.DEFINE BG1SC       $2107
.DEFINE BG3SC       $2109
.DEFINE BG12NBA     $210B
.DEFINE BG34NBA     $210C
.DEFINE BG1HOFS     $210D
.DEFINE BG1VOFS     $210E
.DEFINE BG3HOFS     $2111
.DEFINE BG3VOFS     $2112
.DEFINE VMAIN       $2115
.DEFINE VMADDL      $2116
.DEFINE VMDATAL     $2118
.DEFINE VMDATAH     $2119
.DEFINE CGADD       $2121
.DEFINE TM          $212C
.DEFINE TS          $212D
.DEFINE CGWSEL      $2130
.DEFINE CGADSUB     $2131
.DEFINE SETINI      $2133
.DEFINE APUIO0      $2140
.DEFINE APUIO1      $2141
.DEFINE APUIO2      $2142
.DEFINE NMITIMEN    $4200
.DEFINE MDMAEN      $420B
.DEFINE HDMAEN      $420C
.DEFINE RDNMI       $4210
.DEFINE HVBJOY      $4212
.DEFINE JOY1L       $4218

; --- Direct page variables (D = 0). All 16-bit slots. ---
.DEFINE Joy1Raw     $00
.DEFINE Joy1Prev    $02
.DEFINE Joy1Trig    $04
.DEFINE FrameCount  $06
.DEFINE GameMode    $08     ; 0 title, 1 explore, 2 boss, 4 victory, 5 dead
.DEFINE RoomID      $0A
.DEFINE FrameReady  $0C
.DEFINE ModeFresh   $0E
.DEFINE Tmp0        $10
.DEFINE Tmp1        $12
.DEFINE Tmp2        $14
.DEFINE Tmp3        $16
.DEFINE TextPtr     $18     ; 3 bytes ($18-$1A)
.DEFINE OAMIdx      $1C

.DEFINE PlayerX     $20
.DEFINE PlayerY     $22
.DEFINE PlayerVX    $24
.DEFINE PlayerVY    $26
.DEFINE PlayerDir   $28     ; 0 up 1 down 2 left 3 right
.DEFINE PlayerState $2A     ; 0 idle 2 light 3 heavy 4 roll 5 parry
.DEFINE StateTimer  $2C
.DEFINE InvulnTimer $2E
.DEFINE ParryTimer  $30
.DEFINE PlayerHP    $32
.DEFINE PlayerMaxHP $34
.DEFINE PlayerStam  $36
.DEFINE PlayerSoul  $38
.DEFINE WeaponID    $3A
.DEFINE PlayerLevel $3C
.DEFINE PlayerXP    $3E
.DEFINE AtkPower    $40
.DEFINE OnGround    $42
.DEFINE CrownAwake  $44
.DEFINE ParryCD     $46
.DEFINE StamTick    $48

; Entity table: 4 entries x 16 bytes
; +0 X +2 Y +4 HP +6 Poise +8 State +10 StaggerTimer/LungeDir +12 Type +14 AITimer
.DEFINE EntTable    $50

.DEFINE AliveCount  $90
.DEFINE ChestMask   $92
.DEFINE HitDmg      $94
.DEFINE HitPoise    $96
.DEFINE LoopA       $98
.DEFINE LoopB       $9A
.DEFINE LoopC       $9C
.DEFINE TileIdx     $9E
.DEFINE CandX       $A0
.DEFINE CandY       $A2
.DEFINE HurtDmg     $A4
.DEFINE BarX        $A6
.DEFINE BarY        $A8
.DEFINE BarCur      $AA
.DEFINE BarMax      $AC
.DEFINE BarTile     $AE
.DEFINE SprX        $B0
.DEFINE SprY        $B2
.DEFINE SprTile     $B4
.DEFINE SprAttr     $B6

.DEFINE OAMBuffer   $0200

.DEFINE BTN_B       $8000
.DEFINE BTN_Y       $4000
.DEFINE BTN_SELECT  $2000
.DEFINE BTN_START   $1000
.DEFINE BTN_UP      $0800
.DEFINE BTN_DOWN    $0400
.DEFINE BTN_LEFT    $0200
.DEFINE BTN_RIGHT   $0100
.DEFINE BTN_A       $0080
.DEFINE BTN_X       $0040
.DEFINE BTN_L       $0020
.DEFINE BTN_R       $0010
