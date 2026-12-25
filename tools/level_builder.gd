class_name LevelBuilder
extends Node
## Shared base of the level baking tools: materials, lamps, doors, papers, props, zones, navigation.

const X := MeshKit.X
const Z := MeshKit.Z

var level: Node3D
var kit: MeshKit
var mats := {}


func _finish(path: String) -> void:
	_own(level)
	var packed := PackedScene.new()
	packed.pack(level)
	var err := ResourceSaver.save(packed, path, ResourceSaver.FLAG_COMPRESS)
	print("%s baked: %s, %d nodes" % [level.name, error_string(err), level.find_children("*", "", true, false).size()])
	level.free()
	get_tree().quit(err)


func _own(node: Node) -> void:
	for child in node.get_children():
		child.owner = level
		if child.scene_file_path.is_empty():
			_own(child)

## Look of each family: worn edge colour, how much of it, dirt, bevel in metres, relief.
const LOOK := {
	"stone": [Color(0.55, 0.54, 0.52), 0.4, 0.7, 0.03, 1.2], "plaster": [Color(0.75, 0.7, 0.6), 0.25, 0.75, 0.015, 1.0],
	"wood": [Color(0.42, 0.25, 0.13), 0.5, 0.35, 0.008, 1.0], "floorboards": [Color(0.42, 0.3, 0.18), 0.3, 0.35, 0.008, 1.0],
	"iron": [Color(0.4, 0.37, 0.32), 0.55, 0.45, 0.008, 1.0], "brass": [Color(1.0, 0.86, 0.55), 0.6, 0.3, 0.006, 1.0],
	"concrete": [Color(0.5, 0.48, 0.44), 0.35, 0.8, 0.03, 1.1], "ashlar": [Color(1.0, 0.95, 0.85), 0.35, 0.6, 0.03, 1.0],
	"stucco": [Color(1.0, 0.96, 0.88), 0.4, 0.6, 0.022, 1.0], "mosaic": [Color(0.9, 0.86, 0.78), 0.2, 0.25, 0.012, 1.0],
	"patina": [Color(0.85, 0.5, 0.28), 0.35, 0.35, 0.018, 1.0], "brick": [Color(0.75, 0.42, 0.3), 0.3, 0.6, 0.02, 1.4],
	"flagstone": [Color(0.9, 0.8, 0.65), 0.2, 0.3, 0.02, 1.5], "hedge": [Color.WHITE, 0.0, 0.0, 0.0, 1.3], "snow": [Color.WHITE, 0.0, 0.0, 0.0, 1.0],
	"grass": [Color.WHITE, 0.0, 0.0, 0.0, 1.0], "gravel": [Color.WHITE, 0.0, 0.1, 0.0, 1.4], "carpet": [Color.WHITE, 0.0, 0.15, 0.0, 1.0],
	"linen": [Color.WHITE, 0.0, 0.25, 0.0, 1.2], "wallpaper": [Color.WHITE, 0.0, 0.3, 0.0, 1.0], "damask": [Color.WHITE, 0.0, 0.2, 0.0, 1.0], "tiles": [Color(0.8, 0.76, 0.68), 0.15, 0.3, 0.008, 1.0],
	"parquet": [Color(0.7, 0.48, 0.26), 0.2, 0.25, 0.006, 1.0], "rubble": [Color(1.0, 0.92, 0.78), 0.3, 0.6, 0.035, 1.2], "cobbles": [Color(0.8, 0.72, 0.6), 0.1, 0.35, 0.0, 1.4],
	"parterre": [Color(0.8, 0.72, 0.6), 0.1, 0.3, 0.0, 1.2], "bark": [Color(0.4, 0.33, 0.26), 0.0, 0.2, 0.0, 1.5],
	"brick_dark": [Color(0.75, 0.42, 0.3), 0.3, 0.6, 0.02, 1.3], "slate": [Color(0.5, 0.52, 0.56), 0.3, 0.4, 0.02, 1.4], "rooftile": [Color(0.8, 0.5, 0.36), 0.3, 0.4, 0.02, 1.4]}

const FINE: PackedStringArray = ["stucco", "plaster", "concrete"]  ## Even surfaces: no pattern that a finer layer could disturb.


