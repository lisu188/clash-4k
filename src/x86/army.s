# Selected army, portrait hit testing and short-lived inspection overlays.
# The portrait loop comes from the user's verified game at installation.
# The prefix and suffix here preserve the render device and the prior font.

squads_owner_state:
    pushfd
    pushad
    cmp DWORD PTR [render_hook], offset flat:map_render
    jne squads_owner_deny
    cmp DWORD PTR [lower_row_owner], 0x1
    jne squads_owner_deny
    cmp DWORD PTR [post_tile_callback], 0x0
    jne squads_owner_deny
    cmp DWORD PTR [modal_phase], 0x0
    jne squads_owner_deny
    cmp DWORD PTR [modal_native], 0x0
    jne squads_owner_deny
    cmp DWORD PTR [modal_fault], 0x0
    jne squads_owner_deny
    cmp DWORD PTR [modal_pending_header], 0x0
    jne squads_owner_deny
    cmp DWORD PTR [modal_pending_pixels], 0x0
    jne squads_owner_deny
    mov esi, DWORD PTR [world_ptr]
    cmp esi, 0x10000
    jb squads_owner_deny
    cmp esi, 0x7ff00000
    ja squads_owner_deny
    mov eax, [army_selected]
    cmp eax, 0x1f3
    ja squads_owner_deny
    cmp eax, DWORD PTR [army_prior]
    jne squads_owner_deny
    imul eax, eax, 0x2d5
    add eax, 0x23ee6
    add eax, esi
    jb squads_owner_deny
    cmp eax, DWORD PTR [army_unit]
    jne squads_owner_deny
    mov ebp, eax
    mov ebx, DWORD PTR [current_player]
    cmp ebx, 0x3
    ja squads_owner_deny
    movzx eax, BYTE PTR [ebp+0x4]
    cmp eax, ebx
    jne squads_owner_deny
    imul eax, ebx, 0x58f
    cmp DWORD PTR [esi+eax+0x22313], 0x0
    je squads_owner_deny
    mov eax, DWORD PTR [esi+WORLD_W]
    cmp eax, 0x1
    jl squads_owner_deny
    cmp eax, 0x64
    jg squads_owner_deny
    movsx edx, WORD PTR [ebp+0x0]
    test edx, edx
    jl squads_owner_deny
    cmp edx, eax
    jge squads_owner_deny
    mov eax, DWORD PTR [esi+WORLD_H]
    cmp eax, 0x1
    jl squads_owner_deny
    cmp eax, 0x64
    jg squads_owner_deny
    movsx edx, WORD PTR [ebp+0x2]
    test edx, edx
    jl squads_owner_deny
    cmp edx, eax
    jge squads_owner_deny
    mov eax, ebp
    call 0x422b80
    cmp eax, 0x2
    jl squads_owner_deny
    cmp eax, 0xa
    jg squads_owner_deny
    mov ebx, eax
    xor ecx, ecx
squads_owner_squad:
    imul eax, ecx, 0x1f
    movsx eax, WORD PTR [ebp+eax+0x6]
    cmp eax, 0x22
    ja squads_owner_deny
    inc ecx
    cmp ecx, ebx
    jl squads_owner_squad
    mov DWORD PTR [esp+0x1c], 0x1
    popad
    popfd
    ret
squads_owner_deny:
    mov DWORD PTR [esp+0x1c], 0x0
    popad
    popfd
    ret
squads_selected_context:
    pushfd
    pushad
    call squads_owner_state
    test eax, eax
    je squads_selected_deny
    call arm_input_private_context_guard
    test eax, eax
    je squads_selected_deny
    mov DWORD PTR [esp+0x1c], 0x1
    popad
    popfd
    ret
squads_selected_deny:
    mov DWORD PTR [esp+0x1c], 0x0
    popad
    popfd
    ret
squads_portrait_slot:
    pushfd
    pushad
    call squads_selected_context
    test eax, eax
    je squads_slot_deny
    movzx ecx, BYTE PTR [mouse_shift]
    mov ebx, DWORD PTR [mouse_x]
    mov edx, DWORD PTR [mouse_y]
    sar ebx, cl
    sar edx, cl
    cmp ebx, 0x26
    jl squads_slot_deny
    cmp ebx, 0x1a1
    jg squads_slot_deny
    cmp edx, offset flat:height-82
    jl squads_slot_deny
    cmp edx, offset flat:height-19
    jg squads_slot_deny
    mov eax, ebx
    sub eax, 0x26
    xor edx, edx
    mov ecx, 0x26
    div ecx
    inc eax
    mov DWORD PTR [esp+0x1c], eax
    popad
    popfd
    ret
