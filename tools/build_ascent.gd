extends CityAvenue
## Bakes world/ascent.scn: rocket cabin, silo, winter mountains, Aurelia and its arrival district.
## Re-running this tool overwrites the scene.
## Run: godot --headless --path . res://tools/build_ascent.tscn
##
## The rocket stands at the origin and never moves. Hatch towards +X, big window towards -Z.
## Silo, mountains and city hang on their own nodes, which world/ascent.gd moves past it.

const OUT := "res://world/ascent.scn"
const HATCH_FROM := 76.0  ## Degrees around the rocket, 0 = +Z, 90 = +X.
const HATCH_TO := 104.0
const WINDOW := Vector2(117.0, 243.0)
const PORT := Vector2(256.0, 284.0)  ## Small window on the left.

var ascent: Ascent
var noise := FastNoiseLite.new()


func _ready() -> void:
	noise.seed = 1931
	noise.frequency = 0.0011
	noise.fractal_octaves = 6
	_all_materials()
	load_district_materials()
	ascent = Ascent.new()
	ascent.name = "Ascent"
	level = ascent
	kit = MeshKit.new(ascent, mats)
	_environment()
	ascent.environment = world_environment
	ascent.moon = moon
	ascent.sun = sun
	ascent.bolt = bolt
	_rocket()
	_cabin()
	_controls()
	_silo()
	_night()
	_city()
	_plaza()
	_people()
	_audio()
	kit.flush()
	_finish(OUT)


func _hull(y: float) -> float:
	return 3.3 * sqrt(maxf(1.0 - pow(maxf(y + 7.0, 0.0) / 13.0, 1.9), 0.0))


## Shell between two heights over an arc, inside and outside.
func _shell(y0: float, y1: float, from_deg: float, to_deg: float, inner := "walnut", outer := "hull") -> void:
	var outside := PackedVector2Array()
	var inside := PackedVector2Array()
	var steps := maxi(1, ceili((y1 - y0) / 0.3))
	for i in steps + 1:
		var y := lerpf(y0, y1, float(i) / steps)
		outside.append(Vector2(_hull(y), y))
		inside.append(Vector2(_hull(y) - 0.2, y))
	var segments := maxi(2, int((to_deg - from_deg) / 4.0))
	kit.lathe(outer, Transform3D.IDENTITY, outside, segments, false, from_deg, to_deg)
	if not inner.is_empty():
		kit.lathe(inner, Transform3D.IDENTITY, inside, segments, true, from_deg, to_deg)


## Brass frame following the hull around an opening, plus the pane.
func _glazing(y0: float, y1: float, from_deg: float, to_deg: float, bars: int, rails: PackedFloat32Array) -> void:
	var inside := PackedVector2Array()
	for i in 9:
		var y := lerpf(y0, y1, i / 8.0)
		inside.append(Vector2(_hull(y) - 0.09, y))
	kit.lathe("cabin_glass", Transform3D.IDENTITY, inside, 24, true, from_deg, to_deg)
	for i in bars + 1:
		var deg := lerpf(from_deg, to_deg, float(i) / bars)
		var edge := i == 0 or i == bars
		var points := PackedVector3Array()
		for p in inside:
			points.append(_polar(deg, p.x, p.y))
		kit.tube("gold", points, 0.11 if edge else 0.032, 8)
	for y: float in [y0, y1] + Array(rails):
		var points := PackedVector3Array()
		for i in 25:
			points.append(_polar(lerpf(from_deg, to_deg, i / 24.0), _hull(y) - 0.09, y))
		kit.tube("gold", points, 0.11 if y == y0 or y == y1 else 0.026, 8)


func _rocket() -> void:
	kit.chunk = "rocket"
	const TOP := 4.1
	_shell(-0.3, 0.0, 0.0, 360.0, "iron")
	_shell(0.0, 0.8, HATCH_TO, HATCH_FROM + 360.0)
	_shell(0.8, 2.05, HATCH_TO, WINDOW.x)
	_shell(0.8, 2.05, WINDOW.y, PORT.x)
	_shell(0.8, 2.05, PORT.y, HATCH_FROM + 360.0)
	_shell(2.05, TOP, WINDOW.y, WINDOW.x + 360.0)
	_shell(TOP, 5.7, 0.0, 360.0, "walnut")
	_glazing(0.8, TOP, WINDOW.x, WINDOW.y, 6, PackedFloat32Array([1.95, 3.0]))
	_glazing(0.8, 2.05, PORT.x, PORT.y, 2, PackedFloat32Array())
	# Outer hull down to the engines.
	var hull := PackedVector2Array([Vector2(2.4, -44.0), Vector2(3.3, -42.0), Vector2(3.3, -7.0)])
	for i in range(1, 15):
		hull.append(Vector2(_hull(lerpf(-7.0, -0.3, i / 14.0)), lerpf(-7.0, -0.3, i / 14.0)))
	kit.lathe("hull", Transform3D.IDENTITY, hull, 64)
	for y: float in [-40.0, -33.0, -26.0, -19.0, -12.5, -7.0]:
		kit.torus("brass", MeshKit.at(Vector3(0, y, 0)), 3.31, 0.09, 64, 8)
	for i in 5:
		var p := _polar(i * 72.0, 1.7, -44.0)
		kit.lathe("iron", MeshKit.at(p), [Vector2(0.95, -2.2), Vector2(0.7, -1.2), Vector2(0.4, 0)], 20)
		kit.lathe("glow_fire", MeshKit.at(p), [Vector2(0.9, -2.1), Vector2(0.3, -0.6)], 20, true)
	for i in 4:
		var turn := Transform3D(Basis(Vector3.UP, TAU * i / 4.0 + 0.785), Vector3.ZERO)
		for face: float in [-1.0, 1.0]:
			kit.quad("hull", turn * Vector3(face * 0.12, -26, 3.2), turn * Vector3(face * 0.12, -36, 6.4), turn * Vector3(face * 0.12, -47, 7.0), turn * Vector3(face * 0.12, -42, 3.2), turn.basis.x * face)
	kit.sphere("brass", Vector3.UP * 6.1, 0.24, 16)
	kit.tube("brass", [Vector3.UP * 5.6, Vector3.UP * 7.6], 0.05, 8)
	kit.cylinder("hull", MeshKit.at(Vector3(0, 5.75, 0)), _hull(5.6) + 0.02, 0.2, 32)

	# Collision: floor, wall ring with the hatch opening, ceiling.
	kit.solid("metal", MeshKit.at(Vector3(0, -0.15, 0)), Vector3(5.6, 0.3, 5.6))
	for i in 24:
		var deg := 7.5 + i * 15.0
		if deg > 75.0 and deg < 105.0:
			continue
		kit.solid("wood", Transform3D(Basis(Vector3.UP, deg_to_rad(deg)), _polar(deg, 2.52, 1.5)), Vector3(0.72, 3.4, 0.36))
	kit.solid("wood", MeshKit.at(Vector3(2.4, 2.65, 0)), Vector3(0.5, 1.1, 1.6))


