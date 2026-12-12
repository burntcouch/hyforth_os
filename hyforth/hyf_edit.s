;----------------------------------------------------------------------
;
;  Patrick Struthers - October/November 2026
;
; *** hyf_edit.s
;
; HyFedit - screen editor for Hydra-16 / HyForth
;
; NOTES:  for now this is included at the tail of 'upper.s' in
;   the main hyforth build, but has a seperate ROM space 
;   at $F500 per the os_rom.cfg file.  May just add it to 
;   tail of core Forth OS ROM code after all...
;
;
.debuginfo
.setcpu "65C02"
;---------------------------------------------------------------------
;  macros in hyforth.s
;.macro WCRLF_np                 -- print CRLF, no push/pull of A
;.macro WCRLF                    -- print CRLF, p/p A
;.macro WSEQ_np  strlbl          -- print (strlbl) + \0, p/p Y only
;.macro WSEQ  strlbl             -- print (strlbl) + \0, p/p Y and A, w/CRLF
;.macro ANSI b1,b2,b3,b4,b5,b6   -- print up to six ANSI codes, p/p A
;
;.macro ERR_entry errmsg         -- macro to create errmsg entry
;.macro WERR errptr              -- write error using 
;
;---------------------------------------------------------------------
;  definitions in hyforth.s
;
; DEBUG := 1        ; enable inclusion of debug code
;
; INROM = $A000
;
; malloc stack and managed memory area
; both move downwards like other stacks
;
;MEMEND = $01FE            ; pointers DOWN from MEMEND+MEMSTK (store-and-decrement)
;MEMTOP = $8000            ; malloc allocates DOWN from MEMTOP
;
;INBUF = $0400             ; see stacks segment
;
;---------------------------------------------------------------------
;  HyFedit definitions
;
HFE_EOL = $00              ; end of line
HFE_EOR = $09              ; tab means end of row
HFE_HZC = $2D              ; for horizontal frame '-'
HFE_VTC = $7C              ; for vertical frame   '|'
;
;
;.segment "ZEROPAGE"
; **** hyforth.s ZP
;
;HFE_BPTR:   .res 2             ; pointer into 1K buffer      $C0
;HFE_CH:     .res 1             ; cursor horizontal           $C2
;HFE_CV:     .res 1             ; cursor vertical             $C3
;HFE_T0:     .res 1             ; reserved                    $C4
;HFE_T0H:    .res 1             ; reserved                    $C5
;HFE_T1:     .res 1             ; reserved                    $C6
;HFE_T1H:    .res 1             ; reserved                    $C7
;
;TEMP0:     .res 2             ;  DUMPREG                    $C8   
;TEMP8:     .res 2             ;  Hstring macro              $CA   
;TEMP9:     .res 2             ;  Imm                        $CC   
;MEMPTR:    .res 2             ;  malloc                     $CE   
;MEMLAST:   .res 2             ;  malloc                     $D0
;TIB:       .res 2             ; pointer to input buffer     $D2
;TIBEND:    .res 2             ; pointer to end of TIB       $D4
;DFLAG:     .res 1             ; debug flag                  $D6
;ERRFLAG:   .res 1             ; error type, 0 = none        $D7
;ERRPTR:    .res 2             ; ptr to mitigation/message   $D8
;TEMP1:     .res 2     ; first, COPYTORAM, MEMCPY            $F0
;TEMP2:     .res 2     ; second, COPYTORAM, MEMCPY           $F2
;TEMP3:     .res 2     ; third, COPYTORAM, MEMCPY            $F4
;TEMP4:     .res 2     ; fourth,                             $F6
;NXTTOK:    .res 2     ; next token in tib (INBUF)           $F8
;TEMP5:     .res 1     ;    WORDS, WFIND, MEMCPY             $FC
;TEMP6:     .res 1     ;    WORDS, DIGCONT, TEXTGET          $FD
;TEMP7:     .res 2     ;    AUTOLOAD                         $FE
;---------------------------------------------------------------------
;
;     hyforth.s buffers
;.segment "BUFFERS"
;
;   *** at $0400
;INBUF:
;      .res 256
;
;   *** at $0600
;MEMSTK:                      ; memory manager
;      .res 510
;      .res 2
;
;
;---------------------------------------------------------------------
;  hyforth.s starts at $0A00
;
;  space reserved for *stuff* at $0A06 to $0A25 or so
;
;HFE_RSV:           ; at $0A06
;HFECOLS:        ; offsets to data in RAM
;    .byte $40    ; 63 columns w/ $00 or $09 in rightmost
;    or $20 for two columns
;HFEROWS:
;    .byte $10    ; 16 rows
;    or $20 for two columns
;HFEBUF:
;    .res 2       ; addr to buffer
;             ideally, we would allocate 1K with 'malloc', then copy 
;             the address to HFEBUF in HyForth, then call HFE_COLD
;             ...or if buffer already got stuff, call HFE_WARM
;            
;   .res 6
;HFE_TITLE:
;    .byte "Generic ScreenX"
;    .byte 0, 0, 0, 0, 0, 0, 0    ; title of screen - zero terminated string, up to 12 chars incl \0
;
;---------------------------------------------------------------------
;
;    CONVENTION:  capitalized labels are called externally, lower case internally
;
HFE_WARM:
  lda #1                      ; set 'warm start' flag, HFE_T0H
  sta HFE_T0H
  bra hfe_warmover                    ; skip over next inst 
  
