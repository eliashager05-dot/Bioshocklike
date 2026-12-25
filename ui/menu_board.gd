class_name MenuBoard
extends Control
## The framed sheet every menu of Aurelia is printed on: title plate, one line of explanation, a column for the
## contents and the keys below. With `room` it hangs in the study, otherwise it is held up in front of the running game.
## Pictures: tools/build_menu_room.gd, lettering: tools/generate_font.gd.

const INK := Color("2a190f")
const FADED := Color("5c412a")
const RED := Color("74160f")
const GILT := Color("f0cf8e")
const FONT := preload("res://assets/fonts/aurelia.ttf")
const SERIF: PackedStringArray = ["Constantia", "Georgia", "Times New Roman", "serif"]

const MIDDLE := 1130.0  ## Of the sheet, on a screen of 1920 x 1080.
const WIDTH := 880.0

var column := VBoxContainer.new()
static var _serif: SystemFont
var _hint: Label
var _plate: Label
var _resting := ""  ## Explanation while nothing is pointed at.


func _init(title: String, hint := "", keys := "", room := false) -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	visible = false
	z_index = 2
	var back := ColorRect.new()
	back.color = Color(0.012, 0.012, 0.016, 1.0 if room else 0.62)
	back.set_anchors_preset(PRESET_FULL_RECT)
	add_child(back)
	var picture := TextureRect.new()
	picture.texture = load("res://assets/textures/ui/%s.webp" % ("room" if room else "board"))
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	var shift := 0.0 if room else 960.0 - MIDDLE
	_put(picture, Rect2(Vector2(-320, -60) if room else Vector2(540 + shift, 0), picture.texture.get_size()))
	var left := MIDDLE + shift - WIDTH * 0.5
	_plate = lettering(60, GILT, true)
	_plate.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_plate.add_theme_color_override("font_shadow_color", Color(0.08, 0.0, 0.0, 0.9))
	_plate.add_theme_constant_override("shadow_offset_y", 3)
	_put(_plate, Rect2(MIDDLE + shift - 250, 52, 500, 80))
	set_title(title)
	_resting = hint
	_hint = writing(21, FADED, true)
	_hint.text = hint
	_put(_hint, Rect2(left, 168, WIDTH, 30))
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	_put(column, Rect2(left, 206, WIDTH, 726))
	var footer := lettering(21, FADED, true)
	footer.text = keys
	_put(footer, Rect2(left, 940, WIDTH, 30))


## Long titles are set smaller until they fit on the plate.
func set_title(text: String) -> void:
	_plate.text = text
	var wide := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x
	_plate.add_theme_font_size_override("font_size", mini(60, int(60.0 * 480.0 / maxf(wide, 1.0))))


func explain(text := "") -> void:
	_hint.text = text if not text.is_empty() else _resting


func set_hint(text: String) -> void:
	_resting = text
	_hint.text = text


## Lets the keyboard start at the first line that can be used.
func take_focus() -> void:
	for child: Control in column.find_children("*", "Control", true, false):
		if child.focus_mode == FOCUS_ALL and child.is_visible_in_tree() and not (child is BaseButton and (child as BaseButton).disabled):
			child.grab_focus()
			return


## Places something at a spot of the 1920 x 1080 screen; larger screens show more of the room around it.
func _put(control: Control, rect: Rect2) -> void:
	add_child(control)
	control.set_anchors_preset(PRESET_CENTER)
	control.offset_left = rect.position.x - 960.0
	control.offset_top = rect.position.y - 540.0
	control.offset_right = rect.end.x - 960.0
	control.offset_bottom = rect.end.y - 540.0


# --- parts --------------------------------------------------------------------------------------

static func lettering(font_size: int, color: Color, centered := false) -> Label:
	var label := writing(font_size, color, centered)
	label.add_theme_font_override("font", FONT)
	return label


static func writing(font_size: int, color: Color, centered := false) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", serif())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


static func serif() -> Font:
	if _serif == null:
		_serif = SystemFont.new()
		_serif.font_names = SERIF
	return _serif


## A thin line with a jewel in the middle.
static func ornament(width := 420.0) -> Control:
	var line := Control.new()
	line.custom_minimum_size.y = 26
	line.mouse_filter = MOUSE_FILTER_IGNORE
	line.draw.connect(func() -> void:
		var c := line.size * 0.5
		for s: float in [-1.0, 1.0]:
			line.draw_line(c + Vector2(s * 20, 0), c + Vector2(s * width * 0.5, 0), Color(INK, 0.6), 1.2, true)
			jewel(line, c + Vector2(s * 13, 0), 3.0, Color(INK, 0.75))
		jewel(line, c, 6.5, RED))
	return line


static func jewel(on: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	on.draw_colored_polygon([at + Vector2(0, -r * 1.2), at + Vector2(r, 0), at + Vector2(0, r * 1.2), at + Vector2(-r, 0)], color)


## The darker strip behind the line that is pointed at.
static func band(on: Control) -> void:
	var s := on.size
	on.draw_rect(Rect2(0, 0, s.x, s.y), Color(INK, 0.13))
	for y: float in [0.5, s.y - 0.5]:
		on.draw_line(Vector2(0, y), Vector2(s.x, y), Color(INK, 0.6), 1.0)


## One line with a name on the left and a control on the right.
func add_row(title: String, control: Control, hint: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 44
	var label := lettering(27, INK)
	label.text = title
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.size_flags_vertical = SIZE_SHRINK_CENTER
	var inset := StyleBoxEmpty.new()
	inset.content_margin_left = 22
	label.add_theme_stylebox_override("normal", inset)
	row.add_child(label)
	control.custom_minimum_size = Vector2(330, 40)
	control.size_flags_vertical = SIZE_SHRINK_CENTER
	control.focus_mode = FOCUS_ALL
	control.mouse_filter = MOUSE_FILTER_PASS
	row.add_child(control)
	row.draw.connect(func() -> void:
		if control.has_focus():
			band(row))
	row.mouse_entered.connect(control.grab_focus)
	control.mouse_entered.connect(control.grab_focus)
	control.focus_entered.connect(func() -> void:
		explain(hint)
		row.queue_redraw())
	control.focus_exited.connect(func() -> void:
		explain()
		row.queue_redraw())
	column.add_child(row)
	return row


func add_button(text: String, action: Callable, hint := "", box: Container = null) -> MenuEntry:
	var button := MenuEntry.new()
	button.text = text
	button.pressed.connect(action)
	if not hint.is_empty():
		button.focus_entered.connect(explain.bind(hint))
		button.focus_exited.connect(explain)
	(box if box else column).add_child(button)
	return button
