class_name CityNight
extends Node3D
## The city after the player remembers: shutters down, lamps red, and everybody who weighs people is on the street.
## The three districts wake one after the other. Corvin waits outside the archive, the twins in front of the Crown.

const CROWN := "res://world/crown.scn"
const LOADOUT := {"res://data/weapons/revolver.tres": 18, "res://data/weapons/shotgun.tres": 8}

@export var archive: PowerCircuit
@export var gardens: PowerCircuit
@export var avenue: PowerCircuit
@export var gate: PowerCircuit  ## Helpers of the twins.
@export var iron: PowerCircuit  ## Wakes Corvin.
@export var corvin: Corvin
@export var corvin_left: Vaelmont  ## What remains of him without the iron.
@export var corvin_zone: RoomZone
@export var twins: Twins
@export var faithful: Array[Citizen] = []  ## Kneel at the roadside once the city has risen far enough.
@export var crown_zone: RoomZone  ## In front of the gate.
@export var exit_zone: RoomZone  ## Behind it.
@export var wings: Array[AnimatableBody3D] = []
@export var watchers: Array[Watcher] = []  ## Figures whose places are taken by real Weighers.
@export var only_at_night: Array[Node3D] = []
@export var music: CombatMusic

const FAITH_AT := 2  ## Hand-widths from which on people kneel.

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
	_watch_corvin.call_deferred()  # His health exists once he is ready himself.
	corvin_left.show_up.call_deferred(iron.energized and not is_instance_valid(corvin))
	corvin_zone.player_entered.connect(_on_corvin_zone)
	twins.silenced.connect(_on_twins_silenced)
	Events.city_rose.connect(func(total: int, _hands: int) -> void: _show_faithful(total))
	_show_faithful(0)
	crown_zone.player_entered.connect(_on_crown_zone)
	exit_zone.player_entered.connect(_leave)
	if _city.stage == City.Stage.OPEN:
		for i in wings.size():
			wings[i].rotation.y = _swung(i)


## Called once the player stands in the city. Saves from before the family appeared skip whoever would have been met.
func meet(player: Player) -> void:
	_show_faithful(player.progress.risen)
	if _city.stage > City.Stage.REVEALED and is_instance_valid(corvin) and not iron.energized:
		corvin.queue_free()
		iron.energized = true
		corvin_left.show_up.call_deferred(true)
		player.abilities.learn(load("res://data/abilities/ward.tres"))
	if _city.stage == City.Stage.OPEN and twins.phase != Twins.Phase.DONE:
		twins.phase = Twins.Phase.DONE
		for path: String in ["feather", "anchor"]:
			player.abilities.learn(load("res://data/abilities/%s.tres" % path))


func _show_faithful(total: int) -> void:
	var here := total >= FAITH_AT and _city.stage >= City.Stage.REVEALED
	for person in faithful:
		person.visible = here
		person.process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED
		(person.interactable.get_parent() as CollisionObject3D).collision_layer = 8 if here else 0


func _watch_corvin() -> void:
	if is_instance_valid(corvin):
		corvin.unmasked.connect(_on_corvin_beaten)
		if iron.energized and not corvin.is_dead():
			Events.boss_appeared.emit(corvin.data.title, corvin.health)
			_lock_car()


func _on_corvin_zone() -> void:
	if _city.stage != City.Stage.REVEALED or iron.energized or not is_instance_valid(corvin):
		return
	iron.energize()
	_lock_car()
	Sfx.play_ui("toll", -2.0)
	Sfx.play_at("generator", corvin.global_position, 4.0)
	Events.boss_appeared.emit(corvin.data.title, corvin.health)
	Events.objective_changed.emit("Corvin hält die Seilbahn fest. Reiß ihm die Platten ab, während er sein Eisen wirft.")
	Events.subtitle_requested.emit("CORVIN", "Die Seile sind aus Eisen, kleiner Vetter. Die Kabine fährt, wenn ich es sage. Und ich sage es nicht.", 6.0)
	await get_tree().create_timer(6.5, false).timeout
	Events.notice_requested.emit("[Rechtsklick] Stoß und Zug reißt Platten ab, solange sein Schwarm fliegt. Danach: zurückwerfen.")


func _lock_car() -> void:
	_city.car.allow(false)
	for post in _city.car.boardings:
		if not post.prompt.is_empty():
			post.prompt = "Corvin hält die Seile fest"


func _on_corvin_beaten(_at: Vector3) -> void:
	_city.car.allow(true)
	Events.objective_changed.emit(City.GOALS[_city.stage])
	await get_tree().create_timer(1.6, false).timeout
	Fx.vapour(corvin_left.global_position + Vector3.UP, Vector3.UP, 60)
	corvin_left.show_up(true)
	Events.subtitle_requested.emit("CORVIN", "Nicht ansehen. Bitte. Ich war nie größer als das hier.", 5.0)
	_gain(["ward"], "EISEN", "Corvins Kraft gehört jetzt dir. [Rechtsklick] Trümmer kreisen um dich.", 2)


## The player takes over a facet of the family's power, and the city feels it.
func _gain(names: Array, title: String, line: String, hands: int) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	await get_tree().create_timer(4.0, false).timeout
	for ability: String in names:
		player.abilities.learn(load("res://data/abilities/%s.tres" % ability))
	Sfx.play_ui("memory", -2.0)
	Events.title_requested.emit(title, line)
	player.progress.rise(hands)
	SaveGame.request()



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
		if person is Vaelmont or person in faithful:
			continue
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
	if _city.stage != City.Stage.ALLEY or twins.phase != Twins.Phase.ASLEEP:
		return
	Sfx.play_ui("toll", -2.0)
	twins.begin(get_tree().get_first_node_in_group("player") as Player)
	Events.objective_changed.emit("Lyra hebt dich hoch, Lucan schmettert dich hinunter. Lenke ihre Stimmen gegeneinander.")


func _on_twins_silenced() -> void:
	_gain(["feather", "anchor"], "FEDER UND ANKER", "[Q] wechselt. Feder trägt dich weit, Anker nagelt Gegner fest.", 3)
	_city.call("_advance", City.Stage.OPEN)
	Sfx.play_at("blast_door", wings[0].global_position, 0.0)
	var tween := create_tween().set_parallel().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for i in wings.size():
		tween.tween_property(wings[i], "rotation:y", _swung(i), 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _leave() -> void:
	if _city.stage == City.Stage.OPEN and not _leaving:
		_leaving = true
		Events.travel_requested.emit(CROWN)
