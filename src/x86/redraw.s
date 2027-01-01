# Draw gameplay overlays on the map in memory before presenting. Copy the
# version-checked turn prefix only from the user's installation. The existing
# epilogue below unwinds the native register and stack frame.

hud_composition_guard:
    pushad
    mov ebp, esp
    cmp DWORD PTR [render_hook], offset flat:map_render
    jne hud_composition_guard_reject
    call portraits_lower_owner_admission
    test eax, eax
    je hud_composition_guard_reject
    cmp DWORD PTR [post_tile_callback], 0x0
    jne hud_composition_guard_reject
    mov eax, [map_surface]
    test eax, eax
    je hud_composition_guard_reject
    cmp WORD PTR [eax], offset flat:width
    jne hud_composition_guard_reject
    cmp WORD PTR [eax+0x2], offset flat:height
    jne hud_composition_guard_reject
    cmp DWORD PTR [eax+0x4], 0x0
    je hud_composition_guard_reject
    cmp DWORD PTR [eax+0xb8], offset flat:memory_vtable
    je hud_composition_guard_surface
    cmp DWORD PTR [eax+0xb8], offset flat:clip_table
    jne hud_composition_guard_reject
hud_composition_guard_surface:
    mov eax, [current_player]
    cmp eax, 0x5
    jae hud_composition_guard_reject
    imul eax, eax, 0x58f
    mov edx, DWORD PTR [world_ptr]
    test edx, edx
    je hud_composition_guard_reject
    cmp DWORD PTR [edx+eax+0x22313], 0x0
    je hud_composition_guard_banner
    cmp DWORD PTR [command_sprites], 0x0
    je hud_composition_guard_reject
    mov esi, offset flat:command_descriptors
    cmp DWORD PTR [esi+0x0], offset flat:width-224
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0x4], offset flat:height-80
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0xc], offset flat:command_sprites
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0x1c], offset flat:command_draw_callback
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0x35], offset flat:width-160
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0x39], offset flat:height-80
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0x41], offset flat:command_sprites
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0x51], offset flat:command_draw_callback
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0x6a], offset flat:width-96
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0x6e], offset flat:height-80
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0x76], offset flat:command_sprites
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0x86], offset flat:command_draw_callback
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0x9f], offset flat:width-224
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0xa3], offset flat:height-48
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0xab], offset flat:command_sprites
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0xbb], offset flat:command_draw_callback
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0xd4], offset flat:width-160
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0xd8], offset flat:height-48
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0xe0], offset flat:command_sprites
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0xf0], offset flat:command_draw_callback
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0x109], offset flat:width-96
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0x10d], offset flat:height-48
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0x115], offset flat:command_sprites
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0x125], offset flat:command_draw_callback
    jne hud_composition_guard_reject
    cmp DWORD PTR [esi+0x13e], 0xffffffff
    jne hud_composition_guard_reject
    jmp hud_composition_guard_tooltip
hud_composition_guard_banner:
    cmp DWORD PTR [turn_sprites], 0x0
    je hud_composition_guard_reject
hud_composition_guard_tooltip:
    mov eax, [tooltip_surface]
    test eax, eax
    je hud_composition_guard_good
    cmp DWORD PTR [tooltip_0], offset flat:origin_x+160
    jne hud_composition_guard_reject
    cmp DWORD PTR [tooltip_1], offset flat:height-14
    jne hud_composition_guard_reject
    cmp DWORD PTR [tooltip_2], offset flat:remaining_width-167
    jne hud_composition_guard_reject
    cmp DWORD PTR [tooltip_3], offset flat:height-1
    jne hud_composition_guard_reject
hud_composition_guard_good:
    popad
    mov eax, 0x1
    ret
hud_composition_guard_reject:
    popad
    xor eax, eax
    ret
hud_turn_banner_offscreen:
    test eax, eax
    jne redraw_turn_banner_offscreen_reject

.global turn_prefix
turn_prefix:
    .space 0x12b
mov eax, DWORD PTR [esp]
    mov [render_device], eax
    add esp, 0x4
    pop ebp
    pop edi
    pop esi
    pop edx
    pop ecx
    pop ebx
    mov eax, 0x1
    ret
