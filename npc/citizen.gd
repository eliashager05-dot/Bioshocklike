class_name Citizen
extends Node3D
## A resident of Vesperine: stands, sits or strolls, turns towards the player, answers when spoken to,
## mutters to the neighbours, and bows with everybody else when the bell tolls.

@export var model: PackedScene
@export var tint := Color.WHITE  ## Coat colour.
@export var lines: PackedStringArray = []
@export var lines_masked: PackedStringArray = []  ## Said instead once the player wears an evening face.
@export var chatter: PackedStringArray = []  ## Overheard now and then by a player standing nearby.
@export var speaker := "BÜRGERIN"
@export var route: Array[Vector3] = []  ## Strolls between these points if there are at least two.
@export var hover := 0.0  ## Some residents have put down more than they should have.
@export var pose := "idle"  ## Resting animation: "idle" or "sit".
@export var bows := true
@export var interactable: Interactable

## Set by the level. Static because it is one fact about the player that every resident knows.
static var player_masked := false

var _anim: AnimationPlayer
var _language: BodyLanguage
var _home := 0.0
var _next := 0
var _line := 0
var _wait := 0.0
var _talking := 0.0
var _bowing := 0.0
var _chat_line := 0
var _chat_wait := randf_range(3.0, 9.0)
var _phase := randf() * TAU
var _model: Node3D
var _player: Player


func _ready() -> void:
	_model = model.instantiate()
	add_child(_model)
	MaterialLibrary.dress(_model)
	for node: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		node.visibility_range_end = 170.0
		for i in node.mesh.get_surface_count():
			if node.mesh.surface_get_material(i).resource_name in ["linen", "cape"]:
				var cloth := node.get_active_material(i).duplicate() as BaseMaterial3D
				cloth.albedo_color *= tint
				node.set_surface_override_material(i, cloth)
	_anim = _model.find_child("AnimationPlayer", true, false)
	for clip: String in ["idle", "walk", "bow", "sit"]:
		if _anim.has_animation(clip):
			_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_language = BodyLanguage.give(_model, self)
	_anim.play(pose)
	_anim.seek(randf() * 2.5)
	_home = rotation.y
	interactable.interacted.connect(_talk)
	interactable.enabled = not lines.is_empty()
	if lines.is_empty():
		interactable.prompt = ""
	if bows:
		Events.bell_tolled.connect(func(seconds: float) -> void: _bowing = seconds)


func _physics_process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	_talking -= delta
	_bowing -= delta
	_phase += delta
	_model.position.y = hover * (1.0 + 0.25 * sin(_phase * 0.9))
	if _bowing > 0.0:
		_language.calm = true
		_play(pose if pose == "sit" else "bow")
		return
	var to_player := _player.global_position - global_position
	var distance := to_player.length()
	_language.calm = false
	_language.gaze = _player.global_position + Vector3.UP * _player.eye_height() if distance < 5.5 or _talking > 0.0 else Vector3.INF
	if route.size() > 1 and _talking <= 0.0 and distance > 1.3:
		_stroll(delta)
		return
	_play(pose)
	if pose != "sit":
		if distance < 3.0 or _talking > 0.0:
			_face(to_player, delta)
		elif route.size() < 2:
			rotation.y = lerp_angle(rotation.y, _home, 1.0 - exp(-1.5 * delta))
	if not chatter.is_empty() and _talking <= 0.0 and distance < 7.0 and distance > 2.2:
		_chat_wait -= delta
		if _chat_wait <= 0.0:
			_chat_wait = randf_range(9.0, 16.0)
			_say(chatter[_chat_line % chatter.size()], -10.0)
			_chat_line += 1


func _stroll(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		_play("idle")
		return
	var way := route[_next] - position
	if Vector2(way.x, way.z).length() < 0.15:
		_next = (_next + 1) % route.size()
		_wait = randf_range(1.5, 6.0)
		return
	_face(way, delta)
	position += way.normalized() * minf(0.85 * delta, way.length())
	_play("walk")
	_anim.speed_scale = 0.8


func _face(way: Vector3, delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-3.0 * delta))


func _play(clip: String) -> void:
	if _anim.current_animation != clip and _anim.has_animation(clip):
		_anim.speed_scale = 1.0
		_anim.play(clip, 0.35)


func _talk(_actor: Node3D) -> void:
	var words := lines_masked if player_masked and not lines_masked.is_empty() else lines
	_say(words[_line % words.size()], -6.0)
	_line += 1


func _say(text: String, volume: float) -> void:
	var seconds := maxf(2.5, text.length() * 0.065)
	_talking = seconds
	Sfx.play_at("citizen_voice", global_position + Vector3.UP * 1.6, volume, 0.18)
	Events.subtitle_requested.emit(speaker, text, seconds)
