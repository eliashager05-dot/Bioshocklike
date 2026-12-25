extends CrownDressing
## Bakes world/crown.scn: foyer, clockwork hall with its three locks, and the round hall of the great vessel.
## The level runs towards -Z. Run: godot --headless --path . res://tools/build_crown.tscn

const OUT := "res://world/crown.scn"

var crown: Crown


func _ready() -> void:
	_all_materials()
	load_district_materials()
	crown = Crown.new()
	crown.name = "Crown"
	level = crown
	city_root = crown
	mats["glass"] = mats["cabin_glass"]  # Up here the night belongs into the picture.
	kit = MeshKit.new(crown, mats)
	c = CityFacades.new(kit, 911)
	_environment()
	sun.visible = false
	bolt.visible = false
	moon.light_energy = 0.5
	crown.environment = world_environment
	var e := world_environment.environment
	(e.sky.sky_material as ShaderMaterial).set_shader_parameter("dawn", 0.0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.36, 0.34, 0.52)
	e.ambient_light_energy = 0.32
	e.fog_density = 0.002
	e.fog_light_color = Color(0.1, 0.09, 0.16)
	e.fog_sky_affect = 0.05
	e.adjustment_contrast = 1.0
	e.adjustment_saturation = 1.08
	e.volumetric_fog_density = 0.012
	crown.supply = _circuit("Wheel", false)
	crown.spark = _circuit("Spark", false)
	crown.weight = _circuit("Weight", false)
	crown.ambush = _circuit("Ambush", false)
	crown.trial = _circuit("Trial", false)
	crown.support = [_circuit("HelpersA", false), _circuit("HelpersB", false)] as Array[PowerCircuit]
	crown.guard = _circuit("Guard", false)
	crown.guard.set_meta("since", 4)
	crown.rising = RisingCity.new()
	crown.rising.clouds = _cloud_sea()
	_add_plain(crown.rising, "Rising", crown)
	_outside()
	_foyer()
	_works()
	_gate()
	_round_hall()
	_people()
	_enemies()
	_throne()
	_sound()
	crown.spawn = _add(Marker3D.new(), "Spawn", MeshKit.at(Vector3(0, 0.05, 6.4))) as Marker3D
	kit.flush()
	_navigate()
	_finish(OUT)


## The highest roofs of the city, seen through the windows.
func _outside() -> void:
	kit.chunk = "outside"
	for t: Array in [[Vector3(-95, -120, -110), 10.0, 95.0], [Vector3(88, -130, -128), 12.0, 110.0], [Vector3(20, -150, -210), 16.0, 120.0], [Vector3(-70, -140, 10), 9.0, 100.0], [Vector3(120, -140, -30), 10.0, 96.0]]:
		c.tower(t[0], t[1], t[2], 3, 12, 6.0)
	c.island(Vector3(0, -0.8, -34), 46.0, 60.0, 9)


# --- foyer --------------------------------------------------------------------------------------

func _foyer() -> void:
	kit.chunk = "foyer"
	kit.block("night_floor", MeshKit.at(Vector3(0, -0.25, 1.0)), Vector3(15, 0.5, 15), "stone")
	kit.box("night_marble", MeshKit.at(Vector3(0, 6.7, 1.0)), Vector3(15, 0.5, 15))
	var pass_way := Rect2(-2.2, 0, 4.4, 4.2)
	kit.wall(X, 8.0, -7, 7, 0, 6.5, "night_marble", "ashlar", [Rect2(-1.6, 0, 3.2, 3.6)], 0.6)
	kit.wall(X, -6.0, -7, 7, 0, 6.5, "night_marble", "night_marble", [pass_way], 0.6)
	var windows: Array[Rect2] = [Rect2(-3.6, 1.2, 1.8, 3.9), Rect2(0.2, 1.2, 1.8, 3.9), Rect2(4.0, 1.2, 1.8, 3.9)]
	for s: float in [-1.0, 1.0]:
		kit.wall(Z, s * 7.0, -6, 8, 0, 6.5, "night_marble", "night_marble", windows, 0.6)
		for o in windows:
			kit.window(Z, s * 7.0, o, 2, 5)
	kit.casing("copper", X, -6.0, pass_way, 0.8, 0.24)
	# The lift that brought the player up: closed again.
	kit.block("copper", MeshKit.at(Vector3(0, 1.8, 8.15)), Vector3(3.2, 3.6, 0.3), "metal", 0.03)
	for x: float in [-0.8, 0.8]:
		kit.box("gold", MeshKit.at(Vector3(x, 1.8, 7.98)), Vector3(1.4, 3.3, 0.05), 0.02)
	_sign("AUFZUG\nnur für Leichte", MeshKit.at(Vector3(0, 4.2, 7.68), Vector3(0, 180, 0)), 0.24, Color(0.95, 0.78, 0.45))
	_sign("UHRWERK", MeshKit.at(Vector3(0, 4.85, -5.68)), 0.42, Color(0.95, 0.78, 0.45))
	kit.box("carpet", MeshKit.at(Vector3(0, 0.012, 1.0)), Vector3(2.6, 0.012, 13.4))
	for z: float in [-2.8, 3.4]:
		kit.tube("iron", [Vector3(0, 6.5, z), Vector3(0, 5.2, z)], 0.03, 6)
		c.hanging_vessel(Vector3(0, 5.2, z), 0.32)
		_glow(Vector3(0, 3.8, z), Color(1.0, 0.68, 0.4), 4.5, 12.0, z > 0.0)
	_foyer_dressing()
	kit.chunk = "foyer"
	_melting_scale(MeshKit.at(Vector3(-5.4, 0, -3.8), Vector3(0, 90, 0)))
	# Desk with the voice, the orders and the supplies.
	kit.block("walnut", MeshKit.at(Vector3(5.7, 0.45, -1.2)), Vector3(1.1, 0.9, 5.0), "wood", 0.04)
	kit.box("walnut", MeshKit.at(Vector3(5.6, 0.92, -1.2)), Vector3(1.4, 0.05, 5.2), 0.02)
	_recorder(Vector3(5.5, 0.945, 0.4), -90.0, "cassian_crown")
	_paper(Vector3(5.35, 0.95, -0.7), -80.0, "works_order")
	_ammo(Vector3(5.5, 0.945, -1.7), "shells", 8, "book_b")
	_ammo(Vector3(5.4, 0.945, -2.1), "revolver", 18, "cloth_red")
	_ammo(Vector3(5.6, 0.945, -2.5), "flares", 4, "book_c")
	_bandages(Vector3(5.5, 0.945, -3.1))
	_shards(Vector3(-6.0, 0, 6.6), 3)
	# Three vessels for whoever comes without them.
	kit.block("night_marble", MeshKit.at(Vector3(5.9, 0.4, 5.0)), Vector3(0.8, 0.8, 2.6), "stone", 0.03)
	for spare: Array in [["shock", 4.2, "glow_blue", Color(0.45, 0.68, 1.0), "Residuum: Gewitter, Sommer 1911"], ["fire", 5.0, "glow_fire", Color(1.0, 0.5, 0.18), "Residuum: Brand in der Färbergasse, 1904"],
			["telekinesis", 5.8, "glow_violet", Color(0.62, 0.42, 1.0), "Stoß und Zug"]]:
		_vessel("Spare" + (spare[0] as String).capitalize(), Vector3(5.8, 0.8, spare[1]), spare[0], spare[2], spare[3], spare[4], "[Q] wechselt die Kraft.")
		crown.spares[spare[0]] = level.get_node("Spare" + (spare[0] as String).capitalize()) as Pickup
	_zone("ZoneFoyer", Vector3(0, 3.2, 1.0), Vector3(13.4, 6.4, 13.4), &"ReverbRoom", 0.4)
	_probe(Vector3(0, 3.2, 1.0), Vector3(14, 6.6, 14), Color(0.05, 0.05, 0.08))


