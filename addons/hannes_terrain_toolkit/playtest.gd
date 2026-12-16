@tool
extends RefCounted
const Walker = preload("walker.gd")
const Terrain = preload("terrain.gd")

static func attach(root: Node, child: Node, title: String, owner: Node) -> void:
	child.name = title
	root.add_child(child)
	child.owner = owner

static func build(terrain: PackedScene, spawn: Vector3, layers: int, bottom: float) -> Node3D:
	var root := Node3D.new()
	root.name = "TerrainPlaytest"
	attach(root, terrain.instantiate(), "Terrain", root)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-34,0)
	sun.shadow_enabled = true
	sun.light_energy = 0.62
	attach(root,sun,"Sun",root)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82,0.89,1.0)
	env.ambient_light_energy = 0.24
	world.environment = env
	attach(root,world,"Sky",root)
	var player := CharacterBody3D.new()
	player.position = spawn
	player.collision_layer = 0
	player.collision_mask = layers
	player.floor_snap_length = 0.3
	player.set_meta("reset_below",bottom-10)
	# Embed the controller in the optional scene so removing the plugin is safe.
	var embedded := GDScript.new()
	embedded.source_code = (Walker as Script).source_code
	if embedded.reload() != OK:
		player.free()
		root.free()
		return null
	player.set_script(embedded)
	attach(root,player,"Walker",root)
	var capsule := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.8
	capsule.shape = shape
	capsule.position.y = 0.9
	attach(player,capsule,"Capsule",root)
	var camera := Camera3D.new()
	camera.position.y = 1.62
	camera.far = 4000
	attach(player,camera,"Eyes",root)
	return root
