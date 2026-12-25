class_name Vaelmont
extends Citizen
## A member of the family. Looks and speaks like everybody else in Aurelia, but moves the way a fight tells it to, and
## can only be hurt while the power that protects it fails.

@export var toughness := 320.0
@export var fights := true  ## False: only somebody to talk to.
@export var trembles := false

var health := Health.new()
var vulnerable := false
var act := "idle"  ## Animation to hold.
var silent := false  ## Never says another word.
var float_height := 0.0

var _shown_height := 0.0
var _last_drop := 0


func _ready() -> void:
	super()
	health.name = "Health"
	health.maximum = toughness
	health.guard = _protect
	add_child(health)
	_shown_height = float_height
	act = pose
	if not fights:
		return
	var body := interactable.get_parent() as CollisionObject3D
	body.collision_layer = 0
	var box := Hitbox.new()
	box.health = health
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(0.6, 1.8 if pose != "sit" else 1.35, 0.5)
	box.add_child(shape)
	_model.add_child(box)
	box.position.y = 0.9 if pose != "sit" else 0.72


func show_up(here: bool) -> void:
	visible = here
	process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED
	var body := interactable.get_parent() as CollisionObject3D
	body.collision_layer = (1 | 8) if here and not fights else 0
	for box: Hitbox in find_children("*", "Hitbox", true, false):
		box.collision_layer = Hitbox.LAYER if here else 0


## Head in world space.
func mouth() -> Vector3:
	return _model.global_position + Vector3.UP * (1.6 if pose != "sit" else 1.25)


func chest() -> Vector3:
	return _model.global_position + Vector3.UP * 1.2


func speak(text: String, seconds: float) -> void:
	if silent:
		return
	_talking = seconds
	if _face_motion:
		_face_motion.say(text, seconds)
	Events.subtitle_requested.emit(speaker, text, seconds)


func turn_to(point: Vector3, delta: float) -> void:
	_face(point - global_position, delta)


func _protect(damage: Damage) -> void:
	if vulnerable:
		return
	damage.amount = 0.0
	if Time.get_ticks_msec() - _last_drop > 160:
		_last_drop = Time.get_ticks_msec()
		Fx.shock_ring(global_position + Vector3.UP * 0.1, 1.2, 0.25, Color(1.0, 0.8, 0.5))
		Sfx.play_at("impact_metal", chest(), -8.0, 0.2)


func _physics_process(delta: float) -> void:
	if not fights:
		super(delta)
		if trembles:
			_model.position.x = 0.006 * sin(_phase * 47.0)
			_model.rotation.z = 0.008 * sin(_phase * 39.0)
		return
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	_talking -= delta
	_phase += delta
	_shown_height = move_toward(_shown_height, float_height, delta * 2.4)
	_model.position.y = maxf(_shown_height + 0.12 * sin(_phase * 1.4) * minf(_shown_height, 1.0), 0.0)
	_language.gaze = _player.global_position + Vector3.UP * _player.eye_height() if not silent else Vector3.INF
	_language.calm = silent
	if _face_motion:
		_face_motion.distance = global_position.distance_to(_player.global_position)
		_face_motion.gaze = _language.gaze
		_face_motion.mood = &"alarm" if vulnerable else mood
	_play(act)


## People of this kind do not duck.
func _hear(at: Vector3, loudness: float, source: Node3D) -> void:
	if not fights:
		super(at, loudness, source)