func _make_materials() -> void:
	if not ResourceLoader.exists("res://assets/materials/cloud_noise.tres"):
		var field := FastNoiseLite.new()
		field.frequency = 0.008
		field.fractal_octaves = 5
		var texture := NoiseTexture2D.new()
		texture.width = 1024
		texture.height = 1024
		texture.seamless = true
		texture.noise = field
		texture.generate_mipmaps = true
		ResourceSaver.save(texture, "res://assets/materials/cloud_noise.tres")
	for entry: Array in [["stone", 2.6], ["plaster", 3.2], ["wood", 1.5], ["floorboards", 1.7],
			["tiles", 2.4], ["iron", 2.0], ["brass", 1.1], ["snow", 4.5], ["concrete", 3.4], ["wallpaper", 1.5],
			["ashlar", 2.6], ["stucco", 3.0], ["rubble", 2.4], ["cobbles", 1.9], ["parterre", 2.2], ["bark", 1.6], ["brick_dark", 1.3], ["mosaic", 4.4], ["patina", 4.0], ["grass", 2.2], ["gravel", 1.6],
			["brick", 1.9], ["hedge", 1.4], ["slate", 2.6], ["rooftile", 2.8], ["flagstone", 2.6], ["damask", 1.5], ["parquet", 2.6], ["carpet", 2.0]]:
		_surface(entry[0], entry[0], entry[1])
	_surface("stone", "rubble", 2.6, Color(0.52, 0.54, 0.58), {worn = Color(0.6, 0.62, 0.66)})
	_surface("dressed", "ashlar", 2.6, Color(0.5, 0.51, 0.53), {worn = Color(0.62, 0.64, 0.68)})
	var fir := ShaderMaterial.new()
	fir.shader = load("res://assets/shaders/foliage.gdshader")
	fir.set_shader_parameter("albedo_map", load("res://assets/textures/fir_albedo.png"))
	fir.set_shader_parameter("normal_map", load("res://assets/textures/fir_normal.png"))
	fir.set_shader_parameter("through", Color(0.2, 0.26, 0.24))
	_store("fir", fir)
	var mountain := ShaderMaterial.new()
	mountain.shader = load("res://assets/shaders/mountain.gdshader")
	for key: String in ["snow", "rock"]:
		mountain.set_shader_parameter(key + "_albedo", load("res://assets/textures/%s_albedo.png" % key))
		mountain.set_shader_parameter(key + "_normal", load("res://assets/textures/%s_normal.png" % key))
	_store("mountain", mountain)
	var moving := mountain.duplicate() as ShaderMaterial
	moving.set_shader_parameter("local_space", true)
	_store("mountain_obj", moving)
	_plain("paper", Color(0.72, 0.65, 0.5), 0.9)
	_plain("black", Color(0.012, 0.013, 0.015), 0.35)
	_plain("leather", Color(0.11, 0.045, 0.025), 0.5)
	_plain("cloth_red", Color(0.16, 0.022, 0.025), 0.95)
	_plain("cloth_gold", Color(0.36, 0.24, 0.09), 0.9)
	_plain("book_a", Color(0.13, 0.03, 0.03), 0.65)
	_plain("book_b", Color(0.03, 0.07, 0.06), 0.65)
	_plain("book_c", Color(0.14, 0.09, 0.035), 0.65)
	_plain("book_d", Color(0.035, 0.045, 0.09), 0.65)
	_plain("dial", Color(0.75, 0.7, 0.58), 0.4)
	_plain("hull", Color(0.33, 0.35, 0.34), 0.34, 0.85)
	var glass := _plain("glass", Color(0.45, 0.6, 0.72, 0.16), 0.08)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_store("glass", glass)
	for lamp: Array in [["bulb_warm", Color(1.0, 0.62, 0.28)], ["bulb_red", Color(1.0, 0.08, 0.03)],
			["bulb_white", Color(0.75, 0.88, 1.0)], ["glow_amber", Color(1.0, 0.5, 0.15)]]:
		var m := _plain(lamp[0], lamp[1], 0.4)
		m.emission_enabled = true
		m.emission = lamp[1]
		m.emission_energy_multiplier = 5.0
		_store(lamp[0], m)


## Textured material for built things, once fixed in the world and once for parts that move ("_obj").
func _surface(key: String, base: String, metres: float, tint := Color.WHITE, more := {}) -> void:
	var look: Array = LOOK[base]
	for moving: bool in [false, true]:
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/surface.gdshader")
		for map: String in ["albedo", "normal", "orm"]:
			var photo := "res://assets/textures/photo/%s_%s.jpg" % [base, map]
			m.set_shader_parameter(map + "_map", load(photo if ResourceLoader.exists(photo) else "res://assets/textures/%s_%s.png" % [base, map]))
		m.set_shader_parameter("noise", load("res://assets/materials/cloud_noise.tres"))
		m.set_shader_parameter("metres", metres)
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("worn", look[0])
		m.set_shader_parameter("wear", look[1])
		m.set_shader_parameter("grime", look[2])
		m.set_shader_parameter("bevel", look[3])
		m.set_shader_parameter("relief", look[4])
		m.set_shader_parameter("local_space", moving)
		if base in FINE:
			m.set_shader_parameter("fine", 1.0)
		for name: String in more:
			m.set_shader_parameter(name, more[name])
		m.set_meta("base", base)
		_store(key + ("_obj" if moving else ""), m)


func _plain(key: String, color: Color, roughness: float, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return _store(key, m)


func _store(key: String, m: Material) -> Material:
	var path := "res://assets/materials/%s.tres" % key
	ResourceSaver.save(m, path)
	mats[key] = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE)
	return mats[key]

func _circuit(node_name: String, on: bool) -> PowerCircuit:
	var c := PowerCircuit.new()
	c.name = node_name
	c.energized = on
	level.add_child(c)
	return c


func _add(node: Node3D, node_name: String, xf := Transform3D.IDENTITY, parent: Node = null) -> Node3D:
	node.name = node_name
	node.transform = xf
	(parent if parent else level).add_child(node, true)
	return node


func _shape(body: Node3D, size: Vector3, offset := Vector3.ZERO) -> void:
	var node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	node.shape = shape
	node.position = offset
	body.add_child(node, true)


func _usable(parent: Node, prompt: String, hold := 0.0) -> Interactable:
	var i := Interactable.new()
	i.name = "Interactable"
	i.prompt = prompt
	i.hold_time = hold
	parent.add_child(i)
	return i