redraw_turn_banner_offscreen_reject:
    xor eax, eax
    ret
redraw_compose_panel:
    jmp portraits_compose_army_panel
portraits_branch_1:
    push ebp
    call hud_composition_guard
    pop ebp
    test eax, eax
    je redraw_compose_panel_reject
    mov eax, [map_surface]
    mov DWORD PTR [ebp-0x4], eax
    mov edx, DWORD PTR [eax+0xb8]
    mov DWORD PTR [ebp-0x8], edx
    mov DWORD PTR [eax+0xb8], offset flat:clip_table
    mov edx, DWORD PTR [render_device]
    mov DWORD PTR [ebp-0xc], edx
    mov [render_device], eax
    mov eax, [current_player]
    imul eax, eax, 0x58f
    mov edx, DWORD PTR [world_ptr]
    cmp DWORD PTR [edx+eax+0x22313], 0x0
    je redraw_compose_panel_banner
    push ebp
    mov eax, offset flat:command_descriptors
    xor edx, edx
    call draw_commands
    pop ebp
    jmp redraw_compose_panel_restore
redraw_compose_panel_banner:
    push ebp
    xor eax, eax
    call hud_turn_banner_offscreen
    pop ebp
redraw_compose_panel_restore:
    mov eax, DWORD PTR [ebp-0x4]
    mov edx, DWORD PTR [ebp-0x8]
    mov DWORD PTR [eax+0xb8], edx
    mov eax, DWORD PTR [ebp-0xc]
    mov [render_device], eax
    add esp, 0xc
    popad
    mov eax, 0x1
    ret
redraw_compose_panel_reject:
    add esp, 0xc
    popad
    xor eax, eax
    ret
redraw_present_piece:
    pushad
    mov ebp, esp
    sub esp, 0x4
    push ebp
    cmp ecx, eax
    jl redraw_present_piece_empty
    cmp edx, ebx
    jl redraw_present_piece_empty
    mov eax, DWORD PTR [ebp+0x14]
    inc eax
    push eax
    mov edx, DWORD PTR [ebp+0x1c]
    mov ecx, DWORD PTR [ebp+0x18]
    inc ecx
    mov ebx, DWORD PTR [ebp+0x10]
    mov eax, offset flat:cursor_object
    call 0x460bb0
    pop ebp
    push ebp
    push DWORD PTR [ebp+0x10]
    push DWORD PTR [ebp+0x1c]
    push DWORD PTR [ebp+0x14]
    push DWORD PTR [ebp+0x18]
    mov eax, [map_surface]
    mov ebx, DWORD PTR [ebp+0x1c]
    mov ecx, DWORD PTR [ebp+0x10]
    xor edx, edx
    call 0x4024e0
    pop ebp
    add esp, 0x4
    popad
    mov eax, 0x1
    ret
redraw_present_piece_empty:
    pop ebp
    add esp, 0x4
    popad
    mov eax, 0x1
    ret
redraw_present_map_rect:
    pushad
    mov ebp, esp
    sub esp, 0x14
    push ebp
    call hud_composition_guard
    pop ebp
    test eax, eax
    je redraw_present_map_rect_reject
    cmp DWORD PTR [ebp+0x1c], 0x0
    jl redraw_present_map_rect_reject
    cmp DWORD PTR [ebp+0x10], 0x0
    jl redraw_present_map_rect_reject
    cmp DWORD PTR [ebp+0x18], offset flat:width
    jge redraw_present_map_rect_reject
    cmp DWORD PTR [ebp+0x14], offset flat:height
    jge redraw_present_map_rect_reject
    mov eax, DWORD PTR [ebp+0x1c]
    cmp DWORD PTR [ebp+0x18], eax
    jl redraw_present_map_rect_reject
    mov eax, DWORD PTR [ebp+0x10]
    cmp DWORD PTR [ebp+0x14], eax
    jl redraw_present_map_rect_reject
    mov eax, [cursor_visible]
    mov DWORD PTR [ebp-0x14], eax
    mov eax, [tooltip_surface]
    test eax, eax
    je redraw_present_map_rect_single
    mov eax, DWORD PTR [ebp+0x1c]
    cmp eax, DWORD PTR [tooltip_0]
    jge redraw_present_map_rect_bound0
    mov eax, [tooltip_0]
