SECTOR_SIZE   = 0800h                            ; 2 KB - Cant be smaller than 2KB and must start on a 2KB boundary
CHECKSUM_SIZE = 1                                ; checksum size - 1 byte

; RELOCATE CONSTANTS
RELOC_SEGMENT = 07C0h                            ; relocation segment
RELOC_ADDRESS = 0h                               ; relocation offset

org 0h

sector_start:                                    ; code start

db 0x55                                          ; boot signature
db 0xAA                                          ; boot signature
db SECTOR_SIZE/512                               ; 2KB / 512 bytes

boot_start:                                      ; expansion rom start
    push ds                                      ; save ds
    xor ax, ax
    mov ds, ax
    
    mov ax, [0x0064]                             ; get INT19h offset
    mov [0x0124], ax                             ; copy to INT49

    mov ax, [0x0066]                             ; get INT19h segment
    mov [0x0126], ax                             ; copy to INT49
      
    mov word [0x0064], boot_reloc                ; hook INT19h
    mov [0x0066], cs
    pop ds                                       ; load ds

    retf                                         ; return to BIOS

; Relocate to RAM
boot_reloc:
    cld
    push cs
    pop ds                                       ; DS = CS
    xor si, si                                   ; SI = CODE START

    mov ax, RELOC_SEGMENT
    mov es, ax                                   ; ES = RELOCATION SEGMENT
    mov di, RELOC_ADDRESS                        ; DI = RELOCATION ADDRESS
    mov cx, sector_end-sector_start              ; CX = CODE SIZE
    rep movsb                                    ; copy self to RAM

    mov ax, RELOC_SEGMENT                        ; set segment registers
    mov ds, ax
    mov es, ax                                   ; ES = DS
    
    jmp RELOC_SEGMENT:RELOC_ADDRESS+game_init    ; jump to relocated code

do_int19:
    int 049h
    hlt

include 'life.asm'

sector_end:

; fill the rest of the sector with zeros
times (SECTOR_SIZE-CHECKSUM_SIZE-($-sector_start)) db 0

db 0x00                                          ; ros checksum placeholder