squads_slot_deny:
    mov DWORD PTR [esp+0x1c], 0x0
    popad
    popfd
    ret

.global squads_guarded_map_click
squads_guarded_map_click:
    pushfd
    pushad
    call arm_input_private_click_gate
    test eax, eax
    je squads_map_deny
    call squads_owner_state
    test eax, eax
    je squads_map_deny
    movzx ecx, BYTE PTR [mouse_shift]
    mov ebx, DWORD PTR [mouse_x]
    mov edx, DWORD PTR [mouse_y]
    sar ebx, cl
    sar edx, cl
    cmp ebx, 0x20
    jl squads_map_allow
    cmp ebx, 0x1a2
    jg squads_map_allow
    cmp edx, offset flat:height-82
    jl squads_map_allow
    cmp edx, offset flat:height-17
    jg squads_map_allow
    jmp squads_map_deny
squads_map_allow:
    mov DWORD PTR [esp+0x1c], 0x1
    popad
    popfd
    ret
squads_map_deny:
    mov DWORD PTR [esp+0x1c], 0x0
    popad
    popfd
    ret

.global squads_portrait_hit
squads_portrait_hit:
    pushfd
    pushad
    call squads_selected_context
    test eax, eax
    je squads_hit_invalid
    call squads_portrait_slot
    test eax, eax
    je squads_hit_miss
    dec eax
    mov DWORD PTR [esp+0x4], eax
    mov DWORD PTR [esp], 0x0
    popad
    popfd
    jmp 0x4238ca
squads_hit_miss:
    mov DWORD PTR [esp], 0x0
    popad
    popfd
    jmp 0x42397f
squads_hit_invalid:
    mov DWORD PTR [esp], 0x0
    popad
    popfd
    jmp 0x423a8d
