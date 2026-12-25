extends SkylineBuilder
## Bakes world/skyline.scn: every distant part of Vesperine. Levels place this scene, so it exists only once.
## Origin = the rocket dock of the arrival district.
## Run: godot --headless --path . res://tools/build_skyline.tscn

const OUT := "res://world/skyline.scn"

var backdrop: Array[Vector3] = []


func _ready() -> void:
	_all_materials()
	level = Node3D.new()
	level.name = "Skyline"
	kit = MeshKit.new(level, mats)
	kit.distant = true
	city_root = level
	_city()
	_scale()
	_ships()
	_backdrop()
	_cloud_banks()
	_finish(OUT)


func _city() -> void:
	const CROWN := Vector3(330, 34, -430)
	# Crown: the tower everybody sets their watch by, on the largest keel.
	var c := _quarter_node("Crown", CROWN, 11)
	c.island(Vector3.ZERO, 165.0, 190.0, 9)
	c.quarter(Vector3.ZERO, 160.0, 46.0, 9, PackedFloat32Array([228.0, 318.0, 90.0, 0.0, 180.0]))
	c.tower(Vector3.ZERO, 30.0, 250.0, 5, 16, 9.0)
	for i in 6:
		var p := _polar(i * 60.0 + 15.0, 41.0, 0.0)
		c.tower(p, 8.0, 74.0 + 26.0 * (i % 2), 3, 10)
		c.k.tube("copper", [p + Vector3.UP * 46.0, p * 0.75 + Vector3.UP * 60.0, p * 0.52 + Vector3.UP * 66.0], 1.3, 8)
	for deg: float in [20.0, 62.0, 116.0, 204.0, 262.0, 290.0, 340.0]:
		c.terrace(Vector3.ZERO, 165.0, deg, 20.0 + fmod(deg, 9.0), 12.0 + fmod(deg, 17.0))
	for hoop: Vector3 in [Vector3(118, 50, 8), Vector3(168, 41, -10), Vector3(214, 31, 12)]:  # Great hoops around the shaft.
		var ring := MeshKit.at(Vector3(0, hoop.x, 0), Vector3(hoop.z, 0, hoop.z * 0.6))
		c.k.torus("gold", ring, hoop.y, 1.5, 72, 8)
		for i in 8:
			var a := TAU * i / 8.0
			c.k.tube("gold", [ring * Vector3(sin(a) * hoop.y, 0, cos(a) * hoop.y), Vector3(sin(a) * 18.0, hoop.x + 14.0, cos(a) * 18.0)], 0.4, 5)
			c.k.sphere("vessel", ring * Vector3(sin(a) * hoop.y, -2.4, cos(a) * hoop.y), 2.2, 12)
	c.k.flush()

	for district: Array in [  # name, centre, radius, clear, tallest, seed, tower radius, tower height
			["Lamps", Vector3(120, -26, -640), 88.0, 20.0, 6, 21, 12.0, 95.0],
			["Terraces", Vector3(640, 70, -250), 110.0, 26.0, 7, 22, 15.0, 130.0],
			["Orchard", Vector3(600, -20, -790), 120.0, 30.0, 7, 23, 16.0, 150.0],
			["Harbour", Vector3(-90, 60, -960), 92.0, 20.0, 6, 24, 12.0, 105.0],
			["Glass", Vector3(270, 120, -1080), 74.0, 16.0, 8, 25, 13.0, 160.0],
			["Far", Vector3(960, 50, -620), 130.0, 34.0, 8, 26, 18.0, 190.0],
			["Beyond", Vector3(-520, -10, -1250), 100.0, 24.0, 6, 27, 13.0, 120.0]]:
		var q := _quarter_node(district[0], district[1], district[5])
		q.island(Vector3.ZERO, district[2], district[2] * 1.15)
		q.quarter(Vector3.ZERO, district[2] - 4.0, district[3], district[4], PackedFloat32Array([0.0, 120.0, 240.0]))
		q.tower(Vector3.ZERO, district[6], district[7], 4, 12, 7.5)
		for i in 4:  # Lower terraces between the bridges.
			q.terrace(Vector3.ZERO, district[2], 28.0 + i * 93.0 + (int(district[5]) % 5) * 11.0, 15.0 + (i * 7) % 9, 9.0 + (i * 5) % 14)
		for i in 3:
			q.tower(_polar(60.0 + i * 120.0, district[2] * 0.62, 0.0), district[6] * 0.45, district[7] * 0.5, 2, 8, 6.0)
		q.k.flush()

	var span := _quarter_node("Bridges", Vector3.ZERO, 31)
	span.bridge(CROWN + Vector3(-140, 0, -85), Vector3(186, -26, -582), 11.0, 3, 5.0)
	span.bridge(CROWN + Vector3(160, 0, 44), Vector3(538, 70, -286), 11.0, 3, 5.0)
	span.bridge(CROWN + Vector3(108, 0, -125), Vector3(538, -20, -690), 12.0, 5, 8.0)
	span.bridge(Vector3(76, -26, -716), Vector3(-34, 60, -888), 10.0, 4, 7.0)
	span.bridge(Vector3(196, -22, -686), Vector3(250, 120, -1012), 9.0, 6, 12.0)
	span.bridge(Vector3(720, -16, -776), Vector3(842, 50, -680), 11.0, 3, 6.0)
	span.k.flush()


