;
;HyForth 'ADDITIONS'
;
; hywords.s
;
;  -------------------------------------------------------------
;  snip tuck pick nip 2over 2drop 2dup
;  bload cload autoload lib libs free
;  syscall disasm memcpy 
;  memw@ memwn@ wmemn! cmemn! rcmemn!
;  rand rand32 rseed Acol Aclr Ascr
;  ywrite ytest yinit
;  ferc@ fecol! ferow! felin feadd feclr fedit febuf fedisp
;  fa_mo@ fa_ms@
;
;   EXTRA stack manipulation words
;
; (a b -- a b a b)
def_word "2dup", "dup2", 0
    jsr spull_1          ; pull top to TEMP2
    jsr spull_0          ; then TEMP1
    jsr spush_0          ; and then push them back
    jsr spush_1
    jsr spush_0
    jsr spush_1
    jmp next
;
; (a b -- )
def_word "2drop", "drop2", 0
    jsr spull_0
    jsr spull_0
    jmp next
;
; (a b c d -- a b c d a b)
def_word "2over", "over2", 0
    ldy #TEMP9
    jsr spull     ; to TEMP9 'd'
    jsr spull_2  ; TEMP3 'c'
    jsr spull_1  ; TEMP2 'b'
    jsr spull_0  ; TEMP1 'a'
    jsr spush_0  ;  'a'
    jsr spush_1  ;  'b'
    jsr spush_2  ;  'c'
    ldy #TEMP9
    jsr spush    ; 'd'
    jsr spush_0  ;  'a' again
    jsr spush_1  ;  'b' again
    jmp next
;
def_word "pick", "xpick", 0
    jsr spull_0
    lda TEMP1
    asl
    clc
    adc DSPTR
    sta TEMP8
    cmp #DSEND           ; boundary check
    bcs PICKPTRERR
    sta TEMP8
    lda DSPTR+1
    sta TEMP8+1
    ldy #0
    lda (TEMP8),y
    sta TEMP1
    iny
    lda (TEMP8),y
    jmp keeps
    
PICKPTRERR:
    lda #ERR_SPTR
    sta ERRFLAG
    jmp errrtn
;
def_word "snip", "snip", 0
    lda DSPTR
    cmp #DSEND
    beq SNIPERR
    lda DSPTR+1
    sta TEMP2+1
    sta TEMP1+1
    lda #DSEND
    sta TEMP2
    lda #DSEND
    sta TEMP1
SNIPLOOP:
    lda TEMP1
    sec
    sbc #2
    sta TEMP1
    ldy #0
    lda (TEMP1),y
    sta (TEMP2),y
    iny
    lda (TEMP1),y
    sta (TEMP2),y
    lda TEMP1+1
    sta TEMP2+1
    lda TEMP1
    sta TEMP2
    cmp #DSEND
    beq SNIPEND
    bra SNIPLOOP
SNIPEND:
    ldx #DSPTR
    lda #2
    jsr addwx
    jmp next
SNIPERR:
    lda #ERR_SPTR
    sta ERRFLAG
    jmp errrtn
;
;----------------------------------------------------------------------
;  library management
;
;    
def_word "lib", "lib", 0
    jsr spull_2                 ; nth library
    lda #>lib_jumptable
    sta TEMP1+1            
    ldx TEMP3               ; check that TEMP3 is not neg or out of bounds       
    dex                     ; need it 0 - LASTLIB-1 indexed
    bmi LIBNGEND
    jsr GETLIBENTRY       ; ALVEC has addr of lib entry, ALBANK has bank #
    bcc LIBNGEND
    ;
    lda ROM_BANK_REG 
    sta TEMP6       ; backup so can switch back
    ; ********* BANK SWITCH
    lda ALBANK
    sta ROM_BANK_REG   ; switched to bank
    ;
    ldy #0
LIBWLOOP:
    lda (ALVEC),y      ; TEMP0 should point at name of entry, step through
    beq LIBWEND       ; entry via y
    iny
    bra LIBWLOOP       ; step through name
LIBWEND:
    iny                 ; jump past lib type 'C' or 'B'
    iny
    lda (ALVEC),y
    sta TEMP1+1                 ; hi byte of lib address
    iny
    lda (ALVEC),y
    sta TEMP1                  ; lo byte of lib address
LIBEND:
    lda ALBANK
    sta ALVEC                ; reuse ALVEC
    stz ALVEC+1
    ldy #ALVEC
    jsr spush                ; push bank #
    jsr spush_0               ; should have address of first entry of lib n in TEMP1
    
LIBNG:
     ; ********* BANK SWITCH
    lda TEMP6          ; bank # from backup
    sta ROM_BANK_REG   ; switched backup
LIBNGEND:
    jmp next

def_word "libs", "libs", 0
    jsr print_libtable
    jmp next
    
print_libtable:
    lda ROM_BANK_REG 
    sta TEMP6       ; backup so can switch back
    lda #>lib_jumptable
    sta TEMP1+1
    ldx #0
LIBSLOOP:
    jsr GETLIBENTRY    ; looks up lib entry #x, uses TEMP 1, sets up ALVEC, ALBANK = bank#
    bcc LIBSEND        ; C=0 (no entry)
    inx
    txa
    jsr WRITE_BYTE     ; print lib # and a space
    lda #' '
    jsr WRITE_CHAR
    ; ********* BANK SWITCH
    lda ALBANK
    sta ROM_BANK_REG   ; switched to bank
    ldy #0
LIBSWLOOP:
    lda (ALVEC),y      ; ALVEC should point at name of entry, step through
    beq LIBSWEND       ; entry via y
    iny
    jsr WRITE_CHAR     ; prints name of library
    bra LIBSWLOOP
