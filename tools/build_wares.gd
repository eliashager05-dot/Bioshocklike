extends Node
## Models the goods of the shops of Vesperine and saves each as one mesh in assets/models/wares.
## The shops place them with MultiMeshes; see CityShops.
## Run: godot --headless --path . res://tools/build_wares.tscn

const OUT := "res://assets/models/wares/"
const GOLD := Color(0.95, 0.68, 0.32)
const CREAM := Color(0.86, 0.78, 0.62)
const WALNUT := Color(0.42, 0.22, 0.12)
const DARK := Color(0.06, 0.05, 0.05)

var k: WareKit


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	for method in get_method_list():
		var title: String = method.name
		if not title.begins_with("make_"):
			continue
		k = WareKit.new()
		call(title)
		var mesh := k.finish()
		ResourceSaver.save(mesh, OUT + title.trim_prefix("make_") + ".res", ResourceSaver.FLAG_COMPRESS)
		print("%s: %d triangles, %v" % [title, mesh.get_faces().size() / 3, mesh.get_aabb().size.snappedf(0.001)])
	get_tree().quit()


func _at(x: float, y: float, z: float, turn := Vector3.ZERO) -> Transform3D:
	return MeshKit.at(Vector3(x, y, z), turn)


# --- tea ----------------------------------------------------------------------------------------

func make_teapot() -> void:
	k.use(WareKit.PORCELAIN, Color(0.93, 0.9, 0.84))
	k.lathe(_at(0, 0, 0), [Vector2(0, 0.004), Vector2(0.046, 0.004), Vector2(0.05, 0.0), Vector2(0.052, 0.01), Vector2(0.084, 0.045), Vector2(0.09, 0.075), Vector2(0.074, 0.112), Vector2(0.044, 0.126)], 28)
	k.lathe(_at(0, 0, 0), [Vector2(0.047, 0.126), Vector2(0.04, 0.136), Vector2(0.02, 0.144), Vector2(0.007, 0.147), Vector2(0.006, 0.152), Vector2(0.013, 0.158), Vector2(0.012, 0.167), Vector2(0.0, 0.171)], 20)
	k.tube([Vector3(0.078, 0.05, 0), Vector3(0.108, 0.066, 0), Vector3(0.124, 0.094, 0), Vector3(0.143, 0.122, 0), Vector3(0.152, 0.128, 0)], [0.02, 0.015, 0.011, 0.009, 0.01], 12)
	k.tube([Vector3(-0.07, 0.108, 0), Vector3(-0.106, 0.116, 0), Vector3(-0.13, 0.094, 0), Vector3(-0.124, 0.062, 0), Vector3(-0.084, 0.044, 0)], [0.009, 0.008, 0.008, 0.007, 0.008], 10)
	k.use(WareKit.PORCELAIN, Color.WHITE, 1.0)  # Painted band and lid.
	k.lathe(_at(0, 0, 0), [Vector2(0.0895, 0.064), Vector2(0.0915, 0.075), Vector2(0.0882, 0.087)], 28)
	k.use(WareKit.BRASS, GOLD)
	for r: Vector2 in [Vector2(0.0893, 0.062), Vector2(0.0879, 0.089), Vector2(0.047, 0.126)]:
		k.ring(_at(0, r.y, 0), r.x, 0.0013, 28)


func make_cup() -> void:
	k.use(WareKit.PORCELAIN, Color(0.93, 0.9, 0.84))
	k.lathe(_at(0, 0, 0), [Vector2(0, 0.004), Vector2(0.03, 0.002), Vector2(0.05, 0.008), Vector2(0.074, 0.016), Vector2(0.073, 0.019), Vector2(0.045, 0.012), Vector2(0, 0.01)], 24)
	k.lathe(_at(0, 0.011, 0), [Vector2(0.02, 0.0), Vector2(0.022, 0.006), Vector2(0.036, 0.026), Vector2(0.043, 0.054), Vector2(0.0445, 0.057), Vector2(0.041, 0.055), Vector2(0.034, 0.026), Vector2(0, 0.012)], 24)
	k.tube([Vector3(0.041, 0.055, 0), Vector3(0.06, 0.058, 0), Vector3(0.066, 0.043, 0), Vector3(0.054, 0.031, 0), Vector3(0.038, 0.032, 0)], [0.004], 8)
	k.use(WareKit.PORCELAIN, Color.WHITE, 1.0)
	k.lathe(_at(0, 0.011, 0), [Vector2(0.0392, 0.034), Vector2(0.0432, 0.048)], 24, false)
	k.use(WareKit.BRASS, GOLD)
	k.ring(_at(0, 0.0675, 0), 0.0435, 0.0012, 24)
	k.ring(_at(0, 0.018, 0), 0.0735, 0.0012, 24)


