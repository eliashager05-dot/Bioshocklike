class_name Ysolde
extends Vaelmont
## Lady Ysolde, "die Last". Nobody gets near her chair, and no bullet does either. But above it hangs an iron crown on
## three anchors, and whatever falls near her falls hard.

signal crushed
signal lost_anchor(left: int)

const GAZE_WARN := 1.6
const CIRCLE := 7.5  ## Around the chair everything is too heavy.

@export var anchors: Array[Tearable] = []
@export var iron_crown: Node3D
@export var rubble: Node3D  ## What lies there afterwards.
@export var crown_low := 0.6

var awake := false
var left := 3
var bar := Health.new()

var _pause := 4.0
var _gaze := -1.0
var _weak := 0.0
var _hints := 0
var _press := 0.0


func _ready() -> void:
	super()
	bar.name = "Bar"
	bar.maximum = 3.0
	add_child(bar)
	bar.current = left
	for i in anchors.size():
		var anchor := anchors[i]
		anchor.loose = false
		anchor.held_notice = "Ysolde hält die Kette fest. Warte, bis sie dich ansieht."
		if i >= left:
			anchor.visible = false
			anchor.remove_from_group("tearable")
			anchor.queue_free()
		else:
			anchor.torn.connect(_on_torn)
	rubble.visible = left <= 0
	Events.wall_rammed.connect(_on_rammed)


func begin() -> void:
	awake = true
	add_to_group("duel")
	Events.boss_appeared.emit("LADY YSOLDE VAELMONT, DIE LAST", bar)
	speak("Nummer sieben. Knie dich hin. Es ist nicht böse gemeint. Alle knien.", 5.0)


func _physics_process(delta: float) -> void:
	super(delta)
	if not awake or _player == null:
		return
	_weak -= delta
	var looking := _gaze >= 0.0
	for anchor in anchors:
		if is_instance_valid(anchor):
			anchor.loose = looking or _weak > 0.0
	if _player.is_dead():
		_gaze = -1.0
		_pause = 4.0
		return
	if _weak > 0.0:
		return
	var away := Vector2(_player.global_position.x - global_position.x, _player.global_position.z - global_position.z).length()
	if away < CIRCLE:
		_player.press(0.3)
		_press += delta
		if _press > 0.5:
			_press = 0.0
			_hurt(5.0)
	if not looking:
		_pause -= delta
		if _pause <= 0.0:
			_gaze = 0.0
			Sfx.play_at("whisper", mouth(), 8.0)
			Fx.shock_ring(_player.global_position + Vector3.UP * 0.08, 1.8, GAZE_WARN, Color(0.75, 0.35, 1.0))
			if _hints < 2:
				_hints += 1
				Events.notice_requested.emit(["Sie sieht dich an. Hinter eine Säule!", "Über ihr hängt die eiserne Krone an drei Ankern. Reiß sie ab, während sie dich ansieht."][_hints - 1])
		return
	_gaze += delta
	if _gaze > GAZE_WARN * maxf(Settings.rules().enemy_pause, 0.8) and _gaze < 50.0:
		_gaze = 50.0
		if sees_player():
			Sfx.play_ui("slam", 0.0)
			_player.view.add_trauma(0.8)
			_player.press(2.0)
			_hurt(16.0)
		else:
			Sfx.play_at("stone_slide", _player.global_position, 0.0)
	if _gaze > 51.2:  # She needs a moment to look away again.
		_gaze = -1.0
		_pause = randf_range(5.0, 7.0) * Settings.rules().enemy_pause


func sees_player() -> bool:
	var query := PhysicsRayQueryParameters3D.create(mouth(), _player.global_position + Vector3.UP * _player.eye_height(), 1, [_player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _hurt(amount: float) -> void:
	_player.health.take(Damage.new(amount, Damage.Type.PHYSICAL, self))


## The First Bearer does not see where she runs.
func _on_rammed(at: Vector3) -> void:
	for anchor in anchors:
		if awake and is_instance_valid(anchor) and not anchor.is_gone():
			var way := anchor.global_position - at
			if Vector2(way.x, way.z).length() < 2.6:
				anchor.come_off()


func _on_torn(_piece: Tearable) -> void:
	left -= 1
	bar.current = left
	_gaze = -1.0
	_pause = 4.0
	_weak = 4.5
	Sfx.play_at("crane", iron_crown.global_position, 4.0)
	_player.view.add_trauma(0.4)
	if left > 0:
		create_tween().tween_property(iron_crown, "rotation:z", iron_crown.rotation.z + (0.16 if left == 2 else -0.3), 1.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		speak("Nein. Ich halte sie. Ich halte alles. Corvin hat sie geschmiedet, sie fällt nicht." if left == 2 else "Die Herzkammer ... ich spüre sie nicht mehr. Schwester, trag mich! Trag mich doch!", 5.0)
		lost_anchor.emit(left)
	else:
		_fall()


func _fall() -> void:
	awake = false
	remove_from_group("duel")
	speak("Alles ... fällt ... zu mir.", 2.6)
	var goal := global_position + Vector3.UP * crown_low
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_interval(1.1)
	tween.tween_property(iron_crown, "global_position", goal, 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(iron_crown, "rotation:z", 0.22, 0.5)
	await tween.finished
	Sfx.play_ui("slam", 4.0)
	Sfx.play_at("explosion", goal, 2.0)
	Sfx.play_at("porcelain_break", goal, 6.0)
	for i in 5:
		Fx.vapour(goal + Vector3(randf_range(-2, 2), randf_range(-0.6, 1.2), randf_range(-1, 1)), Vector3.UP, 80)
	Fx.shock_ring(goal + Vector3.DOWN * 0.9, 9.0, 0.7, Color(0.75, 0.35, 1.0))
	_player.view.add_trauma(1.0)
	_go()
	crushed.emit()


func _go() -> void:
	show_up(false)
	rubble.visible = true


## The state of a hall in which it has already happened.
func already_fallen() -> void:
	left = 0
	awake = false
	iron_crown.global_position = global_position + Vector3.UP * crown_low
	iron_crown.rotation.z = 0.22
	_go()


func save_state() -> Variant:
	return left


func load_state(state: Variant) -> void:
	left = state
