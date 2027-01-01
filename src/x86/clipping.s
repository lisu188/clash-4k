# Boundary tiles temporarily use the clipping vtable. Check the owning map
# surface here. The renderer handles inclusive rectangles and line geometry.
clip_surface:
    cld
    mov eax, [ebp+0x1c]
    test eax, eax
    jz .Lbad_surface
    cmp eax, [map_surface]
    jne .Lbad_surface
    cmp DWORD PTR [eax], offset flat:surface
    jne .Lbad_surface
    cmp DWORD PTR [eax+4], 0
    je .Lbad_surface
    cmp DWORD PTR [eax+0xb8], offset flat:memory_vtable
    je .Lsurface_ready
    cmp DWORD PTR [eax+0xb8], offset flat:clip_table
    je .Lsurface_ready
.Lbad_surface:
    xor eax, eax
.Lsurface_ready:
    ret

# Watcom supplies left, top and right in EDX, EBX, ECX and bottom on the
# stack. Make one contiguous Rect, or four for the clipped outline.
.macro push_rect
    push DWORD PTR [ebp+0x24]
    push DWORD PTR [ebp+0x18]
    push DWORD PTR [ebp+0x10]
    push DWORD PTR [ebp+0x14]
    mov eax, esp
.endm

.macro clip_rect kind, capacity
    push \capacity
    push eax
    push \kind
    push offset flat:height
    push offset flat:width
    call DWORD PTR [C4K_Clip_v1]
    add esp, 20
    test eax, eax
.endm

.macro primitive name, kind, draw
.global \name
\name:
    pushad
    mov ebp, esp
    call clip_surface
    test eax, eax
    jz clip_reject
    push_rect
    clip_rect \kind, 1
    jz clip_reject
    pop DWORD PTR [ebp+0x14]
    pop DWORD PTR [ebp+0x10]
    pop DWORD PTR [ebp+0x18]
    pop DWORD PTR [ebp+0x24]
    popad
    jmp \draw
.endm

primitive clipping_line, 0, 0x403f70
primitive clipping_fill, 1, 0x4040f0

clip_reject:
    mov esp, ebp
    popad
    xor eax, eax
    ret 8

.global clipping_sprite
clipping_sprite:
    pushad
    mov ebp, esp
    call clip_surface
    test eax, eax
    jz .Lbad_sprite
    cmp DWORD PTR [ebp+0x14], 0
    je .Lbad_sprite
    # The sprite adapter accepts origins from -65535 to +65535.
    mov eax, [ebp+0x10]
    add eax, 65535
    cmp eax, 131070
    ja .Lbad_sprite
    mov eax, [ebp+0x18]
    add eax, 65535
    cmp eax, 131070
    ja .Lbad_sprite
    lea eax, [ebp+0x24]
    clip_rect 2, 1
    jz .Lbad_sprite
    popad
    jmp 0x402e80
.Lbad_sprite:
    popad
    xor eax, eax
    ret 0x1c

# Draw only surviving sides. Like the previous four native line calls the
# return value is the right edge's result, or zero when it is offscreen.
.global clipping_outline
clipping_outline:
    pushad
    mov ebp, esp
    call clip_surface
    test eax, eax
    jz clip_reject
    sub esp, 48
    push_rect
    clip_rect 3, 4
    jz clip_reject
    mov edi, eax
    mov esi, esp
.Lside:
    xor eax, eax
    test edi, 1
    jz .Lnext_side
    mov edx, [esi]
    mov ebx, [esi+4]
    mov ecx, [esi+8]
    mov eax, [ebp+0x1c]
    push esi
    push edi
    push ebp
    mov edi, [esi+12]
    movzx esi, BYTE PTR [ebp+0x28]
    push esi
    push edi
    call 0x403f70
    pop ebp
    pop edi
    pop esi
.Lnext_side:
    shr edi, 1
    add esi, 16
    cmp esi, ebp
    jne .Lside
    mov [ebp+0x1c], eax
    mov esp, ebp
    popad
    ret 8

.balign 4
.global clip_table
clip_table:
    .space 80
