# Verification

Use the Godot 4.8 standard editor and Python 3.10+ for the developer runner only. Set GODOT_BIN to the editor executable or put godot on PATH. From the developer project run the following in a terminal.

```sh
GODOT_BIN=/path/to/godot python3 tests/run.py 128
GODOT_BIN=/path/to/godot python3 tests/run.py 256
```

On Windows use PowerShell and the console executable.

```powershell
$env:GODOT_BIN = 'C:\Tools\Godot_console.exe'
python tests/run.py 128
```

The runner creates a temporary project and a separate external source directory. It checks mesh transforms, collision reuse and baking, spawn placement, resizing, undo/redo, save and reload, duplicate imports and preservation of source assets. The editor fixture starts and stops Quick Playtest twice and toggles the plugin. The runner then removes the addons and tests movement and input on the original and resized scenes.

Headless dock checks cover narrow layouts, scrolling, the fixed footer, long filenames, English labels, contextual actions, dimension warnings, help, advanced settings, the activity bar and running state. A missing stage marker, error, failed assertion, timeout or nonzero exit fails the run.

## Large fixtures

In a disposable copy with Node 22+ and a local HANNES v1.5.4 developer tree, run these commands. The generator writes or replaces examples/ValleyN.glb. Size 128 also writes WithCollision.glb. The HANNES tree is read only.

```sh
node tests/export.mjs /path/to/HANNES 512
node tests/export.mjs /path/to/HANNES 1024
python3 tests/run.py 512
python3 tests/run.py 1024
```

The fixture runs the HANNES math expression, river path, road path and three building pad operations. A small mask-derived albedo is supplied to the unchanged terrainGlb function. The colour recipe evolved during testing. Compare geometry and test outcomes rather than compressed image bytes. The sample is 100 × 100 m. After editor import, use a fresh process for timing.

```sh
godot --headless -s tests/bench.gd -- 512
```

BENCH separates load and preparation, exact shape creation and two searches after shape generation. Measure maximum resident memory externally. These are single process timings without the editor UI or scene save.

## Graphical acceptance

0. Inspect the dock in a narrow and wide editor sidebar, in the dark and light editor theme (reload the plugin after changing theme). Confirm the English labels even with a German editor locale. Check the header help, status and Quick Playtest remain reachable when scrolling. Check keyboard focus, text contrast and any title truncation.
1. Enable the plugin in a clean project. Confirm the dock is visible and can be reopened through Project → Tools. Import Valley256.glb directly from an external folder, repeat the import and confirm distinct folders. Check the stage feedback, then use Quick Playtest directly from the selected GLB.
2. Open Terrain and adjust width, depth and height (e.g. 200 m × 150 m, 50%). Apply, undo, redo, reset, discard. Verify the terrain centre and base, unchanged source file, cleared managed collision/spawn, and Quick Playtest rebuilding them. In Advanced Settings prepare collision twice, inspect the scene tree, edit bits, undo and redo. Compare WithCollision.glb and check that its imported shape stays single before resize.
3. Pick a pad, miss the terrain, cancel, then find safe ground. Check slope rejection and the marker after saving and reopening.
4. Save and play. Test WASD in all directions, Shift, Space, mouse, R, Escape and recapture. While playing, confirm the actions indicate a running playtest and cannot start another. Stop with F8 and repeat. Check the original main scene and input actions.
5. Disable the plugin and reopen the saved scenes. Run a generated standalone playtest without the addon.

Headless runs measure layout and exercise editor and runtime logic. Check rendered appearance, contrast, input focus and high-density displays manually. The graphical editor uses a different scene save path from the headless runner.
