extends Node
## Bakes world/weather_station.scn, the Kaltenhorn weather station.
## The result is a normal scene you can open in the editor. Re-running this tool overwrites it.
## Run: godot --headless --path . res://tools/build_station.tscn
##
## Layout (metres, player walks towards -Z):
##   snow path z 72..19 > vestibule z 16..12 > hall z 12..-4 > north lock > silo centre z -20
##   study west of the hall (secret room behind it), machine room east of the hall.
##   pump house south of the machine room: water basin, relay and the first fight.

const X := MeshKit.X
const Z := MeshKit.Z
const OUT := "res://world/weather_station.scn"
const SILO := Vector3(0, 0, -20)

var station: WeatherStation
var kit: MeshKit
var mats := {}
var mains: PowerCircuit
var battery: PowerCircuit
var pressure: PowerCircuit
var alarm: PowerCircuit
var launch: PowerCircuit
var _noise := FastNoiseLite.new()


func _ready() -> void:
	_noise.seed = 9
	_noise.frequency = 0.03
	_make_materials()
	_model_materials()
	station = WeatherStation.new()
	station.name = "WeatherStation"
	mains = _circuit("Mains", false)
	battery = _circuit("Battery", true)
	pressure = _circuit("Pressure", false)
	alarm = _circuit("Alarm", false)
	launch = _circuit("Launch", false)
	station.pressure = pressure
	station.alarm = alarm
	station.launch = launch
	station.circuit = mains
	kit = MeshKit.new(station, mats)

	_environment()
	_terrain()
	_path_lanterns()
	_shell()
	_roofs()
	_hall()
	_gallery()
	_orrery()
	_study()
	_secret_room()
	_machine_room()
	_north_lock()
	_pump_house()
	_supplies()
	_encounter()
	_silo()
	_silo_arena()
	_control_room()
	_audio()
	_navigation()
	kit.flush()

	_own(station)
	var packed := PackedScene.new()
	packed.pack(station)
	var err := ResourceSaver.save(packed, OUT, ResourceSaver.FLAG_COMPRESS)
	print("station baked: %s, %d nodes" % [error_string(err), station.find_children("*", "", true, false).size()])
	station.free()
	get_tree().quit(err)


func _own(node: Node) -> void:
	for child in node.get_children():
		child.owner = station
		_own(child)


# --- materials ----------------------------------------------------------------------------------

func _make_materials() -> void:
	for entry: Array in [["stone", 2.6], ["plaster", 3.2], ["wood", 1.5], ["floorboards", 1.7],
			["tiles", 2.4], ["iron", 2.0], ["brass", 1.1], ["snow", 4.5], ["concrete", 3.4], ["wallpaper", 1.5]]:
		for object_space: bool in [false, true]:
			var m := ORMMaterial3D.new()
			var base: String = "res://assets/textures/" + entry[0]
			m.albedo_texture = load(base + "_albedo.png")
			m.normal_enabled = true
			m.normal_texture = load(base + "_normal.png")
			m.orm_texture = load(base + "_orm.png")
			m.uv1_triplanar = true
			m.uv1_world_triplanar = not object_space
			m.uv1_triplanar_sharpness = 8.0
			m.uv1_scale = Vector3.ONE / float(entry[1])
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			_store(entry[0] + ("_obj" if object_space else ""), m)
	var mountain := ShaderMaterial.new()
	mountain.shader = load("res://assets/shaders/mountain.gdshader")
	for key: String in ["snow", "rock"]:
		mountain.set_shader_parameter(key + "_albedo", load("res://assets/textures/%s_albedo.png" % key))
		mountain.set_shader_parameter(key + "_normal", load("res://assets/textures/%s_normal.png" % key))
	_store("mountain", mountain)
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


# --- node helpers -------------------------------------------------------------------------------

func _circuit(node_name: String, on: bool) -> PowerCircuit:
	var c := PowerCircuit.new()
	c.name = node_name
	c.energized = on
	station.add_child(c)
	return c


func _add(node: Node3D, node_name: String, xf := Transform3D.IDENTITY, parent: Node = null) -> Node3D:
	node.name = node_name
	node.transform = xf
	(parent if parent else station).add_child(node, true)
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


## Brass wall sconce; `out` points away from the wall.
func _sconce(pos: Vector3, out: Vector3, delay: float, shadows := false, unstable := false) -> void:
	var basis := Basis.looking_at(-out, Vector3.UP)
	kit.box("brass", Transform3D(basis, pos + out * 0.02), Vector3(0.16, 0.42, 0.04), 0.015)
	kit.tube("brass", [pos + out * 0.03, pos + out * 0.16 + Vector3.DOWN * 0.06, pos + out * 0.2 + Vector3.UP * 0.04], 0.014, 8)
	kit.lathe("brass", MeshKit.at(pos + out * 0.2), [Vector2(0.02, 0.0), Vector2(0.09, 0.05), Vector2(0.1, 0.09)], 16)
	_lamp(pos + out * 0.2 + Vector3.UP * 0.12, mains, 1.7, 8.5, Color(1.0, 0.7, 0.42), delay, shadows, "bulb_warm", 0.06, unstable)


## Hanging lamp with an enamel shade.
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


func _canister(pos: Vector3) -> void:
	var body := _prop("Canister", MeshKit.at(pos + Vector3.UP * 0.21), 7.0, "metal", "impact_metal", "Kanister anheben")
	var node := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.14
	shape.height = 0.42
	node.shape = shape
	body.add_child(node)
	var k := kit.part(body)
	k.cylinder("iron", MeshKit.at(Vector3.ZERO), 0.14, 0.42, 20, 0.025)
	for y: float in [-0.12, 0.12]:
		k.torus("brass", MeshKit.at(Vector3(0, y, 0)), 0.14, 0.009, 24, 6)
	k.cylinder("brass", MeshKit.at(Vector3(0, 0.225, 0)), 0.035, 0.04, 12, 0.005)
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
	station.probes.append(probe)


# --- exterior -----------------------------------------------------------------------------------

func _environment() -> void:
	var sky_noise := FastNoiseLite.new()
	sky_noise.frequency = 0.012
	sky_noise.fractal_octaves = 5
	var clouds := NoiseTexture2D.new()
	clouds.seamless = true
	clouds.noise = sky_noise
	var sky_material := ShaderMaterial.new()
	sky_material.shader = load("res://assets/shaders/night_sky.gdshader")
	sky_material.set_shader_parameter("cloud_noise", clouds)
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.25
	e.ssao_enabled = true
	e.ssao_radius = 1.4
	e.ssao_intensity = 2.4
	e.ssil_enabled = true
	e.ssil_intensity = 1.1
	e.ssr_enabled = true
	e.ssr_max_steps = 48
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.1
	e.fog_enabled = true
	e.fog_light_color = Color(0.09, 0.12, 0.19)
	e.fog_density = 0.0045
	e.fog_sky_affect = 0.15
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.014
	e.volumetric_fog_albedo = Color(0.85, 0.9, 1.0)
	e.volumetric_fog_length = 70.0
	e.volumetric_fog_anisotropy = 0.45
	e.volumetric_fog_ambient_inject = 0.0
	e.volumetric_fog_sky_affect = 0.0
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.06
	e.adjustment_saturation = 1.08
	var world := WorldEnvironment.new()
	world.environment = e
	world.name = "Environment"
	station.add_child(world)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.62, 0.75, 1.0)
	moon.light_energy = 0.85
	moon.light_angular_distance = 0.5
	moon.light_volumetric_fog_energy = 4.5
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 110.0
	moon.shadow_normal_bias = 1.2
	_add(moon, "Moon", Transform3D(Basis.looking_at(Vector3(-0.32, -0.62, -0.78)), Vector3(0, 40, 0)))

	var snow := GPUParticles3D.new()
	snow.amount = 9000
	snow.lifetime = 7.0
	snow.preprocess = 7.0
	snow.visibility_aabb = AABB(Vector3(-22, -20, -22), Vector3(44, 30, 44))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(18, 1.5, 18)
	process.direction = Vector3(0.6, -1, -0.25)
	process.spread = 12.0
	process.initial_velocity_min = 1.4
	process.initial_velocity_max = 2.6
	process.gravity = Vector3(0.15, -0.12, 0)
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 0.6
	process.turbulence_noise_scale = 3.0
	process.scale_min = 0.5
	process.scale_max = 1.4
	process.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	snow.process_material = process
	var flake := QuadMesh.new()
	flake.size = Vector2(0.06, 0.06)
	var flake_material := StandardMaterial3D.new()
	flake_material.albedo_color = Color(0.85, 0.92, 1.0, 0.75)
	flake_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flake_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	flake_material.billboard_keep_scale = true
	flake_material.emission_enabled = true
	flake_material.emission = Color(0.3, 0.36, 0.45)
	var radial := GradientTexture2D.new()
	radial.fill = GradientTexture2D.FILL_RADIAL
	radial.fill_from = Vector2(0.5, 0.5)
	radial.fill_to = Vector2(1.0, 0.5)
	var ramp := Gradient.new()
	ramp.set_color(0, Color.WHITE)
	ramp.set_color(1, Color(1, 1, 1, 0))
	radial.gradient = ramp
	flake_material.albedo_texture = radial
	flake.material = flake_material
	snow.draw_pass_1 = flake
	_add(snow, "Snowfall")
	station.snowfall = snow
	# Roof-aware snowfall: particles vanish where this height field sees a roof above them.
	var cover := GPUParticlesCollisionHeightField3D.new()
	cover.size = Vector3(46, 26, 60)
	cover.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_1024
	_add(cover, "SnowCover", MeshKit.at(Vector3(0, 8, -6)))


static func path_x(z: float) -> float:
	return 7.0 * sin((z - 19.0) * 0.06) * smoothstep(19.0, 36.0, z)


func ground(x: float, z: float) -> float:
	var along := clampf(z, 14.0, 78.0)
	var from_path := absf(x - path_x(along)) + maxf(z - 78.0, 0.0) + maxf(14.0 - z, 0.0)
	var house := Vector2(maxf(absf(x - 0.5) - 17.5, 0.0), maxf(absf(z + 7.0) - 27.5, 0.0)).length()
	var slope := lerpf(0.0, -7.0, smoothstep(20.0, 78.0, z))
	var n := _noise.get_noise_2d(x, z)
	var detail := _noise.get_noise_2d(x * 5.0, z * 5.0)
	var free := minf(maxf(from_path - 1.6, 0.0), house)
	var rough := smoothstep(0.0, 5.0, free)
	var bank := maxf(minf(from_path - 7.0, house - 5.0), 0.0)
	return slope - 0.2 + rough * (n * 1.3 + detail * 0.35 + 0.35) + 15.0 * (1.0 - exp(-bank / 9.0)) * (1.0 + n * 0.35) + smoothstep(8.0, 60.0, bank) * detail * 6.0


func _terrain() -> void:
	const HALF := 110
	const ORIGIN_Z := 15.0
	var count := HALF * 2 + 1
	var heights := PackedFloat32Array()
	heights.resize(count * count)
	for j in count:
		for i in count:
			heights[j * count + i] = minf(ground(i - HALF, j - HALF + ORIGIN_Z), 42.0)
	var in_silo := func(i: int, j: int) -> bool:
		return Vector2(i - HALF - SILO.x, j - HALF + ORIGIN_Z - SILO.z).length() < 11.4
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for j in count:
		for i in count:
			var h := heights[j * count + i]
			vertices.append(Vector3(i - HALF, h, j - HALF + ORIGIN_Z))
			var dx := heights[j * count + mini(i + 1, count - 1)] - heights[j * count + maxi(i - 1, 0)]
			var dz := heights[mini(j + 1, count - 1) * count + i] - heights[maxi(j - 1, 0) * count + i]
			normals.append(Vector3(-dx, 2.0, -dz).normalized())
			if i < count - 1 and j < count - 1 and not (in_silo.call(i, j) or in_silo.call(i + 1, j)
					or in_silo.call(i, j + 1) or in_silo.call(i + 1, j + 1)):
				var a := j * count + i
				indices.append_array([a, a + 1, a + count, a + 1, a + count + 1, a + count])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	# ImporterMesh gives access to Godot's meshoptimizer-based LOD chain.
	var importer := ImporterMesh.new()
	importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	importer.generate_lods(60.0, 60.0, [])
	var mesh := MeshInstance3D.new()
	mesh.mesh = importer.get_mesh()
	mesh.set_surface_override_material(0, mats["mountain"])
	_add(mesh, "Terrain")

	for j in count:
		for i in count:
			if Vector2(i - HALF - SILO.x, j - HALF + ORIGIN_Z - SILO.z).length() < 12.0:
				heights[j * count + i] = NAN  # Jolt treats NaN samples as holes.
	var shape := HeightMapShape3D.new()
	shape.map_width = count
	shape.map_depth = count
	shape.map_data = heights
	kit.solid_shape("snow", MeshKit.at(Vector3(0, 0, ORIGIN_Z)), shape)

	kit.chunk = "mountains"
	for ring: Array in [[240.0, 60.0, 5], [420.0, 130.0, 21]]:
		for s in 90:
			var p: Array[Vector3] = []
			for k in 2:
				var a := TAU * (s + k) / 90.0
				var n := absf(_noise.get_noise_2d(cos(a) * 60.0 + ring[2] * 9.0, sin(a) * 60.0))
				var d := Vector3(sin(a), 0, cos(a))
				p.append(d * ring[0] + Vector3.DOWN * 40.0)
				p.append(d * (ring[0] + 50.0) + Vector3.UP * (ring[1] * (0.35 + n * 1.5)))
			var normal := (Vector3.UP * 0.7 - p[0].normalized()).normalized()
			kit.quad("mountain", p[0], p[2], p[3], p[1], normal)

	station.spawn = _add(Marker3D.new(), "Spawn", Transform3D(
			Basis.looking_at(Vector3(path_x(62.0) - path_x(72.0), 0, -10)),
			Vector3(path_x(72.0), ground(path_x(72.0), 72.0) + 0.1, 72.0))) as Marker3D


func _path_lanterns() -> void:
	kit.chunk = "path"
	var side := 1.0
	for z: float in [64.0, 53.0, 43.0, 33.0, 24.5]:
		side = -side
		var x := path_x(z) + side * 1.9
		var base := Vector3(x, ground(x, z) - 0.2, z)
		kit.box("wood", MeshKit.at(base + Vector3.UP * 1.2, Vector3(0, 12 * side, 2 * side)), Vector3(0.11, 2.4, 0.11), 0.015)
		var arm := base + Vector3(-side * 0.35, 2.2, 0)
		kit.tube("iron", [base + Vector3.UP * 2.25, arm + Vector3.UP * 0.05], 0.018, 8)
		kit.lathe("iron", MeshKit.at(arm + Vector3.DOWN * 0.1), [Vector2(0.02, 0.12), Vector2(0.11, 0.03), Vector2(0.115, 0.01)], 8)
		kit.cylinder("iron", MeshKit.at(arm + Vector3.DOWN * 0.36), 0.09, 0.03, 8, 0.008)
		for k in 4:
			var o := Vector3(0.075, 0, 0).rotated(Vector3.UP, k * PI * 0.5 + 0.4)
			kit.tube("iron", [arm + o + Vector3.DOWN * 0.1, arm + o + Vector3.DOWN * 0.35], 0.006, 5)
		kit.solid("wood", MeshKit.at(base + Vector3.UP * 1.2), Vector3(0.14, 2.4, 0.14))
		_lamp(arm + Vector3.DOWN * 0.23, battery, 1.5, 9.0, Color(1.0, 0.6, 0.28), 0.0, z < 60.0, "bulb_warm", 0.05)
	# A snapped telegraph line that once ran down to the valley.
	for post: Array in [[Vector3(-9, 0, 50), 4.0, 5.2], [Vector3(-11, 0, 36), -9.0, 5.4], [Vector3(-12, 0, 24), 24.0, 3.1]]:
		var p: Vector3 = post[0]
		p.y = ground(p.x, p.z) - 0.4
		var xf := MeshKit.at(p, Vector3(0, 20, post[1]))
		kit.box("wood", xf * MeshKit.at(Vector3(0, post[2] * 0.5, 0)), Vector3(0.18, post[2], 0.18), 0.02)
		if post[2] > 4.0:
			kit.box("wood", xf * MeshKit.at(Vector3(0, post[2] - 0.5, 0)), Vector3(1.6, 0.1, 0.1), 0.01)
		kit.solid("wood", xf * MeshKit.at(Vector3(0, 1.5, 0)), Vector3(0.2, 3, 0.2))


