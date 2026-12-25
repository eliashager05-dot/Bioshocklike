class_name Hud
extends CanvasLayer
## In-game overlay: crosshair, prompts, subtitles, document reader and pause menu.

const INK := Color("2a2118")
const PAPER := Color("d9c9a3")
const BRASS := Color("d8b26a")

var _dot: Panel
var _prompt: Label
var _hold: ProgressBar
var _notice: Label
var _subtitle: RichTextLabel
var _reader: Control
var _reader_title: Label
var _reader_date: Label
var _reader_body: Label
var _reader_signature: Label
var _menu: Control
var _load_button: Button
var _title_box: Control
var _objective: Label
var _objective_tween: Tween
var _goal := ""
var _menu_goal: VBoxContainer  ## The current errand, in the pause menu.
var _title: Label
var _title_sub: Label
var _fade: ColorRect
var _face: ColorRect  ## Edges of the evening face the player looks through.
var _debug: Label
var _notice_tween: Tween
var _subtitle_tween: Tween
var _serif := SystemFont.new()
var _opened_frame := 0
var _vitals: Control
var _health_bar: ProgressBar
var _energy_bar: ProgressBar
var _ability_name: Label
var _ammo: Label
var _marker: Control
var _marker_tween: Tween
var _hurt: ColorRect
var _death: Label
var _start: Control
var _saved: Label
var _weapon_name: Label
var _satchel: Control
var _satchel_list: VBoxContainer
var _satchel_notes: Label
var _workshop: Control
var _workshop_list: VBoxContainer
var _workshop_purse: Label
var _choice: Control
var _choice_title: Label
var _choice_text: Label
var _choice_list: VBoxContainer
var _purse: Label
var _purse_tween: Tween
var _boss_box: Control
var _boss_bar: ProgressBar
var _boss_name: Label
var _boss: Health


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_serif.font_names = ["Constantia", "Georgia", "Times New Roman", "serif"]
	_build_overlay()
	_build_combat()
	_build_reader()
	_build_menu()
	_build_satchel()
	_build_workshop()
	_build_choice()
	_connect_events()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	create_tween().tween_property(_fade, "color:a", 0.0, 3.0).set_ease(Tween.EASE_IN)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _menu and not _menu.visible and not _is_paused_by_window() and not (_start and _start.visible) \
			and not OS.has_feature("no_autopause") and not get_tree().has_meta("automation"):
		_set_menu(true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if (_start and _start.visible) or _choice.visible:
			return
		if _menu.visible:  # On top of everything else: it also opens by itself when the window loses the focus.
			_set_menu(false)
		elif _reader.visible:
			_close_reader()
		elif _satchel.visible:
			_toggle_satchel()
		elif _workshop.visible:
			_leave_workshop()
		else:
			_set_menu(true)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and _reader.visible and not _menu.visible \
			and Engine.get_process_frames() > _opened_frame + 5:
		_close_reader()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inventory") and not _reader.visible and not _menu.visible and not _workshop.visible and not _choice.visible \
			and not (_start and _start.visible):
		_toggle_satchel()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("debug_overlay"):
		_debug.visible = not _debug.visible


func _is_paused_by_window() -> bool:
	return _satchel.visible or _workshop.visible or _choice.visible


## Opens or closes a window that stops the game.
func _show_window(window: Control, open: bool) -> void:
	window.visible = open
	get_tree().paused = open
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED


func _process(_delta: float) -> void:
	if _boss_box.visible:
		var here := is_instance_valid(_boss) and not _boss.is_dead()
		_boss_box.visible = here
		if here:
			_boss_bar.value = _boss.current / _boss.maximum
	if _debug.visible:
		var player := get_tree().get_first_node_in_group("player") as Player
		_debug.text = "%d FPS   %.1f m/s   %v" % [Engine.get_frames_per_second(),
				player.ground_speed(), player.global_position.snappedf(0.1)]


func _connect_events() -> void:
	Events.focus_changed.connect(func(text: String, usable: bool) -> void:
		_prompt.text = text
		_prompt.modulate = Color.WHITE if usable else Color(1, 1, 1, 0.5)
		_dot.modulate = Color(1.0, 0.8, 0.45) if usable else Color(1, 1, 1, 0.55))
	Events.hold_progressed.connect(func(ratio: float) -> void:
		_hold.value = ratio
		_hold.visible = ratio > 0.0)
	Events.notice_requested.connect(_show_notice)
	Events.subtitle_requested.connect(_show_subtitle)
	Events.document_opened.connect(_open_reader)
	Events.title_requested.connect(_show_title)
	Events.objective_changed.connect(_show_objective)
	Events.fade_requested.connect(func(darkness: float, seconds: float) -> void:
		create_tween().tween_property(_fade, "color:a", darkness, seconds))
	Events.fragments_changed.connect(_on_fragments)
	Events.workshop_opened.connect(_open_workshop)
	Events.choice_requested.connect(_ask)
	Events.boss_appeared.connect(_on_boss)
	_connect_combat()


## Words of the story wait while the game is paused; nobody could read them behind a menu.
func _story_tween() -> Tween:
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	return tween


func _show_notice(text: String) -> void:
	_notice.text = text
	if _notice_tween:
		_notice_tween.kill()
	_notice_tween = create_tween()
	_notice_tween.tween_property(_notice, "modulate:a", 1.0, 0.15)
	_notice_tween.tween_interval(2.6)
	_notice_tween.tween_property(_notice, "modulate:a", 0.0, 0.8)


func _show_subtitle(speaker: String, text: String, seconds: float) -> void:
	if _subtitle_tween:
		_subtitle_tween.kill()
	_subtitle.text = "" if text.is_empty() else "[center][color=#d8b26a]%s[/color]  %s[/center]" \
			% [speaker, text]
	_subtitle_tween = _story_tween()
	_subtitle_tween.tween_interval(seconds)
	_subtitle_tween.tween_callback(func() -> void: _subtitle.text = "")


## Small line in the upper left corner: comes when it changes, stays readable in the satchel.
func _show_objective(text: String) -> void:
	_goal = text
	_objective.text = text
	_menu_goal.visible = not text.is_empty()
	(_menu_goal.get_child(1) as Label).text = text
	if _objective_tween:
		_objective_tween.kill()
	if text.is_empty():
		_objective.modulate.a = 0.0
		return
	_objective_tween = _story_tween()
	_objective_tween.tween_property(_objective, "modulate:a", 1.0, 0.8)
	_objective_tween.tween_interval(9.0)
	_objective_tween.tween_property(_objective, "modulate:a", 0.0, 2.0)


func _show_title(title: String, subtitle: String) -> void:
	_title.text = title
	_title_sub.text = subtitle
	var tween := _story_tween()
	tween.tween_property(_title_box, "modulate:a", 1.0, 2.5)
	tween.tween_interval(5.0)
	tween.tween_property(_title_box, "modulate:a", 0.0, 2.5)


func _lock_player(locked: bool) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player and not player.is_dead():  # The dead get their hands back when they wake up.
		player.controls_locked = locked


func _open_reader(document: DocumentData) -> void:
	_reader_title.text = document.title
	_reader_date.text = document.date
	_reader_body.text = document.body
	_reader_signature.text = document.signature
	_opened_frame = Engine.get_process_frames()
	_reader.visible = true
	_reader.modulate.a = 0.0
	create_tween().tween_property(_reader, "modulate:a", 1.0, 0.2)
	_lock_player(true)


func _close_reader() -> void:
	_reader.visible = false
	Sfx.play_ui("paper", -10.0)
	Events.document_closed.emit()
	# Unlock a moment later so the closing key press does not reopen the document.
	await get_tree().create_timer(0.12).timeout
	if not _reader.visible:
		_lock_player(false)


func _set_menu(open: bool) -> void:
	if open:
		_load_button.disabled = not SaveGame.exists()
		_load_button.text = "Noch kein Speicherstand" if _load_button.disabled else "Letzten Speicherstand laden"
	_menu.visible = open
	get_tree().paused = open
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if not open:
		Settings.save()


# --- construction -------------------------------------------------------------------------------

func _build_overlay() -> void:
	_dot = Panel.new()
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE  # Sits where the captured mouse is and would swallow every movement.
	var dot_style := StyleBoxFlat.new()
	dot_style.bg_color = Color.WHITE
	dot_style.set_corner_radius_all(3)
	_dot.add_theme_stylebox_override("panel", dot_style)
	_dot.modulate = Color(1, 1, 1, 0.55)
	_place(_dot, Vector2(0.5, 0.5), Rect2(-2.5, -2.5, 5, 5))
	_prompt = _label(24, Color.WHITE, true)
	_place(_prompt, Vector2(0.5, 0.5), Rect2(-500, 48, 1000, 36))
	_hold = ProgressBar.new()
	_hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hold.max_value = 1.0
	_hold.show_percentage = false
	_hold.visible = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = BRASS
	_hold.add_theme_stylebox_override("fill", fill)
	_place(_hold, Vector2(0.5, 0.5), Rect2(-90, 90, 180, 5))
	_notice = _label(24, Color("f0e6d2"), true)
	_notice.modulate.a = 0.0
	_place(_notice, Vector2(0.5, 1.0), Rect2(-700, -260, 1400, 40))
	_subtitle = RichTextLabel.new()
	_subtitle.bbcode_enabled = true
	_subtitle.scroll_active = false
	_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle.add_theme_font_size_override("normal_font_size", 27)
	_subtitle.add_theme_constant_override("outline_size", 8)
	_subtitle.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_subtitle.z_index = 1  # Readable on a black screen.
	_place(_subtitle, Vector2(0.5, 1.0), Rect2(-560, -190, 1120, 110))
	_objective = _label(24, Color("f0e6d2"), false)
	_objective.modulate.a = 0.0
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place(_objective, Vector2.ZERO, Rect2(48, 44, 540, 130))
	_title_box = Control.new()
	_title_box.modulate.a = 0.0
	_title_box.z_index = 1
	_title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_title_box, Vector2(0.5, 0.5), Rect2(-800, -330, 1600, 200))
	_title = _label(92, BRASS, true)
	_title.size = Vector2(1600, 110)
	_title_sub = _label(26, Color("f0e6d2"), true)
	_title_sub.position = Vector2(0, 118)
	_title_sub.size = Vector2(1600, 40)
	_title_box.add_child(_title)
	_title_box.add_child(_title_sub)
	_debug = _label(18, Color.WHITE, false)
	_debug.visible = false
	_place(_debug, Vector2.ZERO, Rect2(16, 12, 900, 30))
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)


