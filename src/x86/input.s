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
hit_context_guard:
    pushfd
    pushad
    cmp DWORD PTR [render_hook], offset flat:map_render
    jne hit_context_guard_deny
    call portraits_lower_owner_admission
    test eax, eax
    je hit_context_guard_deny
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
    jmp portraits_pixel_army_exclusion
portraits_branch_2:
    movzx ecx, BYTE PTR [mouse_shift]
    mov ebx, DWORD PTR [mouse_x]
    mov edx, DWORD PTR [mouse_y]
    sar ebx, cl
    sar edx, cl
    cmp ebx, 0x20
    jl hit_pixel_guard_deny
    cmp ebx, offset flat:width-33
    jg hit_pixel_guard_deny
    cmp edx, 0x10
    jl hit_pixel_guard_deny
    cmp edx, offset flat:height-17
    jg hit_pixel_guard_deny
    cmp ebx, offset flat:width-224
    jl hit_pixel_guard_command_clear
    cmp edx, offset flat:height-80
    jge hit_pixel_guard_deny
hit_pixel_guard_command_clear:
    imul eax, DWORD PTR [esi+0x23ec7], 0x58f
    cmp DWORD PTR [esi+eax+0x2230f], 0x0
    je hit_pixel_guard_minimap_clear
    movzx eax, WORD PTR [minimap_origin]
    movzx edi, WORD PTR [minimap_size]
    test edi, edi
    je hit_pixel_guard_deny
    cmp eax, 0x20
    jl hit_pixel_guard_deny
    add edi, eax
    cmp edi, offset flat:width-32
    jne hit_pixel_guard_deny
    cmp ebx, eax
    jl hit_pixel_guard_minimap_x_clear
    mov eax, ebx
    jmp hit_pixel_guard_minimap_y
hit_pixel_guard_minimap_x_clear:
    mov eax, 0xffffffff
hit_pixel_guard_minimap_y:
    movzx ecx, WORD PTR [minimap_top]
    cmp ecx, 0x10
    jne hit_pixel_guard_deny
    movzx edi, WORD PTR [minimap_height]
    test edi, edi
    je hit_pixel_guard_deny
    add edi, ecx
    cmp edi, offset flat:height-16
    jg hit_pixel_guard_deny
    cmp eax, 0xffffffff
    je hit_pixel_guard_minimap_clear
    cmp edx, edi
    jl hit_pixel_guard_deny
hit_pixel_guard_minimap_clear:
    mov eax, DWORD PTR [esi+WORLD_W]
    cmp eax, 0x1
    jl hit_pixel_guard_deny
    cmp eax, 0x64
    jg hit_pixel_guard_deny
    sub eax, offset flat:columns
    jns hit_resume_0
    xor eax, eax
hit_resume_0:
    mov edi, DWORD PTR [esi+SCROLL_X]
    test edi, edi
    jl hit_pixel_guard_deny
    cmp edi, eax
    jg hit_pixel_guard_deny
    call edges_guard_x
    add eax, edi
    cmp eax, DWORD PTR [esi+WORLD_W]
    jge hit_pixel_guard_deny
    mov eax, DWORD PTR [esi+WORLD_H]
    cmp eax, 0x1
    jl hit_pixel_guard_deny
    cmp eax, 0x64
    jg hit_pixel_guard_deny
    sub eax, offset flat:rows
    jns hit_resume_1
    xor eax, eax
hit_resume_1:
    mov edi, DWORD PTR [esi+SCROLL_Y]
    test edi, edi
    jl hit_pixel_guard_deny
    cmp edi, eax
    jg hit_pixel_guard_deny
    call edges_guard_y
    add eax, edi
    cmp eax, DWORD PTR [esi+WORLD_H]
    jge hit_pixel_guard_deny
    mov DWORD PTR [esp+0x1c], 0x1
    popad
    popfd
    ret
hit_pixel_guard_deny:
    mov DWORD PTR [esp+0x1c], 0x0
    popad
    popfd
    ret

arm_input_private_minimap_gate:
    pushfd
    pushad
    call arm_input_private_context_guard
    test eax, eax
    je arm_input_private_minimap_gate_deny
    call 0x40dd60
    test eax, eax
    jne arm_input_private_minimap_gate_deny
    call arm_input_private_pixel_guard
    test eax, eax
    je arm_input_private_minimap_gate_deny
    mov DWORD PTR [esp+0x1c], 0x0
    popad
    popfd
    ret
arm_input_private_minimap_gate_deny:
    mov DWORD PTR [esp+0x1c], 0x1
    popad
    popfd
    ret
arm_input_private_click_gate:
    pushfd
    pushad
    call 0x4608f0
    test eax, eax
    je arm_input_private_click_gate_deny
    call arm_input_private_context_guard
    test eax, eax
    je arm_input_private_click_gate_deny
    call 0x40dd60
    test eax, eax
    jne arm_input_private_click_gate_deny
    call arm_input_private_pixel_guard
    test eax, eax
    je arm_input_private_click_gate_deny
    mov DWORD PTR [esp+0x1c], 0x1
    popad
    popfd
    ret
arm_input_private_click_gate_deny:
    mov DWORD PTR [esp+0x1c], 0x0
    popad
    popfd
    ret
arm_input_private_context_guard:
    pushfd
    pushad
    cmp DWORD PTR [render_hook], offset flat:map_render
    jne arm_input_private_context_guard_deny
    cmp DWORD PTR [lower_row_owner], 0x1
    jne arm_input_private_context_guard_deny
    cmp DWORD PTR [post_tile_callback], 0x0
    jne arm_input_private_context_guard_deny
    mov eax, [tile_callback]
    test eax, eax
    je arm_input_private_context_guard_callback
    cmp eax, offset flat:road_callback
    je arm_input_private_context_guard_callback
    cmp eax, offset flat:build_callback
    je arm_input_private_context_guard_callback
    jmp arm_input_private_context_guard_deny
