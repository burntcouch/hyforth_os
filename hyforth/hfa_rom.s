;
;
;  hfa_rom.s
;
;  ROM image for HyForth assembler tables and subroutines
;
;   loaded from 'prom1.s' for now on ROM bank 1 (12/3/2026)
;
;
HFA_ROM:
HFA_CODE:
;
;  for the "{_asz&" Forth word
;   
FA_ASZ_SZERR:
    stz TEMP1+1
    lda #$FF
    sta TEMP1        ; return $00FF if no valid addr mode
    jmp this

FA_ASZ2AM:           ; address string to address mode  - TEMP4 has address, will return mode
    ldy #0
    lda (TEMP4),y
    tax
    iny
    lda (TEMP4),y
 ;   beq  FA_ASZ1       ; zero term, done
    cmp #$30
    bmi  FA_ASZ1       ; ..or anything less than ASCII 0
 ;
    ldy #0                  ; has two chars
    sta TEMP4+1             ; stash A here
FA_ASZ2LP:
    txa
    cmp FA_amtable2,y
    beq FA_ASZ2_NXT
    iny
    iny
    iny
FA_ASZ2_ychk:
    cpy #FA_xamtablen2
    beq FA_ASZERR
    bra FA_ASZ2LP
FA_ASZ2_NXT:
    iny
    lda TEMP4+1            ; get A back
    cmp FA_amtable2, y
    beq FA_ASZ2_found
    iny
    iny
    bra FA_ASZ2_ychk
FA_ASZ2_found:
    iny
    lda FA_amtable2,y
    sta TEMP4
    bra FA_ASZDONE
;  
FA_ASZ1:                   ; is it a digit so RMB/SMB/BBR/BBS?
    txa
    sec
    sbc #$30
    bmi  FA_ASZERR        ; not anything we can use
    cmp #8
    bpl  FA_ASZNOTDIG     ; not a digit 0-7
    inc                   ; shift to upper nybble, add one
    asl
    asl
    asl
    asl
    sta TEMP4
    bra FA_ASZDONE        ; mode will be $10-$80 depending on 0-7 digit.  REMEMBER to fix when adding to base op!
FA_ASZNOTDIG:
    ldy #0
FA_ASZ1LP:
    txa
    cmp   FA_amtable1,y
    beq    FA_ASZ1_found
    iny
    iny
    cpy #FA_xamtablen1
    beq  FA_ASZERR
    bra  FA_ASZ1LP
FA_ASZ1_found:
    iny
    lda   FA_amtable1,y
    sta TEMP4
FA_ASZDONE:
    stz TEMP4+1
    sec             ; found something
    rts
    
FA_ASZERR:          ; oops
    clc
    rts
;
;  SYD_LOOP2, core of system and user symbol dump
;
;  used by "{_ssyd" and "{_usyd"
;
SYD_LOOP2: 
    lda #7
    sta TEMP5              ; count columns
SYD_LOOP1:
    ldy #0
SYD_LOOP0:
    lda (TEMP1),y
    beq SYD_END
    jsr WRITE_CHAR
    iny
    cpy #5
    bne SYD_LOOP0
    lda #$20
    jsr WRITE_CHAR
    lda (TEMP1),y
    beq SYD_ONE
    iny
    iny
    lda (TEMP1),y
    jsr WRITE_BYTE
    dey
    lda (TEMP1),y
    jsr WRITE_BYTE
    iny
    bra SYD_TWO
SYD_ONE:
    iny
    lda (TEMP1),y
    jsr WRITE_BYTE
    lda #$20
    jsr WRITE_CHAR
    jsr WRITE_CHAR
SYD_TWO:
    lda #$20
    jsr WRITE_CHAR
    iny
    tya
    clc
    adc TEMP1
    sta TEMP1
    bcc SYD_SK0
    inc TEMP1+1
SYD_SK0:    
    dec TEMP5
    beq SYD_NEXTLN
    lda #'|'
    jsr WRITE_CHAR  
    lda #$20
    jsr WRITE_CHAR   
    bra  SYD_LOOP1
SYD_NEXTLN:
    WCRLF
    bra SYD_LOOP2
SYD_END:
    WCRLF
    jmp next
;   
;

; ( bop am -- f len op ) 
;
;def_word "{_bop&", "fabaseopscan"

FA_BOP:
    jsr spull_2    ; address mode in TEMP3
    stz TEMP3+1

    jsr spull_1    ; base op in TEMP2 for now
    stz TEMP2+1
    lda TEMP3   

    cmp #$10
    bpl FA_SEQLJMP   ; if baseop is RMB/SMB/BBR/BBS then
    beq FA_SEQLJMP   ; can skip over most of this.
    
    lda #<FA_ops
    sta TEMP1
    lda #>FA_ops
    sta TEMP1+1
    lda DELIM
    sta TEMP3+1    ; backup DELIM
    lda #3
    sta DELIM
    stz TEMP4     ; will store family #
    stz TEMP4+1   ; will store family op, then final op
    ldy #0           ; count offset through family list
    lda FA_ops, y    ; store base family op
    sta TEMP4+1
FA_BOPLP0:
;jsr DUMPREG          ;  $20D5
    lda TEMP1
    sta TEMP5
    lda TEMP1+1
    sta TEMP6
    jsr   BINAMPD    ; base op will be in TEMP2, opaddr in TEMP1, offset if found TEMP1
                   ; if none found TEMP1 = $FF MSB + offset LSB to next table
