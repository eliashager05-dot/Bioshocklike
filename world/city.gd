class_name City
extends Node3D
## Level script of Aurelia: the errand through avenue, gardens and archive, the bell, and the mood of each district.
## Once the player remembers, night falls and the way back is a fight (world/city_night.gd).

enum Stage { ARRIVED, MASKED, GARDENS, RIDE, ARCHIVE, REVEALED, RETURN, ALLEY, OPEN }

const GOALS: Array[String] = [
	"Finde deine Mutter. Ohne Abendgesicht lässt man dich nicht weiter: »Gesichter nach Maß«, linke Seite der Allee.",
	"Geh über die Brücke in die Hängenden Gärten.",
	"Erreiche die Seilbahn hinter dem Palmenhaus. Laut Waage bist du 25 zu schwer.",
	"Fahr mit der Seilbahn zum Archiv.",
	"Finde heraus, was im Archiv unter Nummer sieben liegt.",
	"Sie kommen dich wiegen. Schlag dich zur Seilbahn durch.",
	"Zurück durch die Gärten, über die Brücke, zur Allee.",
	"Das Tor zur Krone liegt am östlichen Ende der Allee.",
	"Der Weg zur Krone ist frei.",
]
const BELL_SECONDS := 9.0
const BELL_EVERY := 170.0
## Air of the districts: fog colour, fog density, ambient light, sun.
const MOODS := {
	"avenue": [Color(0.84, 0.76, 0.76), 0.0002, 0.7, 4.0],
	"gardens": [Color(0.86, 0.79, 0.66), 0.0004, 0.72, 3.8],
	"archive": [Color(0.6, 0.52, 0.72), 0.0006, 0.5, 1.8],
}

const NIGHT := {
	"avenue": [Color(0.16, 0.1, 0.2), 0.0016, 0.42, 0.22],
	"gardens": [Color(0.1, 0.12, 0.2), 0.0024, 0.4, 0.2],
	"archive": [Color(0.22, 0.08, 0.1), 0.0014, 0.3, 0.15],
}

@export var spawn: Marker3D
@export var environment: WorldEnvironment
@export var sun: DirectionalLight3D
@export var faces: Array[Interactable] = []  ## The evening faces on the mask maker's counter.
@export var mask_maker: Citizen
@export var guard: Citizen
@export var barrier: AnimatableBody3D
@export var bridge_zone: RoomZone
@export var garden_zone: RoomZone
@export var pan: BalancePan
@export var car: CableCar
@export var machine: RetrievalMachine
@export var weeper: Citizen  ## The man who still remembers. After the bell only his shoes are left.
@export var weeper_shoes: Node3D
@export var archive_lights: Array[Light3D] = []
@export var hall: AABB  ## Inside of the archive.
@export var night: CityNight
@export var rising: RisingCity
@export var tracks: Array[AudioStreamPlayer] = []  ## Ambience of avenue, gardens, archive.

var stage := Stage.ARRIVED
var bell_left := 0.0

var _player: Player
var _next_bell := 75.0
var _face := 0.0
var _taken := false  ## The weeper has been collected.
var _bell_rung := false
var _busy := false


## Lamps behind the windows of every house. The materials are shared by all levels, so each level sets them.
static func light_windows(share: float) -> void:
	for name: String in ["glazing", "glazing_lit"]:
		(load("res://assets/materials/%s.tres" % name) as ShaderMaterial).set_shader_parameter("night", share)


func _ready() -> void:
	light_windows(0.0)
	Citizen.player_masked = stage >= Stage.MASKED and stage < Stage.REVEALED
	for face in faces:
		face.interacted.connect(_on_face.bind(face))
		_offer(face, stage == Stage.ARRIVED)
	bridge_zone.player_entered.connect(_on_bridge)
	garden_zone.player_entered.connect(func() -> void:
		if stage == Stage.MASKED:
			_advance(Stage.GARDENS))
	pan.balanced.connect(_on_balanced)
	car.arrived.connect(_on_arrived)
	machine.touched.connect(_on_vessel)
	if stage >= Stage.REVEALED:
		machine.vessel_use.enabled = false
		machine.vessel_use.prompt = ""
	if stage >= Stage.GARDENS:
		barrier.rotation.z = _raised()
	weeper_shoes.visible = _taken
	if _taken:
		weeper.queue_free()
	for track in tracks:
		track.volume_db = -60.0
		track.play()


