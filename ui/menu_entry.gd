class_name MenuEntry
extends Button
## A line of the menu board that can be pressed. Lists use it with more columns: `add_columns`.

var _columns: Array[Label] = []


func _init() -> void:
	flat = true
	custom_minimum_size.y = 52
	add_theme_font_override("font", MenuBoard.FONT)
	add_theme_font_size_override("font_size", 34)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var empty := StyleBoxEmpty.new()
		empty.content_margin_left = 22
		empty.content_margin_right = 22
		add_theme_stylebox_override(state, empty)
	set_ink(MenuBoard.INK)
	add_theme_color_override("font_disabled_color", Color(MenuBoard.FADED, 0.6))
	mouse_entered.connect(func() -> void:
		if not disabled:
			grab_focus())
	pressed.connect(func() -> void: Sfx.play_ui("paper", -16.0))


func set_ink(color: Color) -> void:
	add_theme_color_override("font_color", color)
	for state: String in ["hover", "pressed", "focus", "hover_pressed"]:
		add_theme_color_override("font_%s_color" % state, MenuBoard.RED)


## Turns the button into a line of a list: name on the left, explanation in the middle, a figure on the right.
func add_columns(middle: String, right: String) -> void:
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_theme_font_size_override("font_size", 25)
	custom_minimum_size.y = 44
	var tone := Color(MenuBoard.FADED, 0.65) if disabled else MenuBoard.FADED
	for part: Array in [[middle, 0.37, 0.8], [right, 0.8, 1.0]]:
		var label := MenuBoard.writing(18, tone)
		label.text = part[0]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_constant_override("line_spacing", -2)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if not _columns.is_empty():
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(label)
		label.anchor_left = part[1]
		label.anchor_right = part[2]
		label.anchor_bottom = 1.0
		label.offset_right = -18
		_columns.append(label)


func _draw() -> void:
	if not has_focus():
		return
	MenuBoard.band(self)
	if _columns.is_empty():
		var half := get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size("font_size")).x * 0.5
		for s: float in [-1.0, 1.0]:
			MenuBoard.jewel(self, size * 0.5 + Vector2(s * (half + 26), 0), 6.0, MenuBoard.RED)


## Name above, a longer explanation below it, a figure on the right.
func add_below(below: String, right: String) -> void:
	add_columns("", right)
	var lines := ceili(MenuBoard.serif().get_string_size(below, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x / (MenuBoard.WIDTH - 60.0))
	custom_minimum_size.y = 40 + lines * 21
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		(get_theme_stylebox(state) as StyleBoxEmpty).content_margin_bottom = custom_minimum_size.y - 36.0
	_columns[0].text = below
	_columns[0].anchor_left = 0.0
	_columns[0].anchor_right = 1.0
	_columns[0].offset_left = 22
	_columns[0].offset_top = 32
	_columns[1].offset_bottom = 36.0 - custom_minimum_size.y
