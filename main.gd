extends Control

const URL := "https://m.youtube.com"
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
var on_tv := false
var last_uv := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	camera = Camera3D.new()
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 55
	camera.position = EYE
	add_child(camera)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, 30, 0)
	add_child(light)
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

	_build_remote()
	if Engine.has_singleton("GodotWebView"):
		_start_tv()

func _build_room() -> void:
	var wall := Color(0.55, 0.5, 0.45)
	var sofa := Color(0.55, 0.15, 0.15)
	var jeans := Color(0.15, 0.25, 0.45)
	_box(Vector3(8, 0.2, 8), Vector3(0, -1.6, 2.5), Color(0.35, 0.22, 0.12))
	_box(Vector3(8, 4, 0.2), Vector3(0, 0.4, -0.5), wall)
	_box(Vector3(3.4, 2.0, 0.2), Vector3(0, 0, -0.12), Color(0.05, 0.05, 0.05))
	_box(Vector3(2.4, 0.5, 0.6), Vector3(0, -1.25, 0), Color(0.25, 0.15, 0.08))
	# sofa
	_box(Vector3(3.0, 0.4, 1.2), Vector3(0, -1.3, 4.3), sofa)
	_box(Vector3(3.0, 1.2, 0.3), Vector3(0, -0.8, 5.0), sofa)
	_box(Vector3(0.3, 0.7, 1.2), Vector3(-1.65, -1.05, 4.3), sofa)
	_box(Vector3(0.3, 0.7, 1.2), Vector3(1.65, -1.05, 4.3), sofa)
	# kaki pemain
	_box(Vector3(0.28, 0.22, 1.0), Vector3(-0.22, -0.98, 3.7), jeans)
	_box(Vector3(0.28, 0.22, 1.0), Vector3(0.22, -0.98, 3.7), jeans)

func _box(dim: Vector3, pos: Vector3, color: Color) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dim
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	node.material_override = material
	node.position = pos
	add_child(node)

func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 110)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 38)
	button.pressed.connect(action)
	return button

func _build_remote() -> void:
	panel = PanelContainer.new()
	var grid := GridContainer.new()
	grid.columns = 3
	panel.add_child(grid)
	var keys := [
		["Power", _power],
		["Home", _js.bind("location.href='%s'" % URL)],
		["Kembali", _js.bind("history.back()")],
		["-10 dtk", _video.bind("v.currentTime-=10")],
		["Play/Jeda", _video.bind("v.paused?v.play():v.pause()")],
		["+10 dtk", _video.bind("v.currentTime+=10")],
		["Vol -", _video.bind("v.muted=false;v.volume=Math.max(0,v.volume-0.1)")],
		["Bisu", _video.bind("v.muted=!v.muted")],
		["Vol +", _video.bind("v.muted=false;v.volume=Math.min(1,v.volume+0.1)")],
		["Atas", _js.bind("window.scrollBy(0,-300)")],
		["Muat ulang", _reload],
		["Bawah", _js.bind("window.scrollBy(0,300)")],
	]
	for key in keys:
		grid.add_child(_button(key[0], key[1]))

	var column := VBoxContainer.new()
	add_child(column)
	column.add_child(_button("Remote", func(): panel.visible = not panel.visible))
	column.add_child(panel)
	panel.visible = false
	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 30)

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
	if event is InputEventScreenTouch and event.index == 0:
		if event.pressed:
			var uv := _tv_uv(event.position)
			on_tv = _inside(uv)
			if on_tv:
				last_uv = uv
				_send(0, uv)
		elif on_tv:
			_send(1, last_uv)
			on_tv = false
	elif event is InputEventScreenDrag and event.index == 0:
		if on_tv:
			var uv := _tv_uv(event.position)
			if _inside(uv):
				last_uv = uv
				_send(2, uv)
		else:
			# menoleh sambil duduk
			yaw = clampf(yaw + event.relative.x * 0.004, -1.2, 1.2)
			pitch = clampf(pitch + event.relative.y * 0.004, -1.1, 0.5)
			camera.rotation = Vector3(pitch, yaw, 0)