func _lamp(pos: Vector3, circuit: PowerCircuit, energy: float, reach: float, color: Color, delay := 0.0,
		shadows := false, bulb := "bulb_warm", radius := 0.06, unstable := false) -> PoweredLight:
	var lamp := _add(PoweredLight.new(), "Lamp", MeshKit.at(pos)) as PoweredLight
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.2
	light.light_size = 0.05
	light.shadow_enabled = shadows
	light.shadow_bias = 0.06
	light.distance_fade_enabled = true
	light.distance_fade_begin = 45.0
	light.distance_fade_shadow = 30.0
	_add(light, "Light", Transform3D.IDENTITY, lamp)
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	var bulb_node := MeshInstance3D.new()
	bulb_node.mesh = mesh
	bulb_node.set_surface_override_material(0, mats[bulb])
	bulb_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(bulb_node, "Bulb", Transform3D.IDENTITY, lamp)
	lamp.circuit = circuit
	lamp.light = light
	lamp.bulb = bulb_node
	lamp.energy = energy
	lamp.delay = delay
	lamp.unstable = unstable
	return lamp


func _pendant(pos: Vector3, ceiling: float, circuit: PowerCircuit, energy: float, reach: float, delay := 0.0,
		color := Color(1.0, 0.74, 0.46), size := 1.0) -> void:
	kit.tube("black", [Vector3(pos.x, ceiling, pos.z), pos + Vector3.UP * 0.12 * size], 0.012, 6)
	kit.lathe("iron", MeshKit.at(pos), [Vector2(0.0, 0.16 * size), Vector2(0.06 * size, 0.14 * size),
			Vector2(0.28 * size, 0.0), Vector2(0.29 * size, -0.02 * size)], 24)
	kit.lathe("dial", MeshKit.at(pos), [Vector2(0.05 * size, 0.12 * size), Vector2(0.27 * size, -0.01 * size)], 24, true)
	_lamp(pos + Vector3.DOWN * 0.06, circuit, energy, reach, color, delay, true, "bulb_warm", 0.055 * size)


func _door(node_name: String, xf: Transform3D, size: Vector2, mat := "wood") -> HingedDoor:
	var door := _add(HingedDoor.new(), node_name, xf) as HingedDoor
	var leaf := _add(AnimatableBody3D.new(), "Leaf", Transform3D.IDENTITY, door) as AnimatableBody3D
	leaf.set_meta("surface", "wood")
	_shape(leaf, Vector3(size.x, size.y, 0.07), Vector3(size.x * 0.5, size.y * 0.5, 0))
	var k := kit.part(leaf)
	k.box(mat, MeshKit.at(Vector3(size.x * 0.5, size.y * 0.5, 0)), Vector3(size.x - 0.012, size.y - 0.015, 0.05), 0.008)
	for side: float in [-1.0, 1.0]:
		for panel: Vector2 in [Vector2(0.24, 0.32), Vector2(0.68, 0.46)]:
			for edge: Array in [[Vector3(0, 1, 0), 0], [Vector3(0, -1, 0), 0], [Vector3(1, 0, 0), 1], [Vector3(-1, 0, 0), 1]]:
				var half := Vector2(size.x * 0.34, size.y * panel.y * 0.46)
				var p: Vector3 = Vector3(size.x * 0.5, size.y * panel.x, side * 0.03) + edge[0] * Vector3(half.x, half.y, 0)
				k.box(mat, MeshKit.at(p), Vector3(half.x * 2 + 0.05, 0.05, 0.03) if edge[1] == 0
						else Vector3(0.05, half.y * 2 + 0.05, 0.03), 0.012)
		k.box("brass", MeshKit.at(Vector3(size.x - 0.1, 1.02, side * 0.03)), Vector3(0.06, 0.24, 0.015), 0.006)
		k.tube("brass", [Vector3(size.x - 0.1, 1.05, side * 0.03), Vector3(size.x - 0.1, 1.05, side * 0.08),
				Vector3(size.x - 0.23, 1.05, side * 0.08)], 0.012, 8)
	k.flush()
	door.leaf = leaf
	door.interactable = _usable(leaf, "Tür öffnen")
	return door


func _paper(pos: Vector3, yaw: float, document: String) -> void:
	var node := _add(DocumentPickup.new(), "Document", MeshKit.at(pos, Vector3(0, yaw, 0))) as DocumentPickup
	var body := _add(StaticBody3D.new(), "Body", Transform3D.IDENTITY, node) as StaticBody3D
	body.collision_layer = 8
	_shape(body, Vector3(0.3, 0.06, 0.36), Vector3(0, 0.02, 0))
	var k := kit.part(node)
	k.box("paper", MeshKit.at(Vector3(0, 0.004, 0)), Vector3(0.21, 0.004, 0.297))
	k.box("paper", MeshKit.at(Vector3(0.015, 0.009, -0.01), Vector3(0, 7, 0)), Vector3(0.21, 0.004, 0.297))
	for line in 9:
		k.box("black", MeshKit.at(Vector3(0.012, 0.0115, -0.115 + line * 0.024), Vector3(0, 7, 0)),
				Vector3(0.16 if line % 4 != 3 else 0.09, 0.0005, 0.004))
	k.flush()
	node.interactable = _usable(body, "Lesen")
	node.document = load("res://data/documents/%s.tres" % document)