func _on_mask_changed(worn: float, cracked: float) -> void:
	var mask := _face.material as ShaderMaterial
	_face.visible = worn > 0.001
	mask.set_shader_parameter("worn", worn)
	mask.set_shader_parameter("cracked", cracked)


func _build_combat() -> void:
	_hurt = ColorRect.new()
	_hurt.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hurt := ShaderMaterial.new()
	hurt.shader = load("res://assets/shaders/hurt.gdshader")
	_hurt.material = hurt
	add_child(_hurt)
	var face := ColorRect.new()
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mask := ShaderMaterial.new()
	mask.shader = load("res://assets/shaders/mask.gdshader")
	face.material = mask
	face.visible = false
	add_child(face)
	_face = face
	Events.mask_changed.connect(_on_mask_changed)
	_vitals = Control.new()
	_vitals.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vitals.modulate.a = 0.0
	_place(_vitals, Vector2(0, 1), Rect2(64, -118, 340, 80))
	_health_bar = _bar(_vitals, 0.0, 340.0, Color("b8412f"))
	_energy_bar = _bar(_vitals, 26.0, 250.0, Color("6fa8e8"))
	_energy_bar.visible = false
	_ability_name = _label(18, Color("bcd4f2"), false)
	_ability_name.position = Vector2(0, 42)
	_vitals.add_child(_ability_name)
	_ammo = _label(46, Color("f0e6d2"), false)
	_ammo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ammo.visible = false
	_place(_ammo, Vector2(1, 1), Rect2(-364, -124, 300, 64))
	_weapon_name = _label(18, Color("f0e6d2", 0.75), false)
	_weapon_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(_weapon_name, Vector2(1, 1), Rect2(-464, -66, 400, 26))
	_saved = _label(18, BRASS, false)
	_saved.text = "Gespeichert"
	_saved.modulate.a = 0.0
	_saved.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(_saved, Vector2(1, 0), Rect2(-264, 28, 200, 26))
	_marker = Control.new()
	_marker.modulate.a = 0.0
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_marker, Vector2(0.5, 0.5), Rect2(0, 0, 0, 0))
	_marker.draw.connect(func() -> void:
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_marker.draw_line(d * 7.0, d * 14.0, Color.WHITE, 2.0, true))
	_boss_box = Control.new()
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.visible = false
	_place(_boss_box, Vector2(0.5, 0), Rect2(-330, 54, 660, 60))
	_boss_name = _label(24, Color("f0e6d2"), true)
	_boss_name.size = Vector2(660, 30)
	_boss_box.add_child(_boss_name)
	_boss_bar = _bar(_boss_box, 38.0, 660.0, Color("c9762f"))
	_death = _label(54, Color("d9c9a3"), true)
	_death.text = "Noch nicht vergessen."
	_death.modulate.a = 0.0
	_place(_death, Vector2(0.5, 0.5), Rect2(-700, -40, 1400, 80))