;jsr DUMPREG          ;  $20DC
    ldy TEMP1        ; save offset
    inc TEMP4        ; inc fam #
    lda TEMP4         
    cmp #(FA_FAMCNT+1)  ; done with all of them?
    beq   FA_BNOFAM  ; none there, skip down to 'exceptions' in ad-mode list
    lda TEMP1+1
    bmi   FA_NOTFAM   ; if $FF, skip down and continue loop
                    ; else FOUND
    bra   FA_FAMFOUND  ; skip down to finish

FA_SEQLJMP:
    jmp FA_BSEQOP
    
FA_NOTFAM:
    lda TEMP6
    sta TEMP1+1
    tya
    clc
    adc TEMP5
    sta TEMP1
    bcc  FA_BSK0
    inc TEMP1+1
FA_BSK0:
    ldy #0
    lda (TEMP1),y      ; get next base op
    sta TEMP4+1       ; save fer later
    bra FA_BOPLP0
  
FA_FAMFOUND:          ; now look up family base op in addr mode table
    dec TEMP4
    lda TEMP4      
    cmp #3            ; check fam#, is it more or less than 3?
    bpl FA_BSK1
    beq FA_BSK1
                      ; family 0,1,2 just have 1 address mode
    lda TEMP2         ; so we already have the correct op code
    sta TEMP4+1       ; save it.
    lda TEMP4
    beq   FA_BSKSINGLE   ; single byte instruction for fam 0
    cmp #1
    beq   FA_BJSR       ; it's JSR, fam 1
    lda #2            ; else it's a branch, fam 2
    bra   FA_BSK2
FA_BJSR:
    lda #3
    bra   FA_BSK2
FA_BSKSINGLE:
    lda #1
FA_BSK2:
    sta TEMP2              ; store length
    bra   FA_BSK2END
    
FA_BSK1:                  ; now lookup address mode
    ldx  #0               ; 'normal' families
    bra   FA_BAAMLKLP
FA_BNOFAM:
    ldx #(FA_anofam-FA_addr)   ; exceptions
    lda #$0F
    sta TEMP4          ; exceptions are family 'F'
    lda TEMP2
    sta TEMP4+1        ; and we are match base code, not family code
FA_BAAMLKLP:
;jsr   DUMPREG                ; $213D
    lda FA_addr,x    
;jsr DUMPREG                  ; $2143
    beq   FA_BOPERR
    cmp TEMP4+1             ; match fam base, NOT mn base  (except for exceptions, bwahah)
    beq   FA_BNXT0           ; go here if found?
    txa
    clc
    adc #FA_AMRLEN      ; FA_AMRLEN is row width
    tax
    bra   FA_BAAMLKLP
    
FA_BNXT0:
    inx                  ; cuz they are offset 1-14 in row, not 0
    txa
    clc
    adc TEMP3            ; add address mode code
    tax
    lda FA_addr,x        ; get offset code for op
    cmp #$FF   
;jsr DUMPREG              ; $215F
    beq FA_BOPERR
    sta TEMP4+1            ; store offset and continue
    clc
    adc TEMP2
    sta TEMP4+1
    bra FA_BNXT1
    
FA_BSEQOP:            ; for RMB/SMB/BBR/BBS
    lda #$F0
    sta TEMP4         ; family # is $F0
    clc
    adc TEMP3        ; address mode for these is $10-$80 -> $00 - $70
    clc
    adc TEMP2        ; add base op ($07, $87, $0F, $8F)
    sta TEMP4+1      ; op code
    stz TEMP1+1      ; zero out fer later
    stz TEMP2+1
    lda TEMP2
    and #$08
    beq FA_BSK4      ; is this BBR/BBS?
    inc TEMP4        ; yes. family is $F1
FA_BSK4:
    lda #2
    sta TEMP2         ; length for all is 2   
;jsr DUMPREG
    bra   FA_BSK2END
FA_BNXT1:
    stz TEMP1+1
    stz TEMP2+1
                  ; get # bytes of inst in TEMP2
    lda TEMP3    ; address mode?
    cmp #8
    bpl   FA_BNXT2     ; more than...
    beq   FA_BNXT2    ; or equal to 8?  3 bytes per inst
    lda #2
    bra   FA_BNXT3
FA_BNXT2:
    lda #3
FA_BNXT3:
    sta TEMP2
FA_BSK2END:
    lda TEMP4 
    sta TEMP1
    jsr spush_0     ; push family#   
    lda TEMP4+1
    sta TEMP1
    jsr spush_0     ; push opcode
    jsr spush_1     ; push length of inst
    lda TEMP3+1
    sta DELIM      ; restore previous DELIM
    sec           ; all is good
    jmp next
    
FA_BOPERR:
    clc
    lda #$FF
    sta TEMP1
    sta TEMP1+1
    jmp this
;

; ( addr -- opa ) 
;
;def_word "{_opa&", "faopasscan"

FA_OPA:
    jsr spull_0     ; addr in TEMP1
    stz TEMP5       ; count digits
    stz TEMP2+1
    ldy #$FF
FA_OPASSLP:
    iny
    lda (TEMP1),y
    beq FA_OPASNOT         ; end of string?  nuthin
    cmp #$20
    bne FA_OPASSLP