redraw_present_map_rect_bound0:
    mov DWORD PTR [ebp-0x4], eax
    mov eax, DWORD PTR [ebp+0x10]
    cmp eax, DWORD PTR [tooltip_1]
    jge redraw_present_map_rect_bound1
    mov eax, [tooltip_1]
redraw_present_map_rect_bound1:
    mov DWORD PTR [ebp-0x8], eax
    mov eax, DWORD PTR [ebp+0x18]
    cmp eax, DWORD PTR [tooltip_2]
    jle redraw_present_map_rect_bound2
    mov eax, [tooltip_2]
redraw_present_map_rect_bound2:
    mov DWORD PTR [ebp-0xc], eax
    mov eax, DWORD PTR [ebp+0x14]
    cmp eax, DWORD PTR [tooltip_3]
    jle redraw_present_map_rect_bound3
    mov eax, [tooltip_3]
redraw_present_map_rect_bound3:
    mov DWORD PTR [ebp-0x10], eax
    mov eax, DWORD PTR [ebp-0x4]
    cmp DWORD PTR [ebp-0xc], eax
    jl redraw_present_map_rect_single
    mov eax, DWORD PTR [ebp-0x8]
    cmp DWORD PTR [ebp-0x10], eax
    jl redraw_present_map_rect_single
    mov eax, DWORD PTR [ebp+0x1c]
    mov ebx, DWORD PTR [ebp+0x10]
    mov ecx, DWORD PTR [ebp+0x18]
    mov edx, DWORD PTR [ebp-0x8]
    dec edx
    push ebp
    call redraw_present_piece
    pop ebp
    mov eax, DWORD PTR [ebp+0x1c]
    mov ebx, DWORD PTR [ebp-0x10]
    inc ebx
    mov ecx, DWORD PTR [ebp+0x18]
    mov edx, DWORD PTR [ebp+0x14]
    push ebp
    call redraw_present_piece
    pop ebp
    mov eax, DWORD PTR [ebp+0x1c]
    mov ebx, DWORD PTR [ebp-0x8]
    mov ecx, DWORD PTR [ebp-0x4]
    dec ecx
    mov edx, DWORD PTR [ebp-0x10]
    push ebp
    call redraw_present_piece
    pop ebp
    mov eax, DWORD PTR [ebp-0xc]
    inc eax
    mov ebx, DWORD PTR [ebp-0x8]
    mov ecx, DWORD PTR [ebp+0x18]
    mov edx, DWORD PTR [ebp-0x10]
    push ebp
    call redraw_present_piece
    pop ebp
    jmp redraw_present_map_rect_cursor
redraw_present_map_rect_single:
    mov eax, DWORD PTR [ebp+0x1c]
    mov ebx, DWORD PTR [ebp+0x10]
    mov ecx, DWORD PTR [ebp+0x18]
    mov edx, DWORD PTR [ebp+0x14]
    push ebp
    call redraw_present_piece
    pop ebp
redraw_present_map_rect_cursor:
    cmp DWORD PTR [ebp-0x14], 0x0
    je redraw_present_map_rect_done
    push ebp
    mov eax, offset flat:cursor_object
    call 0x460ea0
    pop ebp
redraw_present_map_rect_done:
    add esp, 0x14
    popad
    mov eax, 0x1
    ret
redraw_present_map_rect_reject:
    add esp, 0x14
    popad
    xor eax, eax
    ret
