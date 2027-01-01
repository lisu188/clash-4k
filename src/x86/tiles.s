# Native full and partial tile passes. The EBP frame saves the current
# surface and its vtable. Refuse unsupported owners before touching pixels.

cells_edge:
    pushad
    mov ebp, esp
    sub esp, 0x40
    mov DWORD PTR [ebp-0x30], 0x0
    jmp cells_cell_common
cells_cell:
    pushad
    mov ebp, esp
    sub esp, 0x40
    mov DWORD PTR [ebp-0x30], 0x1
cells_cell_common:
    mov eax, DWORD PTR [ebp+0x1c]
    test eax, eax
    js cells_edge_reject
    cmp eax, offset flat:visible_x
    jge cells_edge_reject
    mov DWORD PTR [ebp-0x34], eax
    mov eax, DWORD PTR [ebp+0x10]
    test eax, eax
    js cells_edge_reject
    cmp eax, offset flat:visible_y
    jge cells_edge_reject
    mov DWORD PTR [ebp-0x38], eax
    mov eax, DWORD PTR [ebp+0x4]
    cmp eax, 0x1
    ja cells_edge_reject
    cmp DWORD PTR [ebp-0x30], 0x1
    je cells_edge_partial
    cmp DWORD PTR [ebp-0x34], offset flat:columns
    jge cells_edge_partial
    cmp DWORD PTR [ebp-0x38], offset flat:rows
    jl cells_edge_reject
cells_edge_partial:
    cmp DWORD PTR [ebp-0x38], offset flat:rows-1
    jl cells_edge_owner_ok
    call portraits_lower_owner_admission
    test eax, eax
    je cells_edge_reject
cells_edge_owner_ok:
    mov eax, [tile_callback]
    test eax, eax
    je cells_edge_callback_ok
    cmp eax, offset flat:road_callback
    je cells_edge_callback_ok
    cmp eax, offset flat:build_callback
    jne cells_edge_reject
cells_edge_callback_ok:
    mov eax, [map_surface]
    test eax, eax
    je cells_edge_reject
    cmp WORD PTR [eax], offset flat:width
    jne cells_edge_reject
    cmp WORD PTR [eax+0x2], offset flat:height
    jne cells_edge_reject
    cmp DWORD PTR [eax+0x4], 0x0
    je cells_edge_reject
    mov DWORD PTR [ebp-0x4], eax
    mov edx, DWORD PTR [eax+0xb8]
    cmp edx, offset flat:memory_vtable
    je cells_edge_table_ok
    cmp edx, offset flat:clip_table
    jne cells_edge_reject
cells_edge_table_ok:
    mov DWORD PTR [ebp-0x8], edx
    mov esi, DWORD PTR [world_ptr]
    test esi, esi
    je cells_edge_reject
    mov DWORD PTR [ebp-0x20], esi
    mov eax, DWORD PTR [esi+WORLD_W]
    cmp eax, 0x1
    jl cells_edge_reject
    cmp eax, 0x64
    jg cells_edge_reject
    mov DWORD PTR [ebp-0x3c], eax
    mov eax, DWORD PTR [esi+WORLD_H]
    cmp eax, 0x1
    jl cells_edge_reject
    cmp eax, 0x64
    jg cells_edge_reject
    mov DWORD PTR [ebp-0x40], eax
    mov ecx, DWORD PTR [ebp-0x3c]
    sub ecx, offset flat:columns
    jns cells_edge_max_x
    xor ecx, ecx
cells_edge_max_x:
    mov edx, DWORD PTR [esi+SCROLL_X]
    test edx, edx
    js cells_edge_reject
    cmp edx, ecx
    jg cells_edge_reject
    add edx, DWORD PTR [ebp-0x34]
    mov DWORD PTR [ebp-0x24], edx
    mov ecx, DWORD PTR [ebp-0x40]
    sub ecx, offset flat:rows
    jns cells_edge_max_y
    xor ecx, ecx
cells_edge_max_y:
    mov edx, DWORD PTR [esi+SCROLL_Y]
    test edx, edx
    js cells_edge_reject
    cmp edx, ecx
    jg cells_edge_reject
    add edx, DWORD PTR [ebp-0x38]
    mov DWORD PTR [ebp-0x28], edx
    call edges_paint_x
    mov DWORD PTR [ebp-0x10], eax
    add eax, 0x3f
    cmp eax, offset flat:width-33
    jle cells_edge_end_x
    mov eax, offset flat:width-33
cells_edge_end_x:
    mov DWORD PTR [ebp-0x18], eax
    call edges_paint_y
    mov DWORD PTR [ebp-0x14], eax
    add eax, 0x3f
    cmp eax, offset flat:height-17
    jle cells_edge_end_y
    mov eax, offset flat:height-17
