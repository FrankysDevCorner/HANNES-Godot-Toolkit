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

The runner uses temporary project and external source folders. It checks original R1 geometry/editor/runtime behaviour, R2 dimensions and original-resource preservation, managed collision and spawn invalidation/undo/redo, native external import with duplicate naming and keyboard/controller operation on the scaled scene. It also launches and stops the generated test using Godot's headless child process, then repeats the quick action. It imports the GLBs, exercises geometry and physics, benchmarks one mesh, installs a temporary editor fixture, saves and reloads scenes, toggles the plugin and removes the addons before running the controller. A missing stage marker, error, failed assertion, timeout or nonzero exit fails the run. The fixture directory is ignored in the normal developer project.

R3 additionally instantiates a native dock in the headless editor and checks its minimum-size layout, fixed footer during overflow/scrolling, long filename tooltips, translation boundary, hidden inapplicable actions, pending-state warning, help and advanced collapse, and busy/running state.

R4 additionally checks the enlarged native indeterminate progress bar and the Working… busy label.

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

## R4 verification (Godot 4.8 Standard)

The full headless runner passed at 128 × 128 and 256 × 256 on Linux: 82 and 83 geometry/editor assertions, respectively, plus both standalone runtime gates per resolution. The new R4 activity feedback assertion passed at both sizes. Franky accepted the progress feedback visually on Windows. The 512/1024 stress tests were previously run on R2; they were not repeated for this UI-only revision.

## Graphical acceptance

0. Inspect the dock in a narrow and wide editor sidebar, in the dark and light editor theme (reload the plugin after changing theme). Confirm the English labels even with a German editor locale. Check the header help, status and Quick Playtest remain reachable when scrolling. Check keyboard focus, text contrast and any title truncation.
1. Enable the plugin in a clean project. Confirm the dock is visible and can be reopened through Project → Tools. Import Valley256.glb directly from an external folder, repeat the import and confirm distinct folders. Check the stage feedback, then use Quick Playtest directly from the selected GLB.
2. Open Terrain and adjust width, depth and height (e.g. 200 m × 150 m, 50%). Apply, undo, redo, reset, discard. Verify the terrain centre and base, unchanged source file, cleared managed collision/spawn, and Quick Playtest rebuilding them. In Advanced Settings prepare collision twice, inspect the scene tree, edit bits, undo and redo. Compare WithCollision.glb and check that its imported shape stays single before resize.
3. Pick a pad, miss the terrain, cancel, then find safe ground. Check slope rejection and the marker after saving and reopening.
4. Save and play. Test WASD in all directions, Shift, Space, mouse, R, Escape and recapture. While playing, confirm the actions indicate a running playtest and cannot start another. Stop with F8 and repeat. Check the original main scene and input actions.
5. Disable the plugin and reopen the saved scenes. Run a generated standalone playtest without the addon.

The checklist describes additional acceptance steps. Only the explicitly recorded results are claimed. Runtime/editor assertions and R3 layout measurements execute headless. Actual rendered appearance, contrast, pointer and keyboard focus under Windows, and visible status at high density still require hands-on acceptance. Earlier screenshots are not R3 evidence.
