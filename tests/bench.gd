extends SceneTree
const Terrain = preload("res://addons/hannes_terrain_toolkit/terrain.gd")
const Collision = preload("res://addons/hannes_terrain_toolkit/collision.gd")
const Spawn = preload("res://addons/hannes_terrain_toolkit/spawn.gd")
func _initialize():
	run.call_deferred()

func run():
	var size := OS.get_cmdline_user_args()[0]
	var path := "res://examples/Valley%s.glb" % size
	var t := Time.get_ticks_usec()
	var source := load(path) as PackedScene
	var ground: Node3D = Terrain.prepare(source,path).root
	root.add_child(ground)
	var info := Terrain.inspect(ground)
	var a := Time.get_ticks_usec()
	var shape := Collision.shape_for(Terrain.meshes(ground)[0])
	var b := Time.get_ticks_usec()
	var found := Spawn.locate(ground,info.bounds,25,0.15)
	var c := Time.get_ticks_usec()
	var again := Spawn.locate(ground,info.bounds,25,0.15)
	var d := Time.get_ticks_usec()
	if shape == null or found.is_empty() or found != again or info.triangles != 2*(int(size)-1)*(int(size)-1):
		quit(1)
		return
	print("BENCH ",size," ",info," prepare_ms=",(a-t)/1000.0," shape_ms=",(b-a)/1000.0," first_pick_ms=",(c-b)/1000.0," repeat_ms=",(d-c)/1000.0," ",found)
	ground.free()
	quit()
