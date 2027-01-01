// Run as a native x86 process on Windows. The synthetic pixels need no game files.
using System;
using System.Runtime.InteropServices;

static class RendererTests
{
    const string Library = "Clash4K.dll";
    [DllImport(Library, CallingConvention = CallingConvention.Cdecl)]
    static extern int C4K_Frame_v1(int w, int h, [Out] int[] draws, int capacity);
    [DllImport(Library, CallingConvention = CallingConvention.Cdecl)]
    static extern int C4K_Margins_v1(int w, int h, [In, Out] byte[] image,
        int left, int right, int top, int bottom);
    [DllImport(Library, CallingConvention = CallingConvention.Cdecl)]
    static extern void C4K_Trim_v1(int w, int h, [In, Out] byte[] output,
        [In] byte[] input, [In] byte[] paint, [In] byte[] dim);

    static void Check(bool ok, string description)
    {
        if (!ok) throw new Exception(description);
    }

    static void Screen(int w, int h)
    {
        CanvasTests.Screen(w, h);
        OverlayTests.Minimap(w, h);
        MapTests.Screen(w, h);
        ClipTests.Screen(w, h);
        int[] plan = new int[56 * 7];
        int n = C4K_Frame_v1(w, h, plan, 56);
        Check(n > 0 && n <= 56, "frame count");
        byte[] image = new byte[w * h + 64];
        int[] widths = {314, 326, 315, 325, 0, 324};
        int[] heights = {237, 238, 243, 242, 0, 15};
        for (int i = 0; i < n * 7; i += 7)
        {
            int k = plan[i], x0 = plan[i + 1], y0 = plan[i + 2];
            int l = plan[i + 3], t = plan[i + 4], r = plan[i + 5], b = plan[i + 6];
            Check(l <= r && t <= b && l >= 0 && t >= 0 && r < w && b < h, "screen clip");
            Check(l >= x0 && t >= y0 && r < x0 + widths[k] && b < y0 + heights[k], "sprite clip");
            if (i == (n - 1) * 7)
            {
                Check(k == 5 && l == w / 2 - 165 && t == h - 15 && b == h - 1
                      && r == l + 323, "single footer");
                break;
            }
            Check(k < 4, "base sprite");
            for (int y = t; y <= b; ++y)
                for (int x = l; x <= r; ++x) ++image[y * w + x];
        }

        for (int y = 0; y < h; ++y)
            for (int x = 0; x < w; ++x)
            {
                bool frame = x < 32 || x >= w - 32 || y < 16 || y >= h - 16;
                Check(image[y * w + x] == (frame ? 1 : 0), "border gap or overlap");
                image[y * w + x] = 77;
            }

        Check(C4K_Margins_v1(w, h, image, -1, 0, 0, 0) == 0, "negative margin");
        Check(C4K_Margins_v1(w, h, image, 0, w, 0, 0) == 0, "oversize margin");
        Check(C4K_Margins_v1(w, h, image, 85, 85, 42, 42) == 1, "center map");
        for (int y = 0; y < h; ++y)
            for (int x = 0; x < w; ++x)
            {
                bool frame = x < 32 || x >= w - 32 || y < 16 || y >= h - 16;
                bool terrain = x >= 117 && x < w - 117 && y >= 58 && y < h - 58;
                if (frame || terrain) Check(image[y * w + x] == 77, "margin overrun");
            }
        Check(image[w * 16 + 32] == 1, "outer area not cleared");

        for (int i = 0; i < w * h; ++i) image[i] = 77;
        byte[] src = new byte[w * h], paint = new byte[256], dim = new byte[256];
        paint[0] = 210;
        dim[77] = 4;
        C4K_Trim_v1(w, h, image, src, paint, dim);
        int dx = (w - 640) / 2, dy = (h - 480) / 2;
        Check(image[(dy - 18) * w + dx - 34] == 210, "trim source");
        Check(image[(dy + 497) * w + dx + 353] == 210, "trim corner");
        for (int y = dy; y < dy + 480; ++y)
            for (int x = dx; x < dx + 640; ++x)
                Check(image[y * w + x] == 77, "castle interior changed");
        for (int i = w * h; i < image.Length; ++i) Check(image[i] == 0, "buffer overrun");
        Console.WriteLine("{0}x{1}   {2} sprites   OK", w, h, n);
    }

    static void Main()
    {
        Check(IntPtr.Size == 4, "run the x86 test binary");
        OverlayTests.Minimap(640, 480);
        OverlayTests.Cursor();
        MapTests.RoundTrip();
        PaletteTests.Run();
        int[] draws = new int[56 * 7];
        Check(C4K_Frame_v1(3840, 2160, draws, 55) == 0, "small plan buffer");
        Check(C4K_Frame_v1(799, 600, draws, 56) == 0, "invalid dimensions");
        foreach (string size in new[] { "800x600", "802x602", "1024x768", "1280x720",
            "1280x960", "1366x768", "1600x900", "1920x1080", "2560x1440",
            "3440x1440", "3840x2160" })
        {
            string[] xy = size.Split('x');
            Screen(int.Parse(xy[0]), int.Parse(xy[1]));
        }
    }
}
