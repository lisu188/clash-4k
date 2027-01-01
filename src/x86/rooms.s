# Barracks transfers can target a local canvas or the real primary surface.
# Keep the software cursor on the physical surface, protect its background
# and mirror only the affected rows when recruiting or selling units.

.global slots_slot_blit
slots_slot_blit:
    pushfd
    pushad
    cmp DWORD PTR [modal_fault], 0x0
    jne slots_fallback
    call castle_is_active
    test eax, eax
    je slots_fallback
    mov eax, [modal_native]
    cmp eax, DWORD PTR [esp+0x1c]
    jne slots_fallback
    cmp DWORD PTR [esp+0x14], 0x0
    jne slots_fallback
    mov eax, DWORD PTR [esp+0x10]
    cmp eax, 0x7e
    je slots_x_ok
    cmp eax, 0xc5
    je slots_x_ok
    cmp eax, 0x10c
    je slots_x_ok
    cmp eax, 0x153
    je slots_x_ok
    cmp eax, 0x19a
    je slots_x_ok
    cmp eax, 0x1e1
    je slots_x_ok
    jmp slots_fallback
slots_x_ok:
    mov ecx, DWORD PTR [esp+0x18]
    cmp ecx, 0x4b
    je slots_y_ok
    cmp ecx, 0xce
    jne slots_fallback
slots_y_ok:
    cmp eax, DWORD PTR [esp+0x30]
    jne slots_fallback
    cmp ecx, DWORD PTR [esp+0x34]
    jne slots_fallback
    lea edx, [eax+0x20]
    cmp edx, DWORD PTR [esp+0x28]
    jne slots_fallback
    lea edx, [ecx+0x40]
    cmp edx, DWORD PTR [esp+0x2c]
    jne slots_fallback
    mov esi, DWORD PTR [modal_native_pixels]
    imul edx, ecx, 0x280
    add edx, eax
    add esi, edx
    mov edi, DWORD PTR [modal_physical_pixels]
    imul edx, ecx, offset flat:width
    add edx, eax
    add edi, edx
    add edi, offset flat:canvas_start
    mov edx, 0x41
    cld
slots_copy_row:
    mov ecx, 0x21
    rep movsb
    add esi, 0x25f
    add edi, offset flat:width-33
    dec edx
    jne slots_copy_row
slots_after_dirty_copy:
    add DWORD PTR [esp+0x30], offset flat:origin_x
    add DWORD PTR [esp+0x34], offset flat:origin_y
slots_fallback:
    popad
    popfd
    jmp 0x4024e0

.global primary_full_blit
primary_full_blit:
    pushfd
    pushad
    mov eax, [modal_native]
    cmp eax, DWORD PTR [esp+0x1c]
    jne primary_full_fallback
    cmp DWORD PTR [modal_fault], 0x0
    jne primary_full_fallback
    call castle_is_active
    test eax, eax
    je primary_full_fallback
    cmp DWORD PTR [cursor_visible], 0x1
    ja primary_full_fallback
    jne primary_full_cursor_context_valid
    mov esi, DWORD PTR [native_cursor_descriptor]
    cmp esi, offset flat:native_static_cursor_descriptor_519678
    je primary_cursor_descriptor_0
    cmp esi, offset flat:native_static_cursor_descriptor_5196a0
    je primary_cursor_descriptor_1
    cmp esi, offset flat:native_static_cursor_descriptor_5196c8
    je primary_cursor_descriptor_2
    cmp esi, offset flat:native_static_cursor_descriptor_5196f0
    je primary_cursor_descriptor_3
    cmp esi, offset flat:native_static_cursor_descriptor_519718
    je primary_cursor_descriptor_4
    cmp esi, offset flat:native_static_cursor_descriptor_519740
    je primary_cursor_descriptor_5
    cmp esi, offset flat:native_static_cursor_descriptor_519768
    je primary_cursor_descriptor_6
    cmp esi, offset flat:native_static_cursor_descriptor_519790
    je primary_cursor_descriptor_7
    cmp esi, offset flat:native_static_cursor_descriptor_5197b8
    je primary_cursor_descriptor_8
    cmp esi, offset flat:native_static_cursor_descriptor_5197e0
    je primary_cursor_descriptor_9
    cmp esi, offset flat:native_static_cursor_descriptor_519808
    je primary_cursor_descriptor_10
    cmp esi, offset flat:native_static_cursor_descriptor_519830
    je primary_cursor_descriptor_11
    cmp esi, offset flat:native_static_cursor_descriptor_519858
    je primary_cursor_descriptor_12
    cmp esi, offset flat:native_static_cursor_descriptor_519880
    je primary_cursor_descriptor_13
    cmp esi, offset flat:native_static_cursor_descriptor_5198a8
    je primary_cursor_descriptor_14
    cmp esi, offset flat:native_static_cursor_descriptor_5198d0
    je primary_cursor_descriptor_15
    cmp esi, offset flat:native_static_cursor_descriptor_5198f8
    je primary_cursor_descriptor_16
    cmp esi, offset flat:native_static_cursor_descriptor_519920
    je primary_cursor_descriptor_17
    cmp esi, offset flat:native_static_cursor_descriptor
    je primary_cursor_descriptor_18
    jmp primary_full_fallback
