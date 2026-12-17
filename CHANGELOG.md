# Changes

## 1.0.1 Stable · 2026-12-17

Maintenance release during feature freeze. Scene format and player controls are unchanged.

- Share the collision transform check between GLB import and collision generation. The internal helper moved from Collision.needs_bake to Terrain.needs_bake.
- Remove an unused script preload and a redundant selection reset.
- Add regression checks for rotation, uniform and non-uniform scaling, and reflections.
- Correct the quick start and installation notes. Keep buildings and scenery outside the terrain root because the toolkit includes all descendant meshes in terrain operations.

## 1.0.0 Stable · 2026-12-16

First public release, based on the tested R4 evaluation. No functional changes.

- Import terrain GLBs, adjust dimensions, prepare exact collision and place spawn points.
- Quick Playtest with a first-person controller, clear progress feedback and standalone playable scenes.
- MIT licensed, native GDScript, independent of HANNES Terrain Studio. Tested with Godot 4.8 Standard.

## R4 · 0.1.0-r4 · Private evaluation

- Enlarged the native indeterminate progress bar in the fixed footer, increased active status contrast, and show Working… during operations. No estimated percentages or processing changes.

## R3 · 0.1.0-r3 · Private evaluation

- Restyled the native dock with HANNES branding, theme-aware neutral surfaces and a green primary playtest action.
- Grouped import, current terrain details, dimensions and collapsed advanced settings. Inapplicable actions are hidden; pending changes reveal the discard action and collision/spawn warning.
- Kept stage feedback and Quick Playtest outside the scrolling content. First-use help is available in the header.
- Kept the custom dock text in English independently of editor translation; the native Godot interface is unchanged.
- Added narrow native Control layout checks. No change to import, terrain preparation, physics, runtime controller or scene format; the R2 demo remains valid.

## R2 · 0.1.0-r2 · Private evaluation

- Bring the HANNES dock forward and expose it under Project → Tools.
- Select self-contained GLBs from any directory; import through native Godot without overwriting existing project assets.
- Contextual guidance and staged activity feedback; Quick Playtest and collapsed advanced controls.
- Width/depth and vertical exaggeration, linked horizontal proportions, reset and undo/redo; invalidate managed collision and spawn atomically.
- Explicit playtest running/starting states and repeatable stop/start.
- Preserve manual workflows, ordinary Godot output scenes and embedded runtime controller.

## R1 · 0.1.0 · Private evaluation

- Added a native Godot 4.8 dock for imported terrain scenes, transformed bounds and triangle counts.
- Added static mesh collision, reuse of Godot collision imports, layer settings and undoable ground placement.
- Added a separate playable scene with an embedded controller and a standalone sample project.
- Included editor, geometry and runtime tests plus a reproducible HANNES fixture recipe.

No changes to HANNES, its project format or its GLB exporter.