func _recorder(pos: Vector3, yaw: float, log_name: String) -> void:
	var node := _add(AudioLogPlayer.new(), "Recorder", MeshKit.at(pos, Vector3(0, yaw, 0))) as AudioLogPlayer
	var body := _add(StaticBody3D.new(), "Body", Transform3D.IDENTITY, node) as StaticBody3D
	body.collision_layer = 8
	_shape(body, Vector3(0.46, 0.28, 0.34), Vector3(0, 0.14, 0))
	var k := kit.part(node)
	k.box("wood", MeshKit.at(Vector3(0, 0.08, 0)), Vector3(0.44, 0.16, 0.32), 0.015)
	k.box("brass", MeshKit.at(Vector3(0, 0.163, 0)), Vector3(0.4, 0.008, 0.28), 0.003)
	for i in 5:
		k.box("black", MeshKit.at(Vector3(-0.08 + i * 0.04, 0.08, 0.162)), Vector3(0.018, 0.09, 0.006))
	k.sphere("glow_amber", Vector3(0.16, 0.1, 0.163), 0.011, 8)
	k.flush()
	var reels: Array[Node3D] = []
	for x: float in [-0.1, 0.1]:
		var reel := _add(Node3D.new(), "Reel", MeshKit.at(Vector3(x, 0.18, -0.02)), node)
		var r := kit.part(reel)
		r.cylinder("black", MeshKit.at(Vector3.ZERO), 0.055, 0.02, 20)
		r.torus("brass", MeshKit.at(Vector3(0, 0.012, 0)), 0.085, 0.006, 24, 6)
		for s in 3:
			r.box("brass", MeshKit.at(Vector3(0, 0.012, 0), Vector3(0, s * 60, 0)), Vector3(0.17, 0.006, 0.012))
		r.flush()
		reels.append(reel)
	var out := AudioStreamPlayer3D.new()
	out.unit_size = 3.0
	out.volume_db = -14.0
	out.bus = &"SFX"
	out.area_mask = 16
	_add(out, "Speaker", MeshKit.at(Vector3(0, 0.1, 0)), node)
	node.reels = reels
	node.speaker_out = out
	node.interactable = _usable(body, "Abspielen")
	node.log_data = load("res://data/audio_logs/%s.tres" % log_name)


func _prop(node_name: String, xf: Transform3D, mass: float, surface: String, sound: String, prompt: String) -> Carryable:
	var body := _add(Carryable.new(), node_name, xf) as Carryable
	body.collision_layer = 4
	body.collision_mask = 1 | 2 | 4 | 64
	body.mass = mass
	body.impact_sound = sound
	body.set_meta("surface", surface)
	body.interactable = _usable(body, prompt)
	return body


func _crate(pos: Vector3, size: float, yaw := 0.0) -> void:
	var body := _prop("Crate", MeshKit.at(pos + Vector3.UP * size * 0.5, Vector3(0, yaw, 0)), 45.0 * pow(size, 3) + 4.0,
			"wood", "impact_wood", "Kiste anheben")
	_shape(body, Vector3.ONE * size)
	var k := kit.part(body)
	k.box("floorboards", MeshKit.at(Vector3.ZERO), Vector3.ONE * (size - 0.05), 0.0)
	var h := size * 0.5 - 0.02
	for a: float in [-h, h]:
		for b: float in [-h, h]:
			k.box("wood", MeshKit.at(Vector3(a, b, 0)), Vector3(0.055, 0.055, size), 0.008)
			k.box("wood", MeshKit.at(Vector3(a, 0, b)), Vector3(0.055, size, 0.055), 0.008)
			k.box("wood", MeshKit.at(Vector3(0, a, b)), Vector3(size, 0.055, 0.055), 0.008)
	k.flush()


func _zone(node_name: String, center: Vector3, size: Vector3, bus: StringName, amount := 0.5) -> RoomZone:
	var zone := _add(RoomZone.new(), node_name, MeshKit.at(center)) as RoomZone
	zone.collision_layer = 16
	zone.collision_mask = 2
	zone.reverb_bus_enabled = true
	zone.reverb_bus_name = bus
	zone.reverb_bus_amount = amount
	zone.reverb_bus_uniformity = 0.5
	_shape(zone, size)
	return zone


func _probe(center: Vector3, size: Vector3, ambient := Color(0.12, 0.16, 0.23)) -> void:
	var probe := ReflectionProbe.new()
	probe.size = size
	probe.interior = true
	probe.box_projection = true
	probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	probe.ambient_color = ambient
	probe.ambient_color_energy = 9.0
	probe.max_distance = 40.0
	_add(probe, "Probe", MeshKit.at(center))
	if "probes" in level:
		level.probes.append(probe)

func _column(base: Vector3, height: float) -> void:
	kit.box("stone", MeshKit.at(base + Vector3.UP * 0.12), Vector3(0.46, 0.24, 0.46), 0.03)
	kit.lathe("wood", MeshKit.at(base), [Vector2(0.2, 0.24), Vector2(0.21, 0.32), Vector2(0.155, 0.4), Vector2(0.135, height - 0.42),
			Vector2(0.17, height - 0.36), Vector2(0.15, height - 0.3), Vector2(0.24, height - 0.05), Vector2(0.24, height)], 18)
	for y: float in [0.42, height - 0.44]:
		kit.torus("brass", MeshKit.at(base + Vector3.UP * y), 0.152, 0.016, 20, 6)
	kit.solid("wood", MeshKit.at(base + Vector3.UP * height * 0.5), Vector3(0.36, height, 0.36))


func _chair(xf: Transform3D) -> void:
	kit.box("leather", xf * MeshKit.at(Vector3(0, 0.46, 0)), Vector3(0.48, 0.08, 0.46), 0.03)
	kit.box("leather", xf * MeshKit.at(Vector3(0, 0.86, -0.22), Vector3(-9, 0, 0)), Vector3(0.44, 0.5, 0.06), 0.025)
	for x: float in [-0.21, 0.21]:
		kit.box("wood", xf * MeshKit.at(Vector3(x, 0.21, 0.19)), Vector3(0.045, 0.42, 0.045), 0.008)
		kit.box("wood", xf * MeshKit.at(Vector3(x, 0.55, -0.22), Vector3(-7, 0, 0)), Vector3(0.045, 1.12, 0.045), 0.008)
	kit.solid("wood", xf * MeshKit.at(Vector3(0, 0.45, 0)), Vector3(0.5, 0.9, 0.5))