## Waiting room of the last lift: mahogany, velvet, and the gallery of everybody who came up before.
func _foyer_dressing() -> void:
	kit.chunk = "foyer_dressing"
	# Coffered ceiling with bosses where the beams meet, a rosette over every lamp.
	for z: float in [-4.6, -0.8, 3.0, 6.8]:
		kit.box("mahogany", MeshKit.at(Vector3(0, 6.35, z)), Vector3(13.4, 0.22, 0.34), 0.03)
		kit.box("gold", MeshKit.at(Vector3(0, 6.235, z)), Vector3(13.2, 0.012, 0.05))
	for x: float in [-3.4, 3.4]:
		kit.box("mahogany", MeshKit.at(Vector3(x, 6.36, 1.0)), Vector3(0.3, 0.2, 13.4), 0.03)
		kit.box("gold", MeshKit.at(Vector3(x, 6.255, 1.0)), Vector3(0.05, 0.012, 13.2))
		for z: float in [-4.6, -0.8, 3.0, 6.8]:
			kit.lathe("gold", MeshKit.at(Vector3(x, 6.24, z), Vector3(180, 0, 0)), [Vector2(0.24, 0), Vector2(0.23, 0.03), Vector2(0.15, 0.05), Vector2(0.13, 0.1), Vector2(0.05, 0.14), Vector2(0, 0.2)], 20)
	for rosette: Vector2 in [Vector2(-2.8, 0.5), Vector2(3.4, 0.5), Vector2(0.3, 1.0)]:
		var up := MeshKit.at(Vector3(0, 6.45 if rosette.y > 0.6 else 6.24, rosette.x), Vector3(180, 0, 0)).scaled_local(Vector3(rosette.y, 1, rosette.y))
		kit.lathe("dressed", up, [Vector2(1.0, 0), Vector2(0.98, 0.04), Vector2(0.86, 0.06), Vector2(0.82, 0.03), Vector2(0.6, 0.04), Vector2(0.4, 0.09), Vector2(0.22, 0.1), Vector2(0.16, 0.16), Vector2(0, 0.2)], 40)
		for i in 16:
			kit.lathe("gold", up * MeshKit.at(_polar(i * 22.5, 0.7, 0.03), Vector3(0, i * 22.5, 0)), [Vector2(0.075, 0), Vector2(0.055, 0.03), Vector2(0, 0.045)], 8)
	for s: float in [-1.0, 1.0]:
		var wall := s * 6.7
		kit.panelling(Z, wall, -s, -5.7, 7.7, [], 1.1, "mahogany")
		kit.cornice(Z, wall, -s, -5.7, 7.7, 6.3, "mahogany")
		for z: float in [-4.6, -0.8, 3.0, 6.8]:
			var pier := MeshKit.at(Vector3(wall, 0, z), Vector3(0, -s * 90.0, 0))
			kit.box("mahogany", pier * MeshKit.at(Vector3(0, 3.7, 0.03)), Vector3(1.5, 5.2, 0.06), 0.01)
			for t: float in [-1.0, 1.0]:
				kit.box("mahogany", pier * MeshKit.at(Vector3(t * 0.68, 3.7, 0.08)), Vector3(0.14, 5.2, 0.12), 0.02)
			_sconce(pier * MeshKit.at(Vector3(0, 4.5, 0.06)))
		for z: float in [-2.7, 1.1, 4.9]:
			var top := MeshKit.at(Vector3(wall - s * 0.06, 5.5, z), Vector3(0, -s * 90.0, 0))
			kit.tube("gold", [top * Vector3(-1.2, 0.02, 0.08), top * Vector3(1.2, 0.02, 0.08)], 0.03, 8)
			for t: float in [-1.0, 1.0]:
				_drape(top * MeshKit.at(Vector3(t * 0.75, 0, 0)), 0.8, 4.2, t, "cloth_wine")
		_banner(MeshKit.at(Vector3(s * 4.6, 6.1, -5.68)), 1.1, 1.9)
	# Those who were used up, between the family. Nobody painted the sixth in time. The last frame is ready.
	for i in 11:
		var s := -1.0 if i % 2 else 1.0
		var place := MeshKit.at(Vector3(s * 6.62, 2.75, [-4.6, -0.8, 3.0, 6.8][i / 2 % 4]), Vector3(0, -s * 90.0, 0))
		if i >= 8:
			place = MeshKit.at(Vector3([-4.6, 4.6, 4.6][i - 8], 2.75, 7.68 if i == 10 else -5.68), Vector3(0, 180.0 if i == 10 else 0.0, 0))
		_picture(place, 0.95, 1.3, "visit_%d" % i if i < 10 else "")
		kit.box("gold", place * MeshKit.at(Vector3(0, -0.92, 0.03)), Vector3(0.7, 0.2, 0.03), 0.01)
		_small_sign(["Nummer 1", "Cassian\n(verstoßen)", "Nummer 2", "Nummer 3", "Nummer 4", "Lucan", "Nummer 5", "Lyra", "Corvin", "Lady Ysolde", "Nummer 7\nBitte stillhalten"][i], place * MeshKit.at(Vector3(0, -0.92, 0.05)), 0.065 if i in [1, 10] else 0.09, Color(0.12, 0.06, 0.02))
	_chandelier(Vector3(0, 4.9, 0.3), 6.5, 1.3)
	for z: float in [0.4, 1.9]:
		_treatment_chair(MeshKit.at(Vector3(-5.6, 0, z), Vector3(0, 90, 0)))
	for p: Vector3 in [Vector3(-5.9, 0, -5.0), Vector3(3.1, 0, -5.1), Vector3(-2.6, 0, 7.0)]:
		c.urn(p, 0.95)
		c.blooms(p + Vector3.UP * 0.95, Vector2(0.7, 0.7), 60, Basis.IDENTITY, 0.35, ["petals_white", "violet"])
		kit.solid("stone", MeshKit.at(p + Vector3.UP * 0.5), Vector3(0.7, 1.0, 0.7))


# --- clockwork hall -----------------------------------------------------------------------------

