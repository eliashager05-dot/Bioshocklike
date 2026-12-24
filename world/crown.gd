class_name Crown
extends Node3D
## Level script of the Crown: the works that need every ability, the first Bearer, Marenholt, and the decision.

enum Stage { FOYER, TRIAL, VERDICT, OVER }

const GOALS: Array[String] = [
	"Setz das Uhrwerk der Krone in Gang. Eis, Strom und Gewicht halten das Tor.",
	"Die Erste Trägerin bewacht das große Gefäß.",
	"Sprich mit Dr. Marenholt und entscheide am Hauptventil.",
	"",
]
const NEEDED := ["shock", "fire", "telekinesis"]
const LOADOUT := {"res://data/weapons/flare_gun.tres": 6, "res://data/weapons/shotgun.tres": 14, "res://data/weapons/revolver.tres": 30}

@export var spawn: Marker3D
@export var environment: WorldEnvironment
@export var supply: PowerCircuit  ## Lever under the ice.
@export var spark: PowerCircuit  ## Relay, closed by lightning.
@export var weight: PowerCircuit  ## Scale, loaded from the high shelf.
@export var pan: BalancePan
@export var ambush: PowerCircuit
@export var trial: PowerCircuit
@export var support: Array[PowerCircuit] = []  ## Helpers called by the first Bearer.
@export var boss: Enemy
@export var hall_zone: RoomZone
@export var marenholt: Citizen
@export var valve: Interactable
@export var heart: Array[Light3D] = []  ## Light of the great vessel.
@export var spares: Dictionary[String, Pickup] = {}  ## Vessels for whoever arrives without an ability.
@export var friends: Dictionary[String, Node3D] = {}  ## Shown if their memory was given back.
@export var track: AudioStreamPlayer
@export var music: CombatMusic

var stage := Stage.FOYER

var _player: Player
var _calls := 0
var _time := 0.0


func _ready() -> void:
	pan.balanced.connect(weight.energize)
	spark.energized_changed.connect(_on_spark)
	hall_zone.player_entered.connect(_on_hall)
	valve.interacted.connect(_on_valve)
	marenholt.visible = stage == Stage.VERDICT
	marenholt.process_mode = Node.PROCESS_MODE_INHERIT if marenholt.visible else Node.PROCESS_MODE_DISABLED
	valve.enabled = stage == Stage.VERDICT
	for circuit: PowerCircuit in [supply, spark, weight]:
		circuit.energized_changed.connect(func(_on: bool) -> void: SaveGame.request())
	_watch_boss.call_deferred()
	track.play()


func _watch_boss() -> void:
	if not is_instance_valid(boss):
		return
	boss.health.died.connect(_on_boss_died)
	boss.health.changed.connect(_on_boss_hurt)
	_calls = 0 if boss.health.current > boss.health.maximum * 0.66 else (1 if boss.health.current > boss.health.maximum * 0.33 else 2)
	if stage == Stage.TRIAL:
		Events.boss_appeared.emit(boss)


func adopt(player: Player) -> void:
	_player = player
	player.stowed = false
	player.view.camera.far = 9000.0
	if player.weapons.owned.is_empty():  # Started directly up here.
		for path: String in LOADOUT:
			player.weapons.give(load(path), LOADOUT[path])
		for ability: String in ["will", "ward"]:
			player.abilities.learn(load("res://data/abilities/%s.tres" % ability))
		player.progress.gain(12)
	for ability in NEEDED:
		var spare: Pickup = spares[ability] if is_instance_valid(spares.get(ability)) else null
		if spare and player.abilities.owned.has(spare.ability):
			spare.queue_free()
	for person: String in friends:
		_show_friend(friends[person], person in player.progress.returned)
	Events.objective_changed.emit(GOALS[stage])
	if stage == Stage.FOYER and not supply.energized:
		SaveGame.request()
		await get_tree().create_timer(2.5, false).timeout
		Events.title_requested.emit("DIE KRONE", "Hier oben wiegt nichts mehr etwas.")


func _exit_tree() -> void:
	Events.objective_changed.emit("")


func _show_friend(place: Node3D, here: bool) -> void:
	if not is_instance_valid(place):
		return
	if not here:
		place.queue_free()


func _process(delta: float) -> void:
	_time += delta
	if stage == Stage.TRIAL and is_instance_valid(boss) and not boss.dormant and boss.senses.unseen_for > 1.5 and not boss.is_dead():
		boss.senses.alert(_player.global_position)  # Up here she always knows where the weight is.
		if boss.state_name in [&"patrol", &"investigate", &"search"]:
			boss.change_state(&"chase")
	track.volume_db = -10.0 - 14.0 * music.heat
	var beat := pow(0.5 + 0.5 * sin(_time * 1.3), 3.0)
	for light in heart:
		light.light_energy = 3.0 + 2.2 * beat


func _on_spark(_on: bool) -> void:
	ambush.energize()
	await get_tree().create_timer(1.5, false).timeout
	Events.subtitle_requested.emit("DR. MARENHOLT", "Sie haben das Werk geweckt. Das hört man in der ganzen Stadt. Beeilen Sie sich.", 5.0)


func _on_hall() -> void:
	if stage != Stage.FOYER:
		return
	stage = Stage.TRIAL
	trial.energize()
	Events.objective_changed.emit(GOALS[stage])
	Events.boss_appeared.emit(boss)
	Sfx.play_ui("toll", -2.0)
	Events.subtitle_requested.emit("DIE ERSTE TRÄGERIN", "Ich habe den Tisch gehalten, als er fliegen wollte. Ich halte alles. Seit damals.", 6.5)