func _bar(parent: Control, y: float, width: float, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.value = 1.0
	bar.step = 0.001
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.02, 0.02, 0.025, 0.65)
	back.border_color = Color(BRASS, 0.8)
	back.set_border_width_all(2)
	back.set_expand_margin_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", fill)
	parent.add_child(bar)
	bar.position = Vector2(0, y)
	bar.size = Vector2(width, 12)
	bar.custom_minimum_size.y = 12
	return bar


func _connect_combat() -> void:
	Events.health_changed.connect(func(now: float, most: float) -> void:
		_vitals.modulate.a = 1.0
		create_tween().tween_property(_health_bar, "value", now / most, 0.2)
		(_hurt.material as ShaderMaterial).set_shader_parameter("low", 1.0 - smoothstep(0.1, 0.45, now / most)))
	Events.energy_changed.connect(func(now: float, most: float) -> void: _energy_bar.value = now / most)
	Events.ability_changed.connect(func(ability: Ability) -> void:
		_vitals.modulate.a = 1.0
		_energy_bar.visible = true
		_ability_name.text = ability.title
		((_energy_bar.get_theme_stylebox("fill")) as StyleBoxFlat).bg_color = ability.color)
	Events.weapon_changed.connect(func(title: String) -> void: _weapon_name.text = title)
	Events.saved.connect(func() -> void:
		var tween := create_tween()
		tween.tween_property(_saved, "modulate:a", 0.8, 0.3)
		tween.tween_interval(1.6)
		tween.tween_property(_saved, "modulate:a", 0.0, 0.8))
	Events.ammo_changed.connect(func(loaded: int, reserve: int) -> void:
		_vitals.modulate.a = 1.0
		_ammo.visible = true
		_ammo.text = "%d  |  %d" % [loaded, reserve]
		_ammo.modulate = Color(1.0, 0.5, 0.4) if loaded == 0 else Color.WHITE)
	Events.hit_confirmed.connect(_show_marker)
	Events.player_hurt.connect(_on_player_hurt)
	Events.player_died.connect(func() -> void:
		_reader.visible = false
		var tween := create_tween()
		tween.tween_property(_fade, "color:a", 1.0, 1.6)
		tween.parallel().tween_property(_death, "modulate:a", 1.0, 1.2).set_delay(0.8))
	Events.player_respawned.connect(func() -> void:
		create_tween().tween_property(_fade, "color:a", 0.0, 1.8)
		create_tween().tween_property(_death, "modulate:a", 0.0, 0.8))


