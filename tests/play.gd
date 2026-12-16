extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var args := OS.get_cmdline_user_args()
	var demo = load(args[0] if not args.is_empty() else "res://examples/Walk128.tscn").instantiate()
	root.add_child(demo)
	var walker = demo.get_node("Walker")
	var start = walker.position
	for i in 100:
		await physics_frame
	print("Player ",start," settled ",walker.position," grounded ",walker.is_on_floor())
	if not walker.is_on_floor() or absf(walker.position.y-start.y) > 0.5 or not walker.get_node("Eyes").current:
		quit(1)
		return
	var distances := []
	for sprint in [false,true]:
		walker.reset_player()
		key(KEY_SHIFT,sprint)
		key(KEY_W,true)
		for frame in 12:
			await physics_frame
		distances.append(start.z-walker.position.z)
		key(KEY_W,false)
		key(KEY_SHIFT,false)
	print("Walk and sprint ", distances)
	if distances[0] < 0.5 or distances[1] < distances[0]*1.5:
		quit(1)
		return
	walker.reset_player()
	for frame in 40:
		await physics_frame
	var jump = InputEventKey.new()
	jump.physical_keycode = KEY_SPACE
	jump.pressed = true
	walker._unhandled_input(jump)
	for i in 12:
		await physics_frame
	var jumped = walker.position.y > start.y + 0.25
	var mouse = InputEventMouseMotion.new()
	mouse.relative = Vector2(30,40)
	walker._unhandled_input(mouse)
	var looked = not is_zero_approx(walker.rotation.y)
	jump.physical_keycode = KEY_R
	walker._unhandled_input(jump)
	var reset = walker.position.is_equal_approx(start)
	jump.physical_keycode = KEY_ESCAPE
	walker._unhandled_input(jump)
	print("Jump ",jumped," look ",looked," reset ",reset," released ",not walker.captured)
	quit(0 if jumped and looked and reset and not walker.captured else 1)

func key(code: Key, down: bool):
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()
