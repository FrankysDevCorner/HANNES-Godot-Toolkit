@tool
extends EditorPlugin

const Dock = preload("dock.gd")
const Terrain = preload("terrain.gd")
const Collision = preload("collision.gd")
const Spawn = preload("spawn.gd")
const Play = preload("playtest.gd")
const Dimensions = preload("dimensions.gd")
const GLB = preload("glb_import.gd")
const IMPORT_DIR := "res://HANNES_Terrains"

var panel: Dock
var picker: EditorFileDialog
var busy := false
var last_root: Node3D
var last_size := Vector3.ZERO
var new_source := false
var last_running := false
var last_playtest_path := ""
var starting := false
var start_deadline := 0

func _enter_tree() -> void:
	panel = Dock.new()
	add_dock(panel)
	add_tool_menu_item("HANNES Terrain Toolkit", show_panel)
	picker = EditorFileDialog.new()
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.filters = PackedStringArray(["*.glb ; glTF binary terrain"])
	panel.add_child(picker)
	panel.file.pressed.connect(func(): open_picker(FileDialog.ACCESS_FILESYSTEM))
	panel.project_file.pressed.connect(func(): open_picker(FileDialog.ACCESS_RESOURCES))
	picker.file_selected.connect(choose)
	panel.make_scene.pressed.connect(generate)
	panel.cancel_selection.pressed.connect(func():
		clear_selected()
		finish("Selection cleared. Choose a GLB or continue with the open terrain."))
	panel.collide.pressed.connect(prepare_collision)
	panel.automatic.pressed.connect(place)
	panel.manual.toggled.connect(picking)
	panel.play.pressed.connect(play)
	panel.quick.pressed.connect(quick_play)
	panel.apply.pressed.connect(apply_dimensions)
	scene_changed.connect(changed)
	get_undo_redo().history_changed.connect(refresh)
	get_undo_redo().version_changed.connect(refresh)
	set_input_event_forwarding_always_enabled()
	set_process(true)
	refresh.call_deferred()
	show_panel.call_deferred()

func _exit_tree() -> void:
	set_process(false)
	scene_changed.disconnect(changed)
	get_undo_redo().history_changed.disconnect(refresh)
	get_undo_redo().version_changed.disconnect(refresh)
	remove_tool_menu_item("HANNES Terrain Toolkit")
	remove_dock(panel)
	panel.queue_free()
	panel = null

func show_panel() -> void:
	if panel:
		panel.make_visible()

func open_picker(access: int) -> void:
	if busy or EditorInterface.is_playing_scene() or starting:
		return
	picker.access = access
	if access == FileDialog.ACCESS_RESOURCES:
		picker.current_dir = "res://"
	picker.popup_centered_ratio(0.65)

func current() -> Node3D:
	var root := EditorInterface.get_edited_scene_root()
	if root is Node3D and root.has_meta("hannes_source"):
		return root
	return null

func changed(_root: Node) -> void:
	if not panel:
		return
	panel.manual.set_pressed_no_signal(false)
	last_root = null
	if not busy:
		panel.status.text = "Terrain opened. Adjust dimensions or playtest." if current() else "Choose a GLB to begin."
	refresh.call_deferred()

func _process(_delta: float) -> void:
	if not panel:
		return
	var running := EditorInterface.is_playing_scene()
	if starting and (running or Time.get_ticks_msec() >= start_deadline):
		starting = false
		if not running:
			panel.status.text = "Playtest did not start. Check Godot's Output and Debugger."
		refresh()
	if running != last_running:
		last_running = running
		panel.status.text = "Playtest running. Select Input in the game view. F8 stops play." if running else "Playtest stopped. Adjust terrain or play again."
		refresh()

