extends CanvasLayer
class_name UIManager

# ── Paleta de cores do tema gelado ──
const FROST_DARK = Color(0.08, 0.1, 0.14)
const FROST_MID = Color(0.12, 0.15, 0.2)
const FROST_LIGHT = Color(0.18, 0.22, 0.28)
const FROST_BORDER = Color(0.3, 0.4, 0.55)
const FROST_GLOW = Color(0.5, 0.7, 0.9)
const AMBER_GOLD = Color(1.0, 0.84, 0.28)
const TEXT_PRIMARY = Color(0.9, 0.92, 0.95)
const TEXT_SECONDARY = Color(0.64, 0.68, 0.74)
const DANGER_RED = Color(1.0, 0.32, 0.32)
const GAIN_GREEN = Color(0.36, 1.0, 0.56)

# ── Configurações de layout da mão ──
const CARD_WIDTH = 140
const HAND_DEFAULT_SEPARATION = 12
const HAND_MIN_SEPARATION = -72

# ── Referências dos elementos da interface ──
var hand_container: HBoxContainer
var btn_advance_day: Button
var summary_panel: Panel
var summary_label: Label
var season_desc_label: Label

var lbl_gold: Label
var lbl_pop: Label
var lbl_food: Label
var lbl_wood: Label
var lbl_day: Label
var lbl_season: Label

var _hud_label_map: Dictionary = {}
var day_transition_panel: ColorRect
var day_transition_label: Label

# ── Inicialização ──
func _ready() -> void:
	var custom_theme = _build_theme()

	add_child(_create_top_bar(custom_theme))
	add_child(_create_season_description(custom_theme))
	add_child(_create_summary_panel(custom_theme))
	add_child(_create_hand_panel(custom_theme))
	add_child(_create_advance_day_button(custom_theme))
	add_child(_create_day_transition())
	_create_subpanels(custom_theme)
	_connect_events()
	_on_hand_updated(DeckManager.hand)

# ── Barra superior (HUD de recursos) ──
func _create_top_bar(theme: Theme) -> Control:
	var bar = Control.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = 58

	var hbox = HBoxContainer.new()
	hbox.theme = theme
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.offset_left = 16
	hbox.offset_right = -16
	hbox.offset_top = 10
	hbox.add_theme_constant_override("separation", 10)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(hbox)

	# Emojis facilitam leitura rápida dos recursos
	lbl_day = _create_hud_item(hbox, "Dia 1/30", Color(0.12, 0.16, 0.28, 0.88), 110)
	lbl_season = _create_hud_item(hbox, "Prep. Frio", Color(0.24, 0.42, 0.58, 0.88), 130)
	lbl_gold = _create_hud_item(hbox, "💰 0", Color(0.32, 0.26, 0.12, 0.88), 105)
	lbl_pop = _create_hud_item(hbox, "👥 0/0", Color(0.1, 0.28, 0.36, 0.88), 105)
	lbl_food = _create_hud_item(hbox, "🌾 0", Color(0.18, 0.36, 0.2, 0.88), 115)
	lbl_wood = _create_hud_item(hbox, "🪵 0", Color(0.34, 0.22, 0.13, 0.88), 105)

	_hud_label_map = {
		"gold": lbl_gold,
		"population": lbl_pop,
		"food": lbl_food,
		"wood": lbl_wood,
	}

	return bar

func _create_hud_item(parent: Control, text: String, color: Color, min_width: int) -> Label:
	var container = PanelContainer.new()
	container.custom_minimum_size = Vector2(min_width, 34)
	container.add_theme_stylebox_override("panel", _make_panel_style(color, color.lightened(0.32), 8, 1))
	parent.add_child(container)

	var label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	container.add_child(label)
	return label

# ── Descrição da estação (abaixo da barra) ──
func _create_season_description(theme: Theme) -> Label:
	var label = Label.new()
	label.theme = theme
	label.text = TimeManager.get_season_description()
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", TEXT_SECONDARY)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = 58
	label.offset_bottom = 78
	season_desc_label = label
	return label

# ── Painel de resumo diário ──
func _create_summary_panel(theme: Theme) -> Panel:
	summary_panel = Panel.new()
	summary_panel.theme = theme
	summary_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	summary_panel.offset_left = -245
	summary_panel.offset_right = 245
	summary_panel.offset_top = 82
	summary_panel.offset_bottom = 148
	summary_panel.hide()

	summary_label = Label.new()
	summary_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	summary_label.offset_left = 12
	summary_label.offset_right = -12
	summary_label.offset_top = 6
	summary_label.offset_bottom = -6
	summary_label.add_theme_font_size_override("font_size", 13)
	summary_label.add_theme_color_override("font_color", TEXT_PRIMARY)
	summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_panel.add_child(summary_label)
	return summary_panel

