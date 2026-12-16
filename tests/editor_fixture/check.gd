@tool
extends EditorPlugin
const ID = "hannes_terrain_toolkit"
const Dock = preload("res://addons/hannes_terrain_toolkit/dock.gd")
const Terrain = preload("res://addons/hannes_terrain_toolkit/terrain.gd")
const Collision = preload("res://addons/hannes_terrain_toolkit/collision.gd")
const Spawn = preload("res://addons/hannes_terrain_toolkit/spawn.gd")
const Play = preload("res://addons/hannes_terrain_toolkit/playtest.gd")
const Dimensions = preload("res://addons/hannes_terrain_toolkit/dimensions.gd")
var failures := 0

func _enter_tree():
	if OS.get_environment("R1_CHECK") != "":
		run.call_deferred()

func check(ok, label):
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		failures += 1

func tool():
	for p in get_tree().root.find_children("*","EditorPlugin",true,false):
		if p.get_script() and p.get_script().resource_path.ends_with("/hannes_terrain_toolkit/plugin.gd"):
			return p
	return null

func frames(n=5):
	for i in n:
		await get_tree().process_frame

func resumed_original(root, initial):
	return root.get_meta(Dimensions.ORIGINAL,Vector3.ZERO).distance_to(initial)<0.03

# Headless tests of native Control layout, not a rendered screenshot.
func visual_layout_checks():
	var probe = Dock.new()
	var host = Control.new()
	EditorInterface.get_base_control().add_child(host)
	host.add_child(probe)
	var scale = EditorInterface.get_editor_scale()
	probe.size = Vector2(313, 720) * scale
	await frames()
	check(not probe.dimensions.get_parent().visible and not probe.source_actions.visible, "R3 idle hides irrelevant cards and actions")
	check(probe.footer.is_ancestor_of(probe.quick) and not probe.scroll.is_ancestor_of(probe.quick) and probe.footer.is_ancestor_of(probe.status), "R3 fixed play and feedback footer")
	check(probe.auto_translate_mode == Node.AUTO_TRANSLATE_MODE_DISABLED, "R3 English translation boundary")
	probe.help.button_pressed = true
	check(probe.help_text.visible, "R3 getting started accessible")
	probe.help.button_pressed = false
	probe.show_source("A very long imported terrain name that must never widen the dock.glb")
	probe.ready_state(false,false,true,false,false,true)
	check(probe.info.tooltip_text.ends_with(".glb") and probe.make_scene.visible and probe.cancel_selection.visible and not probe.quick.disabled, "R3 selected terrain shows actions and full filename tooltip")
	probe.show_terrain("A very long prepared terrain scene name that must never widen the dock.scn", Vector3(100,33.43,100),1,2097152,true,true,"Bounds")
	probe.sync_dimensions(Vector3(100,33.43,100), Vector3(100,33.43,100))
	probe.ready_state(true,true,false,false,false,false)
	check(probe.collision_state.text.contains("ready") and probe.spawn_state.text.contains("placed") and probe.density.visible and probe.mesh_detail.text.contains("2,097,152"), "R3 contextual terrain metadata and dense warning")
	check(probe.info.clip_text and probe.info.tooltip_text.contains("Bounds"), "R3 long names use clipping and full tooltip")
	check(not probe.dimension_note.visible and not probe.discard.visible, "R3 compact unchanged dimensions")
	probe.width.value = 200
	check(probe.dimension_note.visible and probe.discard.visible and not probe.apply.disabled, "R3 pending dimensions expose warning and discard")
	probe.advanced.button_pressed = true
	probe.status.text = "Preparing exact collision. Large terrains may take time."
	probe.ready_state(true,true,false,true,false,false)
	check(probe.busy_bar.custom_minimum_size.y >= 16 * scale - 1 and probe.busy_bar.indeterminate and not probe.busy_bar.show_percentage and probe.quick.text == "Working…", "R4 prominent honest busy feedback")
	for size in [Vector2(313,720), Vector2(260,560)]:
		probe.size = size * scale
		await frames(12)
		var bounds = probe.get_global_rect()
		var play_rect = probe.quick.get_global_rect()
		var scroll_rect = probe.scroll.get_global_rect()
		print("LAYOUT ", size, " actual ", probe.size, " scroll ", scroll_rect.size, " quick ", play_rect.size, " vbar ", probe.scroll.get_v_scroll_bar().visible)
		check(probe.size.x <= size.x*scale + 1 and probe.size.y <= size.y*scale + 1, "R3 narrow dock fits " + str(size))
		check(bounds.encloses(play_rect) and bounds.encloses(probe.status.get_global_rect()) and play_rect.position.y >= scroll_rect.end.y and probe.quick.is_visible_in_tree(), "R3 footer remains in bounds " + str(size))
		check(probe.scroll.get_v_scroll_bar().visible and probe.busy_bar.visible and probe.quick.disabled, "R3 expanded overflow keeps busy feedback " + str(size))
		probe.scroll.scroll_vertical = int(probe.scroll.get_v_scroll_bar().max_value)
		await frames()
		check(probe.quick.get_global_rect().is_equal_approx(play_rect), "R3 footer stable during scroll " + str(size))
	probe.ready_state(true,true,false,false,true,false)
	check(probe.quick.disabled and probe.quick.text.contains("F8") and not probe.busy_bar.visible, "R3 running state stays visible")
	probe.advanced.button_pressed = false
	check(not probe.advanced_content.visible, "R3 advanced collapses again")
	host.queue_free()
	await frames()