func _cabin() -> void:
	kit.chunk = "cabin"
	# Floor: riveted plate with a brass compass.
	kit.lathe("iron", Transform3D.IDENTITY, [Vector2(2.62, 0.0), Vector2(0, 0)], 48)
	kit.torus("gold", MeshKit.at(Vector3.ZERO), 2.1, 0.014, 64, 6)
	kit.torus("gold", MeshKit.at(Vector3.ZERO), 1.25, 0.012, 64, 6)
	for i in 16:
		kit.box("gold", Transform3D(Basis(Vector3.UP, TAU * i / 16.0), _polar(i * 22.5, 1.68, 0.0)), Vector3(0.018 if i % 4 else 0.06, 0.02, 0.82), 0.004)
	kit.box("iron", MeshKit.at(Vector3(2.6, -0.01, 0)), Vector3(0.5, 0.04, 1.2), 0.01)
	# Ribs, padded panels and a brass rail along the wall.
	for deg: float in [104.0, 252.0, 288.0, 312.0, 336.0, 360.0, 384.0, 408.0, 436.0]:
		var rib := PackedVector3Array()
		for i in 13:
			var y := lerpf(0.0, 5.5, i / 12.0)
			rib.append(_polar(deg, _hull(y) - 0.22, y))
		kit.tube("iron", rib, 0.055, 8)
		if deg != HATCH_TO and deg != HATCH_FROM + 360.0:  # The door posts carry no rail.
			kit.sphere("gold", _polar(deg, _hull(0.85) - 0.24, 0.85), 0.055, 10)
	for deg: float in [300.0, 324.0, 348.0, 372.0, 396.0, 422.0]:
		for row in 2:
			var y := 1.25 + row * 0.72
			var lean := Transform3D(Basis(Vector3.UP, deg_to_rad(deg)), _polar(deg, _hull(y) - 0.23, y)) * MeshKit.at(Vector3.ZERO, Vector3(-7.0 - row * 3.0, 0, 0))
			_model("wall_pad", (lean * MeshKit.at(Vector3.ZERO, Vector3(0, 0, 0))).scaled_local(Vector3(1.0 - row * 0.09, 1, 1)))
	_wall_rail(HATCH_TO, HATCH_FROM + 360.0)
	for y: float in [4.35, 4.9]:
		kit.torus("iron", MeshKit.at(Vector3(0, y, 0)), _hull(y) - 0.24, 0.05, 48, 8)
	# Pipes and pressure bottles behind the seat.
	for i in 4:
		var deg := 345.0 + i * 3.4
		kit.tube("brass" if i % 2 else "iron", [_polar(deg, 2.2, 0.0), _polar(deg, 2.2, 0.55), _polar(deg, _hull(3.0) - 0.32, 3.0), _polar(deg, _hull(4.8) - 0.3, 4.8)], 0.026 + 0.008 * (i % 3), 8)
	for deg: float in [8.0, 20.0]:
		var p := _polar(deg, 2.12, 0.0)
		kit.cylinder("cloth_wine", MeshKit.at(p + Vector3.UP * 0.5), 0.15, 0.86, 20, 0.05)
		kit.cylinder("gold", MeshKit.at(p + Vector3.UP * 0.98), 0.045, 0.12, 12, 0.01)
		for y: float in [0.22, 0.75]:
			kit.torus("iron", MeshKit.at(p + Vector3.UP * y), 0.155, 0.014, 24, 6)

	# The seat. The straps are already adjusted.
	var seat := MeshKit.at(Vector3(0, 0, 0.42))
	_model("seat", seat)
	kit.solid("wood", seat * MeshKit.at(Vector3(0, 0.25, 0)), Vector3(0.6, 0.5, 0.6))
	kit.solid("wood", seat * MeshKit.at(Vector3(0, 0.9, 0.45)), Vector3(0.66, 1.2, 0.2))
	var chair := _add(StaticBody3D.new(), "Seat", seat) as StaticBody3D
	chair.collision_layer = 8
	_shape(chair, Vector3(0.75, 1.5, 0.95), Vector3(0, 0.75, 0.12))
	ascent.seat_use = _usable(chair, "Hinsetzen")
	ascent.seat = _add(Marker3D.new(), "SeatMarker", MeshKit.at(Vector3(0, -0.36, 0.42))) as Marker3D
	ascent.spawn = _add(Marker3D.new(), "Spawn", MeshKit.at(Vector3(1.45, 0.03, 0.35), Vector3(0, 60, 0))) as Marker3D

	# Things someone left in here, and the paperwork.
	kit.box("walnut", MeshKit.at(_polar(310.0, 2.06, 0.62), Vector3(0, 310, 0)), Vector3(0.7, 0.04, 0.36), 0.01)
	for s: float in [-0.3, 0.3]:
		kit.tube("gold", [_polar(310.0 + s * 24.0, 2.0, 0.6), _polar(310.0 + s * 24.0, 2.3, 0.35)], 0.014, 6)
	_paper(_polar(310.0, 2.04, 0.645), 300.0, "passage")
	_sign("PLÄTZE: 1", Transform3D(Basis(Vector3.UP, deg_to_rad(216)), _polar(36.0, 1.87, 2.74)) * MeshKit.at(Vector3.ZERO, Vector3(-14, 0, 0)), 0.11, Color(0.95, 0.75, 0.42))
	_sign("ZUGELASSENES GEWICHT: 71 kg\nDAVON SCHULD: 0 kg", Transform3D(Basis(Vector3.UP, deg_to_rad(216)), _polar(36.0, 1.92, 2.54)) * MeshKit.at(Vector3.ZERO, Vector3(-14, 0, 0)), 0.044, Color(0.95, 0.75, 0.42))

	# Lights.
	kit.tube("black", [Vector3(0, 4.9, 0.95), Vector3(0, 3.55, 0.95)], 0.012, 6)
	kit.lathe("gold", MeshKit.at(Vector3(0, 3.4, 0.95)), [Vector2(0.24, 0.0), Vector2(0.2, 0.07), Vector2(0.03, 0.15)], 24)
	kit.sphere("bulb_warm", Vector3(0, 3.4, 0.95), 0.07, 12)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.72, 0.44)
	lamp.omni_range = 5.0
	lamp.light_size = 0.06
	lamp.shadow_enabled = true
	lamp.shadow_bias = 0.05
	ascent.lamp = _add(lamp, "CabinLamp", MeshKit.at(Vector3(0, 3.25, 0.95))) as Light3D
	var fill := OmniLight3D.new()  # Bounce light from all that wood.
	fill.light_color = Color(1.0, 0.7, 0.45)
	fill.light_energy = 1.1
	fill.light_specular = 0.0
	fill.omni_range = 4.5
	_add(fill, "CabinFill", MeshKit.at(Vector3(0, 2.6, -0.5)))
	for deg: float in [108.0, 252.0]:
		var p := _polar(deg, _hull(2.6) - 0.36, 2.6)
		kit.sphere("bulb_red", p, 0.06, 12)
		kit.lathe("gold", MeshKit.at(p + Vector3.DOWN * 0.1), [Vector2(0.09, 0), Vector2(0.09, 0.05), Vector2(0.05, 0.06)], 16)
		var red := OmniLight3D.new()
		red.light_color = Color(1.0, 0.09, 0.04)
		red.light_energy = 0.0
		red.omni_range = 4.5
		ascent.alarms.append(_add(red, "AlarmLight", MeshKit.at(p * Vector3(0.88, 1, 0.88))) as Light3D)
	var exhaust := OmniLight3D.new()
	exhaust.light_color = Color(1.0, 0.55, 0.24)
	exhaust.omni_range = 60.0
	exhaust.omni_attenuation = 0.7
	exhaust.light_energy = 0.0
	ascent.exhaust = _add(exhaust, "Exhaust", MeshKit.at(Vector3(0, -30, -7.0))) as Light3D
	_zone("ZoneCabin", Vector3(0, 2, 0), Vector3(5, 5, 5), &"ReverbRoom", 0.3)


const TOP_RAIL := 0.85


## Handrail along the wall from one side of the hatch round to the other. Each end turns into the wall and sits in a
## rosette on the door post, so the opening stays free.
func _wall_rail(from_deg: float, to_deg: float) -> void:
	var r := _hull(TOP_RAIL) - 0.24
	const CLEAR := 4.6  ## Degrees between the door post and the bend.
	var points := PackedVector3Array()
	var steps := int((to_deg - from_deg) / 5.0)
	for i in steps + 1:
		points.append(_polar(lerpf(from_deg + CLEAR, to_deg - CLEAR, float(i) / steps), r, TOP_RAIL))
	kit.tube("gold", points, 0.035, 12)
	for end: Vector2 in [Vector2(from_deg, 1.0), Vector2(to_deg, -1.0)]:
		var bend := PackedVector3Array()
		for i in 6:
			var a := PI * 0.5 * i / 5.0
			bend.append(_polar(end.x + end.y * (CLEAR - 1.4 * sin(a)), r + 0.075 * (1.0 - cos(a)), TOP_RAIL))
		bend.append(_polar(end.x + end.y * (CLEAR - 1.4), r + 0.19, TOP_RAIL))
		kit.tube("gold", bend, 0.035, 12)
		var foot := _polar(end.x + end.y * (CLEAR - 1.4), r + 0.03, TOP_RAIL)
		var out := Vector3(foot.x, 0, foot.z).normalized()
		var turn := Transform3D(Basis(Quaternion(Vector3.UP, -out)), foot + out * 0.02)
		kit.lathe("gold", turn, [Vector2(0.075, -0.03), Vector2(0.075, 0.0), Vector2(0.062, 0.014), Vector2(0.045, 0.02)], 20)


# --- controls -----------------------------------------------------------------------------------

func _control(node_name: String, xf: Transform3D, prompt: String, title: String, size: Vector3, travel: Vector3, sound: String,
		done_prompt: String, lamp_at: Vector3) -> RocketControl:
	var node := _add(RocketControl.new(), node_name, xf) as RocketControl
	var body := _add(StaticBody3D.new(), "Body", Transform3D.IDENTITY, node) as StaticBody3D
	body.collision_layer = 8
	_shape(body, size, Vector3(0, 0, size.z * 0.5))
	node.interactable = _usable(body, prompt)
	node.done_prompt = done_prompt
	node.travel = travel
	node.sound = sound
	node.handle = _add(Node3D.new(), "Handle", Transform3D.IDENTITY, node)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 0.0
	light.omni_range = 0.9
	node.lamp = _add(light, "Lamp", MeshKit.at(lamp_at + Vector3.BACK * 0.07), node) as Light3D
	var k := kit.part(node)
	k.sphere("vessel", lamp_at, 0.022, 10)
	k.torus("gold", MeshKit.at(lamp_at, Vector3(90, 0, 0)), 0.026, 0.007, 16, 6)
	k.flush()
	_sign(title, MeshKit.at(Vector3(0, -size.y * 0.5 + 0.03, 0.022)), 0.045, Color(0.95, 0.76, 0.42), node)
	return node


