;
;  new.s
;   stuff that is roughed out, not ready for production
;
;-------------------------------------------------------------------
;                 STR2B64  uses Z_MATH1,2,3,4 destroys A, X, Y
;
SZ2B64:         ; addr of sz string in Z_MATH1
   lda #5
   sta Z_MATH2    ; count chars, up to 5
   stz Z_MATH3    ; LLSB of 32 bit #
   stz Z_MATH3+1  ; LMSB
   stz Z_MATH4    ; MLSB
   stz Z_MATH4+1  ; MMSB
   ldy #0
SZB64SPCLP:
   lda (Z_MATH1),y
   beq   SZB64_ERR
   iny
   cmp #$20
   beq   SZB64SPCLP       ; skip over spaces
SZB64_MLOOP:
   lda (Z_MATH1),y
   beq   SZB64_DONE
   cmp #'_'          ; special case
   beq   SZB64_UND
   cmp #'/'          ; special case
   beq   SZB64_SLASH
   sec
   sbc #$30
   bmi   SZB64_ERR
   cmp #10
   bcc   SZB64_FOUND
   sec
   sbc #7
   cmp #10
   bmi   SZB64_ERR
   cmp #36
   bcc   SZB64_FOUND
   sec
   sbc #6
   cmp #36
   bmi   SZB64_ERR
   cmp #62
   bcs   SZB64_ERR
   bra   SZB64_FOUND
SZB64_UND:
   lda #62         
   bra SZB64_FOUND
SZB64_SLASH:
   lda #63
SZB64_FOUND:
   ldx #6
   clc
   adc Z_MATH3
SZB64_FLOOP:
   asl Z_MATH3
   rol Z_MATH3+1
   rol Z_MATH4
   rol Z_MATH4+1
   dex
   bne   SZB64_FLOOP
   dec Z_MATH2
   beq   SZB64_DONE
   iny
   bra SZB64_MLOOP
SZB64_DONE:             ; return Z_MATH3/4 with B64 #
   sec                  ; top two bits in Z_MATH4 free for other use
   rts
SZB64_ERR:
   clc     ; something wrong
   rts   
;
;
; ---------------------------------------------------------------------------------------------
;              5 digit B64 (30 bytes) to 5 characer hex.  alphabet is 0-9A-Za-z_/
;
B642SZ:    ; address to store string is in Z_MATH1
	         ; address of B64 encoded string in Z_MATH2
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