func make_tin_square() -> void:
	k.use(WareKit.TIN, Color.WHITE, 1.0)
	k.box(_at(0, 0.086, 0), Vector3(0.112, 0.17, 0.084), 0.008)
	k.box(_at(0, 0.18, 0), Vector3(0.117, 0.026, 0.089), 0.009)
	k.lathe(_at(0, 0.19, 0), [Vector2(0.034, 0), Vector2(0.034, 0.01), Vector2(0.03, 0.014), Vector2(0, 0.015)], 18, false)
	k.use(WareKit.BRASS, GOLD)
	for y: float in [0.012, 0.166]:
		k.box(_at(0, y, 0), Vector3(0.1145, 0.004, 0.0865), 0.002)
	k.label(_at(0, 0.09, 0.0428), Vector2(0.086, 0.116))
	k.label(_at(0, 0.09, -0.0428, Vector3(0, 180, 0)), Vector2(0.086, 0.116))


func make_tin_round() -> void:
	k.use(WareKit.TIN, Color.WHITE, 1.0)
	k.lathe(_at(0, 0, 0), [Vector2(0, 0.002), Vector2(0.05, 0.002), Vector2(0.054, 0.0), Vector2(0.054, 0.006), Vector2(0.052, 0.008), Vector2(0.052, 0.138)], 28, false)
	k.lathe(_at(0, 0, 0), [Vector2(0.0545, 0.132), Vector2(0.0545, 0.158), Vector2(0.0525, 0.162), Vector2(0.046, 0.162), Vector2(0.044, 0.159), Vector2(0, 0.161)], 28, false)
	k.use(WareKit.BRASS, GOLD)
	k.ring(_at(0, 0.132, 0), 0.0545, 0.0014, 28)
	k.label(_at(0, 0.069, 0.0524), Vector2(0.086, 0.096), 0.0524)


func make_packet() -> void:
	k.use(WareKit.PAPER, Color.WHITE, 0.8)
	k.box(_at(0, 0.062, 0), Vector3(0.094, 0.124, 0.056), 0.007)
	k.box(_at(0, 0.129, 0.0, Vector3(12, 0, 0)), Vector3(0.088, 0.022, 0.026), 0.008)
	k.box(_at(0, 0.139, -0.004, Vector3(26, 0, 0)), Vector3(0.09, 0.006, 0.03), 0.002)
	k.label(_at(0, 0.062, 0.0284), Vector2(0.07, 0.09))
	k.use(WareKit.CLOTH, Color(0.5, 0.36, 0.2))
	k.tube([Vector3(0, 0.002, 0.029), Vector3(0, 0.01, 0.0292), Vector3(0, 0.02, 0.0292)], [0.0012], 5)


func make_caddy() -> void:
	k.use(WareKit.WOOD, WALNUT)
	k.box(_at(0, 0.055, 0), Vector3(0.15, 0.09, 0.1), 0.005)
	k.box(_at(0, 0.112, 0), Vector3(0.156, 0.022, 0.106), 0.009)
	k.box(_at(0, 0.128, 0), Vector3(0.12, 0.012, 0.074), 0.006)
	k.use(WareKit.BRASS, GOLD)
	for x: float in [-0.06, 0.06]:
		for z: float in [-0.036, 0.036]:
			k.lathe(_at(x, 0, z), [Vector2(0, 0), Vector2(0.008, 0.001), Vector2(0.009, 0.006), Vector2(0.005, 0.012)], 10)
	k.lathe(_at(0, 0.088, 0.051, Vector3(90, 0, 0)), [Vector2(0.012, -0.001), Vector2(0.012, 0.002), Vector2(0.009, 0.004), Vector2(0, 0.004)], 14)
	k.tube([Vector3(-0.026, 0.134, 0), Vector3(-0.02, 0.15, 0), Vector3(0.02, 0.15, 0), Vector3(0.026, 0.134, 0)], [0.0035], 8)


# --- hats ---------------------------------------------------------------------------------------

func _stand(h: float) -> void:
	k.use(WareKit.BRASS, GOLD)
	k.lathe(_at(0, 0, 0), [Vector2(0, 0.001), Vector2(0.06, 0.001), Vector2(0.061, 0.006), Vector2(0.03, 0.012), Vector2(0.008, 0.02), Vector2(0.006, 0.05)], 20)
	k.tube([Vector3(0, 0.045, 0), Vector3(0, h, 0)], [0.006], 10)
	k.lathe(_at(0, h * 0.55, 0), [Vector2(0.006, -0.01), Vector2(0.011, 0.0), Vector2(0.006, 0.01)], 10)


## Brim that is raised at the sides like on a worn hat.
func _brim(xf: Transform3D, inner: float, outer: float, roll: float) -> void:
	const PARTS := 36
	const ROWS := 5
	for s in PARTS:
		for i in ROWS:
			for under: float in [0.0, 1.0]:
				var p := []
				var n := []
				var uv := []
				for c: Vector2 in [Vector2(s, i), Vector2(s + 1, i), Vector2(s + 1, i + 1), Vector2(s, i + 1)]:
					var a := TAU * c.x / PARTS
					var u := c.y / ROWS
					var r := lerpf(inner, outer, u)
					var lift := roll * u * u * (0.35 + 0.65 * absf(sin(a)))
					p.append(xf * Vector3(sin(a) * r * 0.92, lift - under * 0.004, cos(a) * r * 1.06))
					n.append(xf.basis * (Vector3.UP - Vector3(sin(a), 0, cos(a)) * roll * u * 2.0 / (outer - inner)) * (1.0 - under * 2.0))
					uv.append(Vector2(a * outer, r))
				_quad_of(p, n, uv)