squads_army_guard:
    pushfd
    pushad
    cmp DWORD PTR [render_hook], offset flat:map_render
    jne squads_guard_reject
    cmp DWORD PTR [lower_row_owner], 0x1
    jne squads_guard_reject
    cmp DWORD PTR [post_tile_callback], 0x0
    jne squads_guard_reject
    cmp DWORD PTR [modal_phase], 0x0
    jne squads_guard_reject
    cmp DWORD PTR [modal_native], 0x0
    jne squads_guard_reject
    cmp DWORD PTR [modal_fault], 0x0
    jne squads_guard_reject
    cmp DWORD PTR [modal_pending_header], 0x0
    jne squads_guard_reject
    cmp DWORD PTR [modal_pending_pixels], 0x0
    jne squads_guard_reject
    mov eax, [map_surface]
    cmp eax, 0x10000
    jb squads_guard_reject
    cmp eax, 0x7fff0000
    ja squads_guard_reject
    test eax, 0x3
    jne squads_guard_reject
    cmp DWORD PTR [eax], offset flat:surface
    jne squads_guard_reject
    cmp DWORD PTR [eax+0xb8], offset flat:memory_vtable
    jne squads_guard_reject
    mov eax, DWORD PTR [eax+0x4]
    cmp eax, 0x10000
    jb squads_guard_reject
    cmp eax, offset flat:max_buffer
    ja squads_guard_reject
    test eax, 0x3
    jne squads_guard_reject
    mov eax, [world_ptr]
    cmp eax, 0x10000
    jb squads_guard_reject
    cmp eax, 0x7ff00000
    ja squads_guard_reject
    test eax, 0x3
    jne squads_guard_reject
    mov esi, eax
    mov eax, [army_selected]
    cmp eax, 0x1f3
    ja squads_guard_reject
    cmp eax, DWORD PTR [army_prior]
    jne squads_guard_reject
    imul eax, eax, 0x2d5
    add eax, 0x23ee6
    add eax, esi
    cmp eax, DWORD PTR [army_unit]
    jne squads_guard_reject
    mov ebp, eax
    mov ebx, DWORD PTR [current_player]
    cmp ebx, 0x3
    ja squads_guard_reject
    movzx eax, BYTE PTR [ebp+0x4]
    cmp eax, ebx
    jne squads_guard_reject
    imul eax, ebx, 0x58f
    cmp DWORD PTR [esi+eax+0x22313], 0x0
    je squads_guard_reject
    mov eax, DWORD PTR [esi+WORLD_W]
    cmp eax, 0x1
    jl squads_guard_reject
    cmp eax, 0x64
    jg squads_guard_reject
    movsx edx, WORD PTR [ebp+0x0]
    test edx, edx
    jl squads_guard_reject
    cmp edx, eax
    jge squads_guard_reject
    mov eax, DWORD PTR [esi+WORLD_H]
    cmp eax, 0x1
    jl squads_guard_reject
    cmp eax, 0x64
    jg squads_guard_reject
    movsx edx, WORD PTR [ebp+0x2]
    test edx, edx
    jl squads_guard_reject
    cmp edx, eax
    jge squads_guard_reject
    mov eax, [army_font7_cache]
    cmp eax, 0x10000
    jb squads_guard_reject
    cmp eax, 0x7fff0000
    ja squads_guard_reject
    test eax, 0x3
    jne squads_guard_reject
    mov eax, [army_marks]
    cmp eax, 0x10000
    jb squads_guard_reject
    cmp eax, 0x7fff0000
    ja squads_guard_reject
    test eax, 0x3
    jne squads_guard_reject
    mov edi, eax
    mov eax, DWORD PTR [edi+0x8c]
    cmp eax, 0x10000
    jb squads_guard_reject
    cmp eax, 0x7fff0000
    ja squads_guard_reject
    cmp DWORD PTR [eax], 0x420183
    jne squads_guard_reject
    cmp WORD PTR [eax+0x4], 0x0
    jne squads_guard_reject
    mov eax, DWORD PTR [edi+0x84]
    cmp eax, 0x10000
    jb squads_guard_reject
    cmp eax, 0x7fff0000
    ja squads_guard_reject
    cmp DWORD PTR [eax], 0xd000d
    jne squads_guard_reject
    cmp WORD PTR [eax+0x4], 0x0
    jne squads_guard_reject
    mov eax, DWORD PTR [edi+0x10]
    cmp eax, 0x10000
    jb squads_guard_reject
    cmp eax, 0x7fff0000
    ja squads_guard_reject
    cmp DWORD PTR [eax], 0x90009
    jne squads_guard_reject
    cmp WORD PTR [eax+0x4], 0x0
    jne squads_guard_reject
    mov eax, DWORD PTR [edi+0x14]
    cmp eax, 0x10000
    jb squads_guard_reject
    cmp eax, 0x7fff0000
    ja squads_guard_reject
    cmp DWORD PTR [eax], 0x90009
    jne squads_guard_reject
    cmp WORD PTR [eax+0x4], 0x0
    jne squads_guard_reject
    mov eax, [initial_info_sprites]
    cmp eax, 0x10000
    jb squads_guard_reject
    cmp eax, 0x7fff0000
    ja squads_guard_reject
    test eax, 0x3
    jne squads_guard_reject
    mov edi, eax
    xor esi, esi
squads_guard_squad:
    imul eax, esi, 0x1f
    movsx ecx, WORD PTR [ebp+eax+0x6]
    cmp ecx, 0xffffffff
    je squads_guard_squads_end
    cmp ecx, 0x22
    ja squads_guard_reject
    mov eax, DWORD PTR [edi+ecx*4]
    cmp eax, 0x10000
    jb squads_guard_reject
    cmp eax, 0x7fff0000
    ja squads_guard_reject
    cmp DWORD PTR [eax], 0x400020
    jne squads_guard_reject
    cmp WORD PTR [eax+0x4], 0x0
    jne squads_guard_reject
    inc esi
    cmp esi, 0xa
    jl squads_guard_squad
squads_guard_squads_end:
    cmp esi, 0x2
    jl squads_guard_reject
    mov eax, 0x1
    jmp squads_guard_return
squads_guard_reject:
    xor eax, eax
squads_guard_return:
    mov DWORD PTR [esp+0x1c], eax
    popad
    popfd
    ret
