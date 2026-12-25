class_name SkylineBuilder
extends LevelBuilder
## Everything the levels in Aurelia share: city materials, evening sky, sea of clouds, lamps, residents,
## street furniture and the distant skyline scene.

const SUN := Vector3(-0.8, 0.56, 0.3)  ## Behind whoever arrives, so it falls down the length of the avenue.
const MOON := Vector3(0.32, 0.62, 0.78)
const SKYLINE := "res://world/skyline.scn"
const CLOUD_NOISE := "res://assets/materials/cloud_noise.tres"

var city_root: Node3D
var cloud_texture: NoiseTexture2D
var world_environment: WorldEnvironment
var moon: DirectionalLight3D
var sun: DirectionalLight3D
var bolt: DirectionalLight3D


func _all_materials() -> void:
	_make_materials()
	_model_materials()
	_city_materials()
	cloud_texture = load(CLOUD_NOISE)


func _skyline(offset := Vector3.ZERO) -> void:
	_add((load(SKYLINE) as PackedScene).instantiate() as Node3D, "Skyline", MeshKit.at(offset), city_root)


## Speaker -> face, mood, hat. Everybody else still wears the evening face.
const FACES := {
	"LADY YSOLDE": ["marenholt", &"stern", false], "LYRA": ["woman_d", &"smile", false], "LUCAN": ["man_c", &"sad", false],
	"CASSIAN": ["man_a", &"sad", false], "CORVIN": ["man_d", &"alarm", false], "FRAU LOBWEIN": ["lobwein", &"smile", false], "PFLAUMENFRAU": ["plum", &"smile", true],
	"OBERGÄRTNER QUINT": ["quint", &"stern", true], "WEINENDER MANN": ["weeper", &"sad", false], "DER MANN AUS NR. 14": ["weeper", &"smile", false],
	"EMPFANGSDAME": ["greeter", &"smile", false], "BEAMTER DER ABGABE": ["clerk", &"stern", false], "ARCHIVAR": ["man_e", &"", false],
	"HERR AM GELÄNDER": ["man_a", &"smile", true], "DAME MIT FEDERHUT": ["woman_a", &"smile", true], "HERR MIT ZYLINDER": ["man_d", &"smile", true],
	"FRAU IN GRAU": ["woman_c", &"sad", true], 
	"KELLNER": ["man_a", &"smile", false], "LEIERKASTENMANN": ["man_c", &"smile", true], "FRAU UNTER DEM BAUM": ["woman_a", &"sad", true],
	"DAME AM TEICH": ["woman_b", &"", true], "SEILBAHNWART": ["man_d", &"", true], "BALLASTWÄRTER": ["man_b", &"stern", true]}

## People without a name of their own take turns. Empty: this one kept the evening face on.
const CROWD := {
	"man": ["man_b", "man_d", "", "man_c", "man_e", "man_a", "", "clerk"], "woman": ["woman_b", "woman_d", "", "woman_a", "woman_c", "", "greeter"],
	"lady": ["woman_c", "", "woman_a", "woman_d", "woman_b"], "woman_sit": ["woman_d", "woman_a", "", "woman_c", "woman_b"]}
var _crowd: Dictionary[String, int] = {}


func _citizen(parent: Node3D, node_name: String, model: String, p: Vector3, yaw: float, tint: Color, speaker: String, lines: PackedStringArray, person: Citizen = null) -> Citizen:
	var node := _add(person if person else Citizen.new(), node_name, MeshKit.at(p, Vector3(0, yaw, 0)), parent) as Citizen
	node.model = load("res://assets/models/%s.glb" % model)
	node.tint = tint
	node.speaker = speaker
	node.lines = lines
	var look: Array = FACES.get(speaker, [])
	var kind := model.trim_prefix("citizen_")
	if look.is_empty() and CROWD.has(kind) and speaker != "BRÜCKENWART":
		_crowd[kind] = _crowd.get(kind, -1) + 1
		var turn: String = CROWD[kind][_crowd[kind] % CROWD[kind].size()]
		if turn:
			look = [turn, [&"smile", &"", &"sad"][_crowd[kind] % 3], true]
	if not look.is_empty():
		node.face = load("res://assets/models/faces/%s.glb" % look[0])
		node.mood = look[1]
		node.hat = look[2]
	var body := _add(AnimatableBody3D.new(), "Body", Transform3D.IDENTITY, node) as AnimatableBody3D
	body.sync_to_physics = false
	body.collision_layer = 1 | 8
	_shape(body, Vector3(0.5, 1.8, 0.5), Vector3(0, 0.9, 0))
	node.interactable = _usable(body, "Ansprechen")
	return node