primary_cursor_descriptor_0:
    cmp DWORD PTR [esi+0x0], 0x1
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x4], 0x1
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x8], 0x0
    jne primary_full_fallback
    jmp primary_cursor_descriptor_valid
primary_cursor_descriptor_1:
    cmp DWORD PTR [esi+0x0], 0x2
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x4], 0x2
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x8], 0x0
    jne primary_full_fallback
    jmp primary_cursor_descriptor_valid
primary_cursor_descriptor_2:
    cmp DWORD PTR [esi+0x0], 0x3
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x4], 0x3
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x8], 0x0
    jne primary_full_fallback
    jmp primary_cursor_descriptor_valid
primary_cursor_descriptor_3:
    cmp DWORD PTR [esi+0x0], 0x4
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x4], 0x4
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x8], 0x0
    jne primary_full_fallback
    jmp primary_cursor_descriptor_valid
primary_cursor_descriptor_4:
    cmp DWORD PTR [esi+0x0], 0x5
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x4], 0x5
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x8], 0x0
    jne primary_full_fallback
    jmp primary_cursor_descriptor_valid
primary_cursor_descriptor_5:
    cmp DWORD PTR [esi+0x0], 0x6
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x4], 0x6
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x8], 0x0
    jne primary_full_fallback
    jmp primary_cursor_descriptor_valid
primary_cursor_descriptor_6:
    cmp DWORD PTR [esi+0x0], 0x8
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x4], 0x8
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x8], 0x0
    jne primary_full_fallback
    jmp primary_cursor_descriptor_valid
primary_cursor_descriptor_7:
    cmp DWORD PTR [esi+0x0], 0x9
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x4], 0x9
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x8], 0x0
    jne primary_full_fallback
    jmp primary_cursor_descriptor_valid
primary_cursor_descriptor_8:
    cmp DWORD PTR [esi+0x0], 0xa
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x4], 0xa
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x8], 0x0
    jne primary_full_fallback
    jmp primary_cursor_descriptor_valid
primary_cursor_descriptor_9:
    cmp DWORD PTR [esi+0x0], 0xb
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x4], 0xb
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x8], 0x0
    jne primary_full_fallback
    jmp primary_cursor_descriptor_valid
primary_cursor_descriptor_10:
    cmp DWORD PTR [esi+0x0], 0xc
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x4], 0x1a
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x8], 0xa
    jne primary_full_fallback
    jmp primary_cursor_descriptor_valid
primary_cursor_descriptor_11:
    cmp DWORD PTR [esi+0x0], 0x1f
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x4], 0x26
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x8], 0xa
    jne primary_full_fallback
    jmp primary_cursor_descriptor_valid
