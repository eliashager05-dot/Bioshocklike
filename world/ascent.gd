class_name Ascent
extends Node3D
## Level script of the journey: rocket cabin, launch, storm, first sight of Aurelia, arrival.
## The cabin never moves. Everything outside does, so the player can look and act freely inside it.

enum Phase { GROUND, COUNTDOWN, CLIMB, HEAVY, BREAKTHROUGH, GLIDE, DOCKED, CITY }

const CLOUD_BASE := 330.0  ## Altitude where the rocket enters the storm.
const GLIDE_SECONDS := 46.0
const HATCH_OPEN := -106.0  ## Further round, the lower corner of the curved door would come through the wall.
const CITY := "res://world/city.scn"

@export var spawn: Marker3D
@export var seat: Marker3D
@export var seat_use: Interactable
@export var gyro: RocketControl
@export var valve: RocketControl
@export var dome_lever: RocketControl
@export var ignition: RocketControl
@export var ballast: RocketControl
@export var hatch: AnimatableBody3D
@export var hatch_use: Interactable
@export var hatch_block: CollisionShape3D  ## Keeps the player inside until the rocket has docked.
@export var silo: Node3D
@export var dome: Array[Node3D] = []  ## The two leaves of the silo roof.
@export var night: Node3D  ## Mountains and snowfall around the station.
@export var city: Node3D
@export var clouds: MeshInstance3D
@export var rush: MeshInstance3D  ## Cloud racing past the windows.
@export var streaks: GPUParticles3D
@export var steam: GPUParticles3D
@export var exhaust: Light3D
@export var lamp: Light3D
@export var alarms: Array[Light3D] = []
@export var gauges: Array[Node3D] = []  ## Needles: altitude, thrust, weight.
@export var moon: DirectionalLight3D
@export var sun: DirectionalLight3D
@export var bolt: DirectionalLight3D
@export var environment: WorldEnvironment
@export var gate_zone: RoomZone
@export var exit_zone: RoomZone  ## Behind the gate: leads into the city.
@export var grille: AnimatableBody3D
@export var scale_needle: Node3D
@export var music: AudioStreamPlayer
@export var engine: AudioStreamPlayer
@export var wind: AudioStreamPlayer
@export var ambience: AudioStreamPlayer

var phase := Phase.GROUND
var altitude := 0.0
var speed := 0.0

var _player: Player
var _clock := 0.0
var _rumble := 0.0
var _thrust := 0.0
var _murk := 0.0  ## How deep inside the clouds: 0 clear, 1 blind.
var _dawn := 0.0  ## 0 winter night, 1 endless evening.
var _weight := 0.35
var _alarm := false
var _next_bolt := 3.0
var _flash := 0.0
var _goal := ""
var _arrived := false
var _weighed := false
var _sky: ShaderMaterial
var _cloud: ShaderMaterial
var _rush: ShaderMaterial
var _glide_from := Vector3(-620.0, 300.0, -2300.0)


func _ready() -> void:
	City.light_windows(0.0)
	_sky = environment.environment.sky.sky_material
	_cloud = clouds.get_surface_override_material(0)
	_rush = rush.get_surface_override_material(0)
	seat_use.interacted.connect(_on_seat)
	hatch_use.interacted.connect(_on_hatch)
	gyro.used.connect(_on_checked)
	valve.used.connect(_on_checked)
	dome_lever.used.connect(_on_dome)
	ignition.used.connect(_on_ignition)
	ballast.used.connect(_on_ballast)
	gate_zone.player_entered.connect(_on_gate)
	exit_zone.player_entered.connect(func() -> void:
		if _weighed:
			Events.travel_requested.emit(CITY))
	ignition.interactable.enabled = false
	ballast.interactable.enabled = false
	seat_use.enabled = false
	hatch_use.enabled = false
	hatch_use.prompt = "Luke: VERRIEGELT"
	seat_use.prompt = "Sitz (erst Startprüfung abschließen)"
	wind.play()
	if _arrived:
		_settle()
	else:
		city.visible = false
		clouds.visible = false
		_greet()
	_present(0.0)