## Two people on a bench who have run out of things to remember about each other.
func _couple(parent: Node3D, node_name: String, bench: Transform3D, tints: Array, hers: Array, his: Array, chatter: Array = []) -> void:
	var yaw := rad_to_deg(bench.basis.get_euler().y) + 180.0
	var lady := _citizen(parent, node_name + "Her", "citizen_woman_sit", bench * Vector3(0.44, 0.01, 0.02), yaw + 8.0, tints[0], "DAME AUF DER BANK", PackedStringArray(hers))
	lady.pose = "sit"
	lady.chatter = PackedStringArray(chatter)
	if his.is_empty():
		return
	var man := _citizen(parent, node_name + "Him", "citizen_man", bench * Vector3(-0.46, 0.01, 0.02), yaw - 8.0, tints[1], "HERR AUF DER BANK", PackedStringArray(his))
	man.pose = "sit"


func _city_materials() -> void:
	_tinted("marble", "stucco", Color(0.86, 0.79, 0.69))
	_tinted("rose", "stucco", Color(0.86, 0.5, 0.4))
	_tinted("cream", "stucco", Color(0.92, 0.75, 0.52))
	_tinted("paving", "mosaic", Color(0.8, 0.75, 0.68))
	_tinted("mahogany", "wood", Color(1.55, 0.74, 0.46), 1.0)
	_tinted("trim", "stucco", Color(0.9, 0.82, 0.69))
	_tinted("ochre", "stucco", Color(1.05, 0.72, 0.4))
	_tinted("sage", "stucco", Color(0.52, 0.66, 0.55))
	_tinted("bluegrey", "stucco", Color(0.5, 0.58, 0.68))
	_tinted("statue", "stucco", Color(0.78, 0.73, 0.64))
	_tinted("copper", "patina", Color.WHITE)
	_tinted("gold", "brass", Color(1.0, 0.86, 0.6), 1.5)
	_tinted("walnut", "wood", Color(1.25, 0.95, 0.75), 1.0)
	_surface("sailcloth", "linen", 0.17, Color(1.25, 1.08, 0.84))
	_surface("sail_red", "linen", 0.17, Color(0.85, 0.16, 0.13))
	_tinted("paint_red", "wood", Color(0.8, 0.13, 0.09), 0.9, {paint = 0.85, shine = -0.12})
	_tinted("hedge", "hedge", Color(0.72, 0.8, 0.62))
	var plants := ShaderMaterial.new()
	plants.shader = load("res://assets/shaders/foliage.gdshader")
	plants.set_shader_parameter("albedo_map", load("res://assets/textures/foliage_albedo.png"))
	plants.set_shader_parameter("normal_map", load("res://assets/textures/foliage_normal.png"))
	_store("foliage", plants)
	var leaves := _plain("leaves", Color(0.24, 0.42, 0.09), 0.7)
	leaves.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaves.backlight_enabled = true
	leaves.backlight = Color(0.25, 0.3, 0.06)
	_store("leaves", leaves)
	var pane := _plain("cabin_glass", Color(0.0, 0.0, 0.0, 0.05), 0.02)
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_store("cabin_glass", pane)
	var cloth := _plain("cloth_wine", Color(0.4, 0.05, 0.05), 0.9)
	cloth.emission_enabled = true  # Stands in for sunlight shining through the fabric.
	cloth.emission = Color(0.3, 0.035, 0.03)
	_store("cloth_wine", cloth)
	_plain("petals", Color(0.72, 0.2, 0.22), 0.8)
	_plain("petals_yellow", Color(0.95, 0.6, 0.1), 0.8)
	_plain("petals_white", Color(0.95, 0.9, 0.82), 0.8)
	_plain("petals_pink", Color(0.95, 0.42, 0.5), 0.8)
	_tinted("shutter", "wood", Color(0.1, 0.32, 0.27), 0.8, {paint = 0.92, shine = -0.05})
	_plain("curtain", Color(0.86, 0.8, 0.68), 0.9)
	_tinted("board", "wood", Color(0.3, 0.13, 0.1), 0.9, {paint = 0.85, shine = -0.12})
	_tinted("board_green", "wood", Color(0.1, 0.27, 0.21), 0.9, {paint = 0.92, shine = -0.12})
	_tinted("board_blue", "wood", Color(0.1, 0.19, 0.32), 0.9, {paint = 0.92, shine = -0.12})
	_tinted("cream_flat", "wood", Color(0.86, 0.79, 0.66), 0.9, {paint = 0.95, shine = -0.05, worn = Color(0.5, 0.4, 0.28)})
	for front: Array in [["stone", "ashlar", Color(0.78, 0.7, 0.58), 2.6], ["cream", "stucco", Color(0.8, 0.64, 0.42), 3.0], ["rose", "stucco", Color(0.74, 0.38, 0.29), 3.0],
			["ochre", "stucco", Color(0.82, 0.5, 0.22), 3.0], ["sage", "stucco", Color(0.4, 0.53, 0.42), 3.0], ["blue", "stucco", Color(0.36, 0.46, 0.6), 3.0], ["brick", "brick", Color(0.95, 0.82, 0.78), 1.9]]:
		var drawn := ShaderMaterial.new()
		drawn.shader = load("res://assets/shaders/facade.gdshader")
		drawn.set_shader_parameter("albedo_map", load("res://assets/textures/photo/%s_albedo.jpg" % front[1]))
		drawn.set_shader_parameter("noise", load("res://assets/materials/cloud_noise.tres"))
		drawn.set_shader_parameter("tint", front[2])
		drawn.set_shader_parameter("metres", front[3])
		_store("facade_" + (front[0] as String), drawn)
	var panes := ShaderMaterial.new()
	panes.shader = load("res://assets/shaders/glazing.gdshader")
	_store("glazing", panes)
	var evening := panes.duplicate() as ShaderMaterial
	evening.set_shader_parameter("lit", 1.0)
	_store("glazing_lit", evening)
	_plain("balloon_red", Color(0.62, 0.05, 0.05), 0.22)
	_plain("balloon_gold", Color(0.85, 0.5, 0.12), 0.22)
	_plain("balloon_cream", Color(0.86, 0.76, 0.58), 0.25)
	_plain("balloon_teal", Color(0.08, 0.36, 0.33), 0.22)
	_plain("velvet", Color(0.12, 0.07, 0.32), 0.95)
	_glowing("bulbs", Color(1.0, 0.72, 0.38), 3.2)
	var shelves := ShaderMaterial.new()
	shelves.shader = load("res://assets/shaders/shop_back.gdshader")
	_store("shop_glow", shelves)
	_plain("bronze", Color(0.24, 0.16, 0.09), 0.42, 0.9)
	_plain("window_dark", Color(0.12, 0.16, 0.2), 0.05, 0.75)
	_glowing("window_lit", Color(1.0, 0.5, 0.17), 0.95)
	_glass_glow("vessel", Color(1.0, 0.56, 0.2), 2.4)


