// Clash4K display library, 32-bit cdecl. No CRT, DLL entry point or game globals.
// Geometry adapted from the MIT-licensed Clash HD framed renderer by Andrzej Lis.
// The host owns the sprite table, frame buffer and palettes. Every exported
// operation is synchronous. Coordinates in a Draw are inclusive like Clash's.
#include "hd_geometry.h"
#include "map.h"
#include "palette.h"

namespace {
using Pixel = unsigned char;

struct Draw {
    int index, x, y, left, top, right, bottom;
};
static_assert(sizeof(Draw) == 28);

constexpr int min(int a, int b) { return a < b ? a : b; }
constexpr int max(int a, int b) { return a > b ? a : b; }
bool valid(int w, int h) {
    return hd::supported({w, h}, {800, 600}, {3840, 2160}, true);
}

bool valid_axis(int pixels, int border) {
    return border == 32 ? valid(pixels, 600) : border == 16 && valid(800, pixels);
}

struct Rect { int left, top, right, bottom; };
static_assert(sizeof(Rect) == 16);

// Compare half-open byte ranges, including the addition on a 32-bit host.
// Cursor addresses are passed by value. For canvas copies use pointer width.
template<class Address> struct Range {
    Address begin;
    unsigned size;
    bool separate(Range b) const {
        Address end = begin + size, other = b.begin + b.size;
        return begin && b.begin && end > begin && other > b.begin &&
               (begin >= other || end <= b.begin);
    }
};

struct Transfer {
    Rect source;
    int x, y;
};
static_assert(sizeof(Transfer) == 24);

bool intersect(Rect r, Rect bounds, Rect &out) {
    r.left = max(r.left, bounds.left);
    r.top = max(r.top, bounds.top);
    r.right = min(r.right, bounds.right);
    r.bottom = min(r.bottom, bounds.bottom);
    if (r.left > r.right || r.top > r.bottom) return false;
    out = r;
    return true;
}

bool minimap_fits(int w, int h, const clash::Minimap &m) {
    return m.width && m.height && m.x >= 32 && m.y == 16 &&
           m.x + m.width == w - 32 && m.y + m.height <= h - 16;
}

struct Frame {
    Draw *next;

    void piece(int index, int x, int y, int w, int h, int sx, int sy,
               int dx, int dy, int width, int height) {
        const int x0 = max(x, sx), y0 = max(y, sy);
        const int x1 = min(x + w, sx + width), y1 = min(y + h, sy + height);
        if (x1 <= x0 || y1 <= y0) return;
        dx -= sx;
        dy -= sy;
        *next++ = {index, x + dx, y + dy, x0 + dx, y0 + dy, x1 + dx - 1, y1 + dy - 1};
    }

    // The seams of the four original FRAME sprites are deliberately staggered.
    void band(int dx, int dy, int sx, int sy, int w, int h) {
        piece(0,   0,   0, 314, 237, sx, sy, dx, dy, w, h);
        piece(1, 314,   0, 326, 238, sx, sy, dx, dy, w, h);
        piece(2,   0, 237, 315, 243, sx, sy, dx, dy, w, h);
        piece(3, 315, 238, 325, 242, sx, sy, dx, dy, w, h);
    }
};

// Fade the outer 32 pixels of a small map into the unused playfield.
// Use a repeatable pattern so stationary edges don't flicker during scrolling.
void feather(Pixel *line, int length, int step, int outward, int margin) {
    const int depth = min(32, margin);
    if (!depth) return;
    unsigned seed = 0x71c53e29;
    for (int i = 0; i < length; ++i) {
        Pixel *p = line + i * step;
        for (int j = 1; j <= depth; ++j) {
            seed = seed * 1664525u + 1013904223u;
            if ((seed >> 24) * unsigned(depth) < unsigned((depth - j) * 256 + 128))
                p[j * outward] = p[-int((seed >> 13) & 7) * outward];
        }
    }
}

struct Trim {
    int pitch;
    Pixel *out;
    const Pixel *snapshot, *paint, *dim;

