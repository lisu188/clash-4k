# Map input must exclude menus, the command dock, the minimap and any
# selected army. Portrait picking has a separate ownership check.

.global hit_minimap_gate
hit_minimap_gate:
    pushfd
    pushad
    call hit_context_guard
    test eax, eax
    je hit_minimap_gate_deny
    call 0x40dd60
    test eax, eax
    jne hit_minimap_gate_deny
    call hit_pixel_guard
    test eax, eax
    je hit_minimap_gate_deny
    mov DWORD PTR [esp+0x1c], 0x0
    popad
    popfd
    ret
hit_minimap_gate_deny:
    mov DWORD PTR [esp+0x1c], 0x1
    popad
    popfd
    ret

.global hit_click_gate
hit_click_gate:
    pushfd
    pushad
    call 0x4608f0
    test eax, eax
    je hit_click_gate_deny
    call hit_context_guard
    test eax, eax
    je hit_click_gate_deny
    call 0x40dd60
    test eax, eax
    jne hit_click_gate_deny
    call hit_pixel_guard
    test eax, eax
    je hit_click_gate_deny
    mov DWORD PTR [esp+0x1c], 0x1
    popad
    popfd
    ret
hit_click_gate_deny:
    mov DWORD PTR [esp+0x1c], 0x0
    popad
    popfd
    ret
# The portrait path accepts its own lower row. Ordinary world clicks must
# validate the current selected army and exclude its dock from the map.
arm_input_private_click_gate:
    pushfd
    pushad
    call 0x4608f0
    test eax, eax
    je hit_click_gate_deny
    call arm_input_private_context_guard
    test eax, eax
    je hit_click_gate_deny
    call 0x40dd60
    test eax, eax
    jne hit_click_gate_deny
    call arm_input_private_pixel_guard
    mov [esp+0x1c], eax
    popad
    popfd
    ret

arm_input_private_context_guard:
    pushfd
    pushad
    cmp DWORD PTR [lower_row_owner], 1
    jne hit_context_guard_deny
    jmp hit_context_common

hit_context_guard:
    pushfd
    pushad
    call portraits_lower_owner_admission
    test eax, eax
    je hit_context_guard_deny
hit_context_common:
    cmp DWORD PTR [render_hook], offset flat:map_render
    jne hit_context_guard_deny
    cmp DWORD PTR [post_tile_callback], 0x0
    jne hit_context_guard_deny
    mov eax, [tile_callback]
    test eax, eax
    je hit_context_guard_callback
    cmp eax, offset flat:road_callback
    je hit_context_guard_callback
    cmp eax, offset flat:build_callback
    je hit_context_guard_callback
    jmp hit_context_guard_deny
hit_context_guard_callback:
    mov eax, [map_surface]
    test eax, eax
    je hit_context_guard_deny
    cmp eax, offset flat:primary_surface
    je hit_context_guard_deny
    cmp DWORD PTR [eax], offset flat:surface
    jne hit_context_guard_deny
    cmp DWORD PTR [eax+0x4], 0x0
    je hit_context_guard_deny
    cmp DWORD PTR [eax+0xb8], offset flat:memory_vtable
    jne hit_context_guard_deny
    mov esi, DWORD PTR [world_ptr]
    test esi, esi
    je hit_context_guard_deny
    mov eax, [current_player]
    cmp eax, 0x5
    jae hit_context_guard_deny
    imul eax, eax, 0x58f
    cmp DWORD PTR [esi+eax+0x22313], 0x0
    je hit_context_guard_deny
    cmp DWORD PTR [esi+0x23ec7], 0x5
    jae hit_context_guard_deny
    mov DWORD PTR [esp+0x1c], 0x1
    popad
    popfd
    ret
hit_context_guard_deny:
    mov DWORD PTR [esp+0x1c], 0x0
    popad
    popfd
    ret

hit_pixel_guard:
    pushfd
    pushad
    call portraits_lower_owner_admission
    test eax, eax
    je hit_context_guard_deny
    mov edi, [lower_row_owner]
    jmp hit_pixel_common

arm_input_private_pixel_guard:
    pushfd
    pushad
    xor edi, edi
hit_pixel_common:
    cld
    mov esi, [world_ptr]
    test esi, esi
    je hit_context_guard_deny
    mov eax, [esi+0x23ec7]
    cmp eax, 5
    jae hit_context_guard_deny
    imul eax, eax, 0x58f
    cmp DWORD PTR [esi+eax+0x2230f], 0
    mov eax, 0
    je hit_no_minimap
    mov eax, offset flat:minimap_origin
hit_no_minimap:
    mov cl, BYTE PTR [mouse_shift]
    mov ebx, [mouse_x]
    mov edx, [mouse_y]
    sar ebx, cl
    sar edx, cl
    push edi
    push eax
    push edx
    push ebx
    push DWORD PTR [esi+SCROLL_Y]
    push DWORD PTR [esi+SCROLL_X]
    push DWORD PTR [esi+WORLD_H]
    push DWORD PTR [esi+WORLD_W]
    push offset flat:height
    push offset flat:width
    call DWORD PTR [C4K_MapHit_v1]
    add esp, 40
    mov [esp+0x1c], eax
    popad
    popfd
    ret
