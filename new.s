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