func _quad_of(p: Array, n: Array, uv: Array) -> void:
	k._quad(p, n, uv)


func make_bowler() -> void:
	_stand(0.13)
	var hat := _at(0, 0.13, 0, Vector3(9, 0, 0))
	k.use(WareKit.CLOTH, Color(0.75, 0.75, 0.75), 1.0)
	k.lathe(hat.scaled_local(Vector3(0.92, 1, 1.06)), [Vector2(0.088, 0.0), Vector2(0.09, 0.03), Vector2(0.088, 0.066), Vector2(0.068, 0.102), Vector2(0.03, 0.118), Vector2(0, 0.12)], 28)
	_brim(hat, 0.086, 0.142, 0.022)
	k.use(WareKit.CLOTH, DARK)
	k.lathe(hat.scaled_local(Vector3(0.92, 1, 1.06)), [Vector2(0.0905, 0.003), Vector2(0.0925, 0.016), Vector2(0.0912, 0.031)], 28, false)


func make_boater() -> void:
	_stand(0.12)
	var hat := _at(0, 0.12, 0, Vector3(14, 0, 0))
	k.use(WareKit.STRAW, Color(0.98, 0.84, 0.56))
	k.lathe(hat.scaled_local(Vector3(0.94, 1, 1.05)), [Vector2(0.09, 0.0), Vector2(0.09, 0.076), Vector2(0.086, 0.081), Vector2(0, 0.083)], 28, false)
	_brim(hat, 0.088, 0.156, 0.004)
	k.use(WareKit.CLOTH, Color.WHITE, 1.0)
	k.lathe(hat.scaled_local(Vector3(0.94, 1, 1.05)), [Vector2(0.092, 0.004), Vector2(0.092, 0.036)], 28, false)
	k.box(hat * _at(0.0885, 0.02, 0.0, Vector3(0, 0, 0)), Vector3(0.012, 0.034, 0.05), 0.005)


func make_bonnet() -> void:
	_stand(0.15)
	var hat := _at(0, 0.15, 0, Vector3(16, 0, 7))
	k.use(WareKit.CLOTH, Color.WHITE, 1.0)
	k.lathe(hat, [Vector2(0.082, 0.0), Vector2(0.086, 0.024), Vector2(0.074, 0.056), Vector2(0.04, 0.074), Vector2(0, 0.077)], 28)
	_brim(hat, 0.08, 0.178, 0.036)
	k.use(WareKit.CLOTH, Color(0.88, 0.8, 0.66))
	k.lathe(hat, [Vector2(0.085, 0.004), Vector2(0.09, 0.012), Vector2(0.0885, 0.026)], 28)
	for i in 5:  # Bow of folded ribbon and a rose.
		var a := deg_to_rad(40.0 + i * 24.0)
		k.cushion(hat * Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 0.098, 0.026, cos(a) * 0.098)), Vector3(0.05, 0.03, 0.034), 0.9, 5)
	k.use(WareKit.CLOTH, Color(0.62, 0.08, 0.09))
	for r: Vector2 in [Vector2(0.026, 0.0), Vector2(0.019, 0.009), Vector2(0.011, 0.017)]:
		k.lathe(hat * _at(0.052, 0.045 + r.y, 0.078, Vector3(32, 25, 0)), [Vector2(r.x * 0.5, 0), Vector2(r.x, 0.008), Vector2(r.x * 0.86, 0.013), Vector2(r.x * 0.4, 0.006)], 12, true, 0.09)


func make_hatbox() -> void:
	k.use(WareKit.PAPER, Color.WHITE, 1.0)
	k.lathe(_at(0, 0, 0), [Vector2(0, 0.001), Vector2(0.112, 0.001), Vector2(0.114, 0.004), Vector2(0.114, 0.13)], 32, false)
	k.use(WareKit.PAPER, CREAM)
	k.lathe(_at(0, 0, 0), [Vector2(0.118, 0.112), Vector2(0.118, 0.148), Vector2(0.115, 0.152), Vector2(0, 0.154)], 32, false)
	k.label(_at(0, 0.058, 0.1146), Vector2(0.088, 0.078), 0.1146)
	k.use(WareKit.CLOTH, Color(0.45, 0.07, 0.07))
	k.tube([Vector3(-0.119, 0.12, 0), Vector3(-0.08, 0.166, 0), Vector3(0, 0.186, 0), Vector3(0.08, 0.166, 0), Vector3(0.119, 0.12, 0)], [0.004], 8)


# --- clocks -------------------------------------------------------------------------------------