func _controls() -> void:
	kit.chunk = "console"
	var wall := func(deg: float, y: float) -> Transform3D:  # Faces the middle of the cabin.
		return Transform3D(Basis(Vector3.UP, deg_to_rad(deg + 180.0)), _polar(deg, _hull(y) - 0.32, y)) * MeshKit.at(Vector3.ZERO, Vector3(8, 0, 0))
	# Gyro: breaker with a spinning wheel behind glass.
	ascent.gyro = _control("Gyro", wall.call(336.0, 1.35), "Kreisel anwerfen", "KREISEL", Vector3(0.5, 0.56, 0.12), Vector3(-115, 0, 0), "breaker", "Kreisel läuft", Vector3(0.19, 0.22, 0.02))
	kit.box("iron", (wall.call(336.0, 1.35) as Transform3D) * MeshKit.at(Vector3(0, 0, -0.03)), Vector3(0.52, 0.6, 0.09), 0.02)
	var g := kit.part(ascent.gyro.handle)
	for s: float in [-0.08, 0.08]:
		g.tube("gold", [Vector3(s, 0, 0.03), Vector3(s, 0.13, 0.13)], 0.012, 8)
	g.tube("walnut", [Vector3(-0.11, 0.13, 0.13), Vector3(0.11, 0.13, 0.13)], 0.022, 12)
	g.flush()
	# Fuel valve: hand wheel.
	ascent.valve = _control("Valve", wall.call(48.0, 1.3), "Treibstoff öffnen", "TREIBSTOFF", Vector3(0.52, 0.62, 0.14), Vector3(0, 0, -300), "steam", "Treibstoff fließt", Vector3(0.2, 0.25, 0.02))
	kit.box("iron", (wall.call(48.0, 1.3) as Transform3D) * MeshKit.at(Vector3(0, 0, -0.03)), Vector3(0.54, 0.66, 0.09), 0.02)
	var v := kit.part(ascent.valve.handle)
	v.torus("cloth_red", MeshKit.at(Vector3(0, 0.02, 0.1), Vector3(90, 0, 0)), 0.15, 0.018, 32, 8)
	for i in 5:
		var a := TAU * i / 5.0
		v.tube("iron", [Vector3(0, 0.02, 0.09), Vector3(sin(a) * 0.15, 0.02 + cos(a) * 0.15, 0.1)], 0.011, 6)
	v.cylinder("gold", MeshKit.at(Vector3(0, 0.02, 0.07), Vector3(90, 0, 0)), 0.032, 0.1, 14, 0.008)
	v.flush()

	# Console under the window: curved walnut desk with a sloping brass face.
	var slope := MeshKit.at(Vector3(0, 0.74, -1.28), Vector3(-52, 0, 0))  # +Z of the panel looks up at the seat.
	kit.box("walnut", MeshKit.at(Vector3(0, 0.36, -1.52)), Vector3(1.9, 0.72, 0.6), 0.04)
	kit.box("iron", slope * MeshKit.at(Vector3(0, 0, -0.06)), Vector3(1.86, 0.56, 0.12), 0.02)
	kit.box("gold", slope * MeshKit.at(Vector3(0, 0.285, 0.0)), Vector3(1.9, 0.025, 0.05), 0.008)
	kit.box("gold", slope * MeshKit.at(Vector3(0, -0.285, 0.0)), Vector3(1.9, 0.025, 0.05), 0.008)
	for s: float in [-1.0, 1.0]:
		kit.box("walnut", MeshKit.at(Vector3(s * 0.93, 0.42, -1.44)), Vector3(0.08, 0.86, 0.72), 0.03)
		for i in 6:
			kit.sphere("gold", slope * Vector3(s * 0.89, -0.24 + i * 0.096, 0.004), 0.011, 6)
	kit.solid("wood", MeshKit.at(Vector3(0, 0.45, -1.62)), Vector3(1.9, 0.9, 0.75))
	# Three dials: height, thrust, weight.
	for i in 3:
		var dial := slope * MeshKit.at(Vector3(-0.3 + i * 0.3, 0.13, 0.0))
		var flat := dial * MeshKit.at(Vector3.ZERO, Vector3(90, 0, 0))
		kit.cylinder("dial", flat, 0.105, 0.03, 32)
		kit.torus("gold", flat * MeshKit.at(Vector3(0, 0.018, 0)), 0.108, 0.012, 32, 8)
		for t in 11:
			var a := deg_to_rad(130.0 - 26.0 * t)
			var red: bool = i == 2 and t > 8
			kit.box("cloth_red" if red else "black", flat * Transform3D(Basis(Vector3.UP, a), Vector3(-sin(a) * 0.084, 0.0165, -cos(a) * 0.084)), Vector3(0.004 if t % 5 else 0.008, 0.002, 0.022))
		var needle := _add(Node3D.new(), "Needle", flat * MeshKit.at(Vector3(0, 0.021, 0)))
		var n := kit.part(needle)
		n.box("black", MeshKit.at(Vector3(0, 0, -0.034)), Vector3(0.006, 0.003, 0.09))
		n.cylinder("gold", MeshKit.at(Vector3.ZERO), 0.011, 0.008, 12)
		n.flush()
		ascent.gauges.append(needle)
		_sign(["HÖHE", "SCHUB", "GEWICHT"][i], dial * MeshKit.at(Vector3(0, -0.045, 0.018)), 0.02)
	# Dome lever, ignition, ballast.
	ascent.dome_lever = _control("DomeLever", slope * MeshKit.at(Vector3(-0.68, 0.0, 0.0)), "Kuppel öffnen", "KUPPEL", Vector3(0.3, 0.5, 0.2), Vector3(-75, 0, 0), "lever", "Kuppel offen", Vector3(0.1, 0.2, 0.02))
	_lever(ascent.dome_lever, "gold", Vector3(-0.02, 0.0, 0.0))
	ascent.ignition = _control("Ignition", slope * MeshKit.at(Vector3(0.0, -0.14, 0.0)), "Zündung", "ZÜNDUNG", Vector3(0.36, 0.24, 0.16), Vector3(-70, 0, 0), "lever", "Gezündet", Vector3(0.14, 0.07, 0.02))
	_lever(ascent.ignition, "cloth_red", Vector3(0.0, 0.02, 0.0), 0.8)
	ascent.ballast = _control("Ballast", slope * MeshKit.at(Vector3(0.68, 0.0, 0.0)), "Ablegen, was zu schwer ist", "BALLAST", Vector3(0.32, 0.5, 0.26), Vector3(0, -140, 0), "ability_switch", "Leer", Vector3(0.12, 0.2, 0.02))
	var b := kit.part(ascent.ballast)
	b.lathe("gold", MeshKit.at(Vector3(0, 0.0, 0.0), Vector3(90, 0, 0)), [Vector2(0.105, 0), Vector2(0.1, 0.03), Vector2(0.07, 0.04)], 24)
	b.lathe("vessel", MeshKit.at(Vector3(0, 0.0, 0.0), Vector3(90, 0, 0)), [Vector2(0.055, 0.03), Vector2(0.075, 0.07), Vector2(0.075, 0.13), Vector2(0.05, 0.17)], 20)
	b.flush()
	var bh := kit.part(ascent.ballast.handle)
	bh.lathe("gold", MeshKit.at(Vector3.ZERO, Vector3(90, 0, 0)), [Vector2(0.06, 0.16), Vector2(0.06, 0.185), Vector2(0.02, 0.2), Vector2(0, 0.205)], 20)
	bh.tube("gold", [Vector3(-0.09, 0, 0.19), Vector3(0.09, 0, 0.19)], 0.012, 8)
	bh.flush()
	_sign("EIGENE LAST", slope * MeshKit.at(Vector3(0.68, 0.155, 0.004)), 0.024, Color(0.95, 0.76, 0.42))
	# Loudspeaker the announcements come from.
	var horn := slope * MeshKit.at(Vector3(0.4, -0.15, 0.0), Vector3(90, 0, 0))
	kit.torus("gold", horn, 0.07, 0.01, 24, 6)
	for i in 4:
		kit.box("black", horn * MeshKit.at(Vector3(0, 0.004, -0.045 + i * 0.03)), Vector3(0.1 if i in [1, 2] else 0.075, 0.006, 0.01))
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.7, 0.4)
	glow.light_energy = 0.35
	glow.omni_range = 1.3
	_add(glow, "DialGlow", MeshKit.at(Vector3(0, 1.12, -1.2)))

	# Hatch: curved door hinged at its rear edge, swings outwards.
	var hinge := _polar(HATCH_FROM, _hull(1.0) - 0.05, 0.0)
	ascent.hatch = _add(AnimatableBody3D.new(), "Hatch", MeshKit.at(hinge)) as AnimatableBody3D
	ascent.hatch.set_meta("surface", "metal")
	_shape(ascent.hatch, Vector3(0.14, 2.0, 1.24), Vector3(_polar(90.0, _hull(1.0) - 0.05, 1.0) - hinge) + Vector3(-0.05, 0, 0))
	ascent.hatch.collision_layer = 1 | 8
	var d := kit.part(ascent.hatch)
	var outside := PackedVector2Array()
	var inside := PackedVector2Array()
	for i in 8:
		var y := lerpf(0.02, 2.03, i / 7.0)
		outside.append(Vector2(_hull(y) - 0.01, y))
		inside.append(Vector2(_hull(y) - 0.17, y))
	d.lathe("hull", MeshKit.at(-hinge), outside, 8, false, HATCH_FROM + 1.2, HATCH_TO - 0.4)
	d.lathe("iron", MeshKit.at(-hinge), inside, 8, true, HATCH_FROM + 1.2, HATCH_TO - 0.4)
	for y: float in [0.02, 2.03]:
		for i in 8:
			var a := lerpf(HATCH_FROM + 1.2, HATCH_TO - 0.4, i / 8.0)
			var b2 := lerpf(HATCH_FROM + 1.2, HATCH_TO - 0.4, (i + 1) / 8.0)
			d.quad("iron", _polar(a, _hull(y) - 0.01, y) - hinge, _polar(b2, _hull(y) - 0.01, y) - hinge, _polar(b2, _hull(y) - 0.17, y) - hinge, _polar(a, _hull(y) - 0.17, y) - hinge, Vector3.UP * signf(y - 1.0))
	var face := Transform3D(Basis(Vector3.BACK, deg_to_rad(90.0 + 9.0)), _polar(90.0, _hull(1.15) - 0.2, 1.15) - hinge)
	d.torus("gold", face, 0.2, 0.022, 32, 8)
	for i in 3:
		var a := TAU * i / 3.0
		d.tube("gold", [face * Vector3.ZERO, face * Vector3(sin(a) * 0.2, 0, cos(a) * 0.2)], 0.014, 6)
	d.flush()
	ascent.hatch_use = _usable(ascent.hatch, "Luke")
	var blocker := _add(StaticBody3D.new(), "HatchBlock", MeshKit.at(Vector3(2.62, 1.2, 0))) as StaticBody3D
	_shape(blocker, Vector3(0.12, 2.4, 1.3))
	blocker.collision_layer = 128
	ascent.hatch_block = blocker.get_child(0)
	for deg: float in [HATCH_FROM - 0.6, HATCH_TO + 0.6]:
		var post := PackedVector3Array()
		for i in 6:
			post.append(_polar(deg, _hull(i * 0.41) - 0.1, i * 0.41))
		kit.tube("gold", post, 0.055, 8)
	var lintel := PackedVector3Array()
	for i in 7:
		lintel.append(_polar(lerpf(HATCH_FROM, HATCH_TO, i / 6.0), _hull(2.07) - 0.1, 2.07))
	kit.tube("gold", lintel, 0.055, 8)


