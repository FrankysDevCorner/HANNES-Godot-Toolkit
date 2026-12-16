@tool
extends RefCounted
const Terrain = preload("terrain.gd")
const RADIUS := 0.35

# Use mesh BVHs, so the editor does not need a running physics step.
static func surfaces(root: Node3D) -> Array:
	var result := []
	for part in Terrain.meshes(root):
		var tree: TriangleMesh = part.mesh.generate_triangle_mesh()
		if tree:
			result.append([part.global_transform, tree])
	return result

static func hit(parts: Array, origin: Vector3, direction: Vector3) -> Dictionary:
	var best := {}
	var distance := INF
	for entry in parts:
		var t: Transform3D = entry[0]
		var inv := t.affine_inverse()
		var result: Dictionary = entry[1].intersect_ray(inv * origin, (inv.basis * direction).normalized())
		if result.is_empty():
			continue
		var point: Vector3 = t * result.position
		var d := point.distance_squared_to(origin)
		if d < distance:
			distance = d
			var normal: Vector3 = (inv.basis.transposed() * result.normal).normalized()
			best = {"point":point, "normal":normal}
	return best

static func safe(parts: Array, start: Vector3, slope: float, gap: float) -> Dictionary:
	var highest := -INF
	var lowest := INF
	var limit := cos(deg_to_rad(slope))
	for i in 9:
		var off := Vector3.ZERO if i == 0 else Vector3.RIGHT.rotated(Vector3.UP, i * PI / 4) * RADIUS
		var sample := hit(parts, start+off, Vector3.DOWN)
		if sample.is_empty() or sample.normal.y < limit:
			return {}
		highest = maxf(highest, sample.point.y)
		lowest = minf(lowest, sample.point.y)
	if highest-lowest > RADIUS * 2 * tan(deg_to_rad(slope)) + 0.04:
		return {}
	return {"position":Vector3(start.x, highest+maxf(gap,0.02), start.z)}

static func locate(root: Node3D, box: AABB, slope: float, gap: float, ray := {}) -> Dictionary:
	var parts := surfaces(root)
	var centre := box.get_center()
	centre.y = box.end.y + 2.0
	if not ray.is_empty():
		var result := hit(parts, ray.origin, ray.direction)
		if result.is_empty():
			return {}
		centre.x = result.point.x
		centre.z = result.point.z
		var top := hit(parts, centre, Vector3.DOWN)
		if top.is_empty() or absf(top.point.y-result.point.y)>0.03:
			return {}
		return safe(parts, centre, slope, gap)
	for i in 257:
		var r := sqrt(i / 256.0) * 0.48
		var offset := Vector3(cos(i*2.39996)*box.size.x,0,sin(i*2.39996)*box.size.z)
		var candidate := safe(parts, centre+offset*r, slope, gap)
		if not candidate.is_empty():
			return candidate
	return {}

static func marker(root: Node3D) -> Marker3D:
	for child in root.get_children():
		if child is Marker3D and child.has_meta("hannes_spawn"):
			return child
	return null

static func place(root: Node3D, point: Vector3, history: EditorUndoRedoManager) -> void:
	var m := marker(root)
	history.create_action("Place terrain spawn", UndoRedo.MERGE_DISABLE, root)
	if not m:
		m = Marker3D.new()
		m.name = "SpawnPoint"
		m.set_meta("hannes_spawn", true)
		history.add_do_method(root,"add_child",m,true)
		history.add_do_reference(m)
		history.add_do_property(m,"owner",root)
		history.add_undo_method(root,"remove_child",m)
	else:
		history.add_undo_property(m,"position",m.position)
	history.add_do_property(m,"position",root.to_local(point))
	history.commit_action()
