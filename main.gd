extends Control

const Home := preload("res://home.gd")
const Keyboard := preload("res://keyboard.gd")
const Night := preload("res://night.gd")
const UI := preload("res://ui.gd")
const Decor := preload("res://decor.gd")
const Surfaces := preload("res://surfaces.gd")

var URL: String = "data:text/html;charset=utf-8," + Home.HTML.uri_encode()
const TV := Vector2(3.2, 1.8)
const EYE := Vector3(0, -0.2, 4.2)
const FLOOR_Y := -1.5
# ukuran ruangan: lebar 11, panjang 12 (dinding belakang TV di z = -0.5)
const ROOM := Vector3(11.0, 4.6, 12.0)
const WALK_X := 5.1
const WALK_Z := Vector2(0.8, 11.1)
const VIDEO := "var v=document.querySelector('video');if(v){%s}"

var camera: Camera3D
var screen: MeshInstance3D
var tv_material: Material
var black: StandardMaterial3D
var panel: PanelContainer
var power := true
var yaw := 0.0
var pitch := 0.0
var last_uv := Vector2.ZERO
var tv_finger := -1
var look_finger := -1
var move_finger := -1
var move_origin := Vector2.ZERO
var move_vec := Vector2.ZERO
var sitting := true
var legs: Array[Node3D] = []
var slots: Array = [null, null, null, null]
var items: Array[Node3D] = []
var selected := 0
var desktop_mode := false
var auto_scrolling := false
var scroll_time := 0.0
var sofa_model: Node3D
var credits: PanelContainer
var decor: Node3D
var night: Node3D
var full := false
var saved_view: Transform3D
var saved_fov := 70.0
var hidden_ui: Array[CanvasItem] = []
var exit_button: Button
var intro: Tween
var curtain: ColorRect
var muted := false
var keyboard: PanelContainer
var idle := 0.0
var ui: VBoxContainer
var slot_buttons: Array[Button] = []
var take_button: Button
var drop_button: Button
var sit_button: Button
var remote_button: Button
var power_button: Button
var desktop_button: Button
var scroll_button: Button
var mute_button: Button
var tv_status_label: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	camera = Camera3D.new()
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 70
	camera.position = EYE
	add_child(camera)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, 28, 0)
	light.light_energy = 0.25
	light.light_color = Color(0.75, 0.80, 1.0)
	add_child(light)
	night = Night.new()
	add_child(night)
	var tv_screen_pos := _build_room()

	black = StandardMaterial3D.new()
	black.albedo_color = Color.BLACK
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = TV
	screen.mesh = quad
	screen.position = Vector3(0, tv_screen_pos.x, tv_screen_pos.y)
	screen.material_override = black
	add_child(screen)

	_build_items()
	_build_ui()
	_build_credits()
	decor = Decor.new()
	add_child(decor)
	# lampu tidur ikut berganti warna sesuai mode
	for lamp in night.find_children("*", "OmniLight3D", false, false):
		if absf(lamp.position.x) > 1.0:
			decor.lamps.append(lamp)
	decor.set_mood(0)
	_build_mood_button()
	if Engine.has_singleton("GodotWebView"):
		_start_tv()
	_play_intro()

func _mesh_bounds(node: Node, xform: Transform3D, result: Dictionary) -> void:
	var cur := xform
	if node is Node3D:
		cur = xform * node.transform
	if node is MeshInstance3D and node.mesh != null:
		var aabb: AABB = node.mesh.get_aabb()
		for i in 8:
			var pt: Vector3 = cur * aabb.get_endpoint(i)
			if not result["init"]:
				result["min"] = pt
				result["max"] = pt
				result["init"] = true
			else:
				result["min"] = result["min"].min(pt)
				result["max"] = result["max"].max(pt)
	for child in node.get_children():
		_mesh_bounds(child, cur, result)

