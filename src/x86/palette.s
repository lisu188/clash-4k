# The map and castle palettes are independent. Retain the physical image,
# rebuild nearest-color tables when the palette changes, then use a dimmed
# copy for the margins. Direction is always forwards on entry to the DLL.

capture_map:
    call castle_try_enter
    pushfd
    pushad
    cld
    cmp eax, 0x1
    jne shade_enter_done
    mov eax, DWORD PTR [modal_physical]
    mov DWORD PTR [shade_header], eax
    mov esi, DWORD PTR [eax+0x4]
    mov DWORD PTR [shade_buffer], esi
    mov edi, offset flat:snapshot
    mov ecx, offset flat:dwords
    rep movsd
    mov esi, offset flat:display_palette
    mov edi, offset flat:source_palette
    mov ecx, 0x100
    rep movsd
    mov DWORD PTR [shade_ready], 0x0
    mov DWORD PTR [shade_active], 0x1
shade_enter_done:
    popad
    popfd
    ret
restore_shaded:
    pushfd
    pushad
    cld
    cmp DWORD PTR [shade_active], 0x1
    jne shade_clear
    cmp edi, DWORD PTR [shade_buffer]
    jne shade_clear
    cmp DWORD PTR [shade_ready], 0x1
    jne shade_clear
    mov esi, offset flat:SHADED
    mov ecx, offset flat:dwords
    rep movsd
    popad
    popfd
    cld
    ret
shade_clear:
    popad
    popfd
    xor eax, eax
    mov ecx, offset flat:dwords
    cld
    rep stosd
    mov ecx, 0x0
    rep stosb
    ret
release_snapshot:
    call castle_try_leave
    pushfd
    pushad
    cld
    cmp eax, 0x1
    jne shade_leave_done
    cmp DWORD PTR [shade_active], 0x1
    jne shade_leave_done
    mov DWORD PTR [shade_active], 0x0
    mov DWORD PTR [shade_ready], 0x0
    mov eax, DWORD PTR [map_surface]
    cmp eax, DWORD PTR [shade_header]
    jne shade_leave_done
    mov edi, DWORD PTR [eax+0x4]
    cmp edi, DWORD PTR [shade_buffer]
    jne shade_leave_done
    mov esi, offset flat:snapshot
    mov edi, DWORD PTR [shade_buffer]
    mov ecx, offset flat:dwords
    rep movsd
shade_leave_done:
    popad
    popfd
    ret

.global shade_fade
shade_fade:
    pushfd
    pushad
    cld
    cmp DWORD PTR [shade_active], 0x1
    jne shade_resume_2ff
    mov esi, offset flat:primary_surface
    cmp eax, esi
    jne shade_resume_2ff
    test edx, edx
    je shade_resume_2ff
    test ebx, ebx
    jle shade_resume_2ff
    call castle_is_active
    cmp eax, 0x1
    jne shade_resume_2ff
    mov eax, DWORD PTR [modal_physical]
    cmp eax, DWORD PTR [shade_header]
    jne shade_resume_2ff
    mov eax, DWORD PTR [modal_physical_pixels]
    cmp eax, DWORD PTR [shade_buffer]
    jne shade_resume_2ff
    mov esi, edx
    call shade_translate
    mov esi, offset flat:SHADED
    mov edi, DWORD PTR [shade_buffer]
    add edi, 0x0
    mov ecx, offset flat:slab
    rep movsb
    mov eax, DWORD PTR [shade_header]
    mov edx, offset flat:primary_surface
    mov ebx, 0x0
    mov ecx, 0x0
    push 0x0
    push 0x0
    push offset flat:origin_y-1
    push offset flat:width-1
    call 0x4024e0
    cld
    mov esi, offset flat:SHADED
    add esi, offset flat:slab
    mov edi, DWORD PTR [shade_buffer]
    add edi, offset flat:slab
    mov edx, 0x1e0
shade_side_1:
    mov ecx, offset flat:origin_x
    rep movsb
    add esi, offset flat:remaining_width
    add edi, offset flat:remaining_width
    dec edx
    jne shade_side_1
    mov eax, DWORD PTR [shade_header]
    mov edx, offset flat:primary_surface
    mov ebx, 0x0
    mov ecx, offset flat:origin_y
    push offset flat:origin_y
    push 0x0
    push offset flat:origin_y+479
    push offset flat:origin_x-1
    call 0x4024e0
    cld
    mov esi, offset flat:SHADED
    add esi, offset flat:right_strip
    mov edi, DWORD PTR [shade_buffer]
    add edi, offset flat:right_strip
    mov edx, 0x1e0