func _dial(xf: Transform3D, r: float) -> void:
	k.use(WareKit.BRASS, GOLD)
	k.ring(xf * _at(0, 0, 0.002, Vector3(90, 0, 0)), r * 1.05, r * 0.09, 28)
	k.label(xf, Vector2(r, r) * 2.0)
	k.use(WareKit.PAINT, DARK)
	k.box(xf * _at(-r * 0.14, r * 0.2, 0.004, Vector3(0, 0, 35)), Vector3(r * 0.07, r * 0.5, 0.0015), 0.0004)
	k.box(xf * _at(r * 0.24, r * 0.24, 0.0055, Vector3(0, 0, -45)), Vector3(r * 0.05, r * 0.72, 0.0015), 0.0004)
	k.use(WareKit.BRASS, GOLD)
	k.lathe(xf * _at(0, 0, 0.004, Vector3(90, 0, 0)), [Vector2(r * 0.08, 0), Vector2(0, 0.004)], 10, false)


func make_mantel_clock() -> void:
	k.use(WareKit.WOOD, WALNUT)
	k.box(_at(0, 0.012, 0), Vector3(0.22, 0.024, 0.1), 0.006)
	k.box(_at(0, 0.03, 0), Vector3(0.2, 0.014, 0.088), 0.005)
	k.box(_at(0, 0.09, 0), Vector3(0.118, 0.116, 0.074), 0.004)
	k.lathe(_at(0, 0.145, 0, Vector3(90, 0, 0)), [Vector2(0, -0.037), Vector2(0.056, -0.037), Vector2(0.059, -0.034), Vector2(0.059, 0.034), Vector2(0.056, 0.037), Vector2(0, 0.037)], 28, false)
	for s: float in [-1.0, 1.0]:  # Sweeping shoulders.
		k.tube([Vector3(s * 0.052, 0.12, 0.0), Vector3(s * 0.068, 0.07, 0.0), Vector3(s * 0.094, 0.045, 0.0)], [0.016, 0.02, 0.012], 10)
	k.use(WareKit.BRASS, GOLD)
	k.lathe(_at(0, 0.203, 0), [Vector2(0.012, 0), Vector2(0.006, 0.006), Vector2(0.011, 0.016), Vector2(0, 0.028)], 12)
	for s: float in [-1.0, 1.0]:
		k.lathe(_at(s * 0.088, 0.036, 0.024), [Vector2(0.012, 0), Vector2(0.008, 0.006), Vector2(0.007, 0.04), Vector2(0.012, 0.046), Vector2(0, 0.05)], 12)
	_dial(_at(0, 0.142, 0.0382), 0.046)


func make_carriage_clock() -> void:
	k.use(WareKit.BRASS, GOLD)
	k.box(_at(0, 0.008, 0), Vector3(0.102, 0.016, 0.088), 0.004)
	k.box(_at(0, 0.146, 0), Vector3(0.102, 0.014, 0.088), 0.004)
	k.box(_at(0, 0.157, 0), Vector3(0.08, 0.01, 0.066), 0.004)
	for x: float in [-0.043, 0.043]:
		for z: float in [-0.036, 0.036]:
			k.lathe(_at(x, 0.015, z), [Vector2(0.006, 0), Vector2(0.0042, 0.006), Vector2(0.0042, 0.12), Vector2(0.006, 0.126)], 10, false)
	k.tube([Vector3(-0.034, 0.16, 0), Vector3(-0.036, 0.186, 0), Vector3(-0.022, 0.196, 0), Vector3(0.022, 0.196, 0), Vector3(0.036, 0.186, 0), Vector3(0.034, 0.16, 0)], [0.0035], 8)
	k.use(WareKit.PAINT, Color.WHITE, 1.0)
	k.box(_at(0, 0.08, -0.004), Vector3(0.076, 0.126, 0.06), 0.002)
	_dial(_at(0, 0.09, 0.0275), 0.032)


func make_wall_clock() -> void:  # Leans against the back of its shelf.
	var xf := _at(0, 0.128, 0, Vector3(-9, 0, 0))
	k.use(WareKit.WOOD, WALNUT)
	k.lathe(xf * _at(0, 0, 0, Vector3(90, 0, 0)), [Vector2(0.1, -0.012), Vector2(0.126, -0.01), Vector2(0.128, 0.004), Vector2(0.116, 0.014), Vector2(0.1, 0.012), Vector2(0, 0.008)], 36)
	_dial(xf * _at(0, 0, 0.0125), 0.09)


# --- sleep --------------------------------------------------------------------------------------

func make_pillow() -> void:
	k.use(WareKit.CLOTH, Color(0.96, 0.93, 0.86), 0.5)
	k.cushion(_at(0, 0.052, 0), Vector3(0.31, 0.115, 0.2), 1.0, 9)
	k.use(WareKit.CLOTH, Color(0.62, 0.5, 0.34))
	for x: float in [-1.0, 1.0]:
		k.lathe(_at(x * 0.143, 0.052, 0.088, Vector3(0, 0, x * -70)), [Vector2(0.001, 0), Vector2(0.007, 0.012), Vector2(0.009, 0.034), Vector2(0, 0.034)], 8)


