HyFedit stuff
;
;  JonasForth link
;  https://github.com/c2d7fa/jonasforth
;
;   ...and JonesForth
;  https://raw.githubusercontent.com/nornagon/jonesforth/master/jonesforth.S
;
;  CORDIC and related stuff
;https://www.quinapalus.com/efunc.html
;https://en.wikipedia.org/wiki/CORDIC#Related_algorithms
;https://6502.org/forum/viewtopic.php?t=7787
;
def_word "()" , "dumpreg", 0
    stz DFLAG
	jsr DUMPREG
	lda #$FF
	sta DFLAG
	jmp next
;
def_word "pbra", "pbranch", 0
PBRA:
    ldy #0
    lda (INSTPTR),y
    sta TEMP1
    iny
    lda (INSTPTR),y
    sta TEMP1+1
    ldy #0
	lda (TEMP1), y
	sta TEMP2       ; get offset currently pointed at
;	iny             ; second byte may not be necc 
;	lda (TEMP1),y   ; since unlikely to jump more than a page
;	sta TEMP2+1     ; inside a compiled word
	lda TEMP2
    ldx #INSTPTR  ; IP += offset
    jsr addwx
    jmp next
;

def_word "?pbra", "0pbranch", 0
0PBRA:
    jsr spull_2     ; get 'decision' in TEMP3
	lda TEMP3
    eor #$FF
	sta TEMP3
	lda TEMP3+1    ; and invert it
	eor #$FF
	sta TEMP3+1
	;
    ldy #0
    lda (INSTPTR),y
    sta TEMP1
    iny
    lda (INSTPTR),y
    sta TEMP1+1
    ldy #0
	lda (TEMP1), y
	sta TEMP2       ; get offset currently pointed at
    dec
	dec            ; subtract 2
    and TEMP3       ; and it with TEMP3
	sta TEMP2
	lda TEMP2
	inc
	inc
    ldx #INSTPTR    ; IP += offset...or 0 if was true.
    jsr addwx
    jmp next
;

hfe_draw_bline:
  lda HFE_BPTR
  sta TEMP0
  lda HFE_BPTR+1
  sta TEMP0+1
hfe_db_froma:
  jsr hfe_draw_col
  lda #'|'
  jsr WRITE_CHAR  
  WCRLF_np                      ; CRLF w/o push/pull of A 
  rts

hfe_draw_aline:                  ; draw two column line
   lda HFE_BPTR
   sta TEMP0
   lda HFE_BPTR+1
   sta TEMP0+1
   jsr hfe_draw_col
   ;
   lda HFE_APTR
   sta TEMP0
   lda HFE_APTR+1
   sta TEMP0+1
   jmp hfe_db_froma 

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
  lda FEFLAG
  and #$02
  beq hfe_dc_sk0
  lda #$0E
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
  beq hfe_dc_done                ; line is done
  cmp #$09                       ; and we can skip 
  beq hfe_dc_done                ; to next line.
  cmp #$1F
  bcc hfe_dc_spcsub              ; don't print non-printables
  cmp #$7F                       ;..there SHOULDN'T be any
  bcs hfe_dc_spcsub              ; but who knows....
hfe_dc_backwego:
  jsr WRITE_CHAR                 ; print char (or space)
  iny
  cpy HFECOL
  bne hfe_dc_waydone
  bra hfe_dc_loop0
hfe_dc_spcsub:
  lda #$20
  bra backwego  
             ; substitute spc for non-printables
hfe_dc_done:
  sty HFE_T1H                    ; swap around to calc extra spaces
  lda HFECOLS
  sec
  sbc HFE_T1H
  tay
  lda #$20
hfe_dc_loop1:
  jsr WRITE_CHAR                ; pad out rest of line
  dey
  bne  hfe_dc_loop1
 hfe_dc_waydone:
  rts

;
;

CLR_SCREENBUF:
;               clear screen buffer: 1024 bytes  (1 x 64 x 16 or 2 x 32 x 16 or 3 x 21 x 16 or 4 x 16 x 16)
;
    lda #4    ; for 4 x 256 bytes
    sta TEMP5                  
    lda #<SCRBUF
    sta TEMP0
    lda #>SCRBUF
    sta TEMP0 + 1    
