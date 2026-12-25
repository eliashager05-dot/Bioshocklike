extends SceneTree
## Writes the project settings (input map, physics, rendering, autoloads) from one readable place.
## Run: godot --headless --path . -s tools/setup_project.gd

const KEYS := {
	"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
	"sprint": [KEY_SHIFT], "crouch": [KEY_CTRL, KEY_C], "jump": [KEY_SPACE],
	"interact": [KEY_E], "lamp": [KEY_F], "pause": [KEY_ESCAPE], "inventory": [KEY_TAB],
	"throw": [], "debug_overlay": [KEY_F3], "reload": [KEY_R], "fire": [], "cast": [], "ability_next": [KEY_Q], "weapon_next": [], "weapon_previous": [],
	"weapon_1": [KEY_1], "weapon_2": [KEY_2], "weapon_3": [KEY_3],
}
const PAD_BUTTONS := {
	"jump": JOY_BUTTON_A, "interact": JOY_BUTTON_X, "crouch": JOY_BUTTON_B,
	"sprint": JOY_BUTTON_LEFT_STICK, "lamp": JOY_BUTTON_DPAD_UP, "pause": JOY_BUTTON_START,
	"throw": JOY_BUTTON_RIGHT_SHOULDER, "reload": JOY_BUTTON_Y,
	"weapon_next": JOY_BUTTON_DPAD_RIGHT, "weapon_previous": JOY_BUTTON_DPAD_LEFT, "ability_next": JOY_BUTTON_LEFT_SHOULDER, "inventory": JOY_BUTTON_BACK,
}
const PAD_AXES := {
	"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
	"move_forward": [JOY_AXIS_LEFT_Y, -1.0], "move_back": [JOY_AXIS_LEFT_Y, 1.0],
	"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0],
	"look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0],
	"fire": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "cast": [JOY_AXIS_TRIGGER_LEFT, 1.0],
}


func _init() -> void:
	var s := {
		"application/config/name": "Aetherfall",
		"application/config/use_custom_user_dir": true,  # Saves stay where they were before the game got its name.
		"application/config/custom_user_dir_name": "Godot/app_userdata/Vesperine",
		"application/config/version": "0.3.0",
		"application/run/main_scene": "res://world/main.tscn",
		"display/window/size/viewport_width": 1920,
		"display/window/size/viewport_height": 1080,
		"display/window/stretch/mode": "canvas_items",
		"display/window/stretch/aspect": "expand",
		"physics/3d/physics_engine": "Jolt Physics",
		"physics/common/physics_interpolation": true,
		"physics/3d/default_gravity": 9.81,
		"layer_names/3d_physics/layer_1": "world",
		"layer_names/3d_physics/layer_2": "player",
		"layer_names/3d_physics/layer_3": "props",
		"layer_names/3d_physics/layer_4": "interactable",
		"layer_names/3d_physics/layer_5": "zones",
		"layer_names/3d_physics/layer_6": "hitbox",
		"layer_names/3d_physics/layer_7": "enemies",
		"layer_names/3d_physics/layer_8": "barrier",
		"navigation/3d/default_cell_size": 0.1,
		"navigation/3d/default_cell_height": 0.1,
		"rendering/renderer/rendering_method": "forward_plus",
		"rendering/anti_aliasing/quality/use_taa": true,
		"rendering/anti_aliasing/quality/screen_space_aa": 1,
		"rendering/textures/default_filters/anisotropic_filtering_level": 4,
		"rendering/lights_and_shadows/directional_shadow/size": 4096,
		"rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality": 3,
		"rendering/lights_and_shadows/positional_shadow/soft_shadow_filter_quality": 3,
		"rendering/environment/volumetric_fog/volume_size": 96,
		"rendering/environment/volumetric_fog/volume_depth": 96,
		"debug/gdscript/warnings/untyped_declaration": 1,
		"autoload/Events": "*res://core/events.gd",
		"autoload/Settings": "*res://core/settings.gd",
		"autoload/Sfx": "*res://core/sfx.gd",
		"autoload/Fx": "*res://core/fx.gd",
		"autoload/SaveGame": "*res://core/save_game.gd",
	}
	for key: String in s:
		ProjectSettings.set_setting(key, s[key])

	var actions := {}
	for action: String in KEYS:
		actions[action] = [] as Array[InputEvent]
		for code: Key in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = code
			ev.device = -1
			actions[action].append(ev)
	for entry: Array in [["throw", MOUSE_BUTTON_LEFT], ["fire", MOUSE_BUTTON_LEFT], ["cast", MOUSE_BUTTON_RIGHT],
			["weapon_next", MOUSE_BUTTON_WHEEL_DOWN], ["weapon_previous", MOUSE_BUTTON_WHEEL_UP]]:
		var click := InputEventMouseButton.new()
		click.button_index = entry[1]
		click.device = -1
		actions[entry[0]].append(click)
	for action: String in PAD_BUTTONS:
		var b := InputEventJoypadButton.new()
		b.button_index = PAD_BUTTONS[action]
		b.device = -1
		actions[action].append(b)
	for action: String in PAD_AXES:
		var a := InputEventJoypadMotion.new()
		a.axis = PAD_AXES[action][0]
		a.device = -1
		a.axis_value = PAD_AXES[action][1]
		if not actions.has(action):
			actions[action] = [] as Array[InputEvent]
		actions[action].append(a)
	for action: String in actions:
		ProjectSettings.set_setting("input/" + action, {"deadzone": 0.2, "events": actions[action]})
	var err := ProjectSettings.save()
	print("project settings saved: ", error_string(err))
	quit(err)
