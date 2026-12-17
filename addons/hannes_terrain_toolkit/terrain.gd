@tool
extends RefCounted

static func meshes(root: Node) -> Array:
	var result := []
	if root is MeshInstance3D:
		result.append(root)
	result.append_array(root.find_children("*", "MeshInstance3D", true, false))
	return result

static func inspect(root: Node3D) -> Dictionary:
	var count := 0
	var triangles := 0
	var bounds := AABB()
	for part: MeshInstance3D in meshes(root):
		var mesh := part.mesh as ArrayMesh
		if mesh == null or mesh.get_surface_count() == 0 or part.skin != null or mesh.get_blend_shape_count() > 0:
			return {"error": "Select static, imported triangle meshes without a skeleton."}
		var world := part.global_transform if part.is_inside_tree() else combined(part)
		if not world.is_finite() or is_zero_approx(world.basis.determinant()):
			return {"error": "Fix the terrain scale or transform first."}
		for i in mesh.get_surface_count():
			if mesh.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
				return {"error": "Only triangle surfaces are supported."}
			var indices := mesh.surface_get_array_index_len(i)
			triangles += (indices if indices > 0 else mesh.surface_get_array_len(i)) / 3
		var b := world * part.get_aabb()
		bounds = b if count == 0 else bounds.merge(b)
		count += 1
	if triangles == 0 or bounds.size.x < 0.01 or bounds.size.z < 0.01:
		return {"error": "No usable terrain found. Choose a planar GLB with a ground surface."}
	return {"count": count, "triangles": triangles, "bounds": bounds}

static func needs_bake(basis: Basis) -> bool:
	return not (basis.is_conformal() and is_equal_approx(basis.x.length(), 1.0) and basis.determinant() > 0)

# Flatten imported Node3D transforms without instantiating the GLB as an inherited scene.
static func prepare(source: PackedScene, path: String) -> Dictionary:
	if source == null or not source.can_instantiate() or path.get_extension().to_lower() != "glb":
		return {"error": "Choose a GLB imported as a 3D scene."}
	var original := source.instantiate()
	if not original is Node3D:
		original.free()
		return {"error": "The imported file needs a 3D scene root."}
	for static_body in original.find_children("*","StaticBody3D",true,false):
		if not static_body.get_parent() is MeshInstance3D:
			original.free()
			return {"error": "Unsupported collision hierarchy. Import plain terrain or use HANNES -col."}
	var root := Node3D.new()
	root.name = "HannesTerrain"
	root.set_meta("hannes_source", path)
	var container := Node3D.new()
	container.name = "TerrainMesh"
	root.add_child(container)
	container.owner = root
	for m: MeshInstance3D in meshes(original):
		var part := MeshInstance3D.new()
		part.name = m.name
		part.transform = combined(m)
		part.mesh = m.mesh
		part.skin = m.skin
		part.material_override = m.material_override
		part.material_overlay = m.material_overlay
		for i in m.get_surface_override_material_count():
			part.set_surface_override_material(i, m.get_surface_override_material(i))
		container.add_child(part, true)
		part.owner = root
		# Godot imports the HANNES -col suffix as a nested static body.
		for child in m.get_children():
			if child is StaticBody3D and not needs_bake(part.transform.basis):
				var body := StaticBody3D.new()
				body.name = child.name
				body.transform = child.transform
				body.collision_layer = child.collision_layer
				body.collision_mask = child.collision_mask
				body.set_meta("hannes_imported", true)
				part.add_child(body, true)
				body.owner = root
				for shape in child.get_children():
					if shape is CollisionShape3D and shape.shape:
						var copy := CollisionShape3D.new()
						copy.shape = shape.shape
						copy.transform = shape.transform
						copy.disabled = shape.disabled
						body.add_child(copy, true)
						copy.owner = root
	original.free()
	if meshes(root).is_empty():
		root.free()
		return {"error": "No MeshInstance3D found in the selected GLB."}
	return {"root":root}

static func combined(n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n is Node3D:
		t = n.transform * t
		if n.top_level:
			break
		n = n.get_parent()
	return t

static func unique_path(base: String, ext := ".tscn") -> String:
	var path := base + ext
	var i := 2
	while FileAccess.file_exists(path) or ResourceLoader.exists(path):
		path = "%s_%d%s" % [base, i, ext]
		i += 1
	return path

static func save_new(root: Node3D, base: String, dense := false) -> String:
	var scene := PackedScene.new()
	var path := unique_path(base, ".scn" if dense else ".tscn")
	if scene.pack(root) != OK or ResourceSaver.save(scene, path) != OK:
		return ""
	return path
