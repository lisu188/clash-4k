# Own a temporary 640x480 castle canvas for the lifetime of the root call.
# Check the render owner and thread on each transition. Restore the exact
# physical surface before leaving. Per-process state lives in .c4data.

castle_try_enter:
    pushfd
    pushad
    mov DWORD PTR [modal_enter_status], 0x0
    cmp DWORD PTR [modal_phase], 0x0
    jne castle_enter_reentry
    cmp DWORD PTR [modal_fault], 0x0
    jne castle_enter_reject
    mov esi, DWORD PTR [map_surface]
    test esi, esi
    je castle_enter_reject
    cmp WORD PTR [esi], offset flat:width
    jne castle_enter_reject
    cmp WORD PTR [esi+0x2], offset flat:height
    jne castle_enter_reject
    cmp DWORD PTR [esi+0x4], 0x0
    je castle_enter_reject
    cmp DWORD PTR [esi+0xb8], offset flat:memory_vtable
    jne castle_enter_reject
    cmp DWORD PTR [render_hook], offset flat:map_render
    jmp overview_frame
camera_branch_3:
    cmp DWORD PTR [lower_row_owner], 0x0
    jne castle_enter_reject
    cmp DWORD PTR [post_tile_callback], 0x0
    jne castle_enter_reject
    mov esi, DWORD PTR [primary_surface]
    cmp esi, offset flat:surface
    jne castle_enter_reject
    cmp DWORD PTR [primary_vtable_field], offset flat:primary_vtable
    jne castle_enter_reject
    cmp DWORD PTR [primary_depth], 0x8
    jne castle_enter_reject
    mov esi, DWORD PTR [primary_backend]
    test esi, esi
    je castle_enter_reject
    cmp DWORD PTR [esi+0xa4], 0x0
    je castle_enter_reject
    call DWORD PTR [getcurrentthreadid_iat]
    test eax, eax
    je castle_enter_reject
    mov esi, DWORD PTR [map_surface]
    mov edi, DWORD PTR [render_device]
    cmp edi, esi
    je castle_enter_render_ok
    cmp edi, offset flat:primary_surface
    jne castle_enter_reject
castle_enter_render_ok:
    mov eax, 0xbc
    call 0x473ff0
    test eax, eax
    je castle_enter_reject
    mov [modal_pending_header], eax
    mov eax, 0x4b000
    call 0x473ff0
    test eax, eax
    je castle_enter_rollback
    mov [modal_pending_pixels], eax
    mov edi, eax
    xor eax, eax
    mov ecx, 0x12c00
    cld
    rep stosd
    mov eax, [modal_pending_header]
    mov edx, 0x280
    mov ebx, 0x1e0
    call 0x401e00
    mov edx, DWORD PTR [modal_pending_pixels]
    mov DWORD PTR [eax+0x4], edx
    mov DWORD PTR [eax+0xb8], offset flat:memory_vtable
    mov [modal_native], eax
    mov eax, [modal_pending_pixels]
    mov [modal_native_pixels], eax
    mov eax, DWORD PTR [map_surface]
    mov [modal_physical], eax
    mov eax, DWORD PTR [eax+0x4]
    mov [modal_physical_pixels], eax
    mov eax, DWORD PTR [render_device]
    mov [modal_saved_render], eax
    mov eax, DWORD PTR [esp+0x1c]
    mov [modal_root_esp], eax
    call DWORD PTR [getcurrentthreadid_iat]
    mov [modal_owner_tid], eax
    mov eax, [modal_native]
    mov DWORD PTR [map_surface], eax
    mov DWORD PTR [render_device], eax
    mov DWORD PTR [modal_pending_header], 0x0
    mov DWORD PTR [modal_pending_pixels], 0x0
    mov DWORD PTR [modal_phase], 0x1
    mov DWORD PTR [modal_enter_status], 0x1
    mov DWORD PTR [modal_leave_status], 0x0
    inc DWORD PTR [modal_allocations]
    mov DWORD PTR [esp+0x1c], 0x1
    popad
    popfd
    ret
castle_enter_rollback:
    mov eax, [modal_pending_header]
    call 0x4740dd
    mov DWORD PTR [modal_pending_header], 0x0
    mov DWORD PTR [modal_pending_pixels], 0x0
    jmp castle_enter_reject
