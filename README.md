# Clash4K

Clash4K is an unofficial display mod in development for the English GOG edition of Clash for Windows. It follows the separate-copy approach of [Pharaoh HD](https://github.com/lisu188/pharaoh-hd) and [Heroes4K](https://github.com/lisu188/heroes4k). The first component is a version-specific Windows executable builder. The playable renderer and installer are still in development.

The default 3840×2160 layout leaves 3776×2128 pixels for terrain inside the original frame. This fits 59 columns, 33 full rows and 16 pixels of the next row at the original 64-pixel tile scale. Each resolution has its own output name.

## Development

Use Python 3.11 or newer. Run the source tests from the checkout with `python -B -m unittest -v`. To include the local game checks in PowerShell, set the game directory before running the tests.

```powershell
$env:CLASH_GAME = 'C:\Clash'
py -3 -B -m unittest -v
```

The supported `clash95.exe` is 1,232,384 bytes with SHA-256 `500055d77d03d514e8d3168506bd10f67cd8569bcc450604ff8192f46cdaf3ae`. Local checks read the game into memory and leave the installation untouched. Game files, screenshots, saves and generated copies must stay private.

Based on the display research in [Clash HD](https://github.com/lisu188/clash-hd). The [license](LICENSE) covers contributors' work. All rights to the game and its assets remain with their respective owners.

## Renderer library

The Windows loader resolves three versioned rendering functions in `Clash4K.dll` through the new copy's import table. GOG's DirectDraw wrapper stays in place. The library uses the game's original frame sprites and palette and contains no artwork. It has no entry point or runtime dependencies.

Build with `python3 -B tools/build.py` on x86-64 Linux with GNU g++ and binutils, including the i386pe linker. The build writes `build/Clash4K.dll`. Run the following in Windows PowerShell to test the real 32-bit DLL with synthetic frame buffers.

```powershell
& "$env:WINDIR\Microsoft.NET\Framework\v4.0.30319\csc.exe" /nologo /platform:x86 /optimize+ /out:build\RendererTests.exe tests\RendererTests.cs
.\build\RendererTests.exe
```
