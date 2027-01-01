# Draw Call Breakdown

Godot tells you how many draw calls a frame has. This free add-on tells you where they come from: which lights, which objects and which part of the scene.

![The panel in the Godot editor, with a small town counted](https://raw.githubusercontent.com/codence-d/drawcall-breakdown/main/media/1-editor.png)

It hides one thing after another, draws the frame again and counts. Nothing is estimated, and your scene is not changed.

- **[Download it on itch.io](https://codence-d.itch.io/draw-call-breakdown)**, or take the [source on GitHub](https://github.com/codence-d/drawcall-breakdown). Free, MIT. Godot 4.5 to 4.8.
- **[How to lower draw calls in Godot 4](lower-draw-calls.md):** what each fix saves, measured on one small scene, with the script.
- **[A smaller Godot 4 web export](smaller-web-export.md):** see what fills your `.pck`. Ours went from 67.9 to 37.1 MB.
- **[See what draw calls do, in your browser](https://codence-d.itch.io/draw-call-town):** one click switches a town between 5,947 draw calls and 160.

Tested on Windows with Forward+, Mobile and Compatibility. Not tested on Linux or macOS.

Made by MetaBuff with Claude, an AI model by Anthropic. [How it was made and checked](https://github.com/codence-d/drawcall-breakdown#how-it-was-made-use-of-ai). MetaBuff also makes [DrawFold](https://codence-d.itch.io/drawfold), a paid add-on that merges static objects, and [FileFold](https://codence-d.github.io/filefold/), a free fix for web games with more than 1,000 files.
