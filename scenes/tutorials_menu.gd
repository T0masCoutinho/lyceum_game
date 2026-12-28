extends Control

signal closed

const GOLD := Color("#E3B568")
const CREAM := Color("#F4E9D1")
const MUTED := Color("#BFB9C5")
const MAIN_FONT := preload("res://fonts/caesar-dressing/CaesarDressing-Regular.ttf")

const PAGES := [
	{
		"title": "WELCOME TO THE DEBATE",
		"subtitle": "01 / THE BASICS",
		"quote": "A debate is won with preparation, my friend, not merely with a loud voice.",
		"body": "You are Atlas, facing an opponent in a battle of ideas.\n\nDuring your turn, choose an argument from your hand. Your opponent will answer, and the game will evaluate the exchange.\n\nThe debate has two main phases: presenting arguments and countering the ideas presented against you.",
		"tip": "You can revisit these lessons at any time from the Pause menu."
	},
	{
		"title": "CHOOSE YOUR ARGUMENT",
		"subtitle": "02 / YOUR HAND",
		"quote": "The strongest argument is the one you choose at the right moment.",
		"body": "Your hand contains three argument cards. Each card presents an idea and belongs to a particular type.\n\nHover over a card to read it more clearly, then select it to submit your argument. During the tutorial, your first choice helps introduce the debate mechanics.\n\nRead the idea and its type before committing to it.",
		"tip": "Once an argument is submitted, let the dialogue finish before your next action."
	},
	{
		"title": "ANSWER YOUR OPPONENT",
		"subtitle": "03 / COUNTER-ARGUMENTS",
		"quote": "Every claim invites a question. Every question deserves an answer.",
		"body": "In the argument phase, Atlas speaks first and the opponent responds.\n\nIn the counter-argument phase, the opponent opens with an idea and you must answer it using one of your available cards.\n\nPay attention to the opponent's argument before making your choice: its type matters, not just its wording.",
		"tip": "Watch the opponent's argument bubble to identify its type."
	},
	{
		"title": "UNDERSTAND THE TYPES",
		"subtitle": "04 / THE TYPE CHART",
		"quote": "Logic, religion, ethics and society: each illuminates a different corner of the truth.",
		"body": "Arguments are divided into four types:\n\nLOGIC — reasoning and consistency.\nRELIGION — faith and spiritual belief.\nETHICS — right, wrong and responsibility.\nSOCIETY — communities and social life.\n\nOpen the CHART button during a debate to see how the types interact. Use the chart when deciding which argument can counter another.",
		"tip": "The chart explains the relationships: you do not need to memorise them."
	},
	{
		"title": "BUILD COMBOS, WIN POINTS",
		"subtitle": "05 / THE SCORE",
		"quote": "A single victory is useful. Consistency is what changes the course of a debate.",
		"body": "Winning consecutive exchanges builds a combo. The combo counter appears on the right-hand side of the screen.\n\nWhen your combo reaches the opponent's break threshold, you earn a point and the combo resets. The opponent can also earn points by building a combo.\n\nThe scoreboard at the top shows the points earned by Atlas and the opponent.",
		"tip": "The combo threshold may change between opponents."
	},
	{
		"title": "YOUR TOOLS",
		"subtitle": "06 / CONTROLS & PROGRESS",
		"quote": "A capable thinker uses every resource at their disposal. That includes this guide.",
		"body": "ARGUMENT CARDS — hover to inspect and click to play.\nCHART — review the relationship between argument types.\nOPPONENT — click the character to view their information.\nDIALOGUE — click or press the confirm key to continue when prompted.\nPAUSE — press Esc to open the pause menu and access Save, Load, Options and Tutorials.\n\nFrom this screen, use Previous and Next to read each lesson. Back returns you to the paused game.",
		"tip": "Good luck, Atlas. Make your words count."
	}
]


var _page_index: int = 0
var _closing: bool = false
var _panel: Panel
var _heading: Label
var _counter: Label
var _guide_heading: Label
var _guide_description: Label
var _quote: Label
var _page_subtitle: Label
var _page_title: Label
var _body: RichTextLabel
var _tip: Label
var _previous_button: Button
var _next_button: Button
var _back_button: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group("tutorials_menu")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_update_page()
	resized.connect(_layout_ui)
	call_deferred("_layout_ui")

func _style(bg: Color, outline: Color, border_width: int = 1, radius: int = 10) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = outline
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	return style

func _label(text_value: String, font_size: int, color: Color, decorative: bool = false) -> Label:
	var label := Label.new()
	label.text = text_value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	if decorative:
		label.add_theme_font_override("font", MAIN_FONT)
	return label

func _button(text_value: String) -> Button:
	var button := Button.new()
	button.text = text_value
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", MAIN_FONT)
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_color_override("font_hover_color", GOLD)
	button.add_theme_color_override("font_pressed_color", GOLD.darkened(0.2))
	button.add_theme_color_override("font_disabled_color", Color("#777480"))
	button.add_theme_stylebox_override("normal", _style(Color("#24232E"), Color("#5D5143")))
	button.add_theme_stylebox_override("hover", _style(Color("#312C35"), GOLD))
	button.add_theme_stylebox_override("pressed", _style(Color("#3A3033"), GOLD))
	button.add_theme_stylebox_override("disabled", _style(Color("#1D1D27"), Color("#353340")))
	return button

