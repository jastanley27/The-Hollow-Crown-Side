; ============================================================================
; THE HOLLOW CROWN - SPC700 boot uploader (hardened)
;
; Returns C=0 when the IPL upload and start handshake complete.
; Returns C=1 on timeout. Every wait is bounded so a missing/failed SPC700
; cannot hang the 65816 forever.
;
; NOTE: The currently embedded SPCBlob is still the v008 diagnostic tone
; payload. This uploader does NOT claim to be the final Chopin sequencer.
; ============================================================================
.SECTION "Audio" BANK 0 SLOT 0 FREE

InitSPC700:
  PHP
  SEP #$20
  REP #$10
  .ACCU 8
  .INDEX 16

  ; Wait for the SPC700 IPL's initial AA/BB handshake.
  LDY #$FFFF
InitSPC700_w1:
  LDA APUIO0
  CMP #$AA
  BEQ InitSPC700_w2_start
  DEY
  BNE InitSPC700_w1
  BRA InitSPC700_fail

InitSPC700_w2_start:
  LDY #$FFFF
InitSPC700_w2:
  LDA APUIO1
  CMP #$BB
  BEQ InitSPC700_begin
  DEY
  BNE InitSPC700_w2
  BRA InitSPC700_fail

InitSPC700_begin:
  LDX #$0200
  STX APUIO2
  LDA #$01
  STA APUIO1
  LDA #$CC
  STA APUIO0

  LDY #$FFFF
InitSPC700_w3:
  LDA APUIO0
  CMP #$CC
  BEQ InitSPC700_send_start
  DEY
  BNE InitSPC700_w3
  BRA InitSPC700_fail

InitSPC700_send_start:
  LDX #$0000
InitSPC700_send:
  LDA.L SPCBlob,X
  STA APUIO1
  TXA
  STA APUIO0
  LDY #$FFFF
InitSPC700_ack:
  CMP APUIO0
  BEQ InitSPC700_acknowledged
  DEY
  BNE InitSPC700_ack
  BRA InitSPC700_fail

InitSPC700_acknowledged:
  INX
  CPX #SPCBlobLen
  BNE InitSPC700_send

  ; Execute uploaded payload at $0200.
  LDX #$0200
  STX APUIO2
  STZ APUIO1
  LDA #SPCStartCmd
  STA APUIO0
  PLP
  CLC
  RTS

InitSPC700_fail:
  PLP
  SEC
  RTS

.ENDS
