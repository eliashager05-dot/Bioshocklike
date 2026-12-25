extends Node
## Paints what hangs on the walls: portraits, family pictures, crew photographs and views, all from the game's own
## figures and levels. Writes assets/textures/art/*.jpg; afterwards run the import and bake the levels.
## Run: godot --path . res://tools/paint_pictures.tscn -- <folder with views> [name ...]
## The views come from tests/capture_tour.tscn ("at="): station_front, valley, south, clouds (.jpg).

const OUT := "res://assets/textures/art/"
const UPRIGHT := Vector2i(384, 512)
const WIDE := Vector2i(640, 440)
## Name, figure, face, colour of the clothes, colour of the wall behind, how far the sitter is turned.
const VISITS: Array = [
	["visit_0", "lady", "woman_a", Color(0.42, 0.2, 0.2), Color(0.10, 0.075, 0.05), 18.0], ["visit_1", "man", "man_a", Color(0.3, 0.32, 0.38), Color(0.06, 0.08, 0.075), -16.0],
	["visit_2", "woman", "woman_b", Color(0.3, 0.42, 0.36), Color(0.11, 0.07, 0.055), -20.0], ["visit_3", "worker", "man_b", Color(0.45, 0.36, 0.25), Color(0.07, 0.065, 0.06), 14.0],
	["visit_4", "lady", "woman_c", Color(0.3, 0.28, 0.42), Color(0.09, 0.08, 0.05), -12.0], ["visit_5", "man", "man_c", Color(0.4, 0.24, 0.18), Color(0.05, 0.07, 0.085), 20.0],
	["visit_6", "man", "man_e", Color(0.25, 0.25, 0.25), Color(0.10, 0.06, 0.045), -8.0], ["visit_7", "woman", "woman_d", Color(0.62, 0.55, 0.42), Color(0.055, 0.075, 0.06), 16.0],
	["visit_8", "worker", "man_d", Color(0.28, 0.33, 0.26), Color(0.085, 0.07, 0.055), -18.0], ["visit_9", "lady", "marenholt", Color(0.6, 0.6, 0.62), Color(0.05, 0.055, 0.08), 6.0]]

var stage: SubViewport
var camera: Camera3D
var environment: Environment
var folder := ""


func _ready() -> void:
	var wish := OS.get_cmdline_user_args()
	folder = wish[0]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	stage = SubViewport.new()
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(stage)
	var world := WorldEnvironment.new()
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.6, 0.55, 0.5)
	environment.ambient_light_energy = 0.35
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	world.environment = environment
	stage.add_child(world)
	for l: Array in [[Vector3(-1.8, 2.9, -2.2), 9.0, Color(1.0, 0.88, 0.7)], [Vector3(2.4, 1.6, -1.6), 1.2, Color(0.75, 0.82, 1.0)], [Vector3(0.9, 2.8, 1.8), 5.0, Color(1.0, 0.8, 0.6)]]:
		var light := SpotLight3D.new()
		light.light_color = l[2]
		light.light_energy = l[1]
		light.spot_range = 12.0
		light.spot_angle = 50.0
		light.shadow_enabled = true
		stage.add_child(light)
		light.look_at_from_position(l[0], Vector3(0, 1.4, 0))
	camera = Camera3D.new()
	stage.add_child(camera)
	var wanted := func(key: String) -> bool: return wish.size() < 2 or key in wish
	for v: Array in VISITS:
		if wanted.call(v[0]):
			await _portrait(v[0], v[1], v[2], v[3], v[4], v[5], {})
	if wanted.call("founder"):
		await _portrait("founder", "man", "man_e", Color(0.3, 0.3, 0.32), Color(0.16, 0.16, 0.16), 14.0, {"photo": true, "treatment": 3, "gain": 0.95})
	if wanted.call("jonas"):
		await _portrait("jonas", "boy", "", Color(0.7, 0.7, 0.7), Color(0.2, 0.2, 0.2), -14.0, {"photo": true, "treatment": 3, "gain": 0.95, "hat": false})
	if wanted.call("colleague"):
		await _portrait("colleague", "lady", "marenholt", Color(0.5, 0.5, 0.55), Color(0.16, 0.16, 0.16), 16.0, {"photo": true, "treatment": -1, "gain": 0.95, "hat": false})
	var crew := [["worker", "man_b"], ["man", "man_a"], ["lady", "marenholt"], ["man", "man_c"], ["worker", "man_d"]]
	for year in 3:
		if wanted.call("crew_%d" % year):
			var people := [crew, [["man", "man_d"], ["worker", "man_b"], ["man", "man_a"], ["worker", "quint"], ["lady", "marenholt"]], [["man", "man_c"], ["lady", "marenholt"], ["worker", "man_d"], ["man", "man_e"], ["worker", "man_b"]]][year] as Array
			await _group("crew_%d" % year, people, WIDE, [2, 3, 3][year], {"photo": true, "treatment": 2, "gain": 0.8})
	if wanted.call("crew_3"):
		await _group("crew_3", [["man", "man_a"], ["lady", "marenholt"], ["worker", "man_b"]], UPRIGHT, 0, {"photo": true, "treatment": 2, "gain": 0.8})
	for i in 3:  # The family of house nine; the smaller one wears a mask, as is proper.
		if wanted.call("family_%d" % i):
			await _family("family_%d" % i, i)
	for v: Array in [["valley", {"photo": true, "gain": 1.5, "gamma": 0.9}], ["south", {"photo": true, "gain": 1.1, "gamma": 0.95}], ["station_front", {"photo": true, "gain": 1.6, "gamma": 0.9}], ["clouds", {"gain": 0.9, "gamma": 1.35}]]:
		if wanted.call(v[0]):
			await _finish(v[0], ImageTexture.create_from_image(_view(v[0])), Vector2i(768, 512) if v[0] == "clouds" else WIDE, v[1], [])
	get_tree().quit()


