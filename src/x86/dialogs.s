# Place confirmations, notifications and unit details within the viewport.
# Construction submenus share the lower command strip with the map.

.global confirm_anchor
confirm_anchor:
    pushfd
    neg eax
    add eax, offset flat:height
    sar eax, 1
    mov DWORD PTR [esp+0xb0], eax
    popfd
    mov eax, 0xbc
    ret

.global new_queen_anchor
new_queen_anchor:
    pushfd
    neg eax
    add eax, offset flat:height
    sar eax, 1
    mov DWORD PTR [esp+0xb8], eax
    popfd
    mov eax, 0xbc
    ret

.global queen_message_anchor
queen_message_anchor:
    pushfd
    neg eax
    add eax, offset flat:height
    sar eax, 1
    mov edi, eax
    popfd
    mov eax, 0xbc
    ret

.global unit_detail
unit_detail:
    pushfd
    pushad
    mov ebx, 0xc9
    mov edi, 0x74
    call details_place
    mov DWORD PTR [esp+0x1c], eax
    mov DWORD PTR [esp+0x14], edx
    popad
    popfd
    jmp 0x41a690

.global wall_detail
wall_detail:
    pushfd
    pushad
    mov ebx, 0xbc
    mov edi, 0x4b
    call details_place
    mov DWORD PTR [esp+0x1c], eax
    mov DWORD PTR [esp+0x14], edx
    popad
    popfd
    jmp 0x431940

.global popup_anchor
popup_anchor:
    pushfd
    pushad
    mov edi, DWORD PTR [esp+0x34]
    test edi, edi
    je details_fallback
    mov edi, DWORD PTR [edi]
    test edi, edi
    je details_fallback
    movzx ebx, WORD PTR [edi]
    movzx edi, WORD PTR [edi+0x2]
    lea eax, [ebx-0x1]
    cmp eax, offset flat:width-1
    ja details_fallback
    lea eax, [edi-0x1]
    cmp eax, offset flat:height-1
    ja details_fallback
    call details_place
    mov DWORD PTR [esp+0x38], eax
    mov DWORD PTR [esp+0x48], edx
    popad
    popfd
    ret
details_fallback:
    mov DWORD PTR [esp+0x38], ecx
    mov DWORD PTR [esp+0x48], ecx
    popad
    popfd
    ret
details_place:
    movzx ecx, BYTE PTR [mouse_shift]
    cmp ecx, 0x1f
    ja details_center
    mov eax, DWORD PTR [mouse_x]
    sar eax, cl
    mov edx, DWORD PTR [mouse_y]
    sar edx, cl
    cmp eax, offset flat:width-1
    ja details_center
    cmp edx, offset flat:height-1
    ja details_center
    cmp ebx, offset flat:width-64
    ja details_center
    cmp edi, offset flat:height-96
    ja details_center
    mov esi, offset flat:width-32
    sub esi, ebx
    add eax, 0x20
    cmp eax, esi
    jle details_x_done
    sub eax, 0x40
    sub eax, ebx
    cmp eax, 0x20
    jge details_x_positive
    mov eax, 0x20
details_x_positive:
    cmp eax, esi
    jle details_x_done
    mov eax, esi
details_x_done:
    mov esi, offset flat:height-80
    sub esi, edi
    add edx, 0x10
    cmp edx, esi
    jle details_y_done
    sub edx, 0x20
    sub edx, edi
    cmp edx, 0x10
    jge details_y_positive
    mov edx, 0x10
details_y_positive:
    cmp edx, esi
    jle details_y_done
    mov edx, esi
details_y_done:
    ret
details_center:
    mov eax, offset flat:width
    sub eax, ebx
    shr eax, 1
    mov edx, offset flat:height
    sub edx, edi
    shr edx, 1
    ret

.global leave_keep
leave_keep:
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
    ret

.global restore_filter
restore_filter:
    push ecx
    call leave_keep
    pop ecx
    ret

.global open_commands
open_commands:
    mov ecx, offset flat:IMAGE
    mov DWORD PTR [building_menu], 0x1
    jmp 0x419d80

.global close_commands
close_commands:
    mov ecx, offset flat:IMAGE
    mov DWORD PTR [building_menu], 0x0
    jmp 0x419d80
draw_commands:
    mov ecx, offset flat:IMAGE
    cmp DWORD PTR [building_menu], 0x0
    je details_branch_1
    mov edx, DWORD PTR [tile_callback]
    sub edx, ecx
    mov eax, offset flat:build_buttons
    cmp edx, 0x25120
    jne details_branch_2
    mov eax, offset flat:road_buttons
details_branch_2:
    cmp edx, 0x29ec0
    jne details_branch_1
    mov eax, offset flat:factory_buttons
details_branch_1:
    jmp 0x419d80
