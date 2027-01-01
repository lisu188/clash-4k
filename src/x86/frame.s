# Complete the two partial bands left by the native whole-tile loops.
# EAX is the draw mode (0 or 1). A failure must survive later successful cells.
edge_full:
    pushad
    mov ebp, esp
    sub esp, 12
    cmp DWORD PTR [ebp+28], 1
    ja .Ledge_bad
    mov DWORD PTR [ebp-4], 1
    mov DWORD PTR [ebp-8], 0
.Lrow:
    mov eax, offset flat:columns
    cmp DWORD PTR [ebp-8], offset flat:rows
    jb .Lstart
    xor eax, eax
.Lstart:
    mov [ebp-12], eax
.Ltile:
    mov eax, [ebp-12]
    cmp eax, offset flat:visible_x
    jae .Lnext
    mov ebx, [ebp-8]
    mov esi, [ebp+28]
    push ebp
    call cells_edge
    pop ebp
    test eax, eax
    jnz .Lok
    mov DWORD PTR [ebp-4], 0
.Lok:
    inc DWORD PTR [ebp-12]
    jmp .Ltile
.Lnext:
    inc DWORD PTR [ebp-8]
    cmp DWORD PTR [ebp-8], offset flat:visible_y
    jb .Lrow
    mov eax, [ebp-4]
    jmp .Ledge_return
.Ledge_bad:
    xor eax, eax
.Ledge_return:
    mov [ebp+28], eax
    mov esp, ebp
    popad
    ret

# Both redraw paths use one painter. Only a map redraw may touch the margins.
# Validate all five sprites before the first native call, including the S32
# width, height, encoding and non-null stream. No pixels are stored in the DLL.
.macro frame_sprite index, w, h
    mov eax, [edx+4*\index]
    test eax, eax
    jz .Lreject
    cmp DWORD PTR [eax], (\h << 16) | \w
    jne .Lreject
    cmp WORD PTR [eax+4], 0
    jne .Lreject
    cmp DWORD PTR [eax+10], 0
    je .Lreject
.endm

draw_map_frame:
    pushfd
    pushad
    mov eax, 1
    jmp .Lprepare
draw_ui_frame:
    pushfd
    pushad
    xor eax, eax
.Lprepare:
    mov ebp, esp
    # Map, original target, mode, sprite table, plan, count and 56 Draw records.
    sub esp, 24 + 56*28
    mov [ebp-12], eax
    mov eax, [render_device]
    mov [ebp-8], eax
    mov eax, [map_surface]
    test eax, eax
    je .Lreject
    cmp eax, offset flat:primary_surface
    je .Lreject
    cmp DWORD PTR [eax], offset flat:surface
    jne .Lreject
    cmp DWORD PTR [eax+4], 0
    je .Lreject
    cmp DWORD PTR [eax+0xb8], offset flat:memory_vtable
    jne .Lreject
    mov [ebp-4], eax
    mov edx, [frame_sprites]
    test edx, edx
    je .Lreject
    frame_sprite 0, 314, 237
    frame_sprite 1, 326, 238
    frame_sprite 2, 315, 243
    frame_sprite 3, 325, 242
    frame_sprite 5, 324, 15
    mov [ebp-16], edx
    mov [ebp-20], esp
    cld
    push 56
    push DWORD PTR [ebp-20]
    push offset flat:height
    push offset flat:width
    call DWORD PTR [C4K_Frame_v1]
    add esp, 16
    test eax, eax
    jle .Lreject
    cmp eax, 56
    ja .Lreject
    mov [ebp-24], eax
.Lpaint:
    push ebp
    mov esi, [ebp-20]
    mov eax, [ebp-4]
    mov [render_device], eax
    push 0
    push 0
    push 1
    push DWORD PTR [esi+24]
    push DWORD PTR [esi+20]
    push DWORD PTR [esi+16]
    push DWORD PTR [esi+12]
    mov edx, [ebp-16]
    mov ebx, [esi]
    mov edx, [edx+ebx*4]
    mov ebx, [esi+4]
    mov ecx, [esi+8]
    cld
    call 0x402e80
    pop ebp
    add DWORD PTR [ebp-20], 28
    dec DWORD PTR [ebp-24]
    jnz .Lpaint
    mov DWORD PTR [ebp+28], 1
    cmp DWORD PTR [ebp-12], 0
    je .Lrestore
    call paint_margins
    jmp .Lrestore
.Lreject:
    mov DWORD PTR [ebp+28], 0
.Lrestore:
    mov eax, [ebp-8]
    mov [render_device], eax
    mov esp, ebp
    popad
    popfd
    ret