## Called by the main scene once the player stands in the level.
func adopt(player: Player) -> void:
	_player = player
	player.stowed = stage < Stage.REVEALED
	player.view.camera.far = 9000.0
	_face = 1.0 if Citizen.player_masked else 0.0
	Events.mask_changed.emit(_face, 0.0)
	Events.objective_changed.emit(GOALS[stage])
	night.meet(player)
	rising.settle(player.progress.risen)
	if stage == Stage.ARRIVED:
		SaveGame.request()
		await get_tree().create_timer(3.0, false).timeout
		Events.title_requested.emit("ABENDALLEE", "Irgendwo in dieser Stadt ist deine Mutter.")


func _exit_tree() -> void:
	Citizen.player_masked = false
	Events.mask_changed.emit(0.0, 0.0)
	Events.objective_changed.emit("")


func _process(delta: float) -> void:
	if _player == null:
		return
	_breathe(delta)
	_next_bell -= delta
	if _next_bell <= 0.0 and not _busy and stage < Stage.REVEALED and not car.riding:
		toll()
	bell_left -= delta
	if _bell_rung and not _taken and bell_left <= 0.0 and not _sees(weeper):
		_take_weeper()


# --- the bell -----------------------------------------------------------------------------------

## Everyone stops, bows towards the ground and goes on as if nothing had happened.
func toll() -> void:
	_next_bell = BELL_EVERY
	bell_left = BELL_SECONDS
	_bell_rung = true
	Sfx.play_ui("toll", 0.0)
	Events.bell_tolled.emit(BELL_SECONDS)


func _take_weeper() -> void:
	_taken = true
	weeper_shoes.visible = true
	weeper.queue_free()


func _sees(node: Node3D) -> bool:
	var way := node.global_position + Vector3.UP - _player.view.camera.global_position
	return way.length() < 60.0 and way.normalized().dot(_player.view.forward()) > 0.4


# --- the errand ---------------------------------------------------------------------------------

func _advance(next: Stage) -> void:
	stage = next
	Events.objective_changed.emit(GOALS[stage])
	SaveGame.request()


func _offer(face: Interactable, open: bool) -> void:
	face.enabled = open
	if not open:
		face.prompt = ""


func _on_face(_actor: Node3D, chosen: Interactable) -> void:
	if _busy or stage != Stage.ARRIVED:
		return
	_busy = true
	for face in faces:
		_offer(face, false)
	(chosen.get_parent().get_parent() as Node3D).visible = false
	_player.controls_locked = true
	Sfx.play_ui("porcelain", -2.0)
	Events.fade_requested.emit(1.0, 0.7)
	await get_tree().create_timer(1.3, false).timeout
	Events.subtitle_requested.emit(mask_maker.speaker, "Nicht atmen. ... So. Jetzt wieder.", 3.5)
	Citizen.player_masked = true
	_face = 1.0
	Events.mask_changed.emit(1.0, 0.0)
	await get_tree().create_timer(2.4, false).timeout
	Events.fade_requested.emit(0.0, 1.6)
	_player.controls_locked = false
	await get_tree().create_timer(1.8, false).timeout
	Events.subtitle_requested.emit(mask_maker.speaker, "Es passt. Ich musste nichts ändern. Seltsam, nicht wahr?", 5.0)
	_busy = false
	_advance(Stage.MASKED)
	_next_bell = minf(_next_bell, 14.0)


func _raised() -> float:
	return deg_to_rad(84.0)


func _on_bridge() -> void:
	if stage == Stage.RETURN:
		_advance(Stage.ALLEY)
		night.avenue.energize()
		return
	if stage == Stage.ARRIVED:
		Events.subtitle_requested.emit(guard.speaker, "Ohne Gesicht? Hier? Es sind Kinder auf der Straße. Bitte, gehen Sie zur Maskenmacherin.", 5.0)
		Sfx.play_at("citizen_voice", guard.global_position + Vector3.UP * 1.6, -4.0)
	elif stage == Stage.MASKED and is_zero_approx(barrier.rotation.z):
		Events.subtitle_requested.emit(guard.speaker, "Guten Abend. Ein schönes Gesicht. Ganz die Familie.", 4.5)
		Sfx.play_at("lever", barrier.global_position, -4.0)
		create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(barrier, "rotation:z", _raised(), 1.8) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _on_balanced() -> void:
	car.allow(true)
	if stage < Stage.RIDE:
		_advance(Stage.RIDE)
	Events.subtitle_requested.emit("SEILBAHN", "Ausgeglichen. Bitte steigen Sie ein. Die Erinnerungen fahren nicht mit.", 5.0)
	Sfx.play_ui("chime", -10.0)


func _on_arrived(far_end: bool) -> void:
	if not far_end and stage == Stage.REVEALED:
		_advance(Stage.RETURN)
		night.gardens.energize()
	if far_end and stage < Stage.ARCHIVE:
		_advance(Stage.ARCHIVE)
		Events.title_requested.emit("DAS ARCHIV", "Nichts geht verloren. Es wird nur schwerer.")


