extends Control

const Home := preload("res://home.gd")
var URL: String = "data:text/html;charset=utf-8," + Home.HTML.uri_encode()
const TV := Vector2(3.2, 1.8)
const EYE := Vector3(0, -0.2, 4.2)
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
var items: Array[Node3D] = []  # barang yang ada di dunia
var selected := 0
var desktop_mode := false
const Keyboard := preload("res://keyboard.gd")
const Night := preload("res://night.gd")
var keyboard: PanelContainer
var idle := 0.0
var ui: VBoxContainer
var slot_buttons: Array[Button] = []
var take_button: Button
var drop_button: Button
var sit_button: Button
var remote_button: Button

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	camera = Camera3D.new()
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 70
	camera.position = EYE
	add_child(camera)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, 30, 0)
	light.light_energy = 0.12
	light.light_color = Color(0.5, 0.6, 1.0)
	add_child(light)
	add_child(Night.new())
	_build_room()

	black = StandardMaterial3D.new()
	black.albedo_color = Color.BLACK
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = TV
	screen.mesh = quad
	screen.position.z = 0.01
	screen.material_override = black
	add_child(screen)

	_build_remote_item()
	_build_ui()
	if Engine.has_singleton("GodotWebView"):
		_start_tv()

func _build_room() -> void:
	var wall := Color(0.55, 0.5, 0.45)
	var sofa := Color(0.55, 0.15, 0.15)
	var jeans := Color(0.15, 0.25, 0.45)
	_box(Vector3(8, 0.2, 8), Vector3(0, -1.6, 2.5), Color(0.35, 0.22, 0.12))
	_box(Vector3(8, 4, 0.2), Vector3(0, 0.4, -0.5), wall)
	_box(Vector3(8, 4, 0.2), Vector3(0, 0.4, 6.6), wall)
	_box(Vector3(0.2, 4, 7.2), Vector3(-4, 0.4, 3.0), wall)
	_box(Vector3(0.2, 4, 7.2), Vector3(4, 0.4, 3.0), wall)
	_box(Vector3(3.4, 2.0, 0.2), Vector3(0, 0, -0.12), Color(0.05, 0.05, 0.05))
	_box(Vector3(2.4, 0.5, 0.6), Vector3(0, -1.25, 0), Color(0.25, 0.15, 0.08))
	# sofa
	_box(Vector3(3.0, 0.4, 1.2), Vector3(0, -1.3, 4.3), sofa)
	_box(Vector3(3.0, 1.2, 0.3), Vector3(0, -0.8, 5.0), sofa)
	_box(Vector3(0.3, 0.7, 1.2), Vector3(-1.65, -1.05, 4.3), sofa)
	_box(Vector3(0.3, 0.7, 1.2), Vector3(1.65, -1.05, 4.3), sofa)
	# kaki pemain
	legs.append(_box(Vector3(0.28, 0.22, 1.0), Vector3(-0.22, -0.98, 3.7), jeans))
	legs.append(_box(Vector3(0.28, 0.22, 1.0), Vector3(0.22, -0.98, 3.7), jeans))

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

func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 110)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 38)
	button.pressed.connect(action)
	return button

func _build_remote_item() -> void:
	var remote := Node3D.new()
	remote.name = "Remote"
	remote.position = Vector3(0.7, -1.06, 4.2)
	add_child(remote)
	_box(Vector3(0.16, 0.07, 0.46), Vector3.ZERO, Color(0.08, 0.08, 0.08), remote)
	_box(Vector3(0.05, 0.02, 0.05), Vector3(0, 0.045, -0.15), Color.RED, remote)
	for i in 3:
		_box(Vector3(0.09, 0.02, 0.05), Vector3(0, 0.045, -0.04 + i * 0.09), Color.GRAY, remote)
	items.append(remote)

func _build_ui() -> void:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_END
	column.theme = preload("res://ui.gd").make()
	add_child(column)
	ui = column

	panel = PanelContainer.new()
	var grid := GridContainer.new()
	grid.columns = 3
	panel.add_child(grid)
	var keys := [
		["Power", _power],
		["Auto Scroll", _auto_scroll],
		["Desktop/HP", _desktop],
		["Keyboard", _toggle_keyboard],
		["Home", _home],
		["Kembali", _js.bind("history.back()")],
		["-10 dtk", _video.bind("v.currentTime-=10")],
		["Play/Jeda", _video.bind("v.paused?v.play():v.pause()")],
		["+10 dtk", _video.bind("v.currentTime+=10")],
		["Vol -", _volume.bind(-1)],
		["Bisu", _volume.bind(0)],
		["Vol +", _volume.bind(1)],
		["Atas", _js.bind("window.scrollBy(0,-300)")],
		["Muat ulang", _reload],
		["Bawah", _js.bind("window.scrollBy(0,300)")],
	]
	for key in keys:
		grid.add_child(_button(key[0], key[1]))
	column.add_child(panel)
	keyboard = Keyboard.new()
	keyboard.visible = false
	keyboard.search.connect(_search)
	keyboard.type_in.connect(_type_in)
	column.add_child(keyboard)
	panel.visible = false

	var actions := HBoxContainer.new()
	column.add_child(actions)
	take_button = _button("Ambil", _take)
	drop_button = _button("Drop", _drop)
	sit_button = _button("Berdiri", _toggle_sit)
	remote_button = _button("Remote", func(): panel.visible = not panel.visible)
	for b in [take_button, drop_button, sit_button, remote_button]:
		actions.add_child(b)
	actions.add_child(_button("Zoom -", _zoom.bind(8.0)))
	actions.add_child(_button("Zoom +", _zoom.bind(-8.0)))

	var bar := HBoxContainer.new()
	column.add_child(bar)
	for i in 4:
		var slot := _button("-", _select.bind(i))
		slot.toggle_mode = true
		bar.add_child(slot)
		slot_buttons.append(slot)

	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 30)
	_refresh()