func _show_marker(critical: bool, killed: bool) -> void:
	_marker.modulate = Color(1.0, 0.35, 0.25) if killed else (Color(1.0, 0.75, 0.3) if critical else Color.WHITE)
	_marker.scale = Vector2.ONE * (1.5 if killed or critical else 1.0)
	if _marker_tween:
		_marker_tween.kill()
	_marker_tween = create_tween()
	_marker_tween.tween_property(_marker, "modulate:a", 0.0, 0.3)


func _on_player_hurt(damage: Damage) -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	var side := Vector2.ZERO
	if player and is_instance_valid(damage.source) and damage.source != player:
		var local := player.view.camera.global_transform.affine_inverse() * damage.source.global_position
		side = Vector2(local.x, local.z).normalized()
	var material := _hurt.material as ShaderMaterial
	material.set_shader_parameter("side", side)
	create_tween().tween_method(func(v: float) -> void: material.set_shader_parameter("flash", v), 1.0, 0.0, 0.7)


func _build_reader() -> void:
	_reader = _dimmed(0.6)
	var sheet := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER
	style.set_content_margin_all(56)
	style.shadow_size = 30
	style.shadow_color = Color(0, 0, 0, 0.6)
	sheet.add_theme_stylebox_override("panel", style)
	sheet.custom_minimum_size = Vector2(760, 0)
	(_reader.get_child(0) as CenterContainer).add_child(sheet)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	sheet.add_child(box)
	_reader_title = _label(34, INK, false)
	_reader_date = _label(20, Color(INK, 0.7), false)
	_reader_body = _label(24, INK, false)
	_reader_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reader_body.custom_minimum_size.x = 640
	_reader_signature = _label(24, INK, false)
	_reader_signature.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var hint := _label(18, Color(INK, 0.6), true)
	hint.text = "[E] Weglegen"
	for label: Label in [_reader_title, _reader_date, _reader_body, _reader_signature, hint]:
		label.add_theme_constant_override("outline_size", 0)
		box.add_child(label)