# --- building shell -----------------------------------------------------------------------------

func _shell() -> void:
	kit.chunk = "shell"
	var front := Rect2(-0.65, 0, 1.3, 2.35)
	kit.wall(X, 16.75, -3, 3, -0.6, 3.9, "plaster", "stone", [front])
	kit.casing("stone", X, 16.75, front, 0.8, 0.24)
	kit.wall(Z, -2.75, 12.5, 16.5, -0.6, 3.9, "stone", "plaster")
	kit.wall(Z, 2.75, 12.5, 16.5, -0.6, 3.9, "plaster", "stone")

	var arch := Rect2(-1.2, 0, 2.4, 2.7)
	var windows: Array[Rect2] = [Rect2(-6.4, 1.3, 1.7, 5.0), Rect2(4.0, 1.3, 1.7, 5.0)]
	var south: Array[Rect2] = [arch, windows[0], windows[1], Rect2(-0.85, 4.8, 1.7, 1.7)]
	kit.wall(X, 12.25, -8.5, 8.5, -0.6, 8.3, "plaster", "stone", south)
	kit.casing("wood", X, 12.25, arch, 0.64, 0.16)
	for w in windows:
		kit.window(X, 12.25, w, 3, 7)
	kit.window(X, 12.25, south[3], 3, 3)

	var lock := Rect2(-1.5, 0, 3.0, 3.0)
	kit.wall(X, -4.25, -8.5, 8.5, -0.6, 8.3, "stone", "plaster", [lock])

	# Hall west wall: study side is papered, the rest is outside stone.
	var study_door := Rect2(5.4, 0, 1.2, 2.25)
	kit.wall(Z, -8.25, -4.0, 1.75, -0.6, 3.9, "stone", "plaster")
	kit.wall(Z, -8.25, 1.75, 10.25, -0.6, 3.9, "wallpaper", "plaster", [study_door])
	kit.wall(Z, -8.25, 10.25, 12.0, -0.6, 3.9, "stone", "plaster")
	kit.wall(Z, -8.25, -4.0, 12.0, 3.9, 8.3, "stone", "plaster", [Rect2(0.4, 4.9, 1.2, 2.2), Rect2(6.4, 4.9, 1.2, 2.2)])
	kit.window(Z, -8.25, Rect2(0.4, 4.9, 1.2, 2.2), 2, 4)
	kit.window(Z, -8.25, Rect2(6.4, 4.9, 1.2, 2.2), 2, 4)
	kit.casing("wood", Z, -8.25, study_door)
	# Hall east wall: machine room behind it.
	var machine_door := Rect2(2.4, 0, 1.2, 2.25)
	var crawl := Rect2(-2.1, 0, 1.2, 1.15)
	kit.wall(Z, 8.25, -4.0, 12.0, -0.6, 4.5, "plaster", "concrete", [machine_door, crawl])
	kit.wall(Z, 8.25, -4.0, 12.0, 4.5, 8.3, "plaster", "stone")
	kit.casing("wood", Z, 8.25, machine_door)
	kit.casing("iron", Z, 8.25, crawl, 0.6, 0.12)

	# Study and secret room.
	var study_windows: Array[Rect2] = [Rect2(3.6, 1.0, 1.1, 1.9), Rect2(7.3, 1.0, 1.1, 1.9)]
	kit.wall(Z, -15.25, 2.0, 10.0, -0.6, 3.9, "stone", "wallpaper", study_windows)
	for w in study_windows:
		kit.window(Z, -15.25, w, 2, 4)
	kit.wall(X, 10.25, -15.5, -8.5, -0.6, 3.9, "wallpaper", "stone")
	kit.wall(X, 1.75, -15.5, -8.5, -0.6, 3.9, "concrete", "wallpaper", [Rect2(-13.6, 0, 1.2, 2.2)])
	kit.wall(Z, -15.25, -1.5, 1.5, -0.6, 2.9, "stone", "concrete")
	kit.wall(Z, -10.75, -1.5, 1.5, -0.6, 2.9, "concrete", "stone")
	kit.wall(X, -1.75, -15.5, -10.5, -0.6, 2.9, "stone", "concrete")

	# Machine room.
	kit.wall(Z, 16.25, -3.0, 7.0, -0.6, 4.5, "concrete", "stone")
	kit.wall(X, 7.25, 8.5, 17.5, -0.6, 5.3, "concrete", "stone", [Rect2(11.9, 0, 1.2, 2.25)])
	kit.wall(X, -3.25, 8.5, 16.5, -0.6, 4.5, "stone", "concrete")

	# Floors: Rect2(x, z, w, d), material, surface.
	for f: Array in [[Rect2(-2.75, 12.25, 5.5, 4.5), "tiles", "stone"], [Rect2(-8.25, -4.25, 16.5, 16.5), "tiles", "stone"],
			[Rect2(-15.25, 1.75, 7, 8.5), "floorboards", "wood"], [Rect2(-15.25, -1.75, 4.5, 3.5), "concrete", "stone"],
			[Rect2(8.25, -3.25, 8, 10.5), "concrete", "stone"], [Rect2(-2.25, -9.1, 4.5, 4.85), "iron", "metal"]]:
		var r: Rect2 = f[0]
		var c := r.get_center()
		kit.block(f[1], MeshKit.at(Vector3(c.x, -0.15, c.y)), Vector3(r.size.x, 0.3, r.size.y), f[2])
	# Ceilings.
	for f: Array in [[Rect2(-2.75, 12.4, 5.5, 4.35), 3.4, "plaster"], [Rect2(-8.25, -4.25, 16.5, 16.5), 8.0, "wood"],
			[Rect2(-15.25, 1.75, 7, 8.5), 3.6, "plaster"], [Rect2(-15.25, -1.75, 4.5, 3.5), 2.6, "concrete"],
			[Rect2(8.25, -3.25, 8, 10.5), 4.2, "concrete"]]:
		var r: Rect2 = f[0]
		var c := r.get_center()
		kit.block(f[2], MeshKit.at(Vector3(c.x, f[1] + 0.15, c.y)), Vector3(r.size.x, 0.3, r.size.y))

	# Stone corner quoins and a plinth give the outside its weight.
	for corner: Vector3 in [Vector3(-8.5, 0, 12.5), Vector3(8.5, 0, 12.5), Vector3(-8.5, 0, -4.5), Vector3(8.5, 0, -4.5)]:
		for i in 14:
			if corner == Vector3(8.5, 0, 12.5) and i < 10:
				continue  # The pump house stands against this corner.
			var wide := i % 2 == 0
			kit.box("stone", MeshKit.at(corner + Vector3(0, -0.1 + i * 0.6, 0)),
					Vector3(0.95 if wide else 0.62, 0.56, 0.62 if wide else 0.95), 0.035)
	# Entrance steps, canopy and the first sign of the city: a brass fan over the door.
	kit.block("stone", MeshKit.at(Vector3(0, -0.15, 17.7)), Vector3(3.4, 0.3, 1.6), "stone", 0.03)
	kit.block("stone", MeshKit.at(Vector3(0, -0.28, 18.7)), Vector3(4.2, 0.3, 1.2), "stone", 0.03)
	kit.box("stone", MeshKit.at(Vector3(0, 2.86, 17.3)), Vector3(2.6, 0.16, 0.9), 0.03)
	for i in 9:
		var a := deg_to_rad(-80.0 + i * 20.0)
		kit.box("brass", Transform3D(Basis(Vector3.BACK, -a), Vector3(sin(a) * 0.36, 3.06 + cos(a) * 0.36, 17.04)),
				Vector3(0.05, 0.46, 0.04), 0.012)
	kit.torus("brass", MeshKit.at(Vector3(0, 3.06, 17.03), Vector3(90, 0, 0)), 0.12, 0.03, 24, 8)
	_door("FrontDoor", MeshKit.at(Vector3(-0.63, 0.01, 16.75)), Vector2(1.26, 2.32))
	_lamp(Vector3(0, 2.68, 17.5), battery, 1.3, 8.0, Color(1.0, 0.62, 0.3), 0.0, true, "bulb_warm", 0.05)


func _roofs() -> void:
	kit.chunk = "roofs"
	_gable(Vector2(-9.1, 9.1), Vector2(-5.0, 13.1), 8.3, 4.2)
	_gable(Vector2(-3.4, 3.4), Vector2(12.5, 17.4), 3.9, 1.7)
	# Wings: flat roofs under a thick snow load.
	for r: Array in [[Rect2(-15.8, 1.3, 7.3, 9.4), 3.9], [Rect2(-15.8, -2.2, 5.5, 3.6), 2.9], [Rect2(8.5, -3.8, 8.3, 11.5), 4.5],
			[Rect2(-2.9, -8.4, 5.8, 3.9), 3.9]]:
		var c: Vector2 = r[0].get_center()
		kit.box("stone", MeshKit.at(Vector3(c.x, r[1] + 0.12, c.y)), Vector3(r[0].size.x, 0.24, r[0].size.y), 0.03)
		kit.box("snow", MeshKit.at(Vector3(c.x, r[1] + 0.42, c.y)), Vector3(r[0].size.x - 0.1, 0.4, r[0].size.y - 0.1), 0.16)
	# Radio mast with anemometer and a red beacon: the landmark for the walk up.
	var foot := Vector3(-5.5, 9.6, 3.0)
	for k in 3:
		var a := TAU * k / 3.0
		kit.tube("iron", [foot + Vector3(sin(a), 0, cos(a)) * 0.6, foot + Vector3(sin(a) * 0.12, 9.0, cos(a) * 0.12)], 0.035, 6)
	for y in 8:
		kit.torus("iron", MeshKit.at(foot + Vector3.UP * (0.8 + y)), lerpf(0.56, 0.16, y / 8.0), 0.016, 12, 5)
	_lamp(foot + Vector3.UP * 9.2, battery, 3.0, 14.0, Color(1.0, 0.1, 0.05), 0.0, false, "bulb_red", 0.13)
	var vane := _add(PoweredSpinner.new(), "Anemometer", MeshKit.at(foot + Vector3.UP * 8.4)) as PoweredSpinner
	vane.circuit = battery
	vane.degrees_per_second = 260.0
	var v := kit.part(vane)
	for k in 3:
		var a := TAU * k / 3.0
		var tip := Vector3(sin(a), 0, cos(a)) * 0.7
		v.tube("iron", [Vector3.ZERO, tip], 0.014, 5)
		v.sphere("iron", tip, 0.1, 10)
	v.flush()
	for chimney: Vector3 in [Vector3(12.5, 5.6, 5.5), Vector3(14.5, 5.2, 5.5)]:
		kit.cylinder("iron", MeshKit.at(chimney), 0.28, 2.4, 16, 0.03)
		kit.cylinder("snow", MeshKit.at(chimney + Vector3.UP * 1.24), 0.29, 0.14, 16, 0.06)


func _gable(xs: Vector2, zs: Vector2, eave: float, rise: float) -> void:
	var mid := (xs.x + xs.y) * 0.5
	var half := (xs.y - xs.x) * 0.5
	var length := zs.y - zs.x
	var angle := atan2(rise, half)
	var slope := sqrt(rise * rise + half * half)
	for side: float in [-1.0, 1.0]:
		var center := Vector3(mid + side * half * 0.5, eave + rise * 0.5, (zs.x + zs.y) * 0.5)
		var basis := Basis(Vector3.BACK, -side * angle)
		kit.box("wood", Transform3D(basis, center), Vector3(slope + 0.1, 0.16, length), 0.02)
		kit.box("snow", Transform3D(basis, center + basis.y * 0.24), Vector3(slope + 0.05, 0.36, length - 0.1), 0.14)
	for z: float in [zs.x + 0.6, zs.y - 0.6]:
		var normal := Vector3(0, 0, signf(z - (zs.x + zs.y) * 0.5))
		kit.triangle("stone", Vector3(xs.x + 0.6, eave, z), Vector3(xs.y - 0.6, eave, z), Vector3(mid, eave + rise - 0.25, z),
				normal, normal, normal)


# --- interiors ----------------------------------------------------------------------------------

