# Project the viewport onto the minimap with the game's own scale. Bound the
# outline against the backing image as well as the visible destination.

minimap_draw_viewport_outline:
    pushfd
    pushad
    mov ebp, esp
    sub esp, 0x30
    mov eax, [render_device]
    mov DWORD PTR [ebp-0x4], eax
    test eax, eax
    je minimap_outline_reject
    mov eax, [map_surface]
    test eax, eax
    je minimap_outline_reject
    cmp eax, offset flat:primary_surface
    je minimap_outline_reject
    cmp DWORD PTR [eax+0x4], 0x0
    je minimap_outline_reject
    cmp DWORD PTR [eax+0xb8], offset flat:memory_vtable
    je minimap_map_table_valid
    cmp DWORD PTR [eax+0xb8], offset flat:clip_table
    jne minimap_outline_reject
minimap_map_table_valid:
    cmp DWORD PTR [eax], offset flat:surface
    je minimap_map_dimensions_valid
    cmp DWORD PTR [eax], 0x1e00280
    jne minimap_outline_reject
minimap_map_dimensions_valid:
    mov edx, DWORD PTR [ebp-0x4]
    cmp edx, eax
    je minimap_target_memory
    cmp edx, offset flat:primary_surface
    jne minimap_outline_reject
    mov eax, DWORD PTR [eax]
    cmp DWORD PTR [edx], eax
    jne minimap_outline_reject
    cmp DWORD PTR [edx+0xb8], offset flat:primary_vtable
    jne minimap_outline_reject
    cmp DWORD PTR [edx+0xd4], 0x8
    jne minimap_outline_reject
    mov eax, DWORD PTR [edx+0xbc]
    test eax, eax
    je minimap_outline_reject
    mov esi, DWORD PTR [eax+0xa4]
    test esi, esi
    je minimap_outline_reject
    mov esi, DWORD PTR [esi]
    test esi, esi
    je minimap_outline_reject
    cmp DWORD PTR [esi+0x64], 0x0
    je minimap_outline_reject
    cmp DWORD PTR [esi+0x6c], 0x0
    je minimap_outline_reject
    cmp DWORD PTR [esi+0x80], 0x0
    je minimap_outline_reject
    cmp DWORD PTR [eax+0x5c], 0x0
    je minimap_outline_reject
    movzx esi, WORD PTR [edx]
    cmp DWORD PTR [eax+0x48], esi
    jl minimap_outline_reject
    cmp DWORD PTR [eax+0x48], 0x10000
    jg minimap_outline_reject
    movzx esi, WORD PTR [edx+0x2]
    imul esi, DWORD PTR [eax+0x48]
    add esi, DWORD PTR [eax+0x5c]
    jb minimap_outline_reject
    mov DWORD PTR [ebp-0x8], 0x1
    jmp minimap_target_valid
minimap_target_memory:
    mov DWORD PTR [ebp-0x8], 0x0
minimap_target_valid:
    mov eax, [world_ptr]
    test eax, eax
    je minimap_outline_reject
    mov DWORD PTR [ebp-0xc], eax
    mov edx, DWORD PTR [eax+0x23ec7]
    cmp edx, 0x0
    jl minimap_outline_reject
    cmp edx, 0x4
    jg minimap_outline_reject
    imul edx, edx, 0x58f
    cmp DWORD PTR [eax+edx+0x2230f], 0x0
    je minimap_outline_reject
    movzx edx, BYTE PTR [minimap_scale]
    cmp edx, 0x2
    je minimap_scale_valid
    cmp edx, 0x4
    jne minimap_outline_reject
minimap_scale_valid:
    mov DWORD PTR [ebp-0x10], edx
    mov ecx, DWORD PTR [eax+WORLD_W]
    cmp ecx, 0x1
    jl minimap_outline_reject
    cmp ecx, 0x64
    jg minimap_outline_reject
    mov DWORD PTR [ebp-0x14], ecx
    mov ecx, DWORD PTR [eax+WORLD_H]
    cmp ecx, 0x1
    jl minimap_outline_reject
    cmp ecx, 0x64
    jg minimap_outline_reject
    mov DWORD PTR [ebp-0x18], ecx
    mov ecx, DWORD PTR [ebp-0x14]
    imul ecx, DWORD PTR [ebp-0x18]
    cmp ecx, 0x9c4
    jg minimap_scale_large_world
    cmp edx, 0x4
    jne minimap_outline_reject
    jmp minimap_scale_matches_world
minimap_scale_large_world:
    cmp edx, 0x2
    jne minimap_outline_reject
minimap_scale_matches_world:
    mov ecx, DWORD PTR [eax+SCROLL_X]
    test ecx, ecx
    jl minimap_outline_reject
    cmp ecx, DWORD PTR [ebp-0x14]
    jge minimap_outline_reject
    mov DWORD PTR [ebp-0x1c], ecx
    mov esi, DWORD PTR [ebp-0x4]
    movzx esi, WORD PTR [esi+0x0]
    sub esi, 0x40
    shr esi, 0x6
    mov ebx, DWORD PTR [ebp-0x14]
    sub ebx, esi
    jge minimap_scroll_222e8_max
    xor ebx, ebx
minimap_scroll_222e8_max:
    cmp ecx, ebx
    jg minimap_outline_reject
    mov ecx, DWORD PTR [eax+SCROLL_Y]
    test ecx, ecx
    jl minimap_outline_reject
    cmp ecx, DWORD PTR [ebp-0x18]
    jge minimap_outline_reject
    mov DWORD PTR [ebp-0x20], ecx
    mov esi, DWORD PTR [ebp-0x4]
    movzx esi, WORD PTR [esi+0x2]
    sub esi, 0x20
    shr esi, 0x6
    mov ebx, DWORD PTR [ebp-0x18]
    sub ebx, esi
    jge minimap_scroll_222ec_max
    xor ebx, ebx