func _lever(control: RocketControl, knob: String, at: Vector3, size := 1.0) -> void:
	control.handle.position = at
	var k := kit.part(control)
	k.box("black", MeshKit.at(at + Vector3(0, 0.02, 0.004)), Vector3(0.05, 0.3, 0.012) * size, 0.004)
	k.flush()
	var h := kit.part(control.handle)
	h.tube("gold", [Vector3.ZERO, Vector3(0, 0.1, 0.13) * size], 0.013, 8)
	h.tube(knob, [Vector3(-0.055, 0.1, 0.13) * size, Vector3(0.055, 0.1, 0.13) * size], 0.023 * size, 12)
	for s: float in [-0.055, 0.055]:
		h.sphere(knob, Vector3(s, 0.1, 0.13) * size, 0.023 * size, 10)
	h.flush()


# --- what the rocket leaves behind ---------------------------------------------------------------

func _silo() -> void:
	ascent.silo = _add(Node3D.new(), "Silo")
	var k := kit.part(ascent.silo)
	const DEPTH := -46.0
	var c := Transform3D.IDENTITY
	k.chunk = "wall"
	k.lathe("concrete", c, [Vector2(11, DEPTH), Vector2(11, 11)], 72, true)
	k.lathe("concrete", c, [Vector2(0, DEPTH), Vector2(11, DEPTH)], 48, true)
	k.lathe("stone", c, [Vector2(13, -2), Vector2(13, 10.6), Vector2(13.4, 10.7), Vector2(13.4, 11.2), Vector2(11, 11.4)], 72)
	k.chunk = "ribs"
	for i in 16:
		var a := deg_to_rad(22.5 * i + 11.25)
		k.box("iron", Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * 10.9 + Vector3.UP * (DEPTH + 11.0) * 0.5), Vector3(0.4, 11.0 - DEPTH, 0.34))
	for y: float in [-42.0, -34.0, -26.0, -18.0, -10.0, 6.2, 10.6]:
		k.torus("iron", MeshKit.at(Vector3(0, y, 0)), 10.8, 0.24, 64, 6)
	for i in 48:
		var xf := Transform3D(Basis(Vector3.UP, TAU * (i + 0.5) / 48.0), _polar((i + 0.5) * 7.5, 9.6, 0.0))
		k.box("iron", xf * MeshKit.at(Vector3(0, -0.06, 0)), Vector3(1.48, 0.12, 2.9))
		k.cylinder("brass", xf * MeshKit.at(Vector3(0, 0.53, -1.42)), 0.025, 1.06, 8)
	for ring: Vector2 in [Vector2(1.06, 0.035), Vector2(0.7, 0.014), Vector2(0.36, 0.014)]:
		k.torus("brass", MeshKit.at(Vector3(0, ring.x, 0)), 8.18, ring.y, 72, 6)
	# Clamps that hold the rocket until ignition.
	for i in 4:
		var turn := Transform3D(Basis(Vector3.UP, TAU * i / 4.0 + 0.785), Vector3.ZERO)
		k.box("iron", turn * MeshKit.at(Vector3(0, -8.2, 7.0)), Vector3(1.0, 1.4, 7.4), 0.05)
		k.box("cloth_red", turn * MeshKit.at(Vector3(0, -8.2, 3.6)), Vector3(1.4, 2.0, 0.5), 0.05)
	k.flush()
	for level_y: float in [8.6, -4.0, -13.0]:
		for i in 3:
			var p := _polar(60.0 + i * 120.0, 9.4, level_y)
			var light := OmniLight3D.new()
			light.light_color = Color(1.0, 0.76, 0.48)
			light.light_energy = 5.5
			light.omni_range = 15.0
			light.light_volumetric_fog_energy = 1.4
			_add(light, "Work", MeshKit.at(p), ascent.silo)
			var out := Vector3(p.x, 0, p.z).normalized()
			k.box("bulb_warm", Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), p + out * 0.95), Vector3(1.5, 0.12, 0.08), 0.02)
			k.box("iron", Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), p + out * 1.05), Vector3(1.7, 0.3, 0.12), 0.02)
	k.chunk = "lamps"
	k.flush()
	# Roof leaves, hinged at the rim.
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var hinge := Vector3(0, 11.4, s * 12.6)
		var leaf := _add(Node3D.new(), "Leaf%d" % i, MeshKit.at(hinge), ascent.silo)
		ascent.dome.append(leaf)
		var l := kit.part(leaf)
		var from_deg := 90.0 if i == 0 else -90.0
		var outside := PackedVector2Array()
		var inside := PackedVector2Array()
		for j in 13:
			var a := deg_to_rad(90.0 * j / 12.0)
			outside.append(Vector2(cos(a) * 12.6, sin(a) * 7.0))
			inside.append(Vector2(cos(a) * 11.0, -0.4 + sin(a) * 6.2))
		var back := MeshKit.at(Vector3(0, 0, -hinge.z))
		l.lathe("iron", back, outside, 32, false, from_deg, from_deg + 180.0)
		l.lathe("iron", back, inside, 32, true, from_deg, from_deg + 180.0)
		for j in 7:
			var yaw := deg_to_rad(from_deg + j * 30.0)
			var rib := PackedVector3Array()
			for p in inside:
				rib.append(back * Vector3(sin(yaw) * p.x, p.y, cos(yaw) * p.x))
			l.tube("iron", rib, 0.14, 6)
		l.flush()
	# Steam around the rocket.
	var steam := GPUParticles3D.new()
	steam.amount = 220
	steam.lifetime = 5.0
	steam.emitting = false
	steam.visibility_aabb = AABB(Vector3(-12, -22, -12), Vector3(24, 36, 24))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	process.emission_ring_axis = Vector3.UP
	process.emission_ring_height = 3.0
	process.emission_ring_radius = 9.5
	process.emission_ring_inner_radius = 4.2
	process.direction = Vector3.UP
	process.spread = 16.0
	process.initial_velocity_min = 2.0
	process.initial_velocity_max = 4.6
	process.gravity = Vector3(0, 0.5, 0)
	process.scale_min = 0.7
	process.scale_max = 1.8
	process.angle_max = 360.0
	process.color_ramp = _fade(Color(0.8, 0.78, 0.76), 0.2)
	steam.process_material = process
	steam.draw_pass_1 = _soft_quad(3.2, Color(0.75, 0.75, 0.78, 0.5))
	ascent.steam = _add(steam, "Steam", MeshKit.at(Vector3(0, -13, 0)), ascent.silo) as GPUParticles3D


func _fade(color: Color, peak: float) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, peak, 1.0])
	g.colors = PackedColorArray([Color(color, 0.0), color, Color(color, 0.0)])
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


func _soft_quad(size: float, color: Color, stretched := Vector2.ONE) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size * stretched
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var dot := GradientTexture2D.new()
	dot.gradient = g
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = dot
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES if stretched == Vector2.ONE else BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	quad.material = m
	return quad