primary_cursor_descriptor_12:
    cmp DWORD PTR [esi+0x0], 0x27
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x4], 0x27
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x8], 0x0
    jne primary_full_fallback
    jmp primary_cursor_descriptor_valid
primary_cursor_descriptor_13:
    cmp DWORD PTR [esi+0x0], 0x28
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x4], 0x28
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x8], 0x0
    jne primary_full_fallback
    jmp primary_cursor_descriptor_valid
primary_cursor_descriptor_14:
    cmp DWORD PTR [esi+0x0], 0x29
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x4], 0x29
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x8], 0x0
    jne primary_full_fallback
    jmp primary_cursor_descriptor_valid
primary_cursor_descriptor_15:
    cmp DWORD PTR [esi+0x0], 0x2a
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x4], 0x2a
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x8], 0x0
    jne primary_full_fallback
    jmp primary_cursor_descriptor_valid
primary_cursor_descriptor_16:
    cmp DWORD PTR [esi+0x0], 0x2b
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x4], 0x32
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x8], 0xa
    jne primary_full_fallback
    jmp primary_cursor_descriptor_valid
primary_cursor_descriptor_17:
    cmp DWORD PTR [esi+0x0], 0x33
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x4], 0x33
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x8], 0x0
    jne primary_full_fallback
    jmp primary_cursor_descriptor_valid
primary_cursor_descriptor_18:
    cmp DWORD PTR [esi+0x0], 0x0
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x4], 0x0
    jne primary_full_fallback
    cmp DWORD PTR [esi+0x8], 0x0
    jne primary_full_fallback
primary_cursor_descriptor_valid:
    mov ecx, DWORD PTR [esi+0xc]
    mov ebp, DWORD PTR [esi+0x10]
    cmp ecx, 0x1
    jb primary_full_fallback
    cmp ecx, 0x40
    ja primary_full_fallback
    cmp ebp, 0x1
    jb primary_full_fallback
    cmp ebp, 0x40
    ja primary_full_fallback
    mov edx, DWORD PTR [esi+0x20]
    mov eax, DWORD PTR [esi+0x4]
    sub eax, DWORD PTR [esi]
    cmp edx, eax
    ja primary_full_fallback
    add edx, DWORD PTR [esi]
    mov ebx, DWORD PTR [native_loaded_cursor_sprite_set]
    cmp ebx, 0x10000
    jb primary_full_fallback
    cmp ebx, 0x7ffdeff0
    ja primary_full_fallback
    movzx eax, WORD PTR [ebx+0x1004]
    cmp eax, 0x1
    jb primary_full_fallback
    cmp eax, 0x400
    ja primary_full_fallback
    cmp edx, eax
    jae primary_full_fallback
    mov edi, DWORD PTR [ebx+edx*4]
    cmp edi, 0x10000
    jb primary_full_fallback
    cmp edi, 0x7ffdfffc
    ja primary_full_fallback
    movzx eax, WORD PTR [edi]
    cmp eax, 0x1
    jb primary_full_fallback
    cmp eax, ecx
    ja primary_full_fallback
    movzx eax, WORD PTR [edi+0x2]
    cmp eax, 0x1
    jb primary_full_fallback
    cmp eax, ebp
    ja primary_full_fallback
    mov esi, edi
    mov ebp, DWORD PTR [native_cursor_backing_surface]
    cmp ebp, 0x10000
    jb primary_full_fallback
    cmp ebp, 0x7ffdff44
    ja primary_full_fallback
    cmp DWORD PTR [ebp], 0x400040
    jne primary_full_fallback
    cmp DWORD PTR [ebp+0xb8], offset flat:memory_vtable
    jne primary_full_fallback
    mov edi, DWORD PTR [ebp+0x4]
    cmp edi, 0x10000
    jb primary_full_fallback
    cmp edi, 0x7ffdf000
    ja primary_full_fallback
    mov ecx, DWORD PTR [modal_native]
    mov eax, ebp
    add eax, 0xbc
    jb primary_full_fallback
    mov edx, ecx
    add edx, 0xbc
    jb primary_full_fallback
    cmp ebp, edx
    jae primary_cursor_disjoint_header_native
    cmp eax, ecx
    jbe primary_cursor_disjoint_header_native
    jmp primary_full_fallback