func _hall() -> void:
	kit.chunk = "hall"
	kit.panelling(Z, -8.0, 1.0, -4.0, 12.0, [Vector2(5.2, 6.8)])
	kit.panelling(Z, 8.0, -1.0, -4.0, 4.3, [Vector2(2.2, 3.8), Vector2(-2.3, -0.7)])
	kit.panelling(X, 12.0, -1.0, -8.0, 8.0, [Vector2(-1.4, 1.4)])
	kit.panelling(X, -4.0, 1.0, -8.0, 8.0, [Vector2(-2.9, 2.9)])
	kit.panelling(Z, -2.5, 1.0, 12.5, 16.5)
	kit.panelling(Z, 2.5, -1.0, 12.5, 16.5)
	for z: float in [-4.0, 12.0]:
		kit.cornice(X, z, 1.0 if z < 0.0 else -1.0, -8.0, 8.0, 8.0)
	for x: float in [-8.0, 8.0]:
		kit.cornice(Z, x, 1.0 if x < 0.0 else -1.0, -4.0, 12.0, 8.0)
	for z: float in [-1.4, 1.4, 4.2, 7.0, 9.8]:
		kit.box("wood", MeshKit.at(Vector3(0, 7.82, z)), Vector3(16, 0.36, 0.3), 0.03)
	for x: float in [-3.0, 3.0]:
		kit.box("wood", MeshKit.at(Vector3(x, 7.72, 4)), Vector3(0.24, 0.22, 16), 0.03)

	_pendant(Vector3(0, 6.3, 4), 7.6, mains, 5.0, 14.0, 1.3, Color(1.0, 0.76, 0.5), 2.2)
	_sconce(Vector3(-7.95, 2.5, 3.4), Vector3.RIGHT, 0.5, true)
	_sconce(Vector3(-7.95, 2.5, 9.6), Vector3.RIGHT, 0.75)
	_sconce(Vector3(-4.2, 2.5, -3.95), Vector3.BACK, 0.9)
	_sconce(Vector3(4.2, 2.5, -3.95), Vector3.BACK, 1.0, false, true)
	_sconce(Vector3(2.45, 2.3, 14.6), Vector3.LEFT, 0.6)

	# Runner from the entrance to the machine, coat rack, bench, crates.
	kit.box("cloth_red", MeshKit.at(Vector3(0, 0.008, 11.6)), Vector3(1.7, 0.016, 7.6), 0.006)
	for x: float in [-0.76, 0.76]:
		kit.box("cloth_gold", MeshKit.at(Vector3(x, 0.017, 11.6)), Vector3(0.06, 0.004, 7.5))
	kit.box("wood", MeshKit.at(Vector3(-2.42, 1.75, 14.4)), Vector3(0.05, 0.14, 1.8), 0.015)
	for i in 5:
		var p := Vector3(-2.4, 1.75, 13.65 + i * 0.37)
		kit.tube("brass", [p, p + Vector3(0.12, -0.02, 0), p + Vector3(0.15, 0.06, 0)], 0.01, 6)
		if i in [1, 3]:
			kit.lathe("leather", MeshKit.at(p + Vector3(0.12, -1.02, 0)), [Vector2(0.2, 0.0), Vector2(0.17, 0.5), Vector2(0.15, 0.85), Vector2(0.04, 1.02)], 10)
	kit.block("wood", MeshKit.at(Vector3(2.15, 0.44, 14.6)), Vector3(0.45, 0.07, 1.6), "wood", 0.015)
	for z: float in [13.95, 15.25]:
		kit.box("wood", MeshKit.at(Vector3(2.15, 0.2, z)), Vector3(0.4, 0.4, 0.07), 0.01)
	_paper(Vector3(2.1, 0.48, 14.4), 80, "invitation")
	# Someone left a lantern burning beside the letter.
	kit.cylinder("iron", MeshKit.at(Vector3(2.15, 0.5, 14.95)), 0.08, 0.04, 12, 0.01)
	kit.cylinder("glass", MeshKit.at(Vector3(2.15, 0.62, 14.95)), 0.06, 0.2, 12)
	kit.lathe("iron", MeshKit.at(Vector3(2.15, 0.72, 14.95)), [Vector2(0.09, 0), Vector2(0.03, 0.07), Vector2(0.0, 0.08)], 12)
	_lamp(Vector3(2.15, 0.62, 14.95), battery, 1.1, 6.5, Color(1.0, 0.6, 0.28), 0.0, true, "bulb_warm", 0.03)
	_crate(Vector3(7.45, 0, -1.5), 0.7, 4)
	_crate(Vector3(7.3, 0, -3.3), 0.6, -12)
	_crate(Vector3(-7.2, 0, 11.1), 0.6, 20)
	_canister(Vector3(6.6, 0, -3.5))
	_zone("ZoneHall", Vector3(0, 4, 4), Vector3(16, 8, 16), &"ReverbHall", 0.45)
	_zone("ZoneVestibule", Vector3(0, 1.7, 14.3), Vector3(5, 3.4, 4.4), &"ReverbRoom", 0.35)
	_probe(Vector3(0, 4.0, 4.0), Vector3(16.4, 8.2, 16.4))
	_probe(Vector3(0, 1.7, 14.3), Vector3(5.4, 3.6, 4.6))


func _gallery() -> void:
	kit.chunk = "gallery"
	# Decks at y 4: north, west and east strips. Stairs rise along the east wall.
	for r: Rect2 in [Rect2(-8, -4, 16, 2.5), Rect2(-8, -1.5, 2.5, 13.5), Rect2(5.5, -1.5, 2.5, 5.9)]:
		var c := r.get_center()
		kit.block("floorboards", MeshKit.at(Vector3(c.x, 3.9, c.y)), Vector3(r.size.x, 0.2, r.size.y), "wood")
	kit.box("wood", MeshKit.at(Vector3(0, 3.84, -1.5)), Vector3(11, 0.36, 0.14), 0.03)
	kit.box("wood", MeshKit.at(Vector3(-5.5, 3.84, 5.25)), Vector3(0.14, 0.36, 13.5), 0.03)
	kit.box("wood", MeshKit.at(Vector3(5.5, 3.84, 1.45)), Vector3(0.14, 0.36, 5.9), 0.03)
	kit.railing("brass", Vector3(-5.5, 4, -1.5), Vector3(5.5, 4, -1.5))
	kit.railing("brass", Vector3(-5.5, 4, -1.5), Vector3(-5.5, 4, 11.9))
	kit.railing("brass", Vector3(5.5, 4, -1.5), Vector3(5.5, 4, 4.4))
	kit.railing("brass", Vector3(5.5, 4, 4.4), Vector3(6.2, 4, 4.4))
	for p: Vector2 in [Vector2(-5.5, -1.5), Vector2(-5.5, 2.4), Vector2(-5.5, 7.6), Vector2(-5.5, 11.4),
			Vector2(5.5, -1.5), Vector2(5.5, 4.2), Vector2(-2.2, -1.5), Vector2(2.2, -1.5)]:
		_column(Vector3(p.x, 0, p.y), 3.66)
	const STEPS := 22
	for i in STEPS:
		var top := 4.0 * (i + 1) / STEPS
		var z := 11.0 - 0.3 * (i + 0.5)
		kit.block("wood", MeshKit.at(Vector3(7.1, top * 0.5, z)), Vector3(1.78, top, 0.3), "wood")
		kit.box("floorboards", MeshKit.at(Vector3(7.08, top - 0.015, z + 0.02)), Vector3(1.86, 0.04, 0.34), 0.012)
	var rail := PackedVector3Array()
	for i in range(0, STEPS + 1, 2):
		var p := Vector3(6.24, 4.0 * i / STEPS, 11.0 - 0.3 * i)
		kit.cylinder("brass", MeshKit.at(p + Vector3.UP * 0.5), 0.02, 1.0, 8)
		rail.append(p + Vector3.UP)
	kit.tube("brass", rail, 0.032)
	kit.sphere("brass", rail[0], 0.08, 14)

	# Reading place under the big west window, with Marenholt's logbook and her telescope.
	_desk(MeshKit.at(Vector3(-7.3, 4, 9.6), Vector3(0, 90, 0)))
	_paper(Vector3(-7.25, 4.79, 9.5), 95, "barometer_log")
	_lamp(Vector3(-7.4, 5.25, 10.2), battery, 0.7, 4.5, Color(1.0, 0.62, 0.3), 0.0, true, "bulb_warm", 0.045)
	kit.cylinder("brass", MeshKit.at(Vector3(-7.4, 4.8, 10.2)), 0.08, 0.03, 16, 0.008)
	kit.cylinder("brass", MeshKit.at(Vector3(-7.4, 5.0, 10.2)), 0.01, 0.42, 8)
	var tripod := Vector3(-6.9, 4, 7.0)
	for k in 3:
		var a := TAU * k / 3.0
		kit.tube("wood", [tripod + Vector3(sin(a), 0, cos(a)) * 0.45, tripod + Vector3.UP * 1.25], 0.022, 6)
	var tube := Transform3D(Basis(Vector3.BACK, deg_to_rad(38.0)), tripod + Vector3(0, 1.35, 0))
	kit.cylinder("brass", tube, 0.07, 1.1, 18, 0.01)
	kit.cylinder("brass", tube * MeshKit.at(Vector3(0, 0.62, 0)), 0.09, 0.2, 18, 0.012)
	kit.cylinder("black", tube * MeshKit.at(Vector3(0, -0.62, 0)), 0.035, 0.16, 12)
	_sconce(Vector3(0, 5.9, -3.95), Vector3.BACK, 1.1)
	_sconce(Vector3(7.95, 5.9, 1.5), Vector3.LEFT, 1.2)
	_bookcase(MeshKit.at(Vector3(-4.6, 4, -3.8)), 2.2, 2.3, 31)
	_bookcase(MeshKit.at(Vector3(4.6, 4, -3.8)), 2.2, 2.3, 32)


func _column(base: Vector3, height: float) -> void:
	kit.box("stone", MeshKit.at(base + Vector3.UP * 0.12), Vector3(0.46, 0.24, 0.46), 0.03)
	kit.lathe("wood", MeshKit.at(base), [Vector2(0.2, 0.24), Vector2(0.21, 0.32), Vector2(0.155, 0.4), Vector2(0.135, height - 0.42),
			Vector2(0.17, height - 0.36), Vector2(0.15, height - 0.3), Vector2(0.24, height - 0.05), Vector2(0.24, height)], 18)
	for y: float in [0.42, height - 0.44]:
		kit.torus("brass", MeshKit.at(base + Vector3.UP * y), 0.152, 0.016, 20, 6)
	kit.solid("wood", MeshKit.at(base + Vector3.UP * height * 0.5), Vector3(0.36, height, 0.36))


func _desk(xf: Transform3D) -> void:
	kit.block("wood", xf * MeshKit.at(Vector3(0, 0.755, 0)), Vector3(1.7, 0.05, 0.8), "wood", 0.015)
	kit.box("leather", xf * MeshKit.at(Vector3(0, 0.782, 0.05)), Vector3(1.1, 0.006, 0.55), 0.002)
	for x: float in [-0.6, 0.6]:
		kit.block("wood", xf * MeshKit.at(Vector3(x, 0.365, 0)), Vector3(0.42, 0.73, 0.72), "wood", 0.015)
		for y in 3:
			kit.box("wood", xf * MeshKit.at(Vector3(x, 0.17 + y * 0.215, 0.365)), Vector3(0.36, 0.185, 0.02), 0.008)
			kit.sphere("brass", xf * Vector3(x, 0.17 + y * 0.215, 0.39), 0.014, 8)


func _bookcase(xf: Transform3D, width: float, height: float, book_seed: int, k: MeshKit = null, solid := true) -> void:
	if k == null:
		k = kit
	var rng := RandomNumberGenerator.new()
	rng.seed = book_seed
	k.box("wood", xf * MeshKit.at(Vector3(0, height * 0.5, -0.15)), Vector3(width, height, 0.03))
	for x: float in [-width * 0.5 + 0.03, width * 0.5 - 0.03]:
		k.box("wood", xf * MeshKit.at(Vector3(x, height * 0.5, 0)), Vector3(0.06, height, 0.33), 0.01)
	k.box("wood", xf * MeshKit.at(Vector3(0, height, 0.01)), Vector3(width + 0.1, 0.08, 0.4), 0.02)
	k.box("wood", xf * MeshKit.at(Vector3(0, 0.05, 0.01)), Vector3(width, 0.1, 0.35), 0.01)
	var shelves := int(height / 0.42)
	for s in shelves:
		var y := 0.1 + (height - 0.14) * s / shelves
		k.box("wood", xf * MeshKit.at(Vector3(0, y, 0)), Vector3(width - 0.1, 0.03, 0.3), 0.005)
		var x := -width * 0.5 + 0.08
		while x < width * 0.5 - 0.12:
			if rng.randf() < 0.07:
				x += rng.randf_range(0.08, 0.3)
				continue
			var w := rng.randf_range(0.022, 0.06)
			var h := rng.randf_range(0.21, 0.31)
			var d := rng.randf_range(0.15, 0.21)
			var lean := rng.randf_range(4.0, 11.0) if rng.randf() < 0.08 else 0.0
			var mat: String = ["book_a", "book_b", "book_c", "book_d"][rng.randi() % 4]
			var book := xf * MeshKit.at(Vector3(x + w * 0.5, y + 0.016 + h * 0.5, 0.02), Vector3(0, 0, -lean))
			k.box(mat, book, Vector3(w, h, d), 0.004)
			if w > 0.035:
				k.box("cloth_gold", book * MeshKit.at(Vector3(0, h * 0.3, d * 0.5)), Vector3(w * 0.8, 0.012, 0.003))
			x += w + 0.003 + (0.03 if lean > 0.0 else 0.0)
	if solid:
		k.solid("wood", xf * MeshKit.at(Vector3(0, height * 0.5, 0)), Vector3(width, height, 0.36))


## The Weight Barometer: nested brass rings around a glowing core, with a tiny city on top.
func _orrery() -> void:
	kit.chunk = "orrery"
	var base := Vector3(0, 0, 4)
	kit.lathe("stone", MeshKit.at(base), [Vector2(2.0, 0), Vector2(2.0, 0.18), Vector2(1.8, 0.2), Vector2(1.8, 0.38), Vector2(1.55, 0.42), Vector2(0, 0.42)], 48)
	kit.lathe("brass", MeshKit.at(base), [Vector2(1.0, 0.42), Vector2(0.95, 0.55), Vector2(0.4, 0.8), Vector2(0.24, 1.2), Vector2(0.2, 1.75), Vector2(0.34, 1.9), Vector2(0.1, 2.05)], 32)
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 1.95
	cylinder.height = 0.4
	kit.solid_shape("stone", MeshKit.at(base + Vector3.UP * 0.2), cylinder)
	var column := CylinderShape3D.new()
	column.radius = 0.9
	column.height = 4.4
	kit.solid_shape("metal", MeshKit.at(base + Vector3.UP * 2.6), column)
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector3(sin(a), 0, cos(a))
		var face := Transform3D(Basis.looking_at(-d, Vector3.UP) * Basis(Vector3.RIGHT, deg_to_rad(50.0)), base + d * 1.25 + Vector3.UP * 0.62)
		kit.cylinder("brass", face, 0.2, 0.12, 24, 0.02)
		kit.cylinder("dial", face * MeshKit.at(Vector3(0, 0.055, 0)), 0.165, 0.02, 24)
		kit.box("black", face * MeshKit.at(Vector3(0.03, 0.07, 0.03), Vector3(0, 40 + i * 31, 0)), Vector3(0.012, 0.006, 0.2))
	var core := base + Vector3.UP * 3.4
	var glow := _lamp(core, mains, 2.6, 9.0, Color(1.0, 0.58, 0.24), 2.6, false, "glow_amber", 0.24)
	glow.name = "BarometerCore"
	var axes: Array[Vector3] = [Vector3(0.2, 1, 0.1), Vector3(1, 0.3, 0), Vector3(0.1, 0.4, 1)]
	for i in 3:
		var ring := _add(PoweredSpinner.new(), "Ring", MeshKit.at(core, Vector3(20 + i * 35, i * 50, i * 25))) as PoweredSpinner
		ring.circuit = mains
		ring.axis = axes[i]
		ring.degrees_per_second = [14.0, -22.0, 34.0][i]
		var r := kit.part(ring)
		var radius: float = [1.75, 1.35, 0.95][i]
		r.torus("brass", MeshKit.at(Vector3.ZERO), radius, 0.045, 72, 10)
		r.torus("brass", MeshKit.at(Vector3.ZERO), radius - 0.1, 0.014, 72, 6)
		for t in 36:
			var a := TAU * t / 36.0
			r.box("brass", MeshKit.at(Vector3(sin(a), 0, cos(a)) * (radius - 0.05), Vector3(0, rad_to_deg(a), 0)), Vector3(0.012, 0.03, 0.1))
		r.sphere("brass", Vector3(radius, 0, 0), 0.13, 16)
		r.sphere("dial", Vector3(-radius, 0, 0), 0.08, 14)
		r.flush()
	# Fixed yoke and the miniature that nobody at the station would explain.
	kit.tube("brass", [base + Vector3.UP * 2.0, base + Vector3(0, 2.1, 0.0)], 0.1)
	var arm := PackedVector3Array()
	for i in 13:
		var a := lerpf(PI, 0.0, i / 12.0)
		arm.append(core + Vector3(0, cos(a) * 1.95, sin(a) * 1.95))
	kit.tube("brass", arm, 0.045, 10)
	var top := core + Vector3.UP * 2.0
	kit.lathe("brass", MeshKit.at(top), [Vector2(0.02, -0.2), Vector2(0.4, 0.0), Vector2(0.42, 0.05), Vector2(0, 0.06)], 28)
	for i in 14:
		var a := i * 2.399
		var d := 0.34 * sqrt(i / 14.0)
		var h := lerpf(0.5, 0.14, i / 14.0)
		kit.lathe("brass", MeshKit.at(top + Vector3(sin(a) * d, 0.05, cos(a) * d)), [Vector2(0.04, 0), Vector2(0.034, h * 0.7), Vector2(0.045, h * 0.72), Vector2(0.0, h)], 8)
	var ticking := AudioStreamPlayer3D.new()
	ticking.stream = load("res://assets/audio/orrery.res")
	ticking.volume_db = -14.0
	ticking.unit_size = 4.0
	ticking.bus = &"SFX"
	ticking.area_mask = 16
	_add(ticking, "Ticking", MeshKit.at(core))
	(station.get_node("Ring") as PoweredSpinner).loop = ticking


