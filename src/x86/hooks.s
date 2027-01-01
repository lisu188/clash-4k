# x86 display adapters for the English GOG edition of Clash.
# Adapted from the MIT-licensed Clash HD display modules by Andrzej Lis.
# GNU as --32. Absolute game pointers use symbols from symbols.s. Calls
# with numeric destinations use rel32 and stay inside the host image.

.intel_syntax noprefix
.code32
.text
.include "symbols.s"
.include "display.s"
.include "clipping.s"
.include "tiles.s"
.include "frame.s"
.include "redraw.s"
.include "edges.s"
.include "input.s"
.include "minimap.s"
.include "army.s"
.include "camera.s"
.include "dialogs.s"
.include "castle.s"
.include "rooms.s"
.include "palette.s"