LIBSWEND:
    lda #'-'
    jsr WRITE_CHAR
    iny
    lda (ALVEC),y
    jsr WRITE_CHAR                   ; print type 'C' or 'B'
    lda #$20
    jsr WRITE_CHAR
    iny
    lda (ALVEC),y
    jsr WRITE_BYTE                   ; hi byte of lib address
    iny
    lda (ALVEC),y
    jsr WRITE_BYTE                   ; lo byte of lib address
    iny
    lda #'-'
    jsr WRITE_CHAR
    lda ALBANK
    jsr WRITE_BYTE                   ; print bank #
    WCRLF_np
    bra LIBSLOOP
LIBSEND:
    ; ********* BANK SWITCH
    lda TEMP6              ; restore original bank
    sta ROM_BANK_REG       ; switched to bank
    rts
    
GETLIBENTRY:               ; get entry pointed to by x.  Uses A, Y, TEMP1; sets ALVEC, ALBANK
    txa
    asl a
    asl a
    clc
    adc #<lib_jumptable
    sta TEMP1
    bcc LIBSNEXT
    inc TEMP1+1
LIBSNEXT:
    ldy #0
    lda (TEMP1),y
    sta ALVEC                ; lo address of library
    iny
    lda (TEMP1),y
    sta ALVEC+1              ; hi address of library
    beq LIBSKIP
    iny
    lda (TEMP1),y
    sta  ALBANK                 ; store bank #
    sec
    rts
LIBSKIP:
    clc
    rts
;
;-------------------------AUTOLOAD and CLOAD----------------------
CLOADMSG:
   .byte "cload>"
   .byte 0
BLOADMSG:
   .byte "bload>"
   .byte $0D, $0A, 0
;
; ( -- )     autoload a list of scripts
def_word "autoload", "autoload", 0
    jsr spull_0   ; get end of list
    lda TEMP1
    sta ALVEC     ; get lib addr vector
    lda TEMP1+1
    sta ALVEC+1   ; get lib addr vector
    jsr spull_0
    lda TEMP1
    sta ALBANK    ; get bank
    
    lda #1
    sta ALFLAG
    jmp next
;
;   core functions for autoload interaction with parser
;
ALOADTIB:
    lda ROM_BANK_REG
    sta TEMP5
    ; ********* BANK SWITCH
    lda ALBANK             ; backup, switch banks
    sta ROM_BANK_REG
    ldy #0
    lda #$20
    sta (TIB),y
ALOADLOOP:
    lda (ALVEC),y
    beq ALOADSKIP
    iny
    sta (TIB),y
    bra ALOADLOOP
ALOADSKIP:
    jsr ALOADCHKDONE
    ; ********* BANK SWITCH
    lda TEMP5              ; switch banks back
    sta ROM_BANK_REG
    iny
    rts                             ; y points at trailing space

ALOADCHKDONE:
    iny
    lda (ALVEC),y
    bne ALNOTSKIP                   ; calc next address if not done
    stz ALFLAG                      ; turn off autoload
    bra ALNOTDONE
ALNOTSKIP:
    tya
    clc
    adc ALVEC
    sta ALVEC
    bcc ALNOTDONE
    inc ALVEC+1
ALNOTDONE:
    dey
    rts
;    

; (a -- )       load a compile-able script from memory, zero term'd
def_word "cload", "cload", 0
    ;stz ALFLAG        ; clear autoload flag
CLOAD_IN:
    WSEQ_raw CLOADMSG
    ldy #ALVEC
    jsr spull        ; address from stack to TEMP1
    jsr spull_0      ; get bank addr
    lda TEMP1
    lda ROM_BANK_REG
    sta TEMP5         ; backup bank #
        ; ********* BANK SWITCH
    sta ALBANK
    sta ROM_BANK_REG  ; and switch banks
CLOAD_ENTER:
    ldy #0
    lda #$20
    sta (TIB), y       ; put space at start
CLOAD_LP:
    lda (ALVEC), y
    beq CLOAD_CONT     ; stops at first 0
    jsr WRITE_CHAR     ; echo char out so can see what's being pulled in
    iny                ; yep, skip
    sta (TIB), y
    bra CLOAD_LP
CLOAD_CONT:
    iny
    lda #$20
    sta (TIB),y        ; not sure but won't hurt to add a space
    lda #$0D
    jsr WRITE_CHAR
    lda #$0A
    jsr WRITE_CHAR     ; print CRLF
    lda #$20
    phy
    ldy #0
    sta (TIB), y       ; start with space
    ply
    sta (TIB), y       ; ends with space
    lda #0             ; mark eol with 0
    iny
    sta (TIB), y
    dey
    sta CURBUF        ; start it
;
    tya                ; calc next address if want to load more
    clc
    adc ALVEC
    sta ALVEC
    bcc CLSKIP
    inc ALVEC+1
CLSKIP:
    ; ********* BANK SWITCH
    lda TEMP5         ; restore bank #
    sta ROM_BANK_REG  ; and switch banks
    lda ALBANK
    sta TEMP1
    stz TEMP1+1
    jsr spush_0      ; push bank ahead of addr
    ldy #ALVEC
    jsr spush        ; push next addr on stack if wanted
.ifdef DEBUG
    jsr DUMPREG
.endif
    jsr token            ; massage the buffer, oh yeah
    jmp RESFIND           ; works perfectly!