squads_draw_army:
    pushfd
    pushad
    call squads_army_guard
    test eax, eax
    je portraits_draw_reject
    push DWORD PTR [render_device]
    push DWORD PTR [army_font_pointer]
    push DWORD PTR [army_font_index]
    cld
    sub esp, 0x34
    mov eax, [map_surface]
    mov [render_device], eax
    mov DWORD PTR [army_font_pointer], offset flat:army_font7_entry
    mov DWORD PTR [army_font_index], 0x7

.global portrait_suffix
portrait_suffix:
    .space 0x1bb
add esp, 0x34
    pop eax
    mov [army_font_index], eax
    pop eax
    mov [army_font_pointer], eax
    pop eax
    mov [render_device], eax
    mov eax, 0x1
    jmp portraits_draw_return
portraits_draw_reject:
    xor eax, eax
portraits_draw_return:
    mov DWORD PTR [esp+0x1c], eax
    popad
    popfd
    ret
portraits_draw_native_suffix_hook:
    pushfd
    pushad
    call squads_draw_army
    test eax, eax
    je portraits_native_fallback
    popad
    popfd
    jmp 0x423715
portraits_native_fallback:
    popad
    popfd
preview_branch_1:
    mov edx, 0x23
    jmp 0x42355f
portraits_lower_owner_admission:
    pushfd
    pushad
    cmp DWORD PTR [lower_row_owner], 0x0
    je portraits_lower_accept
    call squads_owner_state
    cmp eax, 0x1
    jne portraits_lower_reject
portraits_lower_accept:
    mov DWORD PTR [esp+0x1c], 0x1
    popad
    popfd
    ret
portraits_lower_reject:
    mov DWORD PTR [esp+0x1c], 0x0
    popad
    popfd
    ret

.global portraits_native_lower_row
portraits_native_lower_row:
    pushfd
    pushad
    mov edx, DWORD PTR [lower_row_owner]
    mov DWORD PTR [esp+0x14], edx
    call squads_owner_state
    cmp eax, 0x1
    jne portraits_native_lower_return
    mov DWORD PTR [esp+0x14], 0x0
portraits_native_lower_return:
    popad
    popfd
    ret
portraits_old_compose_panel:
    pushad
    mov ebp, esp
    sub esp, 0xc
    jmp portraits_branch_1
portraits_compose_army_panel:
    pushfd
    pushad
    mov ebp, esp
    sub esp, 0x8
    call portraits_old_compose_panel
    cmp eax, 0x1
    jne portraits_compose_deny
    cmp DWORD PTR [lower_row_owner], 0x0
    je portraits_compose_accept
    call squads_owner_state
    cmp eax, 0x1
    jne portraits_compose_deny
    mov eax, [map_surface]
    mov DWORD PTR [ebp-0x4], eax
    mov edx, DWORD PTR [eax+0xb8]
    mov DWORD PTR [ebp-0x8], edx
    mov DWORD PTR [eax+0xb8], offset flat:memory_vtable
    call squads_draw_army
portraits_compose_draw_return:
    cmp eax, 0x1
    sete al
    movzx eax, al
    mov DWORD PTR [ebp+0x1c], eax
    mov eax, DWORD PTR [ebp-0x4]
    mov edx, DWORD PTR [ebp-0x8]
    mov DWORD PTR [eax+0xb8], edx
    mov esp, ebp
    popad
    popfd
    ret
portraits_compose_accept:
    mov DWORD PTR [ebp+0x1c], 0x1
    mov esp, ebp
    popad
    popfd
    ret
portraits_compose_deny:
    mov DWORD PTR [ebp+0x1c], 0x0
    mov esp, ebp
    popad
    popfd
    ret
portraits_pixel_army_exclusion:
    pushfd
    pushad
    cmp DWORD PTR [lower_row_owner], 0x0
    je portraits_pixel_continue
    call squads_owner_state
    cmp eax, 0x1
    jne portraits_pixel_deny
    movzx ecx, BYTE PTR [mouse_shift]
    mov ebx, DWORD PTR [mouse_x]
    mov edx, DWORD PTR [mouse_y]
    sar ebx, cl
    sar edx, cl
    cmp ebx, 0x20
    jl portraits_pixel_continue
    cmp ebx, 0x1a2
    jg portraits_pixel_continue
    cmp edx, offset flat:height-82
    jl portraits_pixel_continue
    cmp edx, offset flat:height-17
    jg portraits_pixel_continue
portraits_pixel_deny:
    mov DWORD PTR [esp+0x1c], 0x0
    popad
    popfd
    ret