## The end of the errand: number seven is the player, and the heart of the city is his mother.
func _on_vessel() -> void:
	if stage != Stage.ARCHIVE or _busy:
		return
	_busy = true
	machine.vessel_use.enabled = false
	machine.vessel_use.prompt = ""
	_player.controls_locked = true
	Sfx.play_ui("vessel_open", 2.0)
	Fx.vapour(machine.vessel.global_position, Vector3.UP, 80)
	for track in tracks:
		create_tween().tween_property(track, "volume_db", -60.0, 1.0)
	_player.view.add_trauma(0.7)
	Events.fade_requested.emit(0.93, 2.0)
	Sfx.play_ui("memory", 0.0)
	await get_tree().create_timer(2.4, false).timeout
	for line: Array in [
			["DEINE MUTTER", "Schlaf, Elian. Die Tassen schweben schon wieder. Das bist du, nicht ich.", 5.5],
			["DEINE MUTTER", "Morgen setzen sie mich in das Glas, und die Stadt hängt an mir. Und dich legen sie in ein Haus am Berg, bis du reif bist.", 7.5],
			["DEINE MUTTER", "Ysolde nennt dich Nummer sieben. Sie sagt, du könntest sie hundert Jahre tragen. Sie hat dabei gelächelt.", 7.0],
			["DEINE MUTTER", "Falls du das je hörst: Du bist kein Ersatz. Du bist mein Sohn. Und jetzt lauf.", 6.0]]:
		Events.subtitle_requested.emit(line[0], line[1], line[2])
		await get_tree().create_timer(line[2] + 0.4, false).timeout
	stage = Stage.REVEALED
	night.fall()
	Citizen.player_masked = false
	for light in archive_lights:
		light.light_color = Color(1.0, 0.25, 0.12)
	Sfx.play_ui("porcelain_break", 2.0)
	Events.fade_requested.emit(0.0, 1.2)
	create_tween().tween_method(func(t: float) -> void: Events.mask_changed.emit(1.0 - smoothstep(0.6, 1.0, t), smoothstep(0.0, 0.25, t)), 0.0, 1.0, 5.0)
	_player.view.add_trauma(0.9)
	_player.controls_locked = false
	toll()
	Events.subtitle_requested.emit("ARCHIV", "Nummer sieben ist erwacht. Bitte bleiben Sie, wo Sie sind. Die Familie kommt.", 6.0)
	await get_tree().create_timer(5.0, false).timeout
	Events.title_requested.emit("NUMMER SIEBEN", "Deine Mutter trägt die Stadt. Du bist als Nächster dran.")
	Events.objective_changed.emit(GOALS[stage])
	_busy = false
	SaveGame.request()
	night.wake_archive()


# --- mood ---------------------------------------------------------------------------------------

func district() -> String:
	var z := _player.global_position.z
	return "avenue" if z > -56.0 else ("gardens" if z > -190.0 else "archive")


func _breathe(delta: float) -> void:
	var here := district()
	var mood: Array = MOODS[here] if stage < Stage.REVEALED else NIGHT[here]
	var e := environment.environment
	var inside := hall.has_point(_player.global_position)
	var k := 1.0 - exp(-0.7 * delta)
	e.fog_light_color = e.fog_light_color.lerp(mood[0], k)
	e.fog_density = lerpf(e.fog_density, mood[1], k)
	e.ambient_light_energy = lerpf(e.ambient_light_energy, 0.34 if inside and stage < Stage.REVEALED else mood[2], 1.0 - exp(-2.0 * delta))
	sun.light_energy = lerpf(sun.light_energy, mood[3], k)
	e.sdfgi_energy = lerpf(e.sdfgi_energy, 1.5 if inside else (3.7 if here == "avenue" else 2.6), k)
	# Daylight takes strong colours; dark rooms and the night would drown in them.
	var bright := stage < Stage.REVEALED and not inside
	e.adjustment_contrast = lerpf(e.adjustment_contrast, 1.1 if bright else 1.0, k)
	e.adjustment_saturation = lerpf(e.adjustment_saturation, 1.2 if bright else 1.05, k)
	if _busy:
		return
	var quiet := -16.0 if bell_left > 0.0 else -8.0 * night.music.heat
	for i in tracks.size():
		var wish: float = -11.0 + quiet if MOODS.keys()[i] == here else -60.0
		tracks[i].volume_db = move_toward(tracks[i].volume_db, wish, delta * (18.0 if wish > -40.0 else 9.0))


func save_state() -> Variant:
	return {"stage": stage, "taken": _taken, "rung": _bell_rung}


func load_state(state: Variant) -> void:
	stage = state.stage
	_taken = state.taken
	_bell_rung = state.rung
