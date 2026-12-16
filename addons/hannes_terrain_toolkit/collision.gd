@tool
extends RefCounted
const Terrain = preload("terrain.gd")

static func bodies(part: Node) -> Array:
	return part.get_children().filter(func(n): return n is StaticBody3D)

static func needs_bake(basis: Basis) -> bool:
	return not (basis.is_conformal() and is_equal_approx(basis.x.length(), 1.0) and basis.determinant() > 0)

static func shape_for(part: MeshInstance3D) -> Shape3D:
	var basis := part.global_basis
	if not needs_bake(basis):
		return part.mesh.create_trimesh_shape()
	# Non-uniform scale and reflections must not reach the physics body.
	var faces := Transform3D(basis, Vector3.ZERO) * part.mesh.get_faces()
	if basis.determinant() < 0:
		for i in range(0, faces.size(), 3):
			var tmp := faces[i]
			faces[i] = faces[i+1]
			faces[i+1] = tmp
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	return shape

static func generate(root: Node3D, layer: int, mask: int, history: EditorUndoRedoManager) -> String:
	# A sibling body has no reliable association with an individual mesh.
	for b in root.find_children("*","StaticBody3D",true,false):
		if not b.get_parent() is MeshInstance3D:
			return "Separate static body found. Keep it, or parent it to its terrain mesh before generating collision."
	var plan := []
	var skipped := 0
	for part: MeshInstance3D in Terrain.meshes(root):
		var existing := bodies(part)
		if not existing.is_empty():
			for b in existing:
				if b.has_meta("hannes_collision") or b.has_meta("hannes_imported"):
					if b.collision_layer != layer or b.collision_mask != mask:
						plan.append([part,b,null])
				else:
					skipped += 1
			continue
		var body := StaticBody3D.new()
		body.name = "TerrainCollision"
		body.set_meta("hannes_collision", true)
		var shape := CollisionShape3D.new()
		shape.name = "Ground"
		shape.shape = shape_for(part)
		if shape.shape == null:
			shape.free()
			body.free()
			for op in plan:
				if op[2]:
					op[1].free()
			return "Could not create a triangle shape. Check the mesh."
		var basis := part.global_basis
		if needs_bake(basis):
			body.basis = basis.inverse()
		body.add_child(shape)
		plan.append([part,body,shape])
	var note := " Manual bodies left unchanged: %d." % skipped if skipped else ""
	if plan.is_empty():
		return "Existing collision kept." + note
	history.create_action("Prepare terrain collision", UndoRedo.MERGE_DISABLE, root)
	for op in plan:
		var b: StaticBody3D = op[1]
		if op[2]:
			history.add_do_method(op[0], "add_child", b, true)
			history.add_do_reference(b)
			history.add_do_property(b, "owner", root)
			history.add_do_property(op[2], "owner", root)
			history.add_undo_method(op[0], "remove_child", b)
		else:
			history.add_undo_property(b, "collision_layer", b.collision_layer)
			history.add_undo_property(b, "collision_mask", b.collision_mask)
		history.add_do_property(b, "collision_layer", layer)
		history.add_do_property(b, "collision_mask", mask)
	history.commit_action()
	return "Collision prepared for %d bodies." % plan.size() + note

static func active_layers(root: Node3D) -> int:
	var bits := 0
	for part in Terrain.meshes(root):
		var local_layers := 0
		for b in bodies(part):
			for c in b.get_children():
				if c is CollisionShape3D and c.shape and not c.disabled:
					local_layers |= b.collision_layer
		if local_layers == 0:
			return 0
		bits |= local_layers
	return bits
