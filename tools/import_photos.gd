extends SceneTree
## Turns photographed CC0 surfaces from polyhaven.com (2K: Diffuse, nor_gl, arm) into the maps the game uses:
## godot --headless -s res://tools/import_photos.gd -- <folder with the downloads>
## Every colour map is brought to a mean brightness and saturation, so that a tint always means the same.

const DIR := "res://assets/textures/photo/"
## Name in the game: source, mean brightness, share of the saturation that stays.
const SETS := {
	"stucco": ["white_plaster_02", 0.78, 0.5], "ashlar": ["marble_01", 0.76, 0.7], "brick": ["red_brick", 0.44, 1.0],
	"brick_dark": ["red_brick_03", 0.36, 1.0], "rubble": ["white_sandstone_blocks_02", 0.68, 0.9],
	"slate": ["grey_roof_tiles_02", 0.4, 1.0], "rooftile": ["clay_roof_tiles_03", 0.44, 0.85],
	"flagstone": ["patterned_paving_02", 0.52, 0.8], "cobbles": ["cobblestone_square", 0.5, 0.9],
	"parterre": ["patterned_brick_floor_02", 0.5, 1.2], "bark": ["bark_brown_02", 0.33, 0.9]}


func _init() -> void:
	var from := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(DIR)
	for key: String in SETS:
		var set: Array = SETS[key]
		var albedo := Image.load_from_file("%s/%s_Diffuse.jpg" % [from, set[0]])
		albedo.convert(Image.FORMAT_RGB8)
		var small := albedo.duplicate() as Image
		small.resize(32, 32, Image.INTERPOLATE_TRILINEAR)
		var mean := 0.0
		for y in 32:
			for x in 32:
				mean += small.get_pixel(x, y).get_luminance() / 1024.0
		albedo.adjust_bcs((set[1] as float) / mean, 1.0, set[2])
		albedo.save_jpg(DIR + key + "_albedo.jpg", 0.9)
		var normal := Image.load_from_file("%s/%s_nor_gl.jpg" % [from, set[0]])
		normal.save_jpg(DIR + key + "_normal.jpg", 0.9)
		var orm := Image.load_from_file("%s/%s_arm.jpg" % [from, set[0]])
		orm.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
		orm.save_jpg(DIR + key + "_orm.jpg", 0.9)
		print(key, " ", mean)
	quit()