## The weaker she gets, the more of the others come.
func _on_boss_hurt(now: float, most: float) -> void:
	if _calls < support.size() and now < most * (0.66 if _calls == 0 else 0.33) and now > 0.0:
		support[_calls].energize()
		_calls += 1
		Sfx.play_ui("toll", -6.0)
		Events.subtitle_requested.emit("DIE ERSTE TRÄGERIN", ["Helft mir tragen.", "Es ist zu schwer. Es war immer zu schwer."][_calls - 1], 4.0)


func _on_boss_died(_damage: Damage) -> void:
	stage = Stage.VERDICT
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):  # Nobody is left to hold them here.
		if enemy != boss and not enemy.dormant and not enemy.is_dead():
			Damage.new(9999.0, Damage.Type.FIRE, null).apply_to(enemy)
	await get_tree().create_timer(3.0, false).timeout
	Fx.vapour(marenholt.global_position + Vector3.UP, Vector3.UP, 90)
	marenholt.visible = true
	marenholt.process_mode = Node.PROCESS_MODE_INHERIT
	valve.enabled = true
	Sfx.play_at("chime", marenholt.global_position, 0.0)
	Events.objective_changed.emit(GOALS[stage])
	Events.subtitle_requested.emit("DR. MARENHOLT", "Elfmal habe ich Ihnen geschrieben. Elfmal sind Sie gekommen. So weit wie heute waren Sie noch nie.", 7.0)
	SaveGame.request()


func _on_valve(_actor: Node3D) -> void:
	Events.choice_requested.emit("DAS HAUPTVENTIL",
			"Hinter dem Glas liegt alles, was diese Stadt je abgegeben hat. Öffnest du es, kommt es zurück, zu allen, auf einmal, und die Stadt wird sinken. Lässt du es zu, bleibt sie oben, und es braucht nur ein weiteres Gefäß: deines.",
			PackedStringArray(["Öffnen. Jeder soll wissen, wen er verloren hat.", "Noch nicht.", "Jonas abgeben. Ein letztes Mal. Wie immer."]), _on_answer)


func _on_answer(index: int) -> void:
	if index == 1 or stage == Stage.OVER:
		return
	stage = Stage.OVER
	valve.enabled = false
	_player.controls_locked = true
	Events.objective_changed.emit("")
	if index == 0:
		_end_open()
	else:
		_end_forget()


func _say(lines: Array) -> void:
	for line: Array in lines:
		Events.subtitle_requested.emit(line[0], line[1], line[2])
		await get_tree().create_timer(line[2] + 0.4, false).timeout


func _end_open() -> void:
	Sfx.play_ui("lever", 0.0)
	Sfx.play_ui("porcelain_break", 2.0)
	_player.view.add_trauma(1.0)
	Sfx.play_ui("landing", 0.0)
	for light in heart:
		create_tween().tween_property(light, "omni_range", 60.0, 6.0)
	for i in 6:
		Fx.vapour(valve.get_parent().global_position + Vector3(randf_range(-2, 2), 1.0 + i, 0), Vector3.UP, 80)
	await _say([["DR. MARENHOLT", "Hören Sie? Das sind keine Glocken. Das sind Namen.", 5.0]])
	Events.fade_requested.emit(1.0, 4.0)
	var saved := _player.progress.returned.size()
	await _say([
		["", "Die Stadt sank neun Stunden lang. Sie sank so langsam, dass niemand fiel.", 5.5],
		["", ["Die meisten weinten zum ersten Mal seit Jahren, und keiner wusste, wohin mit den Händen.",
				"Einer hatte seinen Namen schon zurück. Er ging von Tür zu Tür und zeigte den anderen, wie man das macht.",
				"Zwei hatten ihre Namen schon zurück. Sie gingen von Tür zu Tür und zeigten den anderen, wie man das macht.",
				"Die Pflaumenfrau rief einen Namen über die Allee, Quint sang falsch und laut, und in Nummer vierzehn tanzte jemand."][mini(saved, 3)], 7.0],
		["", "Am Morgen lag Vesperine im flachen Wasser vor Triest, schief und schwer, und Kinder liefen barfuß hinaus, um es anzusehen.", 7.0],
		["DEINE STIMME", "Er hieß Jonas. Er war sieben. Er hat gelacht, bis die Welle kam.", 6.0]])
	_finish("GELANDET", "Du hast es behalten.")


func _end_forget() -> void:
	Sfx.play_ui("memory", -4.0)
	Events.mask_changed.emit(1.0, 0.0)
	await _say([["DR. MARENHOLT", "Ach. ... Ja. Natürlich. Kommen Sie, ich halte Ihren Mantel.", 5.0]])
	Events.fade_requested.emit(1.0, 4.0)
	await _say([
		["", "Der Tisch hob vom Boden ab. Dann das Haus. Dann, um eine Handbreit, die Stadt.", 5.5],
		["", "Man gab dir einen Mantel, eine Fahrkarte und einen freundlichen Rat.", 4.5],
		["", "Zwei Jahre später liegt ein Brief auf deinem Tisch. Die Unterschrift ist nur ein Buchstabe: V.", 6.0],
		["DEINE STIMME", "Kaltenhorn. Seltsam. Ich war doch noch nie in Kaltenhorn.", 5.5]])
	Events.mask_changed.emit(0.0, 0.0)
	_finish("ZWÖLFTER BESUCH", "Du hast es wieder abgegeben.")


func _finish(title: String, subtitle: String) -> void:
	Events.title_requested.emit(title, subtitle)
	await get_tree().create_timer(10.5, false).timeout
	Events.game_finished.emit()


func save_state() -> Variant:
	return mini(stage, Stage.VERDICT)  # "Continue" after an ending leads back to the decision.


func load_state(state: Variant) -> void:
	stage = state