primary_cursor_disjoint_header_native:
    mov ecx, DWORD PTR [modal_physical]
    mov eax, ebp
    add eax, 0xbc
    jb primary_full_fallback
    mov edx, ecx
    add edx, 0xbc
    jb primary_full_fallback
    cmp ebp, edx
    jae primary_cursor_disjoint_header_physical
    cmp eax, ecx
    jbe primary_cursor_disjoint_header_physical
    jmp primary_full_fallback
primary_cursor_disjoint_header_physical:
    mov ecx, DWORD PTR [modal_native_pixels]
    mov eax, ebp
    add eax, 0xbc
    jb primary_full_fallback
    mov edx, ecx
    add edx, 0x4b000
    jb primary_full_fallback
    cmp ebp, edx
    jae primary_cursor_disjoint_header_native_pixels
    cmp eax, ecx
    jbe primary_cursor_disjoint_header_native_pixels
    jmp primary_full_fallback
primary_cursor_disjoint_header_native_pixels:
    mov ecx, DWORD PTR [modal_physical_pixels]
    mov eax, ebp
    add eax, 0xbc
    jb primary_full_fallback
    mov edx, ecx
    add edx, offset flat:pixels
    jb primary_full_fallback
    cmp ebp, edx
    jae primary_cursor_disjoint_header_physical_pixels
    cmp eax, ecx
    jbe primary_cursor_disjoint_header_physical_pixels
    jmp primary_full_fallback
primary_cursor_disjoint_header_physical_pixels:
    mov ecx, DWORD PTR [modal_native]
    mov eax, edi
    add eax, 0x1000
    jb primary_full_fallback
    mov edx, ecx
    add edx, 0xbc
    jb primary_full_fallback
    cmp edi, edx
    jae primary_cursor_disjoint_pixels_native
    cmp eax, ecx
    jbe primary_cursor_disjoint_pixels_native
    jmp primary_full_fallback
primary_cursor_disjoint_pixels_native:
    mov ecx, DWORD PTR [modal_physical]
    mov eax, edi
    add eax, 0x1000
    jb primary_full_fallback
    mov edx, ecx
    add edx, 0xbc
    jb primary_full_fallback
    cmp edi, edx
    jae primary_cursor_disjoint_pixels_physical
    cmp eax, ecx
    jbe primary_cursor_disjoint_pixels_physical
    jmp primary_full_fallback
primary_cursor_disjoint_pixels_physical:
    mov ecx, DWORD PTR [modal_native_pixels]
    mov eax, edi
    add eax, 0x1000
    jb primary_full_fallback
    mov edx, ecx
    add edx, 0x4b000
    jb primary_full_fallback
    cmp edi, edx
    jae primary_cursor_disjoint_pixels_native_pixels
    cmp eax, ecx
    jbe primary_cursor_disjoint_pixels_native_pixels
    jmp primary_full_fallback
primary_cursor_disjoint_pixels_native_pixels:
    mov ecx, DWORD PTR [modal_physical_pixels]
    mov eax, edi
    add eax, 0x1000
    jb primary_full_fallback
    mov edx, ecx
    add edx, offset flat:pixels
    jb primary_full_fallback
    cmp edi, edx
    jae primary_cursor_disjoint_pixels_physical_pixels
    cmp eax, ecx
    jbe primary_cursor_disjoint_pixels_physical_pixels
    jmp primary_full_fallback
primary_cursor_disjoint_pixels_physical_pixels:
    mov ecx, DWORD PTR [modal_native]
    mov eax, ebx
    add eax, 0x1010
    jb primary_full_fallback
    mov edx, ecx
    add edx, 0xbc
    jb primary_full_fallback
    cmp ebx, edx
    jae primary_cursor_disjoint_resource_native
    cmp eax, ecx
    jbe primary_cursor_disjoint_resource_native
    jmp primary_full_fallback