func _bake(source: NavigationMeshSourceGeometryData3D, node_name: String, area: AABB) -> NavigationRegion3D:
	var mesh := NavigationMesh.new()
	mesh.cell_size = 0.1
	mesh.cell_height = 0.1
	mesh.agent_radius = 0.4
	mesh.agent_height = 1.9
	mesh.agent_max_climb = 0.4
	mesh.agent_max_slope = 45.0
	mesh.region_min_size = 8.0
	mesh.filter_baking_aabb = area
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	print("%s: %d polygons" % [node_name, mesh.get_polygon_count()])
	var region := NavigationRegion3D.new()
	region.navigation_mesh = mesh
	return _add(region, node_name) as NavigationRegion3D


func _model_materials() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/materials/model")
	for entry: Array in [["coat", "wool", Color(0.075, 0.085, 0.115), 4.0], ["cape", "wool", Color(0.13, 0.045, 0.045), 4.0],
			["trousers", "wool", Color(0.045, 0.045, 0.055), 4.0], ["rag", "wool", Color(0.42, 0.38, 0.32), 4.0], ["leather", "leather", Color(0.16, 0.085, 0.05), 5.0],
			["walnut", "wood", Color(0.75, 0.55, 0.45), 5.0], ["brass", "brass", Color(1, 1, 1), 4.0]]:
		var m := ORMMaterial3D.new()
		var base: String = "res://assets/textures/" + entry[1]
		m.albedo_color = entry[2]
		m.albedo_texture = load(base + "_albedo.png")
		m.normal_enabled = true
		m.normal_texture = load(base + "_normal.png")
		m.orm_texture = load(base + "_orm.png")
		m.uv1_scale = Vector3.ONE * float(entry[3])
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.cull_mode = BaseMaterial3D.CULL_DISABLED if entry[0] in ["cape", "rag"] else BaseMaterial3D.CULL_BACK
		_store("model/" + entry[0], m)
	var steel := _plain("model/steel", Color(0.2, 0.205, 0.22), 0.34, 1.0)
	steel.normal_enabled = true
	steel.normal_scale = 0.25
	steel.normal_texture = load("res://assets/textures/leather_normal.png")
	steel.uv1_scale = Vector3.ONE * 8.0
	_store("model/steel", steel)
	var porcelain := _plain("model/porcelain", Color(0.74, 0.69, 0.6), 0.2)
	porcelain.clearcoat_enabled = true
	porcelain.clearcoat = 0.6
	porcelain.normal_enabled = true
	porcelain.normal_scale = 0.12
	porcelain.normal_texture = load("res://assets/textures/plaster_normal.png")
	_store("model/porcelain", porcelain)
	var linen := _plain("model/linen", Color(0.78, 0.72, 0.63), 0.9)
	linen.normal_enabled = true
	linen.normal_scale = 0.5
	linen.normal_texture = load("res://assets/textures/wool_normal.png")
	linen.uv1_scale = Vector3.ONE * 5.0
	linen.cull_mode = BaseMaterial3D.CULL_DISABLED
	_store("model/linen", linen)
	for entry: Array in [["shirt", Color(0.7, 0.67, 0.6), 0.8], ["silk", Color(0.62, 0.52, 0.4), 0.42], ["ribbon", Color(0.4, 0.05, 0.06), 0.62], ["hand", Color(0.78, 0.6, 0.5), 0.55], ["straw", Color(0.78, 0.62, 0.38), 0.85]]:
		var cloth := _plain("model/" + entry[0], entry[1], entry[2])
		cloth.normal_enabled = true
		cloth.normal_scale = 0.5 if entry[0] == "straw" else 0.22
		cloth.normal_texture = load("res://assets/textures/wool_normal.png")
		cloth.uv1_scale = Vector3.ONE * (3.0 if entry[0] == "straw" else 6.0)
		cloth.cull_mode = BaseMaterial3D.CULL_DISABLED  # Ruffles are a single layer.
		_store("model/" + entry[0], cloth)
	_plain("model/hair", Color(0.055, 0.03, 0.018), 0.5)
	_plain("model/paint", Color(0.33, 0.035, 0.04), 0.35)
	_plain("model/black", Color(0.01, 0.01, 0.012), 0.6)
	for lamp: Array in [["model/glow", Color(1.0, 0.5, 0.15), 3.0], ["glow_soft", Color(1.0, 0.5, 0.15), 1.6], ["glow_blue", Color(0.4, 0.65, 1.0), 4.0],
			["glow_fire", Color(1.0, 0.36, 0.08), 5.0], ["glow_violet", Color(0.62, 0.42, 1.0), 4.0]]:
		var m := _plain(lamp[0], lamp[1], 0.4)
		m.emission_enabled = true
		m.emission = lamp[1]
		m.emission_energy_multiplier = lamp[2]
		_store(lamp[0], m)
	var dim := _plain("window_dim", Color(0.05, 0.035, 0.025), 0.06, 0.4)
	dim.emission_enabled = true
	dim.emission = Color(1.0, 0.5, 0.18)
	dim.emission_energy_multiplier = 0.12
	_store("window_dim", dim)
	var ice := _plain("ice", Color(0.3, 0.5, 0.62, 0.8), 0.1)
	ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice.normal_enabled = true
	ice.normal_scale = 0.7
	ice.normal_texture = load("res://assets/textures/rock_normal.png")
	ice.uv1_triplanar = true
	ice.uv1_scale = Vector3.ONE * 0.6
	ice.rim_enabled = true
	ice.rim = 0.6
	_store("ice", ice)
	var water := _plain("water", Color(0.012, 0.022, 0.026, 0.86), 0.03)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.metallic_specular = 0.8
	water.normal_enabled = true
	water.normal_scale = 0.18
	water.normal_texture = load("res://assets/textures/snow_normal.png")
	water.uv1_scale = Vector3(1.5, 1.5, 1.5)
	_store("water", water)