HFE_COLD:                     ; seldom needed.  Forth functions cover most of this.
  stz HFE_T0H
  stz HFE_CH                  ; set cursor position
  stz HFE_CV
hfe_warmover: 
  lda HFEBUF+1
  sta HFE_BPTR+1            
  lda HFEBUF                   ; find out where screen buffer is
  sta HFE_BPTR
  jsr  HFE_SCRINIT
  jsr  hfe_redraw

;hfe_parse:             ;   obviated for now
;hfe_getline:           ; since Forth parser does this

hfe_exit:    
  rts
;
; end of main HyFedit code
;
;-------------------------------------------
;   Screen Init
HFE_SCRINIT:
  lda FEFLAG
  and #$02
  beq   hfe_init_onecol 
  lda #$20
  sta HFECOLS
  sta HFEROWS
  bra   hfe_init_cont
hfe_init_onecol:
  lda #$40         ; 64 columns, including line ending
  sta HFECOLS
  lda #$10         ; 16 rows
  sta HFEROWS
hfe_init_cont:
  rts
  
;-------------------------------------------
;   Redraw
hfe_redraw:
  jsr  hfe_draw_dline                     ; draw top line
  jsr  hfe_draw_title                     ; draw title line
  jsr  hfe_draw_dline                     ; draw border 
  ldx #$10                               ; NOT HFEROWS.  Regardless of how many total rows, 
  lda #0                                  ;  we only draw 16 SETS of columns.
  sta HFE_T1                              ; for line #
hfe_re_lp0:
  lda FEFLAG
  and #$02
  beq   hfe_do_onecol
  jsr   hfe_draw_aline                    ; draw two columns
  bra   hfe_do_colcont
hfe_do_onecol:
  jsr   hfe_draw_bline                    ; draw one column
hfe_do_colcont:
  lda HFECOLS
  clc
  adc HFE_BPTR                           ; update pointer to get to
  sta HFE_BPTR  
  bcc   hfe_re_sk0                            ; next line.
  inc HFE_BPTR + 1
hfe_re_sk0:
  lda HFECOLS                             ; and increment 2nd column pointer also
  clc
  adc HFE_APTR                           ; update pointer to get to
  sta HFE_APTR  
  bcc  hfe_re_sk00                            ; next line.
  inc HFE_APTR + 1
hfe_re_sk00:
  lda HFE_T1                             ; for printed line count
  inc a                                  ; increment for next 
  sta HFE_T1
  dex
  bne  hfe_re_lp0
  jsr  hfe_draw_dline                     ; draw bottom line 
  rts
