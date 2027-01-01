# The renderer uses the same inset for drawing, hit testing and animation.
# Only EAX changes on projection. The mouse sites additionally require the
# sign in EDX for the game's signed division by 64.
.macro axis_call proc, dimension, border, extent, value
    push ecx
    push edx
    push \value
    mov eax, [world_ptr]
    test eax, eax
    jz 1f
    mov eax, [eax+\extent]
1:
    push eax
    push \border
    push offset flat:\dimension
    cld
    call DWORD PTR [\proc]
    add esp, 16
    pop edx
    pop ecx
.endm

edges_paint_x:
    axis_call C4K_Project_v1, width, 32, WORLD_W, "DWORD PTR [ebp-0x34]"
    ret
edges_paint_y:
    axis_call C4K_Project_v1, height, 16, WORLD_H, "DWORD PTR [ebp-0x38]"
    ret

edges_present:
    axis_call C4K_Project_v1, height, 16, WORLD_H, "DWORD PTR [ebp+0x10]"
    mov ebx, eax
    axis_call C4K_Project_v1, width, 32, WORLD_W, "DWORD PTR [ebp+0x1c]"
    ret

.global mouse_world_x
mouse_world_x:
    axis_call C4K_Mouse_v1, width, 32, WORLD_W, edx
    mov edx, eax
    sar edx, 31
    ret

.global mouse_world_y
mouse_world_y:
    axis_call C4K_Mouse_v1, height, 16, WORLD_H, edx
    mov edx, eax
    sar edx, 31
    ret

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
    mov edi, [world_ptr]
    test edi, edi
    je edges_done
    # Fill the four cdecl margin arguments directly on the stack.
    sub esp, 16
    mov eax, esp
    push eax
    push DWORD PTR [edi+SCROLL_Y]
    push DWORD PTR [edi+SCROLL_X]
    push DWORD PTR [edi+WORLD_H]
    push DWORD PTR [edi+WORLD_W]
    push offset flat:height
    push offset flat:width
    call DWORD PTR [C4K_Edges_v1]
    add esp, 28
    test eax, eax
    jz edges_done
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