## Winter mountains around the station, seen for a few seconds while the rocket climbs.
func _night() -> void:
	ascent.night = _add(Node3D.new(), "Night")
	const CELLS := 240
	const SIZE := 13.0
	var peaks := FastNoiseLite.new()
	peaks.seed = 5
	peaks.frequency = 0.0021
	peaks.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	peaks.fractal_octaves = 5
	peaks.fractal_gain = 0.42
	peaks.domain_warp_enabled = true
	peaks.domain_warp_amplitude = 60.0
	peaks.domain_warp_frequency = 0.004
	var height := func(x: float, z: float) -> float:
		var far := Vector2(x, z).length()
		var ridge := peaks.get_noise_2d(x, z) * 0.5 + 0.5
		return lerpf(7.0 + noise.get_noise_2d(x * 12.0, z * 12.0) * 3.0, -70.0 + pow(ridge, 2.0) * 420.0, smoothstep(60.0, 620.0, far))
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for j in CELLS + 1:
		for i in CELLS + 1:
			var x := (i - CELLS * 0.5) * SIZE
			var z := (j - CELLS * 0.5) * SIZE
			vertices.append(Vector3(x, height.call(x, z), z))
			normals.append(Vector3(height.call(x - 9.0, z) - height.call(x + 9.0, z), 18.0, height.call(x, z - 9.0) - height.call(x, z + 9.0)).normalized())
			if i < CELLS and j < CELLS and Vector2(x + SIZE * 0.5, z + SIZE * 0.5).length() > 30.0:
				var a := j * (CELLS + 1) + i
				indices.append_array([a, a + 1, a + CELLS + 1, a + 1, a + CELLS + 2, a + CELLS + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var land := MeshInstance3D.new()
	land.mesh = mesh
	land.set_surface_override_material(0, mats["mountain_obj"])
	_add(land, "Mountains", Transform3D.IDENTITY, ascent.night)
	var k := kit.part(ascent.night)
	k.lathe("snow", Transform3D.IDENTITY, [Vector2(58, 5.5), Vector2(13.2, 7.4)], 64)
	k.flush()

	var streaks := GPUParticles3D.new()
	streaks.amount = 260
	streaks.lifetime = 1.1
	streaks.emitting = false
	streaks.visibility_aabb = AABB(Vector3(-16, -30, -20), Vector3(32, 60, 40))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	process.emission_ring_axis = Vector3.UP
	process.emission_ring_height = 4.0
	process.emission_ring_radius = 13.0
	process.emission_ring_inner_radius = 3.6
	process.direction = Vector3.DOWN
	process.spread = 2.0
	process.initial_velocity_min = 22.0
	process.initial_velocity_max = 30.0
	process.gravity = Vector3.ZERO
	process.color_ramp = _fade(Color(0.75, 0.82, 0.95), 0.3)
	streaks.process_material = process
	streaks.draw_pass_1 = _soft_quad(1.0, Color(0.7, 0.78, 0.92, 0.5), Vector2(0.03, 1.7))
	ascent.streaks = _add(streaks, "Streaks", MeshKit.at(Vector3(0, 16, 0))) as GPUParticles3D


func _audio() -> void:
	var make := func(node_name: String, sound: String, volume: float, bus: StringName) -> AudioStreamPlayer:
		var p := AudioStreamPlayer.new()
		p.name = node_name
		p.stream = load("res://assets/audio/%s.res" % sound)
		p.volume_db = volume
		p.bus = bus
		ascent.add_child(p)
		return p
	ascent.wind = make.call("Wind", "wind", -30.0, &"Ambience")
	ascent.engine = make.call("Engine", "engine", -60.0, &"SFX")
	ascent.ambience = make.call("CityAmbience", "city", -50.0, &"Ambience")
	ascent.music = make.call("ArrivalMusic", "arrival", -4.0, &"Music")


# --- Aurelia ----------------------------------------------------------------------------------

func _city() -> void:
	city_root = _add(Node3D.new(), "City")
	ascent.city = city_root
	_skyline()
	var span := _quarter_node("CrownBridge", Vector3.ZERO, 31)
	span.bridge(Vector3(152, 0, 0), Vector3(270, 34, -278), 15.0, 9, 9.0)
	span.k.flush()
	ascent.clouds = _cloud_sea()
	_cloud_rush()


func _cloud_rush() -> void:
	var tube := CylinderMesh.new()
	tube.top_radius = 11.0
	tube.bottom_radius = 11.0
	tube.height = 120.0
	tube.radial_segments = 48
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/cloud_rush.gdshader")
	m.set_shader_parameter("cloud_noise", cloud_texture)
	var rush := MeshInstance3D.new()
	rush.mesh = tube
	rush.visible = false
	rush.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rush.set_surface_override_material(0, m)
	ascent.rush = _add(rush, "CloudRush", Transform3D.IDENTITY) as MeshInstance3D


# --- arrival district ---------------------------------------------------------------------------

const PLAZA := Vector3(36, 0, 0)
const PLAZA_R := 27.0

func _plaza() -> void:
	var home := _add(Node3D.new(), "Arrival", Transform3D.IDENTITY, ascent.city)
	var outer := kit  # Everything here hangs on the city, which moves past the rocket.
	kit = kit.part(home)
	level = home
	c = CityFacades.new(kit, 61)
	var k := kit
	k.chunk = "keel"
	c.island(PLAZA, PLAZA_R, 46.0, 6)
	k.lathe("paving", MeshKit.at(Vector3(36, -0.02, 31)), [Vector2(26, 0), Vector2(0, 0)], 48)
	k.lathe("copper", MeshKit.at(Vector3(36, 0, 31)), [Vector2(4, -34), Vector2(16, -22), Vector2(24, -8), Vector2(27, -3), Vector2(27, -0.05), Vector2(26, 0)], 48)
	k.chunk = "plaza"
	for i in 24:  # Floor collision as wedges of a disc.
		k.solid("stone", Transform3D(Basis(Vector3.UP, TAU * i / 24.0), PLAZA + _polar(i * 15.0, PLAZA_R * 0.5, -0.25)), Vector3(PLAZA_R * 0.27, 0.5, PLAZA_R))
	k.lathe("flagstone", MeshKit.at(PLAZA + Vector3.UP * 0.006), [Vector2(23.5, 0), Vector2(0, 0)], 64)
	for ring: Vector2 in [Vector2(23.4, 0.45), Vector2(15.0, 0.3), Vector2(8.6, 0.6)]:
		k.lathe("marble", MeshKit.at(PLAZA + Vector3.UP * 0.012), [Vector2(ring.x + ring.y, 0), Vector2(ring.x, 0)], 64)
	for i in 12:
		k.box("copper", Transform3D(Basis(Vector3.UP, TAU * i / 12.0), PLAZA + _polar(i * 30.0, 11.8, 0.0)), Vector3(0.24, 0.03, 5.6))
	c.balustrade(PLAZA, PLAZA_R - 0.7, [Vector2(270, 4.2), Vector2(90, 9.5), Vector2(0, 52)], true)
	_gangway(c)
	_arcade()
	_gate(c)
	_furniture(c)
	_dress_plaza()
	k.flush()
	kit = outer
	level = ascent


func _gangway(c: CityKit) -> void:
	var k := c.k
	var from := 2.72
	var to := 9.8
	k.block("iron", MeshKit.at(Vector3((from + to) * 0.5, -0.12, 0)), Vector3(to - from, 0.2, 2.3), "metal", 0.02)
	k.box("cloth_red", MeshKit.at(Vector3((from + to) * 0.5 + 0.3, -0.012, 0)), Vector3(to - from - 0.8, 0.02, 1.3))
	for z: float in [-1.12, 1.12]:
		k.railing("gold", Vector3(4.0 if z < 0.0 else 4.3, -0.02, z), Vector3(to - 0.3, -0.02, z), 1.05, 2.4)
		k.tube("copper", [Vector3(from + 0.6, -0.3, z), Vector3(6.4, -1.7, z), Vector3(to, -3.0, z)], 0.14, 8)
		k.solid("metal", MeshKit.at(Vector3(3.3, 1.2, z + signf(z) * 0.1)), Vector3(1.6, 2.4, 0.1))
	# Cradle that holds the rocket.
	for y: float in [-3.4, -9.5]:
		k.torus("copper", MeshKit.at(Vector3(0, y, 0)), 3.75, 0.34, 48, 10)
		for z: float in [-1.0, 1.0]:
			k.tube("iron", [Vector3(3.2, y, z * 2.2), Vector3(12.5, y - 0.6, z * 5.0)], 0.3, 8)
	for z: float in [-2.6, 2.6]:
		k.lathe("marble", MeshKit.at(Vector3(10.9, 0, z)), [Vector2(0.42, 0), Vector2(0.42, 0.3), Vector2(0.26, 0.45), Vector2(0.2, 3.1), Vector2(0.34, 3.3), Vector2(0.1, 3.4)], 20)
		_vessel_lamp(k, Vector3(10.9, 3.4, z), 0.36)
		k.solid("stone", MeshKit.at(Vector3(10.9, 1.5, z)), Vector3(0.6, 3.0, 0.6))


## Four houses with shops around the south side, no two alike, and the towers of the district behind them.
func _arcade() -> void:
	const R := 24.9
	const STEP := 25.8
	const S := CityFacades.Style
	var lots: Array = [
		[4, S.NOUVEAU, "ochre", ["TEE & TROST", "tea", "board_green", "copper"], ["WAAGENAMT", "bank", "board", "cloth_wine"]],
		[5, S.BRICK, "brick", ["HUTMACHEREI WEHR", "hats", "board", "board_blue", true], ["ANKUNFT", "parcels", "board_green", "sail_red"]],
		[4, S.PALACE, "bluegrey", ["UHREN, STEHEND", "clocks", "board", "sail_red"], ["BLUMEN", "flowers", "board_green", "cloth_wine", true]],
		[5, S.GABLE, "rose", ["FEINE GEFÄSSE", "vessels", "board_blue", "copper", true], ["SCHLAFWAREN", "sleep", "board", "velvet"]]]
	for i in 4:
		var deg := (i - 1.5) * STEP
		var out := Transform3D(Basis(Vector3.UP, deg_to_rad(deg + 180.0)), PLAZA + _polar(deg, R, 0.0))  # +Z points at the plaza.
		var lot: Array = lots[i]
		kit.chunk = "lot%d" % i
		c.town_house(out, 11.3, 9.0, lot[0], lot[1], lot[2])
		kit.solid("stone", out * MeshKit.at(Vector3(0, 4, -4.4)), Vector3(11.6, 8, 9.2))
		kit.box("mosaic", out * MeshKit.at(Vector3(0, 0.03, 1.1)), Vector3(11.2, 0.06, 2.6))
		kit.chunk = "lot%d_shops" % i
		for s: float in [-1.0, 1.0]:
			var shop: Array = lot[3 if s < 0.0 else 4]
			_shop(out * MeshKit.at(Vector3(s * 2.8, 0, 0.1)), 5.35, shop[0], shop[1], shop[2], shop[3], shop.size() > 4)
			_trade_sign(out * MeshKit.at(Vector3(s * 5.3, 4.95, 0.2)), shop[1], (shop[0] as String).split(" ")[0].trim_suffix(","), shop[2])
		kit.chunk = "roofs"
	_roof_sign(Transform3D(Basis(Vector3.UP, deg_to_rad(167.1)), PLAZA + _polar(-12.9, R + 0.6, 24.0)), "AURELIA", 9.0, 1.7)
	for i in 5:
		var deg := (i - 2) * 26.0
		c.house(Transform3D(Basis(Vector3.UP, deg_to_rad(deg + 180.0)), PLAZA + _polar(deg, 39.5, 0.0)), 9.0, 10.0, 5 + (i * 5) % 3)
	c.tower(PLAZA + _polar(-14.0, 52.0, -1.0), 6.0, 58.0, 3, 10, 6.0)
	c.tower(PLAZA + _polar(33.0, 49.0, -1.0), 4.5, 42.0, 2, 8, 6.0)


## Beds, flags, kiosks and lights of the arrival plaza.
func _dress_plaza() -> void:
	var gold := Color(1.0, 0.86, 0.55)
	var red := Color(0.4, 0.03, 0.02)
	var mixes := [["petals", "petals_white"], ["petals_yellow", "petals"], ["petals_pink", "petals_white"], ["violet", "petals_yellow"]]
	var index := 0
	for deg: float in [20.0, 55.0, 125.0, 160.0, 200.0, 235.0, 305.0, 340.0]:
		_flower_bed(PLAZA + _polar(deg, 10.4, 0.0), 4.2, mixes[index % 4], deg)
		index += 1
	# Flowers all around the basin of the monument.
	kit.chunk = "basin"
	kit.lathe("trim", MeshKit.at(PLAZA), [Vector2(5.7, 0), Vector2(5.7, 0.34), Vector2(5.5, 0.36), Vector2(5.45, 0.2)], 48)
	kit.lathe("soil", MeshKit.at(PLAZA + Vector3.UP * 0.26), [Vector2(5.5, 0), Vector2(4.5, 0)], 48)
	for i in 16:
		kit.solid("stone", Transform3D(Basis(Vector3.UP, TAU * i / 16.0), PLAZA + _polar(i * 22.5, 5.1, 0.4)), Vector3(2.3, 0.8, 1.2))
	for i in 8:
		c.urn(PLAZA + _polar(i * 45.0, 4.45, 0.55), 0.6)
	kit.chunk = "fine_basin"
	for i in 32:
		c.blooms(PLAZA + _polar(i * 11.25, 5.05, 0.28), Vector2(0.9, 0.9), 44, Basis(Vector3.UP, deg_to_rad(i * 11.25)), 0.26, mixes[i % 4])
	kit.chunk = "plaza_kiosks"
	_sweet_stall(MeshKit.at(PLAZA + _polar(120.0, 20.6, 0.0), Vector3(0, 300, 0)))
	_newsstand(MeshKit.at(PLAZA + _polar(284.0, 20.0, 0.0), Vector3(0, 285, 0)))
	_street_clock(PLAZA + _polar(66.0, 17.6, 0.0))
	_advert_column(PLAZA + _polar(112.0, 13.0, 0.0), [[270.0, "LEICHT IST RECHT", "Wiegen Sie sich täglich.", "cream_flat", red, "scale"], [0.0, "GESICHTER NACH MASS", "Abendallee, linke Seite", "board_blue", gold, "face"],
			[180.0, "GIB ES AB", "Annahme rund um die Uhr", "sail_red", gold, "vessel"]])
	_clutter(MeshKit.at(PLAZA + _polar(258.0, 23.4, 0.0), Vector3(0, 78, 0)), "luggage")
	_clutter(MeshKit.at(PLAZA + _polar(281.0, 23.6, 0.0), Vector3(0, 101, 0)), "crates")
	kit.chunk = "plaza_balloons"
	for it: Vector3 in [_polar(116.5, 19.6, 1.9), _polar(102.0, 22.6, 1.7), _polar(281.0, 18.6, 2.1), _polar(62.0, 20.0, 1.2)]:
		_balloons(PLAZA + it, 12)
	# Flags between the houses and on the gate, masks above them.
	kit.chunk = "plaza_flags"
	for deg: float in [-25.8, 0.0, 25.8]:
		_banner(Transform3D(Basis(Vector3.UP, deg_to_rad(deg + 180.0)), PLAZA + _polar(deg, 24.7, 13.2)), 1.7, 6.4, "cloth_wine" if deg else "board_green")
	for z: float in [-5.2, 5.2]:
		_banner(MeshKit.at(Vector3(61.8, 7.9, z), Vector3(0, -90, 0)), 1.5, 5.2)
		_face(kit, MeshKit.at(Vector3(61.85, 9.8, z), Vector3(0, -90, 0)), 5.6, 0.0, 18)
		_ivy(MeshKit.at(Vector3(61.87, 0.9, z * 1.36), Vector3(0, -90, 0)), Vector2(0.9, 7.0), int(z))
	for deg: float in [102.0, 78.0]:
		c.urn(PLAZA + _polar(deg, 22.6, 0.0), 1.4)
		c.blooms(PLAZA + _polar(deg, 22.6, 1.4), Vector2(1.0, 1.0), 110, Basis.IDENTITY, 0.4)
		kit.solid("stone", MeshKit.at(PLAZA + _polar(deg, 22.6, 0.7)), Vector3(0.9, 1.4, 0.9))
	kit.chunk = "plaza_lights"
	for link: Vector2 in [Vector2(-38.0, 330.0), Vector2(-13.0, 330.0), Vector2(13.0, 30.0), Vector2(38.0, 30.0), Vector2(44.0, 75.0)]:
		_lights(PLAZA + _polar(link.x, 24.4, 8.4), PLAZA + _polar(link.y, 14.8, 4.3), 0.7)
	_bunting(PLAZA + _polar(-30.0, 24.4, 9.4), PLAZA + _polar(30.0, 24.4, 9.4))
	for deg: float in [30.0, 75.0, 120.0, 155.0, 205.0, 240.0, 285.0, 330.0]:
		for s: float in [-1.0, 1.0]:
			var p := PLAZA + _polar(deg, 14.8, 3.15)
			kit.tube("copper", [p + Vector3(0, 0.1, 0), p + Vector3(s * 0.35, 0.28, 0), p + Vector3(s * 0.7, 0.15, 0)], 0.025, 5)
			_hanging_basket(p + Vector3(s * 0.7, 0.15, 0), 0.25)



## Gate with the weighbridge, and the avenue behind it.
func _gate(c: CityKit) -> void:
	var k := c.k
	k.chunk = "gate"
	const X0 := 63.6
	for z: float in [-1.0, 1.0]:
		k.block("marble", MeshKit.at(Vector3(X0, 5.5, z * 5.2)), Vector3(3.4, 11, 4.2), "stone", 0.06)
		k.block("stone", MeshKit.at(Vector3(X0, 0.5, z * 5.2)), Vector3(3.9, 1.0, 4.7), "stone", 0.05)
		k.solid("stone", MeshKit.at(Vector3(62.4, 1.5, z * 5.6)), Vector3(3.0, 3.0, 5.0))
		k.box("marble", MeshKit.at(Vector3(X0, 8.6, z * 5.2)), Vector3(4.0, 0.4, 4.8), 0.05)
		for s: float in [-1.4, 1.4]:
			k.lathe("marble", MeshKit.at(Vector3(X0 - 2.0, 1.0, z * 5.2 + s)), [Vector2(0.4, 0), Vector2(0.4, 0.3), Vector2(0.28, 0.5), Vector2(0.23, 6.6), Vector2(0.4, 7.0), Vector2(0.44, 7.4)], 18)
		c.bell(Vector3(X0, 11.0, z * 5.2), 2.0, 7.5)
	for i in 14:  # Arch.
		var a := PI * (i + 0.5) / 14.0
		k.box("marble", MeshKit.at(Vector3(X0, 6.6 + sin(a) * 3.35, cos(a) * 3.35), Vector3(rad_to_deg(-a), 0, 0)), Vector3(3.2, 0.9, 0.84))
	k.box("marble", MeshKit.at(Vector3(X0, 11.1, 0)), Vector3(3.3, 1.8, 7.0))
	k.box("marble", MeshKit.at(Vector3(X0, 12.1, 0)), Vector3(4.0, 0.35, 15.2), 0.05)
	c.bell(Vector3(X0, 12.2, 0), 3.0, 12.0)
	_sign("WILLKOMMEN\nSIE SIND LEICHTER, ALS SIE DENKEN", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(X0 - 1.68, 11.1, 0)), 0.27, Color(0.2, 0.12, 0.05), k.root)
	# Grille: sinks into the ground once the visitor has been weighed.
	var grille := _add(AnimatableBody3D.new(), "Grille", Transform3D.IDENTITY, k.root) as AnimatableBody3D
	_shape(grille, Vector3(0.2, 8, 6.6), Vector3(X0 + 0.4, 4, 0))
	var bars := kit.part(grille)
	for i in 17:
		var z := (i - 8) * 0.38
		bars.cylinder("gold", MeshKit.at(Vector3(X0 + 0.4, 3.3, z)), 0.035, 6.6, 8)
		bars.sphere("gold", Vector3(X0 + 0.4, 6.7 + 1.6 * cos(z * 0.5), z), 0.07, 8)
		bars.cylinder("gold", MeshKit.at(Vector3(X0 + 0.4, 6.6 + 0.8 * cos(z * 0.5), z)), 0.03, 1.6 * cos(z * 0.5), 6)
	for y: float in [0.3, 2.2, 6.4]:
		bars.box("gold", MeshKit.at(Vector3(X0 + 0.4, y, 0)), Vector3(0.09, 0.12, 6.5), 0.02)
	bars.torus("gold", MeshKit.at(Vector3(X0 + 0.4, 4.3, 0), Vector3(0, 0, 90)), 1.2, 0.07, 40, 8)
	bars.flush()
	ascent.grille = grille
	# Weighbridge in front of it: a round iron plate with a column scale.
	k.solid("metal", MeshKit.at(Vector3(59.6, 0.02, 0)), Vector3(3.0, 0.1, 3.0))
	k.cylinder("iron", MeshKit.at(Vector3(59.6, 0.04, 0)), 1.7, 0.08, 40, 0.02)
	k.torus("gold", MeshKit.at(Vector3(59.6, 0.08, 0)), 1.6, 0.03, 48, 6)
	k.lathe("copper", MeshKit.at(Vector3(59.8, 0, 2.3)), [Vector2(0.4, 0), Vector2(0.34, 0.2), Vector2(0.14, 0.4), Vector2(0.12, 1.7), Vector2(0.2, 1.8)], 20)
	var dial := MeshKit.at(Vector3(59.62, 2.2, 2.26), Vector3(0, 0, 90))
	k.cylinder("dial", dial, 0.42, 0.1, 32)
	k.torus("gold", dial, 0.44, 0.05, 32, 8)
	var needle := _add(Node3D.new(), "ScaleNeedle", dial * MeshKit.at(Vector3(0, 0.06, 0)), k.root)
	var n := kit.part(needle)
	n.box("black", MeshKit.at(Vector3(0, 0, -0.15)), Vector3(0.018, 0.01, 0.34))
	n.flush()
	ascent.scale_needle = needle
	k.solid("metal", MeshKit.at(Vector3(59.8, 1.2, 2.3)), Vector3(0.5, 2.4, 0.5))
	_sign("ZU SCHWER", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(59.55, 2.42, 2.26)), 0.07, Color(0.45, 0.03, 0.02), k.root)
	ascent.gate_zone = _zone("GateZone", Vector3(59.4, 1.5, 0), Vector3(6.0, 3.0, 7.0), &"ReverbHall", 0.1)
	ascent.gate_zone.reparent(k.root, false)
	ascent.exit_zone = _zone("ExitZone", Vector3(X0 + 3.6, 1.5, 0), Vector3(1.6, 3.0, 7.0), &"ReverbHall", 0.1)
	ascent.exit_zone.reparent(k.root, false)
	# Avenue on its own keel, a lighter stand-in for the real one in world/city.scn.
	k.chunk = "avenue"
	c.island(Vector3(110, -0.05, 0), 45.0, 60.0, 5)
	k.block("paving", MeshKit.at(Vector3(66.5, -0.3, 0)), Vector3(9, 0.6, 9), "stone")
	for i in 5:
		for z: float in [-1.0, 1.0]:
			if i == 2 and z < 0.0:
				continue  # The square with the bridge to the gardens.
			var look: Array = [[0, "brick", 4], [1, "ashlar", 5], [], [3, "sage", 5], [2, "ochre", 4]][i] if z < 0.0 else [[2, "rose", 4], [0, "brick", 5], [3, "cream", 4], [1, "bluegrey", 4], [0, "rose", 5]][i]
			c.town_house(Transform3D(Basis(Vector3.UP, 0.0 if z < 0.0 else PI), Vector3(76 + i * 15.5, 0, z * 9.0)), 13.6, 10.0, look[2], look[0], look[1])

	c.tower(Vector3(150, 0, 17), 5.0, 60.0, 3, 10)
	c.tower(Vector3(150, 0, -17), 5.0, 60.0, 3, 10)
	for i in 6:
		for z: float in [-5.0, 5.0]:
			k.cylinder("copper", MeshKit.at(Vector3(74 + i * 13.0, 1.8, z)), 0.1, 3.6, 10)
			_vessel_lamp(k, Vector3(74 + i * 13.0, 3.6, z), 0.32, false)