func _polar(deg: float, r: float, y: float) -> Vector3:
	return Vector3(sin(deg_to_rad(deg)) * r, y, cos(deg_to_rad(deg)) * r)



func _environment() -> void:
	var sky_material := ShaderMaterial.new()
	sky_material.shader = load("res://assets/shaders/ascent_sky.gdshader")
	sky_material.set_shader_parameter("cloud_noise", cloud_texture)
	sky_material.set_shader_parameter("cloud_body", load("res://assets/textures/cloud_body.png"))
	sky_material.set_shader_parameter("sun_direction", SUN)
	sky_material.set_shader_parameter("moon_direction", MOON)
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = sky_material
	e.sky.radiance_size = Sky.RADIANCE_SIZE_128
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.2
	e.ssao_enabled = true
	e.ssao_radius = 1.6
	e.ssao_intensity = 2.0
	e.ssil_enabled = true
	e.ssr_enabled = true
	e.ssr_max_steps = 32
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 1.5
	e.fog_enabled = true
	e.fog_sun_scatter = 0.12
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.01
	e.volumetric_fog_length = 60.0
	e.volumetric_fog_ambient_inject = 0.0
	e.volumetric_fog_sky_affect = 0.0
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.1
	e.adjustment_saturation = 1.2
	var world := WorldEnvironment.new()
	world.environment = e
	world.name = "Environment"
	level.add_child(world)
	world_environment = world

	var directional := func(node_name: String, color: Color, from: Vector3, reach: float) -> DirectionalLight3D:
		var light := DirectionalLight3D.new()
		light.light_color = color
		light.shadow_enabled = true
		light.directional_shadow_max_distance = reach
		light.shadow_normal_bias = 1.4
		light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		return _add(light, node_name, Transform3D(Basis.looking_at(-from), Vector3.ZERO)) as DirectionalLight3D
	moon = directional.call("Moon", Color(0.62, 0.75, 1.0), MOON, 120.0)
	sun = directional.call("Sun", Color(1.0, 0.8, 0.57), SUN, 320.0)
	sun.light_angular_distance = 0.6
	bolt = directional.call("Bolt", Color(0.75, 0.83, 1.0), Vector3(0.2, 0.7, -0.6), 40.0)
	bolt.shadow_enabled = false


