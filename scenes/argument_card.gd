
class_name ArgumentCard
extends Control

signal argument_submitted

# TEXTURA

@export_group("Small Balloon Textures")
@export var logic_balloon: Texture2D
@export var ethics_balloon: Texture2D
@export var religion_balloon: Texture2D
@export var society_balloon: Texture2D

@export_group("Expanded Balloon Textures")
@export var logic_expanded: Texture2D
@export var ethics_expanded: Texture2D
@export var religion_expanded: Texture2D
@export var society_expanded: Texture2D

@export_group("Category Icons")
@export var logic_icon: Texture2D
@export var ethics_icon: Texture2D
@export var religion_icon: Texture2D
@export var society_icon: Texture2D

# CONFIGURACAO

@export_group("Panel Layout")
@export var panel_width: float = 520.0
@export var panel_top_offset: float = 120.0
@export var screen_padding: float = 12.0
@export var texture_corner_margin: float = 20.0
@export var header_icon_size: float = 30.0

@export_group("Small Button Layout")
@export var small_icon_size: float = 30.0
@export var small_icon_x: float = 5.0
@export var title_left_margin: float = 42.0
@export var button_art_includes_text_and_icon: bool = false


# REFERENCIAS

@onready var button: TextureButton = $TextureButton
@onready var small_icon: TextureRect = $TextureButton/Icon
@onready var button_title: Label = $TextureButton/Title

@onready var expanded_panel: PanelContainer = $ExpandedPanel
@onready var content_margin: MarginContainer = $ExpandedPanel/Content
@onready var body_box: VBoxContainer = $ExpandedPanel/Content/VBoxContainer
@onready var header: HBoxContainer = $ExpandedPanel/Content/VBoxContainer/Header

# Para o Opponent
@export var display_only: bool = false

@onready var header_icon: TextureRect = (
	$ExpandedPanel/Content/VBoxContainer/Header/HeaderIcon
)

@onready var category_label: Label = (
	$ExpandedPanel/Content/VBoxContainer/Header/Category
)

@onready var argument_title: Label = (
	$ExpandedPanel/Content/VBoxContainer/ArgumentTitle
)

@onready var description: Label = (
	$ExpandedPanel/Content/VBoxContainer/Description
)

@onready var author_label: Label = (
	$ExpandedPanel/Content/VBoxContainer/Author
)

# ESTADO

var current_argument: DebateArgument = null
var active_tween: Tween
var hover_version: int = 0
var expanded: bool = false


# READY

func _ready() -> void:
	assert(button != null, "TextureButton nao encontrado")
	assert(expanded_panel != null, "ExpandedPanel nao encontrado")

	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false

	button.mouse_filter = Control.MOUSE_FILTER_STOP
	expanded_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	
	add_to_group("argument_cards")

	# O painel pode sair dos limites do cartao,
	# mas sera mantido dentro do viewport
	expanded_panel.top_level = true
	expanded_panel.z_index = 100

	_ignore_child_mouse(button)
	_ignore_child_mouse(expanded_panel)

	_configure_small_button()
	_configure_panel_layout()

	expanded_panel.visible = false
	expanded_panel.modulate.a = 0.0

	button.mouse_entered.connect(_show_panel)
	button.mouse_exited.connect(_schedule_hide)

	expanded_panel.mouse_entered.connect(_cancel_hide)
	expanded_panel.mouse_exited.connect(_schedule_hide)
	expanded_panel.gui_input.connect(_on_panel_input)

	button.resized.connect(_layout_small_button)

# CORES

func _get_text_color(arg_type: int) -> Color:
	match arg_type:
		TypeChart.Type.SOCIETY:
			return Color("#7B1F1F")

		TypeChart.Type.RELIGION:
			return Color("#123C73")

		TypeChart.Type.ETHICS:
			return Color("#37106D")

		TypeChart.Type.LOGIC:
			return Color("#625009")

	return Color.WHITE
	