func _build_menu() -> void:
	_menu = _dimmed(0.72)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size.x = 560
	(_menu.get_child(0) as CenterContainer).add_child(box)
	var heading := _label(58, BRASS, true)
	heading.text = "AURELIA"
	box.add_child(heading)
	_menu_goal = VBoxContainer.new()
	_menu_goal.add_theme_constant_override("separation", 2)
	_menu_goal.visible = false
	var caption := _label(18, BRASS, true)
	caption.text = "AKTUELLE AUFGABE"
	_menu_goal.add_child(caption)
	var goal := _label(24, Color("f0e6d2"), true)
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_menu_goal.add_child(goal)
	box.add_child(_menu_goal)
	_slider(box, "Mausempfindlichkeit", "mouse_sensitivity", 0.02, 0.4, 0.01)
	_slider(box, "Sichtfeld", "fov", 60.0, 100.0, 1.0)
	_slider(box, "Kopfbewegung", "head_bob", 0.0, 1.0, 0.05)
	_slider(box, "Kameraerschütterung", "camera_shake", 0.0, 1.0, 0.05)
	_slider(box, "Gesamtlautstärke", "master_volume", 0.0, 1.0, 0.05)
	_slider(box, "Musik", "music_volume", 0.0, 1.0, 0.05)
	_slider(box, "Umgebung", "ambience_volume", 0.0, 1.0, 0.05)
	_slider(box, "Effekte", "effects_volume", 0.0, 1.0, 0.05)
	_slider(box, "Stimmen", "voice_volume", 0.0, 1.0, 0.05)
	_difficulty(box)
	_choices(box, "Grafik", "quality", Array(Quality.TITLES))
	_toggle(box, "Y-Achse umkehren", "invert_y")
	_toggle(box, "Vollbild", "fullscreen")
	_button(box, "Weiter", func() -> void: _set_menu(false))
	_load_button = _button(box, "Letzten Speicherstand laden", _load_save)
	_button(box, "Spiel beenden", func() -> void:
		Settings.save()
		get_tree().quit())
	var help := _label(18, Color(1, 1, 1, 0.65), true)
	help.text = "WASD Bewegen   Umschalt Sprinten   Strg/C Ducken   Leertaste Springen\n" \
			+ "E Benutzen   F Lampe   F3 Leistungsanzeige\n" \
			+ "Linksklick Schießen   R Nachladen   1 bis 3 oder Mausrad Waffe\n" \
			+ "Rechtsklick Fähigkeit   Q nächste Fähigkeit   Tab Tasche und Splitter"
	box.add_child(help)


func _build_satchel() -> void:
	_satchel = _dimmed(0.72)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size.x = 760
	(_satchel.get_child(0) as CenterContainer).add_child(box)
	var heading := _label(46, BRASS, true)
	heading.text = "TASCHE"
	box.add_child(heading)
	_satchel_list = VBoxContainer.new()
	_satchel_list.add_theme_constant_override("separation", 10)
	box.add_child(_satchel_list)
	_satchel_notes = _label(20, Color("f0e6d2", 0.85), true)
	box.add_child(_satchel_notes)