func make_blankets() -> void:
	for i in 4:
		k.use(WareKit.CLOTH, Color.WHITE if i % 2 == 0 else Color(0.86, 0.8, 0.68), 1.0 if i % 2 == 0 else 0.0)
		var w := 0.25 - 0.008 * i
		var shift := 0.004 * sin(i * 2.4)
		k.box(_at(shift, 0.017 + i * 0.032, 0, Vector3(0, i * 1.7 - 2.0, 0)), Vector3(w, 0.033, 0.18), 0.0155)
	k.use(WareKit.CLOTH, Color(0.45, 0.07, 0.07))
	k.box(_at(0, 0.0655, 0), Vector3(0.02, 0.137, 0.188), 0.006)


func make_bottle() -> void:
	k.use(WareKit.PORCELAIN, Color(0.9, 0.9, 0.9), 1.0)
	k.lathe(_at(0, 0, 0), [Vector2(0, 0.003), Vector2(0.03, 0.001), Vector2(0.034, 0.008), Vector2(0.034, 0.094), Vector2(0.027, 0.112), Vector2(0.0135, 0.122), Vector2(0.0125, 0.142), Vector2(0.017, 0.145), Vector2(0.017, 0.152), Vector2(0.012, 0.154)], 24)
	k.use(WareKit.STRAW, Color(0.8, 0.6, 0.38))
	k.lathe(_at(0, 0.152, 0), [Vector2(0.0115, 0), Vector2(0.013, 0.014), Vector2(0, 0.0155)], 12, false)
	k.label(_at(0, 0.052, 0.0346), Vector2(0.056, 0.062), 0.0346)


# --- flowers ------------------------------------------------------------------------------------

func make_flowerpot() -> void:
	k.use(WareKit.PAPER, Color(0.78, 0.42, 0.27), 0.4)  # Unglazed clay is as dull as paper.
	k.lathe(_at(0, 0, 0), [Vector2(0, 0.002), Vector2(0.05, 0.001), Vector2(0.066, 0.1), Vector2(0.075, 0.1), Vector2(0.076, 0.128), Vector2(0.069, 0.13), Vector2(0.064, 0.11)], 26, false)
	k.use(WareKit.PAPER, Color(0.12, 0.07, 0.045))
	k.lathe(_at(0, 0, 0), [Vector2(0.066, 0.112), Vector2(0.03, 0.117), Vector2(0, 0.118)], 18)


func make_vase() -> void:
	k.use(WareKit.PORCELAIN, Color(0.94, 0.94, 0.94), 1.0)
	k.lathe(_at(0, 0, 0), [Vector2(0, 0.003), Vector2(0.034, 0.001), Vector2(0.036, 0.008), Vector2(0.06, 0.05), Vector2(0.064, 0.09), Vector2(0.042, 0.14), Vector2(0.027, 0.168), Vector2(0.036, 0.192), Vector2(0.033, 0.193), Vector2(0.022, 0.168), Vector2(0.0, 0.15)], 28, true, 0.018)
	k.use(WareKit.BRASS, GOLD)
	k.ring(_at(0, 0.0072, 0), 0.0355, 0.0018, 24)
	k.ring(_at(0, 0.168, 0), 0.0275, 0.0018, 24)


func make_watering_can() -> void:
	k.use(WareKit.TIN, Color.WHITE, 1.0)
	k.lathe(_at(0, 0, 0), [Vector2(0, 0.002), Vector2(0.072, 0.0), Vector2(0.073, 0.006), Vector2(0.066, 0.12), Vector2(0.068, 0.124), Vector2(0.064, 0.124), Vector2(0.063, 0.1), Vector2(0, 0.09)], 26, false)
	k.tube([Vector3(0.064, 0.03, 0), Vector3(0.11, 0.08, 0), Vector3(0.155, 0.142, 0)], [0.014, 0.01, 0.008], 10)
	k.use(WareKit.BRASS, GOLD)
	k.lathe(_at(0.15, 0.136, 0, Vector3(0, 0, -38)), [Vector2(0.008, 0), Vector2(0.024, 0.026), Vector2(0.023, 0.03), Vector2(0, 0.032)], 16)
	k.tube([Vector3(0.05, 0.123, 0), Vector3(0.02, 0.176, 0), Vector3(-0.05, 0.17, 0), Vector3(-0.1, 0.11, 0), Vector3(-0.07, 0.04, 0)], [0.006], 8)


# --- vessels ------------------------------------------------------------------------------------

func _vessel(profile: PackedVector2Array, top: float, neck: float) -> void:
	var foot := profile[0].x
	k.use(WareKit.BRASS, GOLD)
	k.lathe(_at(0, 0, 0), [Vector2(0, 0.001), Vector2(foot * 1.25, 0.001), Vector2(foot * 1.3, 0.008), Vector2(foot * 1.05, 0.016), Vector2(foot * 1.02, 0.026)], 24)
	k.lathe(_at(0, top, 0), [Vector2(neck * 1.15, -0.006), Vector2(neck * 1.25, 0.004), Vector2(neck * 0.9, 0.012), Vector2(neck * 0.35, 0.02), Vector2(neck * 0.5, 0.03), Vector2(0, 0.04)], 20)
	for i in 4:  # Cage of wire around the glass.
		var a := TAU * i / 4.0 + 0.4
		var wire := PackedVector3Array()
		for q in profile:
			wire.append(Vector3(sin(a) * (q.x + 0.002), q.y, cos(a) * (q.x + 0.002)))
		k.tube(wire, [0.0017], 5)
	k.use(WareKit.GLOW)
	k.lathe(_at(0, 0, 0), profile, 28)