FA_OPASLP:
    iny
    lda (TEMP1),y
    beq FA_OPASNOT
    cmp #$20
    beq FA_OPASLP    
    sec
    sbc #$30
    bmi FA_OPASNOT         ; error, not good number
    cmp #$0A
    bmi FA_OPASFOUND
    sec
    sbc #7
    cmp #$10
    bmi FA_OPASFOUND
    bra FA_OPASNOT        ; error, not good char
FA_OPASFOUND:
    pha
    sta TEMP6
    lda TEMP5
    ror
    bcc FA_OPSKIPPUSH
    lda TEMP2
    asl
    rol
    rol
    rol
    clc
    adc TEMP6
    sta TEMP2
    phy
    jsr spush_1
    ply
FA_OPSKIPPUSH:
    pla
    sta TEMP2
    inc TEMP5
    bra FA_OPASLP
FA_OPASNOT:
    jmp next
;


;

; remove (lose) last symbol
;def_word "{_su-", "symrmv", 0

FA_SURMV:
    lda U_PREV
    ora U_PREV+1
    beq   SUMIN_NONE
    lda U_PREV
    sta U_LAST
    sta TEMP1
    lda U_PREV+1
    sta U_LAST+1
    sta TEMP1+1
    stz U_PREV
    stz U_PREV+1
SUMIN_DONE:
    ldy #0
    tya
    sta (TEMP1),y
    iny
    sta (TEMP1),y
SUMIN_NONE:
    jmp next
;
; add symbol
;
;def_word "{_su+", "symadd", 0
;
FA_SUADD:
    jsr token                  ; get first token
    ldy #0
    lda (NXTTOK),y
    beq    SUADD_NOJMP          ; nothing to do
    tax        ; get length, use later
    lda U_LAST+1
    sta U_PREV+1
    sta TEMP2+1    
    lda U_LAST                ; get next address
    sta U_PREV
    sec
    sbc #1
    sta TEMP2

    bcs  SUADD_SK0
    dec TEMP2+1
SUADD_SK0:   
    lda #$20
    sta (NXTTOK), y           ; clear length (may be unnecc.)
    iny
SUADD_LOOP:
    lda (NXTTOK), y        
    sta (TEMP2), y          ; else store it
    lda #$20
    sta (NXTTOK), y        ; and copy a space whar it come from
    iny                    
    cpy #6                
    beq  SUADD_CPYDONE     ; if we've copied 5 chars, that's it
    dex                    ; count down length                        
    bne SUADD_LOOP         ; other wise get another
SUADD_SHORT:        
    lda #'_'               ; pad with underlines
    sta (TEMP2), y
    iny
    cpy #6
    bne SUADD_SHORT
SUADD_CPYDONE:
    phy
    jsr spull_0                 ; address to store.  if TEMP1+1 == 0, single byte
    ply
    lda TEMP1+1

    bne SUADD_WORD
    lda #0                ; mark as single byte
    sta (TEMP2),y
    iny
    lda TEMP1
    sta (TEMP2),y
    bra SUADD_NXTADDR
    
SUADD_NOJMP:
    lda #$20
    sta (NXTTOK), y 
    jmp SUADD_NONE        
    
SUADD_WORD:
    lda #1                ; mark as word
    sta (TEMP2),y
    iny
    lda TEMP1             ; LSB
    sta (TEMP2),y
    iny
    lda TEMP1+1           ; MSB
    sta (TEMP2),y
SUADD_NXTADDR:
    tya
    dey
    clc
    adc U_LAST
    sta U_LAST
    sta TEMP2
    bcc  SUADD_SK2
    inc U_LAST+1
SUADD_SK2:
    lda U_LAST+1
    sta TEMP2+1
    lda #0
    tay
    sta (TEMP2),y    ; store zeros at end to mark end of list
    iny
    sta (TEMP2),y
    jsr spush_1
SUADD_NONE:
    jmp next
;
;
;
;
FABTESTSTR:
    .byte "This is a test."
    .byte 0
;
;  end of HFA_CODE
;
;
HFA_LIBS:
;
;  START of FASM binary library
;
LT_FASMB:
.byte "FASM_B"
.byte 0
.byte "B"
.byte >fasmb
.byte <fasmb
fasmb:
;
.byte 8          ; length of name
.byte "FAB_test"
     .byte $89
     .byte 0
     WCRLF
     ldy #0
     lda #<FABTESTSTR
     sta TEMP1
     lda #>FABTESTSTR
     sta TEMP1+1
FABBLP0:
     lda (TEMP1),y
     beq FABBDUN
     jsr WRITE_CHAR
     iny
     bra FABBLP0
FABBDUN:
     WCRLF
     jmp next
.byte 0, 0
;
;  system symbol table  (on appropriate bank)
;
;def_word "{_ssy@", "ssytblget", 0
.byte 6
.byte "{_ssy@"
.byte $89
.byte 0
    lda #<FA_SYMBOLS
    sta TEMP1
    lda #>FA_SYMBOLS
    jmp keeps
.byte 0, 0
;
;  user symbol list
;
.byte 6
.byte "{_usyd"
.byte $89
.byte 0
    lda U_SYMBOLS
    sta TEMP1
    lda U_SYMBOLS+1
    sta TEMP1+1
    jmp SYD_LOOP2
.byte 0, 0
;
;  system symbol list
;    
;def_word "{_ssyd", "ssymdump", 0
.byte 6
.byte "{_ssyd"
.byte $89
.byte 0
    lda #<FA_SYMBOLS
    sta TEMP1
    lda #>FA_SYMBOLS
    sta TEMP1+1
    jmp SYD_LOOP2
