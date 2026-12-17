# From GLB to first walk

Export a planar terrain from HANNES as a Godot GLB. A textured 100 m square at 256 × 256 is a useful first test. Compatible GLBs from other tools can be used as well.

The HANNES dock keeps the Quick Playtest button and current operation status visible below its scrollable sections. Open the **?** button for inline help. Advanced Settings starts collapsed.

## Quick Playtest

1. Select **Import GLB…** and choose a self-contained GLB (including one in Downloads). The toolkit copies external GLBs into a new folder below res://HANNES_Terrains/ and waits for Godot's native import. Existing project GLBs are reused. Files are not overwritten. If a GLB depends on separate images or binary resources, copy those alongside it into the project and choose **Project GLB…** instead.
2. **Quick Playtest** creates an editable scene if necessary, prepares collision, searches for or keeps a valid spawn, saves a separate playtest and starts it. Godot's existing Main Scene and input map stay unchanged.
3. While a game is starting or running, the play button is disabled. Stop with F8. Press Quick Playtest again to create a fresh test scene.

## Adjust the landscape

Choose **Open Terrain** before testing if you want to change its proportions.

- **Width (m)** changes the world X extent.
- **Depth (m)** changes the world Z extent.
- **Height (%)** scales the vertical range relative to the original terrain. 50% makes the elevation differences half as large. 100% restores the original height range.
- **Lock aspect ratio** links the horizontal fields using the currently applied aspect ratio. Turn it off to stretch one direction independently.
- **Apply Dimensions** updates the actual terrain geometry in the normal 3D viewport. The horizontal centre and lowest elevation stay fixed. It does not change source mesh resources, materials, resolution or the player's scale. Managed/imported collision and the generated spawn are cleared, not scaled, so they cannot silently disagree with the new surface.
- **Reset** fills in the original dimensions; apply to confirm. For older scenes without stored dimensions, the initial reference is their current dimensions at first resize. **Discard** clears pending fields without touching geometry.

Quick Playtest will rebuild the required collision and spawn. A flat terrain cannot gain elevation through a height scale. Custom static bodies, custom children on terrain meshes or a custom child on the spawn marker block resizing to protect your edits. Resize before attaching gameplay objects. The toolkit treats every MeshInstance3D below the terrain root as terrain. Keep scenery meshes in a separate parent scene so resizing and collision preparation leave them alone. UI values are bounded and near-singular or excessively large transform ratios are rejected.

## Manual setup

Expand **Advanced Settings**.

1. Choose **Prepare Collision**. Layer and mask are decimal bit fields: layer 1 uses 1, layer 3 uses 4, both use 5. Mask 0 detects no layers. Existing handmade collision is preserved by collision preparation; ensure it fits the terrain.
2. Click **Find Safe Ground** or **Pick in 3D** and left click the road or a pad. Escape cancels. Start with Max slope 25° and Clearance 0.15 m. If placement fails, try flatter ground away from edges.
3. Press **Save Terrain & Play** to save and launch a separate playtest. Use Ctrl+S to save just the scene. The quick path also respects advanced settings and retains a valid manual spawn.

| Input | Action |
|---|---|
| WASD, mouse | Walk, look |
| Shift, Space | Sprint, jump |
| R | Return to recorded start |
| Escape, left click | Release, recapture pointer |
| F8 in the editor | Stop |

If keyboard or mouse control seems unresponsive, select **Input** (not 3D) in Godot's embedded game and click the game.

## What is happening?

The fixed footer shows the current stage, from import through collision and spawn preparation to launch. Actions are locked while the toolkit is busy. Godot runs some operations synchronously, so the activity bar can pause. It does not estimate remaining time. Start at 256² for exploration, then test target resolution.

## Keeping your work

Collision creation, managed bit changes, marker edits and resizing support editor undo and redo. File writes are outside undo. New files get unique names. Undoing resize restores original transforms, collision bodies and marker ownership. The playable scene records the starting point and references the saved terrain; generate a fresh playtest after changing dimensions or spawn. Older trial scenes may need regeneration because they reference the same terrain. Delete unwanted test scenes in Godot's FileSystem.

Older generated scenes stay usable without the plugin. Use **Make Unique** before changing a shared material. If changing transforms or mesh geometry directly through Godot rather than through the toolkit, remove managed static bodies, prepare collision again and place the spawn again. Prepare Collision by itself preserves existing shapes. Runtime physics must agree with the visual terrain.

Use a clean project to isolate custom autoloads, which Godot may run in any scene. For custom gameplay, instance the terrain scene alone.
