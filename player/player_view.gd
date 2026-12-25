class_name PlayerView
extends Node3D
## Mouse look and camera motion. Runs per rendered frame and follows the interpolated body, so
## aiming never waits for a physics tick. All motion effects scale with the user's settings.

@export var player: Player
@export var camera: Camera3D
@export var lamp: SpotLight3D

var yaw := 0.0
var pitch := 0.0

var _bob_phase := 0.0
var _bob_weight := 0.0
var _step_offset := 0.0
var _dip := 0.0
var _dip_velocity := 0.0
var _trauma := 0.0
var _kick := Vector2.ZERO
var _kick_velocity := Vector2.ZERO
var zoom := 0.0  ## 1 = looking through a telescope.

var _fov_boost := 0.0
var _lamp_basis := Basis.IDENTITY
var _noise := FastNoiseLite.new()
var _slide := Vector3.ZERO  ## Eases the eyes to a new place when sitting down or standing up.


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	yaw = player.global_rotation.y
	player.global_rotation = Vector3.ZERO
	_noise.frequency = 0.9
	player.stepped.connect(func(height: float) -> void: _step_offset -= height)
	player.landed.connect(_on_landed)
	_follow(0.0)


## Before the overlay, so that nothing on the screen can keep the mouse from the player. Menus pause the game and with it this node.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not player.controls_locked and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or DisplayServer.get_name() == "headless"):
		_look((event as InputEventMouseMotion).screen_relative * Settings.mouse_sensitivity)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("lamp") and not player.controls_locked:
		lamp.visible = not lamp.visible
		Sfx.play_ui("switch", -10.0)


func _process(delta: float) -> void:
	if not player.controls_locked:
		var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
		_look(stick * stick.length() * Settings.pad_sensitivity * delta)
	_follow(delta)


## Adds camera shake (0..1). Used by machinery and explosions.
func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


## Keeps the shake at least this strong; call every frame while something rumbles.
func hold_trauma(level: float) -> void:
	_trauma = maxf(_trauma, level)


## Moves the eyes smoothly instead of jumping. Call right after the body was moved.
func slide_from(old_eye: Vector3, seconds := 0.9) -> void:
	_slide = old_eye - (player.global_position + Vector3.UP * player.eye_height())
	create_tween().tween_property(self, "_slide", Vector3.ZERO, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func turn_to(angle: float, seconds := 0.9) -> void:
	var from := yaw
	create_tween().tween_method(func(t: float) -> void: yaw = lerp_angle(from, angle, t), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE)


func forward() -> Vector3:
	return -camera.global_basis.z


## Recoil: pushes the view up and sideways; most of it settles back by itself.
func kick(up_degrees: float, side_degrees: float) -> void:
	_kick_velocity += Vector2(deg_to_rad(up_degrees), deg_to_rad(side_degrees)) * 26.0
	pitch = clampf(pitch + deg_to_rad(up_degrees) * 0.18, deg_to_rad(-88.0), deg_to_rad(88.0))


func bob_phase() -> float:
	return _bob_phase


func _look(degrees: Vector2) -> void:
	yaw = wrapf(yaw - deg_to_rad(degrees.x), -PI, PI)
	var vertical := deg_to_rad(degrees.y) * (-1.0 if Settings.invert_y else 1.0)
	pitch = clampf(pitch - vertical, deg_to_rad(-88.0), deg_to_rad(88.0))


func _follow(delta: float) -> void:
	var cfg := player.config
	var origin := player.get_global_transform_interpolated().origin
	var speed := player.ground_speed()
	var grounded := player.grounded

	_step_offset = clampf(_step_offset * exp(-14.0 * delta), -0.6, 0.6)
	_dip_velocity += (-_dip * 180.0 - _dip_velocity * 22.0) * minf(delta, 0.03)
	_dip += _dip_velocity * minf(delta, 0.03)
	_kick_velocity += (-_kick * 320.0 - _kick_velocity * 26.0) * minf(delta, 0.03)
	_kick += _kick_velocity * minf(delta, 0.03)

	_bob_phase = fmod(_bob_phase + speed * delta * cfg.bob_frequency, TAU)
	var bob_target := clampf(speed / cfg.walk_speed, 0.0, 1.3) if grounded else 0.0
	_bob_weight = lerpf(_bob_weight, bob_target, 1.0 - exp(-8.0 * delta))
	var bob := _bob_weight * Settings.head_bob
	var offset := Vector3(sin(_bob_phase) * cfg.bob_horizontal,
			-absf(cos(_bob_phase)) * cfg.bob_vertical, 0.0) * bob

	_trauma = maxf(_trauma - delta * 0.8, 0.0)
	var shake := _trauma * _trauma * Settings.camera_shake
	var t := Time.get_ticks_msec() * 0.02
	var shake_rotation := Vector3(_noise.get_noise_2d(t, 0.0), _noise.get_noise_2d(t, 50.0),
			_noise.get_noise_2d(t, 90.0)) * shake * 0.06

	global_position = origin + Vector3.UP * (player.eye_height() + _step_offset + _dip) + _slide
	global_rotation = Vector3(0.0, yaw, 0.0)
	camera.position = offset
	camera.rotation = Vector3(clampf(pitch + _kick.x, -1.55, 1.55), _kick.y, 0.0) + shake_rotation

	var boost := cfg.sprint_fov_boost if player.is_sprinting and speed > cfg.walk_speed else 0.0
	_fov_boost = lerpf(_fov_boost, boost, 1.0 - exp(-7.0 * delta))
	camera.fov = lerpf(Settings.fov + _fov_boost, 9.0, zoom)

	# The lamp trails the view slightly, which reads as a hand-held light.
	_lamp_basis = _lamp_basis.orthonormalized().slerp(camera.global_basis.orthonormalized(),
			1.0 - exp(-16.0 * delta))
	lamp.global_basis = _lamp_basis


func _on_landed(fall_height: float) -> void:
	if fall_height < 0.25:
		return
	_dip_velocity -= player.config.landing_dip * clampf(fall_height, 0.4, 4.0) * 22.0
	if fall_height > player.config.fall_height_heavy:
		add_trauma(0.35)