func _furniture(c: CityKit) -> void:
	var k := c.k
	k.chunk = "furniture"
	# Founders' monument: the figure has no face any more.
	k.lathe("marble", MeshKit.at(PLAZA), [Vector2(4.6, 0), Vector2(4.6, 0.55), Vector2(4.35, 0.6), Vector2(4.28, 0.02)], 64)
	k.lathe("basin", MeshKit.at(PLAZA + Vector3.UP * 0.04), [Vector2(4.3, 0), Vector2(0, 0)], 64)
	const SURFACE := 0.5
	var f := _fountain_node("Fountain", PLAZA, k.root, 4.4, 6.9)
	var reach := _jets(f, "plaza", 8, 22.5, Vector2(1.46, 1.1), Vector2(2.78, 2.86), SURFACE, 1.0)
	f.surfaces.append(_water(f, "water_plaza", Vector3.UP * SURFACE, 4.3, {jets = 8.0, jet_reach = reach, column = 1.7}))
	for i in 8:  # Bronze nozzles.
		var out := Basis(Vector3.UP, deg_to_rad(i * 45.0 + 22.5))
		k.tube("gold", [PLAZA + out * Vector3(0, 0.99, 1.36), PLAZA + out * Vector3(0, 1.1, 1.46)], 0.035, 10)
	k.lathe("marble", MeshKit.at(PLAZA), [Vector2(1.7, 0.02), Vector2(1.7, 0.9), Vector2(1.4, 1.1), Vector2(1.2, 2.5), Vector2(1.5, 2.7), Vector2(1.5, 2.9), Vector2(0, 2.9)], 32)
	for i in 12:
		k.solid("stone", Transform3D(Basis(Vector3.UP, TAU * i / 12.0), PLAZA + _polar(i * 30.0, 4.3, 0.6)), Vector3(2.5, 1.2, 0.6))
	var statue := _add(Statue.new(), "Founder", MeshKit.at(PLAZA + Vector3.UP * 2.9, Vector3(0, 90, 0)), k.root) as Statue
	statue.model = load("res://assets/models/citizen_woman.glb")
	statue.material = mats["bronze"]
	statue.scale = Vector3.ONE * 1.9
	_vessel_lamp(k, PLAZA + Vector3(-0.88, 4.55, 0.0), 0.34)
	k.box("bronze", MeshKit.at(PLAZA + Vector3(-1.36, 1.75, 0), Vector3(0, 0, -8)), Vector3(0.06, 0.8, 1.5), 0.01)
	_sign("DEN STIFTERN DER STADT\nNamen auf eigenen Wunsch entfernt", Transform3D(Basis(Vector3.UP, -PI * 0.5), PLAZA + Vector3(-1.42, 1.75, 0)) * MeshKit.at(Vector3.ZERO, Vector3(-8, 0, 0)), 0.1, Color(0.95, 0.78, 0.48), k.root, 1.35)
	# Lanterns, trees, benches in rings.
	for deg: float in [30.0, 75.0, 120.0, 155.0, 205.0, 240.0, 285.0, 330.0]:
		var p := PLAZA + _polar(deg, 14.8, 0.0)
		k.lathe("copper", MeshKit.at(p), [Vector2(0.32, 0), Vector2(0.28, 0.35), Vector2(0.1, 0.6), Vector2(0.075, 3.4), Vector2(0.2, 3.55)], 16)
		_vessel_lamp(k, p + Vector3.UP * 3.5, 0.3)
		k.solid("metal", MeshKit.at(p + Vector3.UP * 1.5), Vector3(0.45, 3.0, 0.45))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for deg: float in [136.0, 180.0, 222.0, 52.0, 306.0]:
		var p := PLAZA + _polar(deg, 20.6, 0.0)
		k.lathe("marble", MeshKit.at(p), [Vector2(1.0, 0), Vector2(1.15, 0.65), Vector2(1.2, 0.75), Vector2(1.0, 0.75), Vector2(0.95, 0.6), Vector2(0, 0.6)], 24)
		k.lathe("soil", MeshKit.at(p), [Vector2(0.98, 0.64), Vector2(0.5, 0.69), Vector2(0, 0.72)], 24)
		k.tube("bark", [p + Vector3.UP * 0.6, p + Vector3(0.03, 1.2, -0.02), p + Vector3(-0.02, 1.8, 0.02), p + Vector3.UP * 2.3], 0.085, 9)
		k.lathe("bark", MeshKit.at(p), [Vector2(0.17, 0.62), Vector2(0.11, 0.76), Vector2(0.086, 1.0)], 9)
		c.foliage(p + Vector3.UP * 3.1, 1.25, 900)
		c.blooms(p + Vector3.UP * 0.68, Vector2(1.5, 1.5), 70, Basis.IDENTITY, 0.2, ["petals", "petals_white"])
		k.solid("stone", MeshKit.at(p + Vector3.UP * 1.2), Vector3(1.8, 2.4, 1.8))
	for deg: float in [158.0, 202.0, 248.0]:
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(deg + 180.0)), PLAZA + _polar(deg, 21.8, 0.0)) * MeshKit.at(Vector3.ZERO, Vector3(0, 180, 0))  # Looks out over the edge.
		for z in 3:
			k.box("walnut", xf * MeshKit.at(Vector3(0, 0.46, z * 0.16 - 0.16)), Vector3(1.9, 0.045, 0.13), 0.01)
			k.box("walnut", xf * MeshKit.at(Vector3(0, 0.62 + z * 0.16, -0.3 - z * 0.035), Vector3(-12, 0, 0)), Vector3(1.9, 0.12, 0.04), 0.01)
		for x: float in [-0.8, 0.8]:
			k.tube("copper", [xf * Vector3(x, 0, 0.18), xf * Vector3(x, 0.44, 0.14), xf * Vector3(x, 0.44, -0.24), xf * Vector3(x, 1.0, -0.38)], 0.03, 8)
			k.tube("copper", [xf * Vector3(x, 0, -0.34), xf * Vector3(x, 0.44, -0.24)], 0.03, 8)
		k.solid("wood", xf * MeshKit.at(Vector3(0, 0.45, -0.05)), Vector3(1.95, 0.9, 0.65))
	_abgabe(k)
	# Poster column.
	var column := PLAZA + _polar(318.0, 17.5, 0.0)
	_advert_column(column, [[230.0, "HEUTE ABEND", "wie jeden Abend", "sail_red", Color(1.0, 0.86, 0.55), "sun"], [310.0, "NIEMAND IST SCHWER", "Melden Sie, wer es doch ist.", "cream_flat", Color(0.4, 0.03, 0.02), "scale"],
			[60.0, "VERMISST?", "Dann haben Sie es gut gemacht.", "board_blue", Color(1.0, 0.86, 0.55), "face"]])
	# Pennants on tall masts at the edge.
	for deg: float in [112.0, 142.0, 172.0, 196.0, 228.0, 254.0]:
		var p := PLAZA + _polar(deg, PLAZA_R - 0.7, 0.9)
		k.cylinder("gold", MeshKit.at(p + Vector3.UP * 3.8), 0.06, 7.6, 8)
		k.sphere("gold", p + Vector3.UP * 7.7, 0.14, 10)
		for s: float in [-1.0, 1.0]:
			for i in 6:
				var a := Vector3(0.1 + i * 0.42, sin(i * 1.1) * 0.12, sin(i * 1.3) * 0.16)
				var b := Vector3(0.1 + (i + 1) * 0.42, sin((i + 1) * 1.1) * 0.12, sin((i + 1) * 1.3) * 0.16)
				var wa := 0.85 * (1.0 - i / 6.5)
				var wb := 0.85 * (1.0 - (i + 1) / 6.5)
				k.quad("cloth_wine", p + Vector3(0, 7.0, 0) + a, p + Vector3(0, 7.0, 0) + b, p + Vector3(0, 7.0 - wb, 0) + b, p + Vector3(0, 7.0 - wa, 0) + a, Vector3(0, 0, s))
	_plaza_paper(PLAZA + _polar(202.0, 21.9, 0.49), 30.0, "bench_note", k.root)
	_plaza_paper(PLAZA + _polar(309.0, 21.4, 1.09), 200.0, "welcome", k.root)


