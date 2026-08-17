org 0100h

boot_start:
    jmp game_init

do_int19:
    ret

include 'life.asm'
