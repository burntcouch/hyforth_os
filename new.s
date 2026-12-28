;
;
; General experimental, new, or obviated stuff.
;
;  continued attempts at branch/?branch
;
;  Alternate scientific function versions
;     'peasant' multiplications
;     trig tables
;
;  Base64 encode/decode
;
;
;?branch bool not rp @ @ @ 2 - and rp @ @ + 2 + rp @ !
;
def_word "?pbra", "0pbranch", 0
   jsr PBRAne0
   jsr PBRAne1
   jmp next
   
PBRAne0:
jsr spull_2
eor #$FF      ; bool not
ldy #0
lda (RTPTR),y
sta TEMP1
iny
lda (RTPTR),y
sta TEMP1+1   ; rp @
ldy #0
lda (TEMP1),y
sta TEMP2
iny
lda (TEMP1),y
sta TEMP2+1     ; @
ldy #0
lda (TEMP2),y
sta TEMP1
iny
lda (TEMP2),y
sta TEMP1+1    ; @  ( or dup @)
rts

PBRAne1:
ldx #TEMP1
jsr decwx     ;
jsr decwx     ; 2 -
and TEMP3     ; and
ldx #TEMP2
jsr addwx
lda #2        ; 2 +
jsr addwx
lda TEMP2    
ldy #0        ; rp @ !
sta (RTPTR),y
iny
lda TEMP2+1
sta (RTPTR),y     
rts


;branch rp @ @ dup @ + rp @ !
;
def_word "pbra", "pbranch", 0
  jsr  PBRAne0    ; rp @ @ dup @
  lda TEMP1
  ldx #TEMP2   
  jsr addwx       ; +
  ldy #0
  sta (RTPTR),y
  iny
  lda TEMP2+1
  sta (RTPTR),y   ; rp @ !  
  jmp next  

;
;def_word "pbra", "pbranch", 0
;PBRA:
;  ldy #0
;  lda (INSTPTR),y
;  sta TEMP1
;  iny
;  lda (INSTPTR),y
;  sta TEMP1+1
;  ldy #0
;	lda (TEMP1), y
;	sta TEMP2       ; get offset currently pointed at
;	iny             ; second byte may not be necc 
;	lda (TEMP1),y   ; since unlikely to jump more than a page
;	sta TEMP2+1     ; inside a compiled word
;	lda TEMP2
;  ldx #INSTPTR  ; IP += offset
;  jsr addwx
;  jmp next
;

;def_word "?pbra", "0pbranch", 0
;0PBRA:
;  jsr spull_2     ; get 'decision' in TEMP3
;	lda TEMP3
;  eor #$FF        ; invert it
;	sta TEMP3
	;
;  ldy #0
;  lda (INSTPTR),y   ; rp @ @
;  sta TEMP1
;  iny
;  lda (INSTPTR),y
;  sta TEMP1+1
;  ldy #0          ; @
;	lda (TEMP1), y  ; get offset currently pointed at
;	sta TEMP2       
;  dec
;	dec            ; subtract 2
;  and TEMP3       ; and it with TEMP3
;	sta TEMP2
;	lda TEMP2
;	inc             ; add 2
;	inc
;  ldx #INSTPTR    ; IP += offset...or += 0 if was true.
;  jsr addwx
;  jmp next
;

;
;   'peasant' multiplication...scales to length
;
def_word "p*", "pmult16", 0
    ldy #Z_MATH1       ; 'x'
    jsr spull

    ldy #Z_MATH2       ; 'y'
    jsr spull
    stz TEMP0          ; extended bits for 'y'
    stz TEMP0+1
    stz Z_MATH3
    stz Z_MATH3+1
    stz Z_MATH4
    stz Z_MATH4+1
    lda Z_MATH1
    ora Z_MATH1+1
    beq   PMULTDONE    ; x = 0?
    lda Z_MATH2
    ora Z_MATH2+1
    beq   PMULTDONE    ; y = 0?
    lda Z_MATH2
    cmp #1
    bne   PMULTLP0     ; y = 1?
    lda Z_MATH2+1
    beq   PMULTONE2    
PMULTLP0:
    lda Z_MATH1   
    and #1
    beq  PMULTSK0     ; is x odd?  if not, skip adding to sum
    lda Z_MATH2
    clc
    adc Z_MATH3         ;  z = z + y
    sta Z_MATH3
    lda Z_MATH2+1
    adc Z_MATH3+1
    sta Z_MATH3+1
    lda TEMP0
    adc Z_MATH4
    sta Z_MATH4
    lda TEMP0+1
    adc Z_MATH4+1
    sta Z_MATH4+1
    ;
    lda Z_MATH1
    cmp #1
    beq  PMULTDONE    ; is x = 1?  then we're done
PMULTSK0:
    lsr Z_MATH1+1     ; x = x >> 1
    ror Z_MATH1
    asl Z_MATH2       ; y = y << 1
    rol Z_MATH2+1
    rol TEMP0
    rol TEMP0+1
    bra   PMULTLP0
PMULTONE2:           ; y = 1, so answer is x
    lda ZMATH1
    sta ZMATH3
    lda ZMATH1+1
    sta ZMATH3+1
    bra   PMULTDONE
PMULTDONE:
   ldy #Z_MATH4
   jsr spush
   ldy #Z_MATH3
   jsr spush
   jmp next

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
