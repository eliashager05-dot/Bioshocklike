extends Node
## Hands and eyes of a test player. Everything goes through the events that a real keyboard and a real mouse send, so whatever keeps
## the player's input from arriving also stops the tests: overlays, menus, focus, mouse capture, wrong bindings.

const SPEED := 60.0  ## Fastest mouse movement in pixels per tick; about 430 degrees per second.
const ECHO_AFTER := 30  ## Ticks until a held key starts to repeat, as the operating system does it.

var main: Node
var player: Player

var _down: Dictionary[String, InputEvent] = {}  ## Held actions and the event that pressed them.
var _held_for: Dictionary[String, int] = {}
var _cursor := Vector2(960, 540)
var _buttons := 0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Tests never touch the player's own settings and never depend on them.
func _sandbox(name: String) -> void:
	Settings.path = "user://%s_settings.cfg" % name
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.path))
	var fresh: Node = (load("res://core/settings.gd") as GDScript).new()
	for key in Settings._keys():
		Settings.set(key, fresh.get(key))
	fresh.free()
	Settings.apply()


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _physics_process(_delta: float) -> void:
	for action: String in _down:
		_held_for[action] += 1
		if _down[action] is InputEventKey and _held_for[action] > ECHO_AFTER and _held_for[action] % 2 == 0:
			var again := _down[action].duplicate() as InputEventKey
			again.echo = true
			Input.parse_input_event(again)


# --- keys and buttons ---------------------------------------------------------------------------

## The first key or mouse button bound to the action, as the device would report it.
func _event_for(action: String) -> InputEvent:
	for bound: InputEvent in InputMap.action_get_events(action):
		if bound is InputEventKey:
			var key := bound.duplicate() as InputEventKey
			key.keycode = key.keycode if key.keycode != KEY_NONE else key.physical_keycode
			key.physical_keycode = key.keycode if key.physical_keycode == KEY_NONE else key.physical_keycode
			key.key_label = key.keycode
			key.device = 0
			return key
		if bound is InputEventMouseButton:
			var button := bound.duplicate() as InputEventMouseButton
			button.device = 0
			return button
	push_error("no key or button for %s" % action)
	return null


func _press(action: String) -> void:
	if _down.has(action):
		return
	var event := _event_for(action)
	var wheel := event is InputEventMouseButton and (event as InputEventMouseButton).button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]
	event.set("pressed", true)
	_modify(event)
	Input.parse_input_event(event)
	_held_for[action] = 0
	_down[action] = event
	if wheel:  # A notch of the wheel is over at once.
		_release(action)


func _release(action: String) -> void:
	if not _down.has(action):
		return
	var event := _down[action].duplicate() as InputEvent
	event.set("pressed", false)
	_down.erase(action)
	_modify(event)
	Input.parse_input_event(event)


func _release_all() -> void:
	for action: String in _down.keys():
		_release(action)


func _modify(event: InputEvent) -> void:
	event.set("shift_pressed", _down.has("sprint"))
	event.set("ctrl_pressed", _down.has("crouch"))
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		var bit := 1 << (button.button_index - 1)
		_buttons = _buttons | bit if button.pressed else _buttons & ~bit
		button.button_mask = _buttons
		button.position = _mouse_at()
		button.global_position = button.position


## Where the operating system says the mouse is: in the middle while it is captured.
func _mouse_at() -> Vector2:
	return Vector2(get_window().size) * 0.5 if _playing() else _cursor


func _playing() -> bool:
	return not get_tree().paused if DisplayServer.get_name() == "headless" else Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


func _hold(action: String, ticks: int) -> void:
	_press(action)
	await _ticks(ticks)
	_release(action)


func _tap(action: String) -> void:
	await _hold(action, 3)
	await _ticks(3)


# --- mouse --------------------------------------------------------------------------------------

