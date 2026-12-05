;
;   prom1.s
;
;   paged_rom bank 1 code and data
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
;   LOAD Hydra BASIC  - yep, it worked.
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
.segment "LIBRARY_BANK3"
ROM_BANK3_START:
.byte "PROM BANK 3"
.res 5

ROM_BANK3_END:
.res ($4000 - (ROM_BANK3_END - ROM_BANK3_START))                   ; make sure these all add up to $4000, for now
;