;
;
;  BLOAD  -- see example in 'bload.s'
;
; (a -- )       load native code from memory, double zero term'd
;
def_word "bload", "bload", 0
BLOAD_IN:
    WSEQ_raw BLOADMSG
    jsr spull_0          ; address from stack to TEMP1

    jsr spull_1      ; get bank addr
    lda ROM_BANK_REG
    sta TEMP5         ; backup bank #
        ; ********* BANK SWITCH
    lda TEMP2
    sta ROM_BANK_REG  ; and switch banks  
    
BLAGAIN:
    lda NEXTHEAP
    sta BACKHEAP                ; backup NEXTHEAP to BACKHEAP
    lda NEXTHEAP + 1
    sta BACKHEAP + 1

BLHEAD:
    ldy #LASTHEAP
    jsr comma                    ; change NEXTHEAP to point to LASTHEAP  ('here' <= 'last')
    ldy #0                       ; copy it to heap: length and name
                                 ; code field comes with later proc
                                 ;
                                 ; NOTE:  This cannot pull more than 255 bytes including
                                 ;  leading or trailing zeros!
                                 ;
BLZEROSKIP:
    lda (TEMP1), y
    bne BLNSK1                  ; skip any LEADING zeros
    iny
    bra BLZEROSKIP
BLNSK1:
    tya
    ldx #TEMP1
    jsr addwx
    ldy #0
BLNLOOP:
    lda (TEMP1), y
    bne BLCOPY
    iny
    lda (TEMP1), y
    beq BLSKIP0
    dey
    lda #0
    bra BLCOPY
BLSKIP0:
    dey
    dey
    bra BLEND
BLCOPY:
    sta (NEXTHEAP), y
    iny
    bne BLNLOOP
BLEND:
    iny
    tya                          ; and update NEXTHEAP  :  'here' incremented by length
    ldx #NEXTHEAP
    jsr addwx
    iny
    iny
    tya
    ldx #TEMP1
    jsr addwx
BLFINISH:
    lda BACKHEAP
    sta LASTHEAP                ; bring back BACKHEAP to LASTHEAP
    lda BACKHEAP + 1
    sta LASTHEAP + 1
    jsr   BLTESTEND
    bcs   BLENDEND
    lda #'.'
    jsr   WRITE_CHAR
    jmp   BLAGAIN                  ; next word

BLENDEND:
        ; ********* BANK SWITCH
        ; restore backup
    lda TEMP5
    sta ROM_BANK_REG  ; and switch banks 
    
    jmp next

BLTESTEND:
    phy
    ldy #0
    lda (TEMP1), y
    cmp #'E'
    bne BLNOEND
    iny
    lda (TEMP1), y
    cmp #'N'
    bne BLNOEND
    iny
    lda (TEMP1), y
    cmp #'D'
    bne BLNOEND
    sec
    bcs BLTEND
BLNOEND:
    clc
BLTEND:
    ply
    rts
;
;
;
; ( -- )   ANSI clear screen
.ifdef ANSIOK
def_word "Acls", "Acls", 0
    jsr ANSICLS
    jmp next