## Called by the main scene once the player stands in the level.
func adopt(player: Player) -> void:
	_player = player
	player.stowed = true
	player.view.camera.far = 9000.0
	if phase == Phase.GROUND:
		SaveGame.request()


func _process(delta: float) -> void:
	_clock += delta
	if _player and _goal != _errand():
		_goal = _errand()
		Events.objective_changed.emit(_goal)
	match phase:
		Phase.COUNTDOWN:
			_thrust = move_toward(_thrust, 0.55, delta * 0.07)
		Phase.CLIMB:
			_thrust = move_toward(_thrust, 1.0, delta * 0.25)
			speed = move_toward(speed, 34.0, delta * lerpf(1.6, 5.0, clampf(altitude / 60.0, 0.0, 1.0)))
			altitude += speed * delta
		Phase.HEAVY:
			_thrust = 0.35 + 0.3 * absf(sin(_clock * 5.3) * sin(_clock * 2.1))
			speed = move_toward(speed, -4.0, delta * 9.0)
			altitude += speed * delta
			_weight = move_toward(_weight, 0.97, delta * 0.2)
		Phase.BREAKTHROUGH:
			_thrust = move_toward(_thrust, 1.0, delta * 1.5)
			speed = move_toward(speed, 70.0, delta * 16.0)
			altitude += speed * delta
			_weight = move_toward(_weight, 0.06, delta * 0.5)
		_:
			_thrust = move_toward(_thrust, 0.0, delta * 0.6)
	if phase in [Phase.CLIMB, Phase.HEAVY]:
		_murk = move_toward(_murk, smoothstep(CLOUD_BASE - 60.0, CLOUD_BASE + 30.0, altitude), delta * 0.5)
	var wish := 0.0
	if phase in [Phase.COUNTDOWN, Phase.CLIMB, Phase.HEAVY, Phase.BREAKTHROUGH]:
		wish = 0.2 + _thrust * 0.42 + (0.22 if phase == Phase.HEAVY else 0.0) + _murk * 0.08
	_rumble = move_toward(_rumble, wish, delta * 0.8)
	if _player and _rumble > 0.01:
		_player.view.hold_trauma(_rumble)
	_storm(delta)
	_present(delta)


func _errand() -> String:
	match phase:
		Phase.GROUND:
			if ignition.interactable.enabled:
				return "Zieh den Zündhebel."
			if seat_use.enabled:
				return "Setz dich und schnall dich an."
			return "Mach die Startprüfung: Kreisel, Treibstoff, Kuppel."
		Phase.COUNTDOWN, Phase.CLIMB:
			return "Die Rakete bringt dich zu deiner Mutter."
		Phase.HEAVY:
			return "Die Rakete ist zu schwer. Leg am Schalter BALLAST etwas ab."
		Phase.BREAKTHROUGH, Phase.GLIDE:
			return "Die Rakete bringt dich nach Aurelia."
		Phase.DOCKED:
			return "Öffne die Luke."
	return "Geh durch das Tor in die Stadt und lass dich wiegen."


# --- the cabin ----------------------------------------------------------------------------------

func _greet() -> void:
	await get_tree().create_timer(2.5, false).timeout
	_say("Willkommen an Bord, Nummer sieben. Bitte führen Sie die Startprüfung durch: Kreisel, Treibstoff, Kuppel.", 6.0)


func _on_checked() -> void:
	if gyro.done and valve.done and dome_lever.done:
		seat_use.enabled = true
		seat_use.prompt = "Hinsetzen und anschnallen"
		_say("Prüfung abgeschlossen. Nehmen Sie Platz. Die Gurte warten seit neunzehn Jahren auf Ihre Maße.", 5.0)
	elif gyro.done != valve.done:
		_say("Danke. Fahren Sie fort.", 2.5)


