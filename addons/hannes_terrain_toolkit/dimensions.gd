@tool
extends RefCounted

const Terrain = preload("terrain.gd")
const Collision = preload("collision.gd")
const Spawn = preload("spawn.gd")
const ORIGINAL := &"hannes_original_dimensions"

static func original(root: Node3D, size: Vector3) -> Vector3:
	return root.get_meta(ORIGINAL, size)

# Scale world-space geometry about the horizontal centre and lowest point.
# Do not scale the scene root, source resources, player, or unrelated nodes.
# Collision and spawn are invalidated in the same undoable action.
static func apply(root: Node3D, target: Vector3, history: EditorUndoRedoManager) -> String:
	var info := Terrain.inspect(root)
	if info.has("error"):
		return info.error
	var box: AABB = info.bounds
	var size := box.size
	if not target.is_finite() or target.x < 0.01 or target.z < 0.01 or target.y < 0.0:
		return "Enter positive width and depth and a valid height."
	if size.y < 0.00001 and target.y > 0.00001:
		return "A flat terrain has no height range to scale."
	if size.y >= 0.00001 and target.y < 0.00001:
		return "Height must remain above zero for a non-flat terrain."
	var factors := Vector3(target.x / size.x, target.y / size.y if size.y >= 0.00001 else 1.0, target.z / size.z)
	if not factors.is_finite() or minf(factors.x, minf(factors.y, factors.z)) < 0.0001 or maxf(factors.x, maxf(factors.y, factors.z)) > 10000.0:
		return "The requested scale is outside the supported range."
	if factors.is_equal_approx(Vector3.ONE):
		return "Dimensions already match."
	var parts := Terrain.meshes(root)
	# Manual physics cannot be rebuilt safely without knowing its intended role.
	for body in root.find_children("*", "StaticBody3D", true, false):
		if not body.get_parent() in parts or not (body.has_meta("hannes_collision") or body.has_meta("hannes_imported")):
			return "Custom collision found. Resize a generated terrain without custom bodies."
	var pivot := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	var basis := Basis.from_scale(factors)
	var world_scale := Transform3D(basis, pivot - basis * pivot)
	var plan := []
	for part: MeshInstance3D in parts:
		if part.top_level or not part.get_parent() is Node3D or part.get_parent() in parts:
			return "Resize requires a generated terrain with independent mesh nodes."
		for ancestor in parts:
			if ancestor != part and ancestor.is_ancestor_of(part):
				return "Nested terrain meshes cannot be resized safely."
		# Protect user additions below a mesh from unintended scaling.
		for child in part.get_children():
			if not child is StaticBody3D:
				return "Custom children found on a terrain mesh. Move them outside the mesh before resizing."
			for shape in child.get_children():
				if not shape is CollisionShape3D or shape.get_child_count() != 0:
					return "Custom collision children found. Resize an unmodified terrain first."
		var next: Transform3D = part.get_parent().global_transform.affine_inverse() * world_scale * part.global_transform
		if not next.is_finite() or is_zero_approx(next.basis.determinant()):
			return "The requested scale would make a mesh transform invalid."
		plan.append([part, next])
	var marker := Spawn.marker(root)
	if marker and marker.get_child_count() != 0:
		return "Custom children found on the spawn marker. Move them before resizing."
	history.create_action("Resize terrain", UndoRedo.MERGE_DISABLE, root)
	if not root.has_meta(ORIGINAL):
		history.add_do_method(root, "set_meta", ORIGINAL, size)
		history.add_undo_method(root, "remove_meta", ORIGINAL)
	for op in plan:
		var part: MeshInstance3D = op[0]
		history.add_do_property(part, "transform", op[1])
		history.add_undo_property(part, "transform", part.transform)
		for body in Collision.bodies(part):
			detach(history, part, body)
	if marker:
		detach(history, root, marker)
	history.commit_action()
	return ""

static func detach(history: EditorUndoRedoManager, parent: Node, child: Node) -> void:
	var owners := []
	for node in [child] + child.find_children("*", "", true, false):
		if node.owner:
			owners.append([node, node.owner])
	history.add_do_method(parent, "remove_child", child)
	history.add_undo_method(parent, "add_child", child, true)
	for entry in owners:
		history.add_undo_property(entry[0], "owner", entry[1])
	history.add_undo_reference(child)