;
; (c r -- )      ANSI screen position ESC[<r>;<c>f
def_word "Ascr", "Ascr", 0
    jsr spull_0
    ldx TEMP1
    jsr DEC2ASCII         ; digits end up in Z_MATH3
    lda Z_MATH3
    sta Z_ANSI1
    lda Z_MATH3+1
    sta Z_ANSI1+1        
    jsr spull_0
    ldx TEMP1
    jsr DEC2ASCII         ; digits end up in Z_MATH3
    lda Z_MATH3
    sta Z_ANSI2
    lda Z_MATH3+1
    sta Z_ANSI2+1      
    jsr ANSISCR
    jmp next
;
; (c -- )      ANSI attributes ESC[<c>m
def_word "Acol", "Acol", 0
    jsr spull_0
    ldx TEMP1
    jsr DEC2ASCII         ; digits end up in TEMP3
    lda Z_MATH3
    sta Z_ANSI1
    lda Z_MATH3+1
    sta Z_ANSI1+1 
    jsr ANSICOL    
    jmp next
.endif   ; ANSIOK
;
;--------------------------RANDOM #'s
; ( s s -- )   random #
def_word "rseed", "rseed", 0
    jsr spull_0
    lda TEMP1
    sta RSEED
    lda TEMP1+1
    sta RSEED+1
    jsr spull_0
    lda TEMP1
    sta RSEED+2
    lda TEMP1+1
    sta RSEED+3
    jmp next
; ( -- r)          16 bit rand -> stack
;
def_word "rand", "rand", 0
    jsr galois32o
    jmp RAND32IN
;
; ( -- r r)          32 bit rand -> stack
def_word "rand32", "rand32", 0
    jsr galois32o
    lda RSEED+2
    sta TEMP1
    lda RSEED+3
    sta TEMP1+1
    jsr spush_0
RAND32IN:
    lda RSEED
    sta TEMP1
    lda RSEED+1
    jmp keeps
;
;------------------------------MEMORY OPERATIONS----------------------------
;
; (as ae ad -- )    copy from $as thru $ae to $ad
def_word "memcpy", "memcpy", 0
    ldy #ZP_TEMP_VEC3
    jsr spull              ; dest addr
    ldy #ZP_TEMP_VEC2
    jsr spull              ; end
    ldy #ZP_TEMP_VEC
    jsr spull              ; start
    lda ZP_TEMP_VEC+1
    cmp ZP_TEMP_VEC2+1
    bcc MEMCPYDOIT
    bne MEMCPYEND
    lda ZP_TEMP_VEC
    cmp ZP_TEMP_VEC2
    bcs MEMCPYEND
MEMCPYDOIT:
    lda #1
    sta supprint
    jsr MEMCPY
    stz supprint
MEMCPYEND:
    jmp next
;
;                   free memory between BACKHEAP and MEMPTR
def_word "free", "free", 0
    lda MEMLAST
    sec
    sbc NEXTHEAP
    sta TEMP1
    lda MEMLAST+1
    sbc NEXTHEAP+1
    jmp keeps
;
; (daddr n -- ) start disassembly from daddr, do it
; $F800 is entry point for DISASM (low/high addr), C=1 for multiple opcodes, X for # of codes
;  ..or, since it's not much fun figuring out why WozMon is picky, use the regular DISASM
;  entry point instead.  simpler, and just shoe-horn address into Z_D_XAM, and run the loop here.
;
def_word "disasm", "disasm", 0
    jsr spull_1    ; # of instructions to print
    jsr spull_0    ; addr
    lda TEMP2
    cmp #$FE
    bcs DISEND
    lda #1           ; and ZP_D_STATE has to be =1 in order to show mnemonics etc
    sta ZP_D_STATE
    lda TEMP1+1
    sta ZP_D_XAM+1   ; gotta write the address here, since WozMon doesn't
    lda TEMP1
    sta ZP_D_XAM
DISLOOP:
     lda ZP_D_XAM+1
     jsr WRITE_BYTE   ; weird shit ensues if I try to do it in Wozmon/DISASM
     lda ZP_D_XAM
     jsr WRITE_BYTE    
     lda #':'
     jsr WRITE_CHAR  
     clc
     jsr DISASM
     WCRLF
     dec TEMP2
     beq DISSKIP
     bra DISLOOP
DISSKIP:     
    lda ZP_D_XAM
    sta TEMP1
    ldy ZP_D_XAM+1
    sty TEMP1+1
    jsr spush_0     ; push last address on stack, in case want to continue
DISEND:
    jmp next

; (jsaddr 0a 0y-- 0x) jump to external code with parms passed via A,Y, result in X
def_word "syscall", "syscall", 0
    jsr spull_2    ; parm to pass to y
    jsr spull_1    ; parm to pass to a
    jsr spull_0    ; addr
    lda TEMP1
    sta SYSCALL+1
    lda TEMP1+1
    sta SYSCALL+2
    ldy TEMP3
    lda TEMP2
    jsr SYSCALL
    jmp next
;
;  below must be in RAM to work
;
SYSCALL:
    jsr SCDUMMY        ; store into SYSCALL+1, +2 to customize jump
    txa                ; returned stuff in X
    beq SCSKIP         ; if returns zero, don't do anything else
    sta TEMP1          ; otherwise...
    stz TEMP1+1
    jsr spush_0        ; push result onto stack
    rts
SCSKIP:
    pla
    pla
    jmp errrtn
SCDUMMY:
    ldx #0
    rts
    
def_word "basic", "basic", 0   ; assumes that BASIC image is loaded in a ROM bank and available
    jsr WWARMSTART_ADDR        ;   after the bank switch.  This is a 'cold' start, with no warm return to Forth.
    lda #BASBANK               ; switch ROM bank to one with basic in it
    sta ROM_BANK_REG           ; at ZP $01, we hope
    jmp BASSTART               ; start BASIC
    
def_word "woz", "woz", 0       ; JSR to Wozmon rather than exit to it
    lda #'^'
    jsr WRITE_CHAR
    lda #$20
    jsr WRITE_CHAR
    lda #'H'
    jsr WRITE_CHAR
    lda #'F'
    jsr WRITE_CHAR
    WCRLF
    jsr MON_START
    jmp next
;
; -------------- various functions to copy data between memory and stack
;
; ( addr n -- w0 w1 ... w(n-1) )  push n words from memory to stack
;
def_word "memwn@", "memwnget", 0
    ldy #TEMP4
    jsr spull    ; get # WORDS
    jsr spull_1  ; get ptr addr
    jsr MEMLEN   ; returns TEMP3 w/maddr, length in TEMP1
    lda TEMP4    
    asl a
    sta TEMP4    ; now we know the bytes
    cmp TEMP1
    bcs DSGETNSK
    sta TEMP1
DSGETNSK:
    lda TEMP1
    cmp #$78      ; this is max size of stack I think.
    bcc DSGETNSK2
    jmp DSGETERR
DSGETNSK2:         ; do rest with below
    jmp DSGENTRY
;
; ( addr -- w w ... w )  push words from memory to stack
;     # of words dictated by size of memory allocated by malloc
;     during earlier call.
;
def_word "memw@", "memwget", 0
    jsr spull_1    ; get addr on memstack
    jsr MEMLEN     ; maddr in TEMP3, length in TEMP1
    lda TEMP1
    cmp #$78
    bcs DSGETERR
    lda TEMP1+1
    bne DSGETERR    ; too much data, can't push this on
    lda TEMP1
DSGENTRY:
    clc
    adc #3
    sta TEMP1
    ldy #3
DSGLOOP:
    lda (TEMP3),y
    sta TEMP2
    iny
    lda (TEMP3),y
    sta TEMP2+1
    iny
    phy
    jsr spush_1
    ply
    cpy TEMP1
    bne DSGLOOP
DSGEND:
    jmp next
DSGETERR:
    lda #ERR_SPTR   ; throw pointer error
    sta ERRFLAG
    jmp errrtn
;
; ( addr -- w w ... w )  read words from memory in reverse order,
;     push them on to stack.  Length dictated by allocated memory.
;   
def_word "rmemw@", "revmemget", 0
    jsr spull_1    ; get addr on memstack, into TEMP2
    jsr MEMLEN     ; maddr in TEMP3, length in TEMP1
    lda TEMP1
    cmp #$78
    bcs DSGETERR
    lda TEMP1+1     ; if this isn't zero, too much data
    bne DSGETERR
    lda TEMP1
    clc              ; advance over header
    adc #2           ; want this to be one byte short I think.
    tay              ; count down with y
RMEMWG_LP:
    jsr DUMPREG

    lda (TEMP3),y
    sta TEMP1+1
    dey
    lda (TEMP3),y
    sta TEMP1
    phy
    jsr spush_0
    ply
    dey
    bne   RMEMWG_LP
    jmp  next
;
; ( w w w..addr -- addr)    stores len BYTES (words * 2) from stack to memory
;
def_word "wmemn!", "wmemstn", 0
    jsr HSSETUP
    jsr DW_STFWD
    jsr spush_1      ; and push ptr addr back on stack
    jmp next

DW_STFWD:
    ldy #0            ; count up
DWFLOOP:
    lda DSPTR
    sec
    sbc #DSEND
    bcs DW_FWDEND
    phy
    jsr spull_0
    ply
    lda TEMP1
    sta (TEMP3),y
    iny
    lda TEMP1+1
    sta (TEMP3),y
    iny
    cpy TEMP5
    bne DWFLOOP
DW_FWDEND:
    rts
;
;
; ( 0c 0c 0c...addr -- addr)    stores len chars from stack
;
def_word "cmemn!", "cmemstn", 0
    jsr HSSETUP
    jsr HS_STFWD
    jsr spush_1      ; and push ptr addr back on stack
    jmp next

HS_STFWD:
    ldy #0            ; count up
HSRLOOP:
    lda DSPTR
    sec
    sbc #DSEND
    bcs HS_FWDEND
    phy
    jsr spull_0
    ply
    lda TEMP1
    sta (TEMP3),y
    iny
    cpy TEMP5
    bne HSRLOOP
HS_FWDEND:
    rts
;
; ( 0c 0c 0c...addr -- addr)  stores len chars from stack, reverse order
;
def_word "rcmemn!", "rcmemstn", 0
    jsr HSSETUP
    jsr HS_STREV
    jsr spush_1      ; and push ptr addr back on stack
    jmp next

HSSETUP:
    jsr spull_1     ; get addr from malloc run -> TEMP2
    jsr MEMLEN      ; length in TEMP1, maddr TEMP3
    lda TEMP1
    sta TEMP5
    lda TEMP3
    clc
    adc #3          ; calc offset to storage
    sta TEMP3
    bcc HSSETUPEND
    inc TEMP3+1
HSSETUPEND:
    rts

HS_STREV:
    ldy TEMP5            ; count down from length
    lda #0
    dey
    sta (TEMP3),y
HSFLOOP:
    lda DSPTR
    sec
    sbc #DSEND
    bcs HS_REVEND
    phy
    jsr spull_0
    ply
    lda TEMP1
    dey
    sta (TEMP3),y
    bne HSFLOOP
HS_REVEND:
    rts
;
;
.ifdef YSOUND
;
;                        word definitions for Yamaha 2151 sound chip
;
def_word "yinit", "yinit", 0
    jsr SOUND_INIT
    jmp next

def_word "ytest", "ytest", 0
    jsr SOUND_TEST
    jmp next

; ( xxaa -- )    send byte(a) to register(x) on yamaha 2151
def_word "ywrite", "ywrite", 0
    jsr spull_0
    ldx TEMP1+1
    lda TEMP1
    jsr YM_WRITE
    bcc YMGOOD
    jmp PUSHFALSE
YMGOOD:
    jmp PUSHTRUE
.endif
;
;----------------------------------------------------------------
;
;               STRING functions - most will work in tandem with the PAD, but
;        insz / INSTR does NOT
;
def_word "insz", "insz", 0   ; compare two strings, find smaller in larger
    jsr spull_2    ; TEMP3 has length of small string
    jsr spull_1    ; TEMP2 has addr of string to find
    jsr spull_0    ; TEMP1 has addr of string to search, zero termed
    stz DELIM
    jsr INSTR      ; returns offset in TEMP2
    jsr spush_1
    jmp next
;
;
INSTR:               ; TEMP1 has addr of string to search, zero termed
                     ; TEMP2 has addr of string to find
                     ; TEMP3 has length of search string
    ldy #0
    ldx #0
INSTRLP:
 ;   jsr DUMPREG
    
    lda (TEMP1),y
;    cmp DELIM
    beq INSTRNONE
    sec
    sbc (TEMP2),y
    inx
    iny
;    beq   INSTRNONE     ; if rolls over, stop
    and #$FF            ; just need a test
    bne INSTRINC
    cpx TEMP3
    beq INSTRFOUND
    bra INSTRLP
INSTRINC:
    dey
    dex
    bne INSTRINC
    iny
    dec TEMP2
    lda TEMP2
    cmp #$FF
    beq INSTRINC2
    bra INSTRLP
INSTRINC2:
    dec TEMP2+1
    bra INSTRLP    
INSTRFOUND:
    tya
    sec
    sbc TEMP3
    sta TEMP2
    bra INSTROK    ; skip
INSTRNONE:
    lda #$FF     ; dint find it.
    sta TEMP2    ; can't use 0 cuz could be legit offset
INSTROK:
    stz TEMP2+1
    rts
;
;       search for a byte in memory. Do not search more than $FF bytes
;    return OFFSET.  If no luck, return next page to search.
;
;    NOTE:  I need alternate ways to terminate this search, built in.
;
;   ( s1 s0 -- off ) 
def_word "bin&", "binamp", 0
    jsr spull_0   ; address to search
    jsr spull_1   ; byte to search for.  ignore MSB
    jsr BINAMP
    jsr spush_0
    jmp next
;
;   ( s1 s0 -- off )
def_word "bind&", "binampd", 0   ; search to delimeter at DELIM
    jsr spull_0   ; address to search
    jsr spull_1   ; byte to search for.  ignore MSB
    jsr BINAMPD
    jsr spush_0
    jmp next
;
;  ( s1 s0 len -- off )
def_word "bins&", "binamps", 0    ; search for binary seq in memory
    jsr spull_2   ; length
    jsr spull_0   ; address to search 
    jsr spull_1   ; binary seq to search for
    lda TEMP2
    sta TEMP4     ; backup to TEMP4
    lda TEMP2+1   
    sta TEMP4+1
    stz TEMP5     ; to tally offsets
BINSA_LOOP:   
    jsr BINSAMP
    bcs  BINSA_DONE
    inc TEMP5
    lda TEMP2
    sta TEMP1
    lda TEMP2+1
    sta TEMP1+1
    beq BINSA_NONE           ; if wrapped to zero, we're done looking
    lda TEMP4
    sta TEMP2
    lda TEMP4+1
    sta TEMP2+1
    bra BINSA_LOOP
BINSA_NONE:
    lda $FF
    sta TEMP2
    sta TEMP2+1    
BINSA_DONE:
    lda TEMP5
    sta TEMP2+1
    jsr spush_1   ; TEMP2 returns with offset or addr of next page
    jmp next
    
; ---------------    

BINSAMP:             ; TEMP1 - starting addr, TEMP2 - addr of seq, TEMP3 - length
    ldy #0
BINS_LP0:    
    ldx #0
BINS_LP1:

    jsr DUMPREG
    
    lda (TEMP1),y
    sec
    sbc (TEMP2),y
    beq   BINS_MATCH
    txa                ; NO match
    sta TEMP3+1        ; capture X
    tya
    sec
    sbc TEMP3+1
    tay
    iny
    beq   BINS_NONE
    lda TEMP2
    dec
    sta TEMP2
    cmp #$FF
    bne   BINS_SK0
    dec TEMP2+1
BINS_SK0:
    bra   BINS_LP0
BINS_MATCH:
    inx
    cpx TEMP3
    beq   BINS_DONE
    iny
    beq   BINS_NONE
    bne   BINS_LP1
BINS_DONE:
    tya
    inc a
    sec
    sbc TEMP3       ; subtract the length
    sta TEMP2      ; copy Y - len + 1 to TEMP2 for push
    stz TEMP2+1
    sec
    rts

BINS_NONE:          ; copy TEMP1+1 page back
    lda TEMP1       ; to TEMP2
    sta TEMP2
    lda TEMP1+1
    inc a
    sta TEMP2+1
    clc
    rts
; ---------------
BINAMP:
    ldy #0
BINAMPLP:
    lda (TEMP1),y
    cmp TEMP2
    beq BINAMP_FOUND
    iny
    beq BINAMP_NONE
    bra BINAMPLP
BINAMP_FOUND:
    stz TEMP1+1
    sty TEMP1          ; this is the offset, NOT the found address
    rts
BINAMP_NONE:
    inc TEMP1+1        ; and this is one page ahead, if NOT found
    rts
; ---------------
BINAMPD:               ; search until found or delimeter
    ldy #0
BINAMPDLP:
    lda (TEMP1),y
    cmp TEMP2
    beq BINAMP_FOUND
    cmp DELIM
    beq BINAMPD_NONE
    iny
    beq BINAMP_NONE    ; return next page if no results so far
    bra BINAMPDLP
BINAMPD_NONE:
    lda #$FF           ; not found before delimeter
    sta TEMP1+1
    iny                ; offset + 1 of delimeter
    sty TEMP1     
    rts
;
;----------- string words, with result back into PAD ----------------
; szlen, sztrim, sz+, szmid, szleft, szright, szlen
;
def_word "szlen", "szlen", 0
    jsr spull_1
    jsr   SZLEN
    lda TEMP6
    sta TEMP3
    stz TEMP3+1
    jsr spush_2
    jmp next
    
SZLEN:            ; assumes string in TEMP2
    ldy #$FF
SZLEN_LP:           ; find the end
    iny
    lda (TEMP2),y
    bne   SZLEN_LP
    sty TEMP6
    rts

; ( addr -- paddr )  TRIM
def_word "sztrim", "sztrim", 0                       ; trim leading and following spaces off string
    jsr spull_1      ; addr of string
    ldy #0
TRIM_LP0:           ; skip over spaces
    lda (TEMP2),y
    iny
    cmp #$20
    beq   TRIM_LP0
    sty TEMP1
    dec TEMP1       ; 'start'
TRIM_LP1:
    lda (TEMP2),y
    iny
    cmp #0         ; test
    bne   TRIM_LP1  ;  and then the end
    dey
TRIM_LP2:
    dey       ; now back up
    lda (TEMP2),y
    cmp #$20
    beq TRIM_LP2   ; find first non-space
    tya
    inc a
    inc a
    sta TEMP5
    clc
    sbc TEMP1
    sta TEMP5
  ; assumes addr in TEMP2, start in TEMP1, len in TEMP5    
    jmp   SZMID
;
; ( addr2 addr1 -- paddr[addr2+addr1] )   CONCAT
;
def_word "sz+", "concatz", 0       
    jsr spull_0    ; addr1
    jsr spull_1    ; addr2
    ldy #$FF
SZPL_LP02: 
    iny
    lda (TEMP2),y
    bne   SZPL_LP02  ;  find end of addr2
    sty TEMP5
    ldy #$FF    
SZPL_LP01:
    iny
    lda (TEMP1),y
    bne   SZPL_LP01  ;  find end of addr1
    tya
    clc
    adc TEMP5        ; and total length
    sta TEMP5
    jsr   NEWPBLANK  ; copy address in PADPTR and
                     ;   TEMP4 pointing at old start
    ldy #0      ; returns updated PADPTR, should be pointing at correct spot
SZPL_LP12:
    lda (TEMP2),y
    sta (PADPTR),y
    iny
    cmp #0
    bne  SZPL_LP12
SZPL_SK0:
    dey     ; may need another dey but we will see
    tya
    ldx #PADPTR
    jsr addwx       ; increment PADPTR by a
    ldy #0
SZPL_LP11:
    lda (TEMP1),y
    sta (PADPTR),y   ; includes final zero?
    beq   SZPL_FIN  
    iny
    bra   SZPL_LP11
SZPL_FIN:   
    iny 
    tya
    ldx #PADPTR
    jsr addwx       ; increment PADPTR by a
    jmp  NEWPAD_FIN
;         
; ( start len addr -- paddr )  MID$
def_word "szmid", "szmid", 0
    jsr spull_1    ; addr   -  must do bounds checking
    jsr SZLEN      ; len of TEMP2 str in TEMP6
    jsr spull_0    ; to make sure len and start are not out of bounds
    lda TEMP1
    sta TEMP5      ; len
    jsr spull_0
    lda TEMP5
    clc
    adc TEMP1
    ;
    sec            ; bounds check
    sbc TEMP6
    bcs   SZERR
    ;
SZMID:             ; assumes addr in TEMP2, start in TEMP1, len in TEMP5
    lda TEMP1      ; start
    ldx #TEMP2
    jsr addwx
    jmp   NEWPADN
;         
; ( len addr -- paddr )  LEFT$
def_word "szleft", "szleft", 0
    jsr spull_1    ; addr   -  must do bounds checking
    jsr SZLEN      ; len of TEMP2 str in TEMP6
    jsr spull_0    ; to make sure len not out of bounds
    lda TEMP1
    sta TEMP5       ; len
    ;
    sec            ; bounds check
    sbc TEMP6
    bcs   SZERR
    ;
    jmp   NEWPADN
; 
; ( len addr -- paddr )  RIGHT$
def_word "szright", "szright", 0
    jsr spull_1    ; addr   -  must do bounds checking
    jsr SZLEN      ; len of TEMP2 str in TEMP6
    jsr spull_0    ; to make sure len and start are not out of bounds
    lda TEMP1
    sta TEMP5       ; len
    ;
    sec            ; bounds check
    sbc TEMP6
    bcs   SZERR
    ;
    ldy #$FF
SZRT_LP0:
    iny
    lda (TEMP2),y
    bne   SZRT_LP0  ;  and then the end
    tya
    sec
    sbc TEMP5
    ldx #TEMP2
    jsr addwx
    jmp   NEWPADN   
;
;                   ; go HERE if bounds check doesn't pass
SZERR:
    jmp next
;
;----------------------------------------------------------------------------
;    hfa.s has HyForth assembler words now
;
;   but experimental stuff is here...
;
;   [ from hfa.s ]
;
;    The symbol table (8 byte records) will be a table set up as follows:
;  | pofflo | poffhi | type | addrlo | addrhi | worklo | workhi | reserved |
;
;  poff - offset from last .org
;  type - 'o', 'e', ':', '<', '>', '/', '+'
;  addr - address of symbol in table
;  work - two bytes for parameters per type 
;
;--------------------
;   TYPES:
;  o - .org directives; work = new origin
;  e - .end
;  : - returns value = lookup value
;          for 'defines', work = value
;          for 'labels',  work = last .org + offset
;  / - worklo = RELATIVE offset from label address  
;  < - worklo =  lo byte of label value
;  > - worklo =  hi byte of label value
;  + - work = lookup value + 1
;
;------------------
;   
;  ( parm1 parm0 laddr type off {srr} -- srrprev ) :  add a symbol record to record store, increment {srr}, return addr before incr
def_word "{_sr+", "symrecadd", 0
      ; PROBABLY do bounds checking of the symbol store here, eventually.
      ;  {_mksr should update a named memory loc with max record count.
      ;
    jsr spull_2        ; {srr}
    ldy #0
    lda (TEMP3),y      ; {srr} @ -> TEMP2
    sta TEMP2
    iny
    lda (TEMP3),y
    sta TEMP2+1
    ;
    jsr spull_0
    ldy #0
    lda TEMP1
    sta (TEMP2),y
    iny
    lda TEMP1+1
    sta (TEMP2),y  ; store offset
    jsr spull_0
    lda TEMP1
    iny
    sta (TEMP2),y  ; store type
    jsr spull_0
    iny
    lda TEMP1
    sta (TEMP2),y
    iny
    lda TEMP1+1
    sta (TEMP2),y   ; store label addr
    jsr spull_0
    iny
    lda TEMP1
    sta (TEMP2),y   ; store parm0
    jsr spull_0
    iny
    lda TEMP1
    sta (TEMP2),y   ; store parm1
    jsr spush_1    ; push address of record
    lda #8           ; {srr} @ 8 + -> TEMP2
    ldx #TEMP2
    jsr addwx     ; set TEMP2 to next record addr
    ldy #0
    lda TEMP2
    sta (TEMP3),y
    iny
    lda TEMP2+1
    sta (TEMP3),y    ; TEMP2 -> {srr} @
    jmp next
    

    
    
;
;  ( nrecs -- mhand )   
;def_word "{_mksr", "famksr", 0     ;     :  create sysbol store with malloc (nrecs * 8 bytes)
;
; : {_mksr 3 << lit [ $FA , ] malloc ;
; {sr} ! {sr} @ @ {srr} ! 
;
;    jsr spull_0
;    clc
;    asl TEMP1
;    rol TEMP1+1
;    clc
;    asl TEMP1
;    rol TEMP1+1
;    clc
;    asl TEMP1
;    rol TEMP1+1    ; multiply times 8
;    lda #$FA
;    sta TEMP2
;    stz TEMP2+1
;    jsr   MALLOC  ; returns handle in TEMP1  
;    jmp this
;
;----------------------------------------------------------------------------
;                     HyFedit - editor stuff
def_word "fedisp", "fedisp", 0
    jsr HFE_WARM                    ; note: as of 11/4/26, only diff between HFE_WARM and _COLD
    jmp next                        ; is a flag set to say which entry point was used.  May be more use later.
;
def_word "fed\", "fedtog", 0          ; toggles editor display on/off
    lda FEFLAG                        ; FEFLAG will also be general
    eor #$01                         ; toggle bit 0
    sta FEFLAG
    jmp next                        ; for it at GLNORMAL
;    
def_word "fea\", "featog", 0         ; toggle between single and double column mode
    lda FEFLAG                       ; FEFLAG will also be general
    eor #$02                         ; toggle bit 1
 ; ...or for three/four colums
 ;  cmp #6
 ;  beq featog_skip
 ;  clc
 ;  adc #2
 ;  bra fea_end
 ;  and #$F9             ; complement of $06
 fea_end:
    sta FEFLAG
    jsr HFE_SCRINIT                  ; reset rows/colums
                       ; SCRINIT should eventually recopy / trunc all existing row data also
    jmp next                    

def_word "febuf", "febuf", 0
    lda DSPTR                   ; if nothing in stack...
    cmp #DSEND                 
    bne FEBUF_RESET            ; then set FEBUF to SCRBUF
    jsr spull_0
    ldy TEMP1
    sty HFEBUF
    ldy TEMP1+1
    sty HFEBUF+1
    bra FEBUF_END
FEBUF_RESET:    
    ldy #<SCRBUF                ; initialize screen pointer
    sty HFEBUF                  ; HFE_BPTR is set up when 
    ldy #>SCRBUF                ;   HFE_SCRINIT is called.
    sty HFEBUF+1                
FEBUF_END:
    jmp next
;
;   copy data into current SCRBUF 
;   
def_word "fedit", "fedit", 0
    jsr spull_0               ; addr of data to import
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
    cpy HFECOLS
    beq FEDIT_EOL
    sta (HFE_BPTR),y
    bra FEDIT_LP1
FEDIT_EOL:
    lda #0
    dey
    sta (HFE_BPTR),y    
    lda HFE_BPTR
    clc
    adc HFECOLS                 ; instead of hardcoded to #$40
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
def_word "feclr", "feclr", 0
    jsr CLR_SCREENBUF
    jmp next
;
;    ADD TEXT FROM STRING TO BUFFER
;
def_word "feadd", "feadd", 0
    jsr spull_0                  ; get addr of string to add, in TEMP1
    lda HFEROWS
    dec
    cmp HFE_CV
    bcc  FEADDNEXT               ; failed bounds check
    lda HFE_CV
    sta TEMP2
    
    jsr FELIN                   ; row in TEMP2 -> address, destroys Y  
    jsr FECPY                    ; src addr in TEMP1 returns # of chars copied in Y
    
    sty TEMP1                    ; reuse TEMP1 for chars copied
    stz TEMP1+1
    jsr spush_0                  ; push # of chars
    inc HFE_CV                 ; update cursor row pos
    lda #0
    sta HFE_CH                 ; and columns too
FEADDNEXT:
    jmp next

def_word "felin", "felin", 0       ; calc address in buffer for a given line and column
    jsr spull_1                    ; row in TEMP2
    jsr spull_2                    ; column in TEMP3
    lda TEMP2
    cmp HFECOLS                    ; do bounds checking first
    beq FELNXT
    bcs FELNXT
    lda TEMP3
    cmp HFEROWS
    beq FELNXT
    bcs FELNXT      
    jsr FELIN                   ; addr will end up in TEMP2
    lda TEMP2
    clc
    adc TEMP3                    ; now add column to addr
    sta TEMP2
    bcc FEL2SK
    inc TEMP2+1
FEL2SK:
    jsr spush_1
FELNXT:
    clc
    jmp next

    
;    SET CURRENT VERTICAL CURSOR POS - row
def_word "ferow!", "ferow_g", 0
    jsr spull_0
    lda TEMP1
    sta HFE_CV
    jmp next
;
;    SET CURRENT HORIZONTAL CURSOR POS - column    
def_word "fecol!", "fecol_g", 0
    jsr spull_0
    lda TEMP1
    sta HFE_CH
    jmp next
;
;    GET COORDINATES OF CURSOR
def_word "ferc@", "ferc_get", 0
    stz TEMP1+1
    lda HFE_CV
    sta TEMP1
    jsr spush_0
    lda HFE_CH
    sta TEMP1
    jsr spush_0
    jmp next
;----------------------------------------------------------------------------
HYWORDS_END:
;  end hywords.s
;----------------------------------------------------------------------------