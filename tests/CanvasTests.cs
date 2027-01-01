// Compare centered title and castle pixels and a sequence of Barracks blits.
// A caller can use Check without writing and fall back after a rejected blit.
using System;
using System.Runtime.InteropServices;

static class CanvasTests
{
    const int Check = 0, Mirror = 1, Slot = 2, Panel = 3, Title = 4;
    const int Guard = 37, Native = 640 * 480;
    [DllImport("Clash4K.dll", CallingConvention = CallingConvention.Cdecl)]
    static extern int C4K_Canvas_v1(int w, int h, IntPtr dst, IntPtr src,
        int action, [In] int[] transfer);

    static void Expect(bool value, string what)
    {
        if (!value) throw new Exception("Castle canvas " + what);
    }

    static void Compare(byte[] image, byte[] source, int w, int h, bool full)
    {
        int left = w / 2 - 320, top = h / 2 - 240;
        for (int i = 0; i < Guard; ++i)
            Expect(image[i] == 0 && image[Guard + w * h + i] == 0, "guard");
        for (int row = 0; row < h; ++row)
            for (int col = 0; col < w; ++col)
            {
                int x = col - left, y = row - top;
                bool inside = x >= 0 && y >= 0 && x < 640 && y < 480;
                bool slot = x >= 126 && x <= 513 && (x - 126) % 71 <= 32 &&
                            ((y >= 75 && y <= 139) || (y >= 206 && y <= 270));
                bool panel = x >= 220 && y >= 289 && x < 632 && y < 474;
                bool copied = inside && (full || slot || panel);
                int want = copied ? source[640 * y + x] : 0;
                if (image[Guard + row * w + col] != want)
                    throw new Exception("Castle pixel mismatch at " + col + "," + row);
            }
    }

    public static void Screen(int w, int h)
    {
        byte[] image = new byte[w * h + 2 * Guard], source = new byte[Native];
        for (int i = 0; i < Native; ++i) source[i] = (byte)(1 + i % 251);
        var target = GCHandle.Alloc(image, GCHandleType.Pinned);
        var canvas = GCHandle.Alloc(source, GCHandleType.Pinned);
        try
        {
            IntPtr dst = IntPtr.Add(target.AddrOfPinnedObject(), Guard);
            IntPtr src = canvas.AddrOfPinnedObject();
            Expect(C4K_Canvas_v1(w, h, dst, src, Check, null) == 1, "validate");
            Expect(C4K_Canvas_v1(w, h, IntPtr.Zero, src, Check, null) == 0, "null");
            Expect(C4K_Canvas_v1(w, h, dst, new IntPtr(-8), Check, null) == 0, "wrap");
            IntPtr end = IntPtr.Add(dst, w * h);
            Expect(C4K_Canvas_v1(w, h, dst, end, Check, null) == 1, "adjacent");
            Expect(C4K_Canvas_v1(w, h, dst, IntPtr.Add(end, -1), Check, null) == 0, "overlap");
            Expect(C4K_Canvas_v1(w, h, dst, dst, Mirror, null) == 0, "same buffer");
            Expect(C4K_Canvas_v1(w - 1, h, dst, src, Mirror, null) == 0, "odd width");
            Expect(C4K_Canvas_v1(w, h, dst, src, Title + 1, null) == 0, "unknown action");
            Expect(C4K_Canvas_v1(w, h, dst, src, Slot, null) == 0, "no slot");
            foreach (int action in new[] {Slot, Panel})
                foreach (int[] bad in new[] {
                    new[] {127, 75, 159, 139, 127, 75}, new[] {126, 74, 158, 138, 126, 74},
                    new[] {126, 75, 157, 139, 126, 75}, new[] {126, 75, 158, 139, 126, 76},
                    new[] {220, 289, 640, 479, 220, 289}, new[] {220, 289, 639, 480, 220, 289},
                    new[] {220, 289, 219, 479, 220, 289}, new[] {220, 289, 220, 289, 221, 289},
                    new[] {int.MaxValue, 75, 158, 139, int.MaxValue, 75}})
                    Expect(C4K_Canvas_v1(w, h, dst, src, action, bad) == 0, "bad rectangle");
            for (int i = 0; i < image.Length; ++i)
                if (image[i] != 0) throw new Exception("Rejected castle blit wrote pixels");
            foreach (int y in new[] {75, 206})
                foreach (int x in new[] {126, 197, 268, 339, 410, 481})
                    Expect(C4K_Canvas_v1(w, h, dst, src, Slot,
                        new[] {x, y, x + 32, y + 64, x, y}) == 1, "slot");
            Expect(C4K_Canvas_v1(w, h, dst, src, Panel,
                new[] {220, 289, 220, 289, 220, 289}) == 1, "one pixel");
            int first = Guard + (h / 2 + 49) * w + w / 2 - 100;
            Expect(image[first] == source[289 * 640 + 220] && image[first + 1] == 0 &&
                   image[first + w] == 0, "one-pixel extent");
            Expect(C4K_Canvas_v1(w, h, dst, src, Panel,
                new[] {220, 289, 631, 473, 220, 289}) == 1, "quantity panel");
            Compare(image, source, w, h, false);
            Expect(C4K_Canvas_v1(w, h, dst, src, Mirror, null) == 1, "full mirror");
            Compare(image, source, w, h, true);

            // Model a return from a fully painted map. A packed 640-byte
            // copy at the top or a stale margin must fail at every size.
            for (int i = Guard; i < Guard + w * h; ++i) image[i] = 93;
            Expect(C4K_Canvas_v1(w, h, dst, dst, Title, null) == 0, "title overlap");
            Expect(C4K_Canvas_v1(w, h, dst, IntPtr.Zero, Title, null) == 0, "no title");
            for (int i = Guard; i < Guard + w * h; ++i)
                if (image[i] != 93) throw new Exception("Invalid title cleared the map");
            Expect(C4K_Canvas_v1(w, h, dst, src, Mirror, null) == 1, "castle surround");
            Expect(image[Guard] == 93 && image[Guard + w * h - 1] == 93, "castle margins");
            Expect(C4K_Canvas_v1(w, h, dst, src, Title, null) == 1, "return to title");
            Compare(image, source, w, h, true);
            for (int i = 0; i < Native; ++i)
                if (source[i] != (byte)(1 + i % 251)) throw new Exception("Castle source changed");
        }
        finally { canvas.Free(); target.Free(); }
    }
}