primary_cursor_disjoint_resource_native:
    mov ecx, DWORD PTR [modal_physical]
    mov eax, ebx
    add eax, 0x1010
    jb primary_full_fallback
    mov edx, ecx
    add edx, 0xbc
    jb primary_full_fallback
    cmp ebx, edx
    jae primary_cursor_disjoint_resource_physical
    cmp eax, ecx
    jbe primary_cursor_disjoint_resource_physical
    jmp primary_full_fallback
primary_cursor_disjoint_resource_physical:
    mov ecx, DWORD PTR [modal_native_pixels]
    mov eax, ebx
    add eax, 0x1010
    jb primary_full_fallback
    mov edx, ecx
    add edx, 0x4b000
    jb primary_full_fallback
    cmp ebx, edx
    jae primary_cursor_disjoint_resource_native_pixels
    cmp eax, ecx
    jbe primary_cursor_disjoint_resource_native_pixels
    jmp primary_full_fallback
primary_cursor_disjoint_resource_native_pixels:
    mov ecx, DWORD PTR [modal_physical_pixels]
    mov eax, ebx
    add eax, 0x1010
    jb primary_full_fallback
    mov edx, ecx
    add edx, offset flat:pixels
    jb primary_full_fallback
    cmp ebx, edx
    jae primary_cursor_disjoint_resource_physical_pixels
    cmp eax, ecx
    jbe primary_cursor_disjoint_resource_physical_pixels
    jmp primary_full_fallback
primary_cursor_disjoint_resource_physical_pixels:
    mov ecx, DWORD PTR [modal_native]
    mov eax, esi
    add eax, 0x4
    jb primary_full_fallback
    mov edx, ecx
    add edx, 0xbc
    jb primary_full_fallback
    cmp esi, edx
    jae primary_cursor_disjoint_sprite_native
    cmp eax, ecx
    jbe primary_cursor_disjoint_sprite_native
    jmp primary_full_fallback
primary_cursor_disjoint_sprite_native:
    mov ecx, DWORD PTR [modal_physical]
    mov eax, esi
    add eax, 0x4
    jb primary_full_fallback
    mov edx, ecx
    add edx, 0xbc
    jb primary_full_fallback
    cmp esi, edx
    jae primary_cursor_disjoint_sprite_physical
    cmp eax, ecx
    jbe primary_cursor_disjoint_sprite_physical
    jmp primary_full_fallback
primary_cursor_disjoint_sprite_physical:
    mov ecx, DWORD PTR [modal_native_pixels]
    mov eax, esi
    add eax, 0x4
    jb primary_full_fallback
    mov edx, ecx
    add edx, 0x4b000
    jb primary_full_fallback
    cmp esi, edx
    jae primary_cursor_disjoint_sprite_native_pixels
    cmp eax, ecx
    jbe primary_cursor_disjoint_sprite_native_pixels
    jmp primary_full_fallback
primary_cursor_disjoint_sprite_native_pixels:
    mov ecx, DWORD PTR [modal_physical_pixels]
    mov eax, esi
    add eax, 0x4
    jb primary_full_fallback
    mov edx, ecx
    add edx, offset flat:pixels
    jb primary_full_fallback
    cmp esi, edx
    jae primary_cursor_disjoint_sprite_physical_pixels
    cmp eax, ecx
    jbe primary_cursor_disjoint_sprite_physical_pixels
    jmp primary_full_fallback
primary_cursor_disjoint_sprite_physical_pixels:
    mov eax, edi
    add eax, 0x1000
    jb primary_full_fallback
    mov edx, ebp
    add edx, 0xbc
    jb primary_full_fallback
    cmp edi, edx
    jae primary_cursor_backing_disjoint_header
    cmp eax, ebp
    jbe primary_cursor_backing_disjoint_header
    jmp primary_full_fallback