func make_vessel_round() -> void:
	_vessel([Vector2(0.03, 0.022), Vector2(0.064, 0.055), Vector2(0.074, 0.092), Vector2(0.058, 0.134), Vector2(0.026, 0.16)], 0.16, 0.026)


func make_vessel_tall() -> void:
	_vessel([Vector2(0.032, 0.022), Vector2(0.046, 0.05), Vector2(0.05, 0.12), Vector2(0.038, 0.176), Vector2(0.018, 0.202)], 0.202, 0.018)


func make_vessel_drop() -> void:
	_vessel([Vector2(0.024, 0.022), Vector2(0.056, 0.044), Vector2(0.06, 0.068), Vector2(0.034, 0.108), Vector2(0.016, 0.142)], 0.142, 0.016)


# --- post ---------------------------------------------------------------------------------------

func make_parcel() -> void:
	k.use(WareKit.PAPER, Color(0.66, 0.46, 0.27), 0.35)
	k.box(_at(0, 0.055, 0), Vector3(0.19, 0.11, 0.13), 0.005)
	for s: float in [-1.0, 1.0]:  # Folded ends.
		k.box(_at(s * 0.0956, 0.055, 0, Vector3(0, 0, 0)), Vector3(0.002, 0.07, 0.1), 0.0008)
	k.use(WareKit.CLOTH, Color(0.82, 0.68, 0.45))
	for x: float in [-0.035]:
		k.tube([Vector3(x, 0.0, 0.066), Vector3(x, 0.111, 0.066), Vector3(x, 0.1115, -0.066), Vector3(x, 0.0, -0.066)], [0.0019], 6, false, false)
	k.tube([Vector3(0.0962, 0.0, 0.01), Vector3(0.0962, 0.1115, 0.01), Vector3(-0.0962, 0.1115, 0.01), Vector3(-0.0962, 0.0, 0.01)], [0.0019], 6, false, false)
	for s: float in [-1.0, 1.0]:
		k.tube([Vector3(-0.035, 0.114, 0.01), Vector3(-0.035 + s * 0.018, 0.124, 0.01 + 0.012), Vector3(-0.035 + s * 0.024, 0.116, 0.022), Vector3(-0.035, 0.114, 0.01)], [0.0017], 5)
	k.use(WareKit.TIN, Color(0.55, 0.05, 0.05))
	k.lathe(_at(-0.035, 0.112, 0.01), [Vector2(0.01, 0), Vector2(0.0105, 0.004), Vector2(0.006, 0.006), Vector2(0, 0.005)], 12)
	k.label(_at(0.04, 0.052, 0.0654), Vector2(0.086, 0.062))


func make_suitcase() -> void:
	k.use(WareKit.PAPER, Color.WHITE, 1.0)
	k.box(_at(0, 0.09, 0), Vector3(0.27, 0.165, 0.085), 0.012)
	k.use(WareKit.PAPER, Color(0.24, 0.12, 0.06))
	for x: float in [-0.075, 0.075]:
		k.box(_at(x, 0.09, 0), Vector3(0.018, 0.169, 0.089), 0.008)
	k.box(_at(0, 0.09, 0), Vector3(0.273, 0.006, 0.088), 0.003)
	k.tube([Vector3(-0.036, 0.172, 0), Vector3(-0.03, 0.192, 0), Vector3(0.03, 0.192, 0), Vector3(0.036, 0.172, 0)], [0.006, 0.0075, 0.0075, 0.006], 8)
	k.use(WareKit.BRASS, GOLD)
	for x: float in [-0.13, 0.13]:
		for y: float in [0.012, 0.168]:
			k.box(_at(x, y, 0), Vector3(0.022, 0.022, 0.088), 0.008)
	for x: float in [-0.075, 0.075]:
		k.box(_at(x, 0.105, 0.0455), Vector3(0.022, 0.018, 0.004), 0.0015)
	k.label(_at(0.01, 0.055, 0.0428, Vector3(0, 0, 8)), Vector2(0.062, 0.045))