## Everything the player owns. Clicking a line puts it in the hand.
func _toggle_satchel() -> void:
	var open := not _satchel.visible
	var player := get_tree().get_first_node_in_group("player") as Player
	if open and (player == null or player.is_dead()):
		return
	_show_window(_satchel, open)
	if not open:
		return
	for child in _satchel_list.get_children():
		child.free()
	var rig := player.weapons
	for weapon in rig.owned:
		var bonus: float = rig.power.get(weapon, 1.0)
		_button(_satchel_list, "%s%s      %d geladen, %d %s%s" % ["> " if weapon == rig.current else "", weapon.title, rig.magazines[weapon],
				rig.reserve.get(weapon.ammo_type, 0), WeaponRig.AMMO_NAMES[weapon.ammo_type],
				"      +%d %% Schaden" % roundi((bonus - 1.0) * 100.0) if bonus > 1.0 else ""], func() -> void:
			_toggle_satchel()
			rig.equip(weapon))
	for ability in player.abilities.owned:
		_button(_satchel_list, "%s%s      %d Residuum\n%s" % ["> " if ability == player.abilities.current else "", ability.title, ability.cost, ability.description],
				func() -> void:
			_toggle_satchel()
			player.abilities.select(ability))
	if not _goal.is_empty():
		var goal := _label(24, BRASS, true)
		goal.text = _goal
		_satchel_list.add_child(goal)
	_satchel_notes.text = "Leben %d von %d      Residuum %d von %d      Splitter %d" % [player.health.current, player.health.maximum,
			player.abilities.energy, player.abilities.maximum, player.progress.fragments]
	if rig.owned.is_empty() and player.abilities.owned.is_empty():
		_satchel_notes.text += "\nNoch trägst du nur dein eigenes Gewicht, Elian."


func show_start_menu() -> void:
	_start = _dimmed(0.35)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size.x = 420
	(_start.get_child(0) as CenterContainer).add_child(box)
	var heading := _label(92, BRASS, true)
	heading.text = "AURELIA"
	box.add_child(heading)
	if SaveGame.exists():
		_button(box, "Fortsetzen", _load_save)
	_button(box, "Neues Spiel", func() -> void:
		_start.visible = false
		_set_menu(false)
		_fade.color.a = 1.0
		create_tween().tween_property(_fade, "color:a", 0.0, 3.0))
	_difficulty(box)
	_button(box, "Beenden", func() -> void: get_tree().quit())
	_start.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _load_save() -> void:
	if not SaveGame.exists():
		_show_notice("Es gibt noch keinen Speicherstand.")
		return
	get_tree().paused = false
	get_tree().set_meta("load_save", true)
	get_tree().reload_current_scene()


func _dimmed(alpha: float) -> Control:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.025, 0.035, alpha)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.visible = false
	backdrop.z_index = 2
	add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(center)
	return backdrop


func _label(font_size: int, color: Color, centered: bool) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", _serif)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _place(control: Control, anchor: Vector2, rect: Rect2) -> void:
	add_child(control)
	control.anchor_left = anchor.x
	control.anchor_right = anchor.x
	control.anchor_top = anchor.y
	control.anchor_bottom = anchor.y
	control.offset_left = rect.position.x
	control.offset_top = rect.position.y
	control.offset_right = rect.end.x
	control.offset_bottom = rect.end.y


func _row(box: VBoxContainer, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := _label(22, Color("f0e6d2"), false)
	label.text = text
	label.custom_minimum_size.x = 270
	row.add_child(label)
	box.add_child(row)
	return row


func _slider(box: VBoxContainer, text: String, key: String, low: float, high: float,
		step: float) -> void:
	var row := _row(box, text)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = Settings.get(key)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(value: float) -> void:
		Settings.set(key, value)
		Settings.apply())
	row.add_child(slider)


func _toggle(box: VBoxContainer, text: String, key: String) -> void:
	var row := _row(box, text)
	var check := CheckButton.new()
	check.button_pressed = Settings.get(key)
	check.toggled.connect(func(on: bool) -> void:
		Settings.set(key, on)
		Settings.apply())
	row.add_child(check)


