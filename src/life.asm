
; VIDEO CONSTANTS
VIDEO_SEGMENT = 0B800h                           ; video segment

VIEW_WIDTH    = 40                               ; total view width
VIEW_HEIGHT   = 25                               ; total view height
VIEW_SIZE     = VIEW_WIDTH*VIEW_HEIGHT           ; total view size

mode db ?                                        ; mode selection; 0 = edit; 1 = sim
pos:
pos_x db ?                                       ; cell pos x
pos_y db ?                                       ; cell pos y

has_key db ?                                     ; has scancode
scancode db ?                                    ; scancode byte

arr1 dw 0                                        ; pointer to cell state
arr2 dw 0                                        ; pointer to cell state

NEIGHBOR_OFFSETS:
    dw -(VIEW_WIDTH+1)
    dw -VIEW_WIDTH
    dw -(VIEW_WIDTH-1)
    dw -1
    dw +1
    dw +(VIEW_WIDTH-1)
    dw +VIEW_WIDTH
    dw +(VIEW_WIDTH+1)
    
; GAME Init
game_init:   
    push cs
    pop es
    mov ax, 02000h                               ; cell states start at 0x2000
    mov di, ax
    mov [arr1], ax
    add ax, VIEW_SIZE                            ; second cell states start at 0x2000 + VIEW_SIZE
    mov [arr2], ax

    cld
    ; clear arrays
    mov cx, VIEW_SIZE/2
    xor ax, ax
    rep stosw

    ; clear video ram
    mov ax, VIDEO_SEGMENT
    mov es, ax
    xor di, di
    mov cx, VIEW_SIZE*2
    mov ax, 000DBh                               ; char = DB, attrib = 00
    rep stosw

    mov [mode], 0                                ; set default mode (edit)
    
; GAME Loop
game_loop:
    call get_key                                 ; get scancode
    jnc l1                                       ; got scancode?
    
    cmp al, 01Bh                                 ; escape?
    jz do_int19                                  ; yes, do int19

    cmp al, 0Dh                                  ; enter?
    jnz l0                                       ; no      
    xor [mode], 1                                ; yes, select mode (edit or sim)
l0:
    cmp al, 'c'                                  ; c?
    jnz l1                                       ; no, do mode update      
    jmp game_init                                ; yes, reset
l1:
    mov al, [mode]                               ; get mode
    cmp al, 0                                    ; edit mode?
    jnz sim_loop                                 ; no, update sim
    jmp edit_loop                                ; yes, update edit

; SIMULATION Loop
sim_loop:
    mov ax, ds
    mov es, ax                                   ; set ES = code segment
    
    mov si, [arr1]
    mov di, [arr2]
    mov cx, VIEW_SIZE/2
    rep movsw                                    ; make copy of cell states.

    xor dh, dh                                   ; zero pos y
pos_y_loop:

    xor dl, dl                                   ; zero pos x
pos_x_loop:
    call get_cell_index                          ; get cell offset in SI
    mov bx, [arr2]
    call count_cell_neighbours                   ; get cell neighbour count in CL
    mov ah, [bx+si]                              ; get cell state
    
    mov bx, [arr1]                               ; get working array in BX

    cmp ah, 1                                    ; cell alive?
    jz alive_cell                                ; yes
dead_cell:                                       ; no
    cmp cl, 3                                    ; 3 neighbours alive?
    jz changing_cell                             ; yes
    jmp l2                                       ; no
alive_cell:
    cmp cl, 2                                    ; less than 2 neighbours?
    jl changing_cell                             ; yes
    cmp cl, 3                                    ; greater than 3 neighbours?
    jg changing_cell                             ; yes
    jmp l2                                       ; no
 
changing_cell:
    xor byte [bx+si], 1                          ; toggle cell state

l2:
    mov ah, [bx+si]                              ; get cell state
    call render_cell                             ; render cell state

    inc dl
    cmp dl, VIEW_WIDTH                           ; row done?
    jz l3                                        ; yes, next row
    jmp pos_x_loop                               ; no
