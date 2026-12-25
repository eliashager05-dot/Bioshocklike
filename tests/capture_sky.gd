extends Node3D
## Photographs only the sky, for work on its shader: res://tests/capture_sky.tscn


func _ready() -> void:
	var sky := ShaderMaterial.new()
	sky.shader = load("res://assets/shaders/ascent_sky.gdshader")
	sky.set_shader_parameter("cloud_noise", load("res://assets/materials/cloud_noise.tres"))
	sky.set_shader_parameter("cloud_body", load("res://assets/textures/cloud_body.png"))
	sky.set_shader_parameter("dawn", 1.0)
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = sky
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.45
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.1
	e.adjustment_saturation = 1.2
	var world := WorldEnvironment.new()
	world.environment = e
	add_child(world)
	var camera := Camera3D.new()
	camera.fov = 78.0
	add_child(camera)
	get_viewport().use_taa = true
	DirAccess.make_dir_recursive_absolute("user://capture")
	var views := {"y_east": Vector3(1, 0.25, 0), "y_north": Vector3(0, 0.3, -1), "y_sun": Vector3(-0.8, 0.35, -0.4), "y_up": Vector3(0.3, 1.2, 0.5)}
	for key: String in views:
		camera.look_at((views[key] as Vector3))
		for i in 40:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://capture/%s.png" % key)
		print(key, "  %.1f ms/frame" % (1000.0 / Engine.get_frames_per_second()))
	get_tree().quit()
