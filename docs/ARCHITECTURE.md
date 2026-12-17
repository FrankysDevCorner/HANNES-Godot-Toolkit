# Design and boundaries

## Input contract

The [v1.5.4 exporter](https://github.com/FrankysDevCorner/HANNES/blob/v1.5.4/src/editor/export/godot/glb.js) writes glTF 2.0 with one indexed terrain primitive, positions, normals, UV0 and a metallic-roughness material. Optional PNG images provide colour, normals and metallic/roughness data. The node name Terrain-col requests Godot's collision import. Terrain is the plain variant. Both were imported in Godot 4.8. No semantic road or building data is required.

## Modules

- **glb_import.gd** checks directly selected external GLBs for a valid glTF 2.0 header, bounded JSON metadata (64 MiB) and absence of external buffer/image URIs. Native EditorFileSystem scanning and Godot imports perform the actual conversion. A dedicated unique directory protects previously imported assets and extracted textures. The project resource picker remains available for assets with sidecars.
- **dimensions.gd** scales world-space mesh transforms about horizontal centre and base elevation. Original dimensions are metadata. It builds an undoable transaction, reuses source meshes, removes managed/imported collision and the generated spawn and restores them on undo, including ownership. It refuses to modify unsupported custom body or child layouts. No player or unrelated root node is scaled.

- **plugin.gd** owns the EditorPlugin lifecycle, filesystem and project file dialog, 3D input forwarding, staged busy and play-state refresh, quick and manual editor commands. Registers a Project → Tools menu entry and brings the dock forward on activation. On exit it disconnects history and scene callbacks and removes and frees the dock with its children.
- **dock.gd** builds a movable EditorDock with themed controls. Actions depend on selected source, open scene, valid geometry, marker, collision, busy and running state. Detailed controls are collapsed by default; dimensions are only shown for a prepared terrain. The dock reads the editor palette and scale when the dock is created, groups controls in flexible cards, and places the status and primary action in a fixed footer. The dock disables automatic translation for its custom English interface.
- **terrain.gd** validates scene input and triangle surfaces, counts indexed or direct vertices, accumulates transformed bounds, flattens nested transforms and packs new files. It copies mesh node state into ordinary owned nodes, sharing imported mesh and material resources during preparation. It never writes to those resources. Static mesh placement and active materials are the contract. Animation, skins, blend shapes, unrelated nodes and custom behaviours are outside scope. Use trusted assets.
- **collision.gd** reuses direct imported static shapes at unit scale. For other scales it creates fresh geometry on request. The ordinary path calls Mesh.create_trimesh_shape. Scaled meshes use transformed faces and an inverse basis on the body. Reflections also reverse winding. Managed bodies only receive bit edits on subsequent runs. Direct manual bodies take precedence over creation. Custom shapes must match the terrain.
- **spawn.gd** casts against Godot TriangleMesh data in local space and converts normals by inverse transpose. The automatic search tries up to 257 positions from the centre out. Manual selection rejects occluded lower hits. Nine downward rays check local slopes and height spread across a 0.35 m radius. The feet sit above the highest sampled point. This finite footprint test cannot guarantee clearance at sub-sample spikes, overhangs or unrelated obstacles. No cave navigation or gameplay safety inference.
- **playtest.gd** instances the saved terrain, adds directional light, sky and a character with a 1.8 m capsule and camera. **walker.gd** is embedded as a scene resource. Physical keys avoid global input actions. The player has collision layer zero and a terrain-specific mask. Falling ten metres below the bounds triggers reset.

## Ownership and performance

HannesTerrain owns TerrainMesh, its mesh children, their static bodies and shapes, and SpawnPoint. Metadata identifies generated scenes, markers and managed bodies. EditorUndoRedoManager records node changes against the scene with owner restoration and references for redo. The toolkit writes a new scene for each generation. Scene files use binary .scn at 30,000 triangles and above. Densities of 500,000 triangles or more trigger a warning.

Exact collision creation and the first mesh query can block the main thread. The UI sets a real stage message and yields two frames before expensive operations. The activity bar is indeterminate; native main-thread calls may pause it. Godot retains mesh acceleration data. The plugin avoids a persistent second vertex array and does not change physics threading. See [thread safety](https://docs.godotengine.org/en/4.8/tutorials/performance/thread_safe_apis.html). Large scenes still have meaningful RAM and serialization costs.

## API baseline

Verified with the Godot 4.8 stable binary, its dumped extension API and actual editor runs. See [EditorPlugin](https://docs.godotengine.org/en/4.8/classes/class_editorplugin.html), [EditorDock](https://docs.godotengine.org/en/4.8/classes/class_editordock.html) and [EditorUndoRedoManager](https://docs.godotengine.org/en/4.8/classes/class_editorundoredomanager.html). Future tools should consume the prepared scene and register separate editor actions. Avoid adding runtime plugin dependencies.

The normal editor saves via EditorInterface.save_scene(). The headless path verifies ResourceSaver success and saves without a thumbnail (the dummy renderer cannot produce one). The test project passes --headless to its launched game only; the addon never configures the user's run arguments.