l3:
    inc dh
    cmp dh, VIEW_HEIGHT                          ; column done?
    jz l4                                        ; yes
    jmp pos_y_loop                               ; no
l4:
    jmp game_loop                                ; done

; EDIT Loop
edit_loop:
    mov dx, [pos]                                ; get pos
    call get_cell_index                          ; get cell offset in SI       
    mov bx, [arr1]                               ; get working array in BX
    
    cmp [has_key], 1                             ; have scancode?
    jnz l12                                      ; no, render cursor
edit_loop_check_key:                             ; yes, check key
    mov ah, [bx+si]                              ; get old cell state
    call render_cell                             ; render old cell state

    mov ah, [scancode]                           ; get scancode
    
    cmp ah, 048h                                 ; up arrow?
    jnz l5                                       ; no, check next key
    dec dh                                       ; yes, update pos y
l5:
    cmp ah, 050h                                 ; down arrow?
    jnz l6                                       ; no, check next key
    inc dh                                       ; yes, update pos y
l6:
    cmp ah, 04Bh                                 ; left arrow?
    jnz l7                                       ; no, check next key
    dec dl                                       ; yes, update pos x
l7:
    cmp ah, 04Dh                                 ; right arrow?
    jnz l8                                       ; no, check next key
    inc dl                                       ; yes, update pos x
l8:
    cmp ah, 039h                                 ; spacebar?
    jz edit_loop_toggle_cell                     ; yes, toggle cell

    cmp dl, 0FFh                                 ; pos x neg?
    jnz l9                                       ; no
    mov dl, VIEW_WIDTH-1                         ; yes, wrap
l9:
    cmp dl, VIEW_WIDTH-1                         ; pos x overrun?
    jle l10                                      ; no
    mov dl, 0                                    ; yes, wrap
l10:
    cmp dh, 0FFh                                 ; pos y neg?
    jnz l11                                      ; no
    mov dh, VIEW_HEIGHT-1                        ; yes, wrap
l11:
    cmp dh, VIEW_HEIGHT-1                        ; pos y overrun?
    jle l12                                      ; no
    mov dh, 0                                    ; yes, wrap
l12:
    call get_cell_index                          ; get cell offset in SI
    mov ah, 0Fh                                  ; get cell cursor color
    call render_cell                             ; render cell cursor
    mov [pos], dx                                ; save new pos

edit_loop_done:
    jmp game_loop                                ; done

edit_loop_toggle_cell:
    xor byte [bx+si], 1                          ; toggle cell state
    jmp edit_loop_done                           ; done

count_cell_neighbours:
    xor cx, cx
    mov bp, NEIGHBOR_OFFSETS
    mov ax, 8
l13:
    mov di, [ds:bp]
    add di, si
    cmp di, VIEW_SIZE
    jae l14                                      ; out of bounds
    add cl, [bx+di]
l14:
    add bp, 2
    dec ax
    jnz l13

    ret

; Get cell index in SI. from y in DH and x in DL
get_cell_index:
    push dx
    mov al, dh                                   ; y
    xor ah, ah                                   ; clear upper byte
    mov bl, VIEW_WIDTH
    mul bl                                       ; y * width
    
    xor dh, dh
    add ax, dx                                   ; (y * width) + x
    mov si, ax                                   ; save to SI
    pop dx
    ret

render_cell:
    mov bp, VIDEO_SEGMENT
    mov es, bp                                   ; set ES = video segment
    mov cx, 2
    mov di, si
    shl di, cl                                   ; cal video address
    mov al, 0DBh                                 ; char = DB, attrib = 00
    cld
    rep stosw
    ret

; Get key. ASCII in AL, SCANCODE in AH 
get_key:
    mov ah, 01h
    int 16h
    mov byte [has_key], 0                        ; no key
    clc                                          ; cy = 0
    jz l15                                       ; key?
    
    mov byte [has_key], 1                        ; yes, indicate active scancode
    mov byte [scancode], ah                      ; save scancode

    xor ah, ah                                   ; remove key from the buffer 
    int 16h
    stc                                          ; cy = 1
l15:
    ret
