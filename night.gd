extends Node3D

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.02, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.3, 0.55)
	env.ambient_light_energy = 0.35
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

	# lampu tidur di kiri dan kanan TV
	for x in [-2.05, 2.05]:
		_box(Vector3(0.45, 0.6, 0.45), Vector3(x, -1.2, 0), Color(0.2, 0.12, 0.07))
		_box(Vector3(0.06, 0.45, 0.06), Vector3(x, -0.68, 0), Color(0.1, 0.1, 0.1))
		_box(Vector3(0.32, 0.3, 0.32), Vector3(x, -0.33, 0), Color(1.0, 0.65, 0.3), 1.5)
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(x, -0.3, 0.3)
		lamp.light_color = Color(1.0, 0.6, 0.25)
		lamp.light_energy = 1.2
		lamp.omni_range = 3.5
		add_child(lamp)

	# jendela, bulan, dan bintang
	_box(Vector3(2.0, 1.2, 0.04), Vector3(0, 1.9, -0.4), Color(0.03, 0.07, 0.2), 0.6)
	_box(Vector3(0.28, 0.28, 0.02), Vector3(0.55, 2.15, -0.36), Color(0.95, 0.95, 0.8), 1.2)
	for p in [Vector2(-0.7, 2.2), Vector2(-0.3, 1.8), Vector2(0.1, 2.3), Vector2(0.8, 1.6), Vector2(-0.8, 1.5)]:
		_box(Vector3(0.035, 0.035, 0.02), Vector3(p.x, p.y, -0.36), Color.WHITE, 1.0)

func _box(dim: Vector3, pos: Vector3, color: Color, glow := 0.0) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dim
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	node.material_override = material
	node.position = pos
	add_child(node)