.byte 0,0
;
;  opcode family table
;
;def_word "{_ops@", "faopsget", 0
.byte 6
.byte "{_ops@"
.byte $89
.byte 0
    lda #<FA_ops
    sta TEMP1
    lda #>FA_ops
    jmp keeps                   ; 'keeps' includes sta TEMP1+1 / jsr spush_0 / jmp next
.byte 0,0
;
;  opcode address mode table
;
;def_word "{_adm@", "faadmget", 0
.byte 6
.byte "{_adm@"
.byte $89
.byte 0
   ; NEED BANK CHECK HERE
   ;
    lda #<FA_addr
    sta TEMP1
    lda #>FA_addr
    jmp keeps
.byte 0,0
;
;  mnemonic string addr from DISASM
;
;def_word "{_mnsz@", "famnszget", 0
.byte 7
.byte "{_mnsz@"
.byte $89
.byte 0
    lda #<MNEMONIC_STR
    sta TEMP1
    lda #>MNEMONIC_STR
    jmp keeps
.byte 0,0
;
;  mnemonic offset table addr from DISASM
;
;def_word "{_mno@", "famnoget", 0
.byte 6
.byte "{_mno@"
.byte $89
.byte 0
    lda #<MN_OFFSETS
    sta TEMP1
    lda #>MN_OFFSETS
    jmp keeps
.byte 0,0
;

; ( mnsa sn -- off )
;def_word "{_m2s&", "fam2samp", 0    ; returns offset in mn vs memory 
.byte 6
.byte "{_m2s&"
.byte $89
.byte 0
    lda #3
    sta TEMP3       ; length
    jsr spull_1     ; TEMP2 has addr of search string
ASCANL0:
    jsr spull_0     ; TEMP1 has address of DISASM mnemonic string
    jsr INSTR
    jsr spush_1       ; push TEMP2 on DS, found
    jmp next
.byte 0,0
;
;         return hex address mode from string
; ( amasz -- am )
;
;def_word "{_asz&", "faaszamp", 0
.byte 6
.byte "{_asz&"
.byte $89
.byte 0
    ldy #TEMP4           ;address of string, zero or space term'd
    jsr  spull
    jsr FA_ASZ2AM
    bcc FA_ASZ_SZERRJMP
    ldy #TEMP4
    jsr  spush
    jmp  next

FA_ASZ_SZERRJMP:
    jmp FA_ASZ_SZERR
.byte 0,0
;
; ( bop am -- f len op ) 
;
;
;def_word "{_bop&", "fabaseopscan", 0
.byte 6
.byte "{_bop&"
.byte $89
.byte 0
    jmp FA_BOP
.byte 0,0
;
; ( addr -- opa ) 
;
;def_word "{_opa&", "faopasscan", 0
.byte 6
.byte "{_opa&"
.byte $89
.byte 0
    jmp FA_OPA
.byte 0,0
;
;
;def_word "{_su+", "symadd", 0
.byte 5
.byte "{_su+"
.byte $89
.byte 0
    jmp FA_SUADD
.byte 0,0
;
; remove (lose) last symbol
;def_word "{_su-", "symrmv", 0
.byte 5
.byte "{_su-"
.byte $89
.byte 0
    jmp FA_SURMV
.byte 0,0
;
;  symbol table stuff
;def_word "{_xsu", "symclr", 0
.byte 5
.byte "{_xsu"
.byte $89
.byte 0
    lda U_SYMBOLS+1
    sta U_LAST+1
    sta TEMP1+1
    lda U_SYMBOLS
    sta U_LAST
    sta TEMP1
    stz U_PREV
    stz U_PREV+1
    jmp SUMIN_DONE
.byte 0,0
;
.byte "END"                  ; required to end library!
fasmb_end:
;
;  END of FASM binary library
;
;  START of FASM compiled word library
;
LT_FASM:
.byte "FASM"
.byte 0
.byte "C"
.byte >fasm
.byte <fasm
fasm:
.byte "cr q^Loading Fasm...^ .psz xR"
.byte 0
.byte "var {fabk} 1 c@ swap !"                   ; HFA bank # variable
.byte 0
.byte "var {org} drop"                      ; origin addr of program
.byte 0
.byte "var {curr} drop"                     ; current code append pointer
.byte 0
.byte "var {fat1} drop"                     ; temp variable 1 for fasm
.byte 0
.byte "var {fat2} drop"                     ; temp variable 2 for fasm
.byte 0
.byte ": +{curr} {curr} @ + {curr} ! ;"                  ; advance {curr} by n
.byte 0
.byte ": !{curr} {curr} @ c! 1 +{curr} ;"               ; save byte at {curr} and advance 1
.byte 0
.byte ": !w{curr} {curr} @ ! 2 +{curr} ;"               ; save word at {curr} and advance 2
.byte 0
.byte ": {_new lit [ $9000 , ] dup {org} ! {curr} ! ;"   ; clear {org} and {curr}
.byte 0
.byte ": {_run {org} @ xjsr ;"                           ; run a loaded program (it had better end with RTS)
.byte 0
.byte ": {_list {org} @ 1 dump ;"                        ; list loaded program
.byte 0
.byte ": {_dis {org} @ lit [ 10 , ] disasm ;"                        ; disasm on loaded program
.byte 0
.byte ": {_ip0a {_mnsz@ pad@ @ 3 + 3 insz ;"             ; pass 0a - lookup offset from mnemoic string ( -- off )
.byte 0
.byte ": {_ip0b {_mno@ bin& ;"                       ; pass 0b - lookup base op code from offset ( off -- bno )
.byte 0
.byte ": {_ip0c pad@ @ 6 + {_asz& {_bop& dup {fat1} ! ;"   ; pass 0c - lookup addr mode from mode string ( bno -- bno am )
.byte 0
.byte ": {_ip0d pad@ @ 3 + {_opa& ;"                      ; pass 0d - lookup final op code from mode and base op ( bno am -- op len fam )
.byte 0
.byte ": {_ip& xS {_ip0a {_ip0b {_ip0c dup 2 = if {_ip0d swap drop swap else dup 3 = if {_ip0d rot drop rot else drop endif endif ;"  
            ; ***process parm list, collapse and rearrange to load  ( op len fam -- op p0 p1 fam )