func _works() -> void:
	kit.chunk = "works"
	const H := 9.0
	kit.block("night_floor", MeshKit.at(Vector3(0, -0.25, -19.5)), Vector3(28, 0.5, 27), "stone")
	kit.box("night_marble", MeshKit.at(Vector3(0, H + 0.25, -19.2)), Vector3(28, 0.5, 26.4))
	kit.wall(X, -6.0, -13, -7, 0, H, "night_marble", "ashlar", [], 0.6)
	kit.wall(X, -6.0, 7, 13, 0, H, "night_marble", "ashlar", [], 0.6)
	kit.wall(X, -6.0, -7, 7, 6.5, H, "night_marble", "ashlar", [], 0.6)
	var gate := Rect2(-2.3, 0, 4.6, 5.0)
	kit.wall(X, -32.4, -13, 13, 0, H, "ashlar", "night_marble", [gate], 0.8)
	# Cornice, plinth and riveted service pipes, so the long walls are more than stone.
	for s: float in [-1.0, 1.0]:
		for y: float in [0.35, 8.1]:
			kit.box("night_marble", MeshKit.at(Vector3(s * 12.55, y, -19.2)), Vector3(0.4, 0.7 if y < 1.0 else 0.45, 26.0), 0.04)
		kit.box("gold", MeshKit.at(Vector3(s * 12.42, 7.8, -19.2)), Vector3(0.22, 0.09, 26.0), 0.02)
		for n in 3:
			var y := 1.05 + n * 0.17
			kit.tube("copper", [Vector3(s * 12.5, y, -16.8), Vector3(s * 12.5, y, -31.6)], 0.055, 8)
			for z: float in [-17.4, -20.4, -23.4, -28.8, -31.0]:
				kit.torus("gold", MeshKit.at(Vector3(s * 12.5, y, z), Vector3(90, 0, 0)), 0.062, 0.014, 14, 5)
	kit.casing("copper", X, -32.4, gate, 1.1, 0.3)
	for s: float in [-1.0, 1.0]:
		var windows: Array[Rect2] = [Rect2(-30.0, 2.4, 2.4, 5.0), Rect2(-22.0, 2.4, 2.4, 5.0)]
		kit.wall(Z, s * 13.0, -32.4, -6, 0, H, "night_marble", "night_marble", windows, 0.6)
		for o in windows:
			kit.window(Z, s * 13.0, o, 2, 6)
		for z: float in [-10.0, -18.6, -26.0]:
			kit.block("night_marble", MeshKit.at(Vector3(s * 12.4, H * 0.5, z)), Vector3(0.7, H, 0.7), "stone", 0.05)
			kit.tube("copper", [Vector3(s * 12.2, 6.6, z), Vector3(s * 8.0, 8.4, z), Vector3(0, 8.9, z)], 0.14, 8)
	# The clock itself: a column of gears, cover on the ground and movement above.
	var column := CylinderShape3D.new()
	column.radius = 2.1
	column.height = 2.4
	var middle := Vector3(0, 0, -19.0)
	kit.lathe("copper", MeshKit.at(middle), [Vector2(2.2, 0), Vector2(2.1, 0.25), Vector2(1.7, 0.4), Vector2(1.6, 1.7), Vector2(2.0, 1.9), Vector2(2.0, 2.2), Vector2(0.4, 2.3)], 36)
	kit.solid_shape("metal", MeshKit.at(middle + Vector3.UP * 1.2), column)
	kit.cylinder("gold", MeshKit.at(middle + Vector3.UP * 5.6), 0.16, 6.8, 16)
	_wheel(MeshKit.at(middle + Vector3.UP * 3.1), 2.6, 28, "gold", 0.35, crown.supply)
	_wheel(MeshKit.at(middle + Vector3(3.5, 3.5, 0.6)), 1.2, 14, "copper", -0.76, crown.supply)
	_wheel(MeshKit.at(middle + Vector3.UP * 5.0), 1.7, 20, "copper", -0.5, crown.supply)
	_wheel(MeshKit.at(middle + Vector3(-2.6, 6.3, -0.8)), 2.0, 22, "gold", 0.42, crown.supply)
	for z: float in [-15.0, -23.0]:
		for x: float in [-6.4, 6.4]:
			_vessel_lamp(kit, Vector3(x, 0, z), 0.62)
			kit.solid("metal", MeshKit.at(Vector3(x, 0.9, z)), Vector3(1.1, 1.8, 1.1))
			_glow(Vector3(x * 1.25, 2.6, z), Color(1.0, 0.66, 0.36), 3.2, 9.0)
	_glow(Vector3(0, 7.4, -13.0), Color(0.6, 0.62, 1.0), 8.0, 18.0, true)
	_glow(Vector3(0, 7.4, -26.5), Color(0.6, 0.62, 1.0), 8.0, 18.0, true)
	_dress_works(crown.supply)
	kit.chunk = "works"
	_frozen_lever()
	_burnt_coil()
	_weighing()
	_bells()
	for p: Vector3 in [Vector3(-11.6, 0, -24.4), Vector3(11.2, 0, -21.4), Vector3(-10.0, 0, -8.6)]:
		_crate(p, 0.8, p.x * 12.0)
	_crate(Vector3(-10.2, 0, -24.9), 0.6, 20.0)
	_bandages(Vector3(11.8, 0.02, -8.0))
	_ammo(Vector3(11.2, 0.02, -8.2), "shells", 6, "book_b")
	_ammo(Vector3(-11.8, 0.02, -20.8), "revolver", 12, "cloth_red")
	_shards(Vector3(-11.8, 0.02, -29.6), 3)
	_zone("ZoneWorks", Vector3(0, 4.5, -19.2), Vector3(25.4, 9.0, 25.6), &"ReverbHall", 0.45)
	_probe(Vector3(0, 4.5, -19.2), Vector3(26, 9.2, 26.4), Color(0.05, 0.05, 0.085))