func _on_dome() -> void:
	Sfx.play_at("blast_door", Vector3(0, 12, 0), 6.0, 0.0)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in dome.size():
		tween.tween_property(dome[i], "rotation:x", deg_to_rad(-82.0 if i == 0 else 82.0), 7.0)
	if _player:
		_player.view.add_trauma(0.4)
	_on_checked()


func _on_seat(actor: Node3D) -> void:
	seat_use.enabled = false
	seat_use.prompt = ""
	(actor as Player).sit(seat)
	Sfx.play_ui("buckle", -2.0)
	if phase == Phase.GROUND:
		ignition.interactable.enabled = true
		await get_tree().create_timer(1.2, false).timeout
		_say("Angeschnallt. Zündung, sobald Sie bereit sind. Es gibt keinen zweiten Hebel, der sie aufhält.", 6.0)


func _on_ignition() -> void:
	phase = Phase.COUNTDOWN
	_clock = 0.0
	_alarm = true
	engine.play()
	steam.emitting = true
	Sfx.play_ui("engine_start", 0.0)
	for i in 3:
		Sfx.play_ui("alarm", -12.0)
		await get_tree().create_timer(2.3, false).timeout
	_say("Halteklammern lösen.", 2.5)
	await get_tree().create_timer(1.6, false).timeout
	Sfx.play_ui("clamp", 0.0)
	_player.view.add_trauma(0.9)
	_alarm = false
	phase = Phase.CLIMB
	while is_inside_tree() and altitude < CLOUD_BASE + 60.0:
		await get_tree().process_frame
	if not is_inside_tree():  # A save was loaded in mid-flight.
		return
	await get_tree().create_timer(3.5, false).timeout
	_grow_heavy()


## The story beat of the flight: the rocket is too heavy, and the only ballast is the passenger's own.
func _grow_heavy() -> void:
	phase = Phase.HEAVY
	_alarm = true
	Sfx.play_ui("engine_cough", 0.0)
	_player.view.add_trauma(1.0)
	_say("Achtung. Gewicht überschritten.", 3.0)
	await get_tree().create_timer(3.4, false).timeout
	ballast.interactable.enabled = true
	ballast.call_attention()
	_say("Nicht die Ladung. Sie. Bitte legen Sie etwas ab, das Sie nicht mehr brauchen.", 5.5)
	while phase == Phase.HEAVY:
		Sfx.play_ui("alarm", -10.0)
		await get_tree().create_timer(2.4, false).timeout


func _on_ballast() -> void:
	phase = Phase.BREAKTHROUGH
	_alarm = false
	Sfx.play_ui("vessel_open", 2.0)
	_flash = 1.6
	Fx.vapour(Vector3(0, 1.3, -1.0), Vector3.UP, 70)
	_say("Danke. Sie werden es nicht vermissen. Sie wissen schon nicht mehr, was es war.", 6.0)
	await get_tree().create_timer(6.5, false).timeout
	_break_through()