func _add_plain(node: Node, node_name: String, parent: Node) -> void:
	node.name = node_name
	parent.add_child(node, true)




## Tinted variant of a textured material, stored for static and moving geometry.
func _tinted(key: String, base: String, color: Color, scale := 1.0, more := {}) -> void:
	var source := mats[base] as ShaderMaterial
	_surface(key, source.get_meta("base"), (source.get_shader_parameter("metres") as float) * scale, color, more)


func _glowing(key: String, color: Color, energy: float) -> void:
	var m := _plain(key, color, 0.3)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	_store(key, m)


## A picture from tools/paint_pictures.gd, cropped to w x h. `xf` is its middle, facing +Z.
func _art(xf: Transform3D, w: float, h: float, name: String) -> void:
	var key := "art_" + name
	var texture := load("res://assets/textures/art/%s.jpg" % name) as Texture2D
	if not mats.has(key):
		var m := _plain(key, Color.WHITE, 0.55)
		m.albedo_texture = texture
		_store(key, m)
	var crop := Vector2(minf(w / h * texture.get_height() / texture.get_width(), 1.0), minf(h / w * texture.get_width() / texture.get_height(), 1.0)) * 0.5
	kit.quad(key, xf * Vector3(-w * 0.5, -h * 0.5, 0), xf * Vector3(w * 0.5, -h * 0.5, 0), xf * Vector3(w * 0.5, h * 0.5, 0), xf * Vector3(-w * 0.5, h * 0.5, 0), xf.basis.z,
			[Vector2(0.5 - crop.x, 0.5 + crop.y), Vector2(0.5 + crop.x, 0.5 + crop.y), Vector2(0.5 + crop.x, 0.5 - crop.y), Vector2(0.5 - crop.x, 0.5 - crop.y)])


## Moulded picture frame around w x h with mitred corners. `xf` is the middle of the picture at the wall.
func _picture_frame(xf: Transform3D, w: float, h: float, mat: String, wide := 0.09, deep := 0.06) -> void:
	var path := PackedVector2Array([Vector2(0, -h * 0.5), Vector2(-w * 0.5, -h * 0.5), Vector2(-w * 0.5, h * 0.5), Vector2(w * 0.5, h * 0.5), Vector2(w * 0.5, -h * 0.5), Vector2(0, -h * 0.5)])
	var profile := PackedVector2Array()
	for p: Vector2 in [Vector2(-0.02, 0.3), Vector2(0.0, 0.42), Vector2(0.1, 0.5), Vector2(0.16, 0.42), Vector2(0.32, 0.5), Vector2(0.52, 0.82), Vector2(0.66, 1.0), Vector2(0.8, 0.98), Vector2(0.86, 0.8), Vector2(1.0, 0.72), Vector2(1.0, 0.0)]:
		profile.append(p * Vector2(wide, deep))
	kit.surround(mat, xf, path, profile)


## Blown glass with a light that drifts in it.
func _glass_glow(key: String, color: Color, energy: float, grain := 3.0) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/vessel.gdshader")
	m.set_shader_parameter("glow", color)
	m.set_shader_parameter("energy", energy)
	m.set_shader_parameter("grain", grain)
	m.set_shader_parameter("noise", load("res://assets/materials/cloud_noise.tres"))
	_store(key, m)


## Engraved lettering. `xf` faces +Z.
func _sign(text: String, xf: Transform3D, height: float, color := Color(0.05, 0.035, 0.02), parent: Node = null, width := 0.0) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 96
	label.pixel_size = height / 96.0
	label.outline_size = 0
	label.modulate = color
	label.shaded = true
	label.double_sided = false
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if width > 0.0:
		label.width = width / label.pixel_size
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return _add(label, "Sign", xf, parent) as Label3D


# --- things to take and use ---------------------------------------------------------------------


## A body the player can take, with a box collider of the given size around its middle.
func _pickup(node_name: String, xf: Transform3D, size: Vector3, prompt: String) -> Pickup:
	var pickup := _add(Pickup.new(), node_name, xf) as Pickup
	var body := _add(StaticBody3D.new(), "Body", Transform3D.IDENTITY, pickup) as StaticBody3D
	body.collision_layer = 8
	_shape(body, size + Vector3.ONE * 0.08, Vector3.UP * size.y * 0.5)
	pickup.interactable = _usable(body, prompt)
	return pickup


func _ammo(p: Vector3, type: String, count: int, mat: String) -> void:
	var box := _pickup("AmmoBox", MeshKit.at(p, Vector3(0, p.x * 40.0, 0)), Vector3(0.16, 0.07, 0.11), "Patronen nehmen")
	box.ammo_type = type
	box.rounds = count
	box.notice = "%d %s" % [count, WeaponRig.AMMO_NAMES[type]]
	var k := kit.part(box)
	k.box(mat, MeshKit.at(Vector3(0, 0.035, 0)), Vector3(0.16, 0.07, 0.11), 0.004)
	k.box("paper", MeshKit.at(Vector3(0, 0.0715, 0)), Vector3(0.11, 0.002, 0.07))
	k.flush()