## Lock one: the lever of the water wheel, under ice.
func _frozen_lever() -> void:
	var p := Vector3(-12.55, 1.25, -14.2)
	kit.block("iron", MeshKit.at(p + Vector3(-0.06, 0, 0)), Vector3(0.16, 1.5, 1.2), "metal", 0.02)
	var breaker := _add(BreakerLever.new(), "WheelLever", MeshKit.at(p + Vector3(0.05, 0, 0), Vector3(0, 90, 0))) as BreakerLever
	var body := _add(StaticBody3D.new(), "Body", Transform3D.IDENTITY, breaker) as StaticBody3D
	body.collision_layer = 8
	_shape(body, Vector3(0.6, 0.95, 0.24), Vector3(0, 0.12, 0.1))
	var b := kit.part(breaker)
	b.box("gold", MeshKit.at(Vector3(0, 0, 0.03)), Vector3(0.36, 0.5, 0.05), 0.012)
	b.flush()
	var handle := _add(Node3D.new(), "Handle", MeshKit.at(Vector3(0, 0, 0.09), Vector3(12, 0, 0)), breaker)
	var h := kit.part(handle)
	for x: float in [-0.11, 0.11]:
		h.box("gold", MeshKit.at(Vector3(x, 0.19, 0)), Vector3(0.022, 0.4, 0.03), 0.004)
	h.tube("cloth_red", [Vector3(-0.16, 0.4, 0), Vector3(0.16, 0.4, 0)], 0.026, 12)
	h.flush()
	breaker.handle = handle
	breaker.interactable = _usable(body, "Wasserrad anwerfen", 0.8)
	breaker.circuit = crown.supply
	_sign("I  WASSERRAD", MeshKit.at(p + Vector3(0.06, 1.15, 0), Vector3(0, 90, 0)), 0.24, Color(0.95, 0.78, 0.45))
	var ice := _add(MeltingIce.new(), "Ice", MeshKit.at(Vector3(-12.0, 0, -14.2), Vector3(0, 0, 0))) as MeltingIce
	ice.set_meta("surface", "stone")
	_shape(ice, Vector3(1.1, 2.5, 2.4), Vector3(0, 1.25, 0))
	var reactive := Reactive.new()
	reactive.types = [Damage.Type.FIRE] as Array[Damage.Type]
	_add_plain(reactive, "Reactive", ice)
	ice.reactive = reactive
	ice.interactable = _usable(ice, "Festgefrorener Hebel")
	ice.visual = _add(Node3D.new(), "Visual", Transform3D.IDENTITY, ice)
	var k := kit.part(ice.visual)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	k.box("ice", MeshKit.at(Vector3(0, 1.1, 0)), Vector3(0.9, 2.2, 2.1), 0.12)
	for i in 46:
		var height := rng.randf_range(0.3, 1.4)
		k.box("ice", MeshKit.at(Vector3(rng.randf_range(-0.2, 0.55), height * 0.5, rng.randf_range(-1.1, 1.1)), Vector3(rng.randf_range(-20, 20), rng.randf_range(0, 90), rng.randf_range(-22, 10))),
				Vector3(rng.randf_range(0.14, 0.36), height, rng.randf_range(0.14, 0.36)), 0.04)
	k.flush()
	# The wheel in the corner, half in the wall.
	_wheel(MeshKit.at(Vector3(-12.2, 3.2, -11.6), Vector3(0, 0, 90)), 1.6, 16, "copper", 0.9, crown.supply)
	_glow(Vector3(-10.6, 2.6, -14.2), Color(0.55, 0.8, 1.0), 2.6, 6.5)


## Lock two: the coil that only lightning can close.
func _burnt_coil() -> void:
	var relay := _add(ShockRelay.new(), "Coil", MeshKit.at(Vector3(12.55, 1.4, -14.2), Vector3(0, -90, 0))) as ShockRelay
	var body := _add(StaticBody3D.new(), "Body", Transform3D.IDENTITY, relay) as StaticBody3D
	body.set_meta("surface", "metal")
	_shape(body, Vector3(1.3, 1.6, 0.4), Vector3(0, 0, 0.05))
	var r := kit.part(relay)
	r.box("iron", MeshKit.at(Vector3.ZERO), Vector3(1.3, 1.6, 0.16), 0.02)
	for x: float in [-0.3, 0.3]:
		r.cylinder("copper", MeshKit.at(Vector3(x, 0.0, 0.2)), 0.13, 0.8, 18, 0.01)
		for i in 14:
			r.torus("gold", MeshKit.at(Vector3(x, -0.34 + i * 0.052, 0.2)), 0.14, 0.018, 20, 5)
		r.sphere("gold", Vector3(x, 0.55, 0.2), 0.12, 16)
	r.flush()
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.45, 0.7, 1.0)
	lamp.omni_range = 5.0
	_add(lamp, "Spark", MeshKit.at(Vector3(0, 0.5, 0.5)), relay)
	relay.reactive = Reactive.new()
	_add_plain(relay.reactive, "Reactive", body)
	relay.interactable = _usable(body, "Spule untersuchen")
	relay.supply = crown.supply
	relay.output = crown.spark
	relay.lamp = lamp
	_sign("II  STROM", MeshKit.at(Vector3(12.64, 2.55, -14.2), Vector3(0, -90, 0)), 0.24, Color(0.95, 0.78, 0.45))
	kit.tube("copper", [Vector3(12.6, 2.1, -15.1), Vector3(12.5, 6.0, -15.1), Vector3(8.0, 7.6, -17.0), Vector3(1.0, 6.4, -19.0)], 0.07, 8)
	_glow(Vector3(10.8, 2.8, -14.2), Color(0.5, 0.62, 1.0), 2.4, 6.0)


## Lock three: exactly fifteen on the scale, but the weights stand where no hand can reach.
func _weighing() -> void:
	crown.pan = _passenger_scale(Vector3(-7.4, 0, -28.6), 15, "TOR")
	_sign("III  GEWICHT", MeshKit.at(Vector3(-7.4, 4.1, -31.96)), 0.24, Color(0.95, 0.78, 0.45))
	_glow(Vector3(-7.4, 3.8, -27.6), Color(1.0, 0.72, 0.42), 4.5, 8.0)
	kit.block("night_marble", MeshKit.at(Vector3(9.4, 1.7, -30.0)), Vector3(6.4, 3.4, 4.0), "stone", 0.05)
	kit.box("gold", MeshKit.at(Vector3(9.4, 3.36, -27.98)), Vector3(6.4, 0.1, 0.06), 0.01)
	for i in 5:
		kit.box("night_marble", MeshKit.at(Vector3(6.8 + i * 1.3, 1.7, -27.96)), Vector3(0.3, 3.2, 0.16), 0.03)
	_sign("NUR FÜR VAELMONTS", MeshKit.at(Vector3(9.4, 2.7, -27.86)), 0.2, Color(0.95, 0.78, 0.45))
	_weight(Vector3(7.6, 3.6, -28.2), 5.0, "Ein Versprechen")
	_weight(Vector3(9.4, 3.6, -28.2), 10.0, "Ein Bruder")
	_weight(Vector3(11.2, 3.62, -28.2), 20.0, "Eine Schuld")
	_glow(Vector3(9.4, 5.6, -27.6), Color(1.0, 0.72, 0.42), 4.5, 8.0)


func _bells() -> void:
	var puzzle := _add(BellPuzzle.new(), "Bells", MeshKit.at(Vector3(10.0, 2.0, -6.7))) as BellPuzzle
	kit.tube("gold", [Vector3(7.7, 2.62, -6.75), Vector3(12.2, 2.62, -6.75)], 0.035, 8)
	for i in 5:
		var x := (2 - i) * 0.9
		var swing := _add(Node3D.new(), "Bell%d" % (i + 1), MeshKit.at(Vector3(x, 0.6, -0.05)), puzzle)
		var size := 0.3 - i * 0.035
		var k := kit.part(swing)
		k.tube("walnut", [Vector3.ZERO, Vector3(0, -0.2, 0)], 0.012, 6)
		k.lathe("gold", MeshKit.at(Vector3(0, -0.2 - size * 1.5, 0)), [Vector2(size, 0), Vector2(size * 0.96, size * 0.12), Vector2(size * 0.62, size * 0.6), Vector2(size * 0.5, size * 1.2), Vector2(size * 0.1, size * 1.5)], 24)
		k.sphere("iron", Vector3(0, -0.22 - size * 1.5, 0), size * 0.2, 10)
		k.flush()
		puzzle.swings.append(swing)
		puzzle.bells.append(_spot("BellBody%d" % (i + 1), MeshKit.at(Vector3(x, 0.15, -0.1)), Vector3(0.7, 0.9, 0.6), "Glocke %s läuten" % ["eins", "zwei", "drei", "vier", "fünf"][i], puzzle))
		_sign(["I", "II", "III", "IV", "V"][i], MeshKit.at(Vector3(10.0 + x, 2.95, -6.32), Vector3(0, 180, 0)), 0.2, Color(0.95, 0.78, 0.45))
	_stand(Vector3(6.2, 0, -7.4))
	_paper(Vector3(6.2, 0.93, -7.4), 170.0, "bell_song")
	kit.block("walnut", MeshKit.at(Vector3(12.1, 0.4, -10.8)), Vector3(0.8, 0.8, 0.9), "wood", 0.03)
	puzzle.reward.append(_shards(Vector3(12.1, 0.8, -10.65), 8))
	_tonic(Vector3(12.1, 0.8, -11.05), "health", 25.0, "cloth_red", "Hustensaft für E.: mehr Leben")
	puzzle.reward.append(level.get_child(-1) as Node3D)
	_glow(Vector3(10.0, 3.4, -8.2), Color(1.0, 0.78, 0.5), 3.5, 7.0)


