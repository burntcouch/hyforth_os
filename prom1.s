;
;   prom1.s
;
;   paged_rom bank 1 - 3
;
;---------------------------------------------------
;
;      BANK 1 -- BANK 1 -- BANK 1
;
.segment "FORTH_LIB_BANK1"
ROM_BANK1_START:
.byte "PROM BANK 1"
LT_B1TEST:
.byte "BANK1TEST"
.byte 0
.byte "C"
.byte >b1test
.byte <b1test
b1test:
.byte "q^Loading Bank 1 test library...^ .psz"
.byte 0, 0                           
b1test_end0:
;
;   LOAD HyForth ASM stuff
;
.include "hfa_rom.s"
;
ROM_BANK1_END:
.res ($4000 - (ROM_BANK1_END - ROM_BANK1_START))                   ; make sure these all add up to $4000, for now
;
;---------------------------------------------------
;
;      BANK 2 -- BANK 2 -- BANK 2
;
;         LOAD Hydra BASIC
;
BASBANK = 2                                          ; then Forth knows where BASIC is
BASSTART = $A000
.segment "HYBAS_BANK2"
ROM_BANK2_START:
.incbin "incbin/hydrabas.bin"                        ; it is also a $4000 sized image, so no need for padding to BANK3
ROM_BANK2_END:
;.res ($4000 - (ROM_BANK2_END - ROM_BANK2_START))          ; so that image ends up right size, if NOT $4000
                                                           ;  not needed, since BASIC image is sized to full bank
;---------------------------------------------------
;
;      BANK 3 -- BANK 3 -- BANK 3
;
;
;
.segment "LIBRARY_BANK3"
ROM_BANK3_START:
.byte "PROM BANK 3"
.res 5
ASM_EXAMPLE:
.byte ".o 8800", 0
.byte "  JMP :START", 0
.byte ":STR01", 0
.byte ".b 41 42 43 44 0D 0A 00", 0
.byte ".r 3", 0
.byte ":START", 0
.byte "  LDYn 00", 0
.byte "  LDAn <STR01", 0
.byte "  STAz :TEMP1", 0
.byte "  LDAn >STR01", 0
.byte "  STAz +TEMP1", 0
.byte ":LOOP0", 0
.byte "  LDAiy :TEMP1", 0
.byte "  JSR :WRCHR", 0
.byte "  BEQ /END00", 0
.byte "  INY", 0
.byte "  BRA /LOOP0", 0
.byte ":END00", 0
.byte "  RTS", 0, 0
ROM_BANK3_END:
.res ($4000 - (ROM_BANK3_END - ROM_BANK3_START))                   ; make sure these all add up to $4000, for now
;