func _button(box: VBoxContainer, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_override("font", _serif)
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(action)
	box.add_child(button)
	return button


# --- difficulty, melting scale, decisions, boss ---------------------------------------------------

func _difficulty(box: VBoxContainer) -> void:
	_choices(box, "Schwierigkeit", "difficulty", Settings.LEVELS.map(func(l: DifficultyData) -> String: return l.title))


func _choices(box: VBoxContainer, text: String, key: String, titles: Array) -> void:
	var row := _row(box, text)
	var options := OptionButton.new()
	options.add_theme_font_override("font", _serif)
	options.add_theme_font_size_override("font_size", 22)
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for title: String in titles:
		options.add_item(title)
	options.selected = Settings.get(key)
	options.item_selected.connect(func(index: int) -> void:
		Settings.set(key, index)
		Settings.apply()
		Settings.save())
	options.draw.connect(func() -> void: options.selected = Settings.get(key))  # Both menus show the same value.
	row.add_child(options)


func _build_workshop() -> void:
	_workshop = _dimmed(0.78)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.custom_minimum_size.x = 940
	(_workshop.get_child(0) as CenterContainer).add_child(box)
	var heading := _label(46, BRASS, true)
	heading.text = "SCHMELZWAAGE"
	box.add_child(heading)
	_workshop_purse = _label(22, Color("f0e6d2"), true)
	box.add_child(_workshop_purse)
	_workshop_list = VBoxContainer.new()
	_workshop_list.add_theme_constant_override("separation", 5)
	box.add_child(_workshop_list)
	_button(box, "Fertig", _leave_workshop)


func _leave_workshop() -> void:
	_show_window(_workshop, false)
	SaveGame.request()


func _open_workshop() -> void:
	_fill_workshop()
	_show_window(_workshop, true)


func _fill_workshop() -> void:
	for child in _workshop_list.get_children():
		_workshop_list.remove_child(child)
		child.queue_free()
	var player := get_tree().get_first_node_in_group("player") as Player
	var progress := player.progress
	_workshop_purse.text = "Splitter: %d. Was du einschmilzt, wird ein Teil von dir." % progress.fragments
	for upgrade in progress.catalog:
		if not progress.is_known(upgrade):
			continue
		var tier := progress.tier(upgrade)
		var full := tier >= upgrade.costs.size()
		var button := Button.new()
		button.text = "%s   %s%s      %s      %s" % [upgrade.title, "●".repeat(tier), "○".repeat(upgrade.costs.size() - tier), upgrade.description,
				"fertig" if full else "%d Splitter" % upgrade.costs[tier]]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = not progress.can_buy(upgrade)
		button.add_theme_font_override("font", _serif)
		button.add_theme_font_size_override("font_size", 21)
		button.pressed.connect(func() -> void:
			if progress.buy(upgrade):
				Sfx.play_ui("vessel_open", -4.0)
				_fill_workshop())
		_workshop_list.add_child(button)


func _build_choice() -> void:
	_choice = _dimmed(0.78)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	box.custom_minimum_size.x = 820
	(_choice.get_child(0) as CenterContainer).add_child(box)
	_choice_title = _label(42, BRASS, true)
	_choice_text = _label(25, Color("f0e6d2"), true)
	_choice_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_choice_text.custom_minimum_size.x = 820
	_choice_list = VBoxContainer.new()
	_choice_list.add_theme_constant_override("separation", 12)
	for node: Control in [_choice_title, _choice_text, _choice_list]:
		box.add_child(node)


func _ask(title: String, text: String, options: PackedStringArray, answer: Callable) -> void:
	_choice_title.text = title
	_choice_text.text = text
	for child in _choice_list.get_children():
		_choice_list.remove_child(child)
		child.queue_free()
	for i in options.size():
		_button(_choice_list, options[i], func() -> void:
			_show_window(_choice, false)
			answer.call(i))
	_show_window(_choice, true)


func _on_fragments(count: int) -> void:
	if _purse == null:
		_purse = _label(22, Color("9fd8c8"), false)
		_place(_purse, Vector2(0, 1), Rect2(64, -156, 300, 30))
		_purse.modulate.a = 0.0
	_purse.text = "%d Splitter" % count
	if _purse_tween:
		_purse_tween.kill()
	_purse_tween = create_tween()
	_purse_tween.tween_property(_purse, "modulate:a", 1.0, 0.2)
	_purse_tween.tween_interval(4.0)
	_purse_tween.tween_property(_purse, "modulate:a", 0.0, 1.0)


func _on_boss(title: String, health: Health) -> void:
	_boss = health
	_boss_name.text = title
	_boss_box.visible = true
