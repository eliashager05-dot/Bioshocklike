class_name Crown
extends Node3D
## Level script of the Crown: the works that need every ability, Lady Ysolde on her chair, Cassian, and the decision.

enum Stage { FOYER, TRIAL, VERDICT, OVER, GUARD }  ## GUARD lies between TRIAL and VERDICT; saves rely on the numbers.

const GOALS: Array[String] = [
	"Setz das Uhrwerk der Krone in Gang. Eis, Strom und Gewicht halten das Tor.",
	"Ysolde sitzt vor der Herzkammer. Bring ihre eigene Krone über ihr zum Einsturz.",
	"Sprich mit Cassian und entscheide am Hauptventil.",
	"",
	"Ihre Wachen stürmen den Saal. Lass sie spüren, was Last bedeutet.",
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
@export var support: Array[PowerCircuit] = []  ## Helpers called by Ysolde.
@export var guard: PowerCircuit  ## The last of the family's guard, once she is gone.
@export var guards: Array[Enemy] = []
@export var ysolde: Ysolde
@export var boss: Enemy  ## The First Bearer, who carries what Ysolde tells her to.
@export var hall_zone: RoomZone
@export var cassian: Citizen
@export var valve: Interactable
@export var heart: Array[Light3D] = []  ## Light of the great vessel.
@export var spares: Dictionary[String, Pickup] = {}  ## Vessels for whoever arrives without an ability.
@export var friends: Dictionary[String, Node3D] = {}  ## Shown if their memory was given back.
@export var track: AudioStreamPlayer
@export var music: CombatMusic
@export var rising: RisingCity

var stage := Stage.FOYER

var _player: Player
var _ending := false
var _time := 0.0


func _ready() -> void:
	pan.balanced.connect(weight.energize)
	spark.energized_changed.connect(_on_spark)
	hall_zone.player_entered.connect(_on_hall)
	valve.interacted.connect(_on_valve)
	cassian.visible = stage == Stage.VERDICT
	cassian.process_mode = Node.PROCESS_MODE_INHERIT if cassian.visible else Node.PROCESS_MODE_DISABLED
	valve.enabled = stage == Stage.VERDICT
	for circuit: PowerCircuit in [supply, spark, weight]:
		circuit.energized_changed.connect(func(_on: bool) -> void: SaveGame.request())
	ysolde.lost_anchor.connect(_on_anchor)
	ysolde.crushed.connect(_on_crushed)
	if stage in [Stage.GUARD, Stage.VERDICT]:
		ysolde.already_fallen()
	elif stage == Stage.TRIAL:
		ysolde.begin.call_deferred()
	track.play()


func adopt(player: Player) -> void:
	_player = player
	player.stowed = false
	player.view.camera.far = 9000.0
	if player.weapons.owned.is_empty():  # Started directly up here.
		for path: String in LOADOUT:
			player.weapons.give(load(path), LOADOUT[path])
		for ability: String in ["will", "telekinesis"]:
			player.abilities.learn(load("res://data/abilities/%s.tres" % ability))
		player.progress.gain(12)
	for ability: String in ["ward", "feather", "anchor"] + (["weight"] if stage in [Stage.GUARD, Stage.VERDICT] else []):  # Older saves never met the family.
		if not player.abilities.owned.has(load("res://data/abilities/%s.tres" % ability)):
			player.abilities.learn(load("res://data/abilities/%s.tres" % ability))
	rising.settle(player.progress.risen)
	for ability in NEEDED:
		var spare: Pickup = spares[ability] if is_instance_valid(spares.get(ability)) else null
		if spare and player.abilities.owned.has(spare.ability):
			spare.queue_free()
	for person: String in friends:
		_show_friend(friends[person], person in player.progress.returned)
	Events.objective_changed.emit(GOALS[stage])
	if stage == Stage.GUARD and not guard.energized:
		_storm.call_deferred()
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
		boss.senses.alert(_player.global_position)  # She always knows where the weight is.
		if boss.state_name in [&"patrol", &"investigate", &"search"]:
			boss.change_state(&"chase")
	if stage == Stage.GUARD and guard.energized and not _ending and not guards.any(func(e: Variant) -> bool: return is_instance_valid(e) and not (e as Enemy).is_dead()):
		_ending = true
		_verdict()
	track.volume_db = -10.0 - 14.0 * music.heat
	var beat := pow(0.5 + 0.5 * sin(_time * 1.3), 3.0)
	for light in heart:
		light.light_energy = 3.0 + 2.2 * beat


func _on_spark(_on: bool) -> void:
	ambush.energize()
	await get_tree().create_timer(1.5, false).timeout
	Events.subtitle_requested.emit("CASSIAN", "Hier ist Cassian. Du hast das Werk geweckt, das hört die ganze Stadt. Ysolde auch. Beeil dich.", 5.0)


func _on_hall() -> void:
	if stage != Stage.FOYER:
		return
	stage = Stage.TRIAL
	trial.energize()
	Events.objective_changed.emit(GOALS[stage])
	Sfx.play_ui("toll", -2.0)
	ysolde.begin()
	await get_tree().create_timer(6.0, false).timeout
	if stage == Stage.TRIAL and is_instance_valid(boss) and not boss.is_dead():
		Events.subtitle_requested.emit("DIE ERSTE TRÄGERIN", "Ich habe den Tisch gehalten, als er fliegen wollte. Ich halte alles. Seit damals.", 5.0)


## The more of her crown gives way, the more of the others come.
func _on_anchor(left: int) -> void:
	support[2 - left].energize()
	Sfx.play_ui("toll", -6.0)


## Her own power has pulled the crown down on her. What she could do now belongs to the player.
func _on_crushed() -> void:
	stage = Stage.GUARD
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):  # Nobody is left to hold them here.
		if not enemy.dormant and not enemy.is_dead():
			Damage.new(9999.0, Damage.Type.FIRE, null).apply_to(enemy)
	await get_tree().create_timer(3.5, false).timeout
	_player.abilities.learn(load("res://data/abilities/weight.tres"))
	Sfx.play_ui("memory", -2.0)
	Events.title_requested.emit("LAST", "[Rechtsklick] Zerquetsche den ganzen Raum.")
	_player.progress.rise(5)
	SaveGame.request()
	await get_tree().create_timer(4.5, false).timeout
	_storm()