func _refresh() -> void:
	for i in 4:
		slot_buttons[i].text = str(i + 1) if slots[i] == null else str(slots[i].name)
		slot_buttons[i].button_pressed = i == selected
	var holding: bool = slots[selected] != null and str(slots[selected].name) == "Remote"
	remote_button.visible = holding
	if not holding:
		keyboard.visible = false
		panel.visible = false
	drop_button.disabled = slots[selected] == null

func _select(i: int) -> void:
	selected = i
	_refresh()

func _nearest_item() -> Node3D:
	var best: Node3D = null
	var best_distance := 1.8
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
	pos.x = clampf(pos.x, -3.6, 3.6)
	pos.z = clampf(pos.z, 0.6, 6.2)
	# tinggi permukaan: sofa atau lantai
	pos.y = -1.06 if absf(pos.x) < 1.5 and pos.z > 3.7 and pos.z < 4.85 else -1.46
	item.position = pos
	item.rotation.y = yaw
	add_child(item)
	items.append(item)
	slots[selected] = null
	_refresh()

func _toggle_sit() -> void:
	if not sitting and Vector2(camera.position.x, camera.position.z).distance_to(Vector2(0, 4.2)) > 1.8:
		return  # terlalu jauh dari sofa
	sitting = not sitting
	camera.position = EYE if sitting else Vector3(camera.position.x, 0.25, 3.2)
	sit_button.text = "Berdiri" if sitting else "Duduk"
	for leg in legs:
		leg.visible = sitting
	move_vec = Vector2.ZERO
	move_finger = -1
	queue_redraw()

func _blocked(x: float, z: float) -> bool:
	return Rect2(-2.0, 3.55, 4.0, 1.75).has_point(Vector2(x, z))

func _process(delta: float) -> void:
	idle += delta
	ui.modulate.a = move_toward(ui.modulate.a, 0.15 if idle > 10.0 else 1.0, delta * 2.0)
	take_button.disabled = _nearest_item() == null or not slots.has(null)
	if sitting or move_vec == Vector2.ZERO:
		return
	var step := Vector3(move_vec.x, 0, move_vec.y).rotated(Vector3.UP, yaw) * 2.2 * delta
	var x := clampf(camera.position.x + step.x, -3.6, 3.6)
	var z := clampf(camera.position.z + step.z, 0.8, 6.2)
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
	if tv_material == null:
		return
	if power:
		_video("v.pause()")
	power = not power
	screen.material_override = tv_material if power else black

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
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		idle = 0.0

func _home() -> void:
	if power and Engine.has_singleton("GodotWebView"):
		Engine.get_singleton("GodotWebView").load(URL)

func _toggle_keyboard() -> void:
	panel.visible = false
	keyboard.visible = not keyboard.visible

# cari di Google kalau sedang di Google, selain itu di YouTube

func _zoom(amount: float) -> void:
	camera.fov = clampf(camera.fov + amount, 30.0, 94.0)

func _volume(direction: int) -> void:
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

# isi kolom yang sedang disentuh di TV
func _type_in(text: String) -> void:
	_js("var e=document.activeElement;if(e&&(e.tagName=='INPUT'||e.tagName=='TEXTAREA')){var p=e.tagName=='INPUT'?HTMLInputElement.prototype:HTMLTextAreaElement.prototype;Object.getOwnPropertyDescriptor(p,'value').set.call(e,%s);e.dispatchEvent(new Event('input',{bubbles:true}))}" % JSON.stringify(text))

# tekan sekali mulai, tekan lagi berhenti
func _auto_scroll() -> void:
	_js("if(window._as){clearInterval(window._as);window._as=0}else{window._as=setInterval(function(){window.scrollBy(0,2)},30)}")

func _desktop() -> void:
	if not power or not Engine.has_singleton("GodotWebView"):
		return
	desktop_mode = not desktop_mode
	Engine.get_singleton("GodotWebView").desktop(desktop_mode)
