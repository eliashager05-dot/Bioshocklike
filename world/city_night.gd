class_name CityNight
extends Node3D
## The city after the player remembers: shutters down, lamps red, and everybody who weighs people is on the street.
## The three districts wake one after the other; the gatekeeper stands in front of the Crown.

const CROWN := "res://world/crown.scn"
const LOADOUT := {"res://data/weapons/revolver.tres": 18, "res://data/weapons/shotgun.tres": 8}

@export var archive: PowerCircuit
@export var gardens: PowerCircuit
@export var avenue: PowerCircuit
@export var gate: PowerCircuit  ## Wakes the gatekeeper.
@export var gatekeeper: Enemy
@export var crown_zone: RoomZone  ## In front of the gate.
@export var exit_zone: RoomZone  ## Behind it.
@export var wings: Array[AnimatableBody3D] = []
@export var watchers: Array[Watcher] = []  ## Figures whose places are taken by real Weighers.
@export var only_at_night: Array[Node3D] = []
@export var music: CombatMusic

var _city: City
var _leaving := false


func _ready() -> void:
	_city = get_parent() as City
	var dark := _city.stage >= City.Stage.REVEALED
	for thing in only_at_night:
		if is_instance_valid(thing):
			_offer(thing, dark)
	if dark:
		_darken.call_deferred()
		wake_archive()
	_watch_gatekeeper.call_deferred()  # Its health exists once it is ready itself.
	crown_zone.player_entered.connect(_on_crown_zone)
	exit_zone.player_entered.connect(_leave)
	if _city.stage == City.Stage.OPEN:
		for i in wings.size():
			wings[i].rotation.y = _swung(i)


func _watch_gatekeeper() -> void:
	if is_instance_valid(gatekeeper):
		gatekeeper.health.died.connect(_on_gatekeeper_died)


## Called while the screen is black.
func fall() -> void:
	for thing in only_at_night:
		if is_instance_valid(thing):
			_offer(thing, true)
	_darken()
	var player := get_tree().get_first_node_in_group("player") as Player
	player.stowed = false
	if player.weapons.owned.is_empty():  # Started directly in the city.
		for path: String in LOADOUT:
			player.weapons.give(load(path), LOADOUT[path])
		player.abilities.learn(load("res://data/abilities/shock.tres"))


## They come a little later, so the moment itself is saved and nobody has to live through it twice.
func wake_archive() -> void:
	if archive.energized:
		return
	await get_tree().create_timer(3.5, false).timeout
	archive.energize()
	Sfx.play_ui("toll", -4.0)


func _offer(thing: Node3D, open: bool) -> void:
	thing.visible = open
	for use: Interactable in thing.find_children("*", "Interactable", true, false):
		if not (thing is MemoryVessel and (thing as MemoryVessel).decided):
			use.enabled = open
	for body: CollisionObject3D in thing.find_children("*", "StaticBody3D", true, false):
		body.collision_layer = 8 if open else 0


func _darken() -> void:
	for person: Citizen in _city.find_children("*", "Citizen", true, false):
		person.visible = false
		person.process_mode = Node.PROCESS_MODE_DISABLED
		person.interactable.enabled = false
		person.interactable.prompt = ""
	for figure in watchers:
		figure.visible = false
	var organ := _city.get_node_or_null("Organ") as AudioStreamPlayer3D
	if organ:
		organ.pitch_scale = 0.55
	var sky := _city.environment.environment.sky.sky_material as ShaderMaterial
	sky.set_shader_parameter("dawn", 0.0)
	City.light_windows(1.0)
	get_tree().call_group("fountains", "refresh")
	for light in _city.archive_lights:
		light.light_color = Color(1.0, 0.25, 0.12)


func _swung(index: int) -> float:
	return deg_to_rad(100.0 if index == 0 else -100.0)


func _on_crown_zone() -> void:
	if _city.stage != City.Stage.ALLEY or gate.energized or not is_instance_valid(gatekeeper):
		return
	gate.energize()
	Sfx.play_ui("toll", -2.0)
	Events.subtitle_requested.emit("DER TRÄGER", "Nur für Leichte. Du bist nicht leicht.", 4.5)
	Events.boss_appeared.emit(gatekeeper)
	get_tree().create_timer(5.5, false).timeout.connect(func() -> void:
		Events.notice_requested.emit("Vorne Eisen, hinten Glas. Weich seinem Ansturm vor einer Mauer aus."))


func _on_gatekeeper_died(_damage: Damage) -> void:
	_city.call("_advance", City.Stage.OPEN)
	Sfx.play_at("blast_door", wings[0].global_position, 0.0)
	var tween := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for i in wings.size():
		tween.tween_property(wings[i], "rotation:y", _swung(i), 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _leave() -> void:
	if _city.stage == City.Stage.OPEN and not _leaving:
		_leaving = true
		Events.travel_requested.emit(CROWN)