## The rest of Vesperine: districts beyond everything that can be reached, three kinds placed many times.
func _backdrop() -> void:
	var masters: Array[Node3D] = []
	for kind in 3:
		var q := _quarter_node("Beyond%d" % kind, Vector3.ZERO, 60 + kind)
		var r: float = [120.0, 90.0, 136.0][kind]
		q.island(Vector3.ZERO, r, r * [1.0, 1.5, 0.8][kind], 6)
		q.quarter(Vector3.ZERO, r - 3.0, 26.0, [7, 10, 6][kind])
		q.tower(Vector3.ZERO, [15.0, 14.0, 20.0][kind], [150.0, 210.0, 70.0][kind], 4, 12)
		for i in 5:
			q.tower(_polar(i * 72.0 + 20.0, r * 0.55, 0.0), 6.5, 70.0 + 22.0 * ((i * 3 + kind) % 4), 3, 8)
			q.terrace(Vector3.ZERO, r, i * 72.0 + 40.0 * kind, 18.0 + 3.0 * (i % 3), 10.0 + 6.0 * (i % 4))
		q.k.flush()
		masters.append((q.k as MeshKit).root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1931
	const HEART := Vector3(330, 0, -430)
	var placed: Array[Vector3] = []
	var number := 0
	while placed.size() < 34:
		var far := placed.size() >= 16
		var p := HEART + _polar(rng.randf() * 360.0, rng.randf_range(2500.0, 4600.0) if far else rng.randf_range(1050.0, 2300.0), rng.randf_range(-260.0, 420.0))
		var free := p.length() > 900.0
		for q in placed:
			free = free and Vector2(p.x - q.x, p.z - q.z).length() > (420.0 if far else 340.0)
		if not free:
			continue
		placed.append(p)
		var master := masters[number % 3]
		var node: Node3D = master if number < 3 else master.duplicate()
		if number >= 3:
			city_root.add_child(node)
			node.name = "Distant%d" % number
		node.transform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.7)), p)
		for part: Node in node.get_children():
			(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(part as GeometryInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		number += 1
	backdrop = placed


## The Great Scale: two inhabited pans on a beam that was level for forty years.
func _scale() -> void:
	const FOOT := Vector3(-330, -20, -440)
	var base := _quarter_node("ScaleFoot", FOOT, 41)
	base.island(Vector3.ZERO, 42.0, 70.0, 5)
	base.quarter(Vector3.ZERO, 40.0, 14.0, 4)
	base.k.lathe("marble", Transform3D.IDENTITY, [Vector2(15, 0), Vector2(13, 4), Vector2(9.5, 9), Vector2(7.5, 60), Vector2(6.0, 128), Vector2(8.5, 131), Vector2(8.5, 135), Vector2(5, 137), Vector2(4, 150)], 24)
	for i in 8:
		var a := TAU * i / 8.0
		base.k.tube("gold", [Vector3(sin(a) * 9.6, 9, cos(a) * 9.6), Vector3(sin(a) * 7.6, 60, cos(a) * 7.6), Vector3(sin(a) * 6.1, 128, cos(a) * 6.1)], 0.5, 6)
	base.bell(Vector3(0, 150, 0), 6.0, 26.0)
	base.k.flush()
	var beam := _drifter("ScaleBeam", Drifter.Mode.TILT, 46.0, 0.1)
	beam.position = FOOT + Vector3(0, 143, 0)
	beam.rotation.y = deg_to_rad(28.0)
	var b := CityKit.new(kit.part(beam), 42)
	for s: float in [-1.0, 1.0]:
		var top := PackedVector3Array()
		var low := PackedVector3Array()
		for i in 13:
			var u := i / 12.0
			top.append(Vector3(s * u * 128.0, 9.0 * cos(u * PI * 0.5), 0))
			low.append(Vector3(s * u * 128.0, -7.0 * cos(u * PI * 0.5), 0))
		for z: float in [-3.5, 3.5]:
			var shift := Vector3(0, 0, z)
			b.k.tube("copper", PackedVector3Array(Array(top).map(func(p: Vector3) -> Vector3: return p + shift * (1.0 - absf(p.x) / 150.0))), 1.1, 8)
			b.k.tube("copper", PackedVector3Array(Array(low).map(func(p: Vector3) -> Vector3: return p + shift * (1.0 - absf(p.x) / 150.0))), 1.0, 8)
		for i in 12:
			b.k.tube("gold", [top[i], low[i + 1]], 0.45, 5)
			b.k.tube("gold", [low[i], top[i + 1]], 0.45, 5)
		b.k.sphere("gold", Vector3(s * 128.0, 0, 0), 4.0, 16)
	b.k.torus("gold", MeshKit.at(Vector3.ZERO, Vector3(90, 0, 0)), 11.0, 1.4, 40, 8)
	b.k.cylinder("gold", MeshKit.at(Vector3.ZERO, Vector3(90, 0, 0)), 4.0, 14.0, 24, 0.6)
	b.k.flush()
	for i in 2:
		var pan := _add(Node3D.new(), "Pan%d" % i, MeshKit.at(Vector3(-128.0 if i == 0 else 128.0, 0, 0)), beam)
		beam.level_children.append(pan)
		var p := CityKit.new(kit.part(pan), 43 + i)
		const DROP := 92.0
		const R := 34.0
		for j in 6:
			var a := TAU * j / 6.0
			p.k.tube("gold", [Vector3.DOWN * 3.0, Vector3(sin(a) * R, -DROP, cos(a) * R)], 0.5, 6)
		p.k.lathe("copper", MeshKit.at(Vector3.DOWN * DROP), [Vector2(1, -15), Vector2(14, -13), Vector2(26, -8), Vector2(R, -1), Vector2(R + 1.5, 0), Vector2(R, 1), Vector2(R - 1, 0)], 48)
		p.k.lathe("paving", MeshKit.at(Vector3.DOWN * DROP), [Vector2(R - 1, 0), Vector2(0, 0)], 48)
		p.quarter(Vector3.DOWN * DROP, R - 1.0, 4.0, 3)
		p.tower(Vector3.DOWN * DROP, 5.0, 26.0, 2, 8, 5.0)
		p.hanging_vessel(Vector3.DOWN * (DROP + 14.0), 4.0)
		p.k.flush()


func _ships() -> void:
	for ship: Array in [  # centre, radii, period, offset, length, cloth
			[Vector3(80, 46, -330), Vector2(230, 150), 260.0, 0.35, 74.0, "sailcloth"],
			[Vector3(330, 150, -430), Vector2(300, 250), 420.0, 0.62, 110.0, "sail_red"],
			[Vector3(330, 210, -430), Vector2(210, 260), 330.0, 0.05, 90.0, "sailcloth"],
			[Vector3(-120, 90, -640), Vector2(330, 240), 480.0, 0.2, 96.0, "sailcloth"],
			[Vector3(620, 130, -520), Vector2(280, 330), 400.0, 0.8, 84.0, "sail_red"],
			[Vector3(60, 30, -120), Vector2(120, 42), 210.0, 0.75, 46.0, "sail_red"]]:
		var d := _drifter("Airship", Drifter.Mode.ORBIT, ship[2], ship[3])
		d.center = ship[0]
		d.radii = ship[1]
		var a := CityKit.new(kit.part(d), 51)
		a.airship(ship[4], ship[5])
		a.k.flush()
	for tram: Array in [[Vector3(200, -10, -512), Vector3(188, -14, -570), 40.0, 0.3]]:
		var d := _drifter("CableCar", Drifter.Mode.SHUTTLE, tram[2], tram[3])
		d.center = tram[0]
		d.target = tram[1]
		var k := kit.part(d)
		k.box("cloth_red", MeshKit.at(Vector3.ZERO), Vector3(3.0, 3.2, 6.0), 0.4)
		k.box("window_lit", MeshKit.at(Vector3(0, 0.5, 0)), Vector3(3.06, 1.2, 5.0))
		k.box("gold", MeshKit.at(Vector3(0, 1.7, 0)), Vector3(3.2, 0.3, 6.2), 0.1)
		k.tube("iron", [Vector3(0, 1.8, 0), Vector3(0, 5.0, 0)], 0.12, 6)
		k.flush()


func _cloud_banks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	multi.mesh = quad
	var spots: Array[Transform3D] = []
	for p in backdrop:
		for i in 9:
			var size := rng.randf_range(110.0, 260.0)
			var a := rng.randf() * TAU
			spots.append(Transform3D(Basis.from_scale(Vector3(size * 1.7, size, 1.0)), p + Vector3(sin(a) * 170.0, rng.randf_range(-190.0, -70.0), cos(a) * 170.0)))
	for bank: Array in [[Vector3(330, -130, -430), 210.0, 60], [Vector3(120, -120, -640), 130.0, 30], [Vector3(640, -80, -250), 150.0, 30], [Vector3(600, -160, -790), 160.0, 34],
			[Vector3(-330, -110, -440), 120.0, 26], [Vector3(-90, -70, -960), 130.0, 26], [Vector3(-420, 40, -1500), 420.0, 40], [Vector3(80, -60, -1700), 500.0, 40], [Vector3(-120, -110, -200), 160.0, 22]]:
		for i in int(bank[2]):
			var a := rng.randf() * TAU
			var r: float = bank[1] * sqrt(rng.randf()) * 1.25
			var size := rng.randf_range(60.0, 150.0) * (2.0 if bank[1] > 300.0 else 1.0)
			spots.append(Transform3D(Basis.from_scale(Vector3(size * 1.5, size, 1.0)), bank[0] + Vector3(sin(a) * r, rng.randf_range(-26, 26), cos(a) * r)))
	var puffs := Scatter.new()
	puffs.placements = Scatter.pack(spots)
	puffs.multimesh = multi
	puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puffs.extra_cull_margin = 200.0
	var pm := ShaderMaterial.new()
	pm.shader = load("res://assets/shaders/cloud_puff.gdshader")
	pm.set_shader_parameter("noise", cloud_texture)
	pm.set_shader_parameter("sun_direction", SUN)
	puffs.material_override = pm
	_add(puffs, "CloudBanks", Transform3D.IDENTITY, city_root)



