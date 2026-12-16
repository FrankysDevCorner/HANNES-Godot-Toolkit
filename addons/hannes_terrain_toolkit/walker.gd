extends CharacterBody3D

var home: Transform3D
var captured := false
var previous_mouse := Input.MOUSE_MODE_VISIBLE
var jump_requested := false
var fall_limit := -100.0

func _ready() -> void:
	home = global_transform
	fall_limit = get_meta("reset_below", home.origin.y-100.0)
	previous_mouse = Input.mouse_mode
	capture(true)

func capture(value: bool) -> void:
	captured = value
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if value else Input.MOUSE_MODE_VISIBLE

func _exit_tree() -> void:
	Input.mouse_mode = previous_mouse

func reset_player() -> void:
	global_transform = home
	velocity = Vector3.ZERO
	$Eyes.rotation.x = 0
	jump_requested = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		capture(true)
	if event is InputEventMouseMotion and captured:
		rotate_y(-event.relative.x * 0.0025)
		$Eyes.rotation.x = clampf($Eyes.rotation.x - event.relative.y * 0.0025, -1.5, 1.5)
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE: capture(false)
			KEY_R: reset_player()
			KEY_SPACE: jump_requested = captured

func _physics_process(delta: float) -> void:
	var axis := Vector3.ZERO
	if captured:
		axis.x = float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
		axis.z = float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))
	var speed := 9.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 4.5
	var walk := global_basis * axis.normalized() * speed
	velocity.x = walk.x
	velocity.z = walk.z
	if not is_on_floor():
		velocity.y -= 9.81 * delta
	elif jump_requested:
		velocity.y = 5.2
	jump_requested = false
	move_and_slide()
	if global_position.y < fall_limit:
		reset_player()