shade_side_2:
    mov ecx, offset flat:origin_x
    rep movsb
    add esi, offset flat:remaining_width
    add edi, offset flat:remaining_width
    dec edx
    jne shade_side_2
    mov eax, DWORD PTR [shade_header]
    mov edx, offset flat:primary_surface
    mov ebx, offset flat:remaining_width
    mov ecx, offset flat:origin_y
    push offset flat:origin_y
    push offset flat:remaining_width
    push offset flat:origin_y+479
    push offset flat:width-1
    call 0x4024e0
    cld
    mov esi, offset flat:SHADED
    add esi, offset flat:below
    mov edi, DWORD PTR [shade_buffer]
    add edi, offset flat:below
    mov ecx, offset flat:slab
    rep movsb
    mov eax, DWORD PTR [shade_header]
    mov edx, offset flat:primary_surface
    mov ebx, 0x0
    mov ecx, offset flat:origin_y+480
    push offset flat:origin_y+480
    push 0x0
    push offset flat:height-1
    push offset flat:width-1
    call 0x4024e0
    cld
shade_resume_2ff:
    popad
    popfd
    push ecx
    push esi
    push edi
    push ebp
    sub esp, 0x18
    jmp 0x405027

.global shade_menu
shade_menu:
    pushfd
    pushad
    cld
    mov eax, offset flat:map_render
    cmp ecx, eax
    jne shade_menu_done
    mov edx, DWORD PTR [esp+0x30]
    mov eax, offset flat:IMAGE+0x9ce0
    cmp edx, eax
    je shade_menu_valid
    mov eax, offset flat:IMAGE+0x9d00
    cmp edx, eax
    je shade_menu_valid
    mov eax, offset flat:game_451340
    cmp edx, eax
    je shade_menu_valid
    jmp shade_menu_done
shade_menu_valid:
    cmp DWORD PTR [shade_active], 0x0
    jne shade_menu_done
    cmp DWORD PTR [modal_phase], 0x0
    jne shade_menu_done
    cmp DWORD PTR [battle_state], 0x0
    jne shade_menu_done
    mov eax, DWORD PTR [map_surface]
    test eax, eax
    je shade_menu_done
    cmp DWORD PTR [eax], offset flat:surface
    jne shade_menu_done
    cmp DWORD PTR [eax+0x4], 0x0
    je shade_menu_done
    mov edx, offset flat:memory_vtable
    cmp DWORD PTR [eax+0xb8], edx
    jne shade_menu_done
    cmp DWORD PTR [primary_surface], offset flat:surface
    jne shade_menu_done
    cmp DWORD PTR [primary_depth], 0x8
    jne shade_menu_done
    mov DWORD PTR [shade_active], 0x2
    mov DWORD PTR [shade_header], eax
    mov esi, DWORD PTR [eax+0x4]
    mov DWORD PTR [shade_buffer], esi
    mov edi, offset flat:snapshot
    mov ecx, offset flat:dwords
    rep movsd
    mov esi, offset flat:display_palette
    mov edi, offset flat:source_palette
    mov ecx, 0x100
    rep movsd
    mov DWORD PTR [shade_ready], 0x0
    mov esi, offset flat:source_palette
    call shade_translate
    mov esi, offset flat:SHADED
    mov edi, DWORD PTR [shade_buffer]
    mov ecx, offset flat:dwords
    rep movsd
    mov eax, DWORD PTR [shade_header]
    call shade_menu_publish
    cld
    mov esi, offset flat:snapshot
    mov edi, DWORD PTR [shade_buffer]
    mov ecx, offset flat:dwords
    rep movsd
    mov DWORD PTR [shade_ready], 0x0
    mov DWORD PTR [shade_active], 0x0
shade_menu_done:
    popad
    popfd
    cmp DWORD PTR [esp+0xc], 0x0
    ret
shade_menu_publish:
    push eax
    mov eax, DWORD PTR [cursor_visible]
    xchg DWORD PTR [esp], eax
    push eax
    mov eax, offset flat:cursor_object
    call 0x460f90
    pop eax
    call present_surface
    pop ecx
    jecxz shade_branch_1
    mov eax, offset flat:cursor_object
    jmp 0x460ea0