func _gate() -> void:
	kit.chunk = "gate"
	var gate := _add(CircuitGate.new(), "Gate", MeshKit.at(Vector3(0, 0, -32.4))) as CircuitGate
	for s: float in [-1.0, 1.0]:
		var wing := _add(AnimatableBody3D.new(), "Wing", MeshKit.at(Vector3(s * 1.15, 0, 0)), gate) as AnimatableBody3D
		_shape(wing, Vector3(2.3, 5.0, 0.24), Vector3(0, 2.5, 0))
		var k := kit.part(wing)
		k.box("copper", MeshKit.at(Vector3(0, 2.5, 0)), Vector3(2.28, 4.98, 0.18), 0.02)
		for y: float in [0.7, 2.5, 4.3]:
			for side: float in [-1.0, 1.0]:
				k.box("gold", MeshKit.at(Vector3(0, y, side * 0.1)), Vector3(2.0, 0.12, 0.06), 0.02)
		for side: float in [-1.0, 1.0]:
			k.torus("gold", MeshKit.at(Vector3(0, 3.4, side * 0.1), Vector3(90, 0, 0)), 0.55, 0.06, 32, 6)
		k.flush()
		gate.wings.append(wing)
	gate.needs = [crown.supply, crown.spark, crown.weight] as Array[PowerCircuit]
	for i in 3:
		var p := Vector3((i - 1) * 1.1, 5.75, -31.9)
		kit.sphere("dial", p, 0.13, 16)
		var lamp := OmniLight3D.new()
		lamp.light_energy = 2.0
		lamp.omni_range = 2.4
		_add(lamp, "Lamp%d" % i, MeshKit.at(p + Vector3(0, 0, 0.35)))
		gate.lamps.append(lamp)
		_sign(["I", "II", "III"][i], MeshKit.at(p + Vector3(0, 0.36, 0.0)), 0.24, Color(0.95, 0.78, 0.45))
	# Passage.
	var z0 := -32.8
	var z1 := HC.z + HR - 0.4
	var middle := (z0 + z1) * 0.5
	kit.block("night_floor", MeshKit.at(Vector3(0, -0.25, middle)), Vector3(6.4, 0.5, z0 - z1 + 1.6), "stone")
	kit.box("night_marble", MeshKit.at(Vector3(0, 5.25, middle)), Vector3(6.4, 0.5, z0 - z1 + 1.0))
	for s: float in [-1.0, 1.0]:
		kit.block("night_marble", MeshKit.at(Vector3(s * 2.9, 2.5, middle)), Vector3(0.6, 5.0, z0 - z1 + 1.0), "stone")
	_glow(Vector3(0, 3.8, middle), Color(1.0, 0.6, 0.35), 1.6, 6.0)
	_bandages(Vector3(-2.1, 0.02, middle + 1.0))
	_ammo(Vector3(2.0, 0.02, middle + 1.0), "shells", 8, "book_b")
	_ammo(Vector3(2.1, 0.02, middle + 0.4), "revolver", 12, "cloth_red")


# --- the round hall -----------------------------------------------------------------------------