redraw_edge_composed:
    pushad
    mov ebp, esp
    sub esp, 0x4
    push ebp
    call hud_composition_guard
    pop ebp
    test eax, eax
    je redraw_edge_composed_reject
    cmp DWORD PTR [ebp+0x4], 0x1
    ja redraw_edge_composed_reject
    mov eax, DWORD PTR [ebp+0x1c]
    mov ebx, DWORD PTR [ebp+0x10]
    xor esi, esi
    push ebp
    call cells_edge
    pop ebp
    mov DWORD PTR [ebp-0x4], eax
    test eax, eax
    je redraw_edge_composed_reject
    push ebp
    call redraw_compose_panel
    pop ebp
    test eax, eax
    je redraw_edge_composed_reject
    cmp DWORD PTR [ebp+0x4], 0x0
    je redraw_edge_composed_done
    call edges_present
    lea ecx, [eax+0x3f]
    lea edx, [ebx+0x3f]
    cmp ecx, offset flat:width-33
    jle redraw_edge_composed_right
    mov ecx, offset flat:width-33
redraw_edge_composed_right:
    cmp edx, offset flat:height-17
    jle redraw_edge_composed_bottom
    mov edx, offset flat:height-17
redraw_edge_composed_bottom:
    push ebp
    call redraw_present_map_rect
    pop ebp
    test eax, eax
    je redraw_edge_composed_reject
redraw_edge_composed_done:
    mov eax, DWORD PTR [ebp-0x4]
    mov DWORD PTR [ebp+0x1c], eax
    add esp, 0x4
    popad
    ret
redraw_edge_composed_reject:
    add esp, 0x4
    popad
    xor eax, eax
    ret
redraw_cell_composed:
    pushad
    mov ebp, esp
    sub esp, 0x4
    push ebp
    call hud_composition_guard
    pop ebp
    test eax, eax
    je redraw_cell_composed_reject
    cmp DWORD PTR [ebp+0x4], 0x1
    ja redraw_cell_composed_reject
    mov eax, DWORD PTR [ebp+0x1c]
    mov ebx, DWORD PTR [ebp+0x10]
    xor esi, esi
    push ebp
    call cells_cell
after_cell_draw:
    pop ebp
    mov DWORD PTR [ebp-0x4], eax
    test eax, eax
    je redraw_cell_composed_reject
    push ebp
    call redraw_compose_panel
    pop ebp
    test eax, eax
    je redraw_cell_composed_reject
    cmp DWORD PTR [ebp+0x4], 0x0
    je redraw_cell_composed_done
    call edges_present
    lea ecx, [eax+0x3f]
    lea edx, [ebx+0x3f]
    cmp ecx, offset flat:width-33
    jle redraw_cell_composed_right
    mov ecx, offset flat:width-33
redraw_cell_composed_right:
    cmp edx, offset flat:height-17
    jle redraw_cell_composed_bottom
    mov edx, offset flat:height-17
redraw_cell_composed_bottom:
    push ebp
    call redraw_present_map_rect
    pop ebp
    test eax, eax
    je redraw_cell_composed_reject
redraw_cell_composed_done:
    mov eax, DWORD PTR [ebp-0x4]
    mov DWORD PTR [ebp+0x1c], eax
    add esp, 0x4
    popad
    ret
redraw_cell_composed_reject:
    add esp, 0x4
    popad
    xor eax, eax
    ret
redraw_edge_full_composed:
    pushad
    mov ebp, esp
    sub esp, 0x4
    push ebp
    call hud_composition_guard
    pop ebp
    test eax, eax
    je redraw_edge_full_composed_reject
    cmp DWORD PTR [ebp+0x1c], 0x1
    ja redraw_edge_full_composed_reject
    xor eax, eax
    push ebp
    call edge_full
    pop ebp
    mov DWORD PTR [ebp-0x4], eax
    test eax, eax
    je redraw_edge_full_composed_reject
    push ebp
    call draw_map_frame
    pop ebp
    cmp eax, 0x1
    jne redraw_edge_full_composed_reject
    push ebp
    call redraw_compose_panel
    pop ebp
    test eax, eax
    je redraw_edge_full_composed_reject
    cmp DWORD PTR [ebp+0x1c], 0x0
    je redraw_edge_full_composed_done
    mov eax, 0x0
    mov ebx, 0x0
    mov ecx, offset flat:width-1
    mov edx, offset flat:height-1
    push ebp
    call redraw_present_map_rect
    pop ebp
    test eax, eax
    je redraw_edge_full_composed_reject
