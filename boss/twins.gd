class_name Twins
extends Node3D
## Lyra, "die Feder", and Lucan, "der Anker". They circle around the player on opposite sides. One voice lifts, the
## other slams down; nothing touches them, except the voice of the other. When one dies, the other falls silent forever.

signal silenced

enum Phase { ASLEEP, INTRO, REST, WARN, SONG, DONE }

const REACH := 34.0  ## Nobody is sung at from further away.
const OPEN_SECONDS := 5.0
const LINES := {
	"lyra": ["Komm, sei leicht. Leichte haben keine Mutter.", "Hörst du? Es tut gar nicht weh. Mir tut nie etwas weh.", "Treib. Treib einfach davon."],
	"lucan": ["Du hast Bruno sterben lassen. Du hast es gewusst.", "Du bist müde. Seit neunzehn Jahren bist du müde.", "Knie dich hin. Knie dich hin. Knie dich hin."]}

@export var lyra: Vaelmont
@export var lucan: Vaelmont
@export var orbit := Vector2(6.0, 6.0)
@export var helpers: PowerCircuit

var phase := Phase.ASLEEP
var bar := Health.new()  ## What the screen shows: the weaker of the two.

var _time := 0.0
var _angle := 0.0
var _turn := 0  ## Whose song is next.
var _songs := 0
var _aim := Vector3.FORWARD
var _open := {}
var _lift_follow := -1.0
var _player: Player
var _hinted := false


func _ready() -> void:
	bar.name = "Bar"
	bar.maximum = lyra.toughness
	add_child(bar)
	for twin: Vaelmont in [lyra, lucan]:
		_open[twin] = 0.0
		twin.show_up(phase == Phase.DONE and twin == lucan)
		twin.health.died.connect(_on_died.bind(twin))
	_place(0.0)
	if phase == Phase.DONE:
		_quiet(lucan)


func begin(player: Player) -> void:
	if phase != Phase.ASLEEP:
		return
	_player = player
	phase = Phase.INTRO
	_time = 0.0
	add_to_group("duel")
	for twin: Vaelmont in [lyra, lucan]:
		twin.show_up(true)
		twin.float_height = 1.1 if twin == lyra else 0.0
		Fx.vapour(twin.chest(), Vector3.UP, 80)
	Sfx.play_at("light_voice", lyra.global_position, 2.0)
	lyra.speak("Da ist er ja. Unser kleiner Vetter vom Boden. Lucan, er riecht nach Holz.", 4.8)
	Events.boss_appeared.emit("LYRA, DIE FEDER, UND LUCAN, DER ANKER", bar)
	await get_tree().create_timer(5.0, false).timeout
	if phase != Phase.DONE:
		lucan.speak("Nur für Leichte. Und du trägst so schwer. So schwer. So schwer.", 4.5)


func _physics_process(delta: float) -> void:
	if phase in [Phase.ASLEEP, Phase.DONE]:
		return
	_time += delta
	_place(delta)
	bar.current = minf(lyra.health.current, lucan.health.current)
	for twin: Vaelmont in _open:
		_open[twin] -= delta
		var open: bool = _open[twin] > 0.0
		if twin.vulnerable and not open:
			Fx.shock_ring(twin.global_position + Vector3.UP * 0.1, 2.0, 0.4, _tint(twin))
		twin.vulnerable = open
		twin.act = "cower" if open else "idle"
		twin.float_height = 0.0 if open or twin == lucan else 1.1
	if _lift_follow > 0.0:
		_lift_follow -= delta
		if _lift_follow <= 0.0 and not _player.is_dead():
			var slam := Damage.new(26.0, Damage.Type.PHYSICAL, lucan)
			Sfx.play_at("slam", lucan.global_position, 2.0)
			lucan.speak("Runter.", 1.4)
			_player.smash_down(slam)
	var pause := Settings.rules().enemy_pause
	match phase:
		Phase.INTRO:
			if _time > 6.5:
				_next(Phase.REST)
		Phase.REST:
			var near := _player.global_position.distance_to(global_position) < REACH and not _player.is_dead()
			if near and _time > 1.5 * pause and not _singer().vulnerable:
				_next(Phase.WARN)
				_warn()
			elif near and _time > 1.5 * pause:
				_turn += 1  # Whoever lies on the ground cannot sing.
		Phase.WARN:
			var singer := _singer()
			var warn := 1.25 * pause
			if singer.vulnerable:
				_next(Phase.REST)
			elif _time < warn - 0.35:
				_aim = _player.global_position - singer.global_position
				_aim.y = 0.0
				_aim = _aim.normalized() if _aim.length() > 0.1 else -singer.global_basis.z
			elif _time > warn:
				_next(Phase.SONG)
				_sing()
		Phase.SONG:
			if _time > 1.3:
				_turn += 1
				_next(Phase.REST)


