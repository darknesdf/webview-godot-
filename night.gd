extends Node3D

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.025, 0.065)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.36, 0.56)
	env.ambient_light_energy = 0.55
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

	# lampu tidur hangat di kiri dan kanan TV
	for x in [-2.15, 2.15]:
		_box(Vector3(0.42, 0.56, 0.42), Vector3(x, -1.22, 0.05), Color(0.22, 0.13, 0.08))
		_lamp(Vector3(x, -0.94, 0.05))
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(x, -0.32, 0.45)
		lamp.light_color = Color(1.0, 0.68, 0.30)
		lamp.light_energy = 1.4
		lamp.omni_range = 5.5
		add_child(lamp)

	# cahaya lembut supaya bagian belakang ruangan tetap terlihat
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 2.4, 7.5)
	fill.light_color = Color(0.45, 0.55, 1.0)
	fill.light_energy = 0.7
	fill.omni_range = 8.0
	add_child(fill)

	# langit malam, bulan, dan bintang tepat di belakang jendela
	_box(Vector3(1.52, 1.52, 0.03), Vector3(0, 1.98, -0.43), Color(0.03, 0.07, 0.22), 0.75)
	_box(Vector3(0.24, 0.24, 0.02), Vector3(0.40, 2.30, -0.40), Color(0.96, 0.94, 0.80), 1.35)
	for p in [
		Vector2(-0.52, 2.40),
		Vector2(-0.22, 2.02),
		Vector2(0.06, 2.48),
		Vector2(0.54, 1.80),
		Vector2(-0.54, 1.66),
		Vector2(0.18, 1.72),
	]:
		_box(Vector3(0.032, 0.032, 0.02), Vector3(p.x, p.y, -0.40), Color.WHITE, 1.1)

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

func _lamp(pos: Vector3) -> void:
	var model := (load("res://assets/lamp.glb") as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * (0.85 / 119.8)
	model.position = pos + Vector3(0, 5.09 * 0.85 / 119.8, 0)
	add_child(model)
	# kap lampu dibuat menyala
	for part in ["defaultMaterial3", "defaultMaterial6"]:
		var mesh := model.find_child(part, true, false) as MeshInstance3D
		if mesh != null:
			var material := mesh.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
			material.emission_enabled = true
			material.emission = Color(1.0, 0.62, 0.3)
			material.emission_energy_multiplier = 0.8
			mesh.material_override = material