func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = Color("#10101B")
	background.color.a = 0.96
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	_panel = Panel.new()
	_panel.name = "TutorialPanel"
	_panel.add_theme_stylebox_override("panel", _style(Color("#191925"), Color("#786646"), 1, 13))
	add_child(_panel)

	_heading = _label("APHIDNOS' FIELD NOTES", 29, CREAM, true)
	_panel.add_child(_heading)

	_counter = _label("01 OF 06", 15, GOLD, true)
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_panel.add_child(_counter)

	_guide_heading = _label("APHIDNOS", 22, GOLD, true)
	_panel.add_child(_guide_heading)

	_guide_description = _label("Your guide to the art of debating", 15, MUTED)
	_panel.add_child(_guide_description)

	_quote = _label("", 17, CREAM)
	_panel.add_child(_quote)

	_page_subtitle = _label("", 15, GOLD, true)
	_panel.add_child(_page_subtitle)

	_page_title = _label("", 28, CREAM, true)
	_panel.add_child(_page_title)

	_body = RichTextLabel.new()
	_body.bbcode_enabled = false
	_body.scroll_active = true
	_body.scroll_following = false
	_body.fit_content = false
	_body.mouse_filter = Control.MOUSE_FILTER_STOP
	_body.add_theme_color_override("default_color", CREAM)
	_body.add_theme_font_size_override("normal_font_size", 19)
	_body.add_theme_constant_override("line_separation", 7)
	_panel.add_child(_body)

	_tip = _label("", 15, GOLD)
	_panel.add_child(_tip)

	_back_button = _button("BACK TO PAUSE")
	_back_button.pressed.connect(_close)
	_panel.add_child(_back_button)

	_previous_button = _button("PREVIOUS")
	_previous_button.pressed.connect(func() -> void: _change_page(-1))
	_panel.add_child(_previous_button)

	_next_button = _button("NEXT")
	_next_button.pressed.connect(func() -> void: _change_page(1))
	_panel.add_child(_next_button)

func _layout_ui() -> void:
	if not is_instance_valid(_panel):
		return

	var viewport_size := get_viewport_rect().size
	var padding := 24.0
	var panel_width := minf(1100.0, viewport_size.x - padding * 2.0)
	var panel_height := minf(690.0, viewport_size.y - padding * 2.0)
	_panel.position = (viewport_size - Vector2(panel_width, panel_height)) / 2.0
	_panel.size = Vector2(panel_width, panel_height)

	var left := 46.0
	var top := 25.0
	var right := panel_width - 46.0
	var narrow := panel_width < 820.0

	_heading.position = Vector2(left, top)
	_heading.size = Vector2(panel_width - 270.0, 48.0)
	_counter.position = Vector2(right - 115.0, top + 8.0)
	_counter.size = Vector2(115.0, 27.0)

	var content_top := 115.0
	var footer_top := panel_height - 82.0
	var left_width := 210.0 if not narrow else 0.0
	var content_left := left + left_width + 40.0 if not narrow else left
	var content_width := right - content_left

	_guide_heading.visible = not narrow
	_guide_description.visible = not narrow
	_quote.visible = not narrow

	_guide_heading.position = Vector2(left, content_top + 9.0)
	_guide_heading.size = Vector2(left_width, 32.0)
	_guide_description.position = Vector2(left, content_top + 49.0)
	_guide_description.size = Vector2(left_width, 53.0)
	_quote.position = Vector2(left, content_top + 133.0)
	_quote.size = Vector2(left_width, maxf(80.0, footer_top - content_top - 165.0))

	_page_subtitle.position = Vector2(content_left, content_top)
	_page_subtitle.size = Vector2(content_width, 27.0)
	_page_title.position = Vector2(content_left, content_top + 35.0)
	_page_title.size = Vector2(content_width, 52.0)

	_tip.position = Vector2(content_left, footer_top - 49.0)
	_tip.size = Vector2(content_width, 39.0)
	_body.position = Vector2(content_left, content_top + 105.0)
	_body.size = Vector2(content_width, maxf(60.0, footer_top - content_top - 165.0))

	_back_button.position = Vector2(left, footer_top)
	_back_button.size = Vector2(194.0, 46.0)
	_next_button.position = Vector2(right - 132.0, footer_top)
	_next_button.size = Vector2(132.0, 46.0)
	_previous_button.position = Vector2(right - 281.0, footer_top)
	_previous_button.size = Vector2(132.0, 46.0)

func _update_page() -> void:
	var page: Dictionary = PAGES[_page_index]
	_page_title.text = page["title"]
	_page_subtitle.text = page["subtitle"]
	_quote.text = '“' + page["quote"] + '”'
	_body.text = page["body"]
	_body.scroll_to_line(0)
	_tip.text = "APHIDNOS SAYS:   " + page["tip"]
	_counter.text = "%02d OF %02d" % [_page_index + 1, PAGES.size()]
	_previous_button.disabled = _page_index == 0
	_next_button.text = "FINISH" if _page_index == PAGES.size() - 1 else "NEXT"

func _change_page(direction: int) -> void:
	var next_index: int = _page_index + direction
	if next_index >= PAGES.size():
		_close()
		return
	_page_index = clampi(next_index, 0, PAGES.size() - 1)
	_update_page()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_close()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_LEFT:
			_change_page(-1)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_RIGHT:
			_change_page(1)
			get_viewport().set_input_as_handled()

func _close() -> void:
	if _closing:
		return
	_closing = true
	closed.emit()
	queue_free()