redraw_edge_full_composed_done:
    mov eax, DWORD PTR [ebp-0x4]
    mov DWORD PTR [ebp+0x1c], eax
    add esp, 0x4
    popad
    ret
redraw_edge_full_composed_reject:
    add esp, 0x4
    popad
    xor eax, eax
    ret
redraw_cell_incremental_composed:
    pushad
    mov ebp, esp
    mov esi, DWORD PTR [world_ptr]
    test esi, esi
    je redraw_cell_incremental_composed_reject
    mov eax, DWORD PTR [ebp+0x1c]
    sub eax, DWORD PTR [esi+SCROLL_X]
    mov ebx, DWORD PTR [ebp+0x14]
    sub ebx, DWORD PTR [esi+SCROLL_Y]
    mov esi, 0x1
    push ebp
    call redraw_cell_composed
    pop ebp
    mov DWORD PTR [ebp+0x1c], eax
    popad
    ret
redraw_cell_incremental_composed_reject:
    popad
    xor eax, eax
    ret

.global redraw_hook_full_converge
redraw_hook_full_converge:
    pushfd
    pushad
    mov eax, [map_surface]
    test eax, eax
    je redraw_full_converge_table_done
    cmp DWORD PTR [eax+0xb8], offset flat:clip_table
    jne redraw_full_converge_table_done
    mov DWORD PTR [eax+0xb8], offset flat:memory_vtable
redraw_full_converge_table_done:
    xor eax, eax
    call redraw_edge_full_composed
redraw_hook_full_converge_status:
    mov DWORD PTR [esp+0x24], eax
    popad
    popfd
    cmp DWORD PTR [post_tile_callback], 0x0
    jmp 0x4187a7

.global redraw_hook_full_present
redraw_hook_full_present:
    pushfd
    pushad
    cmp DWORD PTR [esp+0x24], 0x1
    jne redraw_hook_full_present_reject
    mov eax, 0x0
    mov ebx, 0x0
    mov ecx, offset flat:width-1
    mov edx, offset flat:height-1
    call redraw_present_map_rect
redraw_hook_full_present_status:
    cmp eax, 0x1
    jne redraw_hook_full_present_reject
    popad
    popfd
    jmp 0x4189a3
redraw_hook_full_present_reject:
    popad
    popfd
    mov eax, [mouse_x]
    jmp 0x4187bc

.global redraw_hook_incremental
redraw_hook_incremental:
    pushfd
    pushad
    call redraw_cell_incremental_composed
redraw_hook_incremental_status:
    cmp eax, 0x1
    je redraw_hook_incremental_handled
    cmp eax, 0x2
    jne redraw_hook_incremental_reject
redraw_hook_incremental_handled:
    popad
    popfd
    ret
redraw_hook_incremental_reject:
    popad
    popfd
    push ebx
    push ecx
    push esi
    push edi
    push ebp
    sub esp, 0x8
    jmp 0x418a98
redraw_framed_native_full_trampoline:
    push ebx
    push ecx
    push edx
    push esi
    push edi
    push ebp
    sub esp, 0x18
    jmp 0x418709

.global redraw_hook_framed_full_entry
redraw_hook_framed_full_entry:
    pushfd
    pushad
    mov ebp, esp
    sub esp, 0x10
    push ebp
    call hud_composition_guard
    pop ebp
    cmp eax, 0x1
    jne redraw_framed_full_fallback
    mov edx, DWORD PTR [world_ptr]
    test edx, edx
    je redraw_framed_full_reject
    push ebp
    call small_admit_world
    pop ebp
    test eax, eax
    je redraw_framed_full_reject
    cmp eax, 0x1
    je redraw_branch_1
    mov eax, DWORD PTR [ebp+0x1c]
    push ebp
    call small_bounded_full
    pop ebp
    mov DWORD PTR [ebp+0x1c], eax
    mov esp, ebp
    popad
    popfd
    ret
redraw_branch_1:
    mov eax, [map_surface]
    mov DWORD PTR [ebp-0x4], eax
    mov edx, DWORD PTR [eax+0xb8]
    mov DWORD PTR [ebp-0x8], edx
    mov DWORD PTR [eax+0xb8], offset flat:clip_table
