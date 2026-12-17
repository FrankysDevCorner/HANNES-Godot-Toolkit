extends SceneTree
const Terrain = preload("res://addons/hannes_terrain_toolkit/terrain.gd")
const Collision = preload("res://addons/hannes_terrain_toolkit/collision.gd")
const Spawn = preload("res://addons/hannes_terrain_toolkit/spawn.gd")
var failures := 0

func check(ok: bool, label: String):
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		failures += 1

func _initialize():
	run.call_deferred()

func run():
	check(not Terrain.needs_bake(Basis(Vector3.UP, 0.7)), "Reuse rotated unit collision")
	check(Terrain.needs_bake(Basis.from_scale(Vector3.ONE * 2)), "Bake uniform scale")
	check(Terrain.needs_bake(Basis.from_scale(Vector3(1, 2, 1))), "Bake non-uniform scale")
	check(Terrain.needs_bake(Basis.from_scale(Vector3(-1, 1, 1))), "Bake reflection")
	check(Terrain.prepare(null,"bad.glb").has("error"),"Null asset")
	var empty := PackedScene.new()
	var parent := Node3D.new()
	empty.pack(parent)
	check(Terrain.prepare(empty,"bad.glb").has("error"),"Empty asset")
	var source = load("res://examples/Valley128.glb")
	var sample = source.instantiate()
	var part = sample.get_child(0)
	var original_mesh = part.mesh
	var original_material = part.get_active_material(0)
	parent.position = Vector3(15,9,10)
	parent.rotate_y(0.7)
	var nested := Node3D.new()
	parent.add_child(nested)
	nested.owner = parent
	nested.scale = Vector3(1.4,0.5,0.8)
	for i in 2:
		var clone := MeshInstance3D.new()
		clone.mesh = part.mesh
		clone.position.x = 150*i
		clone.set_surface_override_material(0, original_material)
		nested.add_child(clone,true)
		clone.owner = parent
	var pair := PackedScene.new()
	pair.pack(parent)
	var terrain = Terrain.prepare(pair,"two.glb").root
	root.add_child(terrain)
	var parts = Terrain.meshes(terrain)
	check(parts.size()==2 and parts[1].global_transform.is_equal_approx(Terrain.combined(nested.get_child(1))),"Nested transforms and multiple instances")
	check(parts[0].get_surface_override_material(0)==original_material and parts[0].mesh==original_mesh,"Material overrides and mesh reuse")
	var info = Terrain.inspect(terrain)
	check(info.count==2 and info.bounds.size.x>150,"Combined world bounds")
	var body = StaticBody3D.new()
	parts[0].add_child(body)
	body.basis = parts[0].global_basis.inverse()
	var shape = CollisionShape3D.new()
	shape.shape = Collision.shape_for(parts[0])
	body.add_child(shape)
	await physics_frame
	await physics_frame
	var query = PhysicsRayQueryParameters3D.create(Vector3(15,100,10), Vector3(15,-100,10))
	var actual = body.get_world_3d().direct_space_state.intersect_ray(query)
	var sample_hit = Spawn.hit(Spawn.surfaces(terrain),query.from,Vector3.DOWN)
	check(not actual.is_empty() and sample_hit.point.distance_to(actual.position)<0.02,"Scaled collision and surface agree")
	check(not Spawn.safe(Spawn.surfaces(terrain),query.from,25,0.25).is_empty(),"Transformed spawn")
	parts[0].scale=Vector3(1,0,1)
	check(Terrain.inspect(terrain).has("error"),"Invalid zero scale")
	terrain.free()
	sample.free()
	parent.free()
	var path = "res://examples/WithCollision.glb"
	var imported = Terrain.prepare(load(path),path).root
	root.add_child(imported)
	check(Collision.active_layers(imported)==1 and Collision.bodies(Terrain.meshes(imported)[0]).size()==1,"Godot -col preserved")
	imported.free()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30,30)
	var inclined = [[Transform3D(Basis(Vector3.RIGHT,deg_to_rad(50)),Vector3.ZERO),plane.generate_triangle_mesh()]]
	check(Spawn.safe(inclined,Vector3.UP*30,25,0.1).is_empty(),"Reject steep ground")
	check(not Terrain.prepare(source,"bad.txt").has("root"),"Wrong file type")
	print("GEOMETRY_RESULT ",failures)
	quit(1 if failures else 0)