cells_edge_end_y:
    mov DWORD PTR [ebp-0x1c], eax
    mov eax, [render_device]
    mov DWORD PTR [ebp-0xc], eax
    mov eax, DWORD PTR [ebp-0x4]
    mov DWORD PTR [eax+0xb8], offset flat:clip_table
    mov [render_device], eax
    mov eax, DWORD PTR [ebp-0x24]
    cmp eax, DWORD PTR [ebp-0x3c]
    jge cells_edge_clear
    mov eax, DWORD PTR [ebp-0x28]
    cmp eax, DWORD PTR [ebp-0x40]
    jge cells_edge_clear
    imul ebx, DWORD PTR [ebp-0x24], 0x578
    add ebx, DWORD PTR [ebp-0x20]
    mov edx, DWORD PTR [ebp-0x28]
    imul edx, edx, 0xe
    add ebx, edx
    mov eax, DWORD PTR [ebp-0x10]
    mov edx, DWORD PTR [ebp-0x14]
    push ebp
    call 0x416850
    pop ebp
    mov DWORD PTR [ebp-0x30], 0x1
    jmp cells_edge_restore
cells_edge_clear:
    mov eax, DWORD PTR [ebp-0x4]
    mov edx, DWORD PTR [ebp-0x10]
    mov ecx, DWORD PTR [ebp-0x18]
    mov ebx, DWORD PTR [ebp-0x14]
    push ebp
    push 0x1
    push DWORD PTR [ebp-0x1c]
    call fill_for_cell
    pop ebp
    mov eax, DWORD PTR [ebp-0x10]
    mov edx, DWORD PTR [ebp-0x14]
    mov ecx, DWORD PTR [ebp-0x1c]
    mov ebx, DWORD PTR [ebp-0x18]
    push ebp
    call 0x40d560
    pop ebp
    mov DWORD PTR [ebp-0x30], 0x2
cells_edge_restore:
    mov eax, DWORD PTR [ebp-0x4]
    mov edx, DWORD PTR [ebp-0x8]
    mov DWORD PTR [eax+0xb8], edx
    mov eax, DWORD PTR [ebp-0xc]
    mov [render_device], eax
    cmp DWORD PTR [ebp+0x4], 0x0
    je cells_edge_done
    mov eax, [cursor_visible]
    mov DWORD PTR [ebp-0x2c], eax
    push ebp
    mov eax, DWORD PTR [ebp-0x1c]
    inc eax
    push eax
    mov edx, DWORD PTR [ebp-0x10]
    mov ecx, DWORD PTR [ebp-0x18]
    inc ecx
    mov ebx, DWORD PTR [ebp-0x14]
    mov eax, offset flat:cursor_object
    call 0x460bb0
    pop ebp
    push ebp
    mov eax, DWORD PTR [ebp-0x4]
    xor edx, edx
    mov ebx, DWORD PTR [ebp-0x10]
    mov ecx, DWORD PTR [ebp-0x14]
    push DWORD PTR [ebp-0x14]
    push DWORD PTR [ebp-0x10]
    push DWORD PTR [ebp-0x1c]
    push DWORD PTR [ebp-0x18]
    call 0x4024e0
    pop ebp
    cmp DWORD PTR [ebp-0x2c], 0x0
    je cells_edge_done
    push ebp
    mov eax, offset flat:cursor_object
    call 0x460ea0
    pop ebp
cells_edge_done:
    mov eax, DWORD PTR [ebp-0x30]
    mov DWORD PTR [ebp+0x1c], eax
    add esp, 0x40
    popad
    ret
cells_edge_reject:
    add esp, 0x40
    popad
    xor eax, eax
    ret
cells_edge_incremental:
    pushad
    mov ebp, esp
    mov esi, DWORD PTR [world_ptr]
    test esi, esi
    je cells_edge_incremental_reject
    mov eax, DWORD PTR [ebp+0x1c]
    sub eax, DWORD PTR [esi+SCROLL_X]
    mov ebx, DWORD PTR [ebp+0x14]
    sub ebx, DWORD PTR [esi+SCROLL_Y]
    mov esi, 0x1
    push ebp
    call cells_edge
    pop ebp
    mov DWORD PTR [ebp+0x1c], eax
    popad
    ret
cells_edge_incremental_reject:
    popad
    xor eax, eax
    ret
cells_cell_incremental:
    pushad
    mov ebp, esp
    mov esi, DWORD PTR [world_ptr]
    test esi, esi
    je cells_cell_incremental_reject
    mov eax, DWORD PTR [ebp+0x1c]
    sub eax, DWORD PTR [esi+SCROLL_X]
    mov ebx, DWORD PTR [ebp+0x14]
    sub ebx, DWORD PTR [esi+SCROLL_Y]
    mov esi, 0x1
    push ebp
    call cells_cell
    pop ebp
    mov DWORD PTR [ebp+0x1c], eax
    popad
    ret
cells_cell_incremental_reject:
    popad
    xor eax, eax
    ret