func _study() -> void:
	kit.chunk = "study"
	kit.panelling(Z, -15.0, 1.0, 2.0, 10.0, [], 0.95)
	kit.panelling(X, 10.0, -1.0, -15.0, -8.5, [], 0.95)
	kit.panelling(Z, -8.5, -1.0, 2.0, 10.0, [Vector2(5.2, 6.8)], 0.95)
	kit.panelling(X, 2.0, 1.0, -15.0, -8.5, [Vector2(-13.8, -12.2)], 0.95)
	kit.cornice(X, 10.0, -1.0, -15.0, -8.5, 3.6)
	kit.cornice(X, 2.0, 1.0, -15.0, -8.5, 3.6)
	kit.cornice(Z, -15.0, 1.0, 2.0, 10.0, 3.6)
	kit.cornice(Z, -8.5, -1.0, 2.0, 10.0, 3.6)
	var door := _door("StudyDoor", MeshKit.at(Vector3(-8.25, 0.01, 6.58), Vector3(0, 90, 0)), Vector2(1.16, 2.22))
	door.open_angle = 95.0
	kit.box("cloth_red", MeshKit.at(Vector3(-12, 0.01, 6)), Vector3(3.6, 0.02, 4.6), 0.008)
	kit.box("cloth_gold", MeshKit.at(Vector3(-12, 0.021, 6)), Vector3(3.2, 0.003, 4.2))
	kit.box("cloth_red", MeshKit.at(Vector3(-12, 0.024, 6)), Vector3(3.08, 0.003, 4.08))
	_desk(MeshKit.at(Vector3(-12.2, 0, 7.4), Vector3(0, 180, 0)))
	_paper(Vector3(-12.05, 0.79, 7.3), 170, "duty_note")
	_recorder(Vector3(-12.75, 0.785, 7.45), 195, "marenholt_silo")
	# Banker's lamp on the battery circuit: the first warm light inside.
	var lamp := Vector3(-11.55, 0.785, 7.55)
	kit.cylinder("brass", MeshKit.at(lamp + Vector3.UP * 0.015), 0.09, 0.03, 20, 0.008)
	kit.cylinder("brass", MeshKit.at(lamp + Vector3.UP * 0.2), 0.011, 0.38, 8)
	kit.lathe("book_b", MeshKit.at(lamp + Vector3.UP * 0.4), [Vector2(0.03, 0.08), Vector2(0.13, 0.02), Vector2(0.16, -0.05)], 20)
	_lamp(lamp + Vector3.UP * 0.33, battery, 1.6, 7.0, Color(1.0, 0.66, 0.34), 0.0, true, "bulb_warm", 0.035)
	_chair(MeshKit.at(Vector3(-12.2, 0, 8.4), Vector3(0, 170, 0)))
	_chair(MeshKit.at(Vector3(-9.6, 0, 3.2), Vector3(0, -40, 0)))
	_pendant(Vector3(-12, 2.75, 5.2), 3.6, mains, 2.6, 9.0, 0.6)
	_bookcase(MeshKit.at(Vector3(-13.9, 0, 9.78), Vector3(0, 180, 0)), 1.9, 2.7, 5)
	_bookcase(MeshKit.at(Vector3(-11.9, 0, 9.78), Vector3(0, 180, 0)), 1.9, 2.7, 6)
	_bookcase(MeshKit.at(Vector3(-9.9, 0, 9.78), Vector3(0, 180, 0)), 1.9, 2.7, 7)

	# The shelf that is not a shelf.
	var shelf := _add(SecretShelf.new(), "SecretShelf", MeshKit.at(Vector3(-13, 0, 2.24))) as SecretShelf
	var body := _add(AnimatableBody3D.new(), "Body", Transform3D.IDENTITY, shelf) as AnimatableBody3D
	_shape(body, Vector3(1.7, 2.5, 0.34), Vector3(0, 1.25, 0))
	var k := kit.part(body)
	_bookcase(Transform3D.IDENTITY, 1.7, 2.45, 77, k, false)
	k.box("brass", MeshKit.at(Vector3(0.42, 1.36, 0.1), Vector3(14, 0, 0)), Vector3(0.05, 0.27, 0.2), 0.006)
	k.flush()
	var book := _add(StaticBody3D.new(), "OddBook", MeshKit.at(Vector3(0.42, 1.36, 0.2)), body) as StaticBody3D
	book.collision_layer = 8
	_shape(book, Vector3(0.1, 0.3, 0.12))
	shelf.body = body
	shelf.trigger = _usable(book, "Messingbuch herausziehen")
	shelf.slide = Vector3(1.75, 0, 0)
	for i in 6:  # Scratches on the floor give the secret away.
		kit.box("black", MeshKit.at(Vector3(-11.5, 0.002, 2.12 + i * 0.05)), Vector3(1.3 - i * 0.09, 0.003, 0.006))
	_zone("ZoneStudy", Vector3(-11.75, 1.8, 6), Vector3(6.5, 3.6, 8), &"ReverbRoom", 0.25)
	_probe(Vector3(-11.75, 1.8, 6), Vector3(6.9, 3.8, 8.4), Color(0.11, 0.115, 0.14))


func _chair(xf: Transform3D) -> void:
	kit.box("leather", xf * MeshKit.at(Vector3(0, 0.46, 0)), Vector3(0.48, 0.08, 0.46), 0.03)
	kit.box("leather", xf * MeshKit.at(Vector3(0, 0.86, -0.22), Vector3(-9, 0, 0)), Vector3(0.44, 0.5, 0.06), 0.025)
	for x: float in [-0.21, 0.21]:
		kit.box("wood", xf * MeshKit.at(Vector3(x, 0.21, 0.19)), Vector3(0.045, 0.42, 0.045), 0.008)
		kit.box("wood", xf * MeshKit.at(Vector3(x, 0.55, -0.22), Vector3(-7, 0, 0)), Vector3(0.045, 1.12, 0.045), 0.008)
	kit.solid("wood", xf * MeshKit.at(Vector3(0, 0.45, 0)), Vector3(0.5, 0.9, 0.5))


func _secret_room() -> void:
	kit.chunk = "secret"
	kit.block("wood", MeshKit.at(Vector3(-13, 0.74, -1.1)), Vector3(1.5, 0.05, 0.6), "wood", 0.012)
	for x: float in [-13.65, -12.35]:
		kit.box("wood", MeshKit.at(Vector3(x, 0.36, -1.1)), Vector3(0.07, 0.72, 0.5), 0.01)
	_paper(Vector3(-13.15, 0.77, -1.05), -8, "hidden_letter")
	# Sealed glass vessels. One of them still glows.
	for i in 9:
		var p := Vector3(-14.6 + (i % 3) * 0.32, 0.36 + (i / 3) * 0.62, -1.28)
		if i % 3 == 0:
			kit.box("wood", MeshKit.at(p + Vector3(0.32, -0.03, 0)), Vector3(1.05, 0.04, 0.4), 0.006)
		kit.cylinder("brass", MeshKit.at(p + Vector3.UP * 0.02), 0.09, 0.04, 16, 0.008)
		kit.cylinder("glass", MeshKit.at(p + Vector3.UP * 0.19), 0.075, 0.3, 16)
		kit.lathe("brass", MeshKit.at(p + Vector3.UP * 0.34), [Vector2(0.09, 0), Vector2(0.085, 0.04), Vector2(0.03, 0.07), Vector2(0, 0.09)], 16)
	_lamp(Vector3(-14.28, 1.17, -1.28), battery, 0.9, 5.0, Color(1.0, 0.5, 0.2), 0.0, true, "glow_amber", 0.05, true)
	_zone("ZoneSecret", Vector3(-13, 1.3, 0), Vector3(4, 2.6, 3), &"ReverbRoom", 0.4)
	_probe(Vector3(-13, 1.3, 0), Vector3(4.4, 2.8, 3.4), Color(0.07, 0.07, 0.08))


func _machine_room() -> void:
	kit.chunk = "machine"
	var door := _door("MachineDoor", MeshKit.at(Vector3(8.25, 0.01, 3.58), Vector3(0, 90, 0)), Vector2(1.16, 2.22), "iron")
	door.locked = true
	door.bolt_side = 1
	door.locked_text = "Von innen verriegelt."
	# Generator: bed, stator housing, flywheel.
	var g := Vector3(13.2, 0, 4.2)
	kit.block("concrete", MeshKit.at(g + Vector3.UP * 0.15), Vector3(4.2, 0.3, 2.4), "stone", 0.03)
	var along := MeshKit.at(g + Vector3(0.3, 1.25, 0), Vector3(0, 0, 90))
	kit.cylinder("iron", along, 0.8, 1.9, 36, 0.06)
	for y: float in [-0.75, -0.25, 0.25, 0.75]:
		kit.torus("iron", along * MeshKit.at(Vector3(0, y, 0)), 0.81, 0.035, 40, 8)
	kit.cylinder("brass", along * MeshKit.at(Vector3(0, -1.05, 0)), 0.42, 0.24, 28, 0.03)
	for z: float in [-0.55, 0.55]:
		kit.box("iron", MeshKit.at(g + Vector3(0.3, 0.42, z)), Vector3(1.7, 0.4, 0.26), 0.03)
	kit.box("iron", MeshKit.at(g + Vector3(-1.55, 0.75, 0)), Vector3(0.28, 0.95, 0.4), 0.04)
	kit.tube("iron", [g + Vector3(-1.8, 1.25, 0), g + Vector3(-0.6, 1.25, 0)], 0.075, 14)
	kit.solid("metal", MeshKit.at(g + Vector3(-0.1, 1.15, 0)), Vector3(3.2, 1.8, 2.0))
	var wheel := _add(PoweredSpinner.new(), "Flywheel", MeshKit.at(g + Vector3(-1.05, 1.25, 0))) as PoweredSpinner
	wheel.circuit = mains
	wheel.axis = Vector3.RIGHT
	wheel.degrees_per_second = 420.0
	var w := kit.part(wheel)
	w.torus("iron", MeshKit.at(Vector3.ZERO, Vector3(0, 0, 90)), 0.86, 0.085, 48, 10)
	w.cylinder("iron", MeshKit.at(Vector3.ZERO, Vector3(0, 0, 90)), 0.17, 0.22, 20, 0.02)
	for s in 6:
		w.box("iron", MeshKit.at(Vector3.ZERO, Vector3(s * 60, 0, 0)) * MeshKit.at(Vector3(0, 0.46, 0)), Vector3(0.06, 0.72, 0.1), 0.015)
	w.flush()
	var hum := AudioStreamPlayer3D.new()
	hum.stream = load("res://assets/audio/generator.res")
	hum.volume_db = -8.0
	hum.unit_size = 4.0
	hum.max_distance = 45.0
	hum.bus = &"SFX"
	hum.area_mask = 16
	hum.attenuation_filter_cutoff_hz = 1800.0
	_add(hum, "GeneratorHum", MeshKit.at(g + Vector3.UP * 1.2))
	wheel.loop = hum

	# Pipes, tank, valve wheels.
	for i in 3:
		var z := 6.65 - i * 0.26
		kit.tube("iron" if i != 1 else "brass", [Vector3(8.6, 3.5 - i * 0.05, z), Vector3(15.7, 3.5 - i * 0.05, z), Vector3(15.7, 0.0, z)], 0.075 - i * 0.012, 12)
	for x: float in [9.6, 11.6, 13.6, 15.2]:
		kit.box("iron", MeshKit.at(Vector3(x, 3.5, 6.45)), Vector3(0.06, 0.3, 1.0), 0.01)
	kit.lathe("iron", MeshKit.at(Vector3(9.6, 0, 6.1)), [Vector2(0.62, 0.0), Vector2(0.62, 2.1), Vector2(0.45, 2.4), Vector2(0, 2.5)], 28)
	for y: float in [0.3, 1.1, 1.9]:
		kit.torus("brass", MeshKit.at(Vector3(9.6, y, 6.1)), 0.625, 0.02, 36, 6)
	kit.solid("metal", MeshKit.at(Vector3(9.6, 1.2, 6.1)), Vector3(1.1, 2.4, 1.1))
	kit.torus("brass", MeshKit.at(Vector3(9.6, 1.4, 5.38), Vector3(90, 0, 0)), 0.16, 0.018, 28, 8)
	kit.tube("brass", [Vector3(9.44, 1.4, 5.38), Vector3(9.76, 1.4, 5.38)], 0.012, 6)
	kit.tube("brass", [Vector3(9.6, 1.4, 5.6), Vector3(9.6, 1.4, 5.36)], 0.02, 8)

	# Switchboard on the east wall with the main breaker.
	kit.block("iron", MeshKit.at(Vector3(15.88, 1.35, 0)), Vector3(0.24, 2.3, 2.6), "metal", 0.02)
	kit.box("black", MeshKit.at(Vector3(15.75, 1.4, 0)), Vector3(0.03, 2.0, 2.4), 0.008)
	for i in 4:
		var p := Vector3(15.73, 2.05, -0.9 + i * 0.6)
		var face := MeshKit.at(p, Vector3(0, 0, 90))
		kit.cylinder("brass", face, 0.15, 0.05, 24, 0.012)
		kit.cylinder("dial", face * MeshKit.at(Vector3(0, 0.024, 0)), 0.125, 0.012, 24)
		kit.box("black", MeshKit.at(p + Vector3(-0.034, 0, 0), Vector3(-35 + i * 9, 0, 0)), Vector3(0.004, 0.11, 0.008))
	var breaker := _add(BreakerLever.new(), "MainBreaker", MeshKit.at(Vector3(15.7, 1.2, 0), Vector3(0, -90, 0))) as BreakerLever
	var body := _add(StaticBody3D.new(), "Body", Transform3D.IDENTITY, breaker) as StaticBody3D
	body.collision_layer = 8
	_shape(body, Vector3(0.5, 0.95, 0.24), Vector3(0, 0.12, 0.1))
	var b := kit.part(breaker)
	b.box("brass", MeshKit.at(Vector3(0, 0, 0.03)), Vector3(0.36, 0.5, 0.05), 0.012)
	for x: float in [-0.11, 0.11]:
		b.box("brass", MeshKit.at(Vector3(x, 0.17, 0.08)), Vector3(0.03, 0.09, 0.08), 0.006)
		b.box("brass", MeshKit.at(Vector3(x, -0.17, 0.08)), Vector3(0.03, 0.09, 0.08), 0.006)
	b.flush()
	var handle := _add(Node3D.new(), "Handle", MeshKit.at(Vector3(0, 0, 0.09), Vector3(-18 + 30, 0, 0)), breaker)
	var h := kit.part(handle)
	for x: float in [-0.11, 0.11]:
		h.box("brass", MeshKit.at(Vector3(x, 0.19, 0)), Vector3(0.022, 0.4, 0.03), 0.004)
	h.tube("wood", [Vector3(-0.16, 0.4, 0), Vector3(0.16, 0.4, 0)], 0.024, 12)
	h.flush()
	breaker.handle = handle
	breaker.circuit = mains
	breaker.interactable = _usable(body, "Hauptschalter umlegen", 0.7)

	# Red battery light leaks through the crawlway and shows the player where to go.
	kit.box("iron", MeshKit.at(Vector3(12, 3.2, -2.95)), Vector3(0.3, 0.3, 0.12), 0.02)
	_lamp(Vector3(12, 3.2, -2.82), battery, 2.6, 12.0, Color(1.0, 0.13, 0.06), 0.0, true, "bulb_red", 0.09)
	_pendant(Vector3(12.4, 3.3, 1.5), 4.2, mains, 3.6, 11.0, 0.15, Color(1.0, 0.82, 0.6), 1.3)
	_recorder(Vector3(10.5, 0.75, -2.55), 0, "reuss_steps")
	kit.block("wood", MeshKit.at(Vector3(10.5, 0.72, -2.6)), Vector3(1.3, 0.06, 0.6), "wood", 0.012)
	for x: float in [9.95, 11.05]:
		kit.box("wood", MeshKit.at(Vector3(x, 0.35, -2.6)), Vector3(0.07, 0.7, 0.5), 0.01)
	kit.box("cloth_red", MeshKit.at(Vector3(14.4, 0.1, -2.2), Vector3(0, 6, 0)), Vector3(1.9, 0.18, 0.75), 0.06)  # Reuß slept here.
	_canister(Vector3(11.5, 0, -2.7))
	_canister(Vector3(11.85, 0, -2.45))
	_crate(Vector3(15.4, 0, 2.7), 0.6, 15)
	_zone("ZoneMachine", Vector3(12.25, 2.1, 2), Vector3(7.5, 4.2, 10), &"ReverbHall", 0.3)
	_probe(Vector3(12.25, 2.1, 2), Vector3(7.9, 4.4, 10.4), Color(0.08, 0.07, 0.08))


