@tool
extends EditorDock

var file: Button
var project_file: Button
var make_scene: Button
var cancel_selection: Button
var collide: Button
var automatic: Button
var manual: Button
var play: Button
var quick: Button
var layer: SpinBox
var mask: SpinBox
var slope: SpinBox
var gap: SpinBox
var width: SpinBox
var depth: SpinBox
var height_percent: SpinBox
var lock_ratio: CheckBox
var apply: Button
var reset: Button
var discard: Button
var dimensions: VBoxContainer
var info: Label
var status: Label
var steps: VBoxContainer
var detail: Label
var mesh_detail: Label
var density: Label
var collision_state: Label
var spawn_state: Label
var source_actions: VBoxContainer
var dimension_note: Label
var scroll: ScrollContainer
var footer: VBoxContainer
var accent: Color
var foreground: Color
var muted: Color
var surface: Color
var outline: Color
var primary: Color
var ui_scale: float
var busy_bar: ProgressBar
var help: Button
var help_text: Label
var advanced: Button
var advanced_content: VBoxContainer
var list: VBoxContainer
var parent_box: Container
var syncing := false
var actual := Vector3.ZERO
var baseline := Vector3.ZERO

func _init() -> void:
	title = "HANNES"
	layout_key = "HannesTerrainToolkit"
	default_slot = DOCK_SLOT_RIGHT_UL
	icon_name = &"MeshInstance3D"
	# Plugin labels stay English, independently of the Godot editor locale.
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	ui_scale = EditorInterface.get_editor_scale()
	var editor := EditorInterface.get_base_control()
	var base := editor.get_theme_color("base_color", "Editor")
	foreground = editor.get_theme_color("font_color", "Label")
	var dark := base.get_luminance() < 0.4
	accent = Color("#a5dec1") if dark else Color("#246445")
	primary = Color("#366d53") if dark else Color("#286347")
	muted = foreground.lerp(base, 0.24)
	surface = base.lerp(Color.WHITE if dark else Color.BLACK, 0.045)
	outline = base.lerp(foreground, 0.16)
	for side in ["left","right","top","bottom"]:
		add_theme_constant_override("margin_" + side, px(7))
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", px(9))
	add_child(outer)
	parent_box = outer
	var brand := HBoxContainer.new()
	brand.add_theme_constant_override("separation", px(9))
	outer.add_child(brand)
	var mark := PanelContainer.new()
	mark.custom_minimum_size = Vector2(px(35), px(35))
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.add_theme_stylebox_override("panel", style(primary, primary, 7, 0))
	brand.add_child(mark)
	var letter := Label.new()
	letter.text = "H"
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	letter.add_theme_font_size_override("font_size", px(21))
	letter.add_theme_color_override("font_color", Color.WHITE)
	mark.add_child(letter)
	var wordmark := VBoxContainer.new()
	wordmark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wordmark.add_theme_constant_override("separation", 0)
	brand.add_child(wordmark)
	parent_box = wordmark
	var name_label := label()
	name_label.text = "HANNES"
	name_label.add_theme_font_size_override("font_size", px(18))
	name_label.add_theme_color_override("font_color", accent)
	var subtitle := label(true)
	subtitle.text = "Terrain Toolkit"
	parent_box = brand
	help = button("?", "Getting started · show the workflow and controls", "")
	help.toggle_mode = true
	help.alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.custom_minimum_size = Vector2(px(30), px(30))
	help.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	outer.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", px(10))
	scroll.add_child(list)
	parent_box = list
	help_text = label(true)
	help_text.text = "1. Export a GLB from HANNES or another terrain tool.