castle_enter_reentry:
    mov DWORD PTR [modal_fault], 0x5
castle_enter_reject:
    mov DWORD PTR [esp+0x1c], 0x0
    popad
    popfd
    ret
# EAX selects a validation, full mirror or dirty copy. EDX is either null
# or a Transfer assembled from the game's saved blit arguments in rooms.s.
castle_pixels:
    cld
    push edx
    push eax
    push DWORD PTR [modal_native_pixels]
    push DWORD PTR [modal_physical_pixels]
    push offset flat:height
    push offset flat:width
    call DWORD PTR [C4K_Canvas_v1]
    add esp, 24
    ret

# All three transitions require the same thread, surface owners, nonoverlapping
# buffers and 8-bit primary target. Their callers retain the distinct fault codes.
castle_check_pair:
    call DWORD PTR [getcurrentthreadid_iat]
    cmp eax, DWORD PTR [modal_owner_tid]
    jne castle_pair_bad
    mov esi, DWORD PTR [modal_physical]
    test esi, esi
    je castle_pair_bad
    cmp WORD PTR [esi], offset flat:width
    jne castle_pair_bad
    cmp WORD PTR [esi+0x2], offset flat:height
    jne castle_pair_bad
    cmp DWORD PTR [esi+0x4], 0x0
    je castle_pair_bad
    cmp DWORD PTR [esi+0xb8], offset flat:memory_vtable
    jne castle_pair_bad
    mov edi, DWORD PTR [modal_native]
    test edi, edi
    je castle_pair_bad
    cmp WORD PTR [edi], 0x280
    jne castle_pair_bad
    cmp WORD PTR [edi+0x2], 0x1e0
    jne castle_pair_bad
    cmp DWORD PTR [edi+0x4], 0x0
    je castle_pair_bad
    cmp DWORD PTR [edi+0xb8], offset flat:memory_vtable
    jne castle_pair_bad
    cmp DWORD PTR [edi+0xac], 0x0
    jne castle_pair_bad
    cmp edi, DWORD PTR [map_surface]
    jne castle_pair_bad
    cmp esi, edi
    je castle_pair_bad
    mov edx, DWORD PTR [esi+0x4]
    cmp edx, DWORD PTR [modal_physical_pixels]
    jne castle_pair_bad
    mov ecx, DWORD PTR [edi+0x4]
    cmp ecx, DWORD PTR [modal_native_pixels]
    jne castle_pair_bad
    xor eax, eax
    xor edx, edx
    call castle_pixels
    test eax, eax
    jz castle_pair_bad
    mov esi, DWORD PTR [primary_surface]
    cmp esi, offset flat:surface
    jne castle_pair_bad
    cmp DWORD PTR [primary_vtable_field], offset flat:primary_vtable
    jne castle_pair_bad
    cmp DWORD PTR [primary_depth], 0x8
    jne castle_pair_bad
    mov esi, DWORD PTR [primary_backend]
    test esi, esi
    je castle_pair_bad
    cmp DWORD PTR [esi+0xa4], 0x0
    je castle_pair_bad
    mov eax, 1
    ret
castle_pair_bad:
    xor eax, eax
    ret

castle_mirror:
    pushfd
    pushad
    mov DWORD PTR [modal_mirror_status], 0x0
    cmp DWORD PTR [modal_phase], 0x1
    jne castle_mirror_inactive
    call castle_check_pair
    test eax, eax
    jz castle_mirror_reject
    mov edi, [modal_physical_pixels]
    call restore_shaded
    mov eax, 1
    xor edx, edx
    call castle_pixels
    test eax, eax
    jz castle_mirror_reject
    mov DWORD PTR [modal_mirror_status], 0x1
    inc DWORD PTR [modal_mirrors]
    mov DWORD PTR [esp+0x1c], 0x1
    popad
    popfd
    ret
castle_mirror_reject:
    mov DWORD PTR [modal_fault], 0x2
castle_mirror_inactive:
    mov DWORD PTR [esp+0x1c], 0x0
    popad
    popfd
    ret