func _storm() -> void:
	guard.energize()
	Sfx.play_ui("toll", -2.0)
	Events.objective_changed.emit(GOALS[Stage.GUARD])
	Events.subtitle_requested.emit("STIMMEN IM GANG", "Die Lady ist tot! Bringt uns die Sieben, lebend!", 4.5)


func _verdict() -> void:
	stage = Stage.VERDICT
	await get_tree().create_timer(3.0, false).timeout
	Fx.vapour(cassian.global_position + Vector3.UP, Vector3.UP, 90)
	cassian.visible = true
	cassian.set("_fright", 0.0)  # He only arrives now.
	cassian.process_mode = Node.PROCESS_MODE_INHERIT
	valve.enabled = true
	Sfx.play_at("chime", cassian.global_position, 0.0)
	Events.objective_changed.emit(GOALS[stage])
	Events.subtitle_requested.emit("CASSIAN", "Ich bin gesprungen. Drei Stockwerke. Fallen ist das Einzige, was ich kann. ... Du siehst aus wie sie, Elian.", 7.0)
	SaveGame.request()


func _on_valve(_actor: Node3D) -> void:
	Events.choice_requested.emit("DIE HERZKAMMER",
			"Hinter dem Glas ist deine Mutter. Neunzehn Jahre lang hat sie diese Stadt getragen. Öffnest du das Ventil, ist sie frei, und Aurelia sinkt. Oder du trittst an ihre Stelle. Du könntest die Stadt hundert Jahre tragen, und unten auf den Straßen knien sie schon.",
			PackedStringArray(["Öffnen. Ich trage sie hinunter, nicht die Stadt hinauf.", "Noch nicht.", "Ihren Platz einnehmen. Sie sollen aufsehen."]), _on_answer)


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
		_end_carry()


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
	await _say([["DEINE MUTTER", "Elian? Deine Hände. Du hast ja Schwielen an den Händen.", 5.5]])
	Events.fade_requested.emit(1.0, 4.0)
	var saved := _player.progress.returned.size()
	await _say([
		["", "Aurelia sank neun Stunden lang. Du hast sie hinuntergetragen, Handbreit um Handbreit, und niemand fiel.", 6.0],
		["", ["Die meisten weinten zum ersten Mal seit Jahren, und keiner wusste, wohin mit den Händen.",
				"Einer hatte seinen Namen schon zurück. Er ging von Tür zu Tür und zeigte den anderen, wie man das macht.",
				"Zwei hatten ihre Namen schon zurück. Sie gingen von Tür zu Tür und zeigten den anderen, wie man das macht.",
				"Die Pflaumenfrau rief einen Namen über die Allee, Quint sang falsch und laut, und in Nummer vierzehn tanzte jemand."][mini(saved, 3)], 7.0],
		["", "Am Morgen stand die Stadt schief und schwer auf der Alm unter dem Kaltenhorn, und Kinder liefen barfuß ins Gras, um es anzufassen.", 7.0],
		["DEINE MUTTER", "Hier bist du also aufgewachsen. Zeig mir, welches Dach du repariert hast.", 6.0]])
	_finish("GELANDET", "Du hättest ein Gott sein können. Du hast ein Dach repariert.")


func _end_carry() -> void:
	Sfx.play_ui("memory", -4.0)
	Events.mask_changed.emit(1.0, 0.0)
	_player.progress.rise(7)
	await _say([["CASSIAN", "Nein. Nein, nicht du. Elian, sieh mich an. Bitte, sieh mich an.", 5.0]])
	Events.fade_requested.emit(1.0, 4.0)
	var risen := _player.progress.risen
	await _say([
		["", "Deine Mutter erwachte auf dem kalten Boden und rief nach dir. Du warst nur eine Armlänge entfernt, hinter dem Glas.", 6.5],
		["", "Die Stadt stieg um %d Handbreit in einer Nacht. Dann um tausend." % risen, 5.0],
		["", "Man baute dir eine Statue auf der Abendallee. Sie trägt keine Schwielen.", 5.0],
		["DEINE STIMME", "Ich höre sie, wenn sie knien. Sie sind so leicht. Und ich bin müde. Es ist erst Dienstag.", 6.5]])
	Events.mask_changed.emit(0.0, 0.0)
	_finish("HUNDERT JAHRE", "Der nächste Gott der Familie Vaelmont.")


func _finish(title: String, subtitle: String) -> void:
	Events.title_requested.emit(title, subtitle)
	await get_tree().create_timer(10.5, false).timeout
	Events.game_finished.emit()


func save_state() -> Variant:
	return Stage.VERDICT if stage == Stage.OVER else stage  # "Continue" after an ending leads back to the decision.


func load_state(state: Variant) -> void:
	stage = state