func _round_hall() -> void:
	kit.chunk = "round_floor"
	const SEGMENTS := 24
	const H := 13.0
	kit.lathe("night_floor", MeshKit.at(HC + Vector3.UP * 0.005), [Vector2(HR + 0.3, 0), Vector2(0, 0)], 72)
	for i in 24:
		kit.solid("stone", Transform3D(Basis(Vector3.UP, TAU * i / 24.0), HC + _polar(i * 15.0, HR * 0.5, -0.25)), Vector3(HR * 0.29, 0.5, HR + 0.8))
	for r: float in [6.4, 13.0, 18.8]:
		kit.lathe("gold", MeshKit.at(HC + Vector3.UP * 0.012), [Vector2(r + 0.09, 0), Vector2(r - 0.09, 0)], 72)
	kit.chunk = "round_walls"
	var w := TAU * HR / SEGMENTS * 1.03
	for i in SEGMENTS:
		var xf := Transform3D(Basis(Vector3.UP, TAU * i / SEGMENTS), HC + _polar(i * 360.0 / SEGMENTS, HR + 0.3, 0.0))
		if i == 0:
			kit.block("night_marble", xf * MeshKit.at(Vector3(0, (H + 5.0) * 0.5, 0)), Vector3(w, H - 5.0, 0.6), "stone")
		elif i % 2:
			kit.box("night_marble", xf * MeshKit.at(Vector3(0, 0.6, 0)), Vector3(w, 1.2, 0.6))
			kit.box("night_marble", xf * MeshKit.at(Vector3(0, H - 0.8, 0)), Vector3(w, 1.6, 0.6))
			for s: float in [-1.0, 1.0]:
				kit.box("night_marble", xf * MeshKit.at(Vector3(s * (w * 0.5 - 0.7), H * 0.5, 0)), Vector3(1.4, H, 0.6))
			kit.box("glass", xf * MeshKit.at(Vector3(0, H * 0.5, 0)), Vector3(w - 2.6, H - 2.6, 0.02))
			kit.box("copper", xf * MeshKit.at(Vector3(0, H * 0.5, 0)), Vector3(0.08, H - 2.6, 0.12))
			for y in 5:
				kit.box("copper", xf * MeshKit.at(Vector3(0, 2.6 + y * 2.0, 0)), Vector3(w - 2.6, 0.07, 0.1))
			kit.solid("stone", xf * MeshKit.at(Vector3(0, H * 0.5, 0)), Vector3(w, H, 0.6))
		else:
			kit.block("night_marble", xf * MeshKit.at(Vector3(0, H * 0.5, 0)), Vector3(w, H, 0.6), "stone")
			kit.box("cloth_wine", xf * MeshKit.at(Vector3(0, 7.4, -0.36)), Vector3(1.7, 7.6, 0.05))
			kit.torus("gold", xf * MeshKit.at(Vector3(0, 8.6, -0.42), Vector3(90, 0, 0)), 0.55, 0.05, 28, 6)
	# Between the segments: pilasters with gilded capitals. Under the dome a cornice, along the floor a plinth.
	kit.chunk = "round_trim"
	for i in SEGMENTS:
		var half := (i + 0.5) * 360.0 / SEGMENTS
		if i == 0 or i == SEGMENTS - 1:
			half += 0.6 if i == 0 else -0.6  # Clear of the doorway.
		var post := Transform3D(Basis(Vector3.UP, deg_to_rad(half)), HC + _polar(half, HR - 0.12, 0.0))
		kit.box("night_marble", post * MeshKit.at(Vector3(0, 0.55, 0)), Vector3(1.0, 1.1, 0.7), 0.05)
		kit.box("night_marble", post * MeshKit.at(Vector3(0, 5.8, 0)), Vector3(0.72, 9.5, 0.5), 0.05)
		for s: float in [-0.18, 0.18]:
			kit.box("copper", post * MeshKit.at(Vector3(s, 5.8, -0.26)), Vector3(0.06, 8.6, 0.04), 0.01)
		kit.box("gold", post * MeshKit.at(Vector3(0, 10.75, -0.03)), Vector3(0.95, 0.4, 0.66), 0.06)
		kit.box("night_marble", post * MeshKit.at(Vector3(0, 11.15, -0.05)), Vector3(1.15, 0.36, 0.8), 0.05)
		if i % 3 == 1:  # Small vessels as wall lamps; real light only from a few.
			kit.tube("gold", [post * Vector3(0, 3.5, -0.2), post * Vector3(0, 3.35, -0.55), post * Vector3(0, 3.6, -0.7)], 0.03, 6)
			_vessel_lamp(kit, post * Vector3(0, 3.6, -0.7), 0.16, false)
			_glow(post * Vector3(0, 3.9, -1.0), Color(1.0, 0.66, 0.36), 1.6, 5.5)
	for i in SEGMENTS:
		var band := Transform3D(Basis(Vector3.UP, TAU * i / SEGMENTS), HC + _polar(i * 360.0 / SEGMENTS, HR - 0.1, 0.0))
		kit.box("night_marble", band * MeshKit.at(Vector3(0, 11.5, 0)), Vector3(w, 0.35, 0.8), 0.04)
		kit.box("gold", band * MeshKit.at(Vector3(0, 11.72, -0.12)), Vector3(w, 0.1, 0.9), 0.03)
	# Rays in the floor, from the vessel to the walls.
	for i in 16:
		var ray := Transform3D(Basis(Vector3.UP, TAU * (i + 0.5) / 16.0), HC + _polar((i + 0.5) * 22.5, 9.7, 0.011))
		kit.box("gold", ray, Vector3(0.07, 0.006, 6.3))
	kit.chunk = "round_walls"
	kit.torus("gold", MeshKit.at(HC + Vector3.UP * (H - 0.1)), HR, 0.2, 72, 8)
	kit.torus("copper", MeshKit.at(HC + Vector3.UP * 1.25), HR, 0.1, 72, 6)
	# Dome: ribs and night in between.
	var arc := PackedVector2Array()
	for j in 9:
		var a := PI * 0.5 * j / 8.0 * 0.86
		arc.append(Vector2(cos(a) * (HR + 0.2), H + sin(a) * 9.0))
	for i in SEGMENTS:
		var rib := PackedVector3Array()
		for p in arc:
			rib.append(HC + _polar(i * 360.0 / SEGMENTS, p.x, p.y))
		kit.tube("copper", rib, 0.14, 6)
	for j in [2, 4, 6, 8]:
		kit.torus("copper", MeshKit.at(HC + Vector3.UP * arc[j].y), arc[j].x, 0.1, 72, 6)
	kit.lathe("glass", MeshKit.at(HC), arc, 48)
	# The great vessel on its plinth.
	kit.chunk = "heart"
	var plinth := CylinderShape3D.new()
	plinth.radius = 3.3
	plinth.height = 12.0
	kit.solid_shape("stone", MeshKit.at(HC + Vector3.UP * 6.0), plinth)
	kit.lathe("night_marble", MeshKit.at(HC), [Vector2(3.4, 0), Vector2(3.3, 0.3), Vector2(3.0, 0.4), Vector2(2.9, 1.0), Vector2(3.2, 1.15), Vector2(3.2, 1.3), Vector2(0, 1.35)], 48)
	kit.lathe("gold", MeshKit.at(HC), [Vector2(2.2, 1.3), Vector2(2.5, 1.7), Vector2(1.6, 2.2)], 40)
	kit.lathe("heart_glow", MeshKit.at(HC), [Vector2(1.3, 2.1), Vector2(2.3, 3.6), Vector2(2.6, 6.0), Vector2(2.2, 8.6), Vector2(1.2, 10.2)], 40)
	kit.lathe("gold", MeshKit.at(HC), [Vector2(1.7, 9.9), Vector2(1.9, 10.3), Vector2(1.1, 11.4), Vector2(0.3, 12.2), Vector2(0.2, 15.0)], 36)
	for i in 10:
		var deg := i * 36.0
		kit.tube("gold", [HC + _polar(deg, 1.45, 2.0), HC + _polar(deg, 2.0, 2.8), HC + _polar(deg, 2.42, 3.6), HC + _polar(deg, 2.68, 4.8), HC + _polar(deg, 2.73, 6.0), HC + _polar(deg, 2.62, 7.4), HC + _polar(deg, 2.32, 8.6), HC + _polar(deg, 1.9, 9.5), HC + _polar(deg, 1.45, 10.2)], 0.07, 8)
	for i in 6:
		var deg := i * 60.0 + 30.0
		kit.tube("copper", [HC + _polar(deg, 1.2, 11.2), HC + _polar(deg, 6.0, 15.5), HC + _polar(deg, 13.0, 14.6), HC + _polar(deg, HR - 0.3, 12.2)], 0.2, 8)
	for y: float in [3.4, 8.4]:
		var light := _glow(HC + Vector3(0, y, 0), Color(1.0, 0.66, 0.4), 4.0, 24.0)
		light.light_volumetric_fog_energy = 2.0
		crown.heart.append(light)
	for deg: float in [45.0, 135.0, 225.0, 315.0]:
		_glow(HC + _polar(deg, 11.0, 5.6), Color(0.55, 0.55, 1.0), 2.4, 13.0, true)
	# Columns: cover from the Weighers, walls for somebody who cannot turn.
	kit.chunk = "columns"
	for i in 8:
		var p := HC + _polar(22.5 + i * 45.0, 14.4, 0.0)
		kit.box("night_marble", MeshKit.at(p + Vector3.UP * 0.3, Vector3(0, 22.5 + i * 45.0, 0)), Vector3(1.9, 0.6, 1.9), 0.05)
		kit.lathe("night_marble", MeshKit.at(p), [Vector2(0.85, 0.6), Vector2(0.86, 0.9), Vector2(0.7, 1.15), Vector2(0.6, 11.6), Vector2(0.85, 12.0), Vector2(0.95, 12.4)], 28)
		kit.torus("gold", MeshKit.at(p + Vector3.UP * 1.2), 0.72, 0.05, 28, 6)
		kit.solid("stone", MeshKit.at(p + Vector3.UP * 3.0, Vector3(0, 22.5 + i * 45.0, 0)), Vector3(1.8, 6.0, 1.8))
	# Valve, on the side facing the gate.
	var v := HC + Vector3(0, 0, 3.75)
	kit.block("copper", MeshKit.at(v + Vector3(0, 0.55, 0)), Vector3(1.3, 1.1, 0.8), "metal", 0.04)
	kit.tube("copper", [v + Vector3(0, 1.0, -0.2), v + Vector3(0, 1.6, -0.5), v + Vector3(0, 2.4, -1.6)], 0.16, 10)
	kit.torus("cloth_red", MeshKit.at(v + Vector3(0, 1.32, 0.42), Vector3(70, 0, 0)), 0.36, 0.045, 32, 8)
	for i in 3:
		kit.box("gold", MeshKit.at(v + Vector3(0, 1.32, 0.42), Vector3(70, 0, 0)) * MeshKit.at(Vector3.ZERO, Vector3(0, i * 60.0, 0)), Vector3(0.7, 0.03, 0.04))
	_sign("HAUPTVENTIL", MeshKit.at(v + Vector3(0, 0.72, 0.405)), 0.15, Color(0.95, 0.78, 0.45))
	crown.valve = _spot("Valve", MeshKit.at(v + Vector3(0, 1.25, 0.3)), Vector3(1.1, 0.9, 0.7), "Hauptventil", null, 0.8)
	for place: Array in [[60.0, "shells", 6], [120.0, "revolver", 12], [240.0, "shells", 6], [300.0, "flares", 3]]:
		_ammo(HC + _polar(place[0], 19.6, 0.02), place[1], place[2], {"revolver": "cloth_red", "shells": "book_b", "flares": "book_c"}[place[1]])
	for deg: float in [90.0, 180.0, 270.0]:
		_bandages(HC + _polar(deg, 19.6, 0.02))
	crown.hall_zone = _zone("ZoneHall", HC + Vector3.UP * 5.0, Vector3(34, 10, 34), &"ReverbHall", 0.7)
	_probe(HC + Vector3.UP * 6.0, Vector3(44, 26, 44), Color(0.055, 0.05, 0.09))
	_dress_round_hall()


