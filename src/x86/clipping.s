# Clip lines, solid boxes, outlines and sprite calls to the 32x16 inset.
# The stock vtable layout is populated from the verified executable at link
# time. It is installed only while drawing boundary tiles in memory.

.global clipping_line
clipping_line:
    pushad
    mov ebp, esp
    mov eax, DWORD PTR [ebp+0x1c]
    cmp eax, DWORD PTR [map_surface]
    jne clipping_line_reject
    test eax, eax
    je clipping_line_reject
    cmp WORD PTR [eax], offset flat:width
    jne clipping_line_reject
    cmp WORD PTR [eax+0x2], offset flat:height
    jne clipping_line_reject
    cmp DWORD PTR [eax+0x4], 0x0
    je clipping_line_reject
    cmp DWORD PTR [eax+0xb8], offset flat:memory_vtable
    je clipping_line_target
    cmp DWORD PTR [eax+0xb8], offset flat:clip_table
    jne clipping_line_reject
clipping_line_target:
    mov edx, DWORD PTR [ebp+0x14]
    mov ecx, DWORD PTR [ebp+0x18]
    mov ebx, DWORD PTR [ebp+0x10]
    mov edi, DWORD PTR [ebp+0x24]
    cmp edx, ecx
    je clipping_line_axis
    cmp ebx, edi
    jne clipping_line_reject
clipping_line_axis:
    cmp edx, ecx
    jg clipping_line_reject
    cmp ebx, edi
    jg clipping_line_reject
    cmp edx, 0x20
    jge clipping_line_left
    mov edx, 0x20
clipping_line_left:
    cmp ecx, offset flat:width-33
    jle clipping_line_right
    mov ecx, offset flat:width-33
clipping_line_right:
    cmp ebx, 0x10
    jge clipping_line_top
    mov ebx, 0x10
clipping_line_top:
    cmp edi, offset flat:height-17
    jle clipping_line_bottom
    mov edi, offset flat:height-17
clipping_line_bottom:
    cmp edx, ecx
    jg clipping_line_reject
    cmp ebx, edi
    jg clipping_line_reject
    mov DWORD PTR [ebp+0x14], edx
    mov DWORD PTR [ebp+0x18], ecx
    mov DWORD PTR [ebp+0x10], ebx
    mov DWORD PTR [ebp+0x24], edi
    popad
    jmp 0x403f70
clipping_line_reject:
    popad
    xor eax, eax
    ret 0x8

.global clipping_fill
clipping_fill:
    pushad
    mov ebp, esp
    mov eax, DWORD PTR [ebp+0x1c]
    cmp eax, DWORD PTR [map_surface]
    jne clipping_fill_reject
    test eax, eax
    je clipping_fill_reject
    cmp WORD PTR [eax], offset flat:width
    jne clipping_fill_reject
    cmp WORD PTR [eax+0x2], offset flat:height
    jne clipping_fill_reject
    cmp DWORD PTR [eax+0x4], 0x0
    je clipping_fill_reject
    cmp DWORD PTR [eax+0xb8], offset flat:memory_vtable
    je clipping_fill_target
    cmp DWORD PTR [eax+0xb8], offset flat:clip_table
    jne clipping_fill_reject
clipping_fill_target:
    mov edx, DWORD PTR [ebp+0x14]
    mov ecx, DWORD PTR [ebp+0x18]
    mov ebx, DWORD PTR [ebp+0x10]
    mov edi, DWORD PTR [ebp+0x24]
    cmp edx, ecx
    jg clipping_fill_reject
    cmp ebx, edi
    jg clipping_fill_reject
    cmp edx, 0x20
    jge clipping_fill_left
    mov edx, 0x20
clipping_fill_left:
    cmp ecx, offset flat:width-33
    jle clipping_fill_right
    mov ecx, offset flat:width-33
clipping_fill_right:
    cmp ebx, 0x10
    jge clipping_fill_top
    mov ebx, 0x10
clipping_fill_top:
    cmp edi, offset flat:height-17
    jle clipping_fill_bottom
    mov edi, offset flat:height-17
clipping_fill_bottom:
    cmp edx, ecx
    jg clipping_fill_reject
    cmp ebx, edi
    jg clipping_fill_reject
    mov DWORD PTR [ebp+0x14], edx
    mov DWORD PTR [ebp+0x18], ecx
    mov DWORD PTR [ebp+0x10], ebx
    mov DWORD PTR [ebp+0x24], edi
    popad
    jmp 0x4040f0
clipping_fill_reject:
    popad
    xor eax, eax
    ret 0x8

.global clipping_sprite
clipping_sprite:
    pushad
    mov ebp, esp
    mov eax, DWORD PTR [ebp+0x1c]
    cmp eax, DWORD PTR [map_surface]
    jne clipping_sprite_reject
    test eax, eax
    je clipping_sprite_reject
    cmp WORD PTR [eax], offset flat:width
    jne clipping_sprite_reject
    cmp WORD PTR [eax+0x2], offset flat:height
    jne clipping_sprite_reject
    cmp DWORD PTR [eax+0x4], 0x0
    je clipping_sprite_reject
    cmp DWORD PTR [eax+0xb8], offset flat:memory_vtable
    je clipping_sprite_target
    cmp DWORD PTR [eax+0xb8], offset flat:clip_table
    jne clipping_sprite_reject
