;
;  hfa.s  - split from 'hywords.s' 11/27/26 
;
;  RAM code for the HyForth assembler
;
;  ROM code is in 'hfa_rom.s'
;
; enable (=1) 'HFA' in hyforth.s to load
;
;-----------------------------------------------------------------------------
;                     HFA - HyForth mini-assembler
;
;
;  Three passes of assembler
;   1)  convert a 'mnemonic' line of assembly e.g. 'LDAiy F0' to machine code
;          q^LDAiy F0^
;          {_mnsz@ pad@ @ 3 + 3 insz   ( -- off )
;          {_mno@ bin&                 ( -- bop )
;          pad@ @ 6 + {_asz&           ( -- bop am )
;          {_bop&                      ( -- f len op )
;          pad@ @ 8 + c@ x2bin          ( -- obmsb f len op )
;          pad@ @ 9 + c@ x2bin          ( -- oblsb obmsb f len op )
;
;   2) use '{org}' to set origin of new code
;
;
;
;------------------------------------------------------------------------------
;
;  THESE must go in RAM
;
FA_DATA:
U_SYMBOLS:  .byte $00, $98
U_LAST:  .byte $00, $98
U_PREV:  .byte 0,0
;
;
;  below moved to hfa_rom.s
;
;def_word "{_su+", "symadd", 0
;def_word "{_su-", "symrmv", 0
;def_word "{_xsu", "symclr", 0
;def_word "{_ssy@", "ssytblget", 0
;def_word "{_usyd", "usymdump", 0
;def_word "{_ssyd", "ssymdump", 0
;def_word "{_ops@", "faopsget", 0
;def_word "{_adm@", "faadmget", 0
;def_word "{_mnsz@", "famnszget", 0
;def_word "{_mno@", "famnoget", 0
;def_word "{_m2s&", "fam2samp", 0  
;def_word "{_asz&", "faaszamp", 0
;def_word "{_bop&", "fabaseopscan", 0
;def_word "{_opa&", "faopasscan", 0
;
;
;   end of hfa.s
;