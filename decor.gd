extends Node3D

const Y := -1.5
const MOODS := [
	["Hangat", Color(1.0, 0.55, 0.22), 1.0],
	["Ungu", Color(0.65, 0.3, 1.0), 0.8],
	["Biru", Color(0.2, 0.55, 1.0), 0.8],
	["Bioskop", Color(0.9, 0.25, 0.15), 0.25],
]
# area yang tidak bisa dilewati (x, z)
const BLOCKS: Array[Rect2] = [
	Rect2(-1.0, 1.85, 2.0, 1.1), Rect2(4.6, 2.2, 0.9, 2.6),
	Rect2(-5.0, 8.4, 1.6, 1.4), Rect2(-3.2, 9.6, 1.6, 1.4),
]

var mood := 0
var lamps: Array = []
var led: StandardMaterial3D
var led_light: OmniLight3D
var ceiling_light: OmniLight3D
var tv_light: OmniLight3D
var clock: Label3D
var tv_on := false
var time := 0.0

func _ready() -> void:
	_tv_area()
	_table()
	_shelf()
	_plant(Vector3(-4.6, Y, 0.3))
	_plant(Vector3(4.6, Y, 0.3))
	_plant(Vector3(4.8, Y, 10.8))
	_walls()
	_back_corner()
	set_mood(0)