func run():
	await frames(24)
	var visible_test := OS.get_environment("R1_CHECK") == "view"
	var main = ProjectSettings.get_setting("application/run/main_scene")
	var actions = InputMap.get_actions()
	if not EditorInterface.is_plugin_enabled(ID):
		EditorInterface.set_plugin_enabled(ID,true)
	await frames()
	check(tool()!=null,"Activated")
	var plugin = tool()
	var ui = plugin.panel
	ui.make_visible()
	check(ui.quick.disabled and not ui.advanced_content.visible and not ui.dimensions.visible,"R2 idle guidance, advanced collapsed")
	await visual_layout_checks()
	plugin.choose("res://missing.glb")
	check(ui.make_scene.disabled,"Rejected missing file")
	var resolution := OS.get_environment("R1_SIZE")
	if resolution.is_empty():
		resolution = "128"
	plugin.choose("res://examples/Valley"+resolution+".glb")
	ui.make_scene.pressed.emit()
	check(plugin.busy and ui.busy_bar.visible and ui.quick.disabled,"R2 busy stage prevents concurrent operations")
	await frames(18)
	var root = plugin.current()
	check(root!=null,"Opened generated terrain")
	var path = root.scene_file_path
	check(Terrain.unique_path(path.get_basename(), "."+path.get_extension())!=path,"No overwrite")
	if int(resolution)>128:
		check(path.ends_with(".scn"),"Dense binary scene")
	var part = Terrain.meshes(root)[0]
	check(part.owner == root and part.get_active_material(0).albedo_texture!=null,"Editable textured mesh")
	ui.layer.value = 4
	ui.mask.value = 3
	ui.collide.pressed.emit()
	await frames()
	var body = Collision.bodies(part)[0]
	check(body.collision_layer==4 and body.collision_mask==3 and body.get_child(0).owner==root,"Collision bits and ownership")
	var manager = plugin.get_undo_redo()
	var undo = manager.get_history_undo_redo(manager.get_object_history_id(root))
	undo.undo()
	check(Collision.bodies(part).is_empty(),"Undo collision")
	undo.redo()
	check(Collision.bodies(part).size()==1,"Redo collision")
	ui.collide.pressed.emit()
	await frames()
	check(Collision.bodies(part).size()==1,"Idempotent collision")
	var manual := StaticBody3D.new()
	manual.collision_layer = 64
	part.add_child(manual)
	ui.mask.value = 6
	ui.collide.pressed.emit()
	await frames()
	check(body.collision_mask==6 and manual.collision_layer==64 and Collision.bodies(part).size()==2,"Manual collision preserved")
	manual.free()
	undo.undo()
	check(body.collision_mask==3,"Undo layer settings")
	ui.automatic.pressed.emit()
	await frames()
	var m = Spawn.marker(root)
	check(m!=null and not ui.play.disabled,"Automatic spawn and play eligibility")
	undo.undo()
	check(Spawn.marker(root)==null,"Undo spawn")
	undo.redo()
	check(Spawn.marker(root)==m,"Redo spawn")
	var box = Terrain.inspect(root).bounds
	var bad = Spawn.locate(root,box,25,0.2,{"origin":Vector3(90,50,0),"direction":Vector3.DOWN})
	check(bad.is_empty(),"Missed ray")
	ui.manual.button_pressed = true
	var camera = EditorInterface.get_editor_viewport_3d().get_camera_3d()
	camera.global_position = Vector3(1,50,1)
	camera.look_at(Vector3(1,0,1),Vector3.FORWARD)
	var event = InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	event.position=camera.get_viewport().get_visible_rect().size/2
	plugin._forward_3d_gui_input(camera,event)
	await frames()
	check(absf(m.position.x-1)<0.02 and Spawn.marker(root)==m,"Manual viewport placement")
	ui.automatic.pressed.emit()
	await frames()
	EditorInterface.save_scene_as(path,false)
	await frames()
	check(FileAccess.file_exists(path),"Editor save")
	var saved = ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
	var reopened = saved.instantiate()
	check(Spawn.marker(reopened)!=null and Collision.active_layers(reopened)==4 and Terrain.meshes(reopened)[0].get_active_material(0).albedo_texture!=null,"Reload mesh, texture, marker and body")
	reopened.free()
	# Preserve the original terrain for the R1 runtime test; the R2 test
	# saves new dimensions to the working terrain file afterwards.
	var snapshot = saved.instantiate()
	var original_path = Terrain.save_new(snapshot,"res://examples/Original"+resolution,true)
	snapshot.free()
	var trial = Play.build(ResourceLoader.load(original_path,"",ResourceLoader.CACHE_MODE_IGNORE),m.global_position,4,box.position.y)
	var play_path = Terrain.save_new(trial,"res://examples/Walk"+resolution)
	trial.free()
	check(not play_path.is_empty(),"Playtest saved")
	print("PATH ",path," ",play_path)
	check(main==ProjectSettings.get_setting("application/run/main_scene") and actions==InputMap.get_actions(),"Main scene and actions unchanged")
	var original = Terrain.inspect(root)
	var initial: Vector3 = original.bounds.size
	var old_transform = part.transform
	var old_mesh = part.mesh
	var old_spawn = m.position
	ui.width.value = initial.x*2
	check(absf(ui.depth.value-initial.z*2)<0.02 and ui.pending(),"R2 linked width and depth")
	ui.lock_ratio.button_pressed = false
	ui.depth.value = initial.z*1.5
	ui.height_percent.value = 50
	check(not ui.apply.disabled and ui.discard.disabled==false,"R2 editable dimensions")
	ui.apply.pressed.emit()
	await frames()
	var scaled = Terrain.inspect(root)
	var expected = Vector3(initial.x*2,initial.y*0.5,initial.z*1.5)
	check(scaled.bounds.size.distance_to(expected)<0.03 and scaled.triangles==original.triangles and part.mesh==old_mesh,"R2 stretched geometry shares source mesh")
	check(absf(scaled.bounds.get_center().x-original.bounds.get_center().x)<0.01 and absf(scaled.bounds.get_center().z-original.bounds.get_center().z)<0.01 and absf(scaled.bounds.position.y-original.bounds.position.y)<0.01,"R2 terrain centre and base fixed")
	check(Collision.bodies(part).is_empty() and Spawn.marker(root)==null and ui.play.disabled,"R2 stale collision and spawn cleared")
	undo.undo()
	await frames()
	check(part.transform.is_equal_approx(old_transform) and Collision.bodies(part)[0]==body and body.owner==root and body.get_child(0).owner==root and Spawn.marker(root)==m and m.position==old_spawn and m.owner==root,"R2 undo restores original geometry and owned physics/spawn")
	undo.redo()
	await frames()
	check(Terrain.inspect(root).bounds.size.distance_to(expected)<0.03 and Collision.bodies(part).is_empty() and Spawn.marker(root)==null,"R2 redo invalidates old physics/spawn")
	ui.reset.pressed.emit()
	check(ui.pending() and ui.target().distance_to(initial)<0.03,"R2 reset to original dimensions")
	ui.apply.pressed.emit()
	await frames()
	check(Terrain.inspect(root).bounds.size.distance_to(initial)<0.03,"R2 reset applied to original bounds")
	undo.undo()
	await frames()
	check(Terrain.inspect(root).bounds.size.distance_to(expected)<0.03,"R2 reset undo")
	ui.reset.pressed.emit()
	ui.discard.pressed.emit()
	check(not ui.pending(),"R2 discard pending dimensions")
	var custom := StaticBody3D.new()
	part.add_child(custom)
	var refused = Dimensions.apply(root,initial,manager)
	check(not refused.is_empty() and Terrain.inspect(root).bounds.size.distance_to(expected)<0.03,"R2 preserve custom collision by refusing resize")
	custom.free()
	ui.collide.pressed.emit()
	await frames()
	ui.automatic.pressed.emit()
	await frames()
	check(Collision.active_layers(root)==4 and Spawn.marker(root)!=null and not ui.play.disabled,"R2 rebuilt exact collision and safe spawn")
	var new_marker = Spawn.marker(root)
	EditorInterface.save_scene_as(path,false)
	await frames()
	var resized_resource = ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
	var resized = resized_resource.instantiate()
	check(Terrain.inspect(resized).bounds.size.distance_to(expected)<0.03 and resumed_original(resized,initial) and Spawn.marker(resized)!=null and Collision.active_layers(resized)==4,"R2 dimensions persist across save and reload")
	resized.free()
	var resized_trial = Play.build(resized_resource,new_marker.global_position,4,scaled.bounds.position.y)
	check(resized_trial.get_node("Walker").scale==Vector3.ONE and is_equal_approx(resized_trial.get_node("Walker/Capsule").shape.height,1.8),"R2 player remains unscaled")
	var resized_path = Terrain.save_new(resized_trial,"res://examples/Scaled"+resolution)
	resized_trial.free()
	check(not resized_path.is_empty(),"R2 scaled standalone playtest saved")
	# Test actual external copy and native import, including a same-name retry.
	var external := OS.get_environment("R2_EXTERNAL")
	if not external.is_empty():
		await plugin.choose(external.get_base_dir().path_join("Invalid.glb"))
		check(not ui.file.has_meta("path") and ui.status.text.contains("valid glTF"),"R2 invalid external file rejected before import")
		var hash := FileAccess.get_sha256(external)
		await plugin.choose(external)
		var imported_path = ui.file.get_meta("path","")
		check(imported_path.begins_with("res://HANNES_Terrains/") and FileAccess.get_sha256(imported_path)==hash and not ui.quick.disabled,"R2 external GLB copied and natively imported")
		await plugin.choose(external)
		var second_path = ui.file.get_meta("path","")
		check(second_path != imported_path and FileAccess.get_sha256(second_path)==hash and FileAccess.get_sha256(external)==hash,"R2 no overwrite and external file unchanged")
		await plugin.choose(imported_path)
		await plugin.generate()
		check(plugin.current()!=null and plugin.current().get_meta("hannes_source")==imported_path,"R2 imported GLB opens as editable terrain")
		await plugin.choose(second_path)
		# Exercise the exact Quick Playtest implementation through generation,
		# collision, automatic spawn, save and the native launch call.
		await plugin.quick_play()
		var quick_root = plugin.current()
		check(quick_root!=null and quick_root.get_meta("hannes_source")==second_path and Collision.active_layers(quick_root)!=0 and Spawn.marker(quick_root)!=null and FileAccess.file_exists(plugin.last_playtest_path),"R2 quick play prepares and saves")
		check(plugin.starting or EditorInterface.is_playing_scene(),"R2 native playtest launch requested")
		check(ui.quick.disabled and ui.play.disabled,"R2 running/starting playtest locks play buttons")
		await get_tree().create_timer(0.5).timeout
		check(EditorInterface.is_playing_scene(),"R2 real Godot running state")
		if EditorInterface.is_playing_scene():
			EditorInterface.stop_playing_scene()
		await frames(20)
		check(not EditorInterface.is_playing_scene() and not ui.quick.disabled,"R2 playtest stop restores action")
		var first_play = plugin.last_playtest_path
		var first_marker = Spawn.marker(quick_root)
		await plugin.quick_play()
		await get_tree().create_timer(0.5).timeout
		check(EditorInterface.is_playing_scene() and plugin.last_playtest_path!=first_play and Spawn.marker(quick_root)==first_marker,"R2 repeated play preserves valid spawn and creates separate scene")
		if EditorInterface.is_playing_scene():
			EditorInterface.stop_playing_scene()
		await frames(20)
		check(main==ProjectSettings.get_setting("application/run/main_scene") and actions==InputMap.get_actions(),"R2 main scene and actions unchanged")
	if visible_test:
		ui.make_visible()
		camera.global_position = Vector3(62,78,87)
		camera.look_at(Vector3.ZERO,Vector3.UP)
		print("VIEW_READY")
		return
	EditorInterface.set_plugin_enabled(ID,false)
	await frames()
	check(tool()==null and not is_instance_valid(ui),"Deactivated and released dock")
	EditorInterface.set_plugin_enabled(ID,true)
	await frames()
	check(tool()!=null,"Re-enabled")
	print("EDITOR_RESULT ",failures)
	get_tree().quit(1 if failures else 0)
