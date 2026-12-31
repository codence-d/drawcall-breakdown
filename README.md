# Draw Call Breakdown

![The panel in the Godot editor, with a small town counted](media/1-editor.png)

Godot tells you how many draw calls a frame has. This add-on tells you **where they come from**.

It takes one thing after another out of the picture, draws the frame again and counts. Every number is a difference between two real frames of the renderer in use, so nothing is estimated.

## Use it

1. Put `addons/drawcall_breakdown` in your project and enable it in **Project > Project Settings > Plugins**.
2. Open a 3D scene and look at it from where the player would.
3. Open **Draw Calls** at the bottom of the editor and press **Count from this view**.

You get three lists, each sorted by cost:

- **Lights with shadows.** Shadows draw the scene again, so they can be the largest part.
- **What is drawn.** Objects with the same mesh and the same materials are one row.
- **Where it is in the scene.** The cost of each branch of the scene tree.

Select a row to select its objects in the scene and to read how to lower its number.

Your scene is not changed: things are hidden in the renderer only and shown again before the editor does anything else, and nothing is added to the undo history. A GridMap is hidden through its own Visible property for that moment.

New to this? [How to lower draw calls in Godot 4](https://github.com/codence-d/drawcall-breakdown/blob/main/docs/lower-draw-calls.md) shows what each fix saves, measured on one small scene.

## Good to know

- **The numbers are for one view.** What the camera does not see costs little or nothing. Count from two or three places.
- **They are for the renderer the editor uses now.** Forward+ draws equal objects together. Mobile and Compatibility do not, so the same scene costs more there.
- **Rows can add up to more or less than the total,** because objects share shadows and Forward+ draws equal ones together.
- **Mobile:** there Godot counts objects instead of draw calls, and of the shadows only the last pass. The panel says so. For real numbers, count in Forward+ or Compatibility.
- **Many draw calls are not always the problem.** Look at your frame time first, for example in Godot's own Visual Profiler.
- Several GridMaps and MultiMeshes get a row each. The 40 most frequent kinds of objects are measured one by one, and the rest together in one row.
- It is for 3D only.
- With about 2,500 nodes, a count took 5 to 10 seconds on a laptop with integrated graphics.

Tested in Godot 4.5, 4.6.3, 4.7.2 and 4.8 on Windows, with the Forward+, Mobile and Compatibility renderers. Not tested on Linux or macOS.

## How it was made: use of AI

This add-on was made by MetaBuff with Claude, an AI model by Anthropic.

- **Code, tests and documentation:** written by the AI, following the owner's instructions and decisions.
- **How it was checked:** tests compare the counts with a scene that can be counted by hand, in four Godot versions and three renderers. They also follow the advice and check that the number falls. You can run them yourself; the source has the instructions in `tests/README.md`.
- **Pictures, also the thumbnail:** real captures of the add-on in the Godot editor, not generated images. The town in them was also built with scripts written by the AI, and is not included.
- **The add-on itself uses no AI.** It does not go online and sends nothing.

## Licence

MIT, copyright 2026 MetaBuff. Free for any use, also commercial. The text is in [LICENSE](LICENSE).

## Related

MetaBuff also makes DrawFold, a paid add-on for Godot that merges static objects: https://codence-d.itch.io/drawfold. Draw Call Breakdown is complete without it.

To see what draw calls do to a scene before you install anything, there is a free demo that runs in the browser: https://codence-d.itch.io/draw-call-town. One click switches a town between 5,947 draw calls and 160.
