extends Node
## Renders the real game from fixed viewpoints into user://capture (needs a window, not headless).
## Run: godot --path . res://tests/capture.tscn -- [name filter]

const SHOTS := [
	# name, eye position, look target, power on
	["01_path", Vector3(0.6, -4.2, 62), Vector3(0, 3.5, 16), false],
	["02_front", Vector3(1.5, 1.4, 31), Vector3(-0.5, 4.5, 12), false],
	["03_vestibule", Vector3(0.8, 1.6, 15.8), Vector3(-0.3, 1.6, 4), false],
	["04_hall_dark", Vector3(4.5, 1.66, 10.8), Vector3(-2, 2.4, 1), false],
	["05_study_dark", Vector3(-9.0, 1.66, 2.7), Vector3(-13, 1.2, 8), false],
	["06_crawl", Vector3(5.2, 1.4, 0.6), Vector3(8.2, 0.7, -1.7), false],
	["07_machine_dark", Vector3(9.4, 1.66, -1.4), Vector3(14, 1.3, 3), false],
	["07b_pump_dark", Vector3(12.6, 1.66, 8.0), Vector3(12.9, 1.0, 16), false],
	["08_hall_lit", Vector3(4.5, 1.66, 10.8), Vector3(-2, 2.6, 1), true],
	["09_hall_gallery", Vector3(6.6, 5.66, 2.0), Vector3(-3, 3.4, 6), true],
	["10_study_lit", Vector3(-9.0, 1.66, 2.7), Vector3(-13, 1.2, 8), true],
	["11_machine_lit", Vector3(9.4, 1.66, -1.4), Vector3(14, 1.3, 3), true],
	["12_breaker", Vector3(13.6, 1.66, -0.6), Vector3(16, 1.4, 0.1), true],
	["13_north_lock", Vector3(-1.2, 1.66, 0.6), Vector3(0.3, 1.8, -4.2), true],
	["14_secret", Vector3(-12.2, 1.6, 1.0), Vector3(-14.4, 1.0, -1.3), true],
	["17_pump_house", Vector3(12.6, 1.66, 8.0), Vector3(12.9, 1.0, 16), true],
	["18_pump_platform", Vector3(14.6, 1.7, 15.8), Vector3(9.6, 1.3, 8.6), true],
	["19_pump_racks", Vector3(13.6, 1.66, 17.2), Vector3(8.6, 0.8, 15.6), true],
	["15_silo", Vector3(1.2, 1.66, -9.6), Vector3(-0.6, 0.2, -20), true],
	["16_silo_down", Vector3(6.6, 1.7, -13.9), Vector3(-1.0, -12, -21), true],
]


func _ready() -> void:
	get_tree().set_meta("automation", true)
	var filter := "" if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute("user://capture")
	var level := (load("res://world/weather_station.scn") as PackedScene).instantiate() as WeatherStation
	add_child(level)
	var camera := Camera3D.new()
	camera.fov = Settings.fov
	camera.near = 0.04
	camera.far = 900.0
	add_child(camera)
	camera.make_current()
	AudioServer.set_bus_mute(0, true)
	await _frames(20)
	var powered := false
	for shot: Array in SHOTS:
		if not filter.is_empty() and not (shot[0] as String).contains(filter):
			continue
		if shot[3] and not powered:
			powered = true
			level.circuit.energize()
			level.reveal_zone.player_entered.emit()
			level.reveal_zone.player_left.emit()
			await get_tree().create_timer(9.0).timeout
		camera.look_at_from_position(shot[1], shot[2])
		camera.reset_physics_interpolation()
		var started := Time.get_ticks_usec()
		await _frames(50)
		var ms := (Time.get_ticks_usec() - started) / 50000.0
		var image := get_viewport().get_texture().get_image()
		image.save_png("user://capture/%s.png" % shot[0])
		print("%s  %.1f ms/frame  %d draw calls" % [shot[0], ms,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()


func _frames(count: int) -> void:
	for i in count:
		await RenderingServer.frame_post_draw
