# Encode and decode the camera relative to the center of the original 9x7
# viewport so stock save coordinates keep their meaning at every resolution.

.global bounded_copy
bounded_copy:
    pushfd
    pushad
    mov ebp, esp
    cmp DWORD PTR [ebp+0x14], 0x0
    jne camera_native
    mov esi, DWORD PTR [ebp+0x1c]
    test esi, esi
    je camera_native
    cmp esi, DWORD PTR [map_surface]
    jne camera_native
    movzx eax, WORD PTR [ebp+0x10]
    movzx ecx, WORD PTR [ebp+0x30]
    cmp eax, ecx
    jne camera_native
    movzx ebx, WORD PTR [ebp+0x18]
    movzx ecx, WORD PTR [ebp+0x34]
    cmp ebx, ecx
    jne camera_native
    movzx ecx, WORD PTR [esi]
    movzx edi, WORD PTR [primary_surface]
    cmp ecx, edi
    cmova ecx, edi
    test ecx, ecx
    je camera_empty
    cmp eax, ecx
    jae camera_empty
    dec ecx
    movzx edx, WORD PTR [ebp+0x28]
    cmp edx, eax
    jb camera_empty
    cmp edx, ecx
    cmova edx, ecx
    mov DWORD PTR [ebp+0x28], edx
    movzx ecx, WORD PTR [esi+0x2]
    movzx edi, WORD PTR [primary_height]
    cmp ecx, edi
    cmova ecx, edi
    test ecx, ecx
    je camera_empty
    cmp ebx, ecx
    jae camera_empty
    dec ecx
    movzx edx, WORD PTR [ebp+0x2c]
    cmp edx, ebx
    jb camera_empty
    cmp edx, ecx
    cmova edx, ecx
    mov DWORD PTR [ebp+0x2c], edx
camera_native:
    mov esp, ebp
    popad
    popfd
    jmp 0x4024e0
camera_empty:
    mov DWORD PTR [ebp+0x1c], 0x0
    mov esp, ebp
    popad
    popfd
    ret 0x10

.global load_camera
load_camera:
    mov DWORD PTR [eax+SCROLL_Y], edx
    pushfd
    pushad
    mov esi, eax
    lea edi, [eax+SCROLL_X]
    mov eax, DWORD PTR [esi+WORLD_W]
    dec eax
    cmp eax, 0x63
    ja camera_done
    mov eax, DWORD PTR [esi+WORLD_H]
    dec eax
    cmp eax, 0x63
    ja camera_done
    mov edx, DWORD PTR [esi+WORLD_W]
    sub edx, offset flat:columns
    jns camera_restore0_max
    xor edx, edx
camera_restore0_max:
    mov eax, DWORD PTR [edi+0x0]
    cmp eax, offset flat:half_cols-4
    jle camera_restore0_zero
    cmp eax, 0x64
    jge camera_restore0_last
    add eax, offset flat:camera_shift_x
    cmp eax, edx
    jle camera_restore0_store
camera_restore0_last:
    mov eax, edx
    jmp camera_restore0_store
camera_restore0_zero:
    xor eax, eax
camera_restore0_store:
    mov DWORD PTR [edi+0x0], eax
    mov edx, DWORD PTR [esi+WORLD_H]
    sub edx, offset flat:rows
    jns camera_restore1_max
    xor edx, edx
camera_restore1_max:
    mov eax, DWORD PTR [edi+0x4]
    cmp eax, offset flat:half_rows-3
    jle camera_restore1_zero
    cmp eax, 0x64
    jge camera_restore1_last
    add eax, offset flat:camera_shift_y
    cmp eax, edx
    jle camera_restore1_store
camera_restore1_last:
    mov eax, edx
    jmp camera_restore1_store
camera_restore1_zero:
    xor eax, eax
camera_restore1_store:
    mov DWORD PTR [edi+0x4], eax
    jmp camera_done

.global save_camera
save_camera:
    mov DWORD PTR [edx+0x2230b], eax
    pushfd
    pushad
    lea edi, [edx+0x22307]
    mov esi, DWORD PTR [world_ptr]
    jmp camera_encode

.global serialize_camera
serialize_camera:
    mov DWORD PTR [esi+eax+0x2230b], edx
    pushfd
    pushad
    lea edi, [esi+eax+0x22307]
camera_encode:
    mov eax, DWORD PTR [esi+WORLD_W]
    dec eax
    cmp eax, 0x63
    ja camera_done
    mov eax, DWORD PTR [esi+WORLD_H]
    dec eax
    cmp eax, 0x63
    ja camera_done
    mov edx, DWORD PTR [esi+WORLD_W]
    sub edx, 0x9
    jns camera_outgoing0_max
    xor edx, edx