func _place_model(path: String, target_span: float, axis: String, pos: Vector3, rot_deg_y := 0.0, align_bottom := true, parent: Node = null) -> Node3D:
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var wrapper := Node3D.new()
	wrapper.position = pos
	var model := packed.instantiate() as Node3D
	model.rotation_degrees.y = rot_deg_y
	wrapper.add_child(model)

	var bounds := {"init": false, "min": Vector3.ZERO, "max": Vector3.ZERO}
	_mesh_bounds(model, Transform3D.IDENTITY, bounds)
	if bounds["init"]:
		var mn: Vector3 = bounds["min"]
		var mx: Vector3 = bounds["max"]
		var sz: Vector3 = mx - mn
		var ref_len: float = sz.x
		match axis:
			"y": ref_len = sz.y
			"z": ref_len = sz.z
		if ref_len > 0.0001:
			var s := target_span / ref_len
			model.scale = Vector3.ONE * s
			var cx := (mn.x + mx.x) * 0.5 * s
			var cz := (mn.z + mx.z) * 0.5 * s
			var cy := mn.y * s if align_bottom else (mn.y + mx.y) * 0.5 * s
			model.position = Vector3(-cx, -cy, -cz)

	(parent if parent else self).add_child(wrapper)
	return wrapper

# pasang model dengan ukuran (lebar, tinggi, dalam) yang ditentukan, alas di pos
func _fit_model(path: String, dim: Vector3, pos: Vector3, rot_deg_y := 0.0) -> Node3D:
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var wrapper := Node3D.new()
	var model := packed.instantiate() as Node3D
	model.rotation_degrees.y = rot_deg_y
	wrapper.add_child(model)
	var bounds := {"init": false, "min": Vector3.ZERO, "max": Vector3.ZERO}
	_mesh_bounds(model, Transform3D.IDENTITY, bounds)
	var mn: Vector3 = bounds["min"]
	var mx: Vector3 = bounds["max"]
	model.position = -Vector3((mn.x + mx.x) * 0.5, mn.y, (mn.z + mx.z) * 0.5)
	wrapper.scale = dim / (mx - mn)
	wrapper.position = pos
	add_child(wrapper)
	return wrapper

# tinggi permukaan di bawah titik (x, z): sofa atau lantai
func _surface_y(x: float, z: float) -> float:
	var top := FLOOR_Y + 0.02
	if sofa_model == null:
		return top
	var nodes: Array[Node] = [sofa_model]
	while not nodes.is_empty():
		var node: Node = nodes.pop_back()
		nodes.append_array(node.get_children())
		if node is MeshInstance3D:
			var faces: PackedVector3Array = node.mesh.get_faces()
			var t: Transform3D = node.global_transform
			for i in range(0, faces.size(), 3):
				var hit = Geometry3D.ray_intersects_triangle(Vector3(x, 1.0, z), Vector3.DOWN, t * faces[i], t * faces[i + 1], t * faces[i + 2])
				if hit != null:
					top = maxf(top, hit.y)
	return top