small_admit_world:
    pushfd
    pushad
    mov ebp, esp
    test edx, edx
    je small_admit_reject
    mov eax, DWORD PTR [edx+WORLD_W]
    cmp eax, 0x1
    jl small_admit_reject
    cmp eax, 0x64
    jg small_admit_reject
    mov eax, DWORD PTR [edx+WORLD_H]
    cmp eax, 0x1
    jl small_admit_reject
    cmp eax, 0x64
    jg small_admit_reject
    mov ebx, 0x1
    mov eax, DWORD PTR [edx+WORLD_W]
    sub eax, offset flat:columns
    jg small_admit_max0
    xor eax, eax
    mov ebx, 0x2
small_admit_max0:
    mov ecx, DWORD PTR [edx+SCROLL_X]
    test ecx, ecx
    jns small_branch_1
    xor ecx, ecx
small_branch_1:
    cmp ecx, eax
    jle small_branch_2
    mov ecx, eax
small_branch_2:
    mov DWORD PTR [edx+SCROLL_X], ecx
    mov eax, DWORD PTR [edx+WORLD_H]
    sub eax, offset flat:rows
    jg small_admit_max1
    xor eax, eax
    mov ebx, 0x2
small_admit_max1:
    mov ecx, DWORD PTR [edx+SCROLL_Y]
    test ecx, ecx
    jns small_branch_3
    xor ecx, ecx
small_branch_3:
    cmp ecx, eax
    jle small_branch_4
    mov ecx, eax
small_branch_4:
    mov DWORD PTR [edx+SCROLL_Y], ecx
    mov DWORD PTR [ebp+0x1c], ebx
    mov esp, ebp
    popad
    popfd
    ret
small_admit_reject:
    mov DWORD PTR [ebp+0x1c], 0x0
    mov esp, ebp
    popad
    popfd
    ret
small_bounded_full:
    pushfd
    pushad
    mov ebp, esp
    sub esp, 0x18
    cmp DWORD PTR [ebp+0x1c], 0x1
    ja small_bounded_reject
    push ebp
    call hud_composition_guard
    pop ebp
    cmp eax, 0x1
    jne small_bounded_reject
    mov edx, DWORD PTR [world_ptr]
    push ebp
    call small_admit_world
    pop ebp
    cmp eax, 0x2
    jne small_bounded_reject
    mov eax, [map_surface]
    mov DWORD PTR [ebp-0x4], eax
    mov ecx, DWORD PTR [eax+0xb8]
    mov DWORD PTR [ebp-0x8], ecx
    mov eax, [render_device]
    mov DWORD PTR [ebp-0xc], eax
    mov DWORD PTR [ebp-0x10], 0x0
small_bounded_row:
    mov DWORD PTR [ebp-0x14], 0x0
small_bounded_column:
    mov eax, DWORD PTR [ebp-0x14]
    mov ebx, DWORD PTR [ebp-0x10]
    xor esi, esi
    push ebp
    call cells_cell
    pop ebp
    cmp eax, 0x1
    je small_bounded_next
    cmp eax, 0x2
    jne small_bounded_failed
small_bounded_next:
    inc DWORD PTR [ebp-0x14]
    cmp DWORD PTR [ebp-0x14], offset flat:visible_x
    jl small_bounded_column
    inc DWORD PTR [ebp-0x10]
    cmp DWORD PTR [ebp-0x10], offset flat:visible_y
    jl small_bounded_row
    mov eax, DWORD PTR [ebp-0x4]
    mov DWORD PTR [eax+0xb8], offset flat:memory_vtable
    push ebp
    call draw_map_frame
    pop ebp
    cmp eax, 0x1
    jne small_bounded_failed
    push ebp
    call redraw_compose_panel
    pop ebp
    cmp eax, 0x1
    jne small_bounded_failed
    cmp DWORD PTR [ebp+0x1c], 0x0
    je small_bounded_success
    xor eax, eax
    xor ebx, ebx
    mov ecx, offset flat:width-1
    mov edx, offset flat:height-1
    push ebp
    call redraw_present_map_rect
    pop ebp
    cmp eax, 0x1
    jne small_bounded_failed
small_bounded_success:
    mov DWORD PTR [ebp+0x1c], 0x1
    jmp small_bounded_restore
small_bounded_failed:
    mov DWORD PTR [ebp+0x1c], 0x0
small_bounded_restore:
    mov eax, DWORD PTR [ebp-0x4]
    mov ecx, DWORD PTR [ebp-0x8]
    mov DWORD PTR [eax+0xb8], ecx
    mov eax, DWORD PTR [ebp-0xc]
    mov [render_device], eax
    mov esp, ebp
    popad
    popfd
    ret
small_bounded_reject:
    mov DWORD PTR [ebp+0x1c], 0x0
    mov esp, ebp
    popad
    popfd
    ret
