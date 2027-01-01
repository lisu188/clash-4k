# Center a world smaller than the visible terrain. Use identical insets for
# tile placement, cursor conversion and animation. A partial cell on the far
# edge is blank only after the camera reaches the last complete tile.

edges_zero:
    xor eax, eax
    ret
edges_pad_x:
    mov eax, DWORD PTR [world_ptr]
    test eax, eax
    je edges_zero
    mov eax, DWORD PTR [eax+WORLD_W]
    dec eax
    cmp eax, 0x63
    ja edges_zero
    inc eax
    shl eax, 0x5
    neg eax
    add eax, offset flat:origin_x+288
    js edges_zero
    ret
edges_paint_x:
    call edges_pad_x
    push edx
    mov edx, DWORD PTR [ebp-0x34]
    jmp edges_project_x
edges_present_x:
    call edges_pad_x
    push edx
    mov edx, DWORD PTR [ebp+0x1c]
edges_project_x:
    shl edx, 0x6
    add eax, edx
    pop edx
    add eax, 0x20
    cmp eax, offset flat:width-33
    jle edges_branch_1
    mov eax, offset flat:width-33
edges_branch_1:
    ret
edges_guard_x:
    call edges_pad_x
    neg eax
    add eax, ebx
    sub eax, 0x20
    sar eax, 0x6
    jns edges_branch_2
    mov eax, 0x10000
edges_branch_2:
    ret

.global mouse_world_x
mouse_world_x:
    call edges_pad_x
    sub edx, eax
    mov eax, edx
    sar edx, 0x1f
    ret
edges_pad_y:
    mov eax, DWORD PTR [world_ptr]
    test eax, eax
    je edges_zero
    mov eax, DWORD PTR [eax+WORLD_H]
    dec eax
    cmp eax, 0x63
    ja edges_zero
    inc eax
    shl eax, 0x5
    neg eax
    add eax, offset flat:origin_y+224
    js edges_zero
    ret
edges_paint_y:
    call edges_pad_y
    push edx
    mov edx, DWORD PTR [ebp-0x38]
    jmp edges_project_y
edges_present_y:
    call edges_pad_y
    push edx
    mov edx, DWORD PTR [ebp+0x10]
edges_project_y:
    shl edx, 0x6
    add eax, edx
    pop edx
    add eax, 0x10
    cmp eax, offset flat:height-17
    jle edges_branch_3
    mov eax, offset flat:height-17
edges_branch_3:
    ret
edges_guard_y:
    call edges_pad_y
    neg eax
    add eax, edx
    sub eax, 0x10
    sar eax, 0x6
    jns edges_branch_4
    mov eax, 0x10000
edges_branch_4:
    ret

.global mouse_world_y
mouse_world_y:
    call edges_pad_y
    sub edx, eax
    mov eax, edx
    sar edx, 0x1f
    ret
edges_present:
    call edges_present_y
    mov ebx, eax
    jmp edges_present_x

.global animation_columns
animation_columns:
    add edx, offset flat:columns
    cmp edx, DWORD PTR [eax+WORLD_W]
    jle edges_branch_5
    mov edx, DWORD PTR [eax+WORLD_W]
edges_branch_5:
    cmp ebx, edx
    ret

.global animation_rows
animation_rows:
    push edx
    mov edx, eax
    mov eax, DWORD PTR [world_ptr]
    mov eax, DWORD PTR [eax+WORLD_H]
    add edx, offset flat:rows
    cmp eax, edx
    jle edges_branch_6
    mov eax, edx
edges_branch_6:
    pop edx
    cmp edi, eax
    ret
paint_margins:
    mov DWORD PTR [ebp+0x1c], 0x1
    pushfd
    pushad
    cld
    mov esi, DWORD PTR [ebp-0x4]
    mov ebp, esp
    sub esp, 0x1c
    test esi, esi
    je edges_done
    cmp DWORD PTR [esi], offset flat:surface
    jne edges_done
    mov esi, DWORD PTR [esi+0x4]
    test esi, esi
    je edges_done
    mov eax, esi
    add eax, offset flat:pixels
    jb edges_done
    add esi, offset flat:world_start
    mov DWORD PTR [ebp-0x4], esi
    mov eax, DWORD PTR [world_ptr]
    test eax, eax
    je edges_done
    mov edi, eax
    mov edx, DWORD PTR [edi+WORLD_W]
    dec edx
    cmp edx, 0x63
    ja edges_done
    inc edx
    call edges_pad_x
    mov DWORD PTR [ebp-0x8], eax
    test eax, eax
    jne edges_save_right
    sub edx, [edi+SCROLL_X]
    cmp edx, offset flat:columns
    jne edges_save_right
    mov eax, offset flat:partial_x
edges_save_right:
    mov DWORD PTR [ebp-0xc], eax
    mov edx, DWORD PTR [edi+WORLD_H]
    dec edx
    cmp edx, 0x63
    ja edges_done
    inc edx
    call edges_pad_y
    mov DWORD PTR [ebp-0x10], eax
    test eax, eax
    jne edges_end_y
    sub edx, DWORD PTR [edi+SCROLL_Y]
    cmp edx, offset flat:rows
    jne edges_end_y
    mov eax, offset flat:partial_y
edges_end_y:
    mov DWORD PTR [ebp-0x14], eax
    mov eax, DWORD PTR [ebp-0xc]
    or eax, DWORD PTR [ebp-0x14]
    je edges_done
    push DWORD PTR [ebp-20]
    push DWORD PTR [ebp-16]
    push DWORD PTR [ebp-12]
    push DWORD PTR [ebp-8]
    sub esi, offset flat:world_start
    push esi
    push offset flat:height
    push offset flat:width
    call DWORD PTR [C4K_Margins_v1]
    add esp, 28
    test eax, eax
    jz edges_done
    push ebp
    mov eax, 32
    mov edx, 16
    mov ebx, offset flat:width-33
    mov ecx, offset flat:height-17
    call 0x40d560
    pop ebp
edges_done:
    mov esp, ebp
    popad
    popfd
    ret

fill_for_cell:
    push eax
    mov eax, offset flat:after_cell_draw
    cmp eax, DWORD PTR [ebp+0x20]
    pop eax
    jne edges_branch_8
    ret 0x8
edges_branch_8:
    jmp clipping_fill