func _bandages(p: Vector3) -> void:
	var box := _pickup("Bandages", MeshKit.at(p, Vector3(0, p.z * 25.0, 0)), Vector3(0.3, 0.12, 0.22), "Verbandskasten benutzen")
	box.healing = 50.0
	box.notice = "Verbunden"
	var k := kit.part(box)
	k.box("dial", MeshKit.at(Vector3(0, 0.06, 0)), Vector3(0.3, 0.12, 0.22), 0.012)
	k.box("cloth_red", MeshKit.at(Vector3(0, 0.121, 0)), Vector3(0.12, 0.002, 0.035))
	k.box("cloth_red", MeshKit.at(Vector3(0, 0.121, 0)), Vector3(0.035, 0.002, 0.12))
	k.box("brass", MeshKit.at(Vector3(0, 0.075, 0.112)), Vector3(0.05, 0.03, 0.008), 0.002)
	k.flush()


func _vessel(node_name: String, p: Vector3, ability: String, glow: String, color: Color, notice: String, hint: String) -> void:
	var vessel := _pickup(node_name, MeshKit.at(p), Vector3(0.24, 0.5, 0.24), "Gefäß öffnen")
	vessel.interactable.hold_time = 1.0
	vessel.ability = load("res://data/abilities/%s.tres" % ability)
	vessel.checkpoint = true
	vessel.notice = notice
	vessel.hint = hint
	var v := kit.part(vessel)
	v.cylinder("brass", MeshKit.at(Vector3(0, 0.03, 0)), 0.12, 0.06, 24, 0.012)
	v.cylinder(glow, MeshKit.at(Vector3(0, 0.23, 0)), 0.055, 0.28, 16)
	v.cylinder("glass", MeshKit.at(Vector3(0, 0.24, 0)), 0.1, 0.38, 24)
	v.lathe("brass", MeshKit.at(Vector3(0, 0.42, 0)), [Vector2(0.12, 0), Vector2(0.115, 0.05), Vector2(0.04, 0.09), Vector2(0, 0.12)], 24)
	v.flush()
	var shine := OmniLight3D.new()
	shine.light_color = color
	shine.light_energy = 1.6
	shine.omni_range = 5.5
	shine.shadow_enabled = true
	_add(shine, "Shine", MeshKit.at(Vector3(0.0, 0.62, 0.1)), vessel)


func _tonic(p: Vector3, stat: String, amount: float, mat: String, notice: String) -> void:
	var tonic := _pickup("Upgrade", MeshKit.at(p), Vector3(0.12, 0.26, 0.12), "Verbesserung nehmen")
	tonic.upgrade = stat
	tonic.upgrade_amount = amount
	tonic.notice = notice
	tonic.checkpoint = true
	var k := kit.part(tonic)
	k.lathe("glass", MeshKit.at(Vector3.ZERO), [Vector2(0.05, 0), Vector2(0.052, 0.13), Vector2(0.02, 0.17), Vector2(0.02, 0.21)], 20)
	k.cylinder(mat, MeshKit.at(Vector3(0, 0.06, 0)), 0.044, 0.11, 18)
	k.cylinder("brass", MeshKit.at(Vector3(0, 0.215, 0)), 0.025, 0.03, 16, 0.004)
	k.torus("brass", MeshKit.at(Vector3(0, 0.012, 0)), 0.052, 0.007, 24, 6)
	k.flush()


## Puts a copy of a viewmodel weapon, without the hand, on a pickup.
func _display_gun(model_name: String, parent: Node3D) -> void:
	var model := (load("res://assets/models/%s.glb" % model_name) as PackedScene).instantiate() as Node3D
	for limb: String in ["Glove", "Arm"]:
		var part := model.find_child(limb, true, false)
		part.get_parent().remove_child(part)
		part.free()
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var copy := MeshInstance3D.new()
		copy.mesh = node.mesh
		for i in node.mesh.get_surface_count():
			copy.set_surface_override_material(i, load(MaterialLibrary.DIR + node.mesh.surface_get_material(i).resource_name + ".tres"))
		_add(copy, node.name, MeshKit.at(Vector3(0, 0.02, 0.06), Vector3(0, 0, 90)) * node.transform, parent)
	model.free()


func _enemy(node_name: String, kind: String, at: Vector3, yaw: float, wake: PowerCircuit, alerted := true, loot := "revolver", rounds := 4, route: Array[Vector3] = []) -> Enemy:
	var enemy := _add(Enemy.new(), node_name, MeshKit.at(at, Vector3(0, yaw, 0))) as Enemy
	enemy.data = load("res://data/enemies/%s.tres" % kind)
	enemy.loot_type = loot
	enemy.loot_rounds = rounds
	enemy.route = route
	enemy.wake_circuit = wake
	enemy.wake_alerted = alerted
	return enemy


## Broken pieces of memories, the currency of the melting scale.
func _shards(p: Vector3, count: int) -> Pickup:
	var pickup := _pickup("Shards", MeshKit.at(p, Vector3(0, p.x * 53.0, 0)), Vector3(0.26, 0.14, 0.26), "Splitter aufheben")
	pickup.fragments = count
	pickup.notice = "Splitter einer Erinnerung"
	var k := kit.part(pickup)
	for i in 3 + mini(count, 5):
		var a := i * 2.4
		var r := 0.03 + 0.016 * i
		var h := 0.05 + 0.03 * ((i * 7) % 4)
		k.lathe("glow_blue" if i % 2 else "glow_violet", MeshKit.at(Vector3(sin(a) * r, 0.0, cos(a) * r), Vector3(20.0 * sin(a * 3.0), i * 40.0, 24.0 * cos(a * 2.0))),
				[Vector2(0.004, 0), Vector2(0.018, h * 0.4), Vector2(0.002, h)], 4)
	k.flush()
	var shine := OmniLight3D.new()
	shine.light_color = Color(0.55, 0.6, 1.0)
	shine.light_energy = 0.7
	shine.omni_range = 2.2
	shine.distance_fade_enabled = true
	shine.distance_fade_begin = 25.0
	_add(shine, "Shine", MeshKit.at(Vector3(0, 0.3, 0)), pickup)
	return pickup


