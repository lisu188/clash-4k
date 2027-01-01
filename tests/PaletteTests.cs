// Compare every lookup table with a scalar reference on actual Windows x86.
using System;
using System.Runtime.InteropServices;

static class PaletteTests
{
    const string Library = "Clash4K.dll";
    [DllImport(Library, CallingConvention = CallingConvention.Cdecl)]
    static extern int C4K_Shade_v1(int w, int h, [In, Out] byte[] image, [In] byte[] snapshot,
        [In] byte[] source, [In] byte[] target, [In, Out] byte[] cache, [In, Out] byte[] trim,
        int ready);

    static void Check(bool ok, string description)
    {
        if (!ok) throw new Exception(description);
    }

    static int Match(byte[] palette, int r, int g, int b)
    {
        int result = -1;
        double best = double.MaxValue;
        for (int i = 0; i < 256; ++i)
        {
            double d = Math.Pow(r - palette[4 * i], 2) + Math.Pow(g - palette[4 * i + 1], 2)
                       + Math.Pow(b - palette[4 * i + 2], 2);
            if (d >= best) continue;
            best = d;
            result = i;
        }
        return result;
    }

    static void Reference(byte[] source, byte[] target, byte[] cache, byte[] trim)
    {
        for (int i = 0; i < 256; ++i)
        {
            int k = i * 4, r = source[k], g = source[k + 1], b = source[k + 2];
            int shade = Match(target, 8 + ((4*r + 3*g + b) >> 4), 12 + ((2*r + 5*g + b) >> 4),
                              16 + ((2*r + 3*g + 3*b) >> 4));
            Check(cache[1024 + i] == shade, "shade channel order or rounding");
            Check(trim[i] == Match(target, r, g, b), "paint lookup");
            Check(trim[256 + i] == Match(target, 3 * target[k] >> 2, 3 * target[k+1] >> 2,
                                       3 * target[k+2] >> 2), "dim lookup");
        }
        for (int i = 0; i < 1024; ++i) Check(cache[i] == target[i], "cached palette");
    }

    public static void Run()
    {
        const int W = 800, H = 600;
        byte[] source = new byte[1024], target = new byte[1024];
        byte[] cache = new byte[1281], trim = new byte[513];
        byte[] photo = new byte[W * H], image = new byte[W * H + 1];
        Random rng = new Random(641);
        rng.NextBytes(source);
        rng.NextBytes(target);
        for (int i = 0; i < photo.Length; ++i) photo[i] = (byte)i;
        for (int i = 0; i < 3; ++i)
        {
            source[i] = target[i] = target[i + 4] = 0;
            source[1020+i] = target[1020+i] = 255;
        }
        Check(C4K_Shade_v1(W, H, image, photo, source, target, cache, trim, 0) == 2, "fresh frame");
        Check(trim[0] == 0 && trim[255] == 255, "first tie and last index");
        Reference(source, target, cache, trim);
        for (int i = 0; i < photo.Length; ++i)
            Check(photo[i] == (byte)i && image[i] == cache[1024 + (byte)i], "pixel translation");
        image[1] = 213;
        Check(C4K_Shade_v1(W, H, image, photo, source, target, cache, trim, 1) == 1 &&
              image[1] == 213, "preserve trim on reuse");
        target[2] = 254;
        Check(C4K_Shade_v1(W, H, image, photo, source, target, cache, trim, 1) == 2,
              "refresh changed color");
        Reference(source, target, cache, trim);
        Check(trim[0] == 1, "refresh nearest index");
        target[1023] ^= 128;
        Check(C4K_Shade_v1(W, H, image, photo, source, target, cache, null, 1) == 2,
              "refresh flags without trim");
        Check(C4K_Shade_v1(W, H, image, photo, source, target, cache, null, 0) == 2,
              "new snapshot with same palette");
        Check(C4K_Shade_v1(W, H, image, photo, null, target, cache, null, 1) == 0, "null palette");
        Check(cache[1280] == 0 && trim[512] == 0 && image[W * H] == 0, "palette overrun");
        Console.WriteLine("256-entry shade, paint, dim and reuse   OK");
    }
}
