;
;  training data
;
;
;  12/22/26 should start at $C800 AFTER sound stuff now
;
;
;    LIBRARY header in standard format (reachable from lib_jumptable entry)
;
;    LT_xxxx label, followed by 'sz' string, followed by 'C' or 'B' type
;    ..and then calculated ROM address of start of library, bigendian.
;
;    Library entries can be ':' definitions or regular commands. 
;
;   the 'sys_word' macro only works with names that are 'defined' labels
;    i.e. NOT labels for actual physical addresses.   LBLX = <number> vs LBLX:
;
.macro sys_word name
makelabel "sv_", name
  .byte .sprintf( "%i cons s_%s", .ident (name), name )
  .byte 0
.endmacro
;
;
LT_FCORE:
.byte "FCORE"
.byte 0
.byte "C"
.byte >ftrain_0
.byte <ftrain_0
ftrain_0:
.byte "q^Loading Forth core library...^ .psz"
.byte 0
.byte ": ?branch bool not rp @ @ @ 2 - and rp @ @ + 2 + rp @ ! ;  : branch rp @ @ dup @ + rp @ ! ;"
.byte 0
.byte ": if lit ?branch , here @ 0 , ; I"
.byte 0
.byte ": endif dup here @ swap - swap ! ; I"
.byte 0
.byte ": else lit branch , here @ 0 , swap dup here @ swap - swap ! ; I"
.byte 0
.byte ": begin here @ ; I"
.byte 0
.byte ": again lit branch , here @ - , ; I"
.byte 0
.byte ": until lit ?branch , here @ - , ; I"
.byte 0
.byte ": while lit ?branch , here @ 0 , ; I"
.byte 0
.byte ": repeat swap lit branch , here @ - , dup here @ swap - swap ! ; I"
.byte 0
.byte ": do here @ lit >r , lit >r , ; I"
.byte 0
.byte ": loop lit r> , lit r> , lit lit , 1 , lit + , lit 2dup , lit = , lit ?branch , here @ - , lit 2drop , ; I"
.byte 0
.byte ": i rp @ 4 + @ ;  : j rp @ 8 + @ ;  : k rp @ lit [ 12 , ] + @ ;"
.byte 0
.byte " 2 lib autoload"           ; chain to 'sysvars' library
.byte 0, 0                           
ftrain_end0:
;
LT_SYSVARS:
.byte "SYSVARS"
.byte 0
.byte "C"
.byte >sysvars
.byte <sysvars
sysvars:
.byte "cr q^Loading system variables...^ .psz xR"
.byte 0
sys_word "MEMTOP"
sys_word "MSBUF"
sys_word "MEMEND"
sys_word "PADBUF"
sys_word "SCRBUF"
sys_word "MEMLAST"
;
;    examples of how to inject labeled memory addresses (which aren't available in macros) 
;
.byte "$"
.byte ((.hibyte(next) / 16) <= 9 ) * ((.hibyte(next) / 16) | $30) + ((.hibyte(next) / 16) > 9 ) * ((.hibyte(next) / 16) + $37)
.byte ((.hibyte(next) & $0F) <= 9 ) * ((.hibyte(next) & $0F) | $30) + ((.hibyte(next) & $0F) > 9 ) * ((.hibyte(next) & $0F) + $37)
.byte ((.lobyte(next) / 16) <= 9 ) * ((.lobyte(next) / 16) | $30) + ((.lobyte(next) / 16) > 9 ) * ((.lobyte(next) / 16) + $37)
.byte ((.lobyte(next) & $0F) <= 9 ) * ((.lobyte(next) & $0F) | $30) + ((.lobyte(next) & $0F) > 9 ) * ((.lobyte(next) & $0F) + $37)
.byte " cons s_next"
.byte 0
.byte "$"
.byte ((.lobyte(TEMP2) / 16) <= 9 ) * ((.lobyte(TEMP2) / 16) | $30) + ((.lobyte(TEMP2) / 16) > 9 ) * ((.lobyte(TEMP2) / 16) + $37)
.byte ((.lobyte(TEMP2) & $0F) <= 9 ) * ((.lobyte(TEMP2) & $0F) | $30) + ((.lobyte(TEMP2) & $0F) > 9 ) * ((.lobyte(TEMP2) & $0F) + $37)
.byte " cons s_T2"
.byte 0
.byte "0 cons os_Z0"
.byte 0
.byte "1 cons os_Z1"
.byte 0
.byte "$FFF0 cons os_T"
.byte 0
.byte "$FFF1 cons os_U"
.byte 0
.byte "$FFF2 cons os_V"
.byte 0
.byte "$FFF3 cons os_W  xS"
.byte 0
.byte " 3 lib autoload "                       ; chain to 'extras' library
.byte 0,0
sysvars_end:
;
LT_FEXTRA:
.byte "FEXTRA"
.byte 0
.byte "C"
.byte >f_extra
.byte <f_extra
f_extra:
.byte "cr q^Loading extras library...^ .psz xR"
.byte 0
.byte ": pdump pad@ begin @ dup while dup dup .be lit [ $2D , ] emit .psz cr repeat ;", 0
.byte ": pp- pp @ @ dup 0 <> if pp ! else drop endif ;", 0                     ; forget last pad entry
.byte ": mp- mem@ dup s_MSBUF s_MEMEND + <> if 2 + mp ! else drop endif ;", 0  ; forget last memory entry
.byte ": prun pad@ @ dup 0 <> if 3 + cload else drop endif ;", 0               ; run editor line as code
.byte ": 2* dup + ;", 0                             ; multiply by two  (test, sanity check)
.byte ": rbank lit [ $FF , ] and 1 c! ;", 0         ; switch ROM banks

.byte ": mdump mem@ 2 + @ 1 dump ;", 0
.byte ": | lit [ 256 , ] / ;", 0
.byte ": || lit [ 256 , ] * swap drop + ;", 0          ; collapse two cells into one cell, digitally
.byte ": ny|| swap lit [ 16 , ] * swap drop + ;", 0    ; collapse two bytes into one byte, digitally
.byte ": wny|| ny|| rot rot ny|| || ;", 0              ; collapse four cells into one, digitally
.byte ": sa2hx dup c@ ax2hx swap 1 + c@ ax2hx ny|| ;", 0   ; convert 2 ascii digits into a byte
.byte ": sa4hx 4 0 do dup c@ ax2hx swap 1 + loop drop ny|| rot rot ny|| || ;", 0  ; convert 4 ascii digits into a word
.byte ": msz@ 1 + 2 * mem@ + @ 3 + ;", 0           ; obtain address for a string on mem stack
.byte ": szcpy pad@ @ dup 0 <> if 3 + pad! drop else drop endif ;", 0  ; copy a string on PAD
.byte ": szlen dup begin dup @ bool while 1 + repeat swap - ;", 0  ; length of sz
.byte ": feget 0 swap felin pad! ; ", 0          ; get a line from editor
.byte ": dsback 2* 0 malloc wmemn! ; ", 0        ; backup n cells to memory
.byte ": dsrstr rmemw@ drop ; ", 0               ; restore cells from memory location
.byte "cr q^Free Memory: ^ pad@ @ .psz free hx2d pad@ @ .psz cr xS xpad"
.byte 0, 0
f_extra_end:
;
LT_ANSI:
.byte "ANSI"
.byte 0
.byte "C"
.byte >ansi_col
.byte <ansi_col
ansi_col:
.byte "q^Loading ANSI attribute library...^ .psz"
.byte 0
.byte "30 cons Ablk 31 cons Ared 32 cons Agrn 33 cons Aylw 34 cons Ablu 35 cons Amag xS"
.byte 0
.byte "36 cons Acya 37 cons Awht" 
.byte 0
.byte "1 cons A_bon 22 cons A_boff"
.byte 0
.byte "21 cons A_duon 2 cons A_lton xS"
.byte 0
.byte "3 cons A_ion 23 cons A_ioff"
.byte 0
.byte "4 cons A_uon 24 cons A_uoff"
.byte 0
.byte "5 cons A_kon 25 cons A_koff"
.byte 0
.byte "7 cons A_von 27 cons A_voff"
.byte 0
.byte "9 cons A_ston 29 cons A_stoff xS"
.byte 0
.byte ": A_back $A + ;"
.byte 0
.byte ": A_norm 0 Acol ;"
.byte 0, 0
ansi_col_end:
;
LT_RAMTEST:
.byte "RAMTEST"
.byte 0
.byte "C"
.byte >hyramtests
.byte <hyramtests
hyramtests:
.byte ": srbank 0 c! ;"
.byte 0
.byte ": .srbank c@ lit [ 48 , ] + emit ;"
.byte 0
.byte ": sramd lit [ $8000 , ] + swap dump ;"
.byte 0
.byte ": sramw lit [ $8000 , ] + c! ; "
.byte 0
.byte ": sramr lit [ $8000 , ] + c@ ; "
.byte 0
.byte 0,0
hyramtests_end:
;
LT_EDITTEST:
.byte "EDITTEST"
.byte 0
.byte "C"
.byte >edittest
.byte <edittest
edittest:
.byte "This is a test "
.byte 0
.byte " Yeah a test "
.byte 0
.byte "  What a test! "
.byte 9
.byte "   What a test! "
.byte 9
.byte "    What a test! "
.byte 9
.byte "     sez Pat...woot, woot, I fuguered this out?   Yez.  "
.byte 9
.byte 0,0,0,0,0,0,0,0,0,0
.byte 0,0
edittest_end:
;
;  HyForth Math extensions - Load LT_MATHB, then LT_MATH
;
LT_MATHB:
.byte "MATHb"
.byte 0
.byte "B"
.byte >hfmathb
.byte <hfmathb
hfmathb:
;              math-MATHCONSTANTS
.byte 5
.byte "m_MC@"
     .byte $89, 0
     lda #<MATHCONST
     sta TEMP1
     lda #>MATHCONST
     sta TEMP1+1
     jmp this
.byte 0, 0
;
;
; ( 0rk u -- ur )
;
;def_word "*cos", "cos16", 0
.byte 4
.byte "*cos"
    .byte $89, 0
    ldy #Z_MATH2
    jsr spull         
    jsr spull_0          ; this will be an 'rkil' ($00 - $FF), 1/256 of a quarter circle
    stz TEMP1+1
    lda TEMP1
    eor #$FF
    inc
    sta TEMP1
    jmp   DOSIN
.byte 0, 0
;
;def_word "fsin", "fsin", 0    ; find nearsest sin
.byte 4
.byte "fsin"
    .byte $89, 0
    ldy #Z_MATH1      ; only use LSB
    jsr spull
    lda #<SINTAB
    sta Z_MATH2
    lda #>SINTAB
    sta Z_MATH2+1
    ldy #$FF
FSIN_LP:
    iny
    lda (Z_MATH2),y
    sty Z_MATH3
    cmp Z_MATH1
    bcc   FSIN_LP
    stz Z_MATH3+1
    ldy #Z_MATH3
    jsr   spush
    jmp next
.byte 0, 0    
    
; ( 0rk u -- ur )      16 x 8-bit sine = 16 bit rounded result
;
;def_word "*sin", "sin16", 0
.byte 4
.byte "*sin"
    .byte $89, 0
    ldy #Z_MATH2
    jsr spull         
    jsr spull_0         ;    this will be an 'rkil' ($0 - $FF), 1/256 of a quarter circle
                        ;  or....degrees * 128 / 45 or radians * 113 * 512 / 355
    jmp  DOSIN
.byte 0, 0
;
;    
; ( 0rk u -- ur ) -- ur = u * sin(rk)/cos(rk)
;
;def_word "*tan", "tan16", 0
.byte 4
.byte "*tan"
    .byte $89, 0
    ldy #Z_MATH4           ; save multiplier for a bit
    jsr spull         
    jsr spull_0
    jmp   DOTAN
.byte 0, 0
;
;  exp2 and log2
;
;
;log2  ( x -- y nx )   this assumes only normalization to the left  (  << 0.0001xx..  to 1.xx..)
;      ...user is supposed to normalize fractional point to the right ( >> 1xxx.x.. to 1.xxxxx..)
;
;exp2  ( y -- x )   expects # from 0.000 ($0000) to 1.000 ($FFFF) -> 1.000 ($8000) to 1.99998..($FFFF)
;
;def_word "log2", "log2", 0            ; uses Z_MATH1-4, TEMP0, TEMP1
.byte 4
.byte "log2"
    .byte $89, 0
    ldy #Z_MATH1
    jsr spull
    lda Z_MATH1
    and Z_MATH1+1
    eor #$FF
    beq   LOG2EXCEPT
    jsr   LOG2    ; answer 'y' in Z_MATH2, shifts to normalize in Z_MATH3
    bra   LOG2WEND
LOG2EXCEPT:
    lda #$FF
    sta Z_MATH2
    sta Z_MATH2+1
LOG2WEND:
    ldy #Z_MATH4
    jsr spush
    ldy #Z_MATH2
    jsr spush
    jmp next
.byte 0, 0
;   
;def_word "exp2", "exp2", 0
.byte 4
.byte "exp2"
    .byte $89, 0
    ldy #Z_MATH1            ; assumed to be between 0.0 ($0000) and 0.9999847...($FFFF)
    jsr spull
    lda Z_MATH1
    ora Z_MATH1+1
    beq   EXP2EXCEPT
    jsr   EXP2        ; answer 'y' in Z_MATH2
    bra   EXP2WEND
EXP2EXCEPT:
    lda #$80
    sta Z_MATH2+1
    stz Z_MATH2
EXP2WEND:
    ldy #Z_MATH2
    jsr spush              ; will be between 1.0 ($8000) and 1.9999...($FFFF)
    jmp next
.byte 0, 0
;
;
;  Double word operations
;
;def_word "D+", "Dplus", 0
.byte 2
.byte "D+"
    .byte $89, 0
    ldy #Z_MATH1    ; LSW 1
    jsr spull
    ldy #Z_MATH2    ; MSW 1
    jsr spull
    ldy #Z_MATH3    ; LSW 2
    jsr spull
    ldy #Z_MATH4    ; MSW 2
    jsr spull
    clc
    lda Z_MATH1
    adc Z_MATH3
    sta Z_MATH1
    lda Z_MATH1+1
    adc Z_MATH3+1
    sta Z_MATH1+1
    lda Z_MATH2
    adc Z_MATH4
    sta Z_MATH2
    lda Z_MATH2+1
    adc Z_MATH4+1
    sta Z_MATH2+1
    ldy #Z_MATH2
    jsr spush
    ldy #Z_MATH1
    jsr spush    ; LSW on top
    jmp next
.byte 0,0
;def_word "D-", "Dminus", 0
.byte 2
.byte "D-"
    .byte $89, 0
    ldy #Z_MATH1    ; LSW 1
    jsr spull
    ldy #Z_MATH2    ; MSW 1
    jsr spull
    ldy #Z_MATH3    ; LSW 2
    jsr spull
    ldy #Z_MATH4    ; MSW 2
    jsr spull 
    sec
    lda Z_MATH1
    sbc Z_MATH3
    sta Z_MATH1
    lda Z_MATH1+1
    sbc Z_MATH3+1
    sta Z_MATH1+1
    lda Z_MATH2
    sbc Z_MATH4
    sta Z_MATH2
    lda Z_MATH2+1
    sbc Z_MATH4+1
    sta Z_MATH2+1
    ldy #Z_MATH2
    jsr spush
    ldy #Z_MATH1    ; LSW on top
    jsr spush
    jmp next    
.byte 0,0
;def_word "Dneg", "Dneg", 0
.byte 4
.byte "Dneg"
    .byte $89, 0
    ldy #Z_MATH1    ; LSW 1
    jsr spull
    ldy #Z_MATH2    ; MSW 1
    jsr spull
    ldx #$FF
    txa
    eor Z_MATH1
    sta Z_MATH1
    txa
    eor Z_MATH1+1
    sta Z_MATH1+1
    txa
    eor Z_MATH2
    sta Z_MATH2
    txa
    eor Z_MATH2+1
    sta Z_MATH2+1    
    inc Z_MATH1
    bne DNEGENDS
    inc Z_MATH1+1
    bne DNEGENDS
    inc Z_MATH2
    bne DNEGENDS
    inc Z_MATH2+1
DNEGENDS:
    ldy #Z_MATH2
    jsr spush
    ldy #Z_MATH1    ; LSW on top
    jsr spush
    jmp next
.byte 0,0
;
.byte "END"                  ; required to end library!
hfmathb_end:
;
;  Autoload MATH
;
LT_MATH:
.byte "MATH"
.byte 0
.byte "C"
.byte >hfmath
.byte <hfmath
hfmath:
.byte "q^Loading HyForth compiled math extensions^ .psz xpad xS", 0
.byte ": pi* lit [ 355 , ] lit [ 113 , ] */ ;", 0                      ; multiply by pi
.byte ": mk*/ 4 0 malloc @ dup 5 + rot swap ! 3 + ! mem@ 2 + ;", 0     ; create stored constant in memory
.byte ": f* @ dup 3 + @ swap 5 + @ */ ;" , 0                           ; multiply times a stored constant in memory
.byte ": D0 0 dup ;" , 0                                  ; Double word #'s, LSB on top
.byte ": Dw 0 swap ;", 0                                  ; Double word
.byte " xS xpad "
.byte 0,0 
hfmath_end:
;
;  Sine table, other things
;
;SINTAB = xSINTAB + COPYSTART - RAMSTART
;
;  code for sin/cos/tan
;
;  '*sin' and '*cos'
DOSIN:
    lda TEMP1           ; handle zeros  3/22 1320
    beq   sinzero         ; if either is 0-0, can skip to end
    lda Z_MATH2
    ora Z_MATH2+1
    beq   sinzero         ; Z_MATH2 is zero?  same deal.
    jsr   GETTRIG
    bra   sin16push
sinzero:
    stz Z_MATH1
    stz Z_MATH1+1
sin16push:
    ldy #Z_MATH1
    jsr spush           ; push LSbyte in Z_MATH1 on top
    jmp next
   
GETTRIG:
    lda #<SINTAB
    sta TEMP2
    lda #>SINTAB
    sta TEMP2+1
    ldy TEMP1
    lda (TEMP2),y         ; lookup sine
    stz Z_MATH1+1
    sta Z_MATH1
    bne   sinadj0         ; adjust
    cpy #$F0
    bcs   sinadj0
    inc Z_MATH1+1
sinadj0:
    jsr MULT16            ; M1 * M2, returns M3+M1.  On THIS case, we will be rounding
                          ; lowest byte up to M1+1, M3, then copying back to M1/+1
    lda Z_MATH1
    bpl   sinaddskip
    inc Z_MATH1+1
    bne   sinaddskip
    inc Z_MATH3
sinaddskip:
    lda Z_MATH1+1
    sta Z_MATH1
    lda Z_MATH3
    sta Z_MATH1+1
    rts
;
;  core of '*tan'
;
DOTAN:    
    lda TEMP1             ; handle zeros  3/22 1320
    bne   tanno0          ; if either is 0-0, can skip to end
    jmp   sinzero
    lda Z_MATH4
    ora Z_MATH4+1
    bne   tanno0          ; Z_MATH2 is zero?  same deal. 
    jmp   sinzero    
tanno0:
    lda #$7F
    sta Z_MATH2
    sta Z_MATH2+1         ; mult $7F7F by sin
    jsr   GETTRIG           ; get sin first, tis in Z_MATH1   
    lda Z_MATH1
    sta TEMP3
    lda Z_MATH1+1
    sta TEMP3+1           ; copy to TEMP3

    lda #$7F
    sta Z_MATH2
    sta Z_MATH2+1         ; mult $7F7F by cos
    lda TEMP1
    eor #$FF
    inc
    sta TEMP1
    jsr   GETTRIG           ; and get cos
    lda Z_MATH1
    sta TEMP2
    lda Z_MATH1+1
    sta TEMP2+1           ; copy to TEMP2   
    
    lda TEMP3             ; multiplier * sin
    sta Z_MATH1
    lda TEMP3+1
    sta Z_MATH1+1
    lda Z_MATH4
    sta Z_MATH2
    lda Z_MATH4+1
    sta Z_MATH2+1
    jsr   MULT16             ; results Z_MATH3/Z_MATH1
    lda Z_MATH3            ; do-si-do
    sta Z_MATH2
    lda Z_MATH3+1
    sta Z_MATH2+1
    lda TEMP2              ; result / cos
    sta Z_MATH3
    lda TEMP2+1
    sta Z_MATH3+1                   
    jsr   MDIV32             ; results Z_MATH2/Z_MATH1, ignore remainder
;
    ldy #Z_MATH1
    jsr spush        ; MSB (ZM2) not necc, always zero
    jmp next        
;
;
;   LOG2 and EXP2
;
;  the heavy lifting...
;  
LOG2:       ; 'x' in Z_MATH1
    ldx #0             ; keep track of normalizing shifts first
    stz Z_MATH4+1      ; make sure this is zero for later
    lda #<LOG2TABLE
    sta TEMP0
    lda #>LOG2TABLE
    sta TEMP0+1
LOG2LP1:
    lda Z_MATH1+1
    and #$80
    bne   LOG2SK0       ; normalize 'x'
    inx
    asl Z_MATH1
    rol Z_MATH1+1
    bra   LOG2LP1
LOG2SK0:
    stx Z_MATH4          ; save # of shifts to normalize
    stz Z_MATH2
    stz Z_MATH2+1        ; init 'y'
    ldx #1               ; init 'k'
    lda Z_MATH1          ; init 'z'
    sta Z_MATH3
    lda Z_MATH1+1
    sta Z_MATH3+1
    lsr
    sta Z_MATH3+1       ; z = x >> 1
    ror Z_MATH3
LOG2LP2:
    lda Z_MATH1         ; is x = 1?
    bne   LOG2LP3
    lda Z_MATH1+1
    cmp #$80
    bne   LOG2LP3
    bra   LOG2DONE
LOG2LP3:
    lda Z_MATH1         ; nope
    sec
    sbc Z_MATH3
    sta TEMP1
    lda Z_MATH1+1
    sbc Z_MATH3+1
    sta TEMP1+1
    cmp #$80          ; is x-z < 1?
    bcs   LOG2SK1
    lda Z_MATH3+1
    lsr               ; yes.  z = z >> 1
    sta Z_MATH3+1
    ror Z_MATH3
    inx               ; k++
    bra   LOG2LP3     ; check again
LOG2SK1:
    lda TEMP1         ; otherwise
    sta Z_MATH1
    sta Z_MATH3       ; x = x - z
    lda TEMP1+1
    sta Z_MATH1+1
    sta Z_MATH3+1
    stx TEMP1
LOG2LP4:
    clc
    lsr Z_MATH3+1     ; z = x >> k
    ror Z_MATH3
    dex
    bne   LOG2LP4
    lda TEMP1         ; recover k
    tax
    dec               ; since k=1 is index 0.  right?
    asl               ; reading words, not bytes
    tay               ; lookup log2(2k / 2k - 1)
    lda (TEMP0), y
    sta TEMP1
    iny
    lda (TEMP0), y
    sta TEMP1+1
    lda Z_MATH2        ; y = y + lookup
    clc
    adc TEMP1
    sta Z_MATH2
    lda Z_MATH2+1
    adc TEMP1+1
    sta Z_MATH2+1
    bra   LOG2LP2     ; and go up and check for x = 1 again
LOG2DONE:
    rts
;
;
;
EXP2:    ;  'x' in Z_MATH1,  'y' in Z_MATH2,  'z' in Z_MATH3,  'k' = x
    lda #<EXP2TABLE
    sta TEMP0
    lda #>EXP2TABLE
    sta TEMP0+1    
    lda #$80
    sta Z_MATH2+1        ; y = '1'  ($80)
    stz Z_MATH2
    ldx #1             ; k = 1
EXP2LP0:
    lda Z_MATH1
    ora Z_MATH1+1     ; x = 0? 
    beq   EXP2DONE    ; if so then done     
EXP2SK0:
    jsr   DUMPREG
    
    txa
    dec     ; indexed from 0, not 1
    asl     ; words, not bytes in table
    tay    
    lda (TEMP0),y
    beq   EXP2DONE     ; nothing left to do
    sta Z_MATH3      ; z = k lookup
    iny
    lda (TEMP0),y
    sta Z_MATH3+1    ; is x >= z?
    
    lda Z_MATH1
    sec
    sbc Z_MATH3
    sta Z_MATH3
    lda Z_MATH1+1
    sbc Z_MATH3+1
    sta Z_MATH3+1
    bcc   EXP2TOOBIG ; nope
    sta Z_MATH1+1    ; otherwise, x = x - z
    lda Z_MATH3
    sta Z_MATH1
    stx Z_MATH4      ; save k
    lda Z_MATH2
    sta Z_MATH3      ; copy y to Z3    
    lda Z_MATH2+1
    sta Z_MATH3+1
    clc
EXP2LP2:             ; y >> k
    lsr Z_MATH3+1
    ror Z_MATH3
    dex
    bne   EXP2LP2
    
    jsr   DUMPREG
    
    lda Z_MATH2      ; y = y + (y >> k)
    clc
    adc Z_MATH3
    sta Z_MATH2
    lda Z_MATH2+1
    adc Z_MATH3+1
    sta Z_MATH2+1
    ldx Z_MATH4       ; restore k
    bra   EXP2LP0
EXP2TOOBIG:
    inx               ; else k++
    bra   EXP2LP0
EXP2DONE:
    rts

;
;
SINTAB:
.byte $00, $02, $03, $05, $06, $08, $09, $0B, $0D, $0E, $10, $11, $13, $14, $16, $18     ; 0
.byte $19, $1B, $1C, $1E, $1F, $21, $22, $24, $26, $27, $29, $2A, $2C, $2D, $2F, $30     ; $10
.byte $32, $33, $35, $37, $38, $3A, $3B, $3D, $3E, $40, $41, $43, $44, $46, $47, $49     ; $20
.byte $4A, $4C, $4D, $4F, $50, $52, $53, $55, $56, $58, $59, $5B, $5C, $5E, $5F, $61     ; $30
.byte $62, $63, $65, $66, $68, $69, $6B, $6C, $6D, $6F, $70, $72, $73, $75, $76, $77     ; $40
.byte $79, $7A, $7B, $7D, $7E, $80, $81, $82, $84, $85, $86, $88, $89, $8A, $8C, $8D     ; $50
.byte $8E, $90, $91, $92, $93, $95, $96, $97, $98, $9A, $9B, $9C, $9D, $9F, $A0, $A1     ; $60
.byte $A2, $A4, $A5, $A6, $A7, $A8, $AA, $AB, $AC, $AD, $AE, $AF, $B1, $B2, $B3, $B4     ; $70
.byte $B5, $B6, $B7, $B8, $B9, $BA, $BC, $BD, $BE, $BF, $C0, $C1, $C2, $C3, $C4, $C5     ; $80
.byte $C6, $C7, $C8, $C9, $CA, $CB, $CC, $CD, $CE, $CF, $CF, $D0, $D1, $D2, $D3, $D4     ; $90
.byte $D5, $D6, $D7, $D7, $D8, $D9, $DA, $DB, $DC, $DC, $DD, $DE, $DF, $E0, $E0, $E1     ; $A0
.byte $E2, $E3, $E3, $E4, $E5, $E5, $E6, $E7, $E7, $E8, $E9, $E9, $EA, $EB, $EB, $EC     ; $B0
.byte $ED, $ED, $EE, $EE, $EF, $EF, $F0, $F1, $F1, $F2, $F2, $F3, $F3, $F4, $F4, $F5     ; $C0
.byte $F5, $F5, $F6, $F6, $F7, $F7, $F8, $F8, $F8, $F9, $F9, $F9, $FA, $FA, $FA, $FB     ; $D0
.byte $FB, $FB, $FC, $FC, $FC, $FC, $FD, $FD, $FD, $FD, $FE, $FE, $FE, $FE, $FE, $FF     ; $E0
.byte $FF, $FF, $FF, $FF, $FF, $FF, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00     ; $F0
;
LOG2TABLE:
.byte 0,$80,$40,$6A,$51,$31,$D6,$17
.byte $BA,$0B,$D1,$04,$E6,$02,$72,$01
.byte $B9,0,$5C,0,$2E,0,$17,0
.byte $0C,0,$06,0,$03,0,$02,0,$01, 0
.byte 0,0
EXP2TABLE:
.byte $C0,$95,$56,$43,$80,$2B,$64,$16
.byte $5D,$0B,$BA,$05,$E0,$02,$71,$01
.byte $B8,0,$5C,0,$2E,0,$17,0,$C,0
.byte $06,0,$03,0,$02,0,$01,0
.byte 0,0
;
MATHCONST:
;
;  q^PI^ 3 + m_MCT@ bins& m_MCT@ + dup szlen + 1 + dup @ swap 2 + @ 
;
.byte "256TH", 0
.word 1, 256
.byte "PI", 0
.word 355, 113
.byte "D2RK", 0
.word 128, 45
.byte "SQRT2", 0
.word 19601,13860
.byte "SQRT3", 0
.word 18817,10864
.byte "_E", 0
.word 25946, 9545
.byte "LN2", 0
.word 7050, 10171
.byte "LN10", 0
.word 12381, 5377
.byte "SQRT5", 0
.word 12238, 5473
.byte "PHI", 0
.word 6765, 4181
.byte "L2G_E", 0
.word 10171, 7050
.byte "SQRT7", 0
.word 20830, 7873
.byte "SQRT10", 0
.word 27379, 8658
.byte "D2RAD", 0
.word 4068, 71
.byte "RAD2D", 0
.word 71, 4068
.byte "LOG2", 0
.word 8651, 28738
.byte "LOG3", 0
.word 8519, 17855
.byte "LOG5", 0
.word 20087, 28738
.byte "LOG7",0
.word 431, 510
.byte "L2G3", 0
.word 23673, 14936
.byte "L2G5", 0
.word 20087, 8651
.byte "L2G7", 0
.word 8321, 2964
.byte "L2G10", 0
.word 28738, 8651
.byte "LOG_E", 0
.word 5377, 12381
.byte 0, 0
;
; end of ftrain.s
;