camera_outgoing0_max:
    mov eax, DWORD PTR [edi+0x0]
    cmp eax, offset flat:camera_shift_x
    jle camera_outgoing0_zero
    cmp eax, 0x64
    jge camera_outgoing0_last
    add eax, offset flat:half_cols-4
    cmp eax, edx
    jle camera_outgoing0_store
camera_outgoing0_last:
    mov eax, edx
    jmp camera_outgoing0_store
camera_outgoing0_zero:
    xor eax, eax
camera_outgoing0_store:
    mov DWORD PTR [edi+0x0], eax
    mov edx, DWORD PTR [esi+WORLD_H]
    sub edx, 0x7
    jns camera_outgoing1_max
    xor edx, edx
camera_outgoing1_max:
    mov eax, DWORD PTR [edi+0x4]
    cmp eax, offset flat:camera_shift_y
    jle camera_outgoing1_zero
    cmp eax, 0x64
    jge camera_outgoing1_last
    add eax, offset flat:half_rows-3
    cmp eax, edx
    jle camera_outgoing1_store
camera_outgoing1_last:
    mov eax, edx
    jmp camera_outgoing1_store
camera_outgoing1_zero:
    xor eax, eax
camera_outgoing1_store:
    mov DWORD PTR [edi+0x4], eax
camera_done:
    popad
    popfd
    ret

.global minimap_center
minimap_center:
    pushfd
    pushad
    mov edx, DWORD PTR [esi+WORLD_W]
    dec edx
    cmp edx, 0x63
    ja camera_ignore
    cmp ebx, edx
    ja camera_ignore
    sub edx, offset flat:columns-1
    jns camera_max0
    xor edx, edx
camera_max0:
    sub ebx, offset flat:half_cols
    jns camera_low0
    xor ebx, ebx
camera_low0:
    cmp ebx, edx
    jbe camera_high0
    mov ebx, edx
camera_high0:
    mov edx, DWORD PTR [esi+WORLD_H]
    dec edx
    cmp edx, 0x63
    ja camera_ignore
    cmp eax, edx
    ja camera_ignore
    sub edx, offset flat:rows-1
    jns camera_max1
    xor edx, edx
camera_max1:
    sub eax, offset flat:half_rows
    jns camera_low1
    xor eax, eax
camera_low1:
    cmp eax, edx
    jbe camera_high1
    mov eax, edx
camera_high1:
    cmp ebx, DWORD PTR [esi+SCROLL_X]
    jne camera_move
    cmp eax, DWORD PTR [esi+SCROLL_Y]
    je camera_ignore
camera_move:
    mov DWORD PTR [esi+SCROLL_X], ebx
    mov DWORD PTR [esi+SCROLL_Y], eax
    popad
    popfd
    jmp 0x40dce7
camera_ignore:
    popad
    popfd
    jmp 0x40dcf1

.global restore_frame
restore_frame:
    pushfd
    pushad
    cmp DWORD PTR [modal_leave_status], 0x1
    jne camera_resume
    cmp DWORD PTR [modal_phase], 0x0
    jne camera_resume
    cmp DWORD PTR [modal_fault], 0x0
    jne camera_resume
    cmp DWORD PTR [modal_native], 0x0
    jne camera_resume
    cmp DWORD PTR [modal_owner_tid], 0x0
    jne camera_resume
    cmp DWORD PTR [render_hook], offset flat:map_render
    jne camera_resume
    cmp DWORD PTR [post_tile_callback], 0x0
    jne camera_resume
    cmp DWORD PTR [lower_row_owner], 0x0
    jne camera_resume
    call draw_map_frame
    cmp eax, 0x1
    jne camera_resume
    call present_present_frame_bands
camera_resume:
    popad
    popfd
    cmp DWORD PTR [castle_flag], 0x0
    jmp 0x4224be

.global overview_frame
overview_frame:
    je camera_branch_1
    pushfd
    pushad
    mov ecx, offset flat:game_4617a0
    cmp DWORD PTR [render_hook], ecx
    jne camera_branch_2
    mov ecx, offset flat:map_render
    cmp DWORD PTR [esp+0x34], ecx
    jne camera_branch_2
    mov ecx, offset flat:game_4617a0
    cmp DWORD PTR [esp+0x28], ecx
    jne camera_branch_2
    mov ecx, offset flat:castle_after_capture
    cmp DWORD PTR [esp+0x4c], ecx
    jne camera_branch_2
    mov eax, DWORD PTR [esp+0x1c]
    lea ecx, [esp+0x74]
    cmp eax, ecx
    jne camera_branch_2
    mov eax, offset flat:game_41ed6f
    cmp DWORD PTR [ecx], eax
    jne camera_branch_2
    popad
    popfd