minimap_scroll_222ec_max:
    cmp ecx, ebx
    jg minimap_outline_reject
    mov ecx, DWORD PTR [ebp-0x14]
    imul ecx, DWORD PTR [ebp-0x10]
    add ecx, 0xe
    mov ebx, DWORD PTR [ebp-0x18]
    imul ebx, DWORD PTR [ebp-0x10]
    add ebx, 0xe
    movzx edx, WORD PTR [minimap_size]
    cmp edx, ecx
    jne minimap_outline_reject
    movzx edx, WORD PTR [minimap_height]
    cmp edx, ebx
    jne minimap_outline_reject
    movzx edx, WORD PTR [minimap_origin]
    cmp edx, 0x20
    jl minimap_outline_reject
    add edx, ecx
    mov esi, DWORD PTR [ebp-0x4]
    movzx esi, WORD PTR [esi]
    sub esi, 0x20
    cmp edx, esi
    jne minimap_outline_reject
    cmp WORD PTR [minimap_top], 0x10
    jne minimap_outline_reject
    mov esi, DWORD PTR [ebp-0x4]
    movzx esi, WORD PTR [esi+0x2]
    sub esi, 0x20
    cmp ebx, esi
    jg minimap_outline_reject
    mov eax, [minimap_backing]
    test eax, eax
    je minimap_outline_reject
    cmp eax, DWORD PTR [map_surface]
    je minimap_outline_reject
    cmp eax, offset flat:primary_surface
    je minimap_outline_reject
    movzx esi, WORD PTR [eax]
    cmp esi, ecx
    jne minimap_outline_reject
    movzx esi, WORD PTR [eax+0x2]
    cmp esi, ebx
    jne minimap_outline_reject
    cmp DWORD PTR [eax+0x4], 0x0
    je minimap_outline_reject
    cmp DWORD PTR [eax+0xb8], offset flat:memory_vtable
    jne minimap_outline_reject
    mov eax, DWORD PTR [ebp-0x4]
    cmp DWORD PTR [eax], 0x1e00280
    je minimap_outline_native640
    mov eax, DWORD PTR [ebp-0x14]
    sub eax, DWORD PTR [ebp-0x1c]
    shl eax, 0x6
    cmp eax, offset flat:width-64
    jle minimap_project_x_bounded
    mov eax, offset flat:width-64
minimap_project_x_bounded:
    imul eax, DWORD PTR [ebp-0x10]
    add eax, 0x3f
    shr eax, 0x6
    mov edx, DWORD PTR [ebp-0x1c]
    imul edx, DWORD PTR [ebp-0x10]
    movzx ecx, WORD PTR [minimap_origin]
    add edx, ecx
    add edx, 0x6
    mov DWORD PTR [ebp-0x24], edx
    lea eax, [edx+eax+0x1]
    mov DWORD PTR [ebp-0x2c], eax
    mov eax, DWORD PTR [ebp-0x18]
    sub eax, DWORD PTR [ebp-0x20]
    shl eax, 0x6
    cmp eax, offset flat:height-32
    jle minimap_project_y_bounded
    mov eax, offset flat:height-32
minimap_project_y_bounded:
    imul eax, DWORD PTR [ebp-0x10]
    add eax, 0x3f
    shr eax, 0x6
    mov edx, DWORD PTR [ebp-0x20]
    imul edx, DWORD PTR [ebp-0x10]
    movzx ecx, WORD PTR [minimap_top]
    add edx, ecx
    add edx, 0x6
    mov DWORD PTR [ebp-0x28], edx
    lea eax, [edx+eax+0x1]
    mov DWORD PTR [ebp-0x30], eax
    push ebp
    mov eax, DWORD PTR [ebp-0x4]
    mov edx, DWORD PTR [ebp-0x24]
    mov ebx, DWORD PTR [ebp-0x28]
    mov ecx, DWORD PTR [ebp-0x2c]
    push 0x4c
    push DWORD PTR [ebp-0x30]
    cmp DWORD PTR [ebp-0x8], 0x0
    jne minimap_outline_primary_call_setup
    cld
minimap_memory_outline_call:
    call 0x404040
    jmp minimap_outline_after_call
minimap_outline_primary_call_setup:
    cld
minimap_primary_outline_call:
    call 0x404560
minimap_outline_after_call:
    pop ebp
    mov eax, 0x1
    mov DWORD PTR [ebp+0x1c], eax
minimap_afterdraw_status:
    jmp minimap_outline_restore
minimap_outline_native640:
    mov DWORD PTR [ebp+0x1c], 0x2
    jmp minimap_outline_restore
minimap_outline_reject:
    mov DWORD PTR [ebp+0x1c], 0x0
minimap_outline_restore:
    mov eax, DWORD PTR [ebp-0x4]
    mov [render_device], eax
    mov esp, ebp
    popad
    popfd
    ret

.global minimap_native_outline_hook
minimap_native_outline_hook:
    pushfd
    pushad
    call minimap_draw_viewport_outline
    cmp eax, 0x2
    je minimap_native_fallback
    popad
    popfd
    jmp 0x40d6c6
minimap_native_fallback:
    popad
    popfd
    mov eax, [world_ptr]
    jmp 0x40d638