    void copy(int x, int y, int w, int h, int sx = -1, int sy = -1) {
        const Pixel *lut = sx < 0 ? dim : paint;
        for (int i = 0; i < h; ++i) {
            Pixel *dst = out + (y + i) * pitch + x;
            const Pixel *src = sx < 0 ? dst : snapshot + (sy + i) * pitch + sx;
            for (int j = 0; j < w; ++j) dst[j] = lut[src[j]];
        }
    }

    void shadow(int x, int y, int w, int h, int radius) {
        copy(x - radius, y - radius, w + 2 * radius, radius);
        copy(x - radius, y + h, w + 2 * radius, radius);
        copy(x - radius, y, radius, h);
        copy(x + w, y, radius, h);
    }
};
}  // namespace

// Return X in EAX and Y in EDX. The host can write the two words to either
// the live camera or an unaligned save record. All ones means leave it alone.
extern "C" unsigned long long C4K_Camera_v1(int w, int h, int cols, int rows,
                                             int action, int x, int y) {
    const clash::Axis a{w, 32, cols}, b{h, 16, rows};
    if (!valid(w, h) || !a.valid() || !b.valid()) return ~0ull;
    if (action == clash::Center) {
        if (unsigned(x) >= unsigned(cols) || unsigned(y) >= unsigned(rows)) return ~0ull;
        x = a.center(x);
        y = b.center(y);
    } else if (action == clash::Load) {
        x = a.convert(x, 9, a.full());
        y = b.convert(y, 7, b.full());
    } else if (action == clash::Save) {
        x = a.convert(x, a.full(), 9);
        y = b.convert(y, b.full(), 7);
    } else {
        return ~0ull;
    }
    return (static_cast<unsigned long long>(y) << 32) | unsigned(x);
}

// Only the projected origin is capped. The drawing code clips the far edge.
// The stock mouse call has already subtracted the 32 or 16 pixel border.
extern "C" int C4K_Project_v1(int pixels, int border, int tiles, int cell) {
    const clash::Axis axis{pixels, border, tiles};
    if (!valid_axis(pixels, border) || unsigned(cell) > 100) return -1;
    return min(pixels - border - 1, border + axis.inset() + cell * 64);
}

extern "C" int C4K_Mouse_v1(int pixels, int border, int tiles, int pixel) {
    const clash::Axis axis{pixels, border, tiles};
    if (!valid_axis(pixels, border)) return pixel;
    return int(unsigned(pixel) - unsigned(axis.inset()));
}

extern "C" int C4K_Edges_v1(int w, int h, int cols, int rows, int sx, int sy,
                             clash::Edges *edges) {
    const clash::Axis a{w, 32, cols}, b{h, 16, rows};
    if (!edges || !valid(w, h) || !a.valid() || !b.valid()) return 0;
    *edges = {a.inset(), a.trailing(sx), b.inset(), b.trailing(sy)};
    return edges->right != 0 || edges->bottom != 0;
}

extern "C" int C4K_MapHit_v1(int w, int h, int cols, int rows, int sx, int sy,
                              int x, int y, const clash::Minimap *map, int army) {
    const clash::Axis a{w, 32, cols}, b{h, 16, rows};
    if (!valid(w, h) || !a.contains(x, sx) || !b.contains(y, sy)) return 0;
    if (x >= w - 224 && y >= h - 80) return 0;
    if (army && x <= 418 && y >= h - 82) return 0;
    if (map) {
        if (!minimap_fits(w, h, *map)) return 0;
        if (x >= map->x && y < map->y + map->height) return 0;
    }
    return 1;
}

