extends Control

signal closed

const GOLD := Color("#E3B568")
const CREAM := Color("#F4E9D1")
const MUTED := Color("#B3ABAE")
const MAIN_FONT := preload("res://fonts/caesar-dressing/CaesarDressing-Regular.ttf")

var _panel: PanelContainer
var _preview: Label
var _master_value: Label
var _music_value: Label
var _resolution_select: OptionButton
var _fullscreen_check: CheckButton
var _font_select: OptionButton

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("options_menu")
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_resize_ui()
	get_viewport().size_changed.connect(_resize_ui)

func _make_style(fill: Color, outline: Color, radius: int = 12) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(12)
	return style

func _label(text_value: String, size: int = 22, color: Color = CREAM) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_override("font", MAIN_FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _section(text_value: String) -> Label:
	var label := _label(text_value, 23, GOLD)
	label.custom_minimum_size.y = 34.0
	return label

func _horizontal_line() -> HSeparator:
	var line := HSeparator.new()
	line.add_theme_stylebox_override("separator", _make_style(Color.TRANSPARENT, GOLD.darkened(0.55), 0))
	return line

func _make_slider_row(parent: VBoxContainer, title: String, initial: float, callback: Callable) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	var title_label := _label(title, 21)
	title_label.custom_minimum_size.x = 195
	row.add_child(title_label)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 1
	slider.value = initial
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.y = 38
	row.add_child(slider)
	var value_label := _label("%d%%" % roundi(initial), 20, GOLD)
	value_label.custom_minimum_size.x = 70
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)
	slider.value_changed.connect(func(value: float) -> void:
		value_label.text = "%d%%" % roundi(value)
		callback.call(value)
	)
	return value_label

func _build_ui() -> void:
	var background := ColorRect.new()
	background.name = "DimBackground"
	background.color = Color("#0F1020F0")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(background)

	_panel = PanelContainer.new()
	_panel.name = "OptionsPanel"
	_panel.add_theme_stylebox_override("panel", _make_style(Color("#171721"), GOLD))
	add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_top", 15)
	margin.add_theme_constant_override("margin_bottom", 15)
	_panel.add_child(margin)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 5)
	margin.add_child(content)

	var heading := _label("OPTIONS", 43, CREAM)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(heading)
	content.add_child(_horizontal_line())

	content.add_child(_section("AUDIO"))
	_master_value = _make_slider_row(content, "Master Volume", GameSettings.master_volume, GameSettings.set_master_volume)
	_music_value = _make_slider_row(content, "Music Volume", GameSettings.music_volume, GameSettings.set_music_volume)

	content.add_child(_horizontal_line())
	content.add_child(_section("DISPLAY"))

	var res_row := HBoxContainer.new()
	content.add_child(res_row)
	var res_title := _label("Resolution", 21)
	res_title.custom_minimum_size.x = 195
	res_row.add_child(res_title)
	_resolution_select = OptionButton.new()
	_resolution_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_option(_resolution_select)
	for i in GameSettings.RESOLUTIONS.size():
		var res: Vector2i = GameSettings.RESOLUTIONS[i]
		_resolution_select.add_item("%d x %d" % [res.x, res.y], i)
	_resolution_select.select(GameSettings.resolution_index)
	_resolution_select.item_selected.connect(func(i: int) -> void:
		GameSettings.set_resolution(i)
		_fullscreen_check.set_pressed_no_signal(false)
	)
	res_row.add_child(_resolution_select)

	var full_row := HBoxContainer.new()
	content.add_child(full_row)
	var full_title := _label("Fullscreen", 21)
	full_title.custom_minimum_size.x = 195
	full_row.add_child(full_title)
	_fullscreen_check = CheckButton.new()
	_fullscreen_check.button_pressed = GameSettings.fullscreen
	_fullscreen_check.toggled.connect(GameSettings.set_fullscreen)
	full_row.add_child(_fullscreen_check)

	content.add_child(_horizontal_line())
	content.add_child(_section("DIALOGUE"))

	var font_row := HBoxContainer.new()
	content.add_child(font_row)
	var font_title := _label("Dialogue Font", 21)
	font_title.custom_minimum_size.x = 195
	font_row.add_child(font_title)
	_font_select = OptionButton.new()
	_font_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_option(_font_select)
	_font_select.add_item("Caesar Dressing (Original)", 0)
	_font_select.add_item("Odins Spear Ragged Hollow", 1)
	_font_select.select(GameSettings.dialogue_font)
	_font_select.item_selected.connect(func(i: int) -> void:
		GameSettings.set_dialogue_font(i)
		_update_preview()
	)
	font_row.add_child(_font_select)

	_preview = _label("The quick brown fox jumps over the lazy dog.", 24)
	_preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview.custom_minimum_size.y = 43
	content.add_child(_preview)
	_update_preview()

	var hint := _label("Changes are saved automatically", 16, MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(hint)

	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size.y = 48
	back.add_theme_font_override("font", MAIN_FONT)
	back.add_theme_font_size_override("font_size", 26)
	back.add_theme_color_override("font_color", CREAM)
	back.add_theme_color_override("font_hover_color", GOLD)
	back.add_theme_stylebox_override("normal", _make_style(Color("#24232B"), GOLD.darkened(0.45), 6))
	back.add_theme_stylebox_override("hover", _make_style(Color("#36303A"), GOLD, 6))
	back.add_theme_stylebox_override("pressed", _make_style(Color("#41302D"), GOLD, 6))
	back.pressed.connect(_close)
	content.add_child(back)

func _style_option(option: OptionButton) -> void:
	option.add_theme_font_override("font", MAIN_FONT)
	option.add_theme_font_size_override("font_size", 19)
	option.add_theme_color_override("font_color", CREAM)
	option.add_theme_stylebox_override("normal", _make_style(Color("#292832"), GOLD.darkened(0.4), 5))
	option.add_theme_stylebox_override("hover", _make_style(Color("#34313C"), GOLD, 5))

func _update_preview() -> void:
	_preview.add_theme_font_override("font", GameSettings.get_dialogue_font())

func _resize_ui() -> void:
	if _panel == null:
		return
	var viewport_size := get_viewport_rect().size
	var logical_size := Vector2(790, 594)
	var factor := minf(1.0, minf(viewport_size.x / 830.0, viewport_size.y / 625.0))
	_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_panel.size = logical_size
	_panel.scale = Vector2.ONE * factor
	_panel.position = (viewport_size - logical_size * factor) / 2.0

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()

func _close() -> void:
	closed.emit()
	queue_free()