func make_letters() -> void:
	for i in 9:
		k.use(WareKit.PAPER, [Color(0.95, 0.9, 0.78), Color(0.8, 0.84, 0.88), Color(0.94, 0.8, 0.72)][i % 3])
		k.box(_at(0.003 * sin(i * 3.1), 0.003 + i * 0.0062, 0.003 * cos(i * 2.2), Vector3(0, 4.0 * sin(i * 1.7), 0)), Vector3(0.15, 0.0052, 0.1), 0.0016)
	k.use(WareKit.CLOTH, Color(0.5, 0.06, 0.07))
	k.box(_at(0, 0.0285, 0), Vector3(0.012, 0.0585, 0.108), 0.002)
	k.box(_at(0, 0.0285, 0), Vector3(0.158, 0.0585, 0.012), 0.002)
	for s: float in [-1.0, 1.0]:
		k.cushion(_at(s * 0.02, 0.064, 0, Vector3(0, 0, s * 14)), Vector3(0.04, 0.014, 0.018), 0.9, 5)


# --- laundry ------------------------------------------------------------------------------------

func make_linen() -> void:
	for i in 6:
		k.use(WareKit.CLOTH, [Color(0.96, 0.94, 0.88), Color(0.9, 0.84, 0.72), Color(0.72, 0.8, 0.88)][i % 3], 0.35)
		k.box(_at(0.004 * sin(i * 2.7), 0.0125 + i * 0.0225, 0.0, Vector3(0, 2.2 * sin(i * 1.9), 0)), Vector3(0.21 - 0.004 * (i % 3), 0.0235, 0.16), 0.0112)
	k.use(WareKit.CLOTH, Color(0.2, 0.3, 0.45))
	k.tube([Vector3(0, 0.0, 0.0815), Vector3(0, 0.139, 0.081), Vector3(0, 0.139, -0.081), Vector3(0, 0.0, -0.0815)], [0.0024], 6, false, false)


func make_flatiron() -> void:
	k.use(WareKit.TIN, Color(0.2, 0.2, 0.21))
	for part: Array in [[0.0, 0.012, 1.0], [0.012, 0.03, 0.94]]:
		var low: float = part[0]
		var high: float = part[1]
		var size: float = part[2]
		var outline: Array[Vector2] = [Vector2(-0.075, -0.042), Vector2(0.02, -0.045), Vector2(0.06, -0.028), Vector2(0.092, 0.0), Vector2(0.06, 0.028), Vector2(0.02, 0.045), Vector2(-0.075, 0.042)]
		for i in outline.size():
			var a := outline[i] * size
			var b := outline[(i + 1) % outline.size()] * size
			var n := Vector3(-(a - b).y, 0, (a - b).x)
			k._quad([Vector3(a.x, low, a.y), Vector3(b.x, low, b.y), Vector3(b.x, high, b.y), Vector3(a.x, high, a.y)], [n, n, n, n], [Vector2(0, 0), Vector2(0.05, 0), Vector2(0.05, 0.02), Vector2(0, 0.02)])
			k._tri([Vector3(0, high, 0), Vector3(a.x, high, a.y), Vector3(b.x, high, b.y)], [Vector3.UP, Vector3.UP, Vector3.UP], [Vector2.ZERO, a, b])
	k.use(WareKit.BRASS, GOLD)
	for x: float in [-0.055, 0.045]:
		k.tube([Vector3(x, 0.028, 0), Vector3(x * 1.05, 0.078, 0)], [0.006], 8)
	k.use(WareKit.WOOD, WALNUT)
	k.tube([Vector3(-0.075, 0.08, 0), Vector3(-0.03, 0.086, 0), Vector3(0.02, 0.086, 0), Vector3(0.064, 0.08, 0)], [0.009, 0.0135, 0.0135, 0.009], 12)


# --- bank ---------------------------------------------------------------------------------------

func make_money_bag() -> void:
	k.use(WareKit.CLOTH, Color(0.82, 0.68, 0.48))
	k.lathe(_at(0, 0, 0), [Vector2(0, 0.002), Vector2(0.06, 0.002), Vector2(0.086, 0.03), Vector2(0.088, 0.07), Vector2(0.06, 0.122), Vector2(0.026, 0.148)], 26, true, 0.02)
	k.lathe(_at(0, 0.148, 0), [Vector2(0.026, 0.0), Vector2(0.03, 0.012), Vector2(0.046, 0.034), Vector2(0.04, 0.034), Vector2(0.018, 0.012), Vector2(0, 0.01)], 26, true, 0.09)
	k.use(WareKit.CLOTH, Color(0.4, 0.06, 0.06))
	k.ring(_at(0, 0.148, 0), 0.027, 0.0036, 18)
	k.ring(_at(0, 0.154, 0), 0.027, 0.0032, 18)
	k.label(_at(0, 0.066, 0.0885, Vector3(-4, 0, 0)), Vector2(0.062, 0.062), 0.0885)


func make_coins() -> void:
	k.use(WareKit.BRASS, Color(1.0, 0.74, 0.34))
	for stack: Array in [[Vector3(0, 0, 0), 11], [Vector3(0.05, 0, 0.012), 7], [Vector3(-0.022, 0, 0.044), 5], [Vector3(0.03, 0, 0.054), 2]]:
		var base: Vector3 = stack[0]
		for i in int(stack[1]):
			var p := base + Vector3(0.0016 * sin(i * 2.9), i * 0.0046, 0.0016 * cos(i * 3.7))
			k.lathe(_at(p.x, p.y, p.z), [Vector2(0.0215, 0.0002), Vector2(0.0225, 0.0012), Vector2(0.0225, 0.0034), Vector2(0.0212, 0.0044), Vector2(0.019, 0.0038), Vector2(0, 0.0038)], 18, false)


