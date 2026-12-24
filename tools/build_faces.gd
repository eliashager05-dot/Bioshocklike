extends SceneTree
## Turns tools/blender/faces.json (written by face.py) into the materials that MaterialLibrary puts on the faces.
## Run: godot --headless --path . -s tools/build_faces.gd   (after the textures have been imported)

const TEXTURES := "res://assets/textures/faces/"


func _init() -> void:
	var library: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/blender/faces.json"))
	for key: String in library:
		var entry: Dictionary = library[key]
		var m := StandardMaterial3D.new()
		m.resource_name = key
		if entry.image:
			m.albedo_texture = load(TEXTURES + entry.image)
		var tint := Color(entry.tint[0], entry.tint[1], entry.tint[2]).linear_to_srgb()
		match key.get_slice("_", 1):
			"skin":
				# Fair skin would burn out in the sun over the city.
				var fair: float = library[key.replace("skin", "hand")].tint[0]
				m.albedo_color = Color.WHITE * lerpf(1.0, 0.74, smoothstep(0.2, 0.55, fair))
				m.albedo_color.a = 1.0
				m.vertex_color_use_as_albedo = true
				m.roughness = 0.52
				m.metallic_specular = 0.42
				m.subsurf_scatter_enabled = true
				m.subsurf_scatter_strength = 0.16
				m.subsurf_scatter_skin_mode = true
			"hair":
				m.albedo_color = tint * lerpf(1.25, 0.8, smoothstep(0.3, 0.8, tint.v))
				m.albedo_color.a = 1.0
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
				m.alpha_hash_scale = 1.4
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				m.roughness = 0.42
				m.anisotropy_enabled = true
				m.anisotropy = 0.55
			"beard":
				m.albedo_color = tint * lerpf(1.0, 0.8, smoothstep(0.3, 0.8, tint.v))
				m.albedo_color.a = 1.0
				m.roughness = 0.6
			"brows", "lashes":
				m.albedo_color = tint if key.begins_with("face_brows") else Color(0.25, 0.2, 0.18)
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				m.roughness = 0.8
			"eye":
				m.albedo_color = Color(0.84, 0.83, 0.82)
				m.roughness = 0.18
			"cornea":
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color = Color(1, 1, 1, 0.03)
				m.roughness = 0.03
				m.metallic_specular = 0.8
			"hand":
				m.albedo_color = tint
				m.roughness = 0.55
				m.normal_enabled = true
				m.normal_scale = 0.25
				m.normal_texture = load("res://assets/textures/leather_normal.png")
				m.uv1_scale = Vector3.ONE * 9.0
				m.subsurf_scatter_enabled = true
				m.subsurf_scatter_strength = 0.12
				m.subsurf_scatter_skin_mode = true
			"teeth":
				m.albedo_color = Color(0.86, 0.82, 0.74)
				m.roughness = 0.3
			"tongue":
				m.roughness = 0.35
		ResourceSaver.save(m, "res://assets/materials/model/%s.tres" % key)
	print("Face materials: ", library.size())
	quit()
