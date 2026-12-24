extends Node
## Plays the journey in the real game and saves pictures of every stage to user://capture.
## Run: godot --path . res://tests/capture_ascent.tscn -- [city]   ("city" skips the flight)

var main: Node
var player: Player
var level: Ascent


func _ready() -> void:
	get_tree().set_meta("automation", true)
	get_tree().set_meta("start_level", "res://world/ascent.scn")
	DirAccess.make_dir_recursive_absolute("user://capture")
	AudioServer.set_bus_mute(0, true)
	main = (load("res://world/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await _seconds(1.0)
	player = main.player
	level = main.level
	if OS.get_cmdline_user_args().has("city"):
		player.sit(level.seat)
		level.silo.visible = false
		level.call("_break_through")
		level.set("_clock", Ascent.GLIDE_SECONDS - 1.5)
	else:
		await _flight()
	while level.phase != Ascent.Phase.DOCKED or player.is_seated():
		await get_tree().process_frame
	await _seconds(1.5)
	await _shot("a14_docked", Vector3(-0.4, 0, 0.7), Vector3(3, 1.4, -0.3))
	level.hatch_use.interact(player)
	await _seconds(4.0)
	await _shot("a15_hatch", Vector3(0.6, 0, 0.1), Vector3(12, 2.0, -0.6))
	await _shot("a16_gangway", Vector3(7.5, 0, 0), Vector3(40, 5.5, -2))
	await _shot("a17_plaza_view", Vector3(16, 0, -9), Vector3(120, 32, -200))
	await _shot("a18_scale", Vector3(24, 0, -21), Vector3(-160, 40, -300))
	await _shot("a19_monument", Vector3(27, 0, 4), Vector3(37, 4.0, -1.5))
	await _shot("a20_arcade", Vector3(30, 0, 7), Vector3(38, 5.0, 26))
	await _shot("a21_abgabe", Vector3(24, 0, 9), Vector3(18.5, 1.0, 16))
	await _shot("a22_citizen", Vector3(12.1, 0, -1.0), Vector3(13.4, 1.62, -1.9))
	await _shot("a23_lightest", Vector3(22.5, 0, -8.0), Vector3(20.2, 1.6, -9.9))
	await _shot("a24_gate", Vector3(52, 0, 2.5), Vector3(64, 5.2, -0.5))
	await _shot("a25_rocket", Vector3(14, 0, -11), Vector3(0, -1.5, 0))
	await _shot("a26_down", Vector3(20, 0, -20.6), Vector3(10, -60, -90))
	get_tree().quit()


func _flight() -> void:
	await _shot("a01_cabin", Vector3(1.3, 0, 1.2), Vector3(-0.6, 1.2, -1.5))
	await _shot("a02_wall", Vector3(0.3, 0, -0.7), Vector3(0.3, 1.5, 2.4))
	await _shot("a03_console", Vector3(0.0, 0, -0.35), Vector3(0, 0.55, -1.6))
	level.gyro.interactable.interact(player)
	level.valve.interactable.interact(player)
	await _shot("a04_window", Vector3(0.0, 0, -0.5), Vector3(0, 3.2, -4))
	level.dome_lever.interactable.interact(player)
	await _seconds(7.5)
	await _shot("a05_dome", Vector3(0.0, 0, -0.5), Vector3(0, 5.0, -4))
	level.seat_use.interact(player)
	await _seconds(1.5)
	await _shot("a06_seated", Vector3.INF, Vector3(0, 1.1, -2))
	level.ignition.interactable.interact(player)
	await _seconds(5.0)
	await _shot("a07_countdown", Vector3.INF, Vector3(-0.3, 1.7, -2))
	while level.altitude < 22.0:
		await get_tree().process_frame
	await _shot("a08_rising", Vector3.INF, Vector3(-0.6, 1.2, -2))
	while level.altitude < 75.0:
		await get_tree().process_frame
	await _shot("a09_mountains", Vector3.INF, Vector3(-0.4, 1.0, -2))
	while level.phase != Ascent.Phase.HEAVY:
		await get_tree().process_frame
	await _seconds(5.0)
	await _shot("a10_heavy", Vector3.INF, Vector3(0.3, 1.1, -2))
	level.ballast.interactable.interact(player)
	while level.phase != Ascent.Phase.GLIDE:
		await get_tree().process_frame
	for moment: Array in [[4.0, "a11a"], [7.0, "a11b"], [10.5, "a11c"], [18.0, "a12a"], [27.0, "a12b"], [35.0, "a13a"], [44.0, "a13b"]]:
		while level.get("_clock") < moment[0]:
			await get_tree().process_frame
		await _shot(moment[1], Vector3.INF, Vector3(-0.15 if moment[0] < 30.0 else 0.4, 1.42, -2))


func _seconds(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _shot(title: String, feet: Vector3, target: Vector3) -> void:
	if feet != Vector3.INF:
		player.teleport(Transform3D(Basis.IDENTITY, feet))
		await _seconds(0.35)
	var eye := player.view.camera.global_position
	var way := target - eye
	player.view.yaw = atan2(-way.x, -way.z)
	player.view.pitch = atan2(way.y, Vector2(way.x, way.z).length())
	var started := Time.get_ticks_usec()
	for i in 20:
		await RenderingServer.frame_post_draw
	var ms := (Time.get_ticks_usec() - started) / 20000.0
	get_viewport().get_texture().get_image().save_png("user://capture/%s.png" % title)
	print("%s  %.1f ms/frame  %d draw calls  %.1fM triangles" % [title, ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