castle_try_leave:
    pushfd
    pushad
    mov DWORD PTR [modal_leave_status], 0x0
    cmp DWORD PTR [modal_phase], 0x1
    jne castle_leave_inactive
    call castle_check_pair
    test eax, eax
    jz castle_leave_reject
    mov eax, [modal_root_esp]
    sub eax, 0x3c
    cmp eax, DWORD PTR [esp+0x1c]
    jne castle_leave_reject
    mov eax, [modal_physical]
    mov DWORD PTR [map_surface], eax
    mov eax, [modal_saved_render]
    mov DWORD PTR [render_device], eax
    mov eax, [modal_native]
    mov DWORD PTR [modal_phase], 0x0
    mov DWORD PTR [modal_native], 0x0
    mov edx, 0x2
    call 0x403e50
    mov DWORD PTR [modal_physical], 0x0
    mov DWORD PTR [modal_saved_render], 0x0
    mov DWORD PTR [modal_root_esp], 0x0
    mov DWORD PTR [modal_owner_tid], 0x0
    mov DWORD PTR [modal_native_pixels], 0x0
    mov DWORD PTR [modal_physical_pixels], 0x0
    mov DWORD PTR [modal_leave_status], 0x1
    inc DWORD PTR [modal_frees]
    mov DWORD PTR [esp+0x1c], 0x1
    popad
    popfd
    ret
castle_leave_reject:
    mov DWORD PTR [modal_fault], 0x3
castle_leave_inactive:
    mov DWORD PTR [esp+0x1c], 0x0
    popad
    popfd
    ret
castle_is_active:
    pushfd
    pushad
    cmp DWORD PTR [modal_phase], 0x1
    jne castle_active_no
    call castle_check_pair
    test eax, eax
    jz castle_active_bad
    mov DWORD PTR [esp+0x1c], 0x1
    popad
    popfd
    ret
castle_active_bad:
    mov DWORD PTR [modal_fault], 0x4
castle_active_no:
    mov DWORD PTR [esp+0x1c], 0x0
    popad
    popfd
    ret

.global castle_root_entry
castle_root_entry:
    pushfd
    pushad
    lea eax, [esp+0x24]
    call capture_map
castle_after_capture:
    popad
    popfd
    push ebx
    push ecx
    push edx
    push esi
    push edi
    jmp 0x422185

.global castle_overview_draw
castle_overview_draw:
    pushfd
    pushad
    call castle_is_active
    test eax, eax
    je castle_draw_fallback_saved
    popad
    popfd
    jmp castle_draw_active
castle_draw_fallback_saved:
    popad
    popfd
    jmp castle_draw_native
castle_draw_active:
    call castle_draw_native
    pushfd
    pushad
    call castle_mirror
    popad
    popfd
    ret
castle_draw_native:
    push ebx
    push ecx
    push edx
    push esi
    push edi
    jmp 0x422025
castle_full_blit:
    pushfd
    pushad
    mov eax, DWORD PTR [modal_native]
    cmp eax, DWORD PTR [esp+0x1c]
    jne castle_blit_done
    call castle_mirror
castle_blit_done:
    popad
    popfd
    jmp present_surface
.global castle_overview_wrapper
castle_overview_wrapper:
    pushfd
    pushad
    call castle_is_active
    test eax, eax
    je castle_overview_wrapper_fallback_saved
    popad
    popfd
    jmp castle_overview_wrapper_active
castle_overview_wrapper_fallback_saved:
    popad
    popfd
    pushad
    call 0x422020
    jmp castle_recenter
castle_overview_wrapper_active:
    pushad
    call 0x422020
    popad
    ret
.global castle_action_wrapper
castle_action_wrapper:
    pushfd
    pushad
    call castle_is_active
    test eax, eax
    je castle_action_wrapper_fallback_saved
    popad
    popfd
    jmp castle_action_wrapper_active
castle_action_wrapper_fallback_saved:
    popad
    popfd
    pushad
    call 0x435b90
    jmp room_recenter
castle_action_wrapper_active:
    pushad
    call 0x435b90
    popad
    ret

.global castle_leave_before_map
castle_leave_before_map:
    pushfd
    pushad
    lea eax, [esp+0x24]
    call release_snapshot
    popad
    popfd
    jmp 0x40ad40