func _next(to: Phase) -> void:
	phase = to
	_time = 0.0


func _singer() -> Vaelmont:
	return lyra if _turn % 2 == 0 else lucan


func _other(twin: Vaelmont) -> Vaelmont:
	return lucan if twin == lyra else lyra


func _tint(twin: Vaelmont) -> Color:
	return Color(1.0, 0.82, 0.45) if twin == lyra else Color(0.35, 0.5, 1.0)


func _warn() -> void:
	var singer := _singer()
	Sfx.play_at("light_voice" if singer == lyra else "whisper", singer.mouth(), 5.0)
	Fx.shock_ring(singer.global_position + Vector3.UP * 0.1, 2.6, 1.0, _tint(singer))
	if _songs % 2 == 0 or _songs < 2:
		var lines: Array = LINES["lyra" if singer == lyra else "lucan"]
		singer.speak(lines[(_songs / 2) % lines.size()], 3.2)
	if _songs == 1 and not _hinted:
		_hinted = true
		Events.notice_requested.emit("Nichts trifft sie, außer der Stimme des anderen. Stell dich zwischen sie und weich aus.")
	_songs += 1


func _sing() -> void:
	var singer := _singer()
	var wave := VoiceWave.sing(get_parent(), singer, _other(singer), _player, _aim, _tint(singer))
	Sfx.play_at("memory" if singer == lyra else "bearer_voice", singer.mouth(), 2.0)
	wave.struck.connect(_on_struck.bind(singer))


func _on_struck(who: Node3D, singer: Vaelmont) -> void:
	if phase == Phase.DONE:
		return
	if who == _player:
		_player.view.add_trauma(0.5)
		if singer == lyra:
			_player.drift(8.5, 1.8, 0.35)
			_lift_follow = 1.0 if not lucan.vulnerable else -1.0
		else:
			_player.press(2.2)
			var weight := Damage.new(16.0, Damage.Type.PHYSICAL, singer)
			_player.health.take(weight)
		return
	var twin := who as Vaelmont
	_open[twin] = OPEN_SECONDS
	Sfx.play_at("porcelain_break", twin.chest(), 4.0)
	Fx.vapour(twin.chest(), Vector3.UP, 50)
	Fx.shock_ring(twin.global_position + Vector3.UP * 0.1, 3.0, 0.5, _tint(singer))
	twin.speak("Lyra! Nicht zu mir! Nicht zu mir!" if twin == lucan else "Lucan? Ich ... was ist das? Ist das Angst?", 3.0)


## Opposite each other, slowly around the square.
func _place(delta: float) -> void:
	var still := lyra.vulnerable or lucan.vulnerable or phase in [Phase.WARN, Phase.SONG]
	_angle += delta * (0.0 if still else 0.35)
	var a := _angle + PI * 0.25
	for twin: Vaelmont in [lyra, lucan]:
		var s := 1.0 if twin == lyra else -1.0
		twin.global_position = global_position + Vector3(cos(a) * orbit.x, 0, sin(a) * orbit.y) * s
		if _player and not twin.silent:
			twin.turn_to(_player.global_position, delta)
	if helpers and not helpers.energized and bar.is_inside_tree() and phase != Phase.ASLEEP and bar.current < bar.maximum * 0.5:
		helpers.energize()
		Sfx.play_ui("toll", -6.0)


func _on_died(_damage: Damage, dead: Vaelmont) -> void:
	if phase == Phase.DONE:
		return
	phase = Phase.DONE
	bar.current = 0.0
	remove_from_group("duel")
	var other := _other(dead)
	for box: Hitbox in dead.find_children("*", "Hitbox", true, false):
		box.set_deferred("collision_layer", 0)
	Sfx.play_ui("porcelain_break", 2.0)
	Fx.vapour(dead.chest(), Vector3.UP, 120)
	dead.vulnerable = false
	dead.silent = true
	# She drifts away like everybody she ever sang to; he goes the other way.
	dead.act = "idle" if dead == lyra else "cower"
	dead.set_physics_process(false)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(dead, "position:y", dead.position.y + (30.0 if dead == lyra else -2.4), 9.0 if dead == lyra else 4.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(dead.show_up.bind(false))
	_quiet(other)
	silenced.emit()


func _quiet(other: Vaelmont) -> void:
	other.vulnerable = false
	other.silent = true
	other.act = "cower"
	other.float_height = 0.0
	for box: Hitbox in other.find_children("*", "Hitbox", true, false):
		box.set_deferred("collision_layer", 0)


func save_state() -> Variant:
	return phase == Phase.DONE


func load_state(state: Variant) -> void:
	phase = Phase.DONE if state else Phase.ASLEEP