func _move_mouse(way: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	if not _playing():
		_cursor += way
	motion.position = _mouse_at()
	motion.global_position = motion.position
	motion.relative = way
	motion.screen_relative = way
	motion.button_mask = _buttons
	Input.parse_input_event(motion)


## Turns the view one step towards an angle. Returns how far it was still off, in degrees.
func _turn(yaw: float, pitch: float) -> float:
	var off := Vector2(-angle_difference(player.view.yaw, yaw), player.view.pitch - pitch)
	off = Vector2(rad_to_deg(off.x), rad_to_deg(off.y))
	var way := off / Settings.mouse_sensitivity * 0.85
	if Settings.invert_y:
		way.y = -way.y
	if way.length() > 0.2:
		_move_mouse(way.limit_length(SPEED))
	return off.length()


func _steer(point: Vector3) -> float:
	var offset := point - player.view.camera.global_position
	return _turn(atan2(-offset.x, -offset.z), atan2(offset.y, Vector2(offset.x, offset.z).length()))


func _aim(point: Vector3) -> bool:
	for i in 90:
		if _steer(point) < 0.25:
			await _ticks(2)
			return true
		await get_tree().physics_frame
	print("      could not aim at %v" % point)
	return false


func _look(yaw_degrees: float, pitch_degrees := 0.0) -> bool:
	for i in 90:
		if _turn(deg_to_rad(yaw_degrees), deg_to_rad(pitch_degrees)) < 0.25:
			await _ticks(2)
			return true
		await get_tree().physics_frame
	return false


# --- windows and menus --------------------------------------------------------------------------

func _hud() -> Hud:
	for child in main.get_children():
		if child is Hud:
			return child
	return null


## Moves the pointer onto a control and clicks it. Fails when something else lies there or the pointer is not free.
func _click(control: Control, at := Vector2(0.5, 0.5), button := MOUSE_BUTTON_LEFT) -> bool:
	for i in 3:  # A fresh window still arranges itself.
		await get_tree().process_frame
	if control == null or not control.is_visible_in_tree():
		print("      nothing to click")
		return false
	if DisplayServer.get_name() != "headless" and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		print("      the pointer is not free")
		return false
	var view := control.get_viewport()
	var target := control.get_global_transform_with_canvas() * (control.size * at)
	if not view.get_visible_rect().has_point(target):
		print("      %s lies outside the screen: %v" % [control, target])
		return false
	var window := view as Window
	target = (window.get_final_transform() if window else Transform2D.IDENTITY) * target
	if window and window != get_window():
		target += Vector2(window.position)
	for i in 6:  # The hand needs a moment to get there.
		_move_mouse((target - _cursor) / float(6 - i))
		await get_tree().process_frame
	await get_tree().process_frame
	var found := view.gui_get_hovered_control()
	if found != control and not (found and control.is_ancestor_of(found)):
		print("      %s is covered by %s" % [control, found])
		return false
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = pressed
		_modify(event)
		Input.parse_input_event(event)
		for i in 4:
			await get_tree().process_frame
	return true


## A visible button by the beginning of its text.
func _find_button(text: String) -> Button:
	for button: Button in _hud().find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and button.text.begins_with(text):
			return button
	print("      no button '%s'" % text)
	return null


func _click_button(text: String) -> bool:
	return await _click(_find_button(text))


## The control next to a label in one of the menus.
func _setting(text: String) -> Control:
	for label: Label in _hud().find_children("*", "Label", true, false):
		if label.text == text and label.is_visible_in_tree():
			return label.get_parent().get_child(1) as Control
	print("      no setting '%s'" % text)
	return null


## Opens a drop-down list and picks an entry with the mouse.
func _choose(text: String, index: int) -> bool:
	var options := _setting(text) as OptionButton
	if not await _click(options):
		return false
	var list := options.get_popup()
	for i in 6:
		await get_tree().process_frame
	if not list.visible:
		print("      the list of '%s' did not open" % text)
		return false
	var target := Vector2(list.position) + Vector2(list.size) * Vector2(0.5, (index + 0.5) / list.item_count)
	target = get_window().get_final_transform() * target if get_window().gui_embed_subwindows else target
	for i in 6:
		_move_mouse((target - _cursor) / float(6 - i))
		await get_tree().process_frame
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		_modify(event)
		Input.parse_input_event(event)
		for i in 4:
			await get_tree().process_frame
	return options.selected == index and not list.visible