portraits_pixel_continue:
    popad
    popfd
    pushfd
    pushad
    mov esi, DWORD PTR [world_ptr]
    jmp portraits_branch_2

.global select_portrait
select_portrait:
    pushfd
    pushad
    mov eax, offset flat:inspection_return
    cmp DWORD PTR [esp+0x70], eax
    jne preview_selected
    popad
    popfd
    jmp preview_branch_1
preview_selected:
    popad
    popfd
    jmp portraits_draw_native_suffix_hook

.global preview_army
preview_army:
    pushfd
    pushad
    mov eax, offset flat:map_render
    cmp eax, DWORD PTR [render_hook]
    jne preview_done
    cmp DWORD PTR [lower_row_owner], 0x1
    jne preview_done
    mov eax, DWORD PTR [map_surface]
    cmp eax, 0x10000
    jb preview_done
    cmp eax, 0x7fff0000
    ja preview_done
    test eax, 0x3
    jne preview_done
    cmp DWORD PTR [eax], offset flat:surface
    jne preview_done
    cmp DWORD PTR [primary_surface], offset flat:surface
    jne preview_done
    mov edx, DWORD PTR [world_ptr]
    cmp edx, 0x10000
    jb preview_done
    cmp edx, 0x7ff00000
    ja preview_done
    mov eax, DWORD PTR [army_prior]
    cmp eax, 0x1f3
    ja preview_done
    imul eax, eax, 0x2d5
    lea eax, [edx+eax+0x23ee6]
    cmp eax, DWORD PTR [army_unit]
    jne preview_done
    call 0x422b80
    lea ecx, [eax-0x2]
    cmp ecx, 0x8
    ja preview_done
    imul ebx, eax, 0x26
    add ebx, 0x7
    mov edi, 0x42
    push ebp
    call details_place
    pop ebp
    sub ebx, 0x3
    push ebx
    push edx
    push eax
    mov ecx, DWORD PTR [cursor_visible]
    push ecx
    test ecx, ecx
    je preview_body
    mov eax, offset flat:cursor_object
    call 0x460f90
preview_body:
    mov eax, DWORD PTR [esp+0x4]
    mov edx, DWORD PTR [esp+0x8]
    mov ecx, DWORD PTR [esp+0xc]
    add ecx, 0x1c
    mov ebx, 0x1d
    push edx
    push eax
    push 0x1d1
    push ecx
    mov ecx, 0x190
    xor edx, edx
    mov eax, DWORD PTR [map_surface]
    call 0x4024e0
    mov eax, DWORD PTR [esp+0x4]
    mov edx, DWORD PTR [esp+0x8]
    mov ecx, DWORD PTR [esp+0xc]
    add eax, ecx
    mov ecx, 0x19f
    mov ebx, 0x19d
    push edx
    push eax
    push 0x1d1
    push ecx
    mov ecx, 0x190
    xor edx, edx
    mov eax, DWORD PTR [map_surface]
    call 0x4024e0
    pop ecx
    add esp, 0xc
    test ecx, ecx
    je preview_done
    mov eax, offset flat:cursor_object
    call 0x460ea0
preview_done:
    popad
    popfd
    ret

.global reset_caption
reset_caption:
    pushfd
    pushad
    cld
    cmp DWORD PTR [world_ptr], 0x0
    je preview_panel
    cmp DWORD PTR [primary_surface], offset flat:surface
    jne preview_panel
    cmp DWORD PTR [primary_vtable_field], 0x0
    je preview_panel
    mov eax, DWORD PTR [tooltip_surface]
    test eax, eax
    je preview_panel
    cmp DWORD PTR [eax], 0xe013a
    jne preview_panel
    cmp DWORD PTR [eax+0x4], 0x0
    je preview_panel
    cmp DWORD PTR [eax+0xb8], 0x0
    je preview_panel
    cmp DWORD PTR [tooltip_0], offset flat:origin_x+160
    jne preview_panel
    cmp DWORD PTR [tooltip_1], offset flat:height-14
    jne preview_panel
    cmp DWORD PTR [tooltip_2], offset flat:remaining_width-167
    jne preview_panel
    cmp DWORD PTR [tooltip_3], offset flat:height-1
    jne preview_panel
    call 0x422ac0
preview_panel:
    popad
    popfd
    jmp 0x40a400
