# Host adapters for the Watcom register convention. EBX/ECX specify source
# left/top. The stack carries right/bottom and destination left/top. The
# callee discards all four arguments. The ordinary game owns all surfaces.

.macro copy_canvas x, y
    push \y
    push \x
    push 479
    push 639
    xor ecx, ecx
    xor ebx, ebx
    call 0x4024e0
.endm

# Upper-level menus still use the game's native canvas. Only center the known
# map buffer. Other 640-wide sources can also be private scratch surfaces.
present_surface:
    pushad
    mov esi, eax
    mov edx, offset flat:primary_surface
    cmp DWORD PTR [esi], offset flat:surface
    je .Lphysical
    cmp esi, DWORD PTR [map_surface]
    jne .Lnative
    cmp DWORD PTR [esi], 0x01e00280
    jne .Lnative
    cmp esi, [menu_canvas]
    jne .Lcenter
    mov edi, [play_canvas]
    test edi, edi
    je .Lcenter
    cmp DWORD PTR [edi], offset flat:surface
    jne .Lcenter
    # Both title passes need clean margins. Stage the centered image in
    # the idle map buffer and present it with the physical pitch.
    cld
    push 0
    push 4                         # Title
    push DWORD PTR [esi+4]
    push DWORD PTR [edi+4]
    push offset flat:height
    push offset flat:width
    call DWORD PTR [C4K_Canvas_v1]
    add esp, 24
    mov edx, offset flat:primary_surface
    test eax, eax
    mov eax, edi
    jne .Lphysical
    mov eax, esi
.Lcenter:
    copy_canvas "offset flat:origin_x", "offset flat:origin_y"
    jmp .Lpresent_done
.Lnative:
    copy_canvas 0, 0
    jmp .Lpresent_done
.Lphysical:
    push 0
    push 0
    push offset flat:height-1
    push offset flat:width-1
    xor ebx, ebx
    xor ecx, ecx
    call 0x4024e0
.Lpresent_done:
    popad
    ret

.global list_outline
list_outline:
    pushfd
    add edx, offset flat:origin_x
    add ecx, offset flat:origin_x
    add ebx, offset flat:origin_y
    add DWORD PTR [esp+8], offset flat:origin_y
    popfd
    jmp 0x460bb0

.global list_blit
list_blit:
    pushfd
    add DWORD PTR [esp+16], offset flat:origin_x
    add DWORD PTR [esp+20], offset flat:origin_y
    popfd
    jmp 0x4024e0

.global cursor_extent
cursor_extent:
    push offset flat:height
    mov ecx, offset flat:width
    mov eax, [esi+60]
    xor ebx, ebx
    xor edx, edx
    mov DWORD PTR [eax+32], 0
    mov eax, esi
    call 0x460b20
    jmp 0x460e37

# Clamp the backing rectangle as well as its visible outline. Empty updates
# return via the native no-op path. limit_y returns the final comparison flags.
.global limit_x
limit_x:
    push esi
    push ebp
    mov esi, [world_ptr]
    mov bp, WORD PTR [minimap_origin]
    add bp, WORD PTR [minimap_size]
    dec bp
    cmp ax, bp
    ja 0x40d6c7
    cmp bx, bp
    jbe 0x40d568
    mov bx, bp
    jmp 0x40d568

.global limit_y
limit_y:
    cmp bp, cx
    ja .Lskip_y
    cmp dx, bp
    jae .Lcompare
    mov dx, bp
.Lcompare:
    cmp dx, si
.Lskip_y:
    ret

# The title loop loads packed PCX rows through the same global that the
# world uses. Keep its original 640x480 allocation and reuse one wide map
# across games. Leave scratch surfaces and the castle's temporary owner alone.
.global title_surface
title_surface:
    mov eax, [map_surface]          # displaced source load before the PCX call
    pushfd
    test eax, eax
    je .Ltitle_done
    cmp eax, [play_canvas]
    jne .Lcheck_title
    cmp DWORD PTR [menu_canvas], 0
    je .Ltitle_done
    mov eax, [menu_canvas]
    call select_canvas
    jmp .Ltitle_done
.Lcheck_title:
    cmp DWORD PTR [eax], 0x01e00280
    jne .Ltitle_done
    mov [menu_canvas], eax
.Ltitle_done:
    popfd
    ret

select_canvas:
    push edx
    mov edx, [map_surface]
    test edx, edx
    je .Lselect
    cmp edx, [render_device]
    jne .Lselect
    mov [render_device], eax
.Lselect:
    mov [map_surface], eax
    pop edx
    ret