func _people() -> void:
	crown.cassian = _resident("Cassian", "man", HC + Vector3(2.3, 0.01, 5.4), 160.0, Color(0.34, 0.36, 0.42), "CASSIAN",
			["Ich habe Bruno den Brief gebracht. Er hat geweint und mir Suppe gegeben. In der Krone hat mir nie jemand Suppe gegeben.",
			"Ich kann meinen eigenen Fall verlangsamen, drei Sekunden lang. Dafür haben sie mich verstoßen. Heute war ich zum ersten Mal froh darum.",
			"Wenn du öffnest, sinken wir. Langsam, wenn du uns trägst. Du kannst beide Richtungen. Das konnte keiner von uns.",
			"Wenn du dich hineinsetzt, knien sie morgen alle. Sie knien jetzt schon, unten auf der Allee. Es fühlt sich gut an, oder? Genau das macht mir Angst."])
	crown.cassian.bows = false
	# He carries his own little light: this is the face the whole journey leads to.
	var candle := _add(OmniLight3D.new(), "Candle", Transform3D(Basis.IDENTITY, Vector3(0.55, 1.95, -0.95)), crown.cassian) as OmniLight3D
	candle.light_color = Color(1.0, 0.72, 0.45)
	candle.light_energy = 1.7
	candle.omni_range = 2.6
	candle.light_size = 0.12
	# Those whose memories were given back wait in the foyer, each with something to give.
	for friend: Array in [
			["plum", "lady", Vector3(-4.8, 0, 1.0), 90.0, Color(0.6, 0.42, 0.66), "PFLAUMENFRAU", ["Matteo. Er hieß Matteo. Ich habe heute zum ersten Mal wieder seinen Namen gerufen.", "Nehmen Sie. Die sind für jemanden mit nassen Händen."]],
			["quint", "worker", Vector3(-4.8, 0, 3.2), 90.0, Color(0.42, 0.52, 0.32), "OBERGÄRTNER QUINT", ["Sie hat falsch gesungen. So falsch! Hören Sie, ich kann es noch.", "Das hier habe ich vom Baum zurückgeholt. Er hat Ihren Namen gesagt. Den richtigen."]],
			["weeper", "worker", Vector3(-4.8, 0, 5.2), 90.0, Color(0.35, 0.33, 0.3), "DER MANN AUS NR. 14", ["Marta. Mit M. Ich wusste es doch. Mit M!", "Man wollte mich hinauswerfen. Aber wer so viel wiegt wie ich jetzt, den hebt keiner mehr an."]]]:
		var place := _add(Node3D.new(), "Friend" + (friend[0] as String).capitalize(), MeshKit.at(Vector3.ZERO))
		var who := _citizen(place, "Person", "citizen_" + friend[1], friend[2], friend[3], friend[4], friend[5], PackedStringArray(friend[6]))
		who.bows = false
		var gift := (friend[2] as Vector3) + Vector3(0.1, 0.02, -0.9)
		match friend[0]:
			"plum":
				_bandages(gift)
			"quint":
				_tonic(gift, "residuum", 20.0, "glow_violet", "Quints Heimweh: mehr Residuum")
			"weeper":
				_ammo(gift, "shells", 14, "book_b")
		level.get_child(-1).reparent(place, false)
		crown.friends[friend[0]] = place


func _enemies() -> void:
	_enemy("AmbushLightA", "light", Vector3(-9.0, 0.05, -30.4), 180.0, crown.ambush, true, "revolver", 6)
	_enemy("AmbushLightB", "light", Vector3(3.4, 0.05, -30.4), 180.0, crown.ambush, true, "shells", 4)
	_enemy("AmbushWeigher", "weigher", Vector3(-3.6, 0.05, -30.0), 180.0, crown.ambush, true, "shells", 4)
	_enemy("AmbushCollector", "collector", Vector3(-0.8, 0.05, -29.6), 180.0, crown.ambush, true, "revolver", 6)
	crown.boss = _enemy("FirstBearer", "first_bearer", HC + Vector3(-7.5, 0.05, -8.0), 180.0, crown.trial, true, "shells", 0)
	for i in 2:
		_enemy("HelperA%d" % i, "light", HC + _polar(140.0 + 80.0 * i, 17.6, 0.05), 180.0, crown.support[0], true, "shells", 4)
	_enemy("HelperB0", "weigher", HC + _polar(200.0, 17.6, 0.05), 180.0, crown.support[1], true, "shells", 6)
	_enemy("HelperB1", "collector", HC + _polar(150.0, 17.6, 0.05), 180.0, crown.support[1], true, "revolver", 6)


