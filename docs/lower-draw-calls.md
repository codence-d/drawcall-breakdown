# How to lower draw calls in Godot 4: what each fix saves, measured

Most lists of tips do not say how much each one gives. So we took one small scene, applied one fix at a time and counted. You can run it yourself: [savings.gd](savings.gd) is one file.

**The scene:** 400 boxes, all in view, and one sun with Godot's default shadow. Draw calls of one frame, shadows included.

| Change | Compatibility | Forward+ |
|---|---|---|
| **Start:** each box has its own copy of the material | **1,040** | **1,040** |
| One material file for all boxes | 1,040 | **7** |
| Sun with 2 shadow splits instead of 4 | 800 | 800 |
| Sun with one shadow pass (Orthogonal) | 800 | 800 |
| Shadow Max Distance 20 m instead of 100 m | 400 | 400 |
| Cast Shadow off on the boxes | 400 | 400 |
| Half of the boxes hidden by Visibility Range | 520 | 520 |
| One MultiMeshInstance3D | **3** | **3** |
| Worse: 3 surfaces on each box | 3,120 | 3,120 |

Godot 4.8 on Windows, 31 December 2026. In Godot 4.5 the start is 1,275, because more boxes are drawn again for the shadow, and the order of the fixes is the same.

## What to take from it

**1. Look at the sun first.** 640 of the 1,040 draw calls only draw shadows. In our demo town, with about 2,500 nodes, the sun was between 59 and 96 % of all draw calls, depending on the view. Turn Cast Shadow off on what nobody would miss: small props, grass, things that lie flat on the ground.

**2. Max Distance is the cheapest slider, with a price.** At 20 m no box in this scene is close enough to the camera to have a shadow, so all shadows are gone. Lower it until you see shadows disappear, then go back a little.

**3. Do not copy materials.** In Forward+, equal objects with the same mesh and the same material are drawn together: 1,040 becomes 7. One *Make Unique* on each object undoes that, without a warning.

**4. That does nothing in Compatibility.** Web games use this renderer. There, many equal objects need a MultiMeshInstance3D. The price: it is shown or hidden as a whole.

**5. Count surfaces, not objects.** A model with 3 materials is 3 draw calls, and again in each shadow pass. Join them in your 3D program if you can.

**6. Different objects that never move** are the case none of the above solves. They can be merged into one mesh: by hand in your 3D program with a texture atlas, with one of the free add-ons that merge meshes, or with [DrawFold](https://codence-d.itch.io/drawfold), our paid add-on. Merging costs memory, and a merged object can no longer move on its own.

## Before you start

Fewer draw calls only help if the processor is your limit. Open Godot's Visual Profiler and look at the CPU and GPU times. If the GPU takes longer, start with resolution, transparent materials and light instead.

These numbers are for one scene made of boxes. For yours, [Draw Call Breakdown](../README.md) shows which lights and objects cost the most, from the view you choose. It is free and MIT.

## Run it

```bash
godot --path . --rendering-method gl_compatibility -s docs/savings.gd
godot --path . --rendering-method forward_plus -s docs/savings.gd
```

Different numbers in your version or on your graphics card? Please [open an issue](https://github.com/codence-d/drawcall-breakdown/issues) with the output.
