"""Version-specific display, map and UI edits for the English GOG release.

Addresses identify fields in the verified PE image, never file offsets. Move
the game's own descriptor coordinates along with their corresponding hits.
"""

import struct

from .link import Renderer
from .pe import Image


def translate(image, delta, *sites, size=4):
    mask = (1 << (size * 8)) - 1
    for va in sites:
        original = int.from_bytes(image.read(va, size), "little")
        image.edit(va, ((original + delta) & mask).to_bytes(size, "little"))


def geometry(image, layout):
    w = layout.width
    x, y = layout.offset
    columns, rows = layout.tiles

    # Window creation, default surface, client area and mouse clipping.
    translate(image, 2 * x, 0x401A62, 0x404669, 0x40AFC4, 0x460426, 0x46053B, 0x461AB2)
    translate(image, 2 * y, 0x401A4D, 0x404664, 0x40AFBF, 0x46042D, 0x46052D, 0x461AAD)

    # DirectDraw's video player takes an exclusive RECT. Only translate its
    # full-screen path. In-game framed clips use separate local coordinates.
    for index, (old, delta) in enumerate(((0, x), (0, y), (640, x), (480, y))):
        image.constant(0x519A00 + index * 4, old, old + delta)

    # Native whole-tile loops. The two remaining bands are drawn by the
    # clipping adapters, including a partial bottom-right corner only once.
    translate(image, columns - 9, 0x40734B, 0x40743A, 0x407507, 0x4075CF, 0x4076C1, 0x4077EF,
              0x407C80, 0x407DD5, 0x40FB4E, 0x40FF5B, 0x418770, 0x418AA6, 0x418C09, 0x418C67,
              0x418D12, 0x40DCB2, size=1)
    translate(image, rows - 7, 0x4072F7, 0x407414, 0x4074E1, 0x4075A9, 0x407693, 0x40779F,
              0x407CB4, 0x407E68, 0x40FB66, 0x40FF9E, 0x418781, 0x418AB3, 0x418ACC, 0x418AEC,
              0x418C16, 0x418C80, 0x418D2A, 0x40DCDC, 0x40DD26, size=1)
    translate(image, 9 - columns, 0x407C87, 0x40FB9D, 0x418CC2, 0x418D63, size=1)
    translate(image, 7 - rows, 0x407CBB, 0x40FB6D, 0x418C87, 0x418D31, size=1)
    translate(image, columns - 6, 0x4189FF, 0x418ADB, size=1)
    image.constant(0x40FB01, 4, columns // 2, "B")
    image.constant(0x40FB18, 3, rows // 2, "B")
    for va in (0x4188DE, 0x41896C, 0x418982, 0x418A68):
        image.constant(va, 607, 31 + columns * 64)
    for va in (0x418999, 0x418A5E):
        image.constant(va, 463, 15 + rows * 64)

    # Anchor the minimap inside the frame. The y comparator has an inclusive
    # edge, unlike the visibility check used at the top of the backing image.
    image.constant(0x40D391, 608, w - 32)
    image.constant(0x40D5A5, 0x8F, 0x83, "B")
    image.constant(0x40D5D2, 0x7E, 0x7C, "B")
    for va in (0x4080AA, 0x40855D):
        image.edit(va, b"\x90" * 6)  # replaced by the two pixel-aware gates

    # Hover caption, AP meter and end-turn dock.
    translate(image, x, 0x406A20, 0x406A2D, 0x406B82, 0x40ACFE, 0x40ADA4, 0x40ADA9,
              0x40B7A0, 0x40B7A5, 0x41B1B8, 0x41B1C2, 0x41BC27, 0x41BC31)
    translate(image, y, 0x40ACEC)
    translate(image, 2 * y, 0x406A37, 0x406A46, 0x406B7D, 0x40AD98, 0x40B794,
              0x41B1B3, 0x41BC22)
    translate(image, x + 4, 0x40EB49, 0x40EB74, 0x40ECD7)
    translate(image, x + 4, 0x512348, 0x51234C, 0x512354, 0x512358, size=2)

    # Pointer help must stay within the physical surface.
    translate(image, 2 * x, 0x419868, 0x41987B, 0x420317, 0x44E48F, 0x44E49A, 0x44E49F)
    translate(image, 2 * y, 0x41988D, 0x41989E, 0x42033E, 0x44E4B3, 0x44E4C4)
    translate(image, -2 * x, 0x419874)
    translate(image, -2 * y, 0x419899, 0x44E4BF)
    image.edit(0x423847, b"\x90" * 10)  # let inspection finish before repainting


def controls(image, layout):
    x, y = layout.offset

    def descriptors(base, count, dx=x, dy=y, stride=53):
        for i in range(count):
            va = base + i * stride
            translate(image, dx, va)
            translate(image, dy, va + 4)

    for base in (0x511BC0, 0x511D40, 0x51438C, 0x5146C0):
        descriptors(base, 6, 2 * x, 2 * y)

    # Main, new/load, multiplayer, court, room and system menu buttons.
    for base, count in ((0x514FC0, 5), (0x517E00, 2), (0x5181C0, 6), (0x518338, 2),
                        (0x5184F0, 4), (0x518690, 6), (0x518808, 2), (0x518DC8, 10)):
        descriptors(base, count)
    descriptors(0x515A90, 4, stride=128)
    descriptors(0x519410, 6, dy=y + 7)
    for base in (0x518600, 0x518624, 0x518648, 0x519380, 0x5193A4, 0x5193C8):
        translate(image, x, base, base + 4)
        translate(image, y + (7 if base >= 0x519380 else 0), base + 8)

    # Right-click regions store four packed words per rectangle.
    for base, count in ((0x513D08, 6), (0x514A88, 8), (0x515100, 1)):
        for i in range(count):
            va = base + 20 * i
            translate(image, x, va, va + 4, size=2)
            translate(image, y, va + 2, va + 6, size=2)

    # Court, barracks and settings. Disabled commands have to stay offscreen.
    translate(image, x, 0x518DBC, 0x518DBE, 0x518DC0, size=2)
    translate(image, x, 0x433CF6, 0x433D12, 0x433D2E, 0x44FDF8, 0x44FFE2, 0x450049,
              0x4500C3, 0x45013B, 0x450594, 0x4514DA)
    translate(image, y, 0x44FCF8, 0x44FD3C, 0x44FD6A, 0x44FDF3, 0x44FFDD, 0x45003C,
              0x4500C8, 0x450136, 0x450587)
    translate(image, y + 7, 0x4514DF)
    for va in (0x433FA8, 0x433FB2, 0x433FBC):
        image.constant(va, 1000, layout.width + x)
    image.constant(0x432BB0, 63, 64)
    image.constant(0x43386A, 33, 32, "B")

    # Save, load and scenario lists. Treat rows above the first as outside.
    translate(image, x, 0x44485D, 0x444862, 0x444E83, 0x444F7F, 0x444F8A,
              0x448A7E, 0x448A89, 0x44A1E1, 0x44A1E6)
    translate(image, y, 0x444857, 0x444E76, 0x444F9E, 0x448A99, 0x44A1DB)
    for va in (0x444FA9, 0x448AA4):
        image.edit(va, bytes.fromhex("31 d2 f7 f1 90"))  # xor edx,edx / div ecx / nop
    translate(image, 2 * x, 0x4455DC, 0x445725, 0x4469F7, 0x446D66, 0x446FFE, 0x4473E3)
    translate(image, 2 * y, 0x4455B8, 0x445701, 0x446D8A)


def adapters(image, renderer):
    def call(symbol, *sites, size=5):
        for va in sites:
            image.branch(va, renderer.address(symbol), size, call=True)

    def jump(symbol, va, size=5):
        image.branch(va, renderer.address(symbol), size)

    # Map dispatch and drawing primitives.
    jump("redraw_hook_full_converge", 0x4187A0, 7)
    jump("redraw_hook_full_present", 0x4187B7)
    jump("redraw_hook_incremental", 0x418A90, 8)
    jump("redraw_hook_framed_full_entry", 0x418700, 9)
    jump("redraw_hook_framed_frame_gate", 0x4187AF, 8)
    jump("redraw_hook_initial_paint", 0x40B884, 6)
    jump("present_native_frame_entry", 0x406740)
    jump("minimap_native_outline_hook", 0x40D633)
    jump("primary_full_blit", 0x401E30)
    jump("map_init", 0x40B76A)
    call("title_surface", 0x447A74)
    jump("limit_x", 0x40D560, 8)
    jump("cursor_extent", 0x460E11, 38)
    call("limit_y", 0x40D59F)
    call("hit_minimap_gate", 0x4084A9, 0x407F3C)
    call("hit_click_gate", 0x408039)
    call("bounds_single", 0x419D63, size=6)
    call("bounds_list", 0x419D8C, size=6)
    call("bounded_copy", 0x4188EB, 0x418914, 0x418952, 0x41898D, 0x418A73)
    call("mouse_world_x", 0x407F5D, 0x408057, 0x4084E0, 0x4239AF, 0x4256EC, 0x42A398, 0x42A43B)
    call("mouse_world_y", 0x407F83, 0x40807D, 0x4084FE, 0x4239D5, 0x425712, 0x42A3CE, 0x42A461)
    call("animation_columns", 0x407021)
    call("animation_rows", 0x406FE7)
    call("load_camera", 0x40B764, 0x40ABEB, size=6)
    call("save_camera", 0x40AAB0, size=6)
    call("serialize_camera", 0x444428, size=7)
    jump("minimap_center", 0x40DC94, 6)
    call("restore_filter", 0x40DE12, 0x40DE52, 0x40DE92, 0x40DEC1)
    call("open_commands", 0x40A112)
    call("close_commands", 0x40A202)
    call("reset_caption", 0x40B7AE)
    call("repaint_map", 0x40ADB2)

    # Army and tactical interactions.
    jump("squads_portrait_hit", 0x423875, 6)
    call("squads_guarded_map_click", 0x423984)
    call("portraits_native_lower_row", 0x418784, size=6)
    jump("select_portrait", 0x42355A)
    call("preview_army", 0x4237D9)
    call("battle_present", 0x42F2F5)
    call("battle_cursor", 0x42E4ED)
    jump("battle_poll", 0x42E501)

    # Castle and room ownership. Calls and callback descriptors target the
    # read-only code section, leaving the original writable game data intact.
    jump("castle_root_entry", 0x422180)
    jump("castle_overview_draw", 0x422020)
    call("castle_leave_before_map", 0x4224B2)
    jump("restore_frame", 0x4224B7, 7)
    call("castle_overview_wrapper", 0x42232E, 0x422674)
    call("castle_action_wrapper", 0x435DDE)
    image.edit(0x435DAB, struct.pack("<I", renderer.address("castle_action_wrapper")), pointers=(0,))
    call("save_caption", 0x422902)
    jump("castle_hit", 0x422520, 36)
    call("leave_keep", 0x4411F4)
    jump("castle_animation", 0x421740, 6)
    call("castle_back", 0x422516)
    call("barracks_button", 0x4339B1, 0x433E27)
    call("resume_recruit", 0x433A1F)
    call("grid_left", 0x433830)
    call("grid_top", 0x43383D)
    call("recruit_cursor", 0x432BE7)
    call("slots_slot_blit", 0x432C0B)
    jump("primary_placeholder", 0x432F94, 10)
    call("primary_cursor_rect", 0x432F5C, 0x4331D5)
    call("primary_panel_copy", 0x433273)
    call("numbers_quantity", 0x432C66)
    jump("table_open", 0x435DF5)
    jump("table_dispatch", 0x435B90, 6)
    jump("table_back", 0x435BB3)
    call("table_capture", 0x435A17)
    jump("table_hit", 0x4352B3)
    jump("table_action", 0x435DA5)
    call("court_text", 0x44FE5C, 0x44FFFF, 0x450075, 0x4500E8, 0x45015B, 0x4505C0)
    call("court_bar", 0x45037C, 0x4503C3, 0x45040D)
    call("workshop_back", 0x43D9F8, 0x43DBF8, 0x43DDF8, 0x43DFF8)
    call("workshop_poll", 0x43DA65, 0x43DC65, 0x43DE65, 0x43E065)
    jump("shade_fade", 0x405020, 7)
    call("shade_menu", 0x40EC33)
    call("resume_map", 0x40EC5C)

    # Scenario, system and context menus, with unsigned post-translation hits.
    call("confirm_anchor", 0x446A53)
    call("new_queen_anchor", 0x447054)
    call("queen_message_anchor", 0x44741F)
    call("unit_detail", 0x408D40, 0x42391E, 0x441066, 0x44133E, 0x42CC12, 0x42CDBB)
    call("wall_detail", 0x42CD1F)
    call("popup_anchor", 0x41FE39, size=8)
    call("list_outline", 0x44A19B, 0x444807)
    call("list_blit", 0x44A1BA, 0x444826)
    call("menu_restore", 0x40E948, 0x40E3FE, 0x40EBD8)
    call("menu_highlight", 0x40E725, 0x40E7EA)
    call("menu_present", 0x40E288, 0x40E434, 0x40EA53)
    call("menu_hover", 0x40E8D6, 0x40EA91, size=6)
    image.constant(0x40E8DC, 0x7F, 0x77, "B")
    image.constant(0x40EA98, 0x8F, 0x87, "B")
    call("menu_row", 0x40DEF4)
    jump("save_return", 0x409CEA, 15)
    jump("load_return", 0x409D1C, 15)


def private_files(image):
    """Use one separate set of saves and preferences across all display sizes."""
    for va, old, new in (
        (0x4F9497, b"save\\%d.dat", b"sv4k\\%d.dat"),
        (0x4F94A3, b"save\\%d.fac", b"sv4k\\%d.fac"),
        (0x519948, b"default.rec", b"clash4k.rec"),
        (0x4ECD93, b"cache\\%02x%02x%04x.s32", b"c4gfx\\%02x%02x%04x.s32"),
        (0x500F7B, b"cache\\m%02x%04x.s32", b"c4gfx\\m%02x%04x.s32"),
        (0x4FAB5E, b"options.cfg", b"clash4k.cfg"),
        (0x4FAB6D, b"options.cfg", b"clash4k.cfg"),
        (0x4EDCC1, b"clash.log", b"clsh4.log"),
        (0x4EDCD8, b"clash.log", b"clsh4.log"),
        (0x4EDCCB, b"battle.log", b"bttl4k.log"),
        (0x4EDCE4, b"battle.log", b"bttl4k.log"),
    ):
        image.edit(va, new + b"\0", old + b"\0")


def build(original, layout, hooks, *, standalone=False):
    image = Image(original)
    renderer = Renderer(image, layout, hooks, standalone=standalone)
    geometry(image, layout)
    controls(image, layout)
    adapters(image, renderer)
    private_files(image)
    return renderer.finish()