clipping_sprite_target:
    mov eax, DWORD PTR [ebp+0x10]
    cmp eax, 0xffff0001
    jl clipping_sprite_reject
    cmp eax, 0xffff
    jg clipping_sprite_reject
    mov eax, DWORD PTR [ebp+0x18]
    cmp eax, 0xffff0001
    jl clipping_sprite_reject
    cmp eax, 0xffff
    jg clipping_sprite_reject
    mov eax, DWORD PTR [ebp+0x14]
    test eax, eax
    je clipping_sprite_reject
    mov edx, DWORD PTR [ebp+0x24]
    mov ecx, DWORD PTR [ebp+0x2c]
    mov ebx, DWORD PTR [ebp+0x28]
    mov edi, DWORD PTR [ebp+0x30]
    cmp edx, 0xffffffff
    jne clipping_sprite_explicit
    cmp ecx, 0xffffffff
    jne clipping_sprite_explicit
    cmp ebx, 0xffffffff
    jne clipping_sprite_explicit
    cmp edi, 0xffffffff
    jne clipping_sprite_explicit
    xor edx, edx
    xor ebx, ebx
    mov ecx, offset flat:width-33
    mov edi, offset flat:height-17
clipping_sprite_explicit:
    cmp edx, ecx
    jg clipping_sprite_reject
    cmp ebx, edi
    jg clipping_sprite_reject
    cmp edx, 0x20
    jge clipping_sprite_left
    mov edx, 0x20
clipping_sprite_left:
    cmp ecx, offset flat:width-33
    jle clipping_sprite_right
    mov ecx, offset flat:width-33
clipping_sprite_right:
    cmp ebx, 0x10
    jge clipping_sprite_top
    mov ebx, 0x10
clipping_sprite_top:
    cmp edi, offset flat:height-17
    jle clipping_sprite_bottom
    mov edi, offset flat:height-17
clipping_sprite_bottom:
    cmp edx, ecx
    jg clipping_sprite_reject
    cmp ebx, edi
    jg clipping_sprite_reject
    mov DWORD PTR [ebp+0x24], edx
    mov DWORD PTR [ebp+0x2c], ecx
    mov DWORD PTR [ebp+0x28], ebx
    mov DWORD PTR [ebp+0x30], edi
    popad
    jmp 0x402e80
clipping_sprite_reject:
    popad
    xor eax, eax
    ret 0x1c

.global clipping_outline
clipping_outline:
    pushad
    mov ebp, esp
    mov eax, DWORD PTR [ebp+0x1c]
    cmp eax, DWORD PTR [map_surface]
    jne clipping_outline_reject
    test eax, eax
    je clipping_outline_reject
    cmp WORD PTR [eax], offset flat:width
    jne clipping_outline_reject
    cmp WORD PTR [eax+0x2], offset flat:height
    jne clipping_outline_reject
    cmp DWORD PTR [eax+0x4], 0x0
    je clipping_outline_reject
    cmp DWORD PTR [eax+0xb8], offset flat:memory_vtable
    je clipping_outline_target
    cmp DWORD PTR [eax+0xb8], offset flat:clip_table
    jne clipping_outline_reject
clipping_outline_target:
    mov edx, DWORD PTR [ebp+0x14]
    mov ecx, DWORD PTR [ebp+0x18]
    mov ebx, DWORD PTR [ebp+0x10]
    mov edi, DWORD PTR [ebp+0x24]
    cmp edx, ecx
    jg clipping_outline_reject
    cmp ebx, edi
    jg clipping_outline_reject
    mov edx, DWORD PTR [ebp+0x14]
    mov ecx, DWORD PTR [ebp+0x18]
    mov ebx, DWORD PTR [ebp+0x10]
    mov edi, ebx
    mov eax, DWORD PTR [ebp+0x1c]
    mov esi, DWORD PTR [ebp+0x28]
    and esi, 0xff
    push ebp
    push esi
    push edi
    call clipping_line
    pop ebp
    mov edx, DWORD PTR [ebp+0x14]
    mov ecx, DWORD PTR [ebp+0x18]
    mov ebx, DWORD PTR [ebp+0x24]
    mov edi, ebx
    mov eax, DWORD PTR [ebp+0x1c]
    mov esi, DWORD PTR [ebp+0x28]
    and esi, 0xff
    push ebp
    push esi
    push edi
    call clipping_line
    pop ebp
    mov edx, DWORD PTR [ebp+0x14]
    mov ecx, edx
    mov ebx, DWORD PTR [ebp+0x10]
    mov edi, DWORD PTR [ebp+0x24]
    mov eax, DWORD PTR [ebp+0x1c]
    mov esi, DWORD PTR [ebp+0x28]
    and esi, 0xff
    push ebp
    push esi
    push edi
    call clipping_line
    pop ebp
    mov edx, DWORD PTR [ebp+0x18]
    mov ecx, edx
    mov ebx, DWORD PTR [ebp+0x10]
    mov edi, DWORD PTR [ebp+0x24]
    mov eax, DWORD PTR [ebp+0x1c]
    mov esi, DWORD PTR [ebp+0x28]
    and esi, 0xff
    push ebp
    push esi
    push edi
    call clipping_line
    pop ebp
    mov DWORD PTR [ebp+0x1c], eax
    popad
    ret 0x8
clipping_outline_reject:
    popad
    xor eax, eax
    ret 0x8

.balign 4
.global clip_table
clip_table:
    .space 80