ensure_surface:
    mov eax, [map_surface]
    test eax, eax
    je .Lallocate
    cmp DWORD PTR [eax], offset flat:surface
    je .Lready
    cmp eax, [menu_canvas]
    jne .Lallocate
    mov eax, [play_canvas]
    test eax, eax
    jne select_canvas
.Lallocate:
    mov eax, 0xbc
    call 0x461c00
    test eax, eax
    je .Lready
    push ebx
    mov ebx, offset flat:height
    mov edx, offset flat:width
    call 0x403d70
    pop ebx
    test eax, eax
    je .Lready
    mov edx, [map_surface]
    cmp edx, [menu_canvas]
    jne select_canvas
    mov [play_canvas], eax
    jmp select_canvas
.Lready:
    ret

.macro bound dimension, scroll, count
    mov ebx, [eax+\dimension]
    sub ebx, offset flat:\count
    jns 1f
    xor ebx, ebx
1:
    cmp [eax+\scroll], ebx
    jle 2f
    mov [eax+\scroll], ebx
2:
.endm

.global map_init
map_init:
    pushad
    call ensure_surface
    mov eax, [world_ptr]
    test eax, eax
    je .Lready_map
    bound 0x222e0, 0x222e8, columns
    bound 0x222e4, 0x222ec, rows
.Lready_map:
    popad
    call 0x40d850
    jmp 0x40b76f

# The castle fallback wrappers arrive with the caller's PUSHAD still on
# the stack. Use the same centered copy path as the tactical screen.
castle_recenter:
    popad
    pushad
    call save_canvas
    call ensure_surface
    jmp recenter_canvas
room_recenter:
    popad
    pushad
    call save_canvas
recenter_canvas:
    mov eax, [map_surface]
    test eax, eax
    je .Lcenter_done
    cmp DWORD PTR [eax], offset flat:surface
    jne .Lcenter_done
    call 0x401e60
    mov edx, [map_surface]
    mov eax, offset flat:primary_surface
    copy_canvas "offset flat:origin_x", "offset flat:origin_y"
.Lcenter_done:
    popad
    ret
save_canvas:
    mov eax, [map_surface]
    mov edx, offset flat:primary_surface
    copy_canvas 0, 0
    ret

.global battle_present
battle_present:
    cmp DWORD PTR [battle_state], 0
    je .Lpresent
    call center_battle
.Lpresent:
    jmp 0x460ea0
center_battle:
    pushad
    call save_canvas
    jmp recenter_canvas

# Tactical cursor positions are stored in fixed point. Translate both axes
# just for the duration of a native hit test and restore the physical values.
.macro battle_cursor_move op
    push ecx
    push edx
    mov cl, BYTE PTR [mouse_shift]
    mov edx, offset flat:origin_x
    shl edx, cl
    \op DWORD PTR [mouse_x], edx
    mov edx, offset flat:origin_y
    shl edx, cl
    \op DWORD PTR [mouse_y], edx
    pop edx
    pop ecx
.endm

.global battle_cursor
battle_cursor:
    battle_cursor_move sub
    call 0x42cb50
    battle_cursor_move add
    ret

.global battle_poll
battle_poll:
    battle_cursor_move sub
    call 0x419dc0
    battle_cursor_move add
    jmp 0x42e506

# A non-map owner can request the frame before the terrain renderer is
# available. Repeat only the two narrow bands, clipping the last segment.
.macro repeat_band vertical, display
    pushad
    .if \vertical
        push esi
        push 0
        lea eax, [eax+359]
        push eax
        push 31
        xor ebx, ebx
        mov ecx, 360
    .else
        push 0
        push esi
        push 15
        lea eax, [eax+479]
        push eax
        mov ebx, 480
        xor ecx, ecx
    .endif
    mov eax, [map_surface]
    .if \display
        xor edx, edx
    .else
        mov edx, eax
    .endif
    call 0x4024e0
    popad
.endm

extend_frame:
    pushad
    mov edi, [esp+8]
    mov esi, 480
    mov ebp, offset flat:height-480
.Lvertical:
    mov eax, ebp
    cmp eax, 120
    jbe .Lleft
    mov eax, 120
.Lleft:
    repeat_band 1, 0
    test edi, edi
    je .Ldown
    repeat_band 1, 1
.Ldown:
    add esi, eax
    sub ebp, eax
    jnz .Lvertical
    mov esi, 640
    mov ebp, offset flat:width-640
.Lhorizontal:
    mov eax, ebp
    cmp eax, 160
    jbe .Ltop
    mov eax, 160
.Ltop:
    repeat_band 0, 0
    test edi, edi
    je .Lright
    repeat_band 0, 1
.Lright:
    add esi, eax
    sub ebp, eax
    jnz .Lhorizontal
    popad
    test ebp, ebp
    je 0x4189a3
    jmp 0x4187b7