clrscrbuf0:
    lda #$20
    ldy #0
clrscrbuf1:
    sta (TEMP0),y
    iny
	bne clrscrbuf1        
    inc TEMP0+1
    dec TEMP5
    bne clrscrbuf0
    rts
;
;
;
def_word "fedit", "fedit", 0
    jsr spull_0
    lda HFEBUF
    sta HFE_BPTR
    lda HFEBUF+1
    sta HFE_BPTR+1
    lda HFEROWS
    sta TEMP5
FEDIT_LP2:
    ldy #$FF
FEDIT_LP0:
    iny
    cpy HFECOLS
    beq FEDIT_EOL
    ;
    lda (TEMP1),y
    beq  FEDIT_CLDONE
    cmp #9
    beq  FEDIT_CLDONE
    ;
    sta (HFE_BPTR),y
    bra FEDIT_LP0
FEDIT_CLDONE:
    phy
    lda #$20
    sta (HFE_BPTR),y           ; print spc instead of \0
FEDIT_LP1:
    iny
    cpy HFECOLS                ; instead of hardcoded to #$40
    beq FEDIT_EOL               ; 12/6/26
    sta (HFE_BPTR),y
    bra FEDIT_LP1
FEDIT_EOL:
    lda #0
    dey
    sta (HFE_BPTR),y    
    lda HFE_BPTR
    clc
    adc HFECOLS
    bcc FEDIT_SK0
    inc HFE_BPTR+1
FEDIT_SK0:
    sta HFE_BPTR
    pla              ; from backed up Y
    inc
    clc
    adc TEMP1
    bcc FEDIT_SK1
    inc TEMP1+1
FEDIT_SK1:
    sta TEMP1
    dec TEMP5
    bne FEDIT_LP2
;
    jmp next
;



;
;  new.s
;   stuff that is roughed out, not ready for production
;
; ---------------------------------------------------------------------------------------------
;              5 digit B64 (30 bytes) to 5 characer hex.  alphabet is 0-9A-Za-z_/
;
B642SZ:              ; address to store string is in Z_MATH1
	                 ; address of B64 string in Z_MATH2
                     ; copy to Z_MATH3, Z_MATH4.  These must be sequential in memory
	                 ;    address at Z_MATH1 *must* have at least 5 bytes allocated
					 ;    either zero is already there, or this is an insert into larger string
	ldy #4
B642SZ_LP1:
	lda (Z_MATH2), y
	sta (Z_MATH3), y
	dey
	bne   B642SZ_LP1
B642SZ_LP3:
	ldy #5
	lda #0
	clc
B642SZ_LP2:
	lsr Z_MATH4+1
	ror Z_MATH4
	ror Z_MATH3+1
	ror Z_MATH3
	ror A
	dey
	bne   B642SZ_LP2
	lsr A
	lsr A
	clc
	adc #$30
	cmp #$3A
	bmi B642SZ_NEXT
	adc #7
	cmp #$5A
	bmi B642SZ_NEXT
    adc #$20
	cmp #$7A
	bmi B642SZ_NEXT
	cmp #$7B
	beq B642SZ_UND
	cmp #$7C
	bne B642SZ_ERR
	lda #'/'
	bra B642SZ_NEXT
B642SZ_UND:
    lda #'_'
B642SZ_NEXT:
	dey	
	sta (Z_MATH1), y
	bne B642SZ_LP3
B642SZ_END:
    sec
B642SZ_ERR:
    clc
    rts
;
;
;
;
;
s_next:
    .res 4                       ; reserved for Base64 vesion of 'next_'
	.byte <next, >next
s_last:
    .res 4
	.byte <LASTHEAP, >LASTHEAP   
s_temp1:
    .res 4
	.byte <TEMP1, 0
s_temp2:
    .res 4
	.byte <TEMP2, 0
s_temp3:
    .res 4
	.byte <TEMP3, 0
s_temp4:
    .res 4
	.byte <TEMP4, 0