func refresh() -> void:
	if not panel:
		return
	var root := current()
	var active := false
	var playable := false
	panel.show_empty()
	if root:
		var report := Terrain.inspect(root)
		if report.has("error"):
			panel.show_empty(report.error)
		else:
			active = true
			var has_collision := Collision.active_layers(root) != 0
			var has_spawn := Spawn.marker(root) != null
			playable = has_spawn and has_collision
			var s: Vector3 = report.bounds.size
			panel.show_terrain(root.scene_file_path.get_file(), s, report.count, report.triangles, has_collision, has_spawn, "World bounds: " + str(report.bounds))
			if not busy and not new_source and root != last_root:
				for part in Terrain.meshes(root):
					var existing := Collision.bodies(part)
					if not existing.is_empty():
						panel.layer.value = existing[0].collision_layer
						panel.mask.value = existing[0].collision_mask
						break
			if root != last_root or not last_size.is_equal_approx(s):
				panel.sync_dimensions(s, Dimensions.original(root,s))
				last_size = s
			last_root = root
	if new_source:
		panel.show_source(String(panel.file.get_meta("path","")).get_file())
	panel.ready_state(active,playable,panel.file.has_meta("path"),busy,EditorInterface.is_playing_scene() or starting,new_source)

func begin() -> bool:
	if not panel or busy:
		return false
	if EditorInterface.is_playing_scene() or starting:
		panel.status.text = "A playtest is running or starting. Stop it with F8 first."
		refresh()
		return false
	busy = true
	panel.manual.set_pressed_no_signal(false)
	refresh()
	return true

func stage(message: String) -> void:
	if not panel:
		return
	panel.status.text = message
	# Two frames give the dock a chance to draw the actual stage before an
	# engine call blocks the main thread. This is not a percentage estimate.
	await get_tree().process_frame
	await get_tree().process_frame

func finish(message: String) -> void:
	busy = false
	if panel:
		panel.status.text = message
		refresh()

func selected(path: String) -> void:
	panel.file.set_meta("path",path)
	panel.file.text = "Import GLB…"
	panel.file.tooltip_text = path + "\nClick to choose another GLB."
	new_source = true

func clear_selected() -> void:
	if panel.file.has_meta("path"):
		panel.file.remove_meta("path")
	panel.file.tooltip_text = "Select a GLB from any folder."
	new_source = false

func choose(path: String) -> void:
	if busy or EditorInterface.is_playing_scene() or starting:
		return
	if path.get_extension().to_lower() != "glb":
		clear_selected()
		finish("Choose a GLB terrain file.")
		return
	var local := ProjectSettings.localize_path(path)
	if local.begins_with("res://") and imported(local):
		selected(local)
		finish("GLB ready. Open Terrain or start Quick Playtest.")
		return
	if not FileAccess.file_exists(path):
		clear_selected()
		finish("GLB not found. Choose an existing file.")
		return
	if not begin():
		return
	clear_selected()
	var fs := EditorInterface.get_resource_filesystem()
	if not local.begins_with("res://"):
		await stage("Checking and copying GLB into HANNES_Terrains…")
		var validation := GLB.validate(path)
		if not validation.is_empty():
			finish(validation)
			return
		if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(IMPORT_DIR)) != OK:
			finish("Could not create the project terrain folder.")
			return
		var stem := path.get_file().get_basename().validate_filename()
		if stem.is_empty() or stem in [".",".."]:
			stem = "Terrain"
		# Reserve a separate folder so extracted texture names cannot overwrite
		# assets with the same base name from an earlier import.
		var folder := IMPORT_DIR.path_join(stem)
		var serial := 2
		while DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(folder)) or FileAccess.file_exists(folder):
			folder = IMPORT_DIR.path_join("%s_%d" % [stem,serial])
			serial += 1
		if DirAccess.make_dir_absolute(ProjectSettings.globalize_path(folder)) != OK:
			finish("Could not reserve a folder for the GLB.")
			return
		local = folder.path_join(stem+".glb")
		if DirAccess.copy_absolute(path,ProjectSettings.globalize_path(local)) != OK:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(local))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
			finish("Could not copy the GLB. Check disk space and permissions.")
			return
	await stage("Godot is importing the GLB and its textures. Large files may take minutes…")
	# Let any current import finish before requesting a fresh scan.
	var deadline := Time.get_ticks_msec() + 180000
	while fs.is_scanning() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	if fs.is_scanning():
		finish("Godot is still importing. Wait for it to finish, then use Project GLB.")
		return
	fs.scan()
	while Time.get_ticks_msec() < deadline:
		await get_tree().create_timer(0.1).timeout
		if not fs.is_scanning() and imported(local):
			selected(local)
			finish("GLB ready. Open Terrain or start Quick Playtest.")
			return
	finish("Import did not complete. Check Godot's Output; the GLB remains in the project.")