primary_cursor_backing_disjoint_header:
    mov eax, edi
    add eax, 0x1000
    jb primary_full_fallback
    mov edx, ebx
    add edx, 0x1010
    jb primary_full_fallback
    cmp edi, edx
    jae primary_cursor_backing_disjoint_resource
    cmp eax, ebx
    jbe primary_cursor_backing_disjoint_resource
    jmp primary_full_fallback
primary_cursor_backing_disjoint_resource:
    mov eax, edi
    add eax, 0x1000
    jb primary_full_fallback
    mov edx, esi
    add edx, 0x4
    jb primary_full_fallback
    cmp edi, edx
    jae primary_full_cursor_context_valid
    cmp eax, esi
    jbe primary_full_cursor_context_valid
    jmp primary_full_fallback
primary_full_cursor_context_valid:
    call castle_mirror
    cmp eax, 0x1
    jne primary_full_fallback
    cmp DWORD PTR [cursor_visible], 0x0
    jne primary_full_cursor
    popad
    popfd
    push eax
    mov eax, [modal_physical]
    call present_surface
    pop eax
    ret
primary_full_cursor:
    mov eax, offset flat:cursor_object
    call 0x460f90
    popad
    popfd
    push eax
    mov eax, [modal_physical]
    call present_surface
    pop eax
    pushfd
    pushad
    mov eax, offset flat:cursor_object
    call 0x460ea0
    popad
    popfd
    ret
primary_full_fallback:
    popad
    popfd
    jmp castle_full_blit

.global primary_placeholder
primary_placeholder:
    mov ecx, 0x121
    mov ebx, 0xdc
    pushfd
    pushad
    cmp DWORD PTR [modal_fault], 0x0
    jne primary_placeholder_done
    call castle_is_active
    test eax, eax
    je primary_placeholder_done
    cmp DWORD PTR [esp+0x1c], offset flat:primary_surface
    jne primary_placeholder_done
    cmp DWORD PTR [esp+0x4], offset flat:primary_vtable
    jne primary_placeholder_done
    add DWORD PTR [esp+0x10], offset flat:origin_x
    add DWORD PTR [esp+0x18], offset flat:origin_y
primary_placeholder_done:
    popad
    popfd
    jmp 0x432f9e

.global primary_cursor_rect
primary_cursor_rect:
    pushfd
    pushad
    cmp DWORD PTR [modal_fault], 0x0
    jne primary_cursor_done
    call castle_is_active
    test eax, eax
    je primary_cursor_done
    cmp DWORD PTR [esp+0x1c], offset flat:cursor_object
    jne primary_cursor_done
    cmp DWORD PTR [esp+0x14], 0xdc
    jne primary_cursor_done
    cmp DWORD PTR [esp+0x10], 0x121
    jne primary_cursor_done
    cmp DWORD PTR [esp+0x18], 0xdc
    jb primary_cursor_done
    cmp DWORD PTR [esp+0x18], 0x27f
    ja primary_cursor_done
    cmp DWORD PTR [esp+0x28], 0x121
    jb primary_cursor_done
    cmp DWORD PTR [esp+0x28], 0x1df
    ja primary_cursor_done
    add DWORD PTR [esp+0x14], offset flat:origin_x
    add DWORD PTR [esp+0x18], offset flat:origin_x
    add DWORD PTR [esp+0x10], offset flat:origin_y
    add DWORD PTR [esp+0x28], offset flat:origin_y
primary_cursor_done:
    popad
    popfd
    jmp 0x460bb0

