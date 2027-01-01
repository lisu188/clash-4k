# Clash4K

Clash4K is an unofficial display mod for the English GOG edition of Clash for Windows. It builds a separate game executable for each resolution, following [Pharaoh HD](https://github.com/lisu188/pharaoh-hd) and [Heroes4K](https://github.com/lisu188/heroes4k). The original executable and GOG's DirectDraw wrapper stay in place.

**Development preview.** The game reached the adventure map at 800×600, 1024×768, 1280×720, 1920×1080 and 3840×2160 on Windows 98 SE with native DirectDraw. These are isolated compatibility tests. A separate 1920×1080 attempt on a hidden Windows 11 desktop reached a DirectDraw `DDERR_UNSUPPORTED` dialog. Compatibility with the GOG wrapper on modern Windows is still unconfirmed. Keep the original game available.

## Windows launcher

Use the Windows bundle from the [Test workflow](https://github.com/lisu188/clash-4k/actions/workflows/test.yml) or build the sources below. Extract the entire bundle to a writable folder. Install Python 3.11 or newer with Tk and the Windows launcher.

1. Open **Clash4K.cmd** and select the GOG folder containing `clash95.exe`.
2. Choose a resolution, type an even size or click **Best fit** to use the physical desktop dimensions within the 4K limit. The graphics driver still needs to offer that mode.
3. Choose **Build copy** to prepare the files or **Build and play** to start the selected copy in the game directory. **Verify** checks the files without making changes.
4. To update a previous build, enable **Update older copies**. The builder preserves files that differ from its own installation record. **Copy original saves** only fills empty Clash4K slots.

Once built, the generated executables run without Python. Both build types use the installed game data. The default copies also need `Clash4K.dll`. For the compact launcher, keep `Clash4K.cmd` and `Clash4K.pyzw` together. The same command-line options work with `py -3 -B Clash4K.pyzw`.

## Command line

From the full bundle or checkout in PowerShell, substitute your installed game directory.

```powershell
py -3 -B -m c4k --game 'C:\Clash' --dry-run
py -3 -B -m c4k --game 'C:\Clash' -r 3840x2160 -r 1920x1080
py -3 -B -m c4k --game 'C:\Clash' -r 3840x2160 -r 1920x1080 --verify
```

Open `Clash4K.exe` for 3840×2160 or `Clash4K-1920x1080.exe` for the other copy. Keep `Clash4K.dll` beside the generated executables. Windows resolves the renderer through an explicit import at startup. The builder never attaches to a running process.

### Standalone copies

To run without an external renderer DLL, clear **Load Clash4K.dll at startup** in the launcher or add `--standalone` to the build and verification commands. This creates `Clash4K-Standalone.exe` at 4K or, for example, `Clash4K-1920x1080-Standalone.exe` at 1080p. The standalone builder includes the same compiled C++ code in the new executable and leaves the original imports in place. Both versions use the same Clash4K preferences and save slots.

When updating the shared DLL, rebuild and verify all your DLL-based sizes together. To return to the original game, open `clash95.exe`. No launcher or mod file is required for the original.

| Option | Effect |
| --- | --- |
| `--list` | Print common sizes. |
| `--standalone` | Build or verify the copy with the renderer built in. Leave any installed DLL alone. |
| `--launcher` | Include the two launcher files in the install or verification pass. |
| `-r WIDTHxHEIGHT` | Choose an even width from 800 to 3840 and an even height from 600 to 2160. The default is 3840×2160. |
| `--dry-run` | Check the game and build in memory without writing files. |
| `--verify` | Rebuild in memory and compare the selected installed copies and any required DLL byte for byte. |
| `--replace` | Update a prior build only if its current hash matches the local build record. |
| `--import-saves` | Copy original numbered save pairs into empty Clash4K slots. Existing Clash4K slots take priority. |

The supported `clash95.exe` is 1,232,384 bytes with SHA-256 `500055d77d03d514e8d3168506bd10f67cd8569bcc450604ff8192f46cdaf3ae`. The game still needs its own resources and a display backend capable of the selected mode. A successful file check cannot establish that the driver supports a mode.

## Display and controls

The adventure map keeps 64-pixel tiles. The original sprites form a continuous 32-pixel side border and 16-pixel top and bottom bands. At 3840×2160 the terrain area fits 59 columns, 33 complete rows and a 16-pixel partial row. The renderer clips partial cells and centers worlds smaller than the screen.

The existing mouse and keyboard controls remain in use. The minimap and command buttons move with the frame. The minimap’s viewport outline follows the visible terrain, including the last partial cells. Press **M** to toggle the minimap or click it to center the view. The camera keeps the same center tile when changing resolution, as far as the map boundaries allow. On maps smaller than the screen, the camera saves the center of the map itself. For instance, a centered 30×30 world saved at 4K reopens at tile (10, 11) in the top left of an 800×600 view. Menus, castle interiors and the tactical battlefield keep their native artwork in the center. The port currently targets the framed display path from [Clash HD](https://github.com/lisu188/clash-hd). Its separate 200×200 world experiment is outside this build.

### Windows gameplay checks

The Windows 98 SE guest ran the English GOG game from private copies of the game data, with native DirectDraw and no network or audio output. A [display observer](https://github.com/lisu188/pharaoh-hd/tree/66ebc295faa24bcffe135db43d3a49b8f05b496e/tests/windows) recorded matching foreground client and screen dimensions at 8 bits per pixel during gameplay. Screenshots were checked separately against the installed game's border and six command sprites.

- The original game loaded a save at 640×480. All five DLL-based sizes and the standalone 4K build loaded private saves. Removing the mod DLL from a test copy produced the Windows loader's missing-library message.
- At 1080p, the minimap toggle, corner clicks, camera movement, cavalry inspection, castle and Barracks worked. A new private save reopened at 4K and 800×600. The original slot pairs stayed byte-identical.
- At 4K, a unit followed a route into a castle. The Barracks showed the new garrison and the Builder information panel. The in-game Load command also opened a different save.
- The initial run at [d2f4a4e](https://github.com/lisu188/clash-4k/commit/d2f4a4ed0ecc30107637c1671ef41e2075db5051) exposed an upper-left intro and a scrambled title after leaving the map. This revision centers the full-screen movie rectangle and restores the original menu canvas before loading its artwork. The Windows x86 tests check all title pixels over a previously filled screen. Both changes still need a live game recheck.

## Files

All generated resolutions share `sv4k\`, `clash4k.cfg` and `clash4k.rec`. The builder seeds preferences and records only when absent. Other private outputs are `clsh4.log`, `bttl4k.log`, `c4gfx\` and `GFX\c4gfx\`. The `Clash4K-build.json` receipt tracks generated executables, the library and any installed launcher. The installer checks the DLL’s PE32 export and ordinal tables before writing files. You can always start the original `clash95.exe` to use the original slots. Back up Clash4K saves before removing any files.

## Source build

Use Python 3.11+, GNU g++ and binutils with ELF i386 and i386pe support on x86-64 Linux. There are no Python package dependencies. Build before copying the checkout to Windows.

```sh
python3 -B tools/build.py
python3 -B -m unittest -v
python3 -B tools/package.py
```

The optional packaging step creates `build/Clash4K-Windows.zip` with the two launcher files, README and license. Its Python archive embeds only the builder sources and matched mod files.

The build produces a matched `build/Clash4K.dll`, `build/hooks.json` and `build/renderer.json`. The freestanding C++17 renderer implements frame layout, terrain margins, castle trim, tile projection, map hit testing and camera conversion. [map.h](src/map.h) uses the same insets for drawing and picking. [hd_geometry.h](src/hd_geometry.h) handles configurable screen bounds and centering. The [x86 adapters](src/x86/hooks.s) bridge the game’s Watcom register convention, read the active game objects and store the results in the packed save fields. The renderer also clips inclusive lines, fills, sprites, outline sides and surface copies. [palette.h](src/palette.h) translates all 256 palette entries for dimmed map backgrounds and the castle border. The renderer reuses the shaded frame while the captured map and target palette are unchanged.

In castles the DLL centers the 640×480 canvas and copies individual Barracks slots and quantity panels into the larger frame. It checks cursor animation frames against the original descriptors and keeps the cursor backing store separate from both castle surfaces. The adapters check which game thread owns the surfaces and preserve the original draw calls and redraw state. The linker resolves addresses for the selected screen, adds loader relocations and keeps render state in zero-filled memory. The drawing fragments and memory-surface dispatch table come from the verified local installation.

Run the following on Windows for the x86 DLL tests and optional original-backed tests.

```powershell
& "$env:WINDIR\Microsoft.NET\Framework\v4.0.30319\csc.exe" /nologo /platform:x86 /optimize+ /out:build\RendererTests.exe tests\*.cs
.\build\RendererTests.exe
$env:CLASH_GAME = 'C:\Clash'
py -3 -B -m unittest -v
```

The Windows harness checks 11 display sizes and map dimensions from 1 to 100 tiles. It compares the castle pixels and all twelve Barracks slots at each size, including a one-pixel panel update and overlapping buffer rejection. It also checks palette changes, equal-distance colors and cache reuse alongside individual outline sides, partial sprites, one-pixel copies, clipped edges, minimap clicks, the command and portrait areas, and camera save/load conversions. These isolated checks do not run the game. Tests without the game use synthetic data. Original-backed tests read the installed executable into memory. Keep game files, local builds, saves and captures private. The [license](LICENSE) covers contributors' work. All rights to the game and its assets remain with their respective owners.