shade_branch_1:
    ret

.global resume_map
resume_map:
    call 0x404a40
    pushfd
    pushad
    cld
    cmp DWORD PTR [modal_phase], 0x0
    jne shade_return_done
    cmp DWORD PTR [shade_active], 0x0
    jne shade_return_done
    mov eax, offset flat:map_render
    cmp DWORD PTR [render_hook], eax
    jne shade_return_done
    mov edx, DWORD PTR [esp+0x30]
    mov eax, offset flat:IMAGE+0x9ce0
    cmp edx, eax
    je shade_return_paint
    mov eax, offset flat:IMAGE+0x9d00
    cmp edx, eax
    je shade_return_load
    mov eax, offset flat:game_451340
    cmp edx, eax
    je shade_return_paint
    jmp shade_return_done
shade_return_load:
    cmp DWORD PTR [game_511b64], 0xffffffff
    jne shade_return_done
shade_return_paint:
    mov eax, DWORD PTR [cursor_visible]
    push eax
    mov eax, offset flat:cursor_object
    call 0x460f90
    mov eax, 0x1
    call 0x418700
    cmp DWORD PTR [tooltip_surface], 0x0
    jne shade_return_caption
    jmp shade_return_cursor
shade_return_caption:
    call 0x406980
shade_return_cursor:
    pop ecx
    test ecx, ecx
    je shade_return_done
    mov eax, offset flat:cursor_object
    call 0x460ea0
shade_return_done:
    popad
    popfd
    ret
shade_translate:
    cmp DWORD PTR [shade_ready], 0x1
    jne shade_palette
    push esi
    mov edi, offset flat:target_palette
    mov ecx, 0x100
    repz cmps DWORD PTR [esi], DWORD PTR es:[edi]
    pop esi
    je shade_translated
shade_palette:
    mov edi, offset flat:target_palette
    mov ecx, 0x100
    rep movsd
    mov esi, offset flat:source_palette
    sub esp, 0x10
    xor ebx, ebx
shade_color:
    xor eax, eax
    movzx edx, BYTE PTR [esi+0x0]
    imul edx, edx, 0x4
    add eax, edx
    movzx edx, BYTE PTR [esi+0x1]
    imul edx, edx, 0x3
    add eax, edx
    movzx edx, BYTE PTR [esi+0x2]
    imul edx, edx, 0x1
    add eax, edx
    shr eax, 0x4
    add eax, 0x8
    mov DWORD PTR [esp+0x0], eax
    xor eax, eax
    movzx edx, BYTE PTR [esi+0x0]
    imul edx, edx, 0x2
    add eax, edx
    movzx edx, BYTE PTR [esi+0x1]
    imul edx, edx, 0x5
    add eax, edx
    movzx edx, BYTE PTR [esi+0x2]
    imul edx, edx, 0x1
    add eax, edx
    shr eax, 0x4
    add eax, 0xc
    mov DWORD PTR [esp+0x4], eax
    xor eax, eax
    movzx edx, BYTE PTR [esi+0x0]
    imul edx, edx, 0x2
    add eax, edx
    movzx edx, BYTE PTR [esi+0x1]
    imul edx, edx, 0x3
    add eax, edx
    movzx edx, BYTE PTR [esi+0x2]
    imul edx, edx, 0x3
    add eax, edx
    shr eax, 0x4
    add eax, 0x10
    mov DWORD PTR [esp+0x8], eax
    mov DWORD PTR [esp+0xc], 0x7fffffff
    xor ecx, ecx
    mov edi, offset flat:target_palette
shade_nearest:
    xor eax, eax
    movzx edx, BYTE PTR [edi+0x0]
    sub edx, DWORD PTR [esp+0x0]
    imul edx, edx
    add eax, edx
    movzx edx, BYTE PTR [edi+0x1]
    sub edx, DWORD PTR [esp+0x4]
    imul edx, edx
    add eax, edx
    movzx edx, BYTE PTR [edi+0x2]
    sub edx, DWORD PTR [esp+0x8]
    imul edx, edx
    add eax, edx
    cmp eax, DWORD PTR [esp+0xc]
    jae shade_next
    mov DWORD PTR [esp+0xc], eax
    mov BYTE PTR [remap_lut+ebx], cl