## Ysolde on her chair, the iron crown above her and the three chains that hold it.
func _throne() -> void:
	kit.chunk = "throne"
	var seat := HC + Vector3(0, 0, -17.2)
	kit.lathe("night_marble", MeshKit.at(seat), [Vector2(3.0, 0), Vector2(2.9, 0.1), Vector2(2.5, 0.12), Vector2(2.4, 0.22), Vector2(0, 0.22)], 48)
	kit.torus("gold", MeshKit.at(seat + Vector3.UP * 0.12), 2.7, 0.03, 48, 5)
	var back := seat + Vector3(0, 0.22, -0.62)
	kit.block("mahogany", MeshKit.at(back + Vector3(0, 1.5, 0)), Vector3(1.5, 3.0, 0.24), "wood", 0.04)
	kit.box("cloth_wine", MeshKit.at(back + Vector3(0, 1.55, 0.14)), Vector3(1.05, 2.1, 0.08), 0.03)
	kit.box("mahogany", MeshKit.at(seat + Vector3(0, 0.44, -0.2)), Vector3(1.3, 0.44, 0.9), 0.04)
	kit.box("cloth_wine", MeshKit.at(seat + Vector3(0, 0.68, -0.18)), Vector3(1.0, 0.06, 0.8), 0.03)
	kit.torus("gold", MeshKit.at(back + Vector3(0, 3.35, 0), Vector3(90, 0, 0)), 0.5, 0.06, 36, 8)
	for s: float in [-1.0, 1.0]:
		kit.box("mahogany", MeshKit.at(seat + Vector3(s * 0.66, 0.95, -0.16)), Vector3(0.14, 0.1, 0.9), 0.03)
		kit.box("mahogany", MeshKit.at(seat + Vector3(s * 0.66, 0.6, 0.22)), Vector3(0.12, 0.66, 0.12), 0.02)
		kit.sphere("gold", seat + Vector3(s * 0.66, 1.02, 0.3), 0.08, 14)
		kit.lathe("gold", MeshKit.at(back + Vector3(s * 0.7, 3.0, 0)), [Vector2(0.12, 0), Vector2(0.09, 0.1), Vector2(0.13, 0.22), Vector2(0, 0.42)], 14)
	_glow(seat + Vector3(0, 3.2, 2.4), Color(0.8, 0.5, 1.0), 2.2, 8.0)
	var iron := _add(Node3D.new(), "IronCrown", MeshKit.at(seat + Vector3(0, 7.4, 0.3))) as Node3D
	var k := kit.part(iron)
	k.torus("iron", MeshKit.at(Vector3.ZERO), 2.3, 0.2, 48, 10)
	k.torus("gold", MeshKit.at(Vector3(0, 0.34, 0)), 2.3, 0.07, 48, 8)
	k.torus("iron", MeshKit.at(Vector3(0, 0.62, 0)), 2.36, 0.12, 48, 8)
	for i in 12:
		var deg := i * 30.0
		k.box("iron", MeshKit.at(_polar(deg, 2.34, 0.3), Vector3(0, deg, 0)), Vector3(0.3, 0.7, 0.14), 0.03)
		k.lathe("iron" if i % 2 else "gold", MeshKit.at(_polar(deg, 2.38, 0.7)), [Vector2(0.17, 0), Vector2(0.13, 0.5), Vector2(0.17, 0.62), Vector2(0, 1.5 if i % 2 == 0 else 1.0)], 10)
	for i in 3:
		k.tube("iron", [_polar(i * 120.0 + 60.0, 2.3, 0.6), Vector3(0, 2.4, 0)], 0.06, 6)
	k.flush()
	var ysolde := Ysolde.new()
	for deg: float in [67.5, 292.5, 157.5]:
		var at := HC + _polar(deg, 13.3, 4.0)
		var anchor := _add(Tearable.new(), "Anchor%d" % int(deg), MeshKit.at(at, Vector3(0, deg + 180.0, 0))) as Tearable
		anchor.size = Vector3(1.0, 1.0, 0.5)
		anchor.strength = 170.0
		var a := kit.part(anchor)
		a.box("iron", MeshKit.at(Vector3.ZERO), Vector3(0.95, 0.95, 0.22), 0.04)
		a.torus("gold", MeshKit.at(Vector3(0, 0, 0.16), Vector3(90, 0, 0)), 0.3, 0.07, 28, 8)
		a.sphere("glow_violet", Vector3(0, 0, 0.16), 0.13, 14)
		for x: float in [-0.36, 0.36]:
			for y: float in [-0.36, 0.36]:
				a.sphere("gold", Vector3(x, y, 0.12), 0.06, 8)
		var turn := MeshKit.at(at, Vector3(0, deg + 180.0, 0)).affine_inverse()
		var above := at + Vector3.UP * 5.4
		a.torus("iron", turn * MeshKit.at(above, Vector3(0, deg, 90)), 0.28, 0.06, 20, 6)
		a.tube("iron", [turn * (at + Vector3.UP * 0.3), turn * above, turn * (iron.position + Vector3(0, 2.4, 0))], 0.055, 6)
		a.flush()
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(0.75, 0.4, 1.0)
		lamp.light_energy = 1.6
		lamp.omni_range = 3.5
		_add(lamp, "Lamp", MeshKit.at(Vector3(0, 0, 0.8)), anchor)
		ysolde.anchors.append(anchor)
	var rubble := _add(Node3D.new(), "Rubble", MeshKit.at(seat)) as Node3D
	var r := kit.part(rubble)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 34:
		var far := rng.randf_range(0.3, 2.6)
		var size := rng.randf_range(0.18, 0.6)
		r.box("night_marble" if i % 3 else "mahogany", MeshKit.at(_polar(rng.randf_range(0, 360), far, 0.22 + size * 0.3 + maxf(0.0, 0.7 - far * 0.35)), Vector3(rng.randf_range(-40, 40), rng.randf_range(0, 180), rng.randf_range(-40, 40))), Vector3(size, size * 0.7, size * 1.3), 0.04)
	r.flush()
	_citizen(level, "Ysolde", "citizen_woman_sit", seat + Vector3(0, 0.24, -0.1), 180.0, Color(0.3, 0.2, 0.36), "LADY YSOLDE", PackedStringArray(), ysolde)
	ysolde.pose = "sit"
	ysolde.bows = false
	ysolde.iron_crown = iron
	ysolde.rubble = rubble
	ysolde.set_meta("since", 4)
	crown.ysolde = ysolde
	# The family's last guard waits in the passage behind the gate.
	for i in 6:
		var kind: String = ["weigher", "light", "collector", "light", "weigher", "collector"][i]
		var enemy := _enemy("Guard%d" % i, kind, HC + Vector3(-2.0 + 2.0 * (i % 3), 0.05, 19.4 + 2.2 * (i / 3)), 0.0, crown.guard, true, "shells", 3)
		enemy.set_meta("since", 4)
		crown.guards.append(enemy)


func _sound() -> void:
	var player := AudioStreamPlayer.new()
	player.stream = load("res://assets/audio/crown.res")
	player.volume_db = -10.0
	player.bus = &"Music"
	_add_plain(player, "Track", crown)
	crown.track = player
	var music := CombatMusic.new()
	music.loudness = -7.0
	_add_plain(music, "CombatMusic", crown)
	crown.music = music


func _navigate() -> void:
	var source := NavigationMeshSourceGeometryData3D.new()
	for body in level.get_children():
		if body is StaticBody3D and body.name.begins_with("Solid"):
			for node in body.get_children():
				source.add_faces((node as CollisionShape3D).shape.get_debug_mesh().get_faces(), (node as CollisionShape3D).transform)
	_bake(source, "Navigation", AABB(Vector3(-23, -1, -84), Vector3(46, 4, 93)))