// Return 2 for a native 640x480 scratch canvas so the game draws its own
// outline there. Partial visible cells round up to a minimap pixel.
extern "C" int C4K_Minimap_v1(unsigned surface, int cols, int rows, int sx, int sy,
                              int scale, const clash::Minimap *map, Rect *out) {
    const int w = surface & 65535, h = surface >> 16;
    const bool native = w == 640 && h == 480;
    const clash::Axis a{w, 32, cols}, b{h, 16, rows};
    if ((!native && !valid(w, h)) || !map || !out || !a.valid() || !b.valid() ||
        sx < 0 || sx > a.last() || sy < 0 || sy > b.last() ||
        scale != (cols * rows <= 2500 ? 4 : 2) ||
        !minimap_fits(w, h, *map) || map->width != cols * scale + 14 ||
        map->height != rows * scale + 14) return 0;
    if (native) return 2;
    const int x = map->x + 6 + sx * scale, y = map->y + 6 + sy * scale;
    const int dx = (min(a.span(), (cols - sx) * 64) * scale + 63) / 64;
    const int dy = (min(b.span(), (rows - sy) * 64) * scale + 63) / 64;
    *out = {x, y, x + dx + 1, y + dy + 1};
    return 1;
}

// The first 18 cursor descriptors form a table of 40-byte records. The
// native fallback descriptor is separate. Only inspect a recognized record.
// The expected triples are copied from the verified game when linking.
extern "C" int C4K_Cursor_v1(const unsigned *cursor, const unsigned *table,
                             const unsigned *fallback, const unsigned *triples) {
    if (!cursor || !table || !fallback || !triples) return -1;
    unsigned first = 0, last = 0, delay = 0;
    if (cursor != fallback) {
        int i = 0;
        while (i < 18 && cursor != table + 10 * i) ++i;
        if (i == 18) return -1;
        first = triples[i * 3];
        last = triples[i * 3 + 1];
        delay = triples[i * 3 + 2];
    }
    if (cursor[0] != first || cursor[1] != last || cursor[2] != delay ||
        first > last || last >= 1024 || cursor[8] > last - first ||
        cursor[3] < 1 || cursor[3] > 64 || cursor[4] < 1 || cursor[4] > 64) return -1;
    return int(first + cursor[8]);
}

// The cursor may not save its background into any part of either castle
// surface, its own header, the resource table or the selected sprite header.
// Addresses are compared as unsigned Win32 offsets and are never dereferenced.
extern "C" int C4K_CursorAreas_v1(unsigned header, unsigned pixels, unsigned resources,
                                  unsigned sprite, unsigned native, unsigned physical,
                                  unsigned nativePixels, unsigned physicalPixels,
                                  unsigned count) {
    if (!count || count > 3840 * 2160) return 0;
    using Area = Range<unsigned>;
    const Area cursor[] = {{header, 188}, {pixels, 4096}, {resources, 4112}, {sprite, 4}};
    const Area scene[] = {{native, 188}, {physical, 188},
                          {nativePixels, 640 * 480}, {physicalPixels, count}};
    for (Area part : cursor)
        for (Area image : scene)
            if (!part.separate(image)) return 0;
    return cursor[1].separate(cursor[0]) && cursor[1].separate(cursor[2]) &&
           cursor[1].separate(cursor[3]);
}

// Copy native menu or castle pixels at their centered position. Slot updates come
// from the two six-unit rows of the Barracks. The quantity panel has a fixed
// top left and can be partially redrawn. Reject unrecognized transfers before
// touching either buffer so the adapter can use the original draw operation.
extern "C" int C4K_Canvas_v1(int w, int h, Pixel *dst, const Pixel *src,
                             unsigned action, const Transfer *piece) {
    enum { Check, Mirror, Slot, Panel, Title };
    hd::Point origin{};
    if (!valid(w, h) || action > Title || !hd::center({w, h}, {640, 480}, origin)) return 0;
    using Address = decltype(sizeof(0));
    const Range<Address> screen{reinterpret_cast<Address>(dst), unsigned(w * h)};
    const Range<Address> canvas{reinterpret_cast<Address>(src), 640 * 480};
    if (!screen.separate(canvas)) return 0;
    if (action == Check) return 1;

    Rect r{0, 0, 639, 479};
    // The title replaces the previous scene. Castle updates instead keep
    // the shaded map surrounding the canvas. Validate both ranges first.
    if (action == Title) {
        __builtin_memset(dst, 0, screen.size);
        action = Mirror;
    }
    if (action != Mirror) {
        if (!piece) return 0;
        r = piece->source;
        if (piece->x != r.left || piece->y != r.top) return 0;
        if (action == Slot) {
            if (r.left < 126 || r.left > 481 || (r.left - 126) % 71 ||
                (r.top != 75 && r.top != 206) ||
                r.right != r.left + 32 || r.bottom != r.top + 64) return 0;
        } else if (r.left != 220 || r.top != 289 || r.right < 220 || r.right >= 640 ||
                   r.bottom < 289 || r.bottom >= 480) return 0;
    }
    const int width = r.right - r.left + 1;
    for (int y = r.top; y <= r.bottom; ++y) {
        Pixel *row = dst + (origin.y + y) * w + origin.x + r.left;
        const Pixel *from = src + y * 640 + r.left;
        // GCC emits inline string instructions for the native rows. The
        // freestanding build rejects any dependency on a CRT memcpy.
        if (action == Mirror) __builtin_memcpy(row, from, 640);
        else for (int x = 0; x < width; ++x) row[x] = from[x];
    }
    return 1;
}

