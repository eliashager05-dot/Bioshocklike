class_name LightningArc
extends MeshInstance3D
## A camera-facing, jittering bolt between two points.

var from := Vector3.ZERO
var to := Vector3.ZERO
var seconds := 0.2
var material: Material

var _age := 0.0
var _light := OmniLight3D.new()


func _ready() -> void:
	mesh = ImmediateMesh.new()
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	_light.light_color = Color(0.5, 0.72, 1.0)
	_light.omni_range = 7.0
	add_child(_light)
	_light.global_position = to.lerp(from, 0.15)


func _process(delta: float) -> void:
	_age += delta
	if _age >= seconds:
		queue_free()
		return
	var power := 1.0 - _age / seconds
	_light.light_energy = randf_range(2.0, 5.0) * power
	var im := mesh as ImmediateMesh
	im.clear_surfaces()
	_bolt(im, from, to, 0.012 * power + 0.003, 0.09)
	for i in 2:
		var start := from.lerp(to, randf_range(0.2, 0.8))
		_bolt(im, start, start + (to - from) * 0.2 + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * from.distance_to(to) * 0.3,
				0.004 * power + 0.001, 0.12)


func _bolt(im: ImmediateMesh, a: Vector3, b: Vector3, width: float, jitter: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var length := a.distance_to(b)
	if camera == null or length < 0.02:
		return
	var steps := clampi(int(length * 5.0), 4, 40)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, material)
	for i in steps + 1:
		var t := float(i) / steps
		var p := a.lerp(b, t)
		p += Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * jitter * minf(length, 3.0) * sin(PI * t)
		var side := (b - a).cross(camera.global_position - p).normalized() * width
		im.surface_add_vertex(p - side)
		im.surface_add_vertex(p + side)
	im.surface_end()
