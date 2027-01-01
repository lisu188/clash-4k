// Rectangles have inclusive endpoints. Mode 3 returns one bit per side,
// in top, bottom, left, right order. No line appears at an artificial edge.
using System;
using System.Runtime.InteropServices;

static class ClipTests
{
    const string Library = "Clash4K.dll";
    const int Line = 0, Fill = 1, Sprite = 2, Outline = 3;

    [DllImport(Library, CallingConvention = CallingConvention.Cdecl)]
    static extern int C4K_Clip_v1(int w, int h, int kind, [In, Out] int[] rect, int capacity);
    [DllImport(Library, CallingConvention = CallingConvention.Cdecl)]
    static extern int C4K_Copy_v1(int source, int target, int x, int y, [In, Out] int[] end);

    static void Check(bool ok, string description)
    {
        if (!ok) throw new Exception(description);
    }

    static void Rectangle(int w, int h, int kind, int l, int t, int r, int b)
    {
        int[] rect = new int[17];
        rect[0] = l; rect[1] = t; rect[2] = r; rect[3] = b;
        rect[16] = -128;
        int seen = C4K_Clip_v1(w, h, kind, rect, 4);
        Check(rect[16] == -128, "past shape capacity");
        if (kind == Sprite && l == -1 && t == -1 && r == -1 && b == -1)
        {
            l = t = 0; r = w - 1; b = h - 1;
        }
        bool reject = l > r || t > b || (kind == Line && l != r && t != b);
        int expected = 0;
        for (int i = 0; !reject && i < (kind == Outline ? 4 : 1); ++i)
        {
            int left = l, top = t, right = r, bottom = b;
            if (kind == Outline)
            {
                if (i == 0) bottom = top;
                if (i == 1) top = bottom;
                if (i == 2) right = left;
                if (i == 3) left = right;
            }
            if (right < 32 || left >= w - 32 || bottom < 16 || top >= h - 16) continue;
            expected |= 1 << i;
            Check(rect[i * 4] == Math.Max(32, left) && rect[i * 4 + 1] == Math.Max(16, top) &&
                  rect[i * 4 + 2] == Math.Min(w - 33, right) &&
                  rect[i * 4 + 3] == Math.Min(h - 17, bottom), "clipped area");
        }
        Check(seen == expected, "clip mask");
    }

    public static void Screen(int w, int h)
    {
        int[] rect = {0, 0, w, h};
        Check(C4K_Clip_v1(w, h, Outline, rect, 1) == 0 && rect[0] == 0, "short outline");
        Check(C4K_Clip_v1(w, h, 4, rect, 1) == 0, "invalid primitive");
        Check(C4K_Clip_v1(w, h, Fill, null, 1) == 0, "null rectangle");
        Rectangle(w, h, Sprite, -1, -1, -1, -1);
        Rectangle(w, h, Sprite, -1, -1, w - 30, -1);
        Rectangle(w, h, Fill, int.MinValue, int.MinValue, int.MaxValue, int.MaxValue);
        Rectangle(w, h, Outline, 0, 0, w - 1, h - 1);
        foreach (int x in new[] {-1, 31, 32, 33, w - 34, w - 33, w - 32, w})
            foreach (int y in new[] {-1, 15, 16, 17, h - 18, h - 17, h - 16, h})
            {
                Rectangle(w, h, Line, x, -1, x, h);
                Rectangle(w, h, Line, -1, y, w, y);
                Rectangle(w, h, Line, x, y, x + 1, y + 1);
                Rectangle(w, h, Fill, x, y, x, y);
                Rectangle(w, h, Sprite, x, y, x + 63, y + 63);
                Rectangle(w, h, Outline, x - 63, y - 63, x, y);
                Rectangle(w, h, Outline, x + 1, y, x, y + 1);
            }

        int surface = (h << 16) | w, smaller = ((h - 8) << 16) | (w - 4);
        int[] end = {-1, -1, 475};
        Check(C4K_Copy_v1(surface, smaller, w - 5, h - 9, end) == 1 &&
              end[0] == w - 5 && end[1] == h - 9 && end[2] == 475, "one pixel copy");
        end[0] = w; end[1] = h;
        Check(C4K_Copy_v1(smaller, surface, 1, h - 8, end) == 0 &&
              end[0] == w && end[1] == h, "empty copy");
        Check(C4K_Copy_v1(smaller, surface, 0, 0, end) == 1 &&
              end[0] == w - 5 && end[1] == h - 9, "source cap");
        Check(C4K_Copy_v1(surface, surface, 65536 + w - 2, 0, end) == 0, "inverted copy");
        Check(C4K_Copy_v1(0, surface, 0, 0, end) == 0, "empty source");
    }
}
