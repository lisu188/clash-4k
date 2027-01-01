// Clash uses whole 64-pixel cells for scrolling, plus a clipped cell for
// painting and picking on the right or bottom. Bounds here are half-open.
#ifndef CLASH_MAP_H
#define CLASH_MAP_H

namespace clash {
namespace {

struct Axis {
    int screen, border, tiles;

    constexpr int span() const { return screen - 2 * border; }
    constexpr int full() const { return span() / 64; }
    constexpr int last() const { return tiles > full() ? tiles - full() : 0; }
    constexpr bool valid() const { return tiles >= 1 && tiles <= 100; }

    constexpr int inset() const {
        return valid() && tiles * 64 < span() ? span() / 2 - tiles * 32 : 0;
    }

    constexpr int trailing(int scroll) const {
        if (inset()) return inset();
        return scroll == tiles - full() ? span() % 64 : 0;
    }

    constexpr bool contains(int pixel, int scroll) const {
        if (!valid() || scroll < 0 || scroll > last()) return false;
        int first = border + inset();
        return pixel >= first && pixel < screen - border &&
               (pixel - first) / 64 + scroll < tiles;
    }

    // Save slots record the top-left tile for the original 9 by 7 view.
    // Preserve its center for larger views, saturating at either boundary.
    constexpr int convert(int value, int source, int target) const {
        // A small map is centered in the viewport. The spare columns and
        // rows are margins, so they cannot move the saved center tile.
        int sourceCenter = (tiles < source ? tiles : source) / 2;
        int targetCenter = (tiles < target ? tiles : target) / 2;
        int shift = sourceCenter - targetCenter;
        int limit = tiles > target ? tiles - target : 0;
        if (value <= -shift) return 0;
        if (value >= 100 || value + shift >= limit) return limit;
        return value + shift;
    }

    constexpr int center(int tile) const {
        int pos = tile - full() / 2;
        return pos < 0 ? 0 : pos > last() ? last() : pos;
    }
};

}  // namespace

enum Camera { Load, Save, Center };
struct Edges { int left, right, top, bottom; };
struct Minimap { unsigned short x, y, width, height; };
static_assert(sizeof(Minimap) == 8 && sizeof(Edges) == 16);

}  // namespace clash

#endif
