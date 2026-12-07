HyFedit stuff
;
;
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