func _break_through() -> void:
	phase = Phase.GLIDE
	_clock = 0.0
	speed = 0.0
	silo.visible = false
	night.visible = false
	city.visible = true
	clouds.visible = true
	_player.view.add_trauma(0.8)
	Sfx.play_ui("cutoff", 0.0)
	music.play()
	ambience.play()
	ambience.volume_db = -50.0
	create_tween().tween_property(ambience, "volume_db", -12.0, GLIDE_SECONDS)
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "_dawn", 1.0, 3.0)
	tween.tween_property(self, "_murk", 0.0, 8.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	get_tree().create_timer(9.0, false).timeout.connect(func() -> void:
		Events.title_requested.emit("AURELIA", "Stadt der Vaelmonts"))
	get_tree().create_timer(24.0, false).timeout.connect(func() -> void:
		_say("Zu Ihrer Linken: die Große Waage. Sie steht seit vierzig Jahren im Gleichgewicht.", 5.5))
	get_tree().create_timer(31.0, false).timeout.connect(func() -> void:
		_say("Fast im Gleichgewicht.", 2.5))
	while is_inside_tree() and _clock < GLIDE_SECONDS:
		await get_tree().process_frame
	if not is_inside_tree():
		return
	_dock()


func _dock() -> void:
	phase = Phase.DOCKED
	Sfx.play_ui("clamp", 0.0)
	_player.view.add_trauma(0.7)
	await get_tree().create_timer(2.0, false).timeout
	_player.stand()
	Sfx.play_ui("buckle", -2.0)
	hatch_use.enabled = true
	hatch_use.prompt = "Luke öffnen"
	_say("Aurelia, Bezirk Ankunft. Bitte lassen Sie nichts zurück, was Sie noch brauchen.", 5.5)


func _on_hatch(_actor: Node3D) -> void:
	hatch_use.enabled = false
	hatch_use.prompt = ""
	phase = Phase.CITY
	Sfx.play_at("blast_door", hatch.global_position, -4.0)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(hatch, "rotation:y", deg_to_rad(HATCH_OPEN), 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void: hatch_block.disabled = true)
	SaveGame.request()


## The visitor is weighed. The verdict is the errand of the next level: 25 too heavy.
func _on_gate() -> void:
	if get_meta("weighing", false):
		return
	set_meta("weighing", true)
	_say("Bitte stehen bleiben. Sie werden gewogen.", 3.0)
	Sfx.play_at("lever", scale_needle.global_position, -8.0)
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(scale_needle, "rotation:y", scale_needle.rotation.y + deg_to_rad(118.0), 2.6)
	await get_tree().create_timer(3.6, false).timeout
	_say("Fünfundzwanzig zu schwer. Und trotzdem hebt sich die Platte. Das macht nichts.", 4.5)
	await get_tree().create_timer(4.6, false).timeout
	_say("Willkommen zu Hause.", 3.0)
	Sfx.play_at("stone_slide", grille.global_position + Vector3(64, 1, 0), 0.0)
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(grille, "position:y", -8.6, 3.2) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_weighed = true


## Puts a loaded game straight into the docked state.
func _settle() -> void:
	phase = Phase.CITY
	_dawn = 1.0
	_clock = GLIDE_SECONDS
	silo.visible = false
	night.visible = false
	streaks.emitting = false
	hatch.rotation.y = deg_to_rad(HATCH_OPEN)
	hatch_block.disabled = true
	hatch_use.prompt = ""
	seat_use.prompt = ""
	for control: RocketControl in [gyro, valve, dome_lever, ignition, ballast]:
		control.interactable.enabled = false
	ambience.play()
	ambience.volume_db = -12.0


# --- presentation -------------------------------------------------------------------------------

func _say(text: String, seconds: float) -> void:
	Events.subtitle_requested.emit("ANSAGE", text, seconds)
	Sfx.play_ui("chime", -14.0)


func _storm(delta: float) -> void:
	_flash = maxf(_flash - delta * 3.5, 0.0)
	if phase in [Phase.CLIMB, Phase.HEAVY] and _murk > 0.4:
		_next_bolt -= delta
		if _next_bolt < 0.0:
			_next_bolt = randf_range(1.2, 4.0)
			_flash = randf_range(0.7, 1.3)
			bolt.rotation = Vector3(randf_range(-0.9, -0.2), randf_range(-1.2, 1.2), 0.0)
			get_tree().create_timer(randf_range(0.15, 0.8), false).timeout.connect(func() -> void: Sfx.play_ui("thunder", randf_range(-6.0, 0.0)))


func _present(_delta: float) -> void:
	silo.position.y = -altitude
	night.position.y = -altitude
	if phase == Phase.GLIDE:
		city.position = glide_offset(_clock / GLIDE_SECONDS)
	elif phase >= Phase.DOCKED:
		city.position = Vector3.ZERO
	clouds.position.y = city.position.y - 250.0
	_cloud.set_shader_parameter("drift", Vector2(city.position.x, city.position.z))

	var env := environment.environment
	var flicker := _flash * (0.6 + 0.4 * sin(_clock * 71.0))
	_sky.set_shader_parameter("dawn", _dawn)
	_sky.set_shader_parameter("flash", flicker * _murk)
	env.fog_density = lerpf(lerpf(0.0022, 0.00016, _dawn), 0.075, _murk * _murk)
	env.fog_sky_affect = lerpf(0.1, 1.0, _murk)
	env.fog_light_color = Color(0.08, 0.1, 0.15).lerp(Color(0.95, 0.72, 0.52), _dawn)
	env.fog_light_energy = 1.0 + flicker * 5.0
	env.ambient_light_energy = lerpf(1.1, 0.62, _dawn)
	env.volumetric_fog_density = 0.01 * (1.0 - _dawn) * (1.0 - smoothstep(4.0, 18.0, altitude))
	night.visible = _murk < 0.95 and phase < Phase.GLIDE
	_rush.set_shader_parameter("amount", _murk)
	_rush.set_shader_parameter("travel", altitude + (_clock * 40.0 if phase == Phase.GLIDE else 0.0))
	_rush.set_shader_parameter("flash", flicker)
	_rush.set_shader_parameter("dawn", _dawn)
	rush.visible = _murk > 0.01
	moon.light_energy = 0.8 * (1.0 - _murk) * (1.0 - _dawn)
	moon.visible = moon.light_energy > 0.01
	sun.light_energy = 2.6 * _dawn * (1.0 - _murk * 0.7)
	sun.visible = sun.light_energy > 0.01
	bolt.light_energy = flicker * 5.0 * _murk
	bolt.visible = bolt.light_energy > 0.02
	exhaust.light_energy = _thrust * (26.0 + 8.0 * sin(_clock * 43.0)) * (1.0 - _murk * 0.6)
	streaks.emitting = phase in [Phase.CLIMB, Phase.HEAVY, Phase.BREAKTHROUGH] and altitude > 40.0
	streaks.speed_scale = clampf(speed / 20.0, 0.4, 3.0)
	engine.volume_db = linear_to_db(maxf(_thrust, 0.001)) - 3.0
	engine.pitch_scale = 0.75 + _thrust * 0.4
	if phase != Phase.GROUND and _thrust <= 0.0 and engine.playing:
		engine.stop()
	wind.volume_db = lerpf(-30.0, -8.0, clampf(absf(speed) / 50.0 + _murk * 0.5, 0.0, 1.0)) if phase < Phase.GLIDE else -20.0
	var pulse := 0.5 + 0.5 * sin(_clock * 7.0)
	for light in alarms:
		light.light_energy = 2.2 * pulse if _alarm else 0.0
	lamp.light_energy = lerpf(5.0, 1.2, _dawn) * (1.0 if _rumble < 0.45 else 0.55 + 0.45 * absf(sin(_clock * 17.0)))
	for i in gauges.size():
		var value: float = [clampf(altitude / 900.0, 0.0, 1.0) if _dawn < 0.5 else 0.98, _thrust, _weight][i]
		gauges[i].rotation.y = deg_to_rad(130.0 - 260.0 * value) + _rumble * 0.12 * sin(_clock * (31.0 + i * 7.0))


## Position of the whole city relative to the rocket, from first sight (0) to the dock (1).
func glide_offset(progress: float) -> Vector3:
	var t := clampf(progress, 0.0, 1.0)
	var along := 1.0 - (1.0 - t) * (1.0 - t) * (1.0 + 0.6 * t)  # Fast at first, gentle at the dock.
	var sink := smoothstep(0.0, 0.5, t)
	return Vector3(_glide_from.x * (1.0 - smoothstep(0.1, 0.95, along)), _glide_from.y * (1.0 - sink) - 14.0 * sin(PI * smoothstep(0.5, 1.0, t)),
			_glide_from.z * (1.0 - along))


func save_state() -> Variant:
	return phase == Phase.CITY


func load_state(state: Variant) -> void:
	_arrived = state