// The game passes inclusive endpoint coordinates. Keep the four outline
// sides independent so clipping across a boundary never invents a new line.
extern "C" int C4K_Clip_v1(int w, int h, int kind, Rect *parts, int capacity) {
    enum { Line, Fill, Sprite, Outline };
    if (!valid(w, h) || !parts || unsigned(kind) > Outline ||
        capacity < (kind == Outline ? 4 : 1)) return 0;
    const Rect bounds{32, 16, w - 33, h - 17};
    Rect r = parts[0];
    if (kind == Sprite && r.left == -1 && r.top == -1 && r.right == -1 && r.bottom == -1)
        r = bounds;
    if (r.left > r.right || r.top > r.bottom) return 0;
    if (kind == Line && r.left != r.right && r.top != r.bottom) return 0;
    if (kind != Outline) return intersect(r, bounds, parts[0]);

    int mask = 0;
    for (int i = 0; i < 4; ++i) {
        Rect side = r;
        if (i == 0) side.bottom = r.top;
        if (i == 1) side.top = r.bottom;
        if (i == 2) side.right = r.left;
        if (i == 3) side.left = r.right;
        if (intersect(side, bounds, parts[i])) mask |= 1 << i;
    }
    return mask;
}

// Only the low words are coordinates at the original 16-bit copy boundary.
// Empty copies return zero without changing the stack arguments.
extern "C" int C4K_Copy_v1(unsigned source, unsigned target, int x, int y, int *end) {
    if (!end) return 0;
    int w = min(source & 65535, target & 65535);
    int h = min(source >> 16, target >> 16);
    Rect r{x & 65535, y & 65535, end[0] & 65535, end[1] & 65535};
    if (!intersect(r, {0, 0, w - 1, h - 1}, r)) return 0;
    end[0] = r.right;
    end[1] = r.bottom;
    return 1;
}

// At most 2 * (2 corners + 7 repeats * 2 pieces) + 2 * 5 * 2 sides
// and one footer. The caller supplies 56 records on its own stack.
extern "C" int C4K_Frame_v1(int w, int h, Draw *records, int capacity) {
    if (!valid(w, h) || !records || capacity < 56) return 0;
    Frame frame{records};
    for (int side = 0; side < 2; ++side) {
        const int y = side ? h - 16 : 0, sy = side ? 464 : 0;
        frame.band(0, y, 0, sy, 32, 16);
        for (int x = 32; x < w - 32; x += 576)
            frame.band(x, y, 32, sy, min(576, w - 32 - x), 16);
        frame.band(w - 32, y, 608, sy, 32, 16);
        for (int row = 16; row < h - 16; row += 448)
            frame.band(side ? w - 32 : 0, row, side ? 608 : 0, 16, 32, min(448, h - 16 - row));
    }
    const int left = w / 2 - 165;
    *frame.next++ = {5, left, h - 15, left, h - 15, left + 323, h - 1};
    return int(frame.next - records);
}

