# Tests

You need a Godot executable, a screen, Bash (Git Bash on Windows) and, for the second test, Python 3.

```bash
tests/run.sh path/to/godot      # the numbers, in Forward+, Mobile and Compatibility
tests/editor.sh path/to/godot   # the built package, installed in an empty project, in the real editor
```

- **`run.sh`** opens `known.tscn`, a scene whose draw calls can be counted by hand. It compares every row with the count, then follows each piece of advice and checks that the number falls. It prints one `ok` line for each renderer.
- **`editor.sh`** builds the package, enables it in an empty project, presses the button and checks the count (10 draw calls in Compatibility), that the scene and the undo history are unchanged, and that there are no script errors. It prints `ok`.

Results on 31 December 2026, Windows 11, integrated AMD Radeon: both pass in Godot 4.5, 4.6.3, 4.7.2 and 4.8. Not run on Linux or macOS.