## The counter where arrivals hand in what they no longer need. The pile behind it is unclaimed.
func _abgabe(k: MeshKit) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(313.0 + 180.0)), PLAZA + _polar(313.0, 22.0, 0.0))
	k.block("walnut", xf * MeshKit.at(Vector3(0, 0.52, 0)), Vector3(3.2, 1.04, 0.6), "wood", 0.03)
	k.box("marble", xf * MeshKit.at(Vector3(0, 1.06, 0)), Vector3(3.4, 0.06, 0.75), 0.02)
	k.box("gold", xf * MeshKit.at(Vector3(0, 0.55, 0.31)), Vector3(2.2, 0.5, 0.03), 0.01)
	_sign("ABGABE\nErinnerungen, Reue, Namen", xf * MeshKit.at(Vector3(0, 0.55, 0.33)), 0.13, Color(0.12, 0.06, 0.03), k.root)
	for x: float in [-1.55, 1.55]:
		k.tube("gold", [xf * Vector3(x, 1.08, 0), xf * Vector3(x, 2.5, 0)], 0.035, 8)
	k.box("cloth_red", xf * MeshKit.at(Vector3(0, 2.55, 0.1), Vector3(14, 0, 0)), Vector3(3.6, 0.05, 1.7))
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 34:
		var layer := i / 14
		var p := Vector3(2.6 + rng.randf_range(-0.7, 1.5), 0.16 + layer * 0.3, rng.randf_range(-0.9, 0.7))
		var size := Vector3(rng.randf_range(0.45, 0.8), rng.randf_range(0.18, 0.3), rng.randf_range(0.3, 0.5))
		var at := xf * MeshKit.at(p, Vector3(rng.randf_range(-5, 5), rng.randf_range(0, 180), rng.randf_range(-5, 5)))
		k.box(["leather", "walnut", "cloth_red", "book_b", "book_c"][rng.randi() % 5], at, size, 0.03)
		for s: float in [-0.28, 0.28]:
			k.box("gold", at * MeshKit.at(Vector3(size.x * s, 0, 0)), Vector3(0.03, size.y * 1.03, size.z * 1.03))
		k.box("paper", at * MeshKit.at(Vector3(size.x * 0.2, size.y * 0.5 + 0.004, 0), Vector3(0, 20, 0)), Vector3(0.1, 0.004, 0.06))
	k.solid("wood", xf * MeshKit.at(Vector3(3.0, 0.5, 0)), Vector3(2.4, 1.0, 1.9))
	# One child's shoe on the counter.
	k.box("leather", xf * MeshKit.at(Vector3(0.9, 1.12, 0.08), Vector3(0, 30, 0)), Vector3(0.06, 0.05, 0.14), 0.02)