# ── Painel da mão de cartas ──
func _create_hand_panel(theme: Theme) -> Panel:
	var hand_panel = Panel.new()
	hand_panel.theme = theme
	hand_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hand_panel.offset_top = -214
	hand_panel.offset_bottom = 0

	# Brilho sutil no topo para separar da área de jogo
	var hand_glow = ColorRect.new()
	hand_glow.color = Color(0.5, 0.7, 0.9, 0.14)
	hand_glow.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hand_glow.offset_bottom = 2
	hand_panel.add_child(hand_glow)

	hand_container = HBoxContainer.new()
	hand_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	hand_container.offset_left = 20
	hand_container.offset_right = -20
	hand_container.offset_top = 10
	hand_container.offset_bottom = -10
	hand_container.add_theme_constant_override("separation", HAND_DEFAULT_SEPARATION)
	hand_container.alignment = BoxContainer.ALIGNMENT_CENTER
	hand_panel.add_child(hand_container)
	return hand_panel

# ── Botão de avançar dia ──
func _create_advance_day_button(theme: Theme) -> Button:
	btn_advance_day = Button.new()
	btn_advance_day.theme = theme
	btn_advance_day.text = "Avançar Dia 🌙"
	btn_advance_day.custom_minimum_size = Vector2(200, 56)
	btn_advance_day.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	btn_advance_day.offset_left = -230
	btn_advance_day.offset_top = -28
	btn_advance_day.offset_right = -30
	btn_advance_day.offset_bottom = 28
	
	var normal_style = _make_button_style(Color(0.8, 0.45, 0.1), Color(1.0, 0.7, 0.2), 3)
	normal_style.corner_radius_top_left = 28
	normal_style.corner_radius_top_right = 28
	normal_style.corner_radius_bottom_left = 28
	normal_style.corner_radius_bottom_right = 28
	normal_style.shadow_color = Color(0, 0, 0, 0.4)
	normal_style.shadow_size = 4
	normal_style.shadow_offset = Vector2(0, 2)
	
	var hover_style = _make_button_style(Color(0.9, 0.55, 0.15), Color(1.0, 0.85, 0.4), 4)
	hover_style.corner_radius_top_left = 28
	hover_style.corner_radius_top_right = 28
	hover_style.corner_radius_bottom_left = 28
	hover_style.corner_radius_bottom_right = 28
	hover_style.shadow_color = Color(1.0, 0.7, 0.2, 0.5)
	hover_style.shadow_size = 8
	
	var pressed_style = _make_button_style(Color(0.6, 0.35, 0.05), Color(1.0, 0.7, 0.2), 1)
	pressed_style.corner_radius_top_left = 28
	pressed_style.corner_radius_top_right = 28
	pressed_style.corner_radius_bottom_left = 28
	pressed_style.corner_radius_bottom_right = 28

	btn_advance_day.add_theme_stylebox_override("normal", normal_style)
	btn_advance_day.add_theme_stylebox_override("hover", hover_style)
	btn_advance_day.add_theme_stylebox_override("pressed", pressed_style)
	btn_advance_day.add_theme_color_override("font_color", Color.WHITE)
	btn_advance_day.add_theme_font_size_override("font_size", 18)
	btn_advance_day.pressed.connect(_on_advance_day_pressed)
	return btn_advance_day

# ── Overlay de transição entre dias ──
func _create_day_transition() -> ColorRect:
	day_transition_panel = ColorRect.new()
	day_transition_panel.color = Color(0.02, 0.03, 0.06, 0.95)
	day_transition_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	day_transition_panel.modulate.a = 0.0
	day_transition_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	day_transition_label = Label.new()
	day_transition_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	day_transition_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	day_transition_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	day_transition_label.add_theme_font_size_override("font_size", 48)
	day_transition_label.add_theme_color_override("font_color", Color(0.9, 0.86, 0.7))
	day_transition_panel.add_child(day_transition_label)
	return day_transition_panel

# ── Sub-painéis (game over, vitória, info, etc.) ──
func _create_subpanels(theme: Theme) -> void:
	var panels: Array[Control] = [
		GameOverPanel.new(),
		VictoryPanel.new(),
		BuildingInfoPanel.new(),
		RewardPanel.new(),
		EventPanel.new(),
	]

	for panel in panels:
		panel.theme = theme
		add_child(panel)