2. Import GLB or choose a project GLB.
3. Open Terrain to adjust dimensions, or choose Quick Playtest.
4. Walk: WASD · Mouse: look · Shift: sprint · Space: jump · R: reset.
Choose Input in Godot’s embedded game. F8 stops play."
	help_text.hide()
	help.toggled.connect(func(open):
		help_text.visible = open
		if open:
			scroll.scroll_vertical = 0)
	var terrain_box := card(list)
	parent_box = terrain_box
	header("Terrain")
	var imports := HFlowContainer.new()
	imports.add_theme_constant_override("h_separation", px(5))
	imports.add_theme_constant_override("v_separation", px(5))
	terrain_box.add_child(imports)
	parent_box = imports
	file = button("Import GLB…", "Select a GLB from any folder. External files are copied into this project.", "Folder")
	project_file = button("Project GLB…", "Select a GLB already imported by Godot.", "")
	for b in [file, project_file]:
		b.custom_minimum_size.x = px(116)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent_box = terrain_box
	terrain_box.add_child(HSeparator.new())
	info = label()
	info.autowrap_mode = TextServer.AUTOWRAP_OFF
	info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.clip_text = true
	detail = label(true)
	mesh_detail = label(true)
	density = label(true)
	density.text = "Dense mesh · processing may take time"
	density.tooltip_text = "Exact collision and saving may take time on dense meshes."
	steps = VBoxContainer.new()
	steps.add_theme_constant_override("separation", px(2))
	terrain_box.add_child(steps)
	parent_box = steps
	collision_state = label()
	spawn_state = label()
	source_actions = VBoxContainer.new()
	source_actions.add_theme_constant_override("separation", px(4))
	terrain_box.add_child(source_actions)
	parent_box = source_actions
	make_scene = button("Open Terrain", "Create a new editable terrain scene with a unique filename.", "PackedScene")
	cancel_selection = button("Clear Selection", "Return to the currently open scene without generating a new one.", "Close")
	show_empty()

	dimensions = card(list)
	parent_box = dimensions
	header("Dimensions")
	width = number("Width", 0.01, 1000000, 0.01, 100, "Terrain width along world X.")
	width.suffix = "m"
	depth = number("Depth", 0.01, 1000000, 0.01, 100, "Terrain depth along world Z.")
	depth.suffix = "m"
	height_percent = number("Height", 0.1, 10000, 0.1, 100, "Height range relative to the original terrain.")
	height_percent.suffix = "%"
	lock_ratio = CheckBox.new()
	lock_ratio.text = "Lock aspect ratio"
	lock_ratio.tooltip_text = "Preserve the current width / depth ratio when resizing."
	lock_ratio.button_pressed = true
	dimensions.add_child(lock_ratio)
	width.value_changed.connect(func(value): coupled(value, true))
	depth.value_changed.connect(func(value): coupled(value, false))
	height_percent.value_changed.connect(func(_value): update_dimension_buttons())
	apply = button("Apply Dimensions", "Resize only the terrain. Rebuild collision and spawn afterwards.", "Reload")
	var edits := HBoxContainer.new()
	edits.add_theme_constant_override("separation", px(4))
	dimensions.add_child(edits)
	parent_box = edits
	reset = button("Reset", "Reset to original dimensions; click Apply Dimensions to confirm.", "Reload")
	discard = button("Discard", "Restore the dimensions of the currently displayed terrain.", "Undo")
	for b in [reset, discard]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.x = px(82)
	discard.pressed.connect(func(): sync_dimensions(actual, baseline))
	reset.pressed.connect(func(): set_fields(baseline.x, baseline.z, 100.0))
	parent_box = dimensions
	dimension_note = label(true)
	dimension_note.text = "Apply clears collision and spawn."
	dimension_note.tooltip_text = "The source GLB stays unchanged. Quick Playtest prepares collision and spawn again."

	var advanced_box := card(list)
	parent_box = advanced_box
	advanced = button("Advanced Settings", "Show individual collision, spawn and play actions.", "GuiTreeArrowRight")
	advanced.toggle_mode = true
	advanced_content = VBoxContainer.new()
	advanced_content.add_theme_constant_override("separation", px(5))
	advanced_box.add_child(advanced_content)
	parent_box = advanced_content
	header("Collision")
	layer = number("Layer", 1, 4294967295, 1, 1, "Decimal bit field. 1 = layer 1, 2 = layer 2, 3 = both.")
	mask = number("Mask", 0, 4294967295, 1, 1, "Bit field of layers detected by the static body.")
	collide = button("Prepare Collision", "Create static collision or update managed layer and mask bits.", "StaticBody3D")
	advanced_content.add_child(HSeparator.new())
	header("Spawn Point")
	slope = number("Max slope",0,45,1,25,"Maximum local ground angle for placement.")
	slope.suffix = "°"
	gap = number("Clearance",0.02,20,0.01,0.15,"Distance above the highest sampled point under the capsule.")
	gap.suffix = "m"
	automatic = button("Find Safe Ground", "Search outwards from the centre for a stable landing.", "Marker3D")
	manual = button("Pick in 3D", "Click the terrain in 3D. Escape cancels.", "ToolSelect")
	manual.toggle_mode = true
	play = button("Save Terrain & Play", "Save and run a separate playtest scene. Main Scene stays unchanged.", "Play")
	advanced_content.hide()
	advanced.toggled.connect(func(open):
		advanced_content.visible = open
		set_icon(advanced, "GuiTreeArrowDown" if open else "GuiTreeArrowRight"))
	# Footer is a sibling of the scrolling content, never a scroll child.
	outer.add_child(HSeparator.new())
	footer = VBoxContainer.new()
	footer.add_theme_constant_override("separation", px(5))
	outer.add_child(footer)
	parent_box = footer
	status = label(true)
	status.text = "Choose a GLB to begin."
	busy_bar = ProgressBar.new()
	busy_bar.indeterminate = true
	busy_bar.show_percentage = false
	busy_bar.custom_minimum_size.y = px(16)
	# Use the native editor ProgressBar theme for familiar, visible feedback.
	busy_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(busy_bar)
	quick = button("Quick Playtest", "Open terrain if needed, prepare collision, check spawn, save and play.", "Play")
	quick.alignment = HORIZONTAL_ALIGNMENT_CENTER
	quick.custom_minimum_size.y = px(38)
	quick.add_theme_font_size_override("font_size", px(15))
	for state in ["normal","hover","pressed","hover_pressed"]:
		var fill := primary
		if state == "hover":
			fill = primary.lightened(0.13)
		elif state != "normal":
			fill = primary.darkened(0.12)
		quick.add_theme_stylebox_override(state, style(fill, fill, 6, 8))
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color","icon_normal_color","icon_hover_color","icon_pressed_color","icon_focus_color"]:
		quick.add_theme_color_override(state, Color.WHITE)
	quick.add_theme_stylebox_override("disabled", style(surface, outline, 6, 8))
	var focus := style(Color.TRANSPARENT, accent, 6, 0)
	focus.draw_center = false
	focus.set_border_width_all(px(2))
	quick.add_theme_stylebox_override("focus", focus)
	ready_state(false,false,false,false,false,false)