func mat(color: Color, rough := 0.8, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m

func part(mesh: Mesh, pos: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	add_child(node)
	return node

func box(dim: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dim
	return part(mesh, pos, material)

func cyl(top: float, bottom: float, height: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 16
	return part(mesh, pos, material)

func ball(radius: float, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	return part(mesh, pos, material)

func light(pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	add_child(l)
	return l

func _tv_area() -> void:
	# lampu LED di belakang TV dan pantulan cahaya layar
	led = mat(Color.WHITE, 0.5, 1.6)
	box(Vector3(3.74, 0.06, 0.04), Vector3(0, 1.33, -0.4), led)
	for x in [-1.85, 1.85]:
		box(Vector3(0.06, 2.1, 0.04), Vector3(x, 0.28, -0.4), led)
	led_light = light(Vector3(0, 1.6, -0.15), Color.WHITE, 2.2, 3.5)
	tv_light = light(Vector3(0, 0.1, 1.1), Color(0.55, 0.7, 1.0), 0.0, 5.0)
	# panel kayu di dinding TV
	var wood := mat(Color(0.2, 0.11, 0.07), 0.7)
	for i in 8:
		for side in [-1, 1]:
			box(Vector3(0.09, 4.5, 0.07), Vector3(side * (2.55 + i * 0.2), 0.75, -0.42), wood)

func _table() -> void:
	var wood := mat(Color(0.32, 0.18, 0.09), 0.45)
	var dark := mat(Color(0.05, 0.05, 0.06), 0.4)
	box(Vector3(1.6, 0.08, 0.8), Vector3(0, Y + 0.36, 2.4), wood)
	for x in [-0.72, 0.72]:
		for z in [-0.32, 0.32]:
			box(Vector3(0.07, 0.32, 0.07), Vector3(x, Y + 0.16, 2.4 + z), dark)
	# gelas, mangkuk popcorn, buku
	cyl(0.08, 0.06, 0.16, Vector3(-0.45, Y + 0.48, 2.3), mat(Color(0.8, 0.2, 0.2), 0.3))
	cyl(0.2, 0.12, 0.14, Vector3(0.35, Y + 0.47, 2.45), mat(Color(0.85, 0.85, 0.9), 0.3))
	var corn := mat(Color(1.0, 0.85, 0.45))
	for i in 24:
		var a := i * 2.4
		var r := 0.15 * sqrt(i / 24.0)
		ball(0.04, Vector3(0.35 + cos(a) * r, Y + 0.56 - r * 0.2, 2.45 + sin(a) * r), corn)
	box(Vector3(0.34, 0.05, 0.24), Vector3(-0.05, Y + 0.43, 2.55), mat(Color(0.15, 0.3, 0.55)))

func _shelf() -> void:
	var wood := mat(Color(0.24, 0.13, 0.07), 0.6)
	for z in [2.35, 4.65]:
		box(Vector3(0.45, 2.4, 0.08), Vector3(5.15, Y + 1.2, z), wood)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for level in 4:
		var y := Y + 0.1 + level * 0.75
		box(Vector3(0.45, 0.06, 2.3), Vector3(5.15, y, 3.5), wood)
		if level == 3:
			break
		var z := 2.45
		while z < 4.4:
			var w := rng.randf_range(0.06, 0.13)
			var h := rng.randf_range(0.36, 0.58)
			box(Vector3(0.3, h, w), Vector3(5.12, y + 0.03 + h * 0.5, z + w * 0.5), mat(Color.from_hsv(rng.randf(), 0.6, 0.55)))
			z += w + (0.18 if rng.randf() < 0.08 else 0.008)
	ball(0.16, Vector3(5.12, Y + 2.57, 3.0), mat(Color(1.0, 0.75, 0.4), 0.5, 1.2))

func _plant(pos: Vector3) -> void:
	cyl(0.26, 0.19, 0.45, pos + Vector3(0, 0.22, 0), mat(Color(0.65, 0.32, 0.2)))
	var greens := [mat(Color(0.1, 0.38, 0.17)), mat(Color(0.16, 0.5, 0.22))]
	for i in 18:
		var a := i * 2.4
		var leaf := ball(0.17, pos + Vector3(cos(a) * 0.24, 0.6 + i * 0.05, sin(a) * 0.24), greens[i % 2])
		leaf.scale = Vector3(1.0, 0.35, 0.65)
		leaf.rotation = Vector3(0.5 * sin(a), -a, 0.45)

func _art(pos: Vector3, rot_y: float, sky: Color, sun: Color) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	add_child(root)
	var pieces := [
		[Vector3(1.5, 1.05, 0.06), Vector3.ZERO, mat(Color(0.08, 0.06, 0.05))],
		[Vector3(1.34, 0.9, 0.02), Vector3(0, 0, 0.035), mat(sky, 0.9, 0.25)],
		[Vector3(0.3, 0.3, 0.01), Vector3(0.3, 0.14, 0.05), mat(sun, 0.9, 0.6)],
		[Vector3(1.34, 0.28, 0.01), Vector3(0, -0.31, 0.052), mat(sky.darkened(0.65))],
	]
	for p in pieces:
		var node := box(p[0], p[1], p[2])
		remove_child(node)
		root.add_child(node)

func _walls() -> void:
	_art(Vector3(-5.38, 0.6, 3.0), PI / 2, Color(0.75, 0.3, 0.35), Color(1.0, 0.8, 0.4))
	_art(Vector3(-5.38, 0.6, 6.0), PI / 2, Color(0.15, 0.3, 0.55), Color(0.95, 0.95, 0.85))
	_art(Vector3(5.38, 0.6, 7.0), -PI / 2, Color(0.15, 0.45, 0.42), Color(1.0, 0.6, 0.35))
	_art(Vector3(-2.0, 0.6, 11.42), PI, Color(0.3, 0.2, 0.5), Color(1.0, 0.75, 0.6))
	# pintu
	box(Vector3(1.4, 3.0, 0.08), Vector3(2.5, Y + 1.5, 11.43), mat(Color(0.28, 0.16, 0.1), 0.5))
	ball(0.07, Vector3(2.0, Y + 1.4, 11.35), mat(Color(0.9, 0.7, 0.3), 0.25))
	# lampu gantung
	cyl(0.02, 0.02, 0.5, Vector3(0, 2.82, 4.5), mat(Color(0.1, 0.1, 0.1)))
	cyl(0.15, 0.45, 0.28, Vector3(0, 2.45, 4.5), mat(Color(0.95, 0.8, 0.55), 0.8, 0.5))
	ceiling_light = light(Vector3(0, 2.15, 4.5), Color(1.0, 0.8, 0.55), 0.6, 7.0)
	# jam dinding sesuai jam HP
	var face := cyl(0.34, 0.34, 0.05, Vector3(-1.55, 1.75, -0.38), mat(Color(0.05, 0.05, 0.07)))
	face.rotation.x = PI / 2
	clock = Label3D.new()
	clock.position = Vector3(-1.55, 1.75, -0.34)
	clock.font_size = 72
	clock.pixel_size = 0.0028
	clock.modulate = Color(0.55, 1.0, 0.85)
	add_child(clock)

func _back_corner() -> void:
	for data in [[Vector3(-4.2, Y, 9.1), Color(0.75, 0.35, 0.15)], [Vector3(-2.4, Y, 10.3), Color(0.15, 0.4, 0.45)]]:
		var seat := ball(0.7, data[0] + Vector3(0, 0.3, 0), mat(data[1], 0.95))
		seat.scale = Vector3(1.0, 0.55, 0.95)
	# lampu peri di dinding belakang
	var glow := mat(Color(1.0, 0.78, 0.45), 0.5, 2.0)
	for i in 40:
		var x := -5.0 + i * 10.0 / 39.0
		ball(0.035, Vector3(x, 2.6 - absf(sin(i * PI / 8.0)) * 0.25, 11.38), glow)

func set_mood(index: int) -> void:
	mood = index % MOODS.size()
	var color: Color = MOODS[mood][1]
	led.albedo_color = color
	led.emission = color
	led_light.light_color = color
	ceiling_light.light_energy = 0.6 * MOODS[mood][2]
	ceiling_light.light_color = Color(1.0, 0.8, 0.55).lerp(color, 0.5)
	for lamp in lamps:
		lamp.light_color = color
		lamp.light_energy = 1.3 * MOODS[mood][2]

func mood_name() -> String:
	return MOODS[mood][0]

func _process(delta: float) -> void:
	time += delta
	var flicker := 0.75 + 0.12 * sin(time * 3.1) + 0.08 * sin(time * 7.7)
	tv_light.light_energy = move_toward(tv_light.light_energy, flicker if tv_on else 0.0, delta * 2.0)
	var now := Time.get_time_dict_from_system()
	clock.text = "%02d:%02d" % [now.hour, now.minute]