.global primary_panel_copy
primary_panel_copy:
    pushfd
    pushad
    cmp DWORD PTR [modal_fault], 0x0
    jne primary_panel_done
    call castle_is_active
    test eax, eax
    je primary_panel_done
    mov eax, [modal_native]
    cmp eax, DWORD PTR [esp+0x1c]
    jne primary_panel_done
    cmp DWORD PTR [esp+0x14], offset flat:primary_surface
    jne primary_panel_done
    cmp DWORD PTR [esp+0x10], 0xdc
    jne primary_panel_done
    cmp DWORD PTR [esp+0x18], 0x121
    jne primary_panel_done
    cmp DWORD PTR [esp+0x30], 0xdc
    jne primary_panel_done
    cmp DWORD PTR [esp+0x34], 0x121
    jne primary_panel_done
    cmp DWORD PTR [esp+0x28], 0xdc
    jb primary_panel_done
    cmp DWORD PTR [esp+0x28], 0x27f
    ja primary_panel_done
    cmp DWORD PTR [esp+0x2c], 0x121
    jb primary_panel_done
    cmp DWORD PTR [esp+0x2c], 0x1df
    ja primary_panel_done
    mov eax, DWORD PTR [esp+0x28]
    sub eax, DWORD PTR [esp+0x10]
    inc eax
    mov ebx, eax
    mov ebp, DWORD PTR [esp+0x2c]
    sub ebp, DWORD PTR [esp+0x18]
    inc ebp
    mov esi, DWORD PTR [modal_native_pixels]
    mov eax, DWORD PTR [esp+0x18]
    imul eax, eax, 0x280
    add eax, DWORD PTR [esp+0x10]
    add esi, eax
    mov edi, DWORD PTR [modal_physical_pixels]
    mov eax, DWORD PTR [esp+0x18]
    imul eax, eax, offset flat:width
    add eax, DWORD PTR [esp+0x10]
    add eax, offset flat:canvas_start
    add edi, eax
    cld
primary_panel_row:
    mov ecx, ebx
    rep movsb
    add esi, 0x280
    sub esi, ebx
    add edi, offset flat:width
    sub edi, ebx
    dec ebp
    jne primary_panel_row
    add DWORD PTR [esp+0x30], offset flat:origin_x
    add DWORD PTR [esp+0x34], offset flat:origin_y
primary_panel_done:
    popad
    popfd
    jmp 0x4024e0

.global numbers_quantity
numbers_quantity:
    pushfd
    pushad
    cmp DWORD PTR [modal_fault], 0x0
    jne numbers_quantity_delegate
    call castle_is_active
    test eax, eax
    je numbers_quantity_delegate
    cmp DWORD PTR [render_device], offset flat:primary_surface
    jne numbers_quantity_delegate
    cmp DWORD PTR [esp+0x8], offset flat:primary_surface
    jne numbers_quantity_delegate
    cmp DWORD PTR [esp+0x24], offset flat:exact_native_quantity_argument_432c6b
    jne numbers_quantity_delegate
    cmp DWORD PTR [esp+0x28], 0x221
    jne numbers_quantity_delegate
    cmp DWORD PTR [esp+0x2c], 0x265
    jne numbers_quantity_delegate
    cmp DWORD PTR [esp+0x30], 0x35
    jne numbers_quantity_delegate
    cmp DWORD PTR [esp+0x34], 0x3
    jne numbers_quantity_delegate
    cmp DWORD PTR [esp+0x38], offset flat:exact_native_quantity_argument
    jne numbers_quantity_delegate
    add DWORD PTR [esp+0x28], offset flat:origin_x
    add DWORD PTR [esp+0x2c], offset flat:origin_x
    add DWORD PTR [esp+0x30], offset flat:origin_y
numbers_quantity_delegate:
    popad
    popfd
    jmp 0x40c150

.global bounds_single
bounds_single:
    pushad
    mov eax, [modal_native]
    test eax, eax
    je bounds_single_hd
    cmp DWORD PTR [render_device], eax
    jne bounds_single_hd
    cmp DWORD PTR [modal_phase], 0x1
    jne bounds_single_reject
    cmp DWORD PTR [modal_fault], 0x0
    jne bounds_single_reject
    call castle_is_active
    test eax, eax
    je bounds_single_reject
    popad
    cmp DWORD PTR [eax], 0x280
    ret
bounds_single_hd:
    popad
    cmp DWORD PTR [eax], offset flat:width
    ret
