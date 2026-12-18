extends RefCounted

# tekstur lantai kayu dan cat dinding dibuat langsung oleh kode
static func _texture(planks: bool, base: Color) -> ImageTexture:
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var tones: Array[float] = []
	for i in 32:
		tones.append(rng.randf_range(-0.14, 0.12))
	for y in 256:
		for x in 256:
			var v := rng.randf_range(-0.025, 0.025)
			if planks:
				var row := y / 32
				var joint := (x + row * 97) % 256
				v += tones[(row + (0 if (x + row * 97) % 512 < 256 else 11)) % 32]
				v += 0.035 * sin(x * 0.11 + sin(y * 0.9) * 2.0 + row * 5.0)
				if y % 32 < 2 or joint < 2:
					v -= 0.25
			img.set_pixel(x, y, base.lightened(v) if v > 0 else base.darkened(-v))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func _material(tex: Texture2D, scale: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	m.roughness = rough
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func apply(room: Node) -> void:
	var floor_mat := _material(_texture(true, Color(0.42, 0.25, 0.14)), 0.45, 0.45)
	var wall_mat := _material(_texture(false, Color(0.30, 0.34, 0.45)), 0.6, 0.95)
	var ceil_mat := _material(_texture(false, Color(0.55, 0.53, 0.52)), 0.6, 0.95)
	var trim_mat := _material(_texture(false, Color(0.82, 0.78, 0.72)), 1.0, 0.6)
	for mesh in room.find_children("Object_*", "MeshInstance3D", true, false):
		var n := int(String(mesh.name).get_slice("_", 1))
		if n == 5 or n >= 33:
			mesh.material_override = floor_mat
			mesh.visible = n == 5
		elif n in [7, 9, 15, 17]:
			mesh.material_override = wall_mat
		elif n == 23:
			mesh.material_override = ceil_mat
		else:
			mesh.material_override = trim_mat