func _quarter_node(node_name: String, center: Vector3, seed_value: int, parent: Node3D = null) -> CityKit:
	var node := _add(Node3D.new(), node_name, MeshKit.at(center), parent if parent else city_root)
	return CityKit.new(kit.part(node), seed_value)


func _drifter(node_name: String, mode: Drifter.Mode, period: float, offset: float) -> Drifter:
	var d := _add(Drifter.new(), node_name, Transform3D.IDENTITY, city_root) as Drifter
	d.mode = mode
	d.period = period
	d.offset = offset
	return d


func _cloud_sea() -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(16000, 16000)
	plane.subdivide_width = 220
	plane.subdivide_depth = 220
	var sea := MeshInstance3D.new()
	sea.mesh = plane
	sea.extra_cull_margin = 300.0
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/cloud_sea.gdshader")
	m.set_shader_parameter("noise", cloud_texture)
	m.set_shader_parameter("sun_direction", SUN)
	sea.set_surface_override_material(0, m)
	return _add(sea, "CloudSea", MeshKit.at(Vector3(0, -250, 0))) as MeshInstance3D


func _vessel_lamp(k: MeshKit, p: Vector3, size: float, lit := true) -> void:
	k.lathe("gold", MeshKit.at(p), [Vector2(size * 0.7, 0), Vector2(size * 0.8, size * 0.15), Vector2(size * 0.6, size * 0.3)], 16)
	k.lathe("vessel", MeshKit.at(p), [Vector2(size * 0.5, size * 0.25), Vector2(size * 0.85, size * 0.8), Vector2(size * 0.8, size * 1.6), Vector2(size * 0.4, size * 2.1)], 24)
	for i in 5:
		var d := _polar(i * 72.0, 1.0, 0.0)
		var rib := PackedVector3Array()  # Follows the belly of the glass.
		for q: Vector2 in ([Vector2(0.62, 0.22), Vector2(0.92, 0.8), Vector2(0.94, 1.2), Vector2(0.86, 1.6), Vector2(0.5, 2.1)] if k.distant else [Vector2(0.58, 0.22), Vector2(0.78, 0.5), Vector2(0.91, 0.8), Vector2(0.95, 1.1), Vector2(0.93, 1.35), Vector2(0.85, 1.62), Vector2(0.69, 1.88), Vector2(0.48, 2.12)]):
			rib.append(p + d * size * q.x + Vector3.UP * size * q.y)
		k.tube("gold", rib, size * 0.04, 5)
	k.lathe("copper", MeshKit.at(p), [Vector2(size * 0.62, size * 1.98), Vector2(size * 0.78, size * 1.96), Vector2(size * 0.8, size * 2.02), Vector2(size * 0.62, size * 2.14), Vector2(size * 0.42, size * 2.36), Vector2(size * 0.25, size * 2.62), Vector2(size * 0.1, size * 2.8), Vector2(size * 0.11, size * 2.88), Vector2(size * 0.0, size * 3.02)], 20)
	if lit:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.62, 0.3)
		light.light_energy = 1.4
		light.omni_range = 9.0
		light.distance_fade_enabled = true
		light.distance_fade_begin = 70.0
		_add(light, "VesselLight", MeshKit.at(p + Vector3.UP * size), k.root)


func _plaza_paper(p: Vector3, yaw: float, document: String, parent: Node) -> void:
	_paper(p, yaw, document)
	level.get_child(-1).reparent(parent, false)


## Copies the meshes of a Blender model into the level, dressed in the project's materials.
func _model(model_name: String, xf: Transform3D, parent: Node = null) -> void:
	var model := (load("res://assets/models/%s.glb" % model_name) as PackedScene).instantiate() as Node3D
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var copy := MeshInstance3D.new()
		copy.mesh = node.mesh
		for i in node.mesh.get_surface_count():
			copy.set_surface_override_material(i, load(MaterialLibrary.DIR + node.mesh.surface_get_material(i).resource_name + ".tres"))
		_add(copy, model_name.to_pascal_case(), xf * node.transform, parent)
	model.free()
