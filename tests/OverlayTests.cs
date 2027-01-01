// Match the small and large minimap scales, the native canvas fallback,
// cursor animation boundaries and the four disjoint castle buffers.
using System;
using System.Runtime.InteropServices;

static class OverlayTests
{
    const string Library = "Clash4K.dll";
    [DllImport(Library, CallingConvention = CallingConvention.Cdecl)]
    static extern int C4K_Minimap_v1(int surface, int cols, int rows, int sx, int sy,
        int scale, [In] ushort[] map, [In, Out] int[] rect);
    [DllImport(Library, CallingConvention = CallingConvention.Cdecl)]
    static extern int C4K_Cursor_v1(IntPtr cursor, IntPtr table, IntPtr fallback,
        [In] int[] expected);
    [DllImport(Library, CallingConvention = CallingConvention.Cdecl)]
    static extern int C4K_CursorAreas_v1(uint header, uint pixels, uint resources, uint sprite,
        uint native, uint physical, uint small, uint large, uint count);

    static void Check(bool ok, string description)
    {
        if (!ok) throw new Exception(description);
    }

    public static void Minimap(int w, int h)
    {
        int surface = w | (h << 16);
        int[] box = new int[4];
        bool native = w == 640 && h == 480;
        for (int cols = 1; cols <= 100; ++cols)
        {
            foreach (int rows in new[] {1, 25, 50, 51, 100})
            {
                int scale = cols * rows <= 2500 ? 4 : 2;
                int width = cols * scale + 14, height = rows * scale + 14;
                ushort[] map = {(ushort)(w - 32 - width), 16, (ushort)width, (ushort)height};
                int maxX = Math.Max(0, cols - (w - 64) / 64);
                int maxY = Math.Max(0, rows - (h - 32) / 64);
                foreach (int x in new[] {0, maxX})
                    foreach (int y in new[] {0, maxY})
                    {
                        box[0] = -1;
                        int mode = C4K_Minimap_v1(surface, cols, rows, x, y, scale, map, box);
                        if (native)
                        {
                            Check(mode == 2 && box[0] == -1, "native minimap fallback");
                            continue;
                        }
                        int left = w - 32 - width + 6 + x * scale;
                        int top = 22 + y * scale;
                        int spanX = (int)Math.Ceiling(Math.Min(cols - x, (w - 64) / 64.0) * scale);
                        int spanY = (int)Math.Ceiling(Math.Min(rows - y, (h - 32) / 64.0) * scale);
                        Check(mode == 1 && box[0] == left && box[1] == top &&
                              box[2] == left + spanX + 1 && box[3] == top + spanY + 1,
                              "projected minimap edge");
                    }
                Check(C4K_Minimap_v1(surface, cols, rows, maxX + 1, 0, scale, map, box) == 0,
                      "bad minimap scroll");
                Check(C4K_Minimap_v1(surface, cols, rows, 0, 0, 6 - scale, map, box) == 0,
                      "wrong minimap scale");
                --map[0];
                Check(C4K_Minimap_v1(surface, cols, rows, 0, 0, scale, map, box) == 0,
                      "misplaced minimap");
            }
        }
    }

    public static void Cursor()
    {
        int[] bank = new int[190], expected = new int[54];
        for (int i = 0; i < 19; ++i)
        {
            bank[i * 10 + 3] = 64;
            bank[i * 10 + 4] = 64;
            if (i == 18) continue;
            bank[i * 10] = expected[3 * i] = 8 * i;
            bank[i * 10 + 1] = expected[3 * i + 1] = 8 * i + 7;
            bank[i * 10 + 2] = expected[3 * i + 2] = 10;
            bank[i * 10 + 8] = 7;
        }
        GCHandle handle = GCHandle.Alloc(bank, GCHandleType.Pinned);
        try
        {
            IntPtr first = handle.AddrOfPinnedObject(), fallback = first + 18 * 40;
            for (int i = 0; i < 18; ++i)
            {
                IntPtr p = first + 40 * i;
                Check(C4K_Cursor_v1(p, first, fallback, expected) == 8 * i + 7, "last frame");
                Check(C4K_Cursor_v1(p + 1, first, fallback, expected) == -1, "unaligned cursor");
            }
            Check(C4K_Cursor_v1(fallback, first, fallback, expected) == 0, "native cursor");
            foreach (int k in new[] {0, 1, 2, 3, 4, 8})
            {
                ++bank[k];
                Check(C4K_Cursor_v1(first, first, fallback, expected) == -1, "changed descriptor");
                --bank[k];
            }
        }
        finally { handle.Free(); }
        uint[] part = {0x10000, 0x20000, 0x30000, 0x40000};
        uint[] size = {188, 4096, 4112, 4};
        uint[] scene = {0x50000, 0x60000, 0x80000, 0x100000};
        uint[] length = {188, 188, 640 * 480, 3840 * 2160};
        for (int i = 0; i < 4; ++i)
            for (int j = 0; j < 4; ++j)
            {
                uint old = part[i];
                foreach (uint delta in new uint[] {0, 1})
                {
                    part[i] = scene[j] - size[i] + delta;
                    Check(Areas(part, scene) == 1 - delta, "start overlap");
                    part[i] = scene[j] + length[j] - delta;
                    Check(Areas(part, scene) == 1 - delta, "end overlap");
                }
                part[i] = old;
            }
        part[1] = part[2];
        Check(Areas(part, scene) == 0, "cursor pixels over sprite set");
        part[1] = 0xFFFFFFFE;
        Check(Areas(part, scene) == 0, "wraparound");
    }

    static int Areas(uint[] p, uint[] s)
    {
        return C4K_CursorAreas_v1(p[0], p[1], p[2], p[3], s[0], s[1], s[2], s[3], 3840 * 2160);
    }
}