# ── Conexão de eventos globais ──
func _connect_events() -> void:
	DeckManager.hand_updated.connect(_on_hand_updated)
	GlobalEvents.resource_changed.connect(_on_resource_changed)
	GlobalEvents.daily_summary.connect(_on_daily_summary)
	TimeManager.season_changed.connect(_on_season_changed)

# ── Feedback visual de variação de recursos ──
func _on_resource_changed(resource_name: String, delta: int, _new_value: int) -> void:
	if delta == 0:
		return

	var target_label = _hud_label_map.get(resource_name)
	if target_label == null:
		return

	# Label flutuante mostra ganho/perda acima do recurso
	var float_label = Label.new()
	float_label.text = ("+" if delta > 0 else "") + str(delta)
	float_label.add_theme_font_size_override("font_size", 18)
	float_label.add_theme_color_override("font_color", GAIN_GREEN if delta > 0 else DANGER_RED)
	float_label.position = target_label.global_position + Vector2(target_label.size.x * 0.5 - 10.0, -5.0)
	float_label.z_index = 100
	add_child(float_label)

	var tween = float_label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(float_label, "position:y", float_label.position.y - 40.0, 1.2).set_ease(Tween.EASE_OUT)
	tween.tween_property(float_label, "modulate:a", 0.0, 1.2).set_delay(0.3)
	tween.chain().tween_callback(func(): float_label.queue_free())

	_flash_label(target_label, delta)

func _flash_label(label: Label, delta: int) -> void:
	label.modulate = GAIN_GREEN if delta > 0 else DANGER_RED
	var tween = label.create_tween()
	tween.tween_interval(0.18)
	tween.tween_property(label, "modulate", Color.WHITE, 0.22)

# ── Resumo de fim de dia ──
func _on_daily_summary(summary: Dictionary) -> void:
	var food_net = int(summary["food_produced"]) - int(summary["food_consumed"])
	var wood_net = int(summary["wood_produced"]) - int(summary["wood_consumed"])
	var parts: Array[String] = [
		"Dia " + str(summary["day"]),
		"Comida " + _signed(food_net),
		"Lenha " + _signed(wood_net),
	]

	if int(summary["gold_produced"]) > 0:
		parts.append("Ouro +" + str(summary["gold_produced"]))
	if int(summary["food_deficit"]) > 0:
		parts.append("Fome -" + str(summary["food_deficit"]))
	if int(summary["wood_deficit"]) > 0:
		parts.append("Frio -" + str(summary["wood_deficit"]))

	summary_label.text = " | ".join(parts)
	summary_panel.modulate.a = 1.0
	summary_panel.show()

	var tween = summary_panel.create_tween()
	tween.tween_interval(2.5)
	tween.tween_property(summary_panel, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func():
		summary_panel.hide()
		summary_panel.modulate.a = 1.0
	)

func _signed(value: int) -> String:
	return ("+" if value >= 0 else "") + str(value)