camera_branch_1:
    jmp camera_branch_3
camera_branch_2:
    popad
    popfd
    jmp castle_enter_reject

.global castle_animation
castle_animation:
    pushfd
    pushad
    call camera_primary
    test eax, eax
    je camera_sprite_body
    cmp DWORD PTR [esp+0x1c], 0x280
    jae camera_sprite_body
    cmp DWORD PTR [esp+0x14], 0x1e0
    jae camera_sprite_body
    add DWORD PTR [esp+0x1c], offset flat:origin_x
    add DWORD PTR [esp+0x14], offset flat:origin_y
camera_sprite_body:
    popad
    popfd
    push esi
    push edi
    push ebp
    sub esp, 0xc
    jmp 0x421746

.global castle_back
castle_back:
    pushfd
    pushad
    call camera_primary
    test eax, eax
    je camera_back_original
    mov eax, offset flat:castle_back_button
    cmp DWORD PTR [esp+0x1c], eax
    jne camera_back_original
    cmp DWORD PTR [eax], 0x1f
    jne camera_back_original
    cmp DWORD PTR [eax+0x4], 0x1b0
    jne camera_back_original
    mov edx, offset flat:game_420840
    cmp DWORD PTR [eax+0x20], edx
    jne camera_back_original
    mov DWORD PTR [eax], offset flat:origin_x+31
    mov DWORD PTR [eax+0x4], offset flat:origin_y+432
    popad
    popfd
    call 0x419dc0
    pushfd
    pushad
    mov eax, offset flat:castle_back_button
    mov DWORD PTR [eax], 0x1f
    mov DWORD PTR [eax+0x4], 0x1b0
    popad
    popfd
    ret
camera_back_original:
    popad
    popfd
    jmp 0x419dc0
camera_primary:
    mov eax, offset flat:primary_surface
    cmp DWORD PTR [render_device], eax
    jne camera_inactive
    cmp DWORD PTR [modal_fault], 0x0
    jne camera_inactive
    jmp castle_is_active
camera_inactive:
    xor eax, eax
    ret

.global barracks_button
barracks_button:
    pushfd
    pushad
    sub esp, 0x110
    mov esi, eax
    mov edi, esp
    mov ecx, 0x10d
    cld
    rep movsb
    mov eax, esp
    mov ecx, 0x5
camera_button_4ee:
    sub DWORD PTR [eax], offset flat:origin_x
    sub DWORD PTR [eax+0x4], offset flat:origin_y
    add eax, 0x35
    dec ecx
    jne camera_button_4ee
    mov eax, esp
    call 0x419d80
    add esp, 0x110
    popad
    popfd
    ret

.global resume_recruit
resume_recruit:
    call 0x460ea0
    push eax
    push edx
    mov eax, offset flat:primary_surface
    mov DWORD PTR [render_device], eax
    pop edx
    pop eax
    ret

.global grid_left
grid_left:
    sar eax, cl
    sub eax, offset flat:origin_x
    cmp eax, 0x7e
    ret

.global grid_top
grid_top:
    sar ebx, cl
    sub ebx, offset flat:origin_y
    cmp ebx, 0x4b
    ret

.global recruit_cursor
recruit_cursor:
    pushfd
    add edx, offset flat:origin_x
    add ecx, offset flat:origin_x
    add ebx, offset flat:origin_y
    add DWORD PTR [esp+0x8], offset flat:origin_y
    popfd
    jmp 0x460bb0

.global court_text
court_text:
    pushfd
    add DWORD PTR [esp+0x8], offset flat:origin_x
    add DWORD PTR [esp+0xc], offset flat:origin_x
    add DWORD PTR [esp+0x10], offset flat:origin_y
    popfd
    jmp 0x40c150

.global court_bar
court_bar:
    pushfd
    add DWORD PTR [esp+0x10], offset flat:origin_x
    add DWORD PTR [esp+0x14], offset flat:origin_y
    popfd
    jmp 0x4024e0

.global workshop_back
workshop_back:
    pushfd
    pushad
    sub esp, 0x3c
    mov esi, eax
    mov edi, esp
    mov ecx, 0x39
    cld
    rep movsb
    mov eax, esp
    mov ecx, 0x1
camera_button_5ba:
    sub DWORD PTR [eax], offset flat:origin_x
    sub DWORD PTR [eax+0x4], offset flat:origin_y
    add eax, 0x35
    dec ecx
    jne camera_button_5ba
    mov eax, esp
    call 0x419d80
    add esp, 0x3c
    popad
    popfd
    ret

