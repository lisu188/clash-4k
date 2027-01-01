// Palette entries keep the game's component order and flag byte. Only
// the first three bytes contribute to color distance.
#ifndef CLASH_PALETTE_H
#define CLASH_PALETTE_H

namespace clash {
namespace {
using Byte = unsigned char;
struct Color { Byte r, g, b, flags; };
struct Palette {
    Color entries[256];
    Byte remap[256];

    bool matches(const Color *target) const {
        for (int i = 0; i < 256; ++i) {
            Color a = entries[i], b = target[i];
            if (a.r != b.r || a.g != b.g || a.b != b.b || a.flags != b.flags)
                return false;
        }
        return true;
    }

    Byte nearest(int r, int g, int b) const {
        int best = 3 * 255 * 255 + 1;
        Byte result = 0;
        for (int i = 0; i < 256; ++i) {
            int dr = entries[i].r - r;
            int dg = entries[i].g - g;
            int db = entries[i].b - b;
            int distance = dr * dr + dg * dg + db * db;
            // Keep the first equal match, including duplicated black entries.
            if (distance < best) {
                best = distance;
                result = Byte(i);
                if (distance == 0) break;
            }
        }
        return result;
    }

    Byte shade(Color c) const {
        return nearest(8 + (4 * c.r + 3 * c.g + c.b) / 16,
                       12 + (2 * c.r + 5 * c.g + c.b) / 16,
                       16 + (2 * c.r + 3 * c.g + 3 * c.b) / 16);
    }
};
struct TrimTables { Byte paint[256], dim[256]; };
static_assert(sizeof(Color) == 4 && sizeof(Palette) == 1280 && sizeof(TrimTables) == 512);
}  // namespace
}  // namespace clash

#endif