func _apply_text_colors(arg_type: int) -> void:
	var color := _get_text_color(arg_type)

	# Texto do botão pequeno
	button_title.add_theme_color_override(
		"font_color", color
	)

	# Textos do painel expandido
	category_label.add_theme_color_override(
		"font_color", color
	)

	argument_title.add_theme_color_override(
		"font_color", color
	)

	description.add_theme_color_override(
		"font_color", color
	)

	author_label.add_theme_color_override(
		"font_color", color
	)

# CONFIGURAR BOTAO PEQUENO

func _configure_small_button() -> void:
	small_icon.visible = not button_art_includes_text_and_icon
	button_title.visible = not button_art_includes_text_and_icon

	small_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	small_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	button_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	button_title.clip_text = true

	_layout_small_button()


func _layout_small_button() -> void:
	if button_art_includes_text_and_icon:
		return

	# O icone e o texto nao ocupam a mesma area
	small_icon.position = Vector2(
		small_icon_x,
		5.0
	)
	small_icon.size = Vector2(
		small_icon_size,
		small_icon_size
	)

	button_title.position = Vector2(
		title_left_margin,
		5.0
	)

	button_title.size = Vector2(
		maxf(1.0, button.size.x - title_left_margin - 5.0),
		30.0
	)

	_fit_button_title()


func _fit_button_title() -> void:
	if button_art_includes_text_and_icon:
		return

	var font := button_title.get_theme_font("font")

	if font == null:
		return

	var font_size := 16
	var available_width := button_title.size.x

	while font_size > 8:
		var text_width := font.get_string_size(
			button_title.text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size
		).x

		if text_width <= available_width:
			break

		font_size -= 1

	button_title.add_theme_font_size_override(
		"font_size",
		font_size
	)


# CONFIGURAR PAINEL EXPANDIDO

func _configure_panel_layout() -> void:
	expanded_panel.custom_minimum_size = Vector2(
		panel_width,
		0.0
	)

	# Padding interno
	content_margin.add_theme_constant_override("margin_left", 18)
	content_margin.add_theme_constant_override("margin_right", 18)
	content_margin.add_theme_constant_override("margin_top", 14)
	content_margin.add_theme_constant_override("margin_bottom", 14)

	# Espacamento entre os elementos
	body_box.add_theme_constant_override("separation", 8)
	header.add_theme_constant_override("separation", 10)

	# Icone do cabecalho
	header_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	header_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header_icon.custom_minimum_size = Vector2(
		header_icon_size,
		header_icon_size
	)
	header_icon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	header_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	# Cabecalho responsivo
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	category_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	category_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	category_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	category_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	category_label.clip_text = false

	# Texto com quebra automatica de linha
	argument_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	argument_title.clip_text = false
	description.clip_text = false

	argument_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	# Os templates atuais nao incluem autor, dps mete se
	author_label.visible = false