shade_next:
    add edi, 0x4
    inc ecx
    cmp ecx, 0x100
    jb shade_nearest
    add esi, 0x4
    inc ebx
    cmp ebx, 0x100
    jb shade_color
    add esp, 0x10
    mov ebx, offset flat:remap_lut
    mov esi, offset flat:snapshot
    mov edi, offset flat:SHADED
    mov ecx, offset flat:pixels
shade_pixel:
    lodsb
    xlatb
    stosb
    dec ecx
    jne shade_pixel
    call shade_branch_2
shade_translated:
    ret
shade_branch_2:
    cmp DWORD PTR [shade_active], 0x1
    jne trim_ready
    mov esi, offset flat:source_palette
    sub esp, 0x10
    xor ebx, ebx
shade_paint:
    movzx eax, BYTE PTR [esi+0x0]
    mov DWORD PTR [esp+0x0], eax
    movzx eax, BYTE PTR [esi+0x1]
    mov DWORD PTR [esp+0x4], eax
    movzx eax, BYTE PTR [esi+0x2]
    mov DWORD PTR [esp+0x8], eax
    mov DWORD PTR [esp+0xc], 0x7fffffff
    xor ecx, ecx
    mov edi, offset flat:target_palette
shade_paint_match:
    xor eax, eax
    movzx edx, BYTE PTR [edi+0x0]
    sub edx, DWORD PTR [esp+0x0]
    imul edx, edx
    add eax, edx
    movzx edx, BYTE PTR [edi+0x1]
    sub edx, DWORD PTR [esp+0x4]
    imul edx, edx
    add eax, edx
    movzx edx, BYTE PTR [edi+0x2]
    sub edx, DWORD PTR [esp+0x8]
    imul edx, edx
    add eax, edx
    cmp eax, DWORD PTR [esp+0xc]
    jae shade_paint_next
    mov DWORD PTR [esp+0xc], eax
    mov BYTE PTR [paint_lut+ebx], cl
shade_paint_next:
    add edi, 0x4
    inc ecx
    cmp ecx, 0x100
    jb shade_paint_match
    add esi, 0x4
    inc ebx
    cmp ebx, 0x100
    jb shade_paint
    add esp, 0x10
    mov esi, offset flat:target_palette
    sub esp, 0x10
    xor ebx, ebx
shade_dim:
    movzx eax, BYTE PTR [esi+0x0]
    imul eax, eax, 0x3
    shr eax, 0x2
    mov DWORD PTR [esp+0x0], eax
    movzx eax, BYTE PTR [esi+0x1]
    imul eax, eax, 0x3
    shr eax, 0x2
    mov DWORD PTR [esp+0x4], eax
    movzx eax, BYTE PTR [esi+0x2]
    imul eax, eax, 0x3
    shr eax, 0x2
    mov DWORD PTR [esp+0x8], eax
    mov DWORD PTR [esp+0xc], 0x7fffffff
    xor ecx, ecx
    mov edi, offset flat:target_palette
shade_dim_match:
    xor eax, eax
    movzx edx, BYTE PTR [edi+0x0]
    sub edx, DWORD PTR [esp+0x0]
    imul edx, edx
    add eax, edx
    movzx edx, BYTE PTR [edi+0x1]
    sub edx, DWORD PTR [esp+0x4]
    imul edx, edx
    add eax, edx
    movzx edx, BYTE PTR [edi+0x2]
    sub edx, DWORD PTR [esp+0x8]
    imul edx, edx
    add eax, edx
    cmp eax, DWORD PTR [esp+0xc]
    jae shade_dim_next
    mov DWORD PTR [esp+0xc], eax
    mov BYTE PTR [dim_lut+ebx], cl
shade_dim_next:
    add edi, 0x4
    inc ecx
    cmp ecx, 0x100
    jb shade_dim_match
    add esi, 0x4
    inc ebx
    cmp ebx, 0x100
    jb shade_dim
    add esp, 0x10
    cld
    push offset flat:dim_lut
    push offset flat:paint_lut
    push offset flat:snapshot
    push offset flat:SHADED
    push offset flat:height
    push offset flat:width
    call DWORD PTR [C4K_Trim_v1]
    add esp, 24
trim_ready:
    mov DWORD PTR [shade_ready], 1
    ret
