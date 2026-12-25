class_name Citizen
extends Node3D
## A resident of Aurelia: stands, sits or strolls, turns towards the player, answers when spoken to,
## mutters to the neighbours, and bows with everybody else when the bell tolls.

@export var model: PackedScene
@export var face: PackedScene  ## A real face (assets/models/faces). Empty: wears the porcelain evening face.
@export var hat := true
@export var mood: StringName = &""  ## See Face.MOODS.
@export var tint := Color.WHITE  ## Coat colour.
@export var lines: PackedStringArray = []
@export var lines_masked: PackedStringArray = []  ## Said instead once the player wears an evening face.
@export var chatter: PackedStringArray = []  ## Overheard now and then by a player standing nearby.
@export var speaker := "BÜRGERIN"
@export var route: Array[Vector3] = []  ## Strolls between these points if there are at least two.
@export var hover := 0.0  ## Some residents have put down more than they should have.
@export var pose := "idle"  ## Resting animation: "idle" or "sit".
@export var kneels := false  ## On both knees, whatever the arms are doing.
@export var bows := true
@export var interactable: Interactable

const SILKS: Array[Color] = [Color(0.86, 0.74, 0.5), Color(0.36, 0.56, 0.55), Color(0.78, 0.42, 0.4), Color(0.9, 0.86, 0.76), Color(0.36, 0.42, 0.62), Color(0.62, 0.42, 0.55)]
const HAIRS: Array[Color] = [Color(0.06, 0.03, 0.018), Color(0.2, 0.09, 0.035), Color(0.42, 0.25, 0.1), Color(0.34, 0.33, 0.32), Color(0.27, 0.085, 0.03)]
const RIBBONS: Array[Color] = [Color(0.4, 0.05, 0.06), Color(0.09, 0.14, 0.27), Color(0.06, 0.2, 0.15), Color(0.03, 0.03, 0.035), Color(0.35, 0.2, 0.06)]
## Weaves for coats and dresses. Empty: plain cloth.
const WEAVES: Array[Texture2D] = [preload("res://assets/textures/cloth_herringbone.png"), preload("res://assets/textures/cloth_pinstripe.png"), preload("res://assets/textures/cloth_check.png"), null]
const BROCADE := preload("res://assets/textures/cloth_brocade.png")
const TROUSERS: Array[Color] = [Color(0.05, 0.05, 0.06), Color(0.2, 0.18, 0.16), Color(0.1, 0.12, 0.17), Color(0.17, 0.1, 0.07)]

## Set by the level. Static because it is one fact about the player that every resident knows.
static var player_masked := false

var _anim: AnimationPlayer
var _language: BodyLanguage
var _face_motion: Face
var _home := 0.0
var _next := 0
var _line := 0
var _wait := 0.0
var _talking := 0.0
var _bowing := 0.0
var _fright := 0.0
var _chat_line := 0
var _chat_wait := randf_range(3.0, 9.0)
var _phase := randf() * TAU
var _model: Node3D
var _player: Player


func _ready() -> void:
	_model = model.instantiate()
	add_child(_model)
	MaterialLibrary.dress(_model)
	if face:
		_face_motion = Face.give(_model, face, hat)
		_face_motion.mood = mood
	for node: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		if node.visibility_range_end == 0.0:
			node.visibility_range_end = 170.0
		for i in node.mesh.get_surface_count():
			var key := node.mesh.surface_get_material(i).resource_name
			if key in ["linen", "cape", "silk", "hair", "trousers", "ribbon"]:
				var cloth := node.get_active_material(i).duplicate() as BaseMaterial3D
				match key:  # Waistcoat, hair and trousers differ from person to person, but never between visits.
					"silk": 
						cloth.albedo_color = SILKS[_pick(SILKS.size(), 1)]
						cloth.albedo_texture = BROCADE
					"hair": cloth.albedo_color = HAIRS[_pick(HAIRS.size(), 2)]
					"ribbon": cloth.albedo_color = RIBBONS[_pick(RIBBONS.size(), 4)]
					"trousers": cloth.albedo_color = TROUSERS[_pick(TROUSERS.size(), 3)] * 2.0
					"linen":
						cloth.albedo_color *= tint
						cloth.albedo_texture = WEAVES[_pick(WEAVES.size(), 5)] if node.name != &"Hat" else null
					_: cloth.albedo_color *= tint
				node.set_surface_override_material(i, cloth)
	_anim = _model.find_child("AnimationPlayer", true, false)
	for clip: String in ["idle", "walk", "bow", "sit", "cower"]:
		if _anim.has_animation(clip):
			_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	if kneels:
		_model.position.y = Kneeling.give(_model, self)
	_language = BodyLanguage.give(_model, self)
	_anim.play(pose)
	_anim.seek(randf() * 2.5)
	_home = rotation.y
	interactable.interacted.connect(_talk)
	interactable.enabled = not lines.is_empty()
	if lines.is_empty():
		interactable.prompt = ""
	Events.noise_made.connect(_hear)
	if bows:
		Events.bell_tolled.connect(func(seconds: float) -> void: _bowing = seconds)


## Shots and blasts scare people: they duck behind their arms until it has been quiet for a while.
func _hear(at: Vector3, loudness: float, _source: Node3D) -> void:
	if loudness < 20.0 or at.distance_to(global_position) > minf(loudness, 28.0):
		return
	_fright = randf_range(3.5, 6.0)
	_talking = 0.0


func is_frightened() -> bool:
	return _fright > 0.0


func _pick(count: int, salt: int) -> int:
	return absi(hash(String(name) + speaker + str(salt))) % count


func _physics_process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	_talking -= delta
	_bowing -= delta
	_fright -= delta
	if _face_motion:
		_face_motion.mood = &"alarm" if _fright > 0.0 else mood
		_face_motion.mood_strength = 0.95 if _fright > 0.0 else 0.45
	_phase += delta
	if not kneels:
		_model.position.y = hover * (1.0 + 0.25 * sin(_phase * 0.9))
	if _bowing > 0.0:
		_language.calm = true
		_play(pose if pose == "sit" else "bow")
		return
	var to_player := _player.global_position - global_position
	var distance := to_player.length()
	_language.calm = false
	_language.gaze = _player.global_position + Vector3.UP * _player.eye_height() if distance < 5.5 or _talking > 0.0 else Vector3.INF
	if _face_motion:
		_face_motion.distance = distance
		_face_motion.gaze = _language.gaze
	if _fright > 0.0:
		_play(pose if pose == "sit" else "cower")
		return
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
	if _fright > 0.0:
		return
	var words := lines_masked if player_masked and not lines_masked.is_empty() else lines
	_say(words[_line % words.size()], -6.0)
	_line += 1


func _say(text: String, volume: float) -> void:
	var seconds := maxf(2.5, text.length() * 0.065)
	_talking = seconds
	if _face_motion:
		_face_motion.say(text, seconds)
	Sfx.play_at("citizen_voice", global_position + Vector3.UP * 1.6, volume, 0.18)
	Events.subtitle_requested.emit(speaker, text, seconds)