# --- north lock and silo ------------------------------------------------------------------------

func _north_lock() -> void:
	kit.chunk = "lock"
	kit.wall(Z, -2.25, -9.1, -4.5, -0.3, 3.9, "stone", "concrete")
	kit.wall(Z, 2.25, -9.1, -4.5, -0.3, 3.9, "concrete", "stone")
	kit.block("concrete", MeshKit.at(Vector3(0, 3.75, -6.8)), Vector3(5, 0.3, 4.7))
	for z: float in [-5.2, -6.4, -7.6, -8.8]:
		for x: float in [-1.92, 1.92]:
			kit.box("iron", MeshKit.at(Vector3(x, 1.8, z)), Vector3(0.16, 3.6, 0.2), 0.02)
		kit.box("iron", MeshKit.at(Vector3(0, 3.5, z)), Vector3(4, 0.2, 0.2), 0.02)

	# Portal frame on the hall side.
	for x: float in [-1.75, 1.75]:
		kit.block("iron", MeshKit.at(Vector3(x, 1.6, -3.9)), Vector3(0.5, 3.2, 0.36), "metal", 0.04)
		for y in 7:
			kit.sphere("brass", Vector3(x, 0.3 + y * 0.44, -3.71), 0.03, 8)
	kit.block("iron", MeshKit.at(Vector3(0, 3.2, -3.9)), Vector3(4.0, 0.42, 0.4), "metal", 0.04)
	var lock := _add(BlastDoor.new(), "NorthLock", MeshKit.at(Vector3(0, 0, -4.25))) as BlastDoor
	lock.circuit = mains
	lock.pressure = pressure
	for side: float in [-1.0, 1.0]:
		var slab := _add(AnimatableBody3D.new(), "Left" if side < 0 else "Right", MeshKit.at(Vector3(side * 0.76, 0, 0)), lock) as AnimatableBody3D
		slab.set_meta("surface", "metal")
		_shape(slab, Vector3(1.52, 3.04, 0.3), Vector3(0, 1.52, 0))
		var k := kit.part(slab)
		k.box("iron", MeshKit.at(Vector3(0, 1.5, 0)), Vector3(1.518, 3.0, 0.26), 0.03)
		for y: float in [0.35, 1.5, 2.65]:
			k.box("iron", MeshKit.at(Vector3(0, y, 0.15)), Vector3(1.4, 0.2, 0.06), 0.02)
			for i in 5:
				k.sphere("brass", Vector3(-0.6 + i * 0.3, y, 0.185), 0.022, 8)
		# Half of the fan emblem on each slab.
		for i in 5:
			var a := deg_to_rad(8.0 + i * 20.0) * side
			k.box("brass", Transform3D(Basis(Vector3.BACK, -a), Vector3(-side * 0.76 + sin(a) * 0.5, 1.75 + cos(a) * 0.5, 0.15)), Vector3(0.05, 0.5, 0.05), 0.012)
		k.flush()
		if side < 0.0:
			lock.left = slab
		else:
			lock.right = slab
	# Control pedestal.
	kit.block("iron", MeshKit.at(Vector3(2.75, 0.55, -3.3)), Vector3(0.5, 1.1, 0.4), "metal", 0.03)
	var pedestal := _add(StaticBody3D.new(), "Panel", MeshKit.at(Vector3(2.75, 1.16, 0.97), Vector3(28, 0, 0)), lock) as StaticBody3D
	pedestal.collision_layer = 8
	_shape(pedestal, Vector3(0.6, 0.16, 0.5))
	var p := kit.part(pedestal)
	p.box("iron", MeshKit.at(Vector3.ZERO), Vector3(0.58, 0.1, 0.46), 0.02)
	p.cylinder("brass", MeshKit.at(Vector3(-0.14, 0.06, -0.06)), 0.1, 0.04, 24, 0.008)
	p.cylinder("dial", MeshKit.at(Vector3(-0.14, 0.078, -0.06)), 0.08, 0.012, 24)
	p.cylinder("brass", MeshKit.at(Vector3(0.14, 0.06, 0.02)), 0.08, 0.04, 24, 0.008)
	p.cylinder("book_a", MeshKit.at(Vector3(0.14, 0.09, 0.02)), 0.055, 0.05, 20, 0.012)
	p.flush()
	lock.panel = _usable(pedestal, "Schleuse öffnen")
	var ready_light := _lamp(Vector3(2.72, 1.32, -3.46), mains, 0.5, 2.5, Color(1.0, 0.6, 0.2), 2.2, false, "glow_amber", 0.022)
	ready_light.name = "PanelLight"
	var warning := OmniLight3D.new()
	warning.light_color = Color(1.0, 0.25, 0.05)
	warning.omni_range = 11.0
	warning.shadow_enabled = true
	_add(warning, "Warning", MeshKit.at(Vector3(0, 3.62, 0.85)), lock)
	kit.sphere("bulb_red", Vector3(0, 3.52, -3.75), 0.07, 14)
	lock.warning_light = warning
	station.blast_door = lock
	_zone("ZoneLock", Vector3(0, 1.8, -6.6), Vector3(4, 3.6, 5.2), &"ReverbShaft", 0.4)
	_probe(Vector3(0, 1.8, -6.7), Vector3(4.4, 3.8, 4.8), Color(0.07, 0.075, 0.09))


func _silo() -> void:
	kit.chunk = "silo"
	var c := MeshKit.at(SILO)
	const DEPTH := -46.0
	# Inner and outer wall, open towards the lock (angle 0 = +Z) below 3.6 m.
	kit.lathe("concrete", c, [Vector2(11, DEPTH), Vector2(11, 0)], 96, true)
	kit.lathe("concrete", c, [Vector2(11, 0), Vector2(11, 3.6)], 66, true, 11.0, 264.0)
	kit.lathe("concrete", c, [Vector2(11, 0), Vector2(11, 3.6)], 20, true, 276.0, 349.0)
	kit.lathe("concrete", c, [Vector2(11, 3.6), Vector2(11, 11)], 96, true)
	kit.lathe("stone", c, [Vector2(13, -2), Vector2(13, 3.6)], 66, false, 9.5, 264.9)
	kit.lathe("stone", c, [Vector2(13, -2), Vector2(13, 3.6)], 20, false, 275.1, 350.5)
	kit.lathe("stone", c, [Vector2(13, 3.6), Vector2(13, 10.6), Vector2(13.4, 10.7), Vector2(13.4, 11.2), Vector2(12.6, 11.4)], 96)
	kit.lathe("concrete", c, [Vector2(0, DEPTH + 0.1), Vector2(11, DEPTH + 0.1)], 48, true)
	# Dome in two leaves, closed for now.
	var dome := PackedVector2Array()
	var dome_in := PackedVector2Array()
	for i in 13:
		var a := deg_to_rad(90.0 * i / 12.0)
		dome.append(Vector2(cos(a) * 12.6, 11.4 + sin(a) * 7.0))
		dome_in.append(Vector2(cos(a) * 11.0, 11.0 + sin(a) * 6.2))
	kit.lathe("iron", c, dome, 64)
	kit.lathe("iron", c, dome_in, 64, true)
	for i in 12:
		var yaw := i * 30.0 + 15.0
		for shell: Array in [[12.62, 11.4, 7.02, 0.14], [10.9, 11.0, 6.1, 0.12]]:
			var rib := PackedVector3Array()
			for s in 10:
				var a := deg_to_rad(90.0 * s / 9.0)
				rib.append(SILO + Vector3(0, shell[1] + sin(a) * shell[2], cos(a) * shell[0]).rotated(Vector3.UP, deg_to_rad(yaw)))
			kit.tube("iron", rib, shell[3], 6)
	# Vertical ribs and ring beams give the shaft its scale.
	for i in 16:
		var a := deg_to_rad(22.5 * i + 11.25)
		var d := Vector3(sin(a), 0, cos(a))
		for span: Vector2 in ([Vector2(DEPTH, -0.3), Vector2(3.7, 11.0)] if i in [0, 15] else [Vector2(DEPTH, 11.0)]):
			kit.box("iron", Transform3D(Basis(Vector3.UP, a), SILO + d * 10.9 + Vector3.UP * (span.x + span.y) * 0.5), Vector3(0.4, span.y - span.x, 0.34))
	for y: float in [-42.0, -34.0, -26.0, -18.0, -10.0, 6.2, 10.6]:
		kit.torus("iron", c * MeshKit.at(Vector3(0, y, 0)), 10.8, 0.24, 72, 8)

	# Walkway ring with railing.
	# The railing stops bodies, but not bullets, thrown things or whatever telekinesis pulls across the shaft.
	var barrier := _add(StaticBody3D.new(), "Railing") as StaticBody3D
	barrier.collision_layer = 128
	const SEGMENTS := 48
	for i in SEGMENTS:
		var a := TAU * (i + 0.5) / SEGMENTS
		var xf := Transform3D(Basis(Vector3.UP, a), SILO + Vector3(sin(a), 0, cos(a)) * 9.6)
		kit.block("iron", xf * MeshKit.at(Vector3(0, -0.06, 0)), Vector3(1.48, 0.12, 2.9), "metal")
		var open := absf(angle_difference(a, 0.0)) < deg_to_rad(11.0) or absf(angle_difference(a, -PI * 0.5)) < deg_to_rad(5.0)
		kit.solid("stone", xf * MeshKit.at(Vector3(0, 6.8 if open else 5.0, 1.55)), Vector3(1.6, 6.0 if open else 10.0, 0.3))
		if absf(angle_difference(a, PI * 0.5)) < deg_to_rad(5.0):
			continue  # Gap for the bridge.
		_shape(barrier, Vector3(1.4, 2.4, 0.08), Vector3.ZERO)
		(barrier.get_child(-1) as CollisionShape3D).transform = xf * MeshKit.at(Vector3(0, 1.2, -1.42))
		var post := SILO + Vector3(sin(a), 0, cos(a)) * 8.18
		kit.cylinder("brass", MeshKit.at(post + Vector3.UP * 0.53), 0.025, 1.06, 8)
		if i % 4 == 0:
			kit.tube("iron", [post + Vector3.DOWN * 0.1, SILO + Vector3(sin(a) * 10.9, -2.2, cos(a) * 10.9)], 0.07, 8)
	for ring: Vector2 in [Vector2(1.06, 0.035), Vector2(0.7, 0.014), Vector2(0.36, 0.014)]:
		var rail := PackedVector3Array()
		for i in 73:
			var a := deg_to_rad(96.0 + i * 348.0 / 72.0)
			rail.append(SILO + Vector3(sin(a) * 8.18, ring.x, cos(a) * 8.18))
		kit.tube("brass", rail, ring.y, 6)
	for a: float in [deg_to_rad(84.0), deg_to_rad(96.0)]:
		kit.cylinder("brass", MeshKit.at(SILO + Vector3(sin(a) * 8.18, 0.56, cos(a) * 8.18)), 0.04, 1.12, 12)
	kit.torus("iron", c * MeshKit.at(Vector3(0, -0.12, 0)), 8.15, 0.14, 96, 8)

	# The rocket. Seen from the walkway only its upper stage rises out of the dark.
	kit.chunk = "rocket"
	var hull := PackedVector2Array([Vector2(3.3, DEPTH + 4.0), Vector2(3.3, -7.0)])
	for i in range(1, 17):
		var t := i / 16.0
		hull.append(Vector2(3.3 * sqrt(maxf(1.0 - pow(t, 1.9), 0.0)), -7.0 + 13.0 * t))
	kit.lathe("hull", c, hull, 64)
	for y: float in [-40.0, -33.0, -26.0, -19.0, -12.5, -7.0]:
		kit.torus("brass", c * MeshKit.at(Vector3(0, y, 0)), 3.31, 0.09, 72, 8)
		for i in 36:
			var a := TAU * i / 36.0
			kit.sphere("brass", SILO + Vector3(sin(a) * 3.31, y + 0.3, cos(a) * 3.31), 0.05, 6)
	for i in 24:  # Fan ornament climbing the nose.
		var a := TAU * i / 24.0
		var strip := PackedVector3Array()
		for s in 9:
			var t := lerpf(0.02, 0.93 if i % 2 else 0.55, s / 8.0)
			var r := 3.31 * sqrt(1.0 - pow(t, 1.9))
			strip.append(SILO + Vector3(sin(a) * r, -7.0 + 13.0 * t, cos(a) * r))
		kit.tube("brass", strip, 0.028, 6)
	kit.sphere("brass", SILO + Vector3.UP * 6.1, 0.24, 20)
	kit.tube("brass", [SILO + Vector3.UP * 6.1, SILO + Vector3.UP * 7.6], 0.04, 8)
	for i in 6:  # Portholes, lit from within.
		var a := TAU * i / 6.0 + 0.26
		var r := 3.31 * sqrt(1.0 - pow(0.36, 1.9)) + 0.0
		var d := Vector3(sin(a), 0.12, cos(a)).normalized()
		var face := Transform3D(Basis.looking_at(-d, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), SILO + Vector3(sin(a) * r, -2.3, cos(a) * r))
		kit.torus("brass", face, 0.36, 0.07, 32, 10)
		kit.cylinder("glow_amber", face, 0.3, 0.08, 28)
	_bridge()

	# Tiers of work lights, switched on one after another from top to bottom.
	for level: float in [8.6, -4.0, -13.0, -22.0, -31.0]:
		var tier: Light3D = null
		for i in 4:
			var a := TAU * i / 4.0 + 0.785
			var light := OmniLight3D.new()
			light.light_color = Color(1.0, 0.8, 0.55) if level > 0.0 else Color(1.0, 0.66, 0.36)
			light.light_energy = 8.0 if level > 0.0 else 4.5
			light.omni_range = 15.0
			light.light_volumetric_fog_energy = 1.6
			var p := SILO + Vector3(sin(a) * 9.4, level, cos(a) * 9.4)
			if tier == null:
				tier = _add(light, "SiloTier", MeshKit.at(p)) as Light3D
			else:
				_add(light, "Work", MeshKit.at(p - tier.position), tier)
			var k := MeshKit.new(tier, mats, true)
			var local := p - tier.position
			var out := Vector3(sin(a), 0, cos(a))
			k.box("bulb_warm", Transform3D(Basis(Vector3.UP, a), local + out * 0.95), Vector3(1.5, 0.12, 0.08), 0.02)
			k.box("iron", Transform3D(Basis(Vector3.UP, a), local + out * 1.05), Vector3(1.7, 0.3, 0.12), 0.02)
			k.flush()
		station.silo_lights.append(tier)
	station.reveal_zone = _zone("ZoneSilo", SILO + Vector3(0, 5, 0), Vector3(21.6, 12, 21.6), &"ReverbShaft", 0.75)
	_probe(SILO + Vector3(6.5, -4, 0), Vector3(23, 48, 23), Color(0.05, 0.055, 0.075))