redraw_framed_full_admitted:
    push ebp
    push DWORD PTR [ebp+0x20]
    popfd
    mov ebx, DWORD PTR [ebp+0x10]
    mov ecx, DWORD PTR [ebp+0x18]
    mov edx, DWORD PTR [ebp+0x14]
    mov esi, DWORD PTR [ebp+0x4]
    mov edi, DWORD PTR [ebp]
    mov eax, DWORD PTR [ebp+0x1c]
    mov ebp, DWORD PTR [ebp+0x8]
    call redraw_framed_native_full_trampoline
    pop ebp
    mov DWORD PTR [ebp-0xc], eax
    pushfd
    pop DWORD PTR [ebp-0x10]
redraw_framed_full_return:
    mov eax, DWORD PTR [ebp-0x4]
    mov edx, DWORD PTR [ebp-0x8]
    mov DWORD PTR [eax+0xb8], edx
    mov eax, DWORD PTR [ebp-0xc]
    mov DWORD PTR [ebp+0x1c], eax
    mov eax, DWORD PTR [ebp-0x10]
    mov DWORD PTR [ebp+0x20], eax
    mov esp, ebp
    popad
    popfd
    ret
redraw_framed_full_reject:
    mov DWORD PTR [ebp+0x1c], 0x0
    mov esp, ebp
    popad
    popfd
    ret
redraw_framed_full_fallback:
    mov esp, ebp
    popad
    popfd
    jmp redraw_framed_native_full_trampoline

.global redraw_hook_framed_frame_gate
redraw_hook_framed_frame_gate:
    pushfd
    cmp DWORD PTR [esp+0x4], 0x1
    jne redraw_framed_gate_fallback
    popfd
    test ebp, ebp
    je redraw_framed_gate_offscreen
    jmp 0x4187b7
redraw_framed_gate_offscreen:
    jmp 0x4189a3
redraw_framed_gate_fallback:
    popfd
    jmp extend_frame
redraw_initial_paint_admission:
    pushad
    cmp DWORD PTR [initial_info_sprites], 0x0
    je redraw_initial_admission_reject
    call hud_composition_guard
    cmp eax, 0x1
    jne redraw_initial_admission_reject
    cmp DWORD PTR [tile_callback], 0x0
    jne redraw_initial_admission_reject
    mov edx, DWORD PTR [world_ptr]
    test edx, edx
    je redraw_initial_admission_reject
    call small_admit_world
    test eax, eax
    je redraw_initial_admission_reject
    jmp redraw_branch_2
redraw_branch_2:
    mov DWORD PTR [esp+0x1c], 0x1
    popad
    ret
redraw_initial_admission_reject:
    mov DWORD PTR [esp+0x1c], 0x0
    popad
    ret

.global redraw_hook_initial_paint
redraw_hook_initial_paint:
    mov esi, offset flat:cursor_object
    pop edi
    mov eax, [current_player]
    call 0x423370
redraw_initial_ui_return:
    pushfd
    pushad
    push DWORD PTR [render_device]
    call redraw_initial_paint_admission
redraw_initial_admission:
    cmp eax, 0x1
    jne redraw_initial_paint_restore
redraw_initial_ready:
    mov eax, 0x1
    call 0x418700
redraw_initial_paint_restore:
    pop DWORD PTR [render_device]
    popad
    popfd
    jmp 0x40b894