// Coordinates here exclude the permanent 32/16 pixel frame on each side.
extern "C" int C4K_Margins_v1(int w, int h, Pixel *pixels,
                              int left, int right, int top, int bottom) {
    if (!valid(w, h) || !pixels || unsigned(left) > unsigned(w / 2)
        || unsigned(right) > unsigned(w / 2) || unsigned(top) > unsigned(h / 2)
        || unsigned(bottom) > unsigned(h / 2)) return 0;
    const int width = w - 64, height = h - 32;
    const int rows = height - top - bottom;
    if (rows < 64 || width - left - right < 64) return 0;
    Pixel *area = pixels + 16 * w + 32;
    for (int i = 0; i < height; ++i) {
        Pixel *row = area + i * w;
        if (i < top || i >= height - bottom) {
            for (int x = 0; x < width; ++x) row[x] = 1;
        } else {
            for (int x = 0; x < left; ++x) row[x] = 1;
            for (int x = width - right; x < width; ++x) row[x] = 1;
        }
    }
    Pixel *start = area + top * w;
    feather(start + left, rows, w, -1, left);
    feather(start + width - right - 1, rows, w, 1, right);
    feather(start, width, 1, -w, top);
    feather(start + (rows - 1) * w, width, 1, w, bottom);
    return 1;
}

// A snapshot owns its source palette. The adapter clears ready after every
// capture, so the target palette is the only changing key during a fade.
// Return 1 when the shaded frame was reused, 2 after a fresh translation.
extern "C" int C4K_Shade_v1(int w, int h, Pixel *image, const Pixel *snapshot,
                            const clash::Color *source, const clash::Color *target,
                            clash::Palette *cache, clash::TrimTables *trim, int ready) {
    if (!valid(w, h) || !image || !snapshot || image == snapshot ||
        !source || !target || !cache) return 0;
    if (ready == 1 && cache->matches(target)) return 1;
    for (int i = 0; i < 256; ++i) cache->entries[i] = target[i];
    for (int i = 0; i < 256; ++i) {
        clash::Color c = source[i];
        cache->remap[i] = cache->shade(c);
        if (trim) {
            trim->paint[i] = cache->nearest(c.r, c.g, c.b);
            c = target[i];
            trim->dim[i] = cache->nearest(c.r * 3 / 4, c.g * 3 / 4, c.b * 3 / 4);
        }
    }
    for (int i = 0; i < w * h; ++i) image[i] = cache->remap[snapshot[i]];
    return 2;
}

// Surround a 640x480 castle with strips sampled from the player's own map.
// Keep the original backing image and the pixels inside the canvas intact.
extern "C" void C4K_Trim_v1(int w, int h, Pixel *image, const Pixel *source,
                            const Pixel *paint, const Pixel *dim) {
    if (!valid(w, h) || !image || !source || !paint || !dim || image == source) return;
    Trim trim{w, image, source, paint, dim};
    hd::Point origin{};
    if (!hd::center({w, h}, {640, 480}, origin)) return;
    const int x = origin.x, y = origin.y;
    const int left = x - 34, top = y - 18;
    trim.shadow(left, top, 708, 516, 6);
    trim.shadow(left, top, 708, 516, 3);
    trim.shadow(left, top, 708, 516, 1);
    trim.shadow(x, y, 640, 480, 2);
    trim.shadow(x, y, 640, 480, 2);
    trim.shadow(x, y, 640, 480, 1);
    for (int side = 0; side < 2; ++side) {
        const int sy = side ? h - 16 : 0, dy = side ? top + 500 : top;
        if (side && x + 155 < 608) {
            // The caption would otherwise get copied into the bottom trim.
            trim.copy(left, dy, 224, 16, 0, sy);
            for (int i = 224; i < 676; i += 57)
                trim.copy(left + i, dy, min(57, 676 - i), 16, 167, sy);
        } else {
            trim.copy(left, dy, 351, 16, 0, sy);
            trim.copy(left + 351, dy, 325, 16, 283, sy);
        }
        trim.copy(left + 676, dy, 32, 16, w - 32, sy);
        const int sx = side ? w - 32 : 0, dx = side ? left + 676 : left;
        trim.copy(dx, top + 16, 32, 139, sx, 16);
        trim.copy(dx, top + 155, 32, 345, sx, 119);
    }
}
