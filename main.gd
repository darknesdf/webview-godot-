extends Control

const URL := "https://m.youtube.com"
const TV := Vector2(3.2, 1.8)

var camera: Camera3D
var screen: MeshInstance3D
var yaw := 0.3
var on_tv := false
var last_uv := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	camera = Camera3D.new()
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 65
	add_child(camera)
	_move_camera()

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, 30, 0)
	add_child(light)

	_box(Vector3(10, 0.2, 10), Vector3(0, -1.6, 0), Color(0.3, 0.3, 0.35))
	_box(Vector3(3.4, 2.0, 0.2), Vector3(0, 0, -0.12), Color(0.05, 0.05, 0.05))
	_box(Vector3(0.3, 2.5, 0.3), Vector3(1.4, -0.3, 1.5), Color.ORANGE)

	screen = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = TV
	screen.mesh = quad
	screen.position.z = 0.01
	add_child(screen)

	var button := Button.new()
	button.text = "Muat ulang TV"
	button.add_theme_font_size_override("font_size", 44)
	add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 80)
	button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	button.pressed.connect(_reload)

	if Engine.has_singleton("GodotWebView"):
		_start_tv()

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
	screen.material_override = material
	Engine.get_singleton("GodotWebView").start(URL, texture.get_external_texture_id(), 960, 540)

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

func _move_camera() -> void:
	var pos := Vector3(sin(yaw) * 5.0, 0.6, cos(yaw) * 5.0)
	camera.look_at_from_position(pos, Vector3.ZERO)

# posisi sentuhan di layar HP -> posisi di permukaan TV (0..1)
func _tv_uv(point: Vector2) -> Vector2:
	var from := camera.project_ray_origin(point) - screen.position
	var dir := camera.project_ray_normal(point)
	if dir.z >= 0:
		return Vector2(-1, -1)
	var hit := from + dir * (-from.z / dir.z)
	return Vector2(hit.x / TV.x + 0.5, 0.5 - hit.y / TV.y)

func _send(action: int, uv: Vector2) -> void:
	if Engine.has_singleton("GodotWebView"):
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
			yaw = clampf(yaw - event.relative.x * 0.005, -1.2, 1.2)
			_move_camera()

func _reload() -> void:
	if Engine.has_singleton("GodotWebView"):
		Engine.get_singleton("GodotWebView").reload()