func _audio() -> void:
	var make := func(node_name: String, sound: String, volume: float, bus: StringName) -> AudioStreamPlayer:
		var p := AudioStreamPlayer.new()
		p.name = node_name
		p.stream = load("res://assets/audio/%s.res" % sound)
		p.volume_db = volume
		p.bus = bus
		station.add_child(p)
		return p
	station.wind = make.call("Wind", "wind", -7.0, &"Ambience")
	station.interior_drone = make.call("Drone", "drone", -50.0, &"Ambience")
	station.music = make.call("RevealMusic", "reveal", -6.0, &"Music")
	station.combat_music = make.call("CombatMusic", "combat", -60.0, &"Music")


# --- pump house ---------------------------------------------------------------------------------

func _pump_house() -> void:
	kit.chunk = "pump"
	var gate := Rect2(13.0, 0, 1.3, 2.35)
	var windows: Array[Rect2] = [Rect2(9.2, 2.4, 1.0, 1.8), Rect2(17.8, 2.4, 1.0, 1.8)]
	kit.wall(Z, 8.25, 12.0, 20.5, -0.6, 5.3, "stone", "stone")
	kit.wall(Z, 17.25, 7.0, 20.5, -0.6, 5.3, "stone", "stone", windows)
	for w in windows:
		kit.window(Z, 17.25, w, 2, 4)
	kit.wall(X, 20.25, 8.0, 17.5, -0.6, 5.3, "stone", "stone", [gate, Rect2(9.6, 2.4, 1.4, 1.8)])
	kit.window(X, 20.25, Rect2(9.6, 2.4, 1.4, 1.8), 3, 4)
	kit.casing("iron", X, 20.25, gate)
	kit.casing("iron", X, 7.25, Rect2(11.9, 0, 1.2, 2.25))
	# Floor with a shallow flooded basin.
	const BASIN := Rect2(9.4, 11.0, 6.0, 5.0)
	for r: Rect2 in [Rect2(8.25, 7.25, 9.25, 3.75), Rect2(8.25, 16, 9.25, 4.5), Rect2(8.25, 11, 1.15, 5), Rect2(15.4, 11, 2.1, 5)]:
		var c := r.get_center()
		kit.block("concrete", MeshKit.at(Vector3(c.x, -0.15, c.y)), Vector3(r.size.x, 0.3, r.size.y), "stone")
	var b := BASIN.get_center()
	kit.block("tiles", MeshKit.at(Vector3(b.x, -0.29, b.y)), Vector3(BASIN.size.x, 0.3, BASIN.size.y), "stone")
	for z: float in [11.0, 16.0]:
		kit.box("iron", MeshKit.at(Vector3(b.x, 0.0, z)), Vector3(BASIN.size.x + 0.1, 0.03, 0.1), 0.01)
	for x: float in [9.4, 15.4]:
		kit.box("iron", MeshKit.at(Vector3(x, 0.0, b.y)), Vector3(0.1, 0.03, BASIN.size.y), 0.01)
	var water := _add(ConductiveWater.new(), "Water", MeshKit.at(Vector3(b.x, 0, b.y))) as ConductiveWater
	water.collision_layer = Hitbox.LAYER
	water.collision_mask = 2 | 64
	water.set_meta("surface", "water")
	_shape(water, Vector3(BASIN.size.x, 0.12, BASIN.size.y), Vector3(0, -0.09, 0))
	water.reactive = Reactive.new()
	water.reactive.name = "Reactive"
	water.add_child(water.reactive)
	var plane := MeshInstance3D.new()
	var plane_mesh := PlaneMesh.new()
	plane_mesh.size = BASIN.size
	plane.mesh = plane_mesh
	plane.set_surface_override_material(0, mats["water"])
	_add(plane, "Surface", MeshKit.at(Vector3(0, -0.03, 0)), water)

	kit.block("concrete", MeshKit.at(Vector3(12.9, 5.15, 13.9)), Vector3(9.25, 0.3, 13.3))
	for z: float in [9.6, 12.3, 15.0, 17.7]:
		kit.box("iron", MeshKit.at(Vector3(12.75, 4.86, z)), Vector3(8.5, 0.28, 0.18), 0.02)
	kit.box("stone", MeshKit.at(Vector3(12.9, 5.42, 13.9)), Vector3(9.7, 0.24, 13.7), 0.03)
	kit.box("snow", MeshKit.at(Vector3(12.9, 5.72, 13.9)), Vector3(9.6, 0.4, 13.6), 0.16)
	for p: Vector2 in [Vector2(11.4, 17.3), Vector2(15.2, 17.3)]:
		kit.box("iron", MeshKit.at(Vector3(p.x, 2.4, p.y)), Vector3(0.3, 4.8, 0.3), 0.03)
		kit.box("concrete", MeshKit.at(Vector3(p.x, 0.35, p.y)), Vector3(0.6, 0.7, 0.6), 0.04)
		kit.solid("metal", MeshKit.at(Vector3(p.x, 2.4, p.y)), Vector3(0.5, 4.8, 0.5))

	var inner := _door("PumpDoor", MeshKit.at(Vector3(11.92, 0.01, 7.25)), Vector2(1.16, 2.22), "iron")
	inner.open_angle = 95.0
	var outer := _door("PumpGate", MeshKit.at(Vector3(13.02, 0.01, 20.25)), Vector2(1.26, 2.32), "iron")
	outer.locked = true
	outer.bolt_side = -1
	outer.locked_text = "Von innen verriegelt."

	# Raised control platform in the north-west corner.
	kit.block("concrete", MeshKit.at(Vector3(9.75, 0.45, 8.95)), Vector3(2.5, 0.9, 2.9), "stone", 0.03)
	for i in 2:
		var top := 0.6 - i * 0.3
		kit.block("concrete", MeshKit.at(Vector3(11.17 + i * 0.34, top * 0.5, 9.4)), Vector3(0.34, top, 1.7), "stone", 0.015)
	kit.railing("brass", Vector3(8.6, 0.9, 10.32), Vector3(10.95, 0.9, 10.32), 1.0, 1.05)
	kit.railing("brass", Vector3(10.95, 0.9, 7.6), Vector3(10.95, 0.9, 8.5), 1.0, 1.05)

	# The pump: two cylinders, a crank wheel and the pressure main to the lock.
	kit.block("concrete", MeshKit.at(Vector3(16.35, 0.2, 13.5)), Vector3(1.2, 0.4, 4.2), "stone", 0.03)
	for z: float in [12.1, 14.9]:
		kit.lathe("iron", MeshKit.at(Vector3(16.4, 0.4, z)), [Vector2(0.5, 0), Vector2(0.5, 0.12), Vector2(0.4, 0.16), Vector2(0.4, 1.5),
				Vector2(0.5, 1.54), Vector2(0.5, 1.66), Vector2(0.2, 1.8), Vector2(0.14, 2.2)], 28)
		for y: float in [0.75, 1.3, 1.75]:
			kit.torus("brass", MeshKit.at(Vector3(16.4, y, z)), 0.41, 0.022, 30, 6)
		kit.tube("iron", [Vector3(16.4, 2.5, z), Vector3(16.4, 4.4, z), Vector3(16.4, 4.4, 7.6)], 0.09, 12)
	kit.solid("metal", MeshKit.at(Vector3(16.45, 1.5, 13.5)), Vector3(1.0, 2.6, 3.9))
	var crank := _add(PoweredSpinner.new(), "PumpWheel", MeshKit.at(Vector3(16.75, 2.35, 13.5))) as PoweredSpinner
	crank.circuit = pressure
	crank.axis = Vector3.RIGHT
	crank.degrees_per_second = 200.0
	var w := kit.part(crank)
	w.torus("iron", MeshKit.at(Vector3.ZERO, Vector3(0, 0, 90)), 0.75, 0.07, 44, 10)
	w.cylinder("brass", MeshKit.at(Vector3.ZERO, Vector3(0, 0, 90)), 0.12, 0.2, 20, 0.02)
	for s in 5:
		w.box("iron", MeshKit.at(Vector3.ZERO, Vector3(s * 72, 0, 0)) * MeshKit.at(Vector3(0, 0.4, 0)), Vector3(0.05, 0.66, 0.08), 0.012)
	w.flush()
	var hum := AudioStreamPlayer3D.new()
	hum.stream = load("res://assets/audio/pump.res")
	hum.volume_db = -5.0
	hum.unit_size = 5.0
	hum.max_distance = 40.0
	hum.bus = &"SFX"
	hum.area_mask = 16
	_add(hum, "PumpSound", MeshKit.at(Vector3(16.3, 1.5, 13.5)))
	crank.loop = hum

	# The burnt relay between the cylinders.
	var relay := _add(ShockRelay.new(), "Relay", MeshKit.at(Vector3(15.92, 1.35, 13.5), Vector3(0, -90, 0))) as ShockRelay
	var body := _add(StaticBody3D.new(), "Body", Transform3D.IDENTITY, relay) as StaticBody3D
	body.set_meta("surface", "metal")
	_shape(body, Vector3(0.8, 1.0, 0.3), Vector3(0, 0, 0.05))
	var r := kit.part(relay)
	r.box("iron", MeshKit.at(Vector3(0, 0, 0)), Vector3(0.78, 0.98, 0.16), 0.02)
	r.box("black", MeshKit.at(Vector3(0, 0.05, 0.08)), Vector3(0.6, 0.66, 0.02), 0.005)
	for x: float in [-0.15, 0.15]:
		r.cylinder("brass", MeshKit.at(Vector3(x, 0.0, 0.14)), 0.075, 0.34, 18, 0.01)
		for i in 9:
			r.torus("brass", MeshKit.at(Vector3(x, -0.14 + i * 0.035, 0.14)), 0.08, 0.01, 18, 5)
		r.sphere("brass", Vector3(x, 0.26, 0.14), 0.05, 14)
	r.box("dial", MeshKit.at(Vector3(0, -0.38, 0.09)), Vector3(0.36, 0.08, 0.01), 0.002)
	r.flush()
	var relay_lamp := OmniLight3D.new()
	relay_lamp.light_color = Color(0.45, 0.7, 1.0)
	relay_lamp.omni_range = 4.5
	_add(relay_lamp, "Spark", MeshKit.at(Vector3(0, 0.3, 0.35)), relay)
	relay.reactive = Reactive.new()
	relay.reactive.name = "Reactive"
	body.add_child(relay.reactive)
	relay.interactable = _usable(body, "Relais untersuchen")
	relay.supply = mains
	relay.output = pressure
	relay.lamp = relay_lamp

	# Racks of collected vessels: what the Collectors bring here every night.
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for rack: Array in [[Vector3(8.78, 0, 13.3), 90.0], [Vector3(8.78, 0, 15.6), 90.0], [Vector3(9.4, 0, 19.72), 180.0]]:
		var xf := MeshKit.at(rack[0], Vector3(0, rack[1], 0))
		kit.solid("wood", xf * MeshKit.at(Vector3(0, 1.0, 0)), Vector3(2.0, 2.0, 0.45))
		for x: float in [-0.97, 0.97]:
			kit.box("wood", xf * MeshKit.at(Vector3(x, 1.0, 0)), Vector3(0.06, 2.0, 0.42), 0.01)
		for s in 3:
			kit.box("wood", xf * MeshKit.at(Vector3(0, 0.12 + s * 0.65, 0)), Vector3(1.94, 0.04, 0.42), 0.006)
			for i in 6:
				if rng.randf() < 0.25:
					continue
				var p := xf * Vector3(-0.78 + i * 0.31, 0.14 + s * 0.65, 0)
				kit.cylinder("brass", MeshKit.at(p + Vector3.UP * 0.02), 0.085, 0.04, 14, 0.008)
				if rng.randf() < 0.35:
					kit.cylinder("glow_soft", MeshKit.at(p + Vector3.UP * 0.18), 0.05, 0.24, 12)
				kit.cylinder("glass", MeshKit.at(p + Vector3.UP * 0.19), 0.072, 0.3, 14)
				kit.lathe("brass", MeshKit.at(p + Vector3.UP * 0.34), [Vector2(0.085, 0), Vector2(0.08, 0.04), Vector2(0.03, 0.06), Vector2(0, 0.08)], 14)
	_lamp(Vector3(9.35, 1.2, 14.5), battery, 0.8, 6.0, Color(1.0, 0.52, 0.2), 0.0, true, "glow_amber", 0.03, true)
	_lamp(Vector3(9.6, 1.4, 19.2), battery, 0.5, 5.0, Color(1.0, 0.52, 0.2), 0.0, false, "glow_amber", 0.03)
	_lamp(Vector3(13.65, 2.75, 19.9), battery, 1.5, 9.0, Color(1.0, 0.13, 0.06), 0.0, true, "bulb_red", 0.08)
	_pendant(Vector3(12.4, 3.6, 10.0), 5.0, mains, 3.2, 10.0, 0.4, Color(1.0, 0.8, 0.56), 1.4)
	_pendant(Vector3(12.4, 3.6, 15.9), 5.0, mains, 3.4, 10.5, 0.7, Color(1.0, 0.8, 0.56), 1.4)
	_crate(Vector3(16.3, 0, 8.3), 0.7, 8)
	_crate(Vector3(15.5, 0, 8.1), 0.6, -14)
	_crate(Vector3(12.0, 0, 19.3), 0.6, 30)
	_canister(Vector3(16.6, 0, 18.9))
	_canister(Vector3(16.2, 0, 19.3))
	_zone("ZonePump", Vector3(12.75, 2.5, 13.75), Vector3(8.5, 5.0, 12.5), &"ReverbHall", 0.45)
	_probe(Vector3(12.75, 2.5, 13.75), Vector3(9.0, 5.2, 13.0), Color(0.07, 0.075, 0.085))