arm_input_private_context_guard_callback:
    mov eax, [map_surface]
    test eax, eax
    je arm_input_private_context_guard_deny
    cmp eax, offset flat:primary_surface
    je arm_input_private_context_guard_deny
    cmp DWORD PTR [eax], offset flat:surface
    jne arm_input_private_context_guard_deny
    cmp DWORD PTR [eax+0x4], 0x0
    je arm_input_private_context_guard_deny
    cmp DWORD PTR [eax+0xb8], offset flat:memory_vtable
    jne arm_input_private_context_guard_deny
    mov esi, DWORD PTR [world_ptr]
    test esi, esi
    je arm_input_private_context_guard_deny
    mov eax, [current_player]
    cmp eax, 0x5
    jae arm_input_private_context_guard_deny
    imul eax, eax, 0x58f
    cmp DWORD PTR [esi+eax+0x22313], 0x0
    je arm_input_private_context_guard_deny
    cmp DWORD PTR [esi+0x23ec7], 0x5
    jae arm_input_private_context_guard_deny
    mov DWORD PTR [esp+0x1c], 0x1
    popad
    popfd
    ret
arm_input_private_context_guard_deny:
    mov DWORD PTR [esp+0x1c], 0x0
    popad
    popfd
    ret
arm_input_private_pixel_guard:
    pushfd
    pushad
    mov esi, DWORD PTR [world_ptr]
    movzx ecx, BYTE PTR [mouse_shift]
    mov ebx, DWORD PTR [mouse_x]
    mov edx, DWORD PTR [mouse_y]
    sar ebx, cl
    sar edx, cl
    cmp ebx, 0x20
    jl arm_input_private_pixel_guard_deny
    cmp ebx, offset flat:width-33
    jg arm_input_private_pixel_guard_deny
    cmp edx, 0x10
    jl arm_input_private_pixel_guard_deny
    cmp edx, offset flat:height-17
    jg arm_input_private_pixel_guard_deny
    cmp ebx, offset flat:width-224
    jl arm_input_private_pixel_guard_command_clear
    cmp edx, offset flat:height-80
    jge arm_input_private_pixel_guard_deny
arm_input_private_pixel_guard_command_clear:
    imul eax, DWORD PTR [esi+0x23ec7], 0x58f
    cmp DWORD PTR [esi+eax+0x2230f], 0x0
    je arm_input_private_pixel_guard_minimap_clear
    movzx eax, WORD PTR [minimap_origin]
    movzx edi, WORD PTR [minimap_size]
    test edi, edi
    je arm_input_private_pixel_guard_deny
    cmp eax, 0x20
    jl arm_input_private_pixel_guard_deny
    add edi, eax
    cmp edi, offset flat:width-32
    jne arm_input_private_pixel_guard_deny
    cmp ebx, eax
    jl arm_input_private_pixel_guard_minimap_x_clear
    mov eax, ebx
    jmp arm_input_private_pixel_guard_minimap_y
arm_input_private_pixel_guard_minimap_x_clear:
    mov eax, 0xffffffff
arm_input_private_pixel_guard_minimap_y:
    movzx ecx, WORD PTR [minimap_top]
    cmp ecx, 0x10
    jne arm_input_private_pixel_guard_deny
    movzx edi, WORD PTR [minimap_height]
    test edi, edi
    je arm_input_private_pixel_guard_deny
    add edi, ecx
    cmp edi, offset flat:height-16
    jg arm_input_private_pixel_guard_deny
    cmp eax, 0xffffffff
    je arm_input_private_pixel_guard_minimap_clear
    cmp edx, edi
    jl arm_input_private_pixel_guard_deny
arm_input_private_pixel_guard_minimap_clear:
    mov eax, DWORD PTR [esi+WORLD_W]
    cmp eax, 0x1
    jl arm_input_private_pixel_guard_deny
    cmp eax, 0x64
    jg arm_input_private_pixel_guard_deny
    sub eax, offset flat:columns
    jns arm_input_resume_0
    xor eax, eax
arm_input_resume_0:
    mov edi, DWORD PTR [esi+SCROLL_X]
    test edi, edi
    jl arm_input_private_pixel_guard_deny
    cmp edi, eax
    jg arm_input_private_pixel_guard_deny
    call edges_guard_x
    add eax, edi
    cmp eax, DWORD PTR [esi+WORLD_W]
    jge arm_input_private_pixel_guard_deny
    mov eax, DWORD PTR [esi+WORLD_H]
    cmp eax, 0x1
    jl arm_input_private_pixel_guard_deny
    cmp eax, 0x64
    jg arm_input_private_pixel_guard_deny
    sub eax, offset flat:rows
    jns arm_input_resume_1
    xor eax, eax
arm_input_resume_1:
    mov edi, DWORD PTR [esi+SCROLL_Y]
    test edi, edi
    jl arm_input_private_pixel_guard_deny
    cmp edi, eax
    jg arm_input_private_pixel_guard_deny
    call edges_guard_y
    add eax, edi
    cmp eax, DWORD PTR [esi+WORLD_H]
    jge arm_input_private_pixel_guard_deny
    mov DWORD PTR [esp+0x1c], 0x1
    popad
    popfd
    ret
arm_input_private_pixel_guard_deny:
    mov DWORD PTR [esp+0x1c], 0x0
    popad
    popfd
    ret