func imported(path: String) -> bool:
	return FileAccess.file_exists(path) and EditorInterface.get_resource_filesystem().get_file_type(path) == "PackedScene" and ResourceLoader.exists(path,"PackedScene")

func generate() -> void:
	if not panel.file.has_meta("path") or not begin():
		return
	var result := await generate_scene()
	finish(result if not result.is_empty() else "Terrain opened. Adjust dimensions or start Quick Playtest.")

func generate_scene() -> String:
	var path: String = panel.file.get_meta("path","")
	if path.is_empty():
		return "Choose a GLB to begin."
	await stage("Creating editable terrain scene…")
	var result := Terrain.prepare(load(path) as PackedScene,path)
	if result.has("error"):
		return result.error
	var root: Node3D = result.root
	var report := Terrain.inspect(root)
	if report.has("error"):
		root.free()
		return report.error
	root.set_meta(Dimensions.ORIGINAL, report.bounds.size)
	await stage("Saving the new terrain scene…")
	var target := Terrain.save_new(root,path.get_basename()+"_Terrain",report.triangles >= 30000)
	root.free()
	if target.is_empty():
		return "Could not write a scene beside this GLB."
	EditorInterface.get_resource_filesystem().update_file(target)
	EditorInterface.open_scene_from_path(target)
	for i in 60:
		await get_tree().process_frame
		if current() and current().scene_file_path == target:
			new_source = false
			clear_selected()
			refresh()
			EditorInterface.set_main_screen_editor("3D")
			return ""
	return "Terrain saved, but Godot did not open it. Open " + target.get_file() + " from FileSystem."

func apply_dimensions() -> void:
	var root := current()
	if not root or new_source or not panel.pending() or not begin():
		return
	var result := Dimensions.apply(root,panel.target(),get_undo_redo())
	if result.is_empty():
		last_root = null
		finish("Dimensions applied. Prepare collision and spawn again, or use Quick Playtest.")
	else:
		finish(result)

func prepare_collision() -> void:
	var root := current()
	if not root or new_source or not begin():
		return
	var result := await collision_step(root)
	finish(result)

func collision_step(root: Node3D) -> String:
	await stage("Preparing exact terrain collision. Dense meshes may temporarily pause Godot…")
	if not is_instance_valid(root) or root != current():
		return "Terrain changed. Open it again."
	return Collision.generate(root,int(panel.layer.value),int(panel.mask.value),get_undo_redo())

func picking(enabled: bool) -> void:
	panel.status.text = "Click the ground in 3D. Escape cancels." if enabled else "Placement cancelled."
	if enabled:
		EditorInterface.set_main_screen_editor("3D")

func _forward_3d_gui_input(camera: Camera3D, event: InputEvent) -> int:
	if not panel or busy or not panel.manual.button_pressed:
		return AFTER_GUI_INPUT_PASS
	if event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed:
		panel.manual.button_pressed = false
		return AFTER_GUI_INPUT_STOP
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not event.alt_pressed:
		place({"origin":camera.project_ray_origin(event.position),"direction":camera.project_ray_normal(event.position)})
		return AFTER_GUI_INPUT_STOP
	return AFTER_GUI_INPUT_PASS

func place(ray := {}) -> void:
	var root := current()
	if not root or new_source or not begin():
		return
	var ok := await spawn_step(root,ray)
	if not ok and not ray.is_empty() and is_instance_valid(root) and root == current():
		panel.manual.set_pressed_no_signal(true)
		finish("No safe ground here. Click a flatter area or press Escape to cancel.")
	else:
		finish("Spawn placed. Save and play when ready." if ok else "No safe ground here. Try a flatter area away from edges.")