## A body the player can take, with a box collider of the given size around its middle.
func _pickup(node_name: String, xf: Transform3D, size: Vector3, prompt: String) -> Pickup:
	var pickup := _add(Pickup.new(), node_name, xf) as Pickup
	var body := _add(StaticBody3D.new(), "Body", Transform3D.IDENTITY, pickup) as StaticBody3D
	body.collision_layer = 8
	_shape(body, size + Vector3.ONE * 0.08, Vector3.UP * size.y * 0.5)
	pickup.interactable = _usable(body, prompt)
	return pickup


func _supplies() -> void:
	# Reuß left his service revolver on the table beside the recorder.
	var gun := _pickup("RevolverPickup", MeshKit.at(Vector3(11.0, 0.78, -2.45), Vector3(0, 65, 0)), Vector3(0.12, 0.08, 0.34), "Revolver nehmen")
	gun.weapon = load("res://data/weapons/revolver.tres")
	gun.rounds = 12
	gun.checkpoint = true
	gun.notice = "Reuß' Dienstrevolver"
	gun.hint = "[Linksklick] Schießen   [R] Nachladen"
	_display_gun("revolver", gun)

	for p: Vector3 in [Vector3(10.0, 0.78, -2.45), Vector3(16.35, 0.7, 8.25), Vector3(9.2, 0.9, 10.0)]:
		_ammo(p, "revolver", 6, "cloth_red")
	for p: Vector3 in [Vector3(16.6, 0, 16.9), Vector3(14.9, 0.0, -2.75), Vector3(2.15, 0.48, 13.95)]:
		_bandages(p)

	# The vessel with somebody else's thunderstorm.
	kit.chunk = "pump"
	kit.block("iron", MeshKit.at(Vector3(9.1, 1.35, 8.0)), Vector3(0.6, 0.9, 0.5), "metal", 0.03)
	_vessel("StormVessel", Vector3(9.1, 1.81, 8.0), "shock", "glow_blue", Color(0.45, 0.68, 1.0), "Residuum: Gewitter über Triest, 1911",
			"[Rechtsklick] Entladung. Wasser und Maschinen leiten.")
	_paper(Vector3(9.95, 0.905, 7.85), 12, "vessel_slip")
	_tonic(Vector3(-12.6, 0.77, -1.15), "health", 25.0, "cloth_red", "Herzstärkung: mehr Leben")
	_tonic(Vector3(16.35, 0.7, 8.6), "res://data/weapons/revolver.tres", 0.25, "book_c", "Gezogener Lauf: Der Revolver trifft härter")


func _encounter() -> void:
	var place := func(node_name: String, at: Vector3, yaw: float, route: Array[Vector3], wake: PowerCircuit, alerted: bool, kind := "collector", loot := "revolver", rounds := 4) -> void:
		var enemy := _add(Enemy.new(), node_name, MeshKit.at(at, Vector3(0, yaw, 0))) as Enemy
		enemy.data = load("res://data/enemies/%s.tres" % kind)
		enemy.loot_type = loot
		enemy.loot_rounds = rounds
		enemy.route = route
		enemy.wake_circuit = wake
		enemy.wake_alerted = alerted
	var rounds: Array[Vector3] = [Vector3(14.4, 0, 18.3), Vector3(14.6, 0, 9.4), Vector3(12.6, 0, 16.6), Vector3(10.6, 0, 18.3)]
	place.call("CollectorPump", Vector3(10.6, 0.02, 18.3), -90.0, rounds, null, true)
	var none: Array[Vector3] = []
	place.call("CollectorGateA", Vector3(13.6, ground(13.6, 22.4) + 0.05, 22.4), 0.0, none, pressure, true)
	place.call("CollectorGateB", Vector3(12.0, ground(12.0, 24.0) + 0.05, 24.0), 0.0, none, pressure, true)
	var hall: Array[Vector3] = [Vector3(-3.5, 0, -2.7), Vector3(3.6, 0, 9.4), Vector3(-3.6, 0, 9.4)]
	place.call("CollectorHall", Vector3(-3.5, 0.02, -2.7), 180.0, hall, pressure, false)
	# First silo wave: hidden from the entrance by the rocket.
	place.call("WeigherA", _ring(150.0, 9.3), 180.0, none, alarm, true, "weigher", "shells", 4)
	place.call("WeigherB", _ring(215.0, 9.3), 180.0, none, alarm, true, "weigher", "shells", 4)
	place.call("CollectorSilo", _ring(182.0, 9.0), 180.0, none, alarm, true)
	# Second wave: follows through the station once the bridge comes down.
	place.call("LaunchA", Vector3(-2.4, 0.02, 0.6), 0.0, none, launch, true, "collector", "shells", 2)
	place.call("LaunchB", Vector3(2.4, 0.02, 0.8), 0.0, none, launch, true, "collector", "flares", 1)
	place.call("LaunchC", Vector3(0.0, 0.02, 3.0), 0.0, none, launch, true, "weigher", "revolver", 6)


## Navigation mesh from the static collision boxes. Doors are left out on purpose: enemies open them.
func _navigation() -> void:
	var source := NavigationMeshSourceGeometryData3D.new()
	for body in station.get_children():
		if not (body is StaticBody3D and body.name.begins_with("Solid")):
			continue
		for node in body.get_children():
			var shape := (node as CollisionShape3D).shape
			if not shape is HeightMapShape3D:
				source.add_faces(shape.get_debug_mesh().get_faces(), (node as CollisionShape3D).transform)
	var snow := PackedVector3Array()
	for x in range(2, 22):
		for z in range(16, 30):
			var p := [Vector2(x, z), Vector2(x + 1, z), Vector2(x, z + 1), Vector2(x + 1, z + 1)].map(
					func(q: Vector2) -> Vector3: return Vector3(q.x, ground(q.x, q.y), q.y))
			snow.append_array([p[0], p[1], p[2], p[1], p[3], p[2]])
	source.add_faces(snow, Transform3D.IDENTITY)
	_bake(source, "Navigation", AABB(Vector3(-11.2, -2, -31.5), Vector3(31.2, 7.2, 60)))
	# The control room is cut off by ice until fire opens it; the ice switches both nodes on.
	var ice := station.get_node("Ice") as MeltingIce
	ice.region = _bake(source, "NavigationControl", AABB(Vector3(-21, -2, -25), Vector3(9.8, 5, 10)))
	var link := NavigationLink3D.new()
	link.start_position = Vector3(-10.2, 0, -20)
	link.end_position = Vector3(-14.4, 0, -20)
	ice.link = _add(link, "ControlLink") as NavigationLink3D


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


## Materials for Blender models, matched by name in MaterialLibrary. Their UVs are in metres.
func _model_materials() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/materials/model")
	for entry: Array in [["coat", "wool", Color(0.075, 0.085, 0.115), 4.0], ["cape", "wool", Color(0.13, 0.045, 0.045), 4.0],
			["trousers", "wool", Color(0.045, 0.045, 0.055), 4.0], ["leather", "leather", Color(0.16, 0.085, 0.05), 5.0],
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
		m.cull_mode = BaseMaterial3D.CULL_DISABLED if entry[0] == "cape" else BaseMaterial3D.CULL_BACK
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
	_plain("model/black", Color(0.01, 0.01, 0.012), 0.6)
	for lamp: Array in [["model/glow", Color(1.0, 0.5, 0.15), 3.0], ["glow_soft", Color(1.0, 0.5, 0.15), 1.6], ["glow_blue", Color(0.4, 0.65, 1.0), 4.0],
			["glow_fire", Color(1.0, 0.36, 0.08), 5.0], ["glow_violet", Color(0.62, 0.42, 1.0), 4.0]]:
		var m := _plain(lamp[0], lamp[1], 0.4)
		m.emission_enabled = true
		m.emission = lamp[1]
		m.emission_energy_multiplier = lamp[2]
		_store(lamp[0], m)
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


# --- milestone 3: silo arena and control room ---------------------------------------------------

## Point on the walkway; 0 degrees is the lock, 90 the bridge, 270 the control room.
func _ring(degrees: float, radius: float, y := 0.02) -> Vector3:
	var a := deg_to_rad(degrees)
	return SILO + Vector3(sin(a) * radius, y, cos(a) * radius)


func _ring_xf(degrees: float, radius: float, y := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), _ring(degrees, radius, y))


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


func _bridge() -> void:
	const LENGTH := 3.3
	const JETTY := 1.75
	# Fixed jetty first, so that the raised railing never leans over the walkway.
	var jetty := _ring_xf(90.0, 8.17 - JETTY * 0.5)
	kit.block("iron", jetty * MeshKit.at(Vector3(0, -0.07, 0)), Vector3(1.6, 0.14, JETTY), "metal", 0.02)
	for x: float in [-0.8, 0.8]:
		kit.solid("metal", jetty * MeshKit.at(Vector3(x, 0.55, 0)), Vector3(0.05, 1.1, JETTY))
		for y: float in [0.5, 1.06]:
			kit.tube("brass", [jetty * Vector3(x, y, -JETTY * 0.5), jetty * Vector3(x, y, JETTY * 0.5)], 0.026, 8)
		for z: float in [-0.86, 0.0]:
			kit.cylinder("iron", jetty * MeshKit.at(Vector3(x, 0.53, z)), 0.024, 1.06, 8)
		kit.tube("iron", [jetty * Vector3(x, -0.12, -JETTY * 0.4), _ring(90.0, 10.9, -2.6)], 0.06, 8)
	var bridge := _add(GantryBridge.new(), "Bridge", _ring_xf(90.0, 8.16 - JETTY)) as GantryBridge
	bridge.circuit = launch
	var deck := _add(AnimatableBody3D.new(), "Deck", Transform3D.IDENTITY, bridge) as AnimatableBody3D
	deck.set_meta("surface", "metal")
	bridge.deck = deck
	_shape(deck, Vector3(1.5, 0.12, LENGTH), Vector3(0, -0.06, -LENGTH * 0.5))
	for x: float in [-0.74, 0.74]:
		_shape(deck, Vector3(0.06, 1.1, LENGTH), Vector3(x, 0.55, -LENGTH * 0.5))
	var k := kit.part(deck)
	k.box("iron", MeshKit.at(Vector3(0, -0.07, -LENGTH * 0.5)), Vector3(1.5, 0.12, LENGTH), 0.02)
	for x: float in [-0.72, 0.72]:
		k.box("iron", MeshKit.at(Vector3(x, -0.16, -LENGTH * 0.5)), Vector3(0.08, 0.2, LENGTH), 0.01)
		for y: float in [0.5, 1.02]:
			k.tube("brass", [Vector3(x, y, -0.05), Vector3(x, y, -LENGTH + 0.05)], 0.024, 8)
		for i in 4:
			k.cylinder("iron", MeshKit.at(Vector3(x, 0.5, -0.06 - i * 1.06)), 0.022, 1.0, 8)
	for i in 8:
		k.box("brass", MeshKit.at(Vector3(0, -0.005, -0.25 - i * 0.4)), Vector3(1.3, 0.012, 0.03))
	k.flush()
	var gate := _add(StaticBody3D.new(), "Gate", Transform3D.IDENTITY, bridge) as StaticBody3D
	gate.collision_layer = 128
	_shape(gate, Vector3(1.6, 2.4, 0.1), Vector3(0, 1.2, 0.0))
	bridge.gate = gate.get_child(0)

	# Collision for the rocket, and its hatch at the end of the bridge.
	var hull := _add(StaticBody3D.new(), "RocketBody", MeshKit.at(SILO)) as StaticBody3D
	hull.set_meta("surface", "metal")
	for part: Vector3 in [Vector3(3.2, -18.0, -3.0), Vector3(2.95, -3.0, -0.6), Vector3(2.6, -0.6, 1.4), Vector3(2.2, 1.4, 3.0), Vector3(1.6, 3.0, 5.0)]:
		var node := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = part.x
		shape.height = part.z - part.y
		node.shape = shape
		node.position.y = (part.y + part.z) * 0.5
		hull.add_child(node, true)
	var hatch := _add(StaticBody3D.new(), "Hatch", MeshKit.at(SILO + Vector3(2.66, 1.05, 0), Vector3(0, 90, 11))) as StaticBody3D
	hatch.collision_layer = 8
	_shape(hatch, Vector3(1.3, 1.9, 0.3))
	bridge.hatch = _usable(hatch, "Einsteigen", 1.0)
	var h := kit.part(hatch)
	var flat := MeshKit.at(Vector3.ZERO, Vector3(90, 0, 0))
	h.torus("brass", flat, 0.72, 0.07, 40, 10)
	h.cylinder("iron", flat, 0.7, 0.12, 40, 0.03)
	h.cylinder("glow_amber", MeshKit.at(Vector3(0, 0.22, 0.05), Vector3(90, 0, 0)), 0.17, 0.05, 24)
	h.torus("brass", MeshKit.at(Vector3(0, 0.22, 0.08), Vector3(90, 0, 0)), 0.18, 0.03, 24, 8)
	h.torus("brass", MeshKit.at(Vector3(0, -0.25, 0.14), Vector3(90, 0, 0)), 0.16, 0.02, 24, 8)
	for i in 8:
		var a := TAU * i / 8.0
		h.sphere("brass", Vector3(sin(a) * 0.6, cos(a) * 0.6, 0.07), 0.035, 8)
	h.flush()


