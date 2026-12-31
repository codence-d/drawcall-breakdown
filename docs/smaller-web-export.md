# A smaller Godot 4 web export: look inside the .pck first

Our demo, a small 3D town, had an `index.pck` of 67.9 MB. Almost half of it was a second copy of the textures. This page shows how to see what fills yours and what we changed.

## See what is in your pack

It needs Python and nothing else. Save [pack_sizes.py](pack_sizes.py) next to your export and run:

```bash
python pack_sizes.py index.pck
```

It only reads the file. For our town it said:

| Size | Kind of file | What it is |
|---|---|---|
| 15.38 MB | etc2.ctex | textures for phones |
| 15.38 MB | s3tc.ctex | textures for desktop graphics cards |
| 7.69 MB | etc2.ctexarray | texture arrays for phones |
| 7.69 MB | s3tc.ctexarray | texture arrays for desktop |
| 7.69 MB | astc.ctexarray | texture arrays for phones |
| 7.69 MB | bptc.ctexarray | texture arrays for desktop |
| 4.60 MB | scn | scenes and imported models |
| 1.64 MB | res | other resources |

If you see both `s3tc` and `etc2`, you are shipping two copies. S3TC and BPTC are read by desktop graphics cards, ETC2 and ASTC by phones.

## What we changed

1. In the Web export preset: **VRAM Texture Compression > For Mobile**, off.
2. In Project Settings: **Rendering > Textures > VRAM Compression > Import ETC2 ASTC**, off.

| | Before | After |
|---|---|---|
| `index.pck` | 67.9 MB | 37.1 MB |
| ZIP for itch.io | 50.5 MB | 32.9 MB |

The desktop textures are byte for byte the same as before. We changed both settings together and did not test each one alone.

**Do not do this if your game is for phones.** Our demo is meant for desktop browsers, and we have not tested it on a phone.

## Good to know

- The sizes are those inside the pack. The download is usually smaller, because itch.io compresses it.
- The script was tried on small test packs exported with Godot 4.5, 4.6.3, 4.7.2 and 4.8. It does not read encrypted packs.
- Measured with Godot 4.8 on Windows, 31 December 2026, on the pack of [Draw Call Town](https://codence-d.itch.io/draw-call-town), which you can open in the browser.

A smaller download does not make the game draw faster. For that, see [what lowers draw calls, measured](lower-draw-calls.md).

Does the script fail on your pack? Please [open an issue](https://github.com/codence-d/drawcall-breakdown/issues) with your Godot version.