.global workshop_poll
workshop_poll:
    push ebx
    push edx
    mov edx, offset flat:primary_surface
    push DWORD PTR [render_device]
    mov DWORD PTR [render_device], edx
    call 0x419dc0
    pop DWORD PTR [render_device]
    pop edx
    pop ebx
    ret

.global repaint_map
repaint_map:
    mov eax, offset flat:render_hook
    push eax
    push DWORD PTR [eax]
    mov ecx, offset flat:map_render
    mov DWORD PTR [eax], ecx
    mov eax, 0x1
    call 0x418700
    pop ecx
    pop eax
    mov DWORD PTR [eax], ecx
    jmp 0x406980

.global save_caption
save_caption:
    pushfd
    pushad
    test eax, eax
    jne camera_copy
    test edx, edx
    je camera_copy
    cmp ebx, offset flat:origin_x+160
    jne camera_copy
    cmp ecx, offset flat:height-14
    jne camera_copy
    cmp DWORD PTR [esp+0x28], offset flat:remaining_width-167
    jne camera_copy
    cmp DWORD PTR [esp+0x2c], offset flat:height-1
    jne camera_copy
    cmp DWORD PTR [esp+0x30], 0x0
    jne camera_copy
    cmp DWORD PTR [esp+0x34], 0x0
    jne camera_copy
    mov esi, offset flat:IMAGE
    mov edi, DWORD PTR [esp+0x4c]
    sub edi, esi
    cmp edi, 0xadb2
    je camera_frame
    cmp edi, 0xb7ae
    je camera_frame
    cmp edi, 0x1b1cb
    je camera_frame
    cmp edi, 0x1bc3a
    je camera_frame
    jmp camera_copy
camera_frame:
    call draw_map_frame
    cmp eax, 0x1
    jne camera_copy
    mov eax, DWORD PTR [map_surface]
    mov DWORD PTR [esp+0x1c], eax
camera_copy:
    popad
    popfd
    jmp 0x4024e0

.global castle_hit
castle_hit:
    mov ebx, DWORD PTR [mouse_y]
    mov cl, BYTE PTR [mouse_shift]
    mov edx, DWORD PTR [mouse_x]
    mov DWORD PTR [render_device], eax
    sar ebx, cl
    mov edi, DWORD PTR [eax+0xb8]
    sar edx, cl
    sub edx, offset flat:origin_x
    cmp edx, 0x280
    jae camera_outside
    sub ebx, offset flat:origin_y
    cmp ebx, 0x1e0
    jae camera_outside
    call DWORD PTR [edi+0x10]
    jmp camera_result
camera_outside:
    xor eax, eax
camera_result:
    jmp 0x422544

.global menu_capture
menu_capture:
    pushfd
    add ebx, offset flat:origin_x+4
    add DWORD PTR [esp+0x8], offset flat:origin_x+4
    popfd
    jmp 0x4024e0

.global menu_highlight
menu_highlight:
    pushfd
    add DWORD PTR [esp+0x10], offset flat:origin_x+4
    popfd
    jmp 0x4024e0

.global menu_present
menu_present:
    pushfd
    add DWORD PTR [esp+0x10], offset flat:origin_x+4
    popfd
    jmp 0x402850

.global menu_hover
menu_hover:
    sub edx, offset flat:origin_x+4
    cmp edx, 0x280
    ret

.global menu_row
menu_row:
    mov ax, WORD PTR [edx]
    add eax, edi
    add eax, offset flat:origin_x+4
    ret

.global menu_restore
menu_restore:
    pushfd
    add ebx, offset flat:origin_x+4
    add DWORD PTR [esp+0x8], offset flat:origin_x+4
    add DWORD PTR [esp+0x10], offset flat:origin_x+4
    popfd
    jmp 0x4024e0

.global save_return
save_return:
    pushfd
    pushad
    mov eax, offset flat:cursor_object
    cmp DWORD PTR [eax+0x38], 0x0
    je camera_save_hidden
    call 0x460f90
    popad
    popfd
    call camera_save_draw
    jmp return_cursor
camera_save_hidden:
    popad
    popfd
camera_save_draw:
    call 0x423b90
    mov eax, 0x1
    jmp 0x418700

.global load_return
load_return:
    pushfd
    pushad
    mov eax, offset flat:cursor_object
    cmp DWORD PTR [eax+0x38], 0x0
    je camera_canceled_load_hidden
    call 0x460f90
    popad
    popfd
    call camera_canceled_load_draw
    jmp return_cursor
camera_canceled_load_hidden:
    popad
    popfd
camera_canceled_load_draw:
    mov eax, 0x1
    call 0x418700
    jmp 0x423b90

.global return_cursor
return_cursor:
    pushfd
    pushad
    mov eax, offset flat:cursor_object
    call 0x460ea0
    popad
    popfd
    ret
