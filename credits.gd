extends Control

signal closed

const GOLD := Color("#E3B568")
const CREAM := Color("#F4E9D1")
const MUTED := Color("#B3ABAE")
const MAIN_FONT := preload("res://fonts/caesar-dressing/CaesarDressing-Regular.ttf")

# Edit this list only. Each entry becomes a gold heading plus its lines.
const CREDITS := [
	{"title": "CREATED BY", "lines": ["TheTomTom", "Duosky"]},
	{"title": "PROJECT LEAD", "lines": ["TheTomTom"]},
	{"title": "LEAD PROGRAMER", "lines": ["TheTomTom"]},
	{"title": "ART LEAD", "lines": ["Duosky"]},
	{"title": "MUSIC", "lines": ["From a Game Dev Bundle bought by Duosky on Humble Bundle"]},
	{"title": "SFX", "lines": ["Extracted from Universfield and SoundReality on Pixabay"]},
	{"title": "BUILT WITH", "lines": ["Godot Engine", "Dialogue Manager"]},
	{"title": "CHECK OUT DUOSKY", "lines": ["https://duosky.pt"]},
]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("credits_menu")
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()

func _make_style(fill: Color, outline: Color, radius: int = 12) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(12)
	return style

func _label(text_value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", MAIN_FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color("#0F1020F0")
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(700, 520)
	panel.add_theme_stylebox_override("panel", _make_style(Color("#171721"), GOLD))
	center.add_child(panel)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	panel.add_child(margin)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)

	content.add_child(_label("CREDITS", 43, CREAM))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	for section in CREDITS:
		var heading := _label(section["title"], 26, GOLD)
		heading.custom_minimum_size.y = 44
		heading.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		list.add_child(heading)
		for line in section["lines"]:
			list.add_child(_label(line, 21, CREAM))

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

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()

func _close() -> void:
	closed.emit()
	queue_free()
