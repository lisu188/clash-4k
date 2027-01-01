# Project the viewport onto the minimap with the game's own scale. Bound the
# outline against the backing image as well as the visible destination.

minimap_draw_viewport_outline:
    pushfd
    pushad
    mov ebp, esp
    sub esp, 24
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
    mov edx, DWORD PTR [eax+0x23ec7]
    cmp edx, 0x0
    jl minimap_outline_reject
    cmp edx, 0x4
    jg minimap_outline_reject
    imul edx, edx, 0x58f
    cmp DWORD PTR [eax+edx+0x2230f], 0x0
    je minimap_outline_reject
    # The minimap backing dimensions are contiguous unsigned words.
    mov esi, [minimap_backing]
    test esi, esi
    jz minimap_outline_reject
    cmp esi, [map_surface]
    je minimap_outline_reject
    cmp esi, offset flat:primary_surface
    je minimap_outline_reject
    mov ecx, [minimap_size]
    cmp [esi], ecx
    jne minimap_outline_reject
    cmp DWORD PTR [esi+4], 0
    je minimap_outline_reject
    cmp DWORD PTR [esi+0xb8], offset flat:memory_vtable
    jne minimap_outline_reject

    cld
    lea ecx, [ebp-24]
    push ecx
    push offset flat:minimap_origin
    movzx edx, BYTE PTR [minimap_scale]
    push edx
    push DWORD PTR [eax+SCROLL_Y]
    push DWORD PTR [eax+SCROLL_X]
    push DWORD PTR [eax+WORLD_H]
    push DWORD PTR [eax+WORLD_W]
    mov esi, [ebp-4]
    push DWORD PTR [esi]
    call DWORD PTR [C4K_Minimap_v1]
    add esp, 32
    cmp eax, 2
    je minimap_outline_native640
    cmp eax, 1
    jne minimap_outline_reject
    push ebp
    mov eax, [ebp-4]
    mov edx, [ebp-24]
    mov ebx, [ebp-20]
    mov ecx, [ebp-16]
    push 0x4c
    push DWORD PTR [ebp-12]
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