# --- residents ----------------------------------------------------------------------------------

func _people() -> void:
	var folk := _add(Node3D.new(), "Residents", Transform3D.IDENTITY, ascent.city)
	var woman := "citizen_woman"
	var man := "citizen_man"
	var make := func(node_name: String, model: String, p: Vector3, yaw: float, tint: Color, speaker: String, lines: PackedStringArray) -> Citizen:
		return _citizen(folk, node_name, model, p, yaw, tint, speaker, lines)
	make.call("Greeter", woman, Vector3(13.4, 0, -1.9), 70.0, Color(1.0, 0.86, 0.62), "EMPFANGSDAME", PackedStringArray([
			"Willkommen in Aurelia! Sie haben ja Schwielen an den Händen. Das geben wir nachher ab.",
			"Zur Waage geradeaus, bitte. Nur eine Formalität. Bei der Sieben besonders.",
			"Elian? Nein, das steht hier nicht. Hier steht nur eine Sieben."]))
	make.call("HatMan", man, PLAZA + _polar(196.0, 23.0, 0.0), 16.0, Color(0.62, 0.72, 0.82), "HERR AM GELÄNDER", PackedStringArray([
			"Ein herrlicher Abend. Es ist immer Abend, wissen Sie.",
			"Ich warte hier auf meine Frau. Seit... nun. Sie kommt sicher gleich.",
			"Blond, glaube ich. Oder groß. Man soll sich ja nicht festhalten."]))
	make.call("CafeA", "citizen_lady", PLAZA + _polar(340.0, 19.0, 0.0), 120.0, Color(0.78, 0.9, 0.82), "DAME MIT FEDERHUT", PackedStringArray([
			"Wir hatten einmal zwei Kinder. Oder eines? Es war jedenfalls sehr leicht danach.",
			"Bitte nicht so ernst schauen. Das zieht die ganze Terrasse nach unten."]))
	make.call("CafeB", man, PLAZA + _polar(337.0, 17.7, 0.0), -65.0, Color(0.92, 0.8, 0.62), "HERR MIT ZYLINDER", PackedStringArray([
			"Haben Sie das eben auch gespürt? Als wäre der Platz... nein. Ich habe nichts gespürt.",
			"Die Waage steht genau in der Mitte. Wer etwas anderes sieht, sollte sich wiegen lassen."]))
	make.call("Clerk", man, PLAZA + _polar(313.0, 23.2, 0.0), 133.0, Color(0.75, 0.3, 0.28), "BEAMTER DER ABGABE", PackedStringArray([
			"Name? ... Ach, Sie sind das. Ihr Fach ist seit neunzehn Jahren reserviert.",
			"Abgeholt wird nichts. Das ist ja der Sinn der Sache."]))
	var light := make.call("Lightest", woman, PLAZA + _polar(238.0, 18.6, 0.0), -58.0, Color(0.95, 0.95, 1.0), "SEHR LEICHTE DAME", PackedStringArray([
			"Ich habe letzte Woche alles abgegeben. Alles. Fühlen Sie mal, wie der Wind geht.",
			"Würden Sie die Schnur etwas fester ziehen? Danke. Fräulein Lyra hat heute wieder so schön gesungen."])) as Citizen
	light.hover = 0.34
	(make.call("Widow", "citizen_lady", PLAZA + _polar(158.0, 24.0, 0.0), -22.0, Color(0.42, 0.42, 0.5), "FRAU IN GRAU", PackedStringArray([
			"Schauen Sie nicht so lange nach unten. Von dort kommt es zurück.",
			"Sechs sind vor Ihnen hier angekommen. So jung wie Sie. Ich habe jedem gewunken."])) as Citizen)
	var stroll := make.call("StrollerA", man, PLAZA + _polar(60.0, 12.0, 0.0), 0.0, Color(0.55, 0.62, 0.5), "SPAZIERGÄNGER", PackedStringArray([
			"Dreimal um den Brunnen, dann vergisst man, warum man losging."])) as Citizen
	stroll.route = [PLAZA + _polar(60.0, 12.0, 0.0), PLAZA + _polar(120.0, 12.0, 0.0), PLAZA + _polar(180.0, 12.0, 0.0), PLAZA + _polar(240.0, 12.0, 0.0), PLAZA + _polar(300.0, 12.0, 0.0), PLAZA + _polar(0.0, 12.0, 0.0)] as Array[Vector3]
	var stroll_b := make.call("StrollerB", woman, PLAZA + _polar(20.0, 18.5, 0.0), 0.0, Color(0.95, 0.68, 0.62), "SPAZIERGÄNGERIN", PackedStringArray([
			"Man sagt, Lady Ysolde steht nie auf. Man sagt auch, dass man dann besser liegt."])) as Citizen
	stroll_b.route = [PLAZA + _polar(20.0, 18.5, 0.0), PLAZA + _polar(-22.0, 18.5, 0.0), PLAZA + _polar(-2.0, 18.0, 0.0), PLAZA + _polar(40.0, 18.0, 0.0)] as Array[Vector3]
	for b: Array in [[158.0, Color(0.7, 0.82, 0.9), Color(0.6, 0.5, 0.42), "Man sieht von hier so schön, wie wenig man sieht.", "Sie sagt, wir seien verheiratet. Ich habe höflich genickt."],
			[248.0, Color(0.96, 0.8, 0.7), Color(0.46, 0.56, 0.5), "Bitte nicht aufstehen. Wenn einer aufsteht, kippelt die Bank.", "Ist das die Sieben? Er sieht aus, als hätte er schon einmal selbst eine Tür geöffnet."]]:
		var bench := Transform3D(Basis(Vector3.UP, deg_to_rad(float(b[0]) + 180.0)), PLAZA + _polar(b[0], 21.8, 0.0)) * MeshKit.at(Vector3.ZERO, Vector3(0, 180, 0))
		_couple(folk, "Bench%d" % int(b[0]), bench, [b[1], b[2]], [b[3]], [b[4]])
	# People behind the grille, for life on the avenue.
	for i in 5:
		var walker := make.call("Walker%d" % i, ["citizen_man", "citizen_lady", "citizen_worker", "citizen_woman"][i % 4], Vector3(72 + i * 9.0, 0, -3.0 + (i * 1.7)), 0.0, Color.from_hsv(0.05 + i * 0.13, 0.25, 0.85), "", PackedStringArray()) as Citizen
		walker.route = [Vector3(72 + i * 9.0, 0, -3.0 + i * 1.7), Vector3(100 + i * 7.0, 0, -2.0 + i * 1.4)] as Array[Vector3]
	# The string that keeps the lightest lady here, tied to a stone.
	var anchor := PLAZA + _polar(238.0, 18.6, 0.0)
	var string := kit.part(folk)
	string.tube("gold", [anchor + Vector3(0, 0.42, 0), anchor + Vector3(0.35, 0.2, 0.2), anchor + Vector3(0.5, 0.12, 0.3)], 0.008, 6)
	string.box("stone", MeshKit.at(anchor + Vector3(0.52, 0.07, 0.32), Vector3(0, 20, 0)), Vector3(0.24, 0.14, 0.2), 0.03)
	string.flush()