# Keep the separate native frame presentation path for incremental updates.
present_frame_presentation_admission:
    pushfd
    pushad
    cmp DWORD PTR [render_hook], offset flat:map_render
    jne present_admission_reject
    cmp DWORD PTR [post_tile_callback], 0x0
    jne present_admission_reject
    call portraits_lower_owner_admission
    test eax, eax
    je present_admission_reject
    mov eax, [map_surface]
    test eax, eax
    je present_admission_reject
    cmp eax, offset flat:primary_surface
    je present_admission_reject
    cmp DWORD PTR [eax], offset flat:surface
    jne present_admission_reject
    cmp DWORD PTR [eax+0x4], 0x0
    je present_admission_reject
    cmp DWORD PTR [eax+0xb8], offset flat:memory_vtable
    jne present_admission_reject
    mov eax, offset flat:primary_surface
    cmp DWORD PTR [eax], offset flat:surface
    jne present_admission_reject
    cmp DWORD PTR [eax+0xb8], offset flat:primary_vtable
    jne present_admission_reject
    cmp DWORD PTR [eax+0xd4], 0x8
    jne present_admission_reject
    mov eax, DWORD PTR [eax+0xbc]
    test eax, eax
    je present_admission_reject
    mov eax, DWORD PTR [eax+0xa4]
    test eax, eax
    je present_admission_reject
    mov eax, DWORD PTR [eax]
    test eax, eax
    je present_admission_reject
    cmp DWORD PTR [eax+0x64], 0x0
    je present_admission_reject
    cmp DWORD PTR [eax+0x6c], 0x0
    je present_admission_reject
    cmp DWORD PTR [eax+0x80], 0x0
    je present_admission_reject
    mov DWORD PTR [esp+0x1c], 0x1
    popad
    popfd
    ret
present_admission_reject:
    mov DWORD PTR [esp+0x1c], 0x0
    popad
    popfd
    ret
present_present_frame_bands:
    pushfd
    pushad
    mov ebp, esp
    sub esp, 0x4
    mov eax, [render_device]
    mov DWORD PTR [ebp-0x4], eax
    cmp DWORD PTR [ebp+0x1c], 0x0
    je present_present_noop
    cmp DWORD PTR [ebp+0x1c], 0x1
    jne present_present_reject
    call present_frame_presentation_admission
    cmp eax, 0x1
    jne present_present_reject
    push ebp
    mov eax, offset flat:primary_surface
    mov [render_device], eax
    push 0x0
    push 0x0
    push 0xf
    push offset flat:width-1
    mov eax, [map_surface]
    xor edx, edx
    mov ebx, 0x0
    mov ecx, 0x0
    cld
    call 0x4024e0
    pop ebp
    push ebp
    mov eax, offset flat:primary_surface
    mov [render_device], eax
    push offset flat:height-16
    push 0x0
    push offset flat:height-1
    push offset flat:width-1
    mov eax, [map_surface]
    xor edx, edx
    mov ebx, 0x0
    mov ecx, offset flat:height-16
    cld
    call 0x4024e0
    pop ebp
    push ebp
    mov eax, offset flat:primary_surface
    mov [render_device], eax
    push 0x10
    push 0x0
    push offset flat:height-17
    push 0x1f
    mov eax, [map_surface]
    xor edx, edx
    mov ebx, 0x0
    mov ecx, 0x10
    cld
    call 0x4024e0
    pop ebp
    push ebp
    mov eax, offset flat:primary_surface
    mov [render_device], eax
    push 0x10
    push offset flat:width-32
    push offset flat:height-17
    push offset flat:width-1
    mov eax, [map_surface]
    xor edx, edx
    mov ebx, offset flat:width-32
    mov ecx, 0x10
    cld
    call 0x4024e0
    pop ebp
present_present_noop:
    mov DWORD PTR [ebp+0x1c], 0x1
    jmp present_present_restore
present_present_reject:
    mov DWORD PTR [ebp+0x1c], 0x0
present_present_restore:
    mov eax, DWORD PTR [ebp-0x4]
    mov [render_device], eax
    mov esp, ebp
    popad
    popfd
    ret

.global present_native_frame_entry
present_native_frame_entry:
    pushfd
    pushad
    call present_frame_presentation_admission
    cmp eax, 0x1
    jne present_native_fallback
    call draw_ui_frame
    cmp eax, 0x1
    jne present_native_fallback
    mov eax, 0x1
    call present_present_frame_bands
    cmp eax, 0x1
    jne present_native_fallback
    mov eax, offset flat:primary_surface
    mov [render_device], eax
    popad
    popfd
    ret
present_native_fallback:
    popad
    popfd
    push ebx
    push ecx
    push edx
    push esi
    push edi
    jmp 0x406745