func _silo_arena() -> void:
	kit.chunk = "silo"
	# Switch cabinets and crate stacks along the outer wall: cover for both sides.
	for degrees: float in [34.0, 124.0, 205.0, 303.0]:
		var xf := _ring_xf(degrees, 10.35)
		kit.block("iron", xf * MeshKit.at(Vector3(0, 0.85, 0)), Vector3(1.3, 1.7, 1.15), "metal", 0.03)
		for x: float in [-0.32, 0.32]:
			kit.box("iron", xf * MeshKit.at(Vector3(x, 0.9, -0.59)), Vector3(0.58, 1.45, 0.04), 0.012)
			kit.cylinder("brass", xf * MeshKit.at(Vector3(x, 1.3, -0.62), Vector3(90, 0, 0)), 0.13, 0.04, 24, 0.006)
			kit.cylinder("dial", xf * MeshKit.at(Vector3(x, 1.3, -0.642), Vector3(90, 0, 0)), 0.11, 0.01, 24)
			kit.box("black", xf * MeshKit.at(Vector3(x, 1.33, -0.65), Vector3(0, 0, degrees)), Vector3(0.008, 0.08, 0.004))
			kit.box("brass", xf * MeshKit.at(Vector3(x * 0.25, 0.8, -0.63)), Vector3(0.03, 0.2, 0.03), 0.006)
	for degrees: float in [62.0, 160.0, 238.0, 330.0]:
		for part: Array in [[Vector3(0, 0.45, 0), Vector3(1.4, 0.9, 1.05), 0.0], [Vector3(0.08, 1.28, 0.05), Vector3(1.1, 0.75, 0.9), 5.0]]:
			var xf := _ring_xf(degrees, 10.35) * MeshKit.at(part[0], Vector3(0, part[2], 0))
			var size: Vector3 = part[1]
			kit.block("floorboards", xf, size, "wood", 0.01)
			for x: float in [-0.5, 0.5]:
				for y: float in [-0.5, 0.5]:
					kit.box("wood", xf * MeshKit.at(Vector3(x * size.x, y * (size.y - 0.08), 0)), Vector3(0.05, 0.09, size.z + 0.04), 0.006)
					kit.box("wood", xf * MeshKit.at(Vector3(0, y * (size.y - 0.08), x * size.z)), Vector3(size.x + 0.04, 0.09, 0.05), 0.006)
	for degrees: float in [48.0, 138.0, 168.0, 222.0, 318.0]:
		_fuel(_ring(degrees, 10.5, 0.0))
	for degrees: float in [20.0, 75.0, 110.0, 190.0, 290.0]:
		_canister(_ring(degrees, 10.4, 0.0))
	_crate(_ring(140.0, 9.9, 0.0), 0.55, 20.0)
	_crate(_ring(252.0, 10.2, 0.0), 0.5, 50.0)

	# Shotgun in the lock, before anything happens.
	kit.chunk = "lock"
	kit.block("wood", MeshKit.at(Vector3(1.45, 0.42, -7.0)), Vector3(0.6, 0.84, 0.95), "wood", 0.015)
	var gun := _pickup("ShotgunPickup", MeshKit.at(Vector3(1.4, 0.84, -6.85), Vector3(0, 12, 0)), Vector3(0.14, 0.08, 0.5), "Jagdflinte nehmen")
	gun.weapon = load("res://data/weapons/shotgun.tres")
	gun.rounds = 10
	gun.checkpoint = true
	gun.notice = "Gekürzte Jagdflinte"
	gun.hint = "[1] bis [3] oder Mausrad: Waffe wechseln"
	_display_gun("shotgun", gun)
	_ammo(Vector3(1.62, 0.84, -7.32), "shells", 4, "book_b")
	_bandages(Vector3(-1.5, 0, -7.9))
	kit.chunk = "silo"
	_ammo(_ring(150.0, 10.5, 0.0), "shells", 4, "book_b")
	_ammo(_ring(303.0, 10.35, 1.7), "revolver", 6, "cloth_red")
	_bandages(_ring(215.0, 10.4, 0.0))
	_bandages(_ring(100.0, 10.4, 0.0))

	# Fire waits on the far side of the rocket.
	kit.block("iron", _ring_xf(180.0, 10.5, 0.45), Vector3(0.7, 0.9, 0.6), "metal", 0.03)
	_vessel("FireVessel", _ring(180.0, 10.5, 0.9), "fire", "glow_fire", Color(1.0, 0.5, 0.2), "Residuum: Der Brand in der Färbergasse, 1904",
			"[Rechtsklick] Feuer. [Q] Fähigkeit wechseln. Es schmilzt sogar Eis.")

	# Maintenance basket with the main fuse, out of reach over the shaft.
	var basket := _add(StaticBody3D.new(), "Basket", _ring_xf(228.0, 5.5, -0.1)) as StaticBody3D
	basket.set_meta("surface", "metal")
	_shape(basket, Vector3(1.3, 0.1, 1.3))
	var k := kit.part(basket)
	k.box("iron", MeshKit.at(Vector3.ZERO), Vector3(1.3, 0.1, 1.3), 0.02)
	for x: float in [-0.62, 0.62]:
		for z: float in [-0.62, 0.62]:
			k.tube("iron", [Vector3(x, 0, z), Vector3(x, 0.9, z), Vector3(0, 2.6, 0)], 0.018, 6)
	k.tube("iron", [Vector3(0, 2.6, 0), Vector3(0, 15.0, 0)], 0.025, 6)
	k.flush()
	var spot := SpotLight3D.new()
	spot.light_color = Color(1.0, 0.82, 0.55)
	spot.light_energy = 9.0
	spot.spot_range = 5.0
	spot.spot_angle = 32.0
	_add(spot, "Spot", MeshKit.at(Vector3(0, 2.4, 0), Vector3(-90, 0, 0)), basket)
	var fuse := _prop("Fuse", _ring_xf(228.0, 5.5, 0.15), 3.0, "metal", "impact_metal", "Hauptsicherung aufheben")
	fuse.returns_home = true
	fuse.add_to_group("fuse", true)
	var node := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.1
	shape.height = 0.36
	node.shape = shape
	fuse.add_child(node)
	_fuse_look(fuse)

	# Socket beside the bridge.
	var panel := _ring_xf(74.0, 10.6)
	kit.block("iron", panel * MeshKit.at(Vector3(0, 0.95, 0)), Vector3(0.9, 1.9, 0.5), "metal", 0.03)
	kit.torus("brass", panel * MeshKit.at(Vector3(0, 1.25, -0.27), Vector3(90, 0, 0)), 0.2, 0.03, 28, 8)
	kit.cylinder("black", panel * MeshKit.at(Vector3(0, 1.25, -0.255), Vector3(90, 0, 0)), 0.18, 0.02, 28)
	var socket := _add(FuseSocket.new(), "FuseSocket", panel * MeshKit.at(Vector3(0, 1.25, -0.4))) as FuseSocket
	socket.collision_layer = 0
	socket.collision_mask = 4
	socket.output = launch
	_shape(socket, Vector3(1.1, 1.3, 0.9), Vector3(0, 0, -0.2))
	socket.seated = _add(Node3D.new(), "Seated", MeshKit.at(Vector3(0, 0, 0.1), Vector3(90, 0, 0)), socket)
	_fuse_look(socket.seated)
	var face := _add(StaticBody3D.new(), "Face", MeshKit.at(Vector3(0, 0, 0.13)), socket) as StaticBody3D
	face.collision_layer = 8
	_shape(face, Vector3(0.7, 0.8, 0.1))
	socket.interactable = _usable(face, "Sicherungshalter: LEER")
	_lamp(panel * Vector3(0, 1.72, -0.3), battery, 0.7, 3.0, Color(1.0, 0.3, 0.1), 0.0, false, "bulb_red", 0.04)


func _fuse_look(parent: Node3D) -> void:
	var k := kit.part(parent)
	k.cylinder("glass", MeshKit.at(Vector3.ZERO), 0.075, 0.24, 20)
	k.cylinder("glow_amber", MeshKit.at(Vector3.ZERO), 0.02, 0.24, 10)
	for y: float in [-0.14, 0.14]:
		k.cylinder("brass", MeshKit.at(Vector3(0, y, 0)), 0.1, 0.08, 24, 0.012)
	k.flush()


## Red fuel canister: a thrown bomb, or a trap when shot.
func _fuel(pos: Vector3) -> void:
	var body := _prop("Fuel", MeshKit.at(pos + Vector3.UP * 0.3), 14.0, "metal", "impact_metal", "Treibstoff anheben")
	var node := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.2
	shape.height = 0.6
	node.shape = shape
	body.add_child(node)
	_add_plain(Volatile.new(), "Volatile", body)
	var k := kit.part(body)
	k.cylinder("cloth_red", MeshKit.at(Vector3.ZERO), 0.2, 0.6, 28, 0.03)
	for y: float in [-0.17, 0.17]:
		k.torus("iron", MeshKit.at(Vector3(0, y, 0)), 0.2, 0.012, 28, 6)
	k.cylinder("brass", MeshKit.at(Vector3(0.09, 0.32, 0)), 0.035, 0.05, 14, 0.005)
	k.cylinder("dial", MeshKit.at(Vector3(0, 0, 0)), 0.2015, 0.09, 28)
	k.flush()


func _add_plain(node: Node, node_name: String, parent: Node) -> void:
	node.name = node_name
	parent.add_child(node, true)


func _control_room() -> void:
	kit.chunk = "control"
	# Passage through the double wall of the silo.
	kit.block("concrete", MeshKit.at(Vector3(-12.2, -0.15, -20)), Vector3(2.7, 0.3, 2.9), "stone")
	kit.block("concrete", MeshKit.at(Vector3(-12.1, 3.2, -20)), Vector3(2.2, 1.1, 2.9), "stone")
	for z: float in [-21.3, -18.7]:
		kit.block("concrete", MeshKit.at(Vector3(-12.1, 1.35, z)), Vector3(2.2, 2.7, 0.4), "stone")
		kit.box("iron", MeshKit.at(Vector3(-10.98, 1.35, z + (0.12 if z < -20.0 else -0.12))), Vector3(0.3, 2.7, 0.3), 0.03)
	kit.box("iron", MeshKit.at(Vector3(-10.98, 2.72, -20)), Vector3(0.3, 0.3, 2.8), 0.03)
	# Room x -20..-13.4, z -24..-16.
	kit.wall(Z, -13.2, -24.5, -15.5, -0.3, 3.9, "wallpaper", "stone", [Rect2(-21.1, -0.3, 2.2, 2.95)])
	kit.wall(Z, -20.25, -24.5, -15.5, -0.3, 3.9, "stone", "wallpaper")
	kit.wall(X, -24.25, -20.5, -13.0, -0.3, 3.9, "stone", "wallpaper")
	kit.wall(X, -15.75, -20.5, -13.0, -0.3, 3.9, "wallpaper", "stone")
	kit.block("floorboards", MeshKit.at(Vector3(-16.7, -0.15, -20)), Vector3(6.8, 0.3, 8.2), "wood")
	kit.block("plaster", MeshKit.at(Vector3(-16.7, 3.72, -20)), Vector3(7.2, 0.24, 8.6), "stone")
	kit.block("stone", MeshKit.at(Vector3(-16.7, 4.05, -20)), Vector3(8.0, 0.4, 9.6), "stone", 0.05)
	kit.box("snow", MeshKit.at(Vector3(-16.7, 4.33, -20)), Vector3(7.9, 0.2, 9.5), 0.08)
	kit.panelling(Z, -20.0, 1.0, -24.0, -16.0)
	# Desk of dials along the west wall.
	kit.block("iron", MeshKit.at(Vector3(-19.45, 0.45, -20)), Vector3(0.95, 0.9, 4.4), "metal", 0.03)
	kit.box("iron", MeshKit.at(Vector3(-19.7, 1.25, -20), Vector3(0, 0, -14)), Vector3(0.12, 0.85, 4.4), 0.02)
	for i in 9:
		var at := MeshKit.at(Vector3(-19.63, 1.28 + (0.13 if i % 2 else -0.08), -21.8 + i * 0.45), Vector3(0, 0, -14 - 90))
		kit.cylinder("brass", at, 0.15, 0.04, 28, 0.008)
		kit.cylinder("dial", at * MeshKit.at(Vector3(0, 0.022, 0)), 0.125, 0.01, 28)
		kit.box("black", at * MeshKit.at(Vector3(0, 0.03, 0), Vector3(0, i * 47.0, 0)) * MeshKit.at(Vector3(0.04, 0, 0)), Vector3(0.1, 0.004, 0.007))
	for i in 14:
		kit.cylinder("brass" if i % 3 else "book_a", MeshKit.at(Vector3(-19.15, 0.94, -21.9 + i * 0.29)), 0.03, 0.09, 12, 0.008)
	_chair(MeshKit.at(Vector3(-18.35, 0, -20.6), Vector3(0, 70, 0)))
	_bookcase(MeshKit.at(Vector3(-17.6, 0, -23.78)), 2.2, 2.4, 77)
	# Table with what Marenholt left behind.
	kit.block("wood", MeshKit.at(Vector3(-16.4, 0.78, -16.5)), Vector3(2.6, 0.06, 0.8), "wood", 0.012)
	for x: float in [-17.6, -15.2]:
		for z: float in [-16.8, -16.2]:
			kit.box("wood", MeshKit.at(Vector3(x, 0.38, z)), Vector3(0.08, 0.76, 0.08), 0.01)
	_vessel("HandVessel", Vector3(-16.0, 0.81, -16.45), "telekinesis", "glow_violet", Color(0.68, 0.5, 1.0), "Residuum: Die Hand, die losließ, 1919",
			"[Rechtsklick] Heranziehen. Noch einmal: Schleudern.")
	_paper(Vector3(-16.7, 0.815, -16.6), -10, "fuse_note")
	_tonic(Vector3(-17.3, 0.81, -16.5), "residuum", 25.0, "glow_violet", "Tiefer Atem: mehr Residuum")
	kit.block("iron", MeshKit.at(Vector3(-14.1, 0.5, -23.4)), Vector3(0.9, 1.0, 0.9), "metal", 0.03)
	var gun := _pickup("FlarePickup", MeshKit.at(Vector3(-14.1, 1.0, -23.3), Vector3(0, -40, 0)), Vector3(0.12, 0.08, 0.3), "Leuchtpistole nehmen")
	gun.weapon = load("res://data/weapons/flare_gun.tres")
	gun.rounds = 5
	gun.checkpoint = true
	gun.notice = "Leuchtpistole"
	gun.hint = "Leuchtpatronen setzen Ziele und Treibstoff in Brand."
	_display_gun("flare_gun", gun)
	_bandages(Vector3(-19.3, 0.9, -18.1))
	_ammo(Vector3(-14.35, 1.0, -23.65), "shells", 4, "book_b")
	_pendant(Vector3(-16.6, 2.6, -20), 3.6, mains, 3.2, 9.0, 2.5)
	_zone("ZoneControl", Vector3(-16.1, 1.8, -20), Vector3(9.8, 3.6, 8), &"ReverbRoom", 0.35)
	_probe(Vector3(-16.7, 1.8, -20), Vector3(7.2, 3.8, 8.4), Color(0.07, 0.065, 0.06))

	# A burst pipe froze the passage shut.
	var ice := _add(MeltingIce.new(), "Ice", MeshKit.at(Vector3(-11.7, 0, -20))) as MeltingIce
	ice.set_meta("surface", "stone")
	_shape(ice, Vector3(0.7, 2.7, 2.3), Vector3(0, 1.35, 0))
	var reactive := Reactive.new()
	reactive.types = [Damage.Type.FIRE] as Array[Damage.Type]
	_add_plain(reactive, "Reactive", ice)
	ice.reactive = reactive
	ice.interactable = _usable(ice, "Vereister Durchgang")
	ice.visual = _add(Node3D.new(), "Visual", Transform3D.IDENTITY, ice)
	var k := kit.part(ice.visual)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	k.box("ice", MeshKit.at(Vector3(-0.1, 1.3, 0)), Vector3(0.35, 2.6, 2.2), 0.05)
	for i in 60:
		var height := rng.randf_range(0.25, 1.0) * rng.randf_range(0.6, 2.4)
		k.box("ice", MeshKit.at(Vector3(rng.randf_range(0.02, 0.3), height * 0.5, rng.randf_range(-1.0, 1.0)),
				Vector3(rng.randf_range(-22, 22), rng.randf_range(0, 90), rng.randf_range(-24, 6))), Vector3(rng.randf_range(0.12, 0.34), height, rng.randf_range(0.12, 0.34)), 0.04)
	for i in 14:
		var length := rng.randf_range(0.25, 0.9)
		k.lathe("ice", MeshKit.at(Vector3(rng.randf_range(0.2, 0.55), 2.65 - length, rng.randf_range(-1.0, 1.0))), [Vector2(0.004, 0), Vector2(0.06, length)], 10)
	k.flush()
	kit.tube("iron", [Vector3(-11.3, 2.5, -21.0), Vector3(-11.3, 2.5, -20.3), Vector3(-11.3, 2.35, -20.1)], 0.06, 10)
