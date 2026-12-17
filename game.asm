; ============================================================================
; THE HOLLOW CROWN - player, combat (poise/parry/soul), enemies, Vaelen boss
; All routines: A/X/Y 16-bit on entry and exit.
; ============================================================================
.SECTION "Game" BANK 0 SLOT 0 FREE

InitPlayer:
  .ACCU 16
  .INDEX 16
  LDA #120
  STA PlayerX
  LDA #176
  STA PlayerY
  STZ PlayerVX
  STZ PlayerVY
  LDA #$0001
  STA PlayerDir
  STZ PlayerState
  STZ StateTimer
  STZ InvulnTimer
  STZ ParryTimer
  STZ ParryCD
  STZ StamTick
  LDA #100
  STA PlayerHP
  STA PlayerMaxHP
  STA PlayerStam
  LDA #25
  STA PlayerSoul
  STZ WeaponID
  LDA #$0001
  STA PlayerLevel
  STA OnGround
  STZ PlayerXP
  STZ CrownAwake
  LDA #18
  STA AtkPower
  RTS

; ----------------------------------------------------------------------------
AbsA:                          ; |A| (relies on N flag from the caller's last op)
  .ACCU 16
  BPL AbsA_ok
  EOR #$FFFF
  INC A
AbsA_ok:
  RTS

; ----------------------------------------------------------------------------
; Collision (player-sized 8x16 body; checks the four corners of the feet box)
; ----------------------------------------------------------------------------
SolidAt:                       ; Tmp0/Tmp1 = point. A = 1 solid, 0 free (flags set)
  .ACCU 16
  .INDEX 16
  JSR TileAtPoint
  CMP #$0003
  BEQ SolidAt_s
  CMP #$0004
  BEQ SolidAt_s
  CMP #$0006
  BEQ SolidAt_s
  CMP #$FFFF
  BEQ SolidAt_s
  CMP #$0005
  BNE SolidAt_f
  LDA AliveCount
  BNE SolidAt_s
SolidAt_f:
  LDA #$0000
  RTS
SolidAt_s:
  LDA #$0001
  RTS

CanMove:                       ; CandX/CandY. A = 0 free, 1 blocked. Preserves X,Y
  .ACCU 16
  .INDEX 16
  PHX
  PHY
  LDA CandX
  CLC
  ADC #$0001
  STA Tmp0
  LDA CandY
  CLC
  ADC #$0008
  STA Tmp1
  JSR SolidAt
  BNE CanMove_blk
  LDA CandX
  CLC
  ADC #$0006
  STA Tmp0
  JSR SolidAt
  BNE CanMove_blk
  LDA CandY
  CLC
  ADC #$000F
  STA Tmp1
  JSR SolidAt
  BNE CanMove_blk
  LDA CandX
  CLC
  ADC #$0001
  STA Tmp0
  JSR SolidAt
  BNE CanMove_blk
  PLY
  PLX
  LDA #$0000
  RTS
CanMove_blk:
  PLY
  PLX
  LDA #$0001
  RTS

TryMoveDir:                    ; move PlayerDir by 2px if free
  .ACCU 16
  .INDEX 16
  LDA PlayerDir
  ASL A
  TAY
  LDA PlayerX
  CLC
  ADC.W DirDX,Y
  STA CandX
  LDA PlayerY
  CLC
  ADC.W DirDY,Y
  STA CandY
  JSR CanMove
  BNE TryMoveDir_no
  LDA CandX
  STA PlayerX
  LDA CandY
  STA PlayerY
TryMoveDir_no:
  RTS

SideStep:                      ; boss arena: 2px left/right, clamped
  .ACCU 16
  .INDEX 16
  LDA PlayerDir
  CMP #$0002
  BNE SideStep_right
  LDA PlayerX
  SEC
  SBC #$0002
  CMP #$0014
  BCC SideStep_done
  STA PlayerX
  RTS
SideStep_right:
  LDA PlayerX
  CLC
  ADC #$0002
  CMP #$00D9
  BCS SideStep_done
  STA PlayerX
SideStep_done:
  RTS

RollStep:
  .ACCU 16
  .INDEX 16
  LDA GameMode
  CMP #$0002
  BEQ RollStep_side
  JSR TryMoveDir
  RTS
RollStep_side:
  JSR SideStep
  RTS

SideGravity:
  .ACCU 16
  .INDEX 16
  LDA OnGround
  BNE SideGravity_g
  LDA PlayerY
  CLC
  ADC PlayerVY
  STA PlayerY
  INC PlayerVY
  LDA PlayerY
  CMP #$00A0
  BCC SideGravity_g
  LDA #$00A0
  STA PlayerY
  STZ PlayerVY
  LDA #$0001
  STA OnGround
SideGravity_g:
  RTS

; ----------------------------------------------------------------------------
; Player update
; ----------------------------------------------------------------------------
UpdatePlayer:
  .ACCU 16
  .INDEX 16
  LDA InvulnTimer
  BEQ UpdatePlayer_t1
  DEC InvulnTimer
UpdatePlayer_t1:
  LDA ParryTimer
  BEQ UpdatePlayer_t2
  DEC ParryTimer
UpdatePlayer_t2:
  LDA ParryCD
  BEQ UpdatePlayer_t3
  DEC ParryCD
UpdatePlayer_t3:
  LDA PlayerState
  BEQ UpdatePlayer_idle
  JMP UpdatePlayer_action

UpdatePlayer_idle:
  INC StamTick
  LDA StamTick
  AND #$0001
  BNE UpdatePlayer_noRegen
  LDA PlayerStam
  CMP #100
  BCS UpdatePlayer_noRegen
  INC PlayerStam
UpdatePlayer_noRegen:
  ; R = parry
  LDA Joy1Trig
  AND #BTN_R
  BEQ UpdatePlayer_chkB
  LDA ParryCD
  BNE UpdatePlayer_chkB
  LDA #$0005
  STA PlayerState
  LDA #$0014
  STA StateTimer
  LDA #$0008
  STA ParryTimer
  LDA #$001E
  STA ParryCD
  JMP UpdatePlayer_post
UpdatePlayer_chkB:                         ; B = roll
  LDA Joy1Trig
  AND #BTN_B
  BEQ UpdatePlayer_chkY
  LDA PlayerStam
  CMP #18
  BCC UpdatePlayer_chkY
  SEC
  SBC #18
  STA PlayerStam
  LDA #$0004
  STA PlayerState
  LDA #$000C
  STA StateTimer
  LDA #$000E
  STA InvulnTimer
  JMP UpdatePlayer_post
UpdatePlayer_chkY:                         ; Y = light slash
  LDA Joy1Trig
  AND #BTN_Y
  BEQ UpdatePlayer_chkX
  LDA PlayerStam
  CMP #10
  BCC UpdatePlayer_chkX
  SEC
  SBC #10
  STA PlayerStam
  LDA #$0002
  STA PlayerState
  LDA #$000A
  STA StateTimer
  JMP UpdatePlayer_post
UpdatePlayer_chkX:                         ; X = heavy cleave
  LDA Joy1Trig
  AND #BTN_X
  BEQ UpdatePlayer_chkL
  LDA PlayerStam
  CMP #25
  BCC UpdatePlayer_chkL
  SEC
  SBC #25
  STA PlayerStam
  LDA #$0003
  STA PlayerState
  LDA #$0012
  STA StateTimer
  JMP UpdatePlayer_post
UpdatePlayer_chkL:                         ; L = Hollow Crown resonance (heal)
  LDA Joy1Trig
  AND #BTN_L
  BEQ UpdatePlayer_chkJump
  LDA PlayerSoul
  CMP #50
  BCC UpdatePlayer_chkJump
  LDA PlayerHP
  CMP PlayerMaxHP
  BCS UpdatePlayer_chkJump
  LDA PlayerSoul
  SEC
  SBC #50
  STA PlayerSoul
  LDA #$0001
  STA CrownAwake
  LDA PlayerHP
  CLC
  ADC #40
  CMP PlayerMaxHP
  BCC UpdatePlayer_hpok
  LDA PlayerMaxHP
UpdatePlayer_hpok:
  STA PlayerHP
  LDA #$0020
  STA InvulnTimer
UpdatePlayer_chkJump:
  LDA GameMode
  CMP #$0002
  BNE UpdatePlayer_topdown
  LDA Joy1Trig
  AND #BTN_A
  BEQ UpdatePlayer_side
  LDA OnGround
  BEQ UpdatePlayer_side
  STZ OnGround
  LDA #$FFF9
  STA PlayerVY
UpdatePlayer_side:
  LDA Joy1Raw
  AND #BTN_LEFT
  BEQ UpdatePlayer_sr
  LDA #$0002
  STA PlayerDir
  JSR SideStep
UpdatePlayer_sr:
  LDA Joy1Raw
  AND #BTN_RIGHT
  BNE UpdatePlayer_sright
  JMP UpdatePlayer_post
UpdatePlayer_sright:
  LDA #$0003
  STA PlayerDir
  JSR SideStep
  JMP UpdatePlayer_post
UpdatePlayer_topdown:
  LDA Joy1Raw
  AND #BTN_UP
  BEQ UpdatePlayer_d1
  STZ PlayerDir
  JSR TryMoveDir
UpdatePlayer_d1:
  LDA Joy1Raw
  AND #BTN_DOWN
  BEQ UpdatePlayer_d2
  LDA #$0001
  STA PlayerDir
  JSR TryMoveDir
UpdatePlayer_d2:
  LDA Joy1Raw
  AND #BTN_LEFT
  BEQ UpdatePlayer_d3
  LDA #$0002
  STA PlayerDir
  JSR TryMoveDir
UpdatePlayer_d3:
  LDA Joy1Raw
  AND #BTN_RIGHT
  BEQ UpdatePlayer_post
  LDA #$0003
  STA PlayerDir
  JSR TryMoveDir
  BRA UpdatePlayer_post

UpdatePlayer_action:
  CMP #$0004
  BNE UpdatePlayer_aAtk
  JSR RollStep
  JSR RollStep
  BRA UpdatePlayer_tick
UpdatePlayer_aAtk:
  CMP #$0002
  BNE UpdatePlayer_aHeavy
  LDA StateTimer
  CMP #$0006
  BNE UpdatePlayer_tick
  LDA #15
  STA HitPoise
  LDA AtkPower
  STA HitDmg
  JSR DoPlayerHit
  BRA UpdatePlayer_tick
UpdatePlayer_aHeavy:
  CMP #$0003
  BNE UpdatePlayer_tick
  LDA StateTimer
  CMP #$000A
  BNE UpdatePlayer_tick
  LDA #30
  STA HitPoise
  LDA AtkPower
  CLC
  ADC #10
  STA HitDmg
  JSR DoPlayerHit
UpdatePlayer_tick:
  DEC StateTimer
  BNE UpdatePlayer_post
  STZ PlayerState
UpdatePlayer_post:
  LDA GameMode
  CMP #$0002
  BNE UpdatePlayer_toppost
  JSR SideGravity
  RTS
UpdatePlayer_toppost:
  JSR CheckChest
  JSR CheckDoor
  RTS

; ----------------------------------------------------------------------------
CheckChest:
  .ACCU 16
  .INDEX 16
  LDA PlayerX
  CLC
  ADC #$0004
  STA Tmp0
  LDA PlayerY
  CLC
  ADC #$000C
  STA Tmp1
  JSR TileAtPoint
  CMP #$0007
  BNE CheckChest_no
  LDA RoomID
  ASL A
  TAY
  LDA.W RoomBits,Y
  AND ChestMask
  BNE CheckChest_no
  LDA.W RoomBits,Y
  ORA ChestMask
  STA ChestMask
  LDA PlayerXP
  CLC
  ADC #60
  STA PlayerXP
  JSR CheckLevelUp
  LDA PlayerHP
  CLC
  ADC #30
  CMP PlayerMaxHP
  BCC CheckChest_hp
  LDA PlayerMaxHP
CheckChest_hp:
  STA PlayerHP
  JSR LoadRoomMap
  SEP #$20
  .ACCU 8
  LDA #$0F
  STA INIDISP
  REP #$20
  .ACCU 16
CheckChest_no:
  RTS

CheckDoor:
  .ACCU 16
  .INDEX 16
  LDA AliveCount
  BNE CheckDoor_no
  LDA PlayerY
  CMP #$0010
  BCS CheckDoor_no
  LDA PlayerX
  CLC
  ADC #$0004
  SEC
  SBC #$0070
  CMP #$0020
  BCS CheckDoor_no
  INC RoomID
  LDA RoomID
  CMP #$0003
  BEQ CheckDoor_boss
  LDA #120
  STA PlayerX
  LDA #176
  STA PlayerY
  LDA #$0001
  JSR ChangeMode
  RTS
CheckDoor_boss:
  LDA #32
  STA PlayerX
  LDA #160
  STA PlayerY
  LDA #$0003
  STA PlayerDir
  LDA #$0001
  STA OnGround
  STZ PlayerVY
  LDA #$0002
  JSR ChangeMode
CheckDoor_no:
  RTS

CheckLevelUp:
  .ACCU 16
  .INDEX 16
  LDA PlayerLevel
  ASL A
  ASL A
  STA Tmp3
  LDA PlayerLevel
  ASL A
  ASL A
  ASL A
  ASL A
  ASL A
  CLC
  ADC Tmp3
  STA Tmp3
  LDA PlayerLevel
  ASL A
  ASL A
  ASL A
  ASL A
  ASL A
  ASL A
  CLC
  ADC Tmp3
  STA Tmp3                     ; threshold = level * 100
  LDA PlayerXP
  CMP Tmp3
  BCC CheckLevelUp_done
  SEC
  SBC Tmp3
  STA PlayerXP
  INC PlayerLevel
  LDA PlayerMaxHP
  CLC
  ADC #15
  STA PlayerMaxHP
  STA PlayerHP
  LDA AtkPower
  CLC
  ADC #3
  STA AtkPower
  BRA CheckLevelUp
CheckLevelUp_done:
  RTS

; ----------------------------------------------------------------------------
; Player attack resolution
; ----------------------------------------------------------------------------
HitTest:                       ; X = entity. carry set = inside the swing arc
  .ACCU 16
  .INDEX 16
  LDA EntTable+0,X
  SEC
  SBC PlayerX
  STA Tmp0
  LDA EntTable+2,X
  SEC
  SBC PlayerY
  STA Tmp1
  LDA PlayerDir
  CMP #$0002
  BCS HitTest_horiz
  LDA Tmp0
  JSR AbsA
  STA Tmp2                     ; lateral = |dx|
  LDA Tmp1
  STA Tmp3                     ; forward = dy (facing down)
  LDA PlayerDir
  BNE HitTest_fwd
  LDA Tmp3
  EOR #$FFFF
  INC A
  STA Tmp3                     ; facing up: forward = -dy
  BRA HitTest_fwd
HitTest_horiz:
  LDA Tmp1
  JSR AbsA
  STA Tmp2                     ; lateral = |dy|
  LDA Tmp0
  STA Tmp3                     ; forward = dx (facing right)
  LDA PlayerDir
  CMP #$0003
  BEQ HitTest_fwd
  LDA Tmp3
  EOR #$FFFF
  INC A
  STA Tmp3
HitTest_fwd:
  LDA Tmp2
  CMP #20
  BCS HitTest_miss
  LDA Tmp3
  CLC
  ADC #$0006
  CMP #$0025
  BCS HitTest_miss
  SEC
  RTS
HitTest_miss:
  CLC
  RTS

DoPlayerHit:
  .ACCU 16
  .INDEX 16
  LDX #$0000
DoPlayerHit_loop:
  LDA EntTable+8,X
  BEQ DoPlayerHit_next
  JSR HitTest
  BCC DoPlayerHit_next
  JSR ApplyHit
DoPlayerHit_next:
  TXA
  CLC
  ADC #$0010
  TAX
  CPX #$0040
  BNE DoPlayerHit_loop
  RTS

ReducePoise:                   ; A = poise damage, X = entity. carry set = broke
  .ACCU 16
  .INDEX 16
  STA Tmp3
  LDA EntTable+6,X
  SEC
  SBC Tmp3
  BEQ ReducePoise_break
  BCC ReducePoise_break
  STA EntTable+6,X
  CLC
  RTS
ReducePoise_break:
  LDA #$0003
  STA EntTable+8,X
  LDA #75
  STA EntTable+10,X
  LDA #80
  STA EntTable+6,X
  SEC
  RTS

ApplyHit:                      ; X = entity, HitDmg, HitPoise
  .ACCU 16
  .INDEX 16
  LDA PlayerSoul
  CLC
  ADC #10
  CMP #100
  BCC ApplyHit_soul
  LDA #100
ApplyHit_soul:
  STA PlayerSoul
  LDA EntTable+8,X
  CMP #$0003
  BEQ ApplyHit_double
  LDA HitPoise
  JSR ReducePoise
  BCC ApplyHit_dmg
ApplyHit_double:
  LDA HitDmg
  ASL A
  STA HitDmg
ApplyHit_dmg:
  LDA EntTable+4,X
  SEC
  SBC HitDmg
  BEQ ApplyHit_dead
  BCC ApplyHit_dead
  STA EntTable+4,X
  RTS
ApplyHit_dead:
  STZ EntTable+4,X
  STZ EntTable+8,X
  LDA EntTable+12,X
  CMP #$0002
  BEQ ApplyHit_boss
  LDA PlayerXP
  CLC
  ADC #40
  STA PlayerXP
  JSR CheckLevelUp
  RTS
ApplyHit_boss:
  LDA PlayerXP
  CLC
  ADC #250
  STA PlayerXP
  JSR CheckLevelUp
  LDA #$0004
  JSR ChangeMode
  RTS

; ----------------------------------------------------------------------------
; Enemies
; ----------------------------------------------------------------------------
UpdateEntities:
  .ACCU 16
  .INDEX 16
  STZ AliveCount
  LDX #$0000
UpdateEntities_loop:
  LDA EntTable+8,X
  BNE UpdateEntities_alive
  JMP UpdateEntities_next
UpdateEntities_alive:
  INC AliveCount
  CMP #$0003
  BNE UpdateEntities_active
  DEC EntTable+10,X
  BNE UpdateEntities_gonext
  LDA #$0001
  STA EntTable+8,X
  LDA #60
  STA EntTable+14,X
UpdateEntities_gonext:
  JMP UpdateEntities_next
UpdateEntities_active:
  LDA EntTable+12,X
  CMP #$0002
  BEQ UpdateEntities_isboss
  JSR HollowAI
  JMP UpdateEntities_next
UpdateEntities_isboss:
  JSR BossAI
UpdateEntities_next:
  TXA
  CLC
  ADC #$0010
  TAX
  CPX #$0040
  BEQ UpdateEntities_end
  JMP UpdateEntities_loop
UpdateEntities_end:
  RTS

TouchTest:                     ; A = x threshold, X = entity. carry set = touching
  .ACCU 16
  .INDEX 16
  STA Tmp3
  LDA EntTable+0,X
  SEC
  SBC PlayerX
  JSR AbsA
  CMP Tmp3
  BCS TouchTest_no
  LDA EntTable+2,X
  SEC
  SBC PlayerY
  JSR AbsA
  CMP #$000E
  BCS TouchTest_no
  SEC
  RTS
TouchTest_no:
  CLC
  RTS

EntContact:                    ; X = entity, HurtDmg. Handles parry / damage / death
  .ACCU 16
  .INDEX 16
  LDA ParryTimer
  BEQ EntContact_hurt
  STZ ParryTimer
  LDA #50
  JSR ReducePoise
  LDA PlayerSoul
  CLC
  ADC #25
  CMP #100
  BCC EntContact_ps
  LDA #100
EntContact_ps:
  STA PlayerSoul
  LDA #$0018
  STA InvulnTimer
  RTS
EntContact_hurt:
  LDA InvulnTimer
  BNE EntContact_ret
  LDA PlayerHP
  SEC
  SBC HurtDmg
  BEQ EntContact_die
  BCC EntContact_die
  STA PlayerHP
  LDA #$0028
  STA InvulnTimer
  RTS
EntContact_die:
  STZ PlayerHP
  LDA #$0005
  JSR ChangeMode
EntContact_ret:
  RTS

HollowAI:
  .ACCU 16
  .INDEX 16
  LDA EntTable+0,X
  CMP PlayerX
  BEQ HollowAI_doy
  BCC HollowAI_r
  DEC A
  BRA HollowAI_tx
HollowAI_r:
  INC A
HollowAI_tx:
  STA CandX
  LDA EntTable+2,X
  STA CandY
  JSR CanMove
  BNE HollowAI_doy
  LDA CandX
  STA EntTable+0,X
HollowAI_doy:
  LDA EntTable+2,X
  CMP PlayerY
  BEQ HollowAI_touch
  BCC HollowAI_d
  DEC A
  BRA HollowAI_ty
HollowAI_d:
  INC A
HollowAI_ty:
  STA CandY
  LDA EntTable+0,X
  STA CandX
  JSR CanMove
  BNE HollowAI_touch
  LDA CandY
  STA EntTable+2,X
HollowAI_touch:
  LDA #12
  JSR TouchTest
  BCC HollowAI_done
  LDA #12
  STA HurtDmg
  JSR EntContact
HollowAI_done:
  RTS

; Vaelen: walk -> telegraph (30f) -> lunge (22f) -> recover (40f); faster below 110 HP
BossAI:
  .ACCU 16
  .INDEX 16
  LDA EntTable+8,X
  CMP #$0006
  BNE BossAI_n6
  JMP BossAI_telegraph
BossAI_n6:
  CMP #$0007
  BNE BossAI_n7
  JMP BossAI_lunge
BossAI_n7:
  CMP #$0008
  BNE BossAI_walk
  JMP BossAI_recover
BossAI_walk:
  LDA EntTable+0,X             ; state 1: walk toward player
  CMP PlayerX
  BEQ BossAI_wk1
  BCC BossAI_wk2
  DEC A
  BRA BossAI_wk3
BossAI_wk2:
  INC A
BossAI_wk3:
  STA EntTable+0,X
BossAI_wk1:
  DEC EntTable+14,X
  BNE BossAI_wk4
  LDA #$0006
  STA EntTable+8,X
  LDA #30
  STA EntTable+14,X
BossAI_wk4:
  LDA #8
  STA HurtDmg
  JMP BossAI_touch
BossAI_telegraph:
  DEC EntTable+14,X
  BNE BossAI_tg1
  LDA #$0007
  STA EntTable+8,X
  LDA #22
  STA EntTable+14,X
  STZ EntTable+10,X            ; lunge direction: 0 = left
  LDA PlayerX
  CMP EntTable+0,X
  BCC BossAI_tg1
  LDA #$0001
  STA EntTable+10,X
BossAI_tg1:
  RTS
BossAI_lunge:
  LDA EntTable+10,X
  BEQ BossAI_lleft
  LDA EntTable+0,X
  CLC
  ADC #$0004
  CMP #$00D9
  BCS BossAI_lstop
  STA EntTable+0,X
  BRA BossAI_lt
BossAI_lleft:
  LDA EntTable+0,X
  SEC
  SBC #$0004
  CMP #$0014
  BCC BossAI_lstop
  STA EntTable+0,X
  BRA BossAI_lt
BossAI_lstop:
  LDA #$0001
  STA EntTable+14,X
BossAI_lt:
  DEC EntTable+14,X
  BNE BossAI_lc
  LDA #$0008
  STA EntTable+8,X
  LDA #40
  STA EntTable+14,X
BossAI_lc:
  LDA #22
  STA HurtDmg
  JMP BossAI_touch
BossAI_recover:
  DEC EntTable+14,X
  BNE BossAI_rc
  LDA #$0001
  STA EntTable+8,X
  LDA EntTable+4,X
  CMP #110
  BCC BossAI_fast
  LDA #100
  BRA BossAI_rset
BossAI_fast:
  LDA #55
BossAI_rset:
  STA EntTable+14,X
BossAI_rc:
  LDA #8
  STA HurtDmg
BossAI_touch:
  LDA #16
  JSR TouchTest
  BCC BossAI_bend
  JSR EntContact
BossAI_bend:
  RTS

.ENDS
