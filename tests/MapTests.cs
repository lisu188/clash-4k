// Exercise the real 32-bit cdecl exports. Save slots use a 9x7 stock view.
// Expected values are computed independently of the DLL's Axis helpers.
using System;
using System.Runtime.InteropServices;

static class MapTests
{
    const string Library = "Clash4K.dll";
    const int Load = 0, Save = 1, Center = 2;

    [DllImport(Library, CallingConvention = CallingConvention.Cdecl)]
    static extern long C4K_Camera_v1(int w, int h, int cols, int rows, int action, int x, int y);
    [DllImport(Library, CallingConvention = CallingConvention.Cdecl)]
    static extern int C4K_Project_v1(int pixels, int frame, int tiles, int cell);
    [DllImport(Library, CallingConvention = CallingConvention.Cdecl)]
    static extern int C4K_Mouse_v1(int pixels, int frame, int tiles, int pixel);
    [DllImport(Library, CallingConvention = CallingConvention.Cdecl)]
    static extern int C4K_Edges_v1(int w, int h, int cols, int rows, int sx, int sy,
        [Out] int[] edges);
    [DllImport(Library, CallingConvention = CallingConvention.Cdecl)]
    static extern int C4K_MapHit_v1(int w, int h, int cols, int rows, int sx, int sy,
        int x, int y, [In] ushort[] minimap, int army);

    static void Check(bool ok, string description)
    {
        if (!ok) throw new Exception(description);
    }

    static long Pair(int x, int y) { return ((long)y << 32) | (uint)x; }

    static int Limit(int x, int limit) { return Math.Max(0, Math.Min(x, limit)); }

    static void Camera(int w, int h, int n, int cols, int rows)
    {
        int lastX = Math.Max(0, n - cols), lastY = Math.Max(0, n - rows);
        for (int i = 0; i < n; ++i)
        {
            long center = C4K_Camera_v1(w, h, n, n, Center, i, i);
            Check(center == Pair(Limit(i - cols / 2, lastX), Limit(i - rows / 2, lastY)),
                  "minimap center");
            int x = Math.Min(i, lastX), y = Math.Min(i, lastY);
            long saved = C4K_Camera_v1(w, h, n, n, Save, x, y);
            int focusX = n < cols ? n / 2 : x + cols / 2;
            int focusY = n < rows ? n / 2 : y + rows / 2;
            Check(saved == Pair(Limit(focusX - 4, n - 9), Limit(focusY - 3, n - 7)),
                  "stock camera encoding");
            long loaded = C4K_Camera_v1(w, h, n, n, Load, (int)saved, (int)(saved >> 32));
            Check(loaded == Pair(x, y), "same resolution save/load");
        }
        Check(C4K_Camera_v1(w, h, n, n, Center, n, 0) == -1, "beyond map");
        Check(C4K_Camera_v1(w, h, n, n, Center, 0, -1) == -1, "before map");
        Check(C4K_Camera_v1(w, h, n, n, Load, int.MinValue, int.MaxValue) == Pair(0, lastY),
              "saturating load");
    }

    static void Axis(int pixels, int frame, int tiles)
    {
        int start = Math.Max(frame, pixels / 2 - tiles * 32);
        for (int cell = 0; cell < tiles && cell * 64 < pixels - 2 * frame; ++cell)
        {
            int p = C4K_Project_v1(pixels, frame, tiles, cell);
            Check(p == start + cell * 64, "tile origin");
            int end = Math.Min(pixels - frame - 1, p + 63);
            Check(C4K_Mouse_v1(pixels, frame, tiles, p - frame) == cell * 64, "first pixel");
            Check(C4K_Mouse_v1(pixels, frame, tiles, end - frame) / 64 == cell, "last pixel");
        }
        Check(C4K_Mouse_v1(pixels, frame, tiles, start - 1 - frame) == -1, "before first cell");
    }

    public static void Screen(int w, int h)
    {
        int cols = (w - 64) / 64, rows = (h - 32) / 64;
        int[] edges = new int[4];
        for (int n = 1; n <= 100; ++n)
        {
            Camera(w, h, n, cols, rows);
            Axis(w, 32, n);
            Axis(h, 16, n);
            int left = Math.Max(0, w / 2 - 32 - n * 32), top = Math.Max(0, h / 2 - 16 - n * 32);
            int lastX = Math.Max(0, n - cols), lastY = Math.Max(0, n - rows);
            for (int side = 0; side < 2; ++side)
            {
                int sx = side * lastX, sy = side * lastY;
                int right = w - 64 - left - 64 * (n - sx);
                int bottom = h - 32 - top - 64 * (n - sy);
                int dirty = C4K_Edges_v1(w, h, n, n, sx, sy, edges);
                Check(edges[0] == left && edges[1] == Math.Max(right, 0) && edges[2] == top &&
                      edges[3] == Math.Max(bottom, 0), "small map and clipped strips");
                Check(dirty == (right > 0 || bottom > 0 ? 1 : 0), "margin refresh");
                int x0 = left + 32, x1 = w - 33 - edges[1];
                int y0 = top + 16, y1 = h - 17 - edges[3];
                foreach (int x in new[] {x0 - 1, x0, x1, x1 + 1})
                    foreach (int y in new[] {y0 - 1, y0, y1, y1 + 1})
                    {
                        bool inside = x >= x0 && x <= x1 && y >= y0 && y <= y1;
                        bool dock = x >= w - 224 && y >= h - 80;
                        int hit = C4K_MapHit_v1(w, h, n, n, sx, sy, x, y, null, 0);
                        Check(hit == (inside && !dock ? 1 : 0), "map corner hit");
                    }
            }
        }
        ushort[] map = {(ushort)(w - 132), 16, 100, 100};
        Check(C4K_MapHit_v1(w, h, 100, 100, 0, 0, w - 132, 115, map, 0) == 0, "minimap");
        Check(C4K_MapHit_v1(w, h, 100, 100, 0, 0, w - 133, 115, map, 0) == 1, "left of map");
        Check(C4K_MapHit_v1(w, h, 100, 100, 0, 0, w - 132, 116, map, 0) == 1, "below map");
        ++map[0];
        Check(C4K_MapHit_v1(w, h, 100, 100, 0, 0, 32, 16, map, 0) == 0, "broken minimap");
        Check(C4K_MapHit_v1(w, h, 100, 100, 0, 0, 418, h - 82, null, 1) == 0, "portraits");
        Check(C4K_MapHit_v1(w, h, 100, 100, 0, 0, 419, h - 82, null, 1) == 1, "after portraits");
        Check(C4K_MapHit_v1(w, h, 100, 100, 0, 0, 418, h - 82, null, 0) == 1, "army pick");
        Check(C4K_MapHit_v1(w, h, 100, 100, 101 - cols, 0, 32, 16, null, 0) == 0, "bad scroll");
    }

    public static void RoundTrip()
    {
        foreach (int n in new[] {29, 30, 31})
        {
            long saved = C4K_Camera_v1(3840, 2160, n, n, Save, 0, 0);
            long loaded = C4K_Camera_v1(800, 600, n, n, Load, (int)saved, (int)(saved >> 32));
            Check(loaded == Pair(n / 2 - 5, n / 2 - 4), "center after downsizing");
        }
        Check(C4K_Camera_v1(800, 600, 0, 100, Load, 0, 0) == -1, "empty world");
        Check(C4K_Camera_v1(800, 600, 100, 101, Save, 0, 0) == -1, "oversize world");
        Check(C4K_Camera_v1(800, 600, 100, 100, 3, 0, 0) == -1, "unknown camera operation");
    }
}