func _ignore_child_mouse(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE

		_ignore_child_mouse(child)


# RECEBER ARGUMENTO
func set_argument(argument: DebateArgument) -> void:
	reset_view()
	current_argument = argument

	if argument == null:
		return

	var arg_type: int = argument.arg_type

	# Textura do botao pequeno
	var balloon := _get_balloon(arg_type)

	button.texture_normal = balloon
	button.texture_hover = balloon
	button.texture_pressed = balloon

	# Icones
	var icon_texture := _get_icon(arg_type)

	small_icon.texture = icon_texture
	header_icon.texture = icon_texture

	# Textos dinamicos
	var category := _get_category_name(arg_type)

	button_title.text = category
	category_label.text = category
	argument_title.text = argument.arg_name
	description.text = argument.content

	_apply_panel_style(arg_type)
	_apply_text_colors(arg_type)
	_fit_text_sizes(argument)
	_layout_small_button()


# TEXTURAS E CATEGORIAS

func _get_balloon(arg_type: int) -> Texture2D:
	match arg_type:
		TypeChart.Type.LOGIC:
			return logic_balloon
		TypeChart.Type.ETHICS:
			return ethics_balloon
		TypeChart.Type.RELIGION:
			return religion_balloon
		TypeChart.Type.SOCIETY:
			return society_balloon

	return null


func _get_expanded_texture(arg_type: int) -> Texture2D:
	match arg_type:
		TypeChart.Type.LOGIC:
			return logic_expanded
		TypeChart.Type.ETHICS:
			return ethics_expanded
		TypeChart.Type.RELIGION:
			return religion_expanded
		TypeChart.Type.SOCIETY:
			return society_expanded

	return null


func _get_icon(arg_type: int) -> Texture2D:
	match arg_type:
		TypeChart.Type.LOGIC:
			return logic_icon
		TypeChart.Type.ETHICS:
			return ethics_icon
		TypeChart.Type.RELIGION:
			return religion_icon
		TypeChart.Type.SOCIETY:
			return society_icon

	return null


func _get_category_name(arg_type: int) -> String:
	match arg_type:
		TypeChart.Type.LOGIC:
			return "LOGIC"
		TypeChart.Type.ETHICS:
			return "ETHICS"
		TypeChart.Type.RELIGION:
			return "RELIGION"
		TypeChart.Type.SOCIETY:
			return "SOCIETY"

	return "UNKNOWN"


func _get_category_color(arg_type: int) -> Color:
	match arg_type:
		TypeChart.Type.LOGIC:
			return Color("#FFFBA5")
		TypeChart.Type.ETHICS:
			return Color("#C9A6FF")
		TypeChart.Type.RELIGION:
			return Color("#9BCBFF")
		TypeChart.Type.SOCIETY:
			return Color("#FFABA5")

	return Color.WHITE


# ESTILO DO PAINEL

func _apply_panel_style(arg_type: int) -> void:
	var texture := _get_expanded_texture(arg_type)
	var style: StyleBox

	if texture != null:
		var textured_style := StyleBoxTexture.new()
		textured_style.texture = texture
		textured_style.set_texture_margin_all(
			texture_corner_margin
		)
		style = textured_style
	else:
		var flat_style := StyleBoxFlat.new()
		flat_style.bg_color = _get_category_color(arg_type)
		flat_style.set_corner_radius_all(18)
		flat_style.set_border_width_all(2)
		flat_style.border_color = flat_style.bg_color.darkened(0.18)
		style = flat_style

	expanded_panel.add_theme_stylebox_override("panel", style)

# AJUSTAR FONTES

func _fit_text_sizes(argument: DebateArgument) -> void:
	var title_size := 18
	var description_size := 15

	if argument.arg_name.length() > 18:
		title_size = 16

	if argument.content.length() > 95:
		description_size = 13
	elif argument.content.length() > 75:
		description_size = 14

	argument_title.add_theme_font_size_override(
		"font_size",
		title_size
	)

	description.add_theme_font_size_override(
		"font_size",
		description_size
	)


# POSICIONAMENTO RESPONSIVO

func _position_expanded_panel() -> void:
	var viewport_size := get_viewport_rect().size

	# Limitar a largura ao viewport
	var available_width := maxf(
		100.0,
		viewport_size.x - screen_padding * 2.0
	)

	var target_width := minf(
		panel_width,
		available_width
	)

	expanded_panel.custom_minimum_size.x = target_width

	# A altura adapta-se ao conteudo do PanelContainer
	expanded_panel.size = Vector2(
		target_width,
		0.0
	)

	expanded_panel.reset_size()

	# Garantir a largura pretendida
	expanded_panel.size.x = target_width

	var panel_size := expanded_panel.size
	var button_rect := button.get_global_rect()

	# Abrir para a direita e acima do botao
	var desired_x := button_rect.position.x - 8.0
	var desired_y := button_rect.position.y - panel_top_offset

	var max_x := maxf(
		screen_padding,
		viewport_size.x - panel_size.x - screen_padding
	)

	var max_y := maxf(
		screen_padding,
		viewport_size.y - panel_size.y - screen_padding
	)

	desired_x = clampf(
		desired_x,
		screen_padding,
		max_x
	)

	desired_y = clampf(
		desired_y,
		screen_padding,
		max_y
	)

	expanded_panel.global_position = Vector2(
		desired_x,
		desired_y
	)


# HOVER / ABRIR


func _show_panel() -> void:
	if display_only:
		return
	hover_version += 1

	if expanded:
		return

	expanded = true
	z_index = 10

	if active_tween:
		active_tween.kill()

	expanded_panel.visible = true
	expanded_panel.modulate.a = 0.0
	
	expanded = true
	z_index = 10
	get_tree().call_group("argument_cards", "_force_hide", self)

	# Esperar o Godot atualizar o layout
	await get_tree().process_frame

	if not is_inside_tree() or not expanded:
		return

	_position_expanded_panel()

	active_tween = create_tween()
	active_tween.tween_property(
		expanded_panel,
		"modulate:a",
		1.0,
		0.2
	)


func _cancel_hide() -> void:
	hover_version += 1



# HOVER / FECHAR

func _schedule_hide() -> void:
	if display_only:
		return
	hover_version += 1
	var version := hover_version

	await get_tree().create_timer(0.18).timeout

	if not is_inside_tree():
		return

	if version != hover_version:
		return

	var mouse_pos := get_global_mouse_position()

	if button.get_global_rect().has_point(mouse_pos):
		return

	if expanded_panel.get_global_rect().has_point(mouse_pos):
		return

	_hide_panel()


func _hide_panel() -> void:
	if not expanded:
		return

	expanded = false

	if active_tween:
		active_tween.kill()

	active_tween = create_tween()
	active_tween.tween_property(
		expanded_panel,
		"modulate:a",
		0.0,
		0.2
	)

	active_tween.tween_callback(
		func() -> void:
			if not expanded:
				expanded_panel.visible = false
				z_index = 0
	)

func _force_hide(except: Node) -> void:
	if except == self or not expanded:
		return
	hover_version += 1          # cancels any pending _schedule_hide
	expanded = false
	if active_tween:
		active_tween.kill()
	expanded_panel.visible = false
	expanded_panel.modulate.a = 0.0
	z_index = 0
	
# CLICAR PARA SUBMETER

func _on_panel_input(event: InputEvent) -> void:
	if display_only:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			expanded_panel.accept_event()

			if current_argument != null:
				argument_submitted.emit()

# HANDLERS DAS CARDS DO OPPONENT

#func show_static(center: Vector2) -> void:
	#expanded = true
	#expanded_panel.visible = true
	#expanded_panel.modulate.a = 0.0
#
	#await get_tree().process_frame   # let the layout settle
	#if not is_inside_tree():
		#return
#
	#expanded_panel.reset_size()
	#var viewport_size := get_viewport_rect().size
	#var pos := center - expanded_panel.size / 2.0
	#pos.x = clampf(pos.x, screen_padding, maxf(screen_padding, viewport_size.x - expanded_panel.size.x - screen_padding))
	#pos.y = clampf(pos.y, screen_padding, maxf(screen_padding, viewport_size.y - expanded_panel.size.y - screen_padding))
	#expanded_panel.global_position = pos
#
	#if active_tween:
		#active_tween.kill()
	#active_tween = create_tween()
	#active_tween.tween_property(expanded_panel, "modulate:a", 1.0, 0.2)
#
#
#func hide_static() -> void:
	#reset_view()
	
func show_bubble() -> void:
	visible = true

func hide_bubble() -> void:
	reset_view()
	visible = false

# RESET


func reset_view() -> void:
	hover_version += 1
	expanded = false

	if active_tween:
		active_tween.kill()
		active_tween = null

	expanded_panel.visible = false
	expanded_panel.modulate.a = 0.0
	z_index = 0