func _capsule(radius: float, height: float, pos: Vector3, tilt: float, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	node.material_override = material
	node.position = pos
	node.rotation.x = tilt
	add_child(node)
	return node

func _build_room() -> Vector2:
	var jeans := Color(0.15, 0.25, 0.45)
	# model ruangan aslinya 8 x 4,04 x 8 meter (dinding), diskalakan ke ROOM
	var packed := load("res://assets/room.glb") as PackedScene
	if packed != null:
		var room := packed.instantiate() as Node3D
		var holder := Node3D.new()
		holder.scale = Vector3(ROOM.x / 8.0, ROOM.y / 4.04, ROOM.z / 8.0)
		holder.position = Vector3(0, FLOOR_Y - 0.02, -0.5 + ROOM.z * 0.5)
		holder.add_child(room)
		add_child(holder)
		Surfaces.apply(room)
	else:
		_box(Vector3(ROOM.x, 0.2, ROOM.z), Vector3(0, FLOOR_Y - 0.1, 5.5), Color(0.32, 0.20, 0.12))

	# meja TV
	_fit_model("res://assets/bench.glb", Vector3(3.0, 0.52, 0.65), Vector3(0, FLOOR_Y, 0.0), -90.0)

	# TV (.glb) menghadap +Z menuju kamera
	var tv_node := _place_model("res://assets/tv.glb", 3.46, "x", Vector3(0, FLOOR_Y + 0.52, -0.02), -90.0, true)
	var screen_y := 0.12
	var screen_z := 0.145
	if tv_node != null:
		var tb := {"init": false, "min": Vector3.ZERO, "max": Vector3.ZERO}
		_mesh_bounds(tv_node.get_child(0), Transform3D.IDENTITY, tb)
		if tb["init"]:
			screen_y = tv_node.position.y + (tb["min"].y + tb["max"].y) * 0.5
			screen_z = tv_node.position.z + tb["max"].z + 0.015
	else:
		# fallback jika file .glb gagal dimuat
		_box(Vector3(3.4, 2.0, 0.2), Vector3(0, screen_y, -0.12), Color(0.05, 0.05, 0.05))

	# karpet (.glb) di antara meja TV dan sofa
	_place_model("res://assets/carpet.glb", 3.8, "x", Vector3(0, FLOOR_Y + 0.005, 2.2), 0.0, true)

	# jendela & gorden (.glb) di dinding belakang atas TV
	_place_model("res://assets/window.glb", 1.56, "x", Vector3(0, 1.98, -0.35), 0.0, false)
	_place_model("res://assets/curtains.glb", 2.26, "x", Vector3(0, 1.88, -0.26), 0.0, false)

	# sofa (.glb) menghadap -Z ke arah TV
	var sofa_node := _place_model("res://assets/sofa.glb", 3.15, "x", Vector3(0, FLOOR_Y, 4.35), 180.0, true)
	sofa_model = sofa_node
	if sofa_node == null:
		var sofa_col := Color(0.55, 0.15, 0.15)
		_box(Vector3(3.0, 0.4, 1.2), Vector3(0, -1.3, 4.3), sofa_col)
		_box(Vector3(3.0, 1.2, 0.3), Vector3(0, -0.8, 5.0), sofa_col)
		_box(Vector3(0.3, 0.7, 1.2), Vector3(-1.65, -1.05, 4.3), sofa_col)
		_box(Vector3(0.3, 0.7, 1.2), Vector3(1.65, -1.05, 4.3), sofa_col)

	# kaki pemain: paha, betis, sepatu
	for x in [-0.15, 0.15]:
		legs.append(_capsule(0.085, 0.5, Vector3(x, -0.95, 3.72), PI / 2, jeans))
		legs.append(_capsule(0.075, 0.6, Vector3(x, -1.17, 3.49), 0.0, jeans))
		legs.append(_capsule(0.075, 0.3, Vector3(x, FLOOR_Y + 0.08, 3.41), PI / 2, Color(0.85, 0.83, 0.8)))
	return Vector2(screen_y, screen_z)

func _box(dim: Vector3, pos: Vector3, color: Color, parent: Node = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dim
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	node.material_override = material
	node.position = pos
	(parent if parent else self).add_child(node)
	return node

func _button(text: String, action: Callable, height := 86, font_size := 30) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", font_size)
	button.pressed.connect(action)
	return button

func _build_items() -> void:
	var remote := Node3D.new()
	remote.name = "Remote"
	remote.position = Vector3(0.62, _surface_y(0.62, 4.15) + 0.01, 4.15)
	remote.rotation_degrees.y = -12.0
	var r_model := _place_model("res://assets/remote.glb", 0.42, "z", Vector3.ZERO, 0.0, true, remote)
	if r_model == null:
		_box(Vector3(0.16, 0.07, 0.46), Vector3.ZERO, Color(0.08, 0.08, 0.08), remote)
		_box(Vector3(0.05, 0.02, 0.05), Vector3(0, 0.045, -0.15), Color.RED, remote)
	add_child(remote)
	items.append(remote)

	var newspaper := Node3D.new()
	newspaper.name = "Koran"
	newspaper.position = Vector3(-0.72, _surface_y(-0.72, 4.15) + 0.01, 4.15)
	newspaper.rotation_degrees.y = 18.0
	var n_model := _place_model("res://assets/newspaper.glb", 0.50, "x", Vector3.ZERO, 0.0, true, newspaper)
	if n_model != null:
		add_child(newspaper)
		items.append(newspaper)
	else:
		newspaper.queue_free()

func _build_ui() -> void:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_END
	column.theme = UI.make()
	add_child(column)
	ui = column

	# Panel Remote TV
	panel = PanelContainer.new()
	var panel_col := VBoxContainer.new()
	panel.add_child(panel_col)

	var header := HBoxContainer.new()
	panel_col.add_child(header)
	tv_status_label = Label.new()
	tv_status_label.text = "Remote TV • Nyala"
	tv_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv_status_label.add_theme_font_size_override("font_size", 28)
	tv_status_label.add_theme_color_override("font_color", Color(0.86, 0.90, 0.98))
	header.add_child(tv_status_label)
	var close_panel := _button("✕", func(): panel.visible = false, 60, 28)
	close_panel.custom_minimum_size = Vector2(72, 60)
	close_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	UI.apply_button(close_panel, UI.ACCENT_SUBTLE, UI.ACCENT_DANGER, 14)
	header.add_child(close_panel)

	var grid := GridContainer.new()
	grid.columns = 3
	panel_col.add_child(grid)

	power_button = _button("Power", _power, 82, 28)
	UI.apply_button(power_button, UI.ACCENT_DANGER, UI.ACCENT_DANGER_PRESS, 16)
	grid.add_child(power_button)
	grid.add_child(_button("Layar Penuh", _fullscreen, 82, 28))
	grid.add_child(_button("Home", _home, 82, 28))
	grid.add_child(_button("Kembali", _js.bind("history.back()"), 82, 28))

	grid.add_child(_button("-10 dtk", _video.bind("v.currentTime-=10"), 82, 28))
	var play_btn := _button("Play / Jeda", _video.bind("v.paused?v.play():v.pause()"), 82, 28)
	UI.apply_button(play_btn, UI.ACCENT_PRIMARY, UI.ACCENT_PRIMARY_PRESS, 16)
	grid.add_child(play_btn)
	grid.add_child(_button("+10 dtk", _video.bind("v.currentTime+=10"), 82, 28))

	grid.add_child(_button("Vol −", _volume.bind(-1), 82, 28))
	mute_button = _button("Bisu", _volume.bind(0), 82, 28)
	mute_button.toggle_mode = true
	grid.add_child(mute_button)
	grid.add_child(_button("Vol +", _volume.bind(1), 82, 28))

	grid.add_child(_button("Scroll ↑", _js.bind("window.scrollBy(0,-300)"), 82, 26))
	grid.add_child(_button("Muat Ulang", _reload, 82, 26))
	grid.add_child(_button("Scroll ↓", _js.bind("window.scrollBy(0,300)"), 82, 26))

	var kb_btn := _button("Keyboard", _toggle_keyboard, 82, 28)
	UI.apply_button(kb_btn, UI.ACCENT_SUCCESS, UI.ACCENT_SUCCESS_PRESS, 16)
	grid.add_child(kb_btn)
	scroll_button = _button("Auto Scroll", _auto_scroll, 82, 26)
	scroll_button.toggle_mode = true
	grid.add_child(scroll_button)
	desktop_button = _button("Desktop", _desktop, 82, 26)
	desktop_button.toggle_mode = true
	grid.add_child(desktop_button)

	panel.visible = false
	column.add_child(panel)

	# Keyboard virtual
	keyboard = Keyboard.new()
	keyboard.visible = false
	keyboard.search.connect(_search)
	keyboard.type_in.connect(_type_in)
	column.add_child(keyboard)

	# Baris aksi ringkas (pas untuk layar HP)
	var actions := HBoxContainer.new()
	column.add_child(actions)
	take_button = _button("Ambil", _take, 84, 26)
	drop_button = _button("Drop", _drop, 84, 26)
	sit_button = _button("Berdiri", _toggle_sit, 84, 26)
	remote_button = _button("Remote", _toggle_remote_panel, 84, 26)
	UI.apply_button(remote_button, UI.ACCENT_PRIMARY, UI.ACCENT_PRIMARY_PRESS, 18)
	var zoom_out := _button("−", _zoom.bind(8.0), 84, 34)
	var zoom_in := _button("+", _zoom.bind(-8.0), 84, 34)
	take_button.size_flags_stretch_ratio = 1.25
	drop_button.size_flags_stretch_ratio = 0.9
	sit_button.size_flags_stretch_ratio = 1.0
	remote_button.size_flags_stretch_ratio = 1.15
	zoom_out.size_flags_stretch_ratio = 0.6
	zoom_in.size_flags_stretch_ratio = 0.6
	for b in [take_button, drop_button, sit_button, remote_button, zoom_out, zoom_in]:
		actions.add_child(b)

	# Bar slot barang
	var bar := HBoxContainer.new()
	column.add_child(bar)
	for i in 4:
		var slot := _button(str(i + 1), _select.bind(i), 78, 26)
		slot.toggle_mode = true
		bar.add_child(slot)
		slot_buttons.append(slot)

	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 28)
	_refresh()

func _toggle_remote_panel() -> void:
	keyboard.visible = false
	panel.visible = not panel.visible
	idle = 0.0

func _refresh() -> void:
	for i in 4:
		slot_buttons[i].text = str(i + 1) if slots[i] == null else str(slots[i].name)
		slot_buttons[i].button_pressed = i == selected
	var holding: bool = slots[selected] != null and str(slots[selected].name) == "Remote"
	remote_button.disabled = not holding
	remote_button.visible = holding
	if not holding:
		keyboard.visible = false
		panel.visible = false
	drop_button.disabled = slots[selected] == null
	if tv_status_label != null:
		tv_status_label.text = "Remote TV • " + ("Nyala" if power else "Mati")

func _select(i: int) -> void:
	selected = i
	_refresh()

func _nearest_item() -> Node3D:
	var best: Node3D = null
	var best_distance := 1.85
	var me := Vector2(camera.position.x, camera.position.z)
	for item in items:
		var d := me.distance_to(Vector2(item.position.x, item.position.z))
		if d < best_distance:
			best = item
			best_distance = d
	return best

func _take() -> void:
	var item := _nearest_item()
	var target := selected if slots[selected] == null else slots.find(null)
	if item == null or target == -1:
		return
	items.erase(item)
	remove_child(item)
	slots[target] = item
	selected = target
	_refresh()

func _drop() -> void:
	var item: Node3D = slots[selected]
	if item == null:
		return
	var forward := Vector3(-sin(yaw), 0, -cos(yaw))
	var pos := camera.position + forward * 0.7
	pos.x = clampf(pos.x, -WALK_X, WALK_X)
	pos.z = clampf(pos.z, WALK_Z.x, WALK_Z.y)
	pos.y = _surface_y(pos.x, pos.z) + 0.01
	if Rect2(-0.8, 2.0, 1.6, 0.8).has_point(Vector2(pos.x, pos.z)):
		pos.y = FLOOR_Y + 0.41
	item.position = pos
	item.rotation.y = yaw
	add_child(item)
	items.append(item)
	slots[selected] = null
	_refresh()

func _toggle_sit() -> void:
	if not sitting and Vector2(camera.position.x, camera.position.z).distance_to(Vector2(0, 4.2)) > 1.85:
		return
	sitting = not sitting
	camera.position = EYE if sitting else Vector3(camera.position.x, 0.25, 3.2)
	sit_button.text = "Berdiri" if sitting else "Duduk"
	for leg in legs:
		leg.visible = sitting
	move_vec = Vector2.ZERO
	move_finger = -1
	queue_redraw()

func _blocked(x: float, z: float) -> bool:
	for area in Decor.BLOCKS:
		if area.has_point(Vector2(x, z)):
			return true
	return Rect2(-1.75, 3.60, 3.50, 1.50).has_point(Vector2(x, z))

func _process(delta: float) -> void:
	decor.tv_on = power
	if panel.visible or keyboard.visible:
		idle = 0.0
	else:
		idle += delta
	ui.modulate.a = move_toward(ui.modulate.a, 0.30 if idle > 10.0 else 1.0, delta * 2.0)

	if auto_scrolling:
		scroll_time += delta
		if scroll_time >= 0.05:
			scroll_time = 0.0
			_js("window.scrollBy(0,3)")

	var nearest := _nearest_item()
	take_button.disabled = nearest == null or not slots.has(null)
	take_button.text = "Ambil " + str(nearest.name) if nearest != null else "Ambil"

	if sitting or move_vec == Vector2.ZERO:
		return
	var step := Vector3(move_vec.x, 0, move_vec.y).rotated(Vector3.UP, yaw) * 2.2 * delta
	var x := clampf(camera.position.x + step.x, -WALK_X, WALK_X)
	var z := clampf(camera.position.z + step.z, WALK_Z.x, WALK_Z.y)
	if not _blocked(x, camera.position.z):
		camera.position.x = x
	if not _blocked(camera.position.x, z):
		camera.position.z = z

func _draw() -> void:
	if move_finger != -1:
		draw_circle(move_origin, 120, Color(1, 1, 1, 0.15))
		draw_circle(move_origin + move_vec * 100, 50, Color(1, 1, 1, 0.5))

func _start_tv() -> void:
	var texture := ExternalTexture.new()
	texture.size = Vector2(960, 540)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded;
uniform samplerExternalOES tv;
void fragment() {
	ALBEDO = pow(texture(tv, UV).rgb, vec3(2.2));
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("tv", texture)
	tv_material = material
	screen.material_override = material
	Engine.get_singleton("GodotWebView").start(URL, texture.get_external_texture_id(), 960, 540)

func _js(code: String) -> void:
	if power and Engine.has_singleton("GodotWebView"):
		Engine.get_singleton("GodotWebView").js(code)

func _video(code: String) -> void:
	_js(VIDEO % code)

func _power() -> void:
	if power:
		_video("v.pause()")
	power = not power
	screen.material_override = (tv_material if tv_material != null else black) if power else black
	if tv_status_label != null:
		tv_status_label.text = "Remote TV • " + ("Nyala" if power else "Mati")

func _reload() -> void:
	if power and Engine.has_singleton("GodotWebView"):
		Engine.get_singleton("GodotWebView").reload()

func _tv_uv(point: Vector2) -> Vector2:
	var from := camera.project_ray_origin(point) - screen.position
	var dir := camera.project_ray_normal(point)
	if dir.z >= 0:
		return Vector2(-1, -1)
	var hit := from + dir * (-from.z / dir.z)
	return Vector2(hit.x / TV.x + 0.5, 0.5 - hit.y / TV.y)

func _send(action: int, uv: Vector2) -> void:
	if power and Engine.has_singleton("GodotWebView"):
		Engine.get_singleton("GodotWebView").touch(action, uv.x, uv.y)

func _inside(uv: Vector2) -> bool:
	return Rect2(0, 0, 1, 1).has_point(uv)

func _unhandled_input(event: InputEvent) -> void:
	# saat layar penuh, sentuhan hanya diteruskan ke TV
	if full and event is InputEventScreenTouch and event.pressed and not _inside(_tv_uv(event.position)):
		return
	if full and event is InputEventScreenDrag and event.index != tv_finger:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			var uv := _tv_uv(event.position)
			if _inside(uv) and tv_finger == -1:
				tv_finger = event.index
				last_uv = uv
				_send(0, uv)
			elif not sitting and move_finger == -1 and event.position.x < size.x * 0.45 and event.position.y > size.y * 0.45:
				move_finger = event.index
				move_origin = event.position
			elif look_finger == -1:
				look_finger = event.index
		elif event.index == tv_finger:
			_send(1, last_uv)
			tv_finger = -1
		elif event.index == move_finger:
			move_finger = -1
			move_vec = Vector2.ZERO
		elif event.index == look_finger:
			look_finger = -1
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == tv_finger:
			var uv := _tv_uv(event.position)
			if _inside(uv):
				last_uv = uv
				_send(2, uv)
		elif event.index == move_finger:
			move_vec = ((event.position - move_origin) / 100.0).limit_length(1.0)
			queue_redraw()
		elif event.index == look_finger:
			yaw = wrapf(yaw - event.relative.x * 0.004, -PI, PI)
			pitch = clampf(pitch - event.relative.y * 0.004, -1.2, 0.8)
			camera.rotation = Vector3(pitch, yaw, 0)

func _input(event: InputEvent) -> void:
	if intro != null and intro.is_running() and event is InputEventScreenTouch and event.pressed:
		intro.custom_step(10.0)
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		idle = 0.0

func _home() -> void:
	if power and Engine.has_singleton("GodotWebView"):
		Engine.get_singleton("GodotWebView").load(URL)

func _toggle_keyboard() -> void:
	panel.visible = false
	keyboard.visible = not keyboard.visible

func _zoom(amount: float) -> void:
	camera.fov = clampf(camera.fov + amount, 30.0, 94.0)

func _volume(direction: int) -> void:
	if direction == 0:
		muted = not muted
	elif direction > 0:
		muted = false
	if mute_button != null:
		mute_button.button_pressed = muted
	if not Engine.has_singleton("GodotWebView"):
		return
	Engine.get_singleton("GodotWebView").volume(direction)
	if direction > 0:
		_video("v.muted=false;v.volume=1")

func _search(text: String) -> void:
	if not power or not Engine.has_singleton("GodotWebView"):
		return
	var tv = Engine.get_singleton("GodotWebView")
	var now: String = tv.current()
	var base := "https://m.youtube.com/results?search_query="
	if now.begins_with("https://www.google."):
		base = "https://www.google.com/search?q="
	tv.load(base + text.uri_encode())

func _type_in(text: String) -> void:
	_js("var e=document.activeElement;if(e&&(e.tagName=='INPUT'||e.tagName=='TEXTAREA')){var p=e.tagName=='INPUT'?HTMLInputElement.prototype:HTMLTextAreaElement.prototype;Object.getOwnPropertyDescriptor(p,'value').set.call(e,%s);e.dispatchEvent(new Event('input',{bubbles:true}))}" % JSON.stringify(text))

func _auto_scroll() -> void:
	auto_scrolling = not auto_scrolling
	if scroll_button != null:
		scroll_button.button_pressed = auto_scrolling

func _desktop() -> void:
	if not power:
		desktop_button.button_pressed = desktop_mode
		return
	desktop_mode = not desktop_mode
	if desktop_button != null:
		desktop_button.button_pressed = desktop_mode
	if not Engine.has_singleton("GodotWebView"):
		return
	Engine.get_singleton("GodotWebView").desktop(desktop_mode)

func _build_credits() -> void:
	var open := _button("Kredit", func(): credits.visible = not credits.visible, 64, 24)
	open.custom_minimum_size = Vector2(130, 64)
	UI.apply_button(open, UI.ACCENT_SUBTLE, UI.BG_PRESSED, 14)
	add_child(open)
	open.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 60)

	credits = PanelContainer.new()
	credits.theme = UI.make()
	credits.visible = false
	var label := Label.new()
	label.text = FileAccess.get_file_as_string("res://kredit.txt")
	label.custom_minimum_size = Vector2(940, 0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 28)
	credits.add_child(label)
	add_child(credits)
	credits.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 40)
	credits.offset_top = 150

