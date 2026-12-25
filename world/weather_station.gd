class_name WeatherStation
extends Node3D
## Level script of the Kaltenhorn weather station: ambience, power-up sequence, silo reveal.

@export var circuit: PowerCircuit
@export var pressure: PowerCircuit
@export var alarm: PowerCircuit  ## Wakes the first silo wave.
@export var launch: PowerCircuit  ## Fuse inserted: bridge lowers, second wave.
@export var blast_door: BlastDoor
@export var spawn: Marker3D
@export var silo_lights: Array[Light3D] = []
@export var reveal_zone: RoomZone
@export var snowfall: GPUParticles3D
@export var wind: AudioStreamPlayer
@export var interior_drone: AudioStreamPlayer
@export var music: AudioStreamPlayer
@export var combat_music: AudioStreamPlayer
@export var probes: Array[ReflectionProbe] = []

var _zones_inside := 0
var _revealed := false
var _lamp_hinted := false
var _ambience_tween: Tween
var _combat := 0.0
var _entered := false
var _goal := ""
var _met := false  ## The player and the screen are there.


func _ready() -> void:
	for child in find_children("*", "RoomZone"):
		var zone := child as RoomZone
		zone.player_entered.connect(_on_zone.bind(1))
		zone.player_left.connect(_on_zone.bind(-1))
	reveal_zone.player_entered.connect(_reveal)
	circuit.energized_changed.connect(_on_power)
	pressure.energized_changed.connect(_on_pressure)
	launch.energized_changed.connect(_on_launch)
	for wire: PowerCircuit in [circuit, pressure, launch]:
		wire.energized_changed.connect(func(_on: bool) -> void: SaveGame.request())
	for light in silo_lights:
		light.visible = _revealed
	if _revealed:
		alarm.energize.call_deferred()  # A save made during the reveal must not lose the first wave.
	wind.play()
	interior_drone.play()


## Called by the main scene. Elian was born with his power, he has only been told never to use it.
func adopt(player: Player) -> void:
	_met = true
	var power := load("res://data/abilities/telekinesis.tres") as Ability
	if power in player.abilities.owned:
		return
	player.abilities.learn(power)
	await get_tree().create_timer(9.0, false).timeout
	Events.subtitle_requested.emit("ELIAN", "»Heb nie etwas, ohne es anzufassen.« Bruno ist tot. Und hier sieht es keiner.", 6.0)
	await get_tree().create_timer(6.5, false).timeout
	Events.notice_requested.emit("Stoß und Zug: [Rechtsklick] Heranziehen. Noch einmal: Schleudern.")


func _physics_process(delta: float) -> void:
	var hunted := get_tree().get_nodes_in_group("enemies").any(func(e: Enemy) -> bool: return e.is_hunting())
	if _met and _goal != _errand():
		_goal = _errand()
		Events.objective_changed.emit(_goal)
	_combat = move_toward(_combat, 1.0 if hunted else 0.0, delta * (1.2 if hunted else 0.25))
	if _combat > 0.0 and not combat_music.playing:
		combat_music.play()
	elif _combat <= 0.0 and combat_music.playing:
		combat_music.stop()
	combat_music.volume_db = linear_to_db(maxf(_combat, 0.001)) - 9.0
	var camera := get_viewport().get_camera_3d()
	if camera:
		snowfall.global_position = camera.global_position + Vector3(0.0, 7.0, 0.0)


## What to do next, read from the state of the house, so it is right after loading too.
func _errand() -> String:
	if launch.energized:
		return "Geh über die Brücke in die Rakete."
	if _revealed:
		return "Zur Rakete fehlt die Brücke. Hol die Hauptsicherung aus dem Korb über dem Schacht und setz sie in den Sicherungskasten."
	if blast_door.is_open:
		return "Geh durch die offene Schleuse."
	if pressure.energized:
		return "Die Schleuse hat Druck. Öffne sie am Ende der Halle."
	if circuit.energized:
		return "Die Schleuse braucht Druck. Bring die Pumpe im Pumpenhaus hinter dem Maschinenraum in Gang."
	if _entered:
		return "Stell im Maschinenraum den Strom an. Rechts in der Halle führt hinter der Kiste ein Kriechgang hinein."
	return "Geh zu dem verlassenen Haus auf der Karte deiner Mutter."


func _on_zone(change: int) -> void:
	_zones_inside += change
	var inside := _zones_inside > 0
	_entered = _entered or inside
	if inside and not _lamp_hinted:
		_lamp_hinted = true
		Events.notice_requested.emit("[F] Handlampe")
	if _ambience_tween:
		_ambience_tween.kill()
	_ambience_tween = create_tween().set_parallel()
	_ambience_tween.tween_property(wind, "volume_db", -24.0 if inside else -7.0, 1.2)
	_ambience_tween.tween_property(wind, "pitch_scale", 0.72 if inside else 1.0, 1.2)
	_ambience_tween.tween_property(interior_drone, "volume_db", -14.0 if inside else -50.0, 2.0)


func _on_power(_on: bool) -> void:
	Sfx.play_ui("power_up", -4.0)
	# Recapture reflections once the lamps are burning.
	await get_tree().create_timer(4.0, false).timeout
	for probe in probes:
		probe.position.y += 0.001


func _reveal() -> void:
	if _revealed:
		return
	_revealed = true
	music.play()
	var tween := create_tween()
	tween.tween_interval(0.8)
	for light in silo_lights:
		tween.tween_callback(func() -> void:
			light.visible = true
			Sfx.play_at("breaker", light.global_position, 6.0, 0.03))
		tween.tween_interval(0.75)
	tween.tween_callback(alarm.energize)
	tween.tween_interval(3.0)
	tween.tween_callback(func() -> void:
		Events.title_requested.emit("DAS HAUS DER NUMMERN", "Kaltenhorn, 1931"))


func _on_pressure(_on: bool) -> void:
	Events.notice_requested.emit("Die Pumpe läuft. Die Schleuse hat wieder Druck.")
	await get_tree().create_timer(5.0, false).timeout
	Events.subtitle_requested.emit("STIMME VOR DEM TOR", "Nummer sieben? Wir haben die Pumpe gehört. Bruno hat gut auf dich aufgepasst. Zu gut.", 6.0)


func _on_launch(_on: bool) -> void:
	Events.notice_requested.emit("Die Brücke senkt sich.")
	await get_tree().create_timer(3.0, false).timeout
	Events.subtitle_requested.emit("STIMME AUS DER HALLE", "Er zieht Dinge, ohne sie anzufassen. Er ist reif. Sagt es der Lady.", 5.0)


func save_state() -> Variant:
	return _revealed


func load_state(state: Variant) -> void:
	_revealed = state