bounds_single_reject:
    popad
    cmp eax, eax
    ret

.global bounds_list
bounds_list:
    pushad
    mov eax, [modal_native]
    test eax, eax
    je bounds_list_hd
    cmp DWORD PTR [render_device], eax
    jne bounds_list_hd
    cmp DWORD PTR [modal_phase], 0x1
    jne bounds_list_reject
    cmp DWORD PTR [modal_fault], 0x0
    jne bounds_list_reject
    call castle_is_active
    test eax, eax
    je bounds_list_reject
    popad
    cmp DWORD PTR [ecx], 0x280
    ret
bounds_list_hd:
    popad
    cmp DWORD PTR [ecx], offset flat:width
    ret
bounds_list_reject:
    popad
    cmp eax, eax
    ret

.global table_open
table_open:
    push ecx
    push edx
    mov cl, BYTE PTR [mouse_shift]
    mov edx, offset flat:origin_x
    shl edx, cl
    sub DWORD PTR [mouse_x], edx
    mov edx, offset flat:origin_y
    shl edx, cl
    sub DWORD PTR [mouse_y], edx
    pop edx
    pop ecx
    call 0x419dc0
    push eax
    push ecx
    push edx
    mov cl, BYTE PTR [mouse_shift]
    mov edx, offset flat:origin_x
    shl edx, cl
    add DWORD PTR [mouse_x], edx
    mov edx, offset flat:origin_y
    shl edx, cl
    add DWORD PTR [mouse_y], edx
    pop edx
    pop ecx
    pop eax
    jmp 0x435dfa

.global table_dispatch
table_dispatch:
    push ecx
    push edx
    mov cl, BYTE PTR [mouse_shift]
    mov edx, offset flat:origin_x
    shl edx, cl
    sub DWORD PTR [mouse_x], edx
    mov edx, offset flat:origin_y
    shl edx, cl
    sub DWORD PTR [mouse_y], edx
    pop edx
    pop ecx
    push edx
    mov eax, offset flat:primary_surface
    jmp 0x435b96

.global table_back
table_back:
    push eax
    push ecx
    push edx
    mov cl, BYTE PTR [mouse_shift]
    mov edx, offset flat:origin_x
    shl edx, cl
    add DWORD PTR [mouse_x], edx
    mov edx, offset flat:origin_y
    shl edx, cl
    add DWORD PTR [mouse_y], edx
    pop edx
    pop ecx
    pop eax
    pop edx
    ret

.global table_capture
table_capture:
    push ecx
    push edx
    mov cl, BYTE PTR [mouse_shift]
    mov edx, offset flat:origin_x
    shl edx, cl
    sub DWORD PTR [mouse_x], edx
    mov edx, offset flat:origin_y
    shl edx, cl
    sub DWORD PTR [mouse_y], edx
    pop edx
    pop ecx
    call 0x435580
    push eax
    push ecx
    push edx
    mov cl, BYTE PTR [mouse_shift]
    mov edx, offset flat:origin_x
    shl edx, cl
    add DWORD PTR [mouse_x], edx
    mov edx, offset flat:origin_y
    shl edx, cl
    add DWORD PTR [mouse_y], edx
    pop edx
    pop ecx
    pop eax
    ret

.global table_hit
table_hit:
    pushad
    mov eax, [map_surface]
    push offset flat:height-72
    push offset flat:width-214
    push 0x165
    mov edx, eax
    push 0x251
    mov ebx, 0x191
    mov ecx, 0x120
    call 0x4024e0
    popad
    mov edx, offset flat:primary_surface
    jmp 0x4352b8

.global table_action
table_action:
    pushad
    mov eax, offset flat:primary_surface
    push offset flat:height-76
    push 0x11d
    push 0x1a9
    mov edx, DWORD PTR [map_surface]
    push 0x1c2
    mov ebx, 0x11d
    mov ecx, 0x15e
    call 0x4024e0
    popad
    mov eax, offset flat:cursor_object
    jmp 0x435daa