func px(value: float) -> int:
	return maxi(1, roundi(value * ui_scale))

func style(fill: Color, edge: Color, radius: int, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(px(1))
	box.set_corner_radius_all(px(radius))
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		box.set_content_margin(side, padding * ui_scale)
	return box

func card(parent: Control) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style(surface, outline, 6, 8))
	parent.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", px(5))
	panel.add_child(content)
	return content

func label(secondary: bool = false) -> Label:
	var item := Label.new()
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if secondary:
		item.add_theme_color_override("font_color", muted)
		item.add_theme_font_size_override("font_size", px(12))
	parent_box.add_child(item)
	return item

func header(caption: String) -> void:
	var heading := label()
	heading.text = caption
	heading.theme_type_variation = "HeaderSmall"
	heading.add_theme_color_override("font_color", accent)

func set_icon(b: Button, symbol: String) -> void:
	var base := EditorInterface.get_base_control()
	if base.has_theme_icon(symbol,"EditorIcons"):
		b.icon = base.get_theme_icon(symbol,"EditorIcons")

func button(caption: String, hint: String, symbol: String) -> Button:
	var b := Button.new()
	b.text = caption
	b.tooltip_text = hint
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = px(28)
	set_icon(b, symbol)
	parent_box.add_child(b)
	return b

func number(caption: String, low: float, high: float, increment: float, initial: float, hint: String) -> SpinBox:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", px(5))
	parent_box.add_child(row)
	var name_label := Label.new()
	name_label.text = caption
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.tooltip_text = hint
	row.add_child(name_label)
	var field := SpinBox.new()
	field.min_value = low
	field.max_value = high
	field.step = increment
	field.value = initial
	field.custom_minimum_size.x = px(108)
	field.tooltip_text = hint
	row.add_child(field)
	return field