# ── Animação de troca de estação ──
func _on_season_changed(_new_season: TimeManager.Season) -> void:
	season_desc_label.text = TimeManager.get_season_description()
	season_desc_label.position.y = 68
	season_desc_label.modulate.a = 0.0
	season_desc_label.add_theme_color_override("font_color", AMBER_GOLD)

	var tween = season_desc_label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(season_desc_label, "position:y", 58, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(season_desc_label, "modulate:a", 1.0, 0.3)
	tween.chain().tween_interval(1.5)
	tween.chain().tween_callback(func(): season_desc_label.add_theme_color_override("font_color", TEXT_SECONDARY))

# ── Lógica de avanço de dia com transição ──
func _on_advance_day_pressed() -> void:
	if btn_advance_day.disabled:
		return

	btn_advance_day.disabled = true
	day_transition_label.text = "Dia " + str(TimeManager.current_day + 1)

	var tween = create_tween()
	tween.tween_property(day_transition_panel, "modulate:a", 1.0, 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func(): GameManager.advance_day())
	tween.tween_interval(0.5)
	tween.tween_property(day_transition_panel, "modulate:a", 0.0, 0.4).set_ease(Tween.EASE_IN)
	tween.tween_callback(func(): btn_advance_day.disabled = false)

# ── Atualização da mão ao comprar/vender cartas ──
func _on_hand_updated(hand_cards: Array) -> void:
	for child in hand_container.get_children():
		child.queue_free()

	hand_container.add_theme_constant_override("separation", _get_hand_separation(hand_cards.size()))
	for index in range(hand_cards.size()):
		var card_ui = CardUI.new()
		card_ui.setup(hand_cards[index])
		hand_container.add_child(card_ui)
		card_ui.animate_in(index * 0.08)

# Sobreposição negativa para cartas caberem na mão
func _get_hand_separation(total_cards: int) -> int:
	if total_cards <= 1:
		return HAND_DEFAULT_SEPARATION

	var available_width = get_viewport().get_visible_rect().size.x - 40.0
	var required_width = (total_cards * CARD_WIDTH) + ((total_cards - 1) * HAND_DEFAULT_SEPARATION)

	if required_width <= available_width:
		return HAND_DEFAULT_SEPARATION

	var overlap = int(floor((available_width - (total_cards * CARD_WIDTH)) / float(total_cards - 1)))
	return maxi(overlap, HAND_MIN_SEPARATION)

# ── Loop de atualização do HUD ──
func _process(_delta: float) -> void:
	_update_hud_text()
	_animate_advance_button()
	_update_danger_colors()

# Atualiza textos dos labels com emojis para consistência visual
func _update_hud_text() -> void:
	lbl_gold.text = "💰 " + str(ResourceManager.gold)
	lbl_pop.text = "👥 " + str(ResourceManager.population_free) + "/" + str(ResourceManager.population)
	lbl_food.text = "🌾 " + str(ResourceManager.food)
	lbl_wood.text = "🪵 " + str(ResourceManager.wood)
	lbl_day.text = "Dia " + str(TimeManager.current_day) + "/30"
	lbl_season.text = _get_season_display(TimeManager.current_season)

# Pulsação sutil no botão para chamar atenção do jogador
func _animate_advance_button() -> void:
	var pulse = (sin(Time.get_ticks_msec() / 360.0) + 1.0) * 0.5
	btn_advance_day.modulate = Color(1.0, 1.0, 1.0, 0.9 + pulse * 0.1)
	btn_advance_day.scale = Vector2.ONE * (1.0 + pulse * 0.012)
	btn_advance_day.pivot_offset = btn_advance_day.size * 0.5

# Destaca recursos em perigo com vermelho
func _update_danger_colors() -> void:
	_set_label_state(lbl_food, ResourceManager.food < ResourceManager.population * 2)
	_set_label_state(lbl_wood, ResourceManager.wood < ResourceManager.population and _season_needs_wood())

func _set_label_state(label: Label, is_danger: bool) -> void:
	label.add_theme_color_override("font_color", DANGER_RED if is_danger else TEXT_PRIMARY)

func _season_needs_wood() -> bool:
	return TimeManager.current_season in [TimeManager.Season.PREP_FRIO, TimeManager.Season.FRIO_EXTREMO]

func _get_season_display(season: TimeManager.Season) -> String:
	match season:
		TimeManager.Season.PREP_FRIO:
			return "Prep. Frio"
		TimeManager.Season.FRIO_EXTREMO:
			return "Frio Extremo"
		TimeManager.Season.PREP_SECA:
			return "Prep. Seca"
		TimeManager.Season.SECA_EXTREMA:
			return "Seca Extrema"
		_:
			return "Desconhecido"

# ── Construção do tema base ──
func _build_theme() -> Theme:
	var theme = Theme.new()
	theme.set_stylebox("panel", "Panel", _make_panel_style(FROST_DARK, FROST_BORDER, 6, 1))
	theme.set_stylebox("normal", "Button", _make_button_style(FROST_LIGHT, FROST_BORDER, 3))
	theme.set_stylebox("hover", "Button", _make_button_style(Color(0.22, 0.28, 0.38), FROST_GLOW, 3))
	theme.set_stylebox("pressed", "Button", _make_button_style(Color(0.08, 0.1, 0.15), FROST_BORDER, 1))
	theme.set_font_size("font_size", "Label", 18)
	theme.set_font_size("font_size", "Button", 16)
	theme.set_color("font_color", "Label", TEXT_PRIMARY)
	theme.set_color("font_color", "Button", TEXT_PRIMARY)
	theme.set_color("font_hover_color", "Button", AMBER_GOLD)
	return theme

func _make_panel_style(bg: Color, border: Color, radius: int, border_width: int) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.border_color.a = border.a
	style.set_corner_radius_all(radius)
	style.set_border_width_all(border_width)
	return style

func _make_button_style(bg: Color, border: Color, bottom_width: int) -> StyleBoxFlat:
	var style = _make_panel_style(bg, border, 6, 1)
	style.border_width_bottom = bottom_width
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style
