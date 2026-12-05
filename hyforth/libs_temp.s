;----------------------------------------------------------------------
;  library management
;
def_word "lib", "lib", 0
    jsr spull_2                 ; nth library
    lda #>lib_jumptable
    sta TEMP1+1            
    ldx TEMP3               ; check that TEMP3 is not neg or out of bounds       
    dex                     ; need it 0 - LASTLIB-1 indexed
    bmi LIBNGEND
    ;
    ;                       ; bounds checking?
    jsr GETLIBENTRY       ; ALVEC has addr of lib entry, ALBANK has bank #
    bcc LIBNGEND
    lda ROM_BANK_REG 
    sta TEMP6       ; backup so can switch back
    lda ALBANK
    sta ROM_BANK_REG   ; switched to bank
    ldy #0
LIBWLOOP:
    lda (ALVEC),y      ; ALVEC,0 should point at name of entry, step through
    beq LIBWEND        ;  entry via y.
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
    lda TEMP6          ; bank # from backup
    sta ROM_BANK_REG   ; switched backup
LIBNGEND:
    jmp next
;
;
def_word "libs", "libs", 0
    jsr print_libtable
    jmp next
    
print_libtable:
    lda #>lib_jumptable
    sta TEMP1+1
    ldx #0
LIBSLOOP:
    jsr GETLIBENTRY    ; looks up lib entry #x, uses TEMP 1, sets up ALVEC, ALBANK = bank#
    bcc LIBSEND        ; C=0 (no entry)
    inx
    ;  BANK SWITCH
    lda ROM_BANK_REG 
    sta TEMP6       ; backup so can switch back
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
    ; and switch back
    lda TEMP6              ; restore original bank
    sta ROM_BANK_REG       ; switched to bank
LIBSEND:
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
    lda (TEMP1),y              ; should be 0,0 to end jump table
    sta ALVEC
    iny
    ora (TEMP1),y
    beq LIBSKIP
    lda (TEMP1),y
    sta ALVEC+1              ; hi address of library
    iny
    lda (TEMP1),y
    sta  ALBANK                 ; store bank #
    sec
    rts
LIBSKIP:
    clc
    rts
;