func _view(key: String) -> Image:
	var image := Image.load_from_file(folder.path_join(key + ".jpg"))
	var wide := int(image.get_height() * 1.47)
	return image.get_region(Rect2i((image.get_width() - wide) / 2, 0, wide, image.get_height()))


func _sitter(figure: String, face: String, cloth: Color, hat := true) -> Node3D:
	var model := (load("res://assets/models/citizen_%s.glb" % figure) as PackedScene).instantiate() as Node3D
	stage.add_child(model)
	MaterialLibrary.dress(model)
	if face:
		var own := Face.give(model, load("res://assets/models/faces/%s.glb" % face), hat)
		own.mood = &"stern"
		own.mood_strength = 0.2
	elif not hat and model.find_child("Hat", true, false):
		(model.find_child("Hat", true, false) as Node3D).visible = false
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in node.mesh.get_surface_count():
			if node.mesh.surface_get_material(i) and node.mesh.surface_get_material(i).resource_name in ["linen", "cape"]:
				var own := node.get_active_material(i).duplicate() as BaseMaterial3D
				own.albedo_color *= cloth * 1.25
				node.set_surface_override_material(i, own)
	(model.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("idle")
	return model


## Middle and radius of a face in the picture.
func _spot(at: Vector3) -> Vector4:
	var size := Vector2(stage.size)
	var middle := camera.unproject_position(at) / size
	var right := camera.unproject_position(at + camera.global_basis.x * 0.1) / size
	var up := camera.unproject_position(at + Vector3.UP * 0.128) / size
	return Vector4(middle.x, middle.y, absf(right.x - middle.x), absf(up.y - middle.y))


func _portrait(key: String, figure: String, face: String, cloth: Color, wall: Color, turn: float, look: Dictionary) -> void:
	stage.size = UPRIGHT * 2
	environment.background_color = wall * 2.0
	var model := _sitter(figure, face, cloth, look.get("hat", true))
	model.rotation_degrees.y = turn
	camera.fov = 26.0
	camera.look_at_from_position(Vector3(0, 1.62, -2.05), Vector3(0, 1.56, 0))
	await get_tree().create_timer(1.6).timeout
	await _finish(key, stage.get_texture(), UPRIGHT, look, [_spot(model.basis * Vector3(0, 1.7, -0.1))] if look.get("treatment", 0) >= 0 else [])
	model.free()


func _wall_view(show: bool) -> void:
	var old := stage.get_node_or_null("View")
	if old:
		old.free()
	if not show:
		return
	var quad := MeshInstance3D.new()
	quad.name = "View"
	var mesh := QuadMesh.new()
	mesh.size = Vector2(9.4, 6.4)
	quad.mesh = mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = ImageTexture.create_from_image(_view("station_front"))
	m.albedo_color = Color(1.5, 1.5, 1.5)
	quad.material_override = m
	quad.position = Vector3(0, 1.9, 4.5)
	quad.rotation_degrees.y = 180.0
	stage.add_child(quad)


func _group(key: String, people: Array, size: Vector2i, gone: int, look: Dictionary) -> void:
	stage.size = size * 2
	_wall_view(true)
	var models: Array[Node3D] = []
	for i in people.size():
		var tone := 0.35 + 0.12 * (i * 2 % 3)
		var model := _sitter(people[i][0], people[i][1], Color(tone, tone, tone))
		model.position = Vector3((i - (people.size() - 1) * 0.5) * 0.62, 0.05 * (i % 2), 0.28 * (i % 2))
		model.rotation_degrees.y = (i - (people.size() - 1) * 0.5) * -5.0
		models.append(model)
	camera.fov = 30.0
	var far := 4.3 if people.size() > 3 else 4.6
	camera.look_at_from_position(Vector3(0, 1.5, -far), Vector3(0, 1.22, 0))
	await get_tree().create_timer(1.6).timeout
	await _finish(key, stage.get_texture(), size, look, [_spot(models[gone].position + Vector3(0, 1.71, -0.08))])
	for model in models:
		model.free()
	_wall_view(false)


func _family(key: String, index: int) -> void:
	stage.size = UPRIGHT * 2
	environment.background_color = [Color(0.10, 0.075, 0.05), Color(0.06, 0.08, 0.075), Color(0.09, 0.06, 0.055)][index] * 2.0
	var mother := _sitter("woman", "woman_b", [Color(0.5, 0.2, 0.2), Color(0.25, 0.3, 0.42), Color(0.3, 0.38, 0.28)][index], false)
	mother.position = Vector3(0.2, 0, 0.12)
	mother.rotation_degrees.y = -8.0
	var boy := _sitter("boy", "", Color(0.6, 0.55, 0.48), index == 1)
	boy.scale = Vector3.ONE * (0.68 + 0.05 * index)
	boy.position = Vector3(-0.22, 0, -0.16)
	boy.rotation_degrees.y = 10.0
	camera.fov = 32.0
	camera.look_at_from_position(Vector3(0, 1.5, -2.5), Vector3(0, 1.3, 0))
	await get_tree().create_timer(1.6).timeout
	await _finish(key, stage.get_texture(), UPRIGHT, {"treatment": 1}, [_spot(mother.position + Vector3(0, 1.71, -0.08))])
	mother.free()
	boy.free()


func _finish(key: String, picture: Texture2D, size: Vector2i, look: Dictionary, faces: Array) -> void:
	var easel := SubViewport.new()
	easel.size = size
	easel.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(easel)
	var canvas := ColorRect.new()
	canvas.size = size
	var m := ShaderMaterial.new()
	m.shader = load("res://tools/art.gdshader")
	m.set_shader_parameter("picture", picture)
	m.set_shader_parameter("size", Vector2(size))
	var spots := PackedVector4Array()
	spots.resize(6)
	for i in faces.size():
		spots[i] = faces[i]
	m.set_shader_parameter("faces", spots)
	for name_: String in ["photo", "treatment", "gain", "gamma"]:
		if name_ in look:
			m.set_shader_parameter(name_, look[name_])
	canvas.material = m
	easel.add_child(canvas)
	for i in 3:
		await RenderingServer.frame_post_draw
	easel.get_texture().get_image().save_jpg(ProjectSettings.globalize_path(OUT + key + ".jpg"), 0.92)
	print("painted ", key)
	easel.free()