.byte 0
.byte ": {_ld+ {fat1} @ 0 do !{curr} loop ;"             ; load to memory (assumes parms and op code in order on stack) ( op p0 p1 fam -- fam )
.byte 0
.byte ": {_sylk& {_ssy@ dup rot rot 5 bins& + dup 5 + c@ dup 0= if swap 6 + c@ else swap 6 + @ endif ;"
.byte 0                                                 ; lookup address corr to symbol + length   ( s5addr -- len saddr )
.byte " xR xS xpad "
.byte 0
.byte 0,0
;
FA_OPLOOKUP:                                     ; about 263 bytes as of 11/20/26
;
; ADDRESS MODES
;  0 - A            A  -(1)
;  1 - #            n  -(2)
;  2 - (zp, x)      ix -(2)
;  3 - (zp), y      iy -(2)
;  4 - (zp)         iz -(2)
;  5 -  zp          z  -(2)
;  6 -  zp, x       zx -(2)
;  7 -  zp, y       zy -(2)
;  8 -  a, y        ay -(3)
;  9 -  a           a  -(3)
;  A -  a, x        ax -(3)
;  B - indirect     i  -(3)
;  C - indirect     ia -(3)
;
;------------------
;
;   8 opcode FAMILY tables.  **NOTE*** all subtables end with $03, which is not a valid opcode.
;    $03 is used to detect end of one table and switch to next.
;    $03, $03 is end of table.
;
;   14 x 14 bytes addressing mode / size table, so line terminations unnecessary
;
;   addr mode 0 is 1 byte, 1 to 7 are 2 bytes, 8 to C are 3 bytes
;
;   sng1, sng3 have none or one address mode
;
;   A, n, ix, iy, iz, z, zx, zy, ay, a, ax, i, ia are all SUFFIX's used on opcodes...so
;     e.g. instead of LDA ($XXXX),y  you will say 'LDAiy XXXX'.
;   Other examples
;     INC A ==> INCA
;     BIT #$45 ==> BITn 45
;     JMP (:00),x will be JMPia :00
;
;     but...BCC :B3 ==> BCC :B3  (before offset calculations)
;
;   ..and so on.
;
;    FULL PROGRAM EXAMPLE
;
;    .org 800
;    :80 F803   ( WRITE_CHAR )
;    :81 F0     ( TEMP1 )
;    :82 F1     ( TEMP1+1 )
;
;    JSR :00                 ( jump to start )
;    :01
;    .byte 41 42 43 44 00    (ABCD, zero term'd)
;    :00
;    LDAn <:01             ( top byte of address) 
;    STAz :81               ( TEMP1 in Forth )
;    LDAn >:01             ( bottom byte)
;    STAz :82              ( TEMP1+1 in Forth )
;    LDYn 00
;    :02                   ( top of loop )
;    LDAiy F0
;    JSR :80               ( print character )
;    BNE :02               ( branch to top of loop )
;    RTS
;
; ----------------------------
;   So...in HyForth itself you'd do something like this after startup:
;
;  HF> 10 lib autoload  ( load FASM library )
;  HF> feclr      ( clear screen buffer )
;  HF> fa+ .org 800
;  HF> fa+ :80 F803 ( WRITE CHAR )
;  ....
;  HF> fa+ RTS
;  HF> faasm      ( well, just do it, store in buffer )
;  HF> faload     (  put it in memory from buffer )
;  HF> $800 1 disasm
;
;  [ DISASM output of page at $800 ]
;
;
;   A bit Forthy and astringent, I agree, but....
;
;
;   PROCEDURE:
;      lookup mnemonic in MN_STRING to find offset table value
;      lookup offset value in MN_OFFSETS to get 'base' mnemonic op code
;      lookup 'base' code from MN_OFFSETS table in FAMILY tables FA_sng1, sng3, mb, br, tba, mma, mmb
;         if not there, look through first byte of addr sequence (STZ thru JMP)
;         this will give you the 'base family' code
;      SAVE base family code appearing in table where found
;      lookup address mode in corresponding row using base family code
;      ADD value in that row/column to mnemonic 'base' opcode (not base family code)
;      This should be correct OPCODE
;      
;      BYTES:  table sng1 and address mode 'A' (index 0) are single byte codes
;              tables mb, br, and modes 1 thru 7 are 2 byte codes
;              table sng3 and modes 8 thru C are 3 byte codes
;
;      BRANCHES:  note when opcode found and mark 'relative' byte with $00 or $FF until
;            label offset calculated and filled in.  BBR / BBS opcodes will also have to be adjusted
;            based on what digit follows mnemonic, e.g. (BBR lookup yields $0F, BBR6 requires
;            adding $60 to $0F...)
;
;      RMB/SMB:  these OPCODES will also have to be adjusted based on following digit
;
;--------------------- 34
;                           SZ TO ADDESS MODE
; 
FA_amtable1 = FA_xamt1
FA_amtable2 = FA_xamt2
FA_ops = FA_xops
FA_addr = FA_xaddr
FA_anofam = FA_xopnofam

FA_xamtablen1 = 10
FA_xamtablen2 = 24
FA_xamt1:
    .byte $41,0        ; A
    .byte $61,9        ; a
    .byte $69,11       ; i
    .byte $6E,1        ; n
    .byte $7A,5        ; z
FA_xamt2:
    .byte $61,$78,10   ; ax
    .byte $61,$79,8    ; ay
    .byte $69,$61,12   ; ia
    .byte $69,$78,2    ; ix
    .byte $69,$79,3    ; iy
    .byte $69,$7A,4    ; iz
    .byte $7A,$78,6    ; zx
    .byte $7A,$79,7    ; zy
;--------------------- 49
;                               OPCODE FAMILY
;
FA_FAMCNT = 6
FA_xops:
FA_sng1:                                         ; all single byte instructions
 .byte $00, $08, $18, $28, $38, $40, $48
 .byte $58, $5A, $60, $68, $78, $7A, $88, $8A, $98, $9A
 .byte $A8, $AA, $B8, $BA, $C8, $CA, $CB, $D8, $DA, $DB, $E8, $EA, $F8, $FA, 3
FA_sng3:  .byte $20, 3                           ; JSR  3 bytes
;FA_mb:  .byte $07, $87, 3                        ; RMB, SMB  2 bytes
FA_br:  
 .byte $0F, $10, $30, $50, $70                   ; all branch instructions
 .byte $80, $8F, $90, $B0, $D0, $F0, 3           ; 2 bytes
;------------------
;   below have multiple address modes
;
;-------------------- 18
FA_tba:                                          ; TBR, TBS
 .byte $04, $14, 3
FA_mma:                                          ; ORA, AND, EOR, ADC, STA, LDA, CMP, SBC
 .byte $01, $21, $41, $61, $81, $A1, $C1, $E1, 3
FA_mmb:                                          ; ASL, ROL, LSR, ROR
 .byte $06, $26, $46, $66, 3
FA_opend:
 .byte 3
;------------------- 196
;                              ADDRESS MODES
;
;       op   A    n    ix   iy   iz   z   zx   zy    ay   a   ax   i    ia
FA_AMRLEN = 14
FA_xaddr:
FA_tbaa:
 .byte $04, $FF, $FF, $FF, $FF, $FF, $00, $FF, $FF, $FF, $08, $FF, $FF, $FF
FA_mmaa: 
 .byte $01, $FF, $08, $00, $10, $11, $04, $14, $FF, $18, $0C, $1C, $FF, $FF
FA_mmba:
 .byte $06, $04, $FF, $FF, $FF, $FF, $00, $10, $FF, $FF, $08, $18, $FF, $FF
FA_xopnofam:
FA_STZ:
 .byte $64, $FF, $FF, $FF, $FF, $FF, $00, $10, $FF, $FF, $38, $3A, $FF, $FF
FA_LDX:
 .byte $A2, $FF, $00, $FF, $FF, $FF, $04, $FF, $14, $1C, $0C, $FF, $FF, $FF
FA_LDY:
 .byte $A0, $FF, $00, $FF, $FF, $FF, $04, $14, $FF, $FF, $0C, $1C, $FF, $FF
FA_CPX:
 .byte $E0, $FF, $FF, $FF, $FF, $FF, $04, $FF, $FF, $FF, $0C, $FF, $FF, $FF
FA_CPY:
 .byte $C0, $FF, $FF, $FF, $FF, $FF, $04, $FF, $FF, $FF, $0C, $FF, $FF, $FF
FA_STX:
 .byte $86, $FF, $FF, $FF, $FF, $FF, $00, $FF, $10, $FF, $08, $FF, $FF, $FF
FA_STY:
 .byte $84, $FF, $FF, $FF, $FF, $FF, $00, $10, $FF, $FF, $08, $FF, $FF, $FF
FA_INC:
 .byte $1A, $00, $FF, $FF, $FF, $FF, $CC, $DC, $FF, $FF, $D4, $E4, $FF, $FF
FA_DEC:
 .byte $3A, $00, $FF, $FF, $FF, $FF, $8C, $9C, $FF, $FF, $94, $A4, $FF, $FF
FA_BIT:
 .byte $24, $FF, $65, $FF, $FF, $FF, $00, $10, $FF, $FF, $08, $18, $FF, $FF
FA_JMP:
 .byte $4C, $FF, $FF, $FF, $FF, $FF, $FF, $FF, $FF, $FF, $00, $FF, $20, $30
 .byte 0     ; backstop at end
fasm_end:
;
;
FA_SYMBOLS:
;
;  zero page
;
fa_ROM_BANK_REG:
  .byte "zROMB"
  .byte 0, <ROM_BANK_REG
fa_RAM_BANK_REG:
  .byte "zRAMB"
  .byte 0, <RAM_BANK_REG
fa_ZP_TEMP_VEC4:
  .byte "zVEC4"
  .byte 0, <ZP_TEMP_VEC4
fa_ZP_TEMP_VEC3:
  .byte "zVEC3"
  .byte 0, <ZP_TEMP_VEC3
fa_ZP_TEMP_VEC2:
  .byte "zVEC2"
  .byte 0, <ZP_TEMP_VEC2
fa_ZP_TEMP_VEC:
  .byte "zVEC1"
  .byte 0, <ZP_TEMP_VEC
fa_ZP_WM_XAM:
  .byte "zWXAM"
  .byte 0, <ZP_WM_XAM
fa_DFLAG:
  .byte "zDFLG"
  .byte 0, <DFLAG
fa_TEMPD:
  .byte "TEMPD"
  .byte 0, <TEMPD
fa_TEMPC:
  .byte "TEMPC"
  .byte 0, <TEMPC
fa_TEMPB:
  .byte "TEMPB"
  .byte 0, <TEMPB
fa_TEMPA:
  .byte "TEMPA"
  .byte 0, <TEMPA
fa_FLAGS:
  .byte "FLAGS"
  .byte 0, <FLAGS
fa_DELIM:
  .byte "DELIM"
  .byte 0, <DELIM
fa_PADPTR:
  .byte "PDPTR"
  .byte 0, <PADPTR
fa_Z_ANSI3:
  .byte "ANSI3"
  .byte 0, <Z_ANSI3
fa_Z_ANSI2:
  .byte "ANSI2"
  .byte 0, <Z_ANSI2
fa_Z_ANSI1:
  .byte "ANSI1"
  .byte 0, <Z_ANSI1
fa_Z_MATH4:
  .byte "MATH4"
  .byte 0, <Z_MATH4
fa_Z_MATH3:
  .byte "MATH3"
  .byte 0, <Z_MATH3
fa_Z_MATH2:
  .byte "MATH2"
  .byte 0, <Z_MATH2
fa_Z_MATH1:
  .byte "MATH1"
  .byte 0, <Z_MATH1
fa_Z_DEBUG:
  .byte "zDBUG"
  .byte 0, <Z_DEBUG
fa_ALVEC:
  .byte "ALVEC"
  .byte 0, <ALVEC
fa_ALBANK:
  .byte "ALBNK"
  .byte 0, <ALBANK
fa_TEMP7:
  .byte "TEMP7"
  .byte 0, <TEMP7
fa_TEMP6:
  .byte "TEMP6"
  .byte 0, <TEMP6
fa_TEMP5:
  .byte "TEMP5"
  .byte 0, <TEMP5
fa_BACKHEAP:
  .byte "_back"
  .byte 0, <BACKHEAP
fa_NXTTOK:
  .byte "NXTOK"
  .byte 0, <NXTTOK
fa_TEMP4:
  .byte "TEMP4"
  .byte 0, <TEMP4
fa_TEMP3:
  .byte "TEMP3"
  .byte 0, <TEMP3
fa_TEMP2:
  .byte "TEMP2"
  .byte 0, <TEMP2
fa_TEMP1:
  .byte "TEMP1"
  .byte 0, <TEMP1
fa_WORKREG:
  .byte "WKREG"
  .byte 0, <WORKREG
fa_INSTPTR:
  .byte "INSTP"
  .byte 0, <INSTPTR
fa_RTPTR:
  .byte "RTPTR"
  .byte 0, <RTPTR
fa_DSPTR:
  .byte "DSPTR"
  .byte 0, <DSPTR
fa_NEXTHEAP:
  .byte "_next"
  .byte 0, <NEXTHEAP
fa_LASTHEAP:
  .byte "_last"
  .byte 0, <LASTHEAP
fa_CURBUF:
  .byte "_curb"
  .byte 0, <CURBUF
fa_STATUS:
  .byte "_xtat"
  .byte 0, <STATUS
fa_ALFLAG:
  .byte "ALFLG"
  .byte 0, <ALFLAG
fa_RSEED:
  .byte "RSEED"
  .byte 0, <RSEED
fa_DIGBASE:
  .byte "_base"
  .byte 0, <DIGBASE
fa_ERRPTR:
  .byte "_errp"
  .byte 0, <ERRPTR
fa_ERRFLAG:
  .byte "_errf"
  .byte 0, <ERRFLAG
fa_TIBEND:
  .byte "_tibx"
  .byte 0, <TIBEND
fa_TIB:
  .byte "__tib"
  .byte 0, <TIB
fa_MEMLAST:
  .byte "_MEMX"
  .byte 0, <MEMLAST
fa_MEMPTR:
  .byte "_MEMP"
  .byte 0, <MEMPTR
fa_TEMP9:
  .byte "TEMP9"
  .byte 0, <TEMP9
fa_TEMP8:
  .byte "TEMP8"
  .byte 0, <TEMP8
fa_TEMP0:
  .byte "TEMP0"
  .byte 0, <TEMP0
;
;  end of zero page
;
fa_PAD:
  .byte "__PAD"
  .byte 1, <PAD, >PAD
fa_MEMSTK:
  .byte "_MSTK"
  .byte 1, <MEMSTK, >MEMSTK
fa_RT:
  .byte "___RT"
  .byte 1, <RT, >RT
fa_DS:
  .byte "___DS"
  .byte 1, <DS, >DS
fa_INBUF:
  .byte "INBUF"
  .byte 1, <INBUF, >INBUF
fa_HFEROWS:
  .byte "_HFER"
  .byte 1, <HFEROWS, >HFEROWS
fa_HFECOLS:
  .byte "_HFEC"
  .byte 1, <HFECOLS, >HFECOLS
fa_HFE_TITLE:
  .byte "_HFET"
  .byte 1, <HFE_TITLE, >HFE_TITLE
fa_WRITE_BYTE:
  .byte "_WRBY"
  .byte 1, <WRITE_BYTE, >WRITE_BYTE
fa_WRITE_CHAR:
  .byte "_WRCH"
  .byte 1, <WRITE_CHAR, >WRITE_CHAR
fa_READ_CHAR:
  .byte "_RDCH"
  .byte 1, <READ_CHAR, >READ_CHAR
fa_SERIAL_READ:
  .byte "__SRD"
  .byte 1, <SERIAL_READ, >SERIAL_READ
fa_READ_CHAR_NE:
  .byte "_RDNE"
  .byte 1, <READ_CHAR_NE, >READ_CHAR_NE
fa_SERIAL_WRITE:
  .byte "__SWR"
  .byte 1, <SERIAL_WRITE, >SERIAL_WRITE
fa_MON_START:
  .byte "__WOZ"
  .byte 1, <MON_START, >MON_START
fa_IO_PORT_2:
  .byte "_IOP2"
  .byte 1, <IO_PORT_2, >IO_PORT_2
fa_MEMCPY:
  .byte "MMCPY"
  .byte 1, <MEMCPY, >MEMCPY
fa_DUMPREG:
  .byte "DPREG"
  .byte 1, <DUMPREG, >DUMPREG
fa_RESEACH:
  .byte "resea"
  .byte 1, <RESEACH, >RESEACH
fa_token:
  .byte "token"
  .byte 1, <token, >token
fa_resolve:
  .byte "reslv"
  .byte 1, <resolve, >resolve
fa_quit:
  .byte "_quit"
  .byte 1, <quit, >quit
fa_errrtn:
  .byte "errtn"
  .byte 1, <errrtn, >errrtn
fa_abort:
  .byte "abort"
  .byte 1, <abort, >abort
fa_reset:
  .byte "reset"
  .byte 1, <reset, >reset
fa_addwx:
  .byte "addwx"
  .byte 1, <addwx, >addwx
fa_rpull:
  .byte "rpull"
  .byte 1, <rpull, >rpull
fa_spull_0:
  .byte "spu_0"
  .byte 1, <spull_0, >spull_0
fa_spull_1:
  .byte "spu_1"
  .byte 1, <spull_1, >spull_1
fa_spull:
  .byte "spull"
  .byte 1, <spull, >spull
fa_spull_2:
  .byte "spu_2"
  .byte 1, <spull_2, >spull_2
fa_decwx:
  .byte "decwx"
  .byte 1, <decwx, >decwx
fa_rpush:
  .byte "rpush"
  .byte 1, <rpush, >rpush
fa_spush_0:
  .byte "spu_0"
  .byte 1, <spush_0, >spush_0
fa_spush_1:
  .byte "spu_1"
  .byte 1, <spush_1, >spush_1
fa_spush:
  .byte "spush"
  .byte 1, <spush, >spush
fa_spush_2:
  .byte "spu_2"
  .byte 1, <spush_2, >spush_2
fa_incwx:
  .byte "incwx"
  .byte 1, <incwx, >incwx
fa_comma:
  .byte "comma"
  .byte 1, <comma, >comma
fa_jump:
  .byte "_jump"
  .byte 1, <jump, >jump
fa_next:
  .byte "_next"
  .byte 1, <next, >next
fa_MULT16:
  .byte "MLT16"
  .byte 1, <MULT16, >MULT16
fa_DIV16:
  .byte "DIV16"
  .byte 1, <DIV16, >DIV16
fa_BINAMPD:
  .byte "BINAD"
  .byte 1, <BINAMPD, >BINAMPD
fa_BINAMP:
  .byte "_BINA"
  .byte 1, <BINAMP, >BINAMP
fa_INSTR:
  .byte "INSTR"
  .byte 1, <INSTR, >INSTR
fa_MDIV32:
  .byte "MDV32"
  .byte 1, <MDIV32, >MDIV32
fa_MALLOC:
  .byte "MALLC"
  .byte 1, <MALLOC, >MALLOC
fa_CLOAD_ENTER:
  .byte "CLOAD"
  .byte 1, <CLOAD_ENTER, >CLOAD_ENTER
fa_PADINIT:
  .byte "PINIT"
  .byte 1, <PADINIT, >PADINIT
fa_FLAGSET:
  .byte "FLGST"
  .byte 1, <FLAGSET, >FLAGSET
fa_CLR_SCREENBUF:
  .byte "CLRSC"
  .byte 1, <CLR_SCREENBUF, >CLR_SCREENBUF
fa_NEWPAD:
  .byte "NEWPD"
  .byte 1, <NEWPAD, >NEWPAD
fa_CPYPAD:
  .byte "CPYPD"
  .byte 1, <CPYPAD, >CPYPAD
FA_SSYEND:
.byte 0, 0

HFA_ROM_END:
;
; end of hfa_rom.s
;