func spawn_step(root: Node3D, ray := {}) -> bool:
	await stage("Searching for suitable ground. Building mesh queries on first use…")
	if not is_instance_valid(root) or root != current():
		return false
	var report := Terrain.inspect(root)
	if report.has("error"):
		return false
	var found := Spawn.locate(root,report.bounds,panel.slope.value,panel.gap.value,ray)
	if found.is_empty():
		return false
	Spawn.place(root,found.position,get_undo_redo())
	return true

func valid_spawn(root: Node3D, report: Dictionary) -> bool:
	var m := Spawn.marker(root)
	if not m:
		return false
	var point := m.global_position
	var found := Spawn.safe(Spawn.surfaces(root),Vector3(point.x,report.bounds.end.y+2,point.z),panel.slope.value,0.02)
	return not found.is_empty() and point.y+0.001 >= found.position.y

func play() -> void:
	var root := current()
	if not root or new_source or not begin():
		return
	if panel.pending():
		finish("Apply or discard the dimension changes first.")
		return
	var result := await save_and_launch(root)
	finish(result)

func quick_play() -> void:
	if not begin():
		return
	if new_source or not current():
		var created := await generate_scene()
		if not created.is_empty():
			finish(created)
			return
	var root := current()
	if not root:
		finish("Open a terrain first.")
		return
	if panel.pending():
		finish("Apply or discard the dimension changes first.")
		return
	var collision_result := await collision_step(root)
	if not is_instance_valid(root) or root != current() or Collision.active_layers(root) == 0 or not (collision_result.begins_with("Collision prepared") or collision_result.begins_with("Existing collision kept")):
		finish(collision_result + " Check collision before playing.")
		return
	# Preserve a valid manually placed spawn rather than overwriting it.
	await stage("Checking the spawn point…")
	if not is_instance_valid(root) or root != current():
		finish("Terrain changed. Open it again.")
		return
	var report := Terrain.inspect(root)
	if report.has("error"):
		finish(report.error)
		return
	if not valid_spawn(root,report):
		if not await spawn_step(root):
			finish("No suitable spawn found. Use Advanced Settings to pick a safe point or adjust Max slope.")
			return
	var result := await save_and_launch(root)
	finish(result)

func save_and_launch(root: Node3D) -> String:
	await stage("Validating terrain and spawn before saving…")
	if not is_instance_valid(root) or root != current():
		return "Terrain changed. Open it again."
	var layers := Collision.active_layers(root)
	var report := Terrain.inspect(root)
	if report.has("error"):
		return report.error
	if not layers or not valid_spawn(root,report):
		return "Prepare collision and place a valid spawn before playing."
	var point := Spawn.marker(root).global_position
	await stage("Saving the terrain and creating the standalone playtest…")
	if not is_instance_valid(root) or root != current():
		return "Terrain changed. Open it again."
	if save_terrain(root) != OK:
		return "Could not save this terrain."
	var saved := ResourceLoader.load(root.scene_file_path,"",ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if not saved:
		return "Could not reload the saved terrain."
	var trial := Play.build(saved,point,layers,report.bounds.position.y)
	if not trial:
		return "Could not build the controller."
	var path := Terrain.save_new(trial,root.scene_file_path.get_basename()+"_Playtest")
	trial.free()
	if path.is_empty():
		return "Could not save the playtest."
	EditorInterface.get_resource_filesystem().update_file(path)
	last_playtest_path = path
	await stage("Starting playtest in Godot…")
	if EditorInterface.is_playing_scene():
		return "A game is already running. Stop it with F8, then try again."
	starting = true
	start_deadline = Time.get_ticks_msec() + 15000
	EditorInterface.play_custom_scene(path)
	return "Starting playtest. In the embedded game select Input; F8 stops play."


# The dummy rendering server has no viewport texture for scene thumbnails.
# Normal editor sessions keep Godot's standard save action and its error code.
func save_terrain(root: Node3D) -> Error:
	if DisplayServer.get_name() != "headless":
		return EditorInterface.save_scene()
	var scene := PackedScene.new()
	var result := scene.pack(root)
	if result != OK:
		return result
	result = ResourceSaver.save(scene,root.scene_file_path)
	if result == OK:
		EditorInterface.save_scene_as(root.scene_file_path,false)
	return result