;
;  *** draw horizontal line
;
hfe_draw_dline:
  lda FEFLAG
  and #02
  beq   hfe_dd_onecol
  lda HFECOLS
  asl
  clc
  adc #9
  bra hfe_dd_colcont
hfe_dd_onecol:
  lda HFECOLS
  clc
  adc #5                              ; 5 for new width 12/6/26
hfe_dd_colcont:
  tax
hfe_ddloop:
  lda #'-'
  jsr WRITE_CHAR
  dex
  bne hfe_ddloop
  WCRLF_np                      ; CRLF w/o push/pull of A               
  rts
;
;  *** draw title line
;  
hfe_draw_title:
  lda #'|'
  jsr WRITE_CHAR
  lda FEFLAG
  and #02
  beq   hfe_dt_onecol
  ldy #24                     ; for new width 12/6/26
  lda HFECOLS                  ; 24 cols for two column version
  asl
  clc
  adc #6
  bra   hfe_dt_colcont  
hfe_dt_onecol:
  ldy #22                      ; for new width 12/6/26
  lda HFECOLS                  ; 24 cols for two column version
  clc
  adc #2
hfe_dt_colcont:
  tax
  lda #$20
hfe_dtloop0:
  jsr WRITE_CHAR
  dex
  dey
  bne hfe_dtloop0
  ;
  lda #$31              ; set color to red 
  sta Z_ANSI1
  lda #$33
  sta Z_ANSI1+1
  jsr ANSICOL         ; esc[31m
  ;
  ldy #0
  lda #>HFE_TITLE
  sta HFE_T0 + 1
  lda #<HFE_TITLE
  sta HFE_T0
hfe_dtloop1:
  lda (HFE_T0), y
  beq hfe_dtcon0
  jsr WRITE_CHAR
  iny
  dex
  bra hfe_dtloop1
hfe_dtcon0:
  stz Z_ANSI1         ; set color back to normal
  stz Z_ANSI1+1
  jsr ANSICOL         ; esc[0m
  lda #$20
hfe_dtloop2:
  jsr WRITE_CHAR
  dex
  bne hfe_dtloop2
  jsr WRITE_CHAR
  lda #'|'
  jsr WRITE_CHAR
  WCRLF_np                      ; CRLF w/o push/pull of A 
  rts
;
;  *** draw line from buffer
;  
hfe_draw_bline:
  phx
  lda HFE_BPTR
  sta TEMP0
  lda HFE_BPTR+1
  sta TEMP0+1
  ldx #0
hfe_db_froma:
  jsr   hfe_draw_col
  lda #'|'
  jsr WRITE_CHAR  
  WCRLF_np                      ; CRLF w/o push/pull of A
  plx
  rts

hfe_draw_aline:                  ; draw two column line
   phx
   lda HFE_BPTR          ; first column
   sta TEMP0
   lda HFE_BPTR+1
   sta TEMP0+1
   ldx #0
   jsr   hfe_draw_col
   ;
   inx                   ; now second column
   lda TEMP6
   pha
   stz TEMP6
   lda HFECOLS
   clc
   ldy #4
 hfe_da_lp0:
   rol
   rol TEMP6
   dey
   bne   hfe_da_lp0
   clc
   adc HFE_BPTR
   sta TEMP0
   lda TEMP6
   adc HFE_BPTR+1
   sta TEMP0+1
   pla
   sta TEMP6
   jmp   hfe_db_froma           ; use tailend of _bline, including plx
;
;     WOULD BE NICE, BUT...needed?
;
;hfe_draw_cline:              ; multicolumn version
;   phx
;   lda HFECOLS
;   asl
;   asl
;   asl
;   asl                      ; mult by 16
;   sta TEMP5                ; offset per column
;   
;hfe_dcl_lp0:
;   lda HFE_BPTR
;   sta TEMP0
;   lda HFE_BPTR+1
;   sta TEMP0+1   
   
hfe_draw_col:                  ; draw a column
  lda #'|'
  jsr WRITE_CHAR
  ;
  lda #$32              ; set color to green
  sta Z_ANSI1
  lda #$33
  sta Z_ANSI1+1
  jsr ANSICOL  
  ;
  txa                   ; x is zero for first col
  beq  hfe_dc_sk0
  tay
  lda #$10              ; but SHOULD mult times X in case 3+ columns
hfe_dc_yloop:
  dey
  beq  hfe_dc_sk0
  clc
  adc #$10
  bra  hfe_dc_yloop
hfe_dc_sk0:
  clc
  adc HFE_T1                     ; line #
  jsr WRITE_BYTE                 ; print it
  ;
  stz Z_ANSI1
  stz Z_ANSI1+1        ; and back to normal
  jsr ANSICOL  
  ;  
  lda #'>'
  jsr WRITE_CHAR
  
  ldy #0
hfe_dc_loop0:
  lda (TEMP0),y                ; if \0 or tab,
  beq   hfe_dc_done            ; line is done
  cmp #$09                     ; and we can skip 
  beq   hfe_dc_done            ; to next line.
  cmp #$1F
  bcc   hfe_dc_spcsub          ; don't print non-printables
  cmp #$7F                     ;..there SHOULDN'T be any
  bcs   hfe_dc_spcsub          ; but who knows....
hfe_dc_backwego:
  jsr WRITE_CHAR               ; print char (or space)
  iny
  cpy HFECOLS
  beq   hfe_dc_waydone
  bra   hfe_dc_loop0
hfe_dc_spcsub:                 ; substitute spc for non-printables
  lda #$20
  bra   hfe_dc_backwego            
hfe_dc_done:
  sty HFE_T1H                  ; swap around to calc extra spaces
  lda HFECOLS
  sec
  sbc HFE_T1H
  tay
  lda #$20
hfe_dc_loop1:
  jsr WRITE_CHAR                ; pad out rest of line
  dey
  bne  hfe_dc_loop1
 hfe_dc_waydone:                ; return, next column or end
  rts

;
;
;                 update a line on screen
;
;HFE_UPDATE:     ; obviated for now.  Look in version before 12/6/26 for full code             
;
;
;hfe_place_cur:   ; obviated for now.  Look in version before 12/6/26 for full code
;---------------------------------------------------
;
;   Forth heap subroutines  
;   
FECPY:                    ; copy a z-termed string from an addr in TEMP1
    ldy #0
    bra FECPYLP
FECPY_TOC:                      ; TOC copies from wrong place if CH is not zero
    ldy HFE_CH                  ;   FIX FIX FIX
    lda TEMP1                   ; 12/7/26 
    sec
    sbc HFE_CH
    bcs  FECPYLP
    dec TEMP1+1
FECPYLP:                         ; assumes zero term'd string
    jsr DUMPREG
    
    lda (TEMP1),y
    sta (TEMP2),y
    beq FEADDEND
    tya
    inc
    inc                         
    cmp HFECOLS                  ; max of HFECOLS chars, rest trunc'd off
    beq FEADDEND                 ; this will be fixed for something more flexible
    iny
    bra FECPYLP
FEADDEND:
    iny
    lda #0
    sta (TEMP2),y                ; write zero at end of line
    dey
    sty TEMP1                   ; this is the ending column position, not the length
    stz TEMP1+1
    rts 
;  
;    
FELIN:           ; CALC ROW ADDRESS IN BUFFER, from TEMP2, ends up in TEMP2
    phy
    stz TEMP2+1
    lda TEMP2
    beq   FELIN_END
    ldy #5                   ; start with 32, single col will be 64
    lda FEFLAG
    and #$02
    bne   FELIN_TWOCOL
    iny
FELIN_TWOCOL:
    clc
FELIN_SHIFLOOP:
    rol TEMP2
    rol TEMP2+1
    dey
    bne  FELIN_SHIFLOOP
FELIN_END:
    lda TEMP2
    clc
    adc HFEBUF
    sta TEMP2
    lda TEMP2+1
    adc HFEBUF+1
    sta TEMP2+1
    ply
    rts
    
;
HFE_END:
;
; end of hyf_edit.S
;