## Where shards become upgrades: a cauldron hanging from a balance beam.
func _melting_scale(xf: Transform3D) -> MeltingScale:
	var scale := _add(MeltingScale.new(), "MeltingScale", xf) as MeltingScale
	kit.lathe("copper", xf, [Vector2(0.62, 0), Vector2(0.58, 0.1), Vector2(0.4, 0.16), Vector2(0.36, 0.5), Vector2(0.44, 0.56)], 28)
	kit.solid("metal", xf * MeshKit.at(Vector3(0, 0.6, 0)), Vector3(1.0, 1.2, 1.0))
	kit.lathe("brass", xf, [Vector2(0.1, 0.6), Vector2(0.36, 0.68), Vector2(0.46, 0.86), Vector2(0.44, 0.98), Vector2(0.38, 0.96)], 32)
	kit.lathe("glow_violet", xf, [Vector2(0.4, 0.9), Vector2(0, 0.93)], 28)
	for s: float in [-1.0, 1.0]:
		kit.tube("copper", [xf * Vector3(s * 0.56, 0.05, -0.2), xf * Vector3(s * 0.66, 1.3, -0.2), xf * Vector3(s * 0.4, 2.0, -0.2), xf * Vector3(0, 2.15, -0.2)], 0.04, 8)
	var beam := _add(Node3D.new(), "Beam", MeshKit.at(Vector3(0, 1.95, -0.2)), scale)
	var k := kit.part(beam)
	k.tube("brass", [Vector3(-0.62, 0, 0), Vector3(0, 0.08, 0), Vector3(0.62, 0, 0)], 0.022, 8)
	for s: float in [-1.0, 1.0]:
		k.tube("brass", [Vector3(s * 0.62, 0, 0), Vector3(s * 0.62, -0.42, 0)], 0.007, 5)
		k.lathe("brass", MeshKit.at(Vector3(s * 0.62, -0.5, 0)), [Vector2(0, 0), Vector2(0.12, 0.02), Vector2(0.18, 0.08)], 18)
	k.flush()
	scale.beam = beam
	var body := _add(StaticBody3D.new(), "Body", MeshKit.at(Vector3(0, 0.9, 0)), scale) as StaticBody3D
	body.collision_layer = 8
	_shape(body, Vector3(1.1, 1.0, 1.1))
	scale.interactable = _usable(body, "Schmelzwaage benutzen")
	var shine := OmniLight3D.new()
	shine.light_color = Color(0.72, 0.5, 1.0)
	shine.light_energy = 2.4
	shine.omni_range = 5.5
	shine.distance_fade_enabled = true
	shine.distance_fade_begin = 45.0
	_add(shine, "Shine", MeshKit.at(Vector3(0, 1.3, 0.3)), scale)
	_sign("SCHMELZWAAGE", xf * MeshKit.at(Vector3(0, 0.33, 0.385)), 0.085, Color(0.95, 0.78, 0.45))
	return scale


## Somebody's memory with a name on it. The player decides what becomes of it.
func _memory(p: Vector3, yaw: float, person: String, title: String, text: String) -> MemoryVessel:
	var memory := _add(MemoryVessel.new(), "Memory" + person.capitalize(), MeshKit.at(p, Vector3(0, yaw, 0))) as MemoryVessel
	memory.person = person
	memory.title = title
	memory.text = text
	var body := _add(StaticBody3D.new(), "Body", MeshKit.at(Vector3(0, 0.3, 0)), memory) as StaticBody3D
	body.collision_layer = 8
	_shape(body, Vector3(0.45, 0.7, 0.45))
	memory.interactable = _usable(body, "Gefäß von %s" % title)
	var look := _add(Node3D.new(), "Vessel", Transform3D.IDENTITY, memory)
	var k := kit.part(look)
	k.lathe("brass", Transform3D.IDENTITY, [Vector2(0.14, 0), Vector2(0.15, 0.04), Vector2(0.1, 0.07)], 22)
	k.lathe("glow_fire", Transform3D.IDENTITY, [Vector2(0.09, 0.07), Vector2(0.17, 0.18), Vector2(0.15, 0.34), Vector2(0.07, 0.44)], 24)
	k.lathe("brass", Transform3D.IDENTITY, [Vector2(0.12, 0.42), Vector2(0.07, 0.5), Vector2(0.0, 0.55)], 22)
	k.box("paper", MeshKit.at(Vector3(0, 0.24, 0.175), Vector3(-4, 0, 0)), Vector3(0.2, 0.09, 0.005))
	k.flush()
	_sign(title, MeshKit.at(Vector3(0, 0.24, 0.179), Vector3(-4, 0, 0)), 0.035, Color(0.1, 0.05, 0.03), look)
	var shine := OmniLight3D.new()
	shine.light_color = Color(1.0, 0.62, 0.3)
	shine.light_energy = 1.6
	shine.omni_range = 4.0
	shine.distance_fade_enabled = true
	shine.distance_fade_begin = 35.0
	_add(shine, "Shine", MeshKit.at(Vector3(0, 0.6, 0.2)), look)
	memory.look = look
	return memory
