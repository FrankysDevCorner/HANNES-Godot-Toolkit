# Installation · 0.1.0-r4

## Start with an existing or empty Godot project

1. Download Godot 4.8 Standard and create or open a writable project.
2. Extract the **Addon** archive or obtain the repository source. Copy its addons folder into the folder containing project.godot. If updating from an earlier version, stop play, save your work, disable the plugin and back up the old hannes_terrain_toolkit folder before replacing it. Do not copy the Developer or Demo project configuration over your game.
3. Confirm res://addons/hannes_terrain_toolkit/plugin.cfg exists in Godot's FileSystem.
4. Open **Project → Project Settings → Plugins** and enable **HANNES Terrain Toolkit for Godot**.
5. The **HANNES** dock is brought forward during activation. If hidden or moved, use **Project → Tools → HANNES Terrain Toolkit**.
6. Select a self-contained GLB with **Import GLB…** or an existing project GLB with **Project GLB…**. No manual copying step is required for a self-contained GLB.

The repository root is a developer project with the plugin enabled. Do not copy its project.godot into an existing game. Godot itself is not bundled.

## Removal

Stop play, save your work, disable the plugin and remove only its folder. Keep the terrain, textures and any other referenced assets. Existing generated playtests have an embedded copy of the controller. To use a later controller, generate another playtest. Disabling a plugin does not delete scene files.

The toolkit and original HANNES source use MIT terms. Keep the license notice with copies. Check rights to third-party textures separately. When shipping a game, follow [Godot licensing guidance](https://godotengine.org/license/).