func _build_mood_button() -> void:
	var button := _button("Lampu: " + decor.mood_name(), func(): pass, 64, 24)
	button.custom_minimum_size = Vector2(240, 64)
	UI.apply_button(button, UI.ACCENT_SUBTLE, UI.BG_PRESSED, 14)
	button.pressed.connect(func():
		decor.set_mood(decor.mood + 1)
		button.text = "Lampu: " + decor.mood_name())
	add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 60)

# pembuka: layar gelap memudar, kamera terangkat, TV menyala
func _play_intro() -> void:
	curtain = ColorRect.new()
	curtain.color = Color.BLACK
	add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := Label.new()
	title.text = "TV Tengah Malam"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 72)
	curtain.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camera.rotation.x = -0.5
	screen.scale.y = 0.01
	ui.modulate.a = 0.0
	intro = create_tween()
	intro.tween_interval(1.0)
	intro.tween_property(curtain, "modulate:a", 0.0, 1.0)
	intro.parallel().tween_property(camera, "rotation:x", 0.0, 1.8).set_trans(Tween.TRANS_SINE)
	intro.tween_property(screen, "scale:y", 1.0, 0.45).set_trans(Tween.TRANS_BACK)
	intro.tween_callback(curtain.queue_free)

# kamera maju ke TV dan diputar 90 derajat, HP dimiringkan ke kiri
func _fullscreen() -> void:
	if full or intro.is_running():
		return
	full = true
	saved_view = camera.transform
	saved_fov = camera.fov
	move_vec = Vector2.ZERO
	move_finger = -1
	queue_redraw()
	hidden_ui.clear()
	for child in get_children():
		if child is CanvasItem and child.visible:
			child.visible = false
			hidden_ui.append(child)
	camera.fov = 50.0
	var width := maxf(TV.y, TV.x * size.x / size.y) * 1.01
	var distance := width / (2.0 * tan(deg_to_rad(camera.fov * 0.5)))
	camera.position = screen.position + Vector3(0, 0, distance)
	camera.rotation = Vector3(0, 0, PI / 2)

	exit_button = _button("Keluar", _exit_fullscreen, 64, 24)
	exit_button.custom_minimum_size = Vector2(150, 64)
	add_child(exit_button)
	exit_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 30)
	exit_button.modulate.a = 0.6

func _exit_fullscreen() -> void:
	full = false
	exit_button.queue_free()
	camera.transform = saved_view
	camera.fov = saved_fov
	for child in hidden_ui:
		child.visible = true