func make_ledger() -> void:
	for i in 4:
		var h := [0.19, 0.205, 0.182, 0.2][i] as float
		var x := (i - 1.5) * 0.04
		var lean := _at(x, 0, 0, Vector3(0, 0, 0 if i < 3 else -7))
		k.use(WareKit.PAPER, [Color(0.36, 0.06, 0.05), Color(0.08, 0.2, 0.16), Color(0.09, 0.12, 0.26), Color(0.42, 0.25, 0.1)][i], 0.0)
		k.box(lean * _at(-0.0165, h * 0.5, 0), Vector3(0.0035, h, 0.14), 0.0014)
		k.box(lean * _at(0.0165, h * 0.5, 0), Vector3(0.0035, h, 0.14), 0.0014)
		k.box(lean * _at(0, h * 0.5, 0.0695), Vector3(0.0355, h, 0.006), 0.0028)
		k.use(WareKit.PAPER, Color(0.92, 0.86, 0.72))
		k.box(lean * _at(0, h * 0.5 + 0.001, -0.003), Vector3(0.0296, h - 0.01, 0.13), 0.001)
		k.use(WareKit.BRASS, GOLD)
		for y: float in [0.16, 0.3, 0.84]:
			k.box(lean * _at(0, h * y, 0.0726), Vector3(0.0345, 0.0032, 0.0012), 0.0005)


func make_cashbox() -> void:
	k.use(WareKit.TIN, Color.WHITE, 1.0)
	k.box(_at(0, 0.036, 0), Vector3(0.2, 0.072, 0.13), 0.005)
	k.box(_at(0, 0.084, 0), Vector3(0.205, 0.026, 0.135), 0.008)
	k.use(WareKit.BRASS, GOLD)
	k.box(_at(0, 0.07, 0.0672), Vector3(0.026, 0.03, 0.004), 0.0018)
	k.tube([Vector3(-0.034, 0.096, 0), Vector3(-0.03, 0.114, 0), Vector3(0.03, 0.114, 0), Vector3(0.034, 0.096, 0)], [0.0036], 8)
	for x: float in [-0.098, 0.098]:
		k.box(_at(x, 0.05, 0), Vector3(0.012, 0.102, 0.138), 0.003)


# --- dentist and photographer -------------------------------------------------------------------

func make_tooth() -> void:
	k.use(WareKit.PORCELAIN, Color(0.95, 0.92, 0.85))
	var top := _at(0, 0.088, 0)
	k.lathe(top.scaled_local(Vector3(1.0, 1, 0.86)), [Vector2(0.034, 0.0), Vector2(0.05, 0.03), Vector2(0.056, 0.062), Vector2(0.05, 0.086), Vector2(0.034, 0.093), Vector2(0.014, 0.084), Vector2(0, 0.08)], 28, true, 0.045)
	for x: float in [-0.021, 0.021]:
		for z: float in [-0.016, 0.016]:
			k.tube([Vector3(x * 0.75, 0.104, z * 0.75), Vector3(x * 1.0, 0.07, z), Vector3(x * 1.15, 0.04, z * 1.1), Vector3(x * 0.95, 0.016, z)], [0.021, 0.017, 0.011, 0.004], 12)
	k.use(WareKit.WOOD, WALNUT)
	k.lathe(_at(0, 0, 0), [Vector2(0, 0.001), Vector2(0.056, 0.001), Vector2(0.058, 0.01), Vector2(0.048, 0.018), Vector2(0, 0.02)], 26)


func make_frame() -> void:
	var xf := _at(0, 0.118, 0, Vector3(-11, 0, 0))
	k.use(WareKit.WOOD, Color(0.5, 0.3, 0.16), 0.6)
	for s: float in [-1.0, 1.0]:
		k.box(xf * _at(s * 0.077, 0, 0), Vector3(0.024, 0.226, 0.018), 0.006)
		k.box(xf * _at(0, s * 0.101, 0), Vector3(0.17, 0.024, 0.0175), 0.006)
	k.use(WareKit.BRASS, GOLD)
	for s: float in [-1.0, 1.0]:
		k.box(xf * _at(s * 0.0635, 0, 0.007), Vector3(0.004, 0.182, 0.006), 0.0015)
		k.box(xf * _at(0, s * 0.0885, 0.007), Vector3(0.13, 0.004, 0.006), 0.0015)
	k.label(xf * _at(0, 0, 0.002), Vector2(0.126, 0.176))
	k.use(WareKit.PAPER, Color(0.3, 0.2, 0.12))
	k.box(xf * _at(0, 0, -0.004), Vector3(0.15, 0.2, 0.004), 0.001)
	k.box(_at(0, 0.07, -0.048, Vector3(18, 0, 0)), Vector3(0.05, 0.15, 0.004), 0.001)