func show_empty(message: String = "") -> void:
	info.text = "No terrain selected" if message.is_empty() else "Terrain unavailable"
	info.tooltip_text = message
	detail.text = "Import a GLB to get started." if message.is_empty() else message
	detail.show()
	mesh_detail.hide()
	density.hide()
	steps.hide()

func show_source(filename: String) -> void:
	info.text = filename
	info.tooltip_text = filename
	detail.text = "Selected · open or playtest"
	detail.show()
	mesh_detail.hide()
	density.hide()
	steps.hide()

func group_number(value: int) -> String:
	var digits := str(value)
	var result := ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			result += ","
		result += digits[i]
	return result

func show_terrain(filename: String, size: Vector3, count: int, triangles: int, collision: bool, spawn: bool, bounds_text: String) -> void:
	info.text = filename
	info.tooltip_text = filename + "
" + bounds_text
	detail.text = "%.2f × %.2f m · %.2f m high" % [size.x,size.z,size.y]
	detail.show()
	mesh_detail.text = "%d %s · %s triangles" % [count, "mesh" if count == 1 else "meshes", group_number(triangles)]
	mesh_detail.show()
	density.visible = triangles >= 500000
	collision_state.text = "✓ Collision ready" if collision else "○ Collision needed"
	spawn_state.text = "✓ Spawn placed" if spawn else "○ Spawn needed"
	collision_state.add_theme_color_override("font_color", accent if collision else muted)
	spawn_state.add_theme_color_override("font_color", accent if spawn else muted)
	steps.show()

func set_fields(x: float, z: float, y_percent: float) -> void:
	syncing = true
	width.set_value_no_signal(x)
	depth.set_value_no_signal(z)
	height_percent.set_value_no_signal(y_percent)
	syncing = false
	update_dimension_buttons()

func sync_dimensions(size: Vector3, original: Vector3) -> void:
	actual = size
	baseline = original
	set_fields(size.x, size.z, size.y / original.y * 100.0 if original.y >= 0.00001 else 100.0)

func coupled(value: float, is_width: bool) -> void:
	if syncing:
		return
	if lock_ratio.button_pressed and actual.x > 0 and actual.z > 0:
		if is_width:
			depth.set_value_no_signal(value * actual.z / actual.x)
		else:
			width.set_value_no_signal(value * actual.x / actual.z)
	update_dimension_buttons()

func target() -> Vector3:
	return Vector3(width.value, baseline.y * height_percent.value / 100.0, depth.value)

func pending() -> bool:
	var original_percent := actual.y / baseline.y * 100.0 if baseline.y >= 0.00001 else 100.0
	return absf(width.value-actual.x)>0.0051 or absf(depth.value-actual.z)>0.0051 or (baseline.y>=0.00001 and absf(height_percent.value-original_percent)>0.051)

func update_dimension_buttons() -> void:
	if not apply or not discard:
		return
	apply.disabled = not width.editable or not pending()
	discard.disabled = not width.editable or not pending()
	discard.visible = pending() and width.editable
	dimension_note.visible = pending()

func ready_state(terrain: bool, playable: bool, selected: bool, busy: bool, running: bool, new_source: bool) -> void:
	var available := not busy and not running
	file.disabled = not available
	project_file.disabled = not available
	make_scene.disabled = not available or not selected
	make_scene.visible = selected
	source_actions.visible = selected or new_source
	cancel_selection.visible = new_source
	cancel_selection.disabled = not available
	dimensions.visible = terrain and not new_source
	dimensions.get_parent().visible = dimensions.visible
	for f in [width, depth, height_percent]:
		f.editable = available and terrain
	height_percent.editable = width.editable and baseline.y >= 0.00001
	lock_ratio.disabled = not width.editable
	reset.disabled = not width.editable
	update_dimension_buttons()
	for f in [layer,mask,slope,gap]:
		f.editable = available
	for b in [collide,automatic,manual]:
		b.disabled = not available or not terrain or new_source
	play.disabled = not available or not playable or new_source
	quick.disabled = not available or not (selected or terrain)
	quick.text = "Working…" if busy else ("Playing · F8 to stop" if running else "Quick Playtest")
	play.text = "Playtest Running — F8 to stop" if running else "Save Terrain & Play"
	busy_bar.visible = busy
	status.add_theme_color_override("font_color", foreground if busy else muted)
