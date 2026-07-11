extends Panel
class_name CardUI

# ── Constantes de layout ──
const CARD_SIZE = Vector2(140, 200)
const CARD_RADIUS = 8
const HEADER_HEIGHT = 38.0

@export var card_data: CardData

var display_only := false
var is_animating := false

var _is_hovered := false
var _is_selected := false
var _base_y := 0.0

func _init() -> void:
	custom_minimum_size = CARD_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pivot_offset = CARD_SIZE * 0.5

func setup(data: CardData) -> void:
	card_data = data
	queue_redraw()

func _ready() -> void:
	_base_y = position.y
	_build_tooltip()
	queue_redraw()

# ── Tooltip rico com BBCode ──
func _build_tooltip() -> void:
	if card_data == null:
		return
	
	var text = "[center][b]" + card_data.card_name.to_upper() + "[/b][/center]\n"
	if card_data.is_action:
		text += "[center][color=#dba8ff]✦ MAGIA / AÇÃO ✦[/color][/center]\n\n"
	else:
		text += "\n"
	text += "[color=#a3adc2][b]Custo:[/b][/color]\n"
	if card_data.cost_gold > 0: text += " - Ouro: [color=#ffe680]" + str(card_data.cost_gold) + "[/color]\n"
	if card_data.cost_wood > 0: text += " - Lenha: [color=#f2c285]" + str(card_data.cost_wood) + "[/color]\n"
	if card_data.cost_food > 0: text += " - Comida: [color=#ccffcc]" + str(card_data.cost_food) + "[/color]\n"
	
	var prod = ""
	var t_suf = "" if card_data.is_action else "/dia"
	if card_data.production_gold > 0: prod += "[color=#ffe680]+" + str(card_data.production_gold) + " Ouro" + t_suf + "[/color]\n"
	if card_data.production_wood > 0: prod += "[color=#f2c285]+" + str(card_data.production_wood) + " Lenha" + t_suf + "[/color]\n"
	if card_data.production_food > 0: prod += "[color=#ccffcc]+" + str(card_data.production_food) + " Comida" + t_suf + "[/color]\n"
	
	if prod != "":
		var prod_title = "Efeito:" if card_data.is_action else "Produção:"
		text += "\n[color=#a3adc2][b]" + prod_title + "[/b][/color]\n" + prod
		
	if card_data.synergy_target != "":
		text += "\n[color=#94d1ff][b]Sinergia:[/b][/color]\nProduz +" + str(card_data.synergy_bonus_amount) + " de " + _resource_label(card_data.synergy_resource) + " se construída ao lado de [b]" + card_data.synergy_target + "[/b].\n"
		
	if not display_only:
		text += "\n[color=#6b788f]Clique Esquerdo para construir.[/color]"
		text += "\n[color=#cc6b6b]Botão Direito para vender.[/color]"
		
	tooltip_text = text

# Tooltip customizado com estilo do tema gelado
func _make_custom_tooltip(for_text: String) -> Object:
	var panel = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.1, 0.14, 0.95)
	style.set_border_width_all(2)
	style.border_color = Color(0.3, 0.4, 0.55, 0.8)
	style.set_corner_radius_all(8)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	
	var rch = RichTextLabel.new()
	rch.bbcode_enabled = true
	rch.fit_content = true
	rch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rch.custom_minimum_size = Vector2(260, 0)
	rch.text = for_text
	
	panel.add_child(rch)
	return panel

# ── Loop de animação (hover, seleção, retorno) ──
func _process(delta: float) -> void:
	if is_animating:
		return

	_is_selected = GameManager.selected_card == card_data and not display_only
	if _is_hovered and not display_only:
		_apply_hover_motion(delta)
	else:
		rotation = lerp(rotation, 0.0, 10.0 * delta)
		scale = scale.lerp(Vector2.ONE, 10.0 * delta)
		position.y = lerp(position.y, _base_y, 10.0 * delta)

# Inclinação sutil acompanhando o cursor para dar profundidade
func _apply_hover_motion(delta: float) -> void:
	var local_mouse = get_local_mouse_position()
	var center = size * 0.5
	var offset = (local_mouse - center) / center
	rotation = lerp(rotation, offset.x * 0.08, 15.0 * delta)
	scale = scale.lerp(Vector2(1.05, 1.05), 15.0 * delta)
	position.y = lerp(position.y, _base_y - 20.0, 15.0 * delta)

# ── Animação de entrada na mão ──
func animate_in(delay: float = 0.0) -> void:
	is_animating = true
	modulate.a = 0.0
	var start_y = position.y + 30.0
	position.y = start_y
	scale.x = 0.0

	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, 0.35).set_delay(delay).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position:y", start_y - 30.0, 0.4).set_delay(delay).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(self, "scale:x", 1.0, 0.3).set_delay(delay).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tween.chain().tween_callback(func(): 
		is_animating = false
		_base_y = position.y
	)

# ── Renderização customizada da carta ──
func _draw() -> void:
	if card_data == null:
		return

	var w = size.x
	var h = size.y
	_draw_background(w, h)
	_draw_header(w)
	_draw_cost(w)
	_draw_art(w)
	_draw_stats(h)
	_draw_footer(w, h)
	_draw_gloss(w, h)

# Fundo com sombra e borda dinâmica conforme estado
func _draw_background(w: float, h: float) -> void:
	draw_style_box(_make_style(Color(0, 0, 0, 0.36), CARD_RADIUS), Rect2(Vector2(2, 4), Vector2(w, h)))

	var bg_color = Color(0.18, 0.12, 0.25) if card_data.is_action else Color(0.12, 0.16, 0.22)
	var bg_style = _make_style(bg_color, CARD_RADIUS)
	
	if _is_selected:
		_apply_border(bg_style, Color(1.0, 0.84, 0.28), 4)
	elif _is_hovered:
		var hover_color = Color(0.8, 0.55, 1.0) if card_data.is_action else Color(0.62, 0.82, 1.0)
		_apply_border(bg_style, hover_color, 3 if card_data.is_action else 2)
	else:
		var normal_color = Color(0.5, 0.3, 0.7) if card_data.is_action else Color(0.3, 0.4, 0.5)
		_apply_border(bg_style, normal_color, 2)
		
	draw_style_box(bg_style, Rect2(Vector2.ZERO, Vector2(w, h)))

# Cabeçalho colorido com nome adaptativo
func _draw_header(w: float) -> void:
	var header_style = _make_style(card_data.color, CARD_RADIUS)
	header_style.corner_radius_bottom_left = 0
	header_style.corner_radius_bottom_right = 0
	draw_style_box(header_style, Rect2(Vector2(2, 2), Vector2(w - 4.0, HEADER_HEIGHT)))

	# Reduz fonte progressivamente para nomes longos
	var max_w = w - 48.0
	var f_size = 13
	if card_data.card_name.length() > 10:
		f_size = 11
	if card_data.card_name.length() > 14:
		f_size = 9

	draw_string(ThemeDB.fallback_font, Vector2(11, 25),
		card_data.card_name, HORIZONTAL_ALIGNMENT_LEFT, max_w, f_size, Color(0, 0, 0, 0.45))
	draw_string(ThemeDB.fallback_font, Vector2(10, 24),
		card_data.card_name, HORIZONTAL_ALIGNMENT_LEFT, max_w, f_size, Color.WHITE)

# ── Badges de custo (canto superior direito) ──
func _draw_cost(w: float) -> void:
	var current_y = 5.0
	current_y = _draw_single_cost(w, current_y, card_data.cost_gold, "g", Color(1.0, 0.9, 0.5))
	current_y = _draw_single_cost(w, current_y, card_data.cost_wood, "l", Color(0.95, 0.76, 0.52))
	current_y = _draw_single_cost(w, current_y, card_data.cost_food, "c", Color(0.8, 1.0, 0.8))

func _draw_single_cost(w: float, y: float, amount: int, suffix: String, text_color: Color) -> float:
	if amount <= 0:
		return y
		
	var cost_style = _make_style(Color(0.08, 0.08, 0.08, 0.82), 6)
	draw_style_box(cost_style, Rect2(Vector2(w - 45.0, y), Vector2(39.0, 23.0)))
	draw_string(ThemeDB.fallback_font, Vector2(w - 43.0, y + 16.0),
		str(amount) + suffix, HORIZONTAL_ALIGNMENT_CENTER, 35.0, 13, text_color)
		
	return y + 26.0

# ── Arte central (textura ou emoji fallback) ──
func _draw_art(w: float) -> void:
	if card_data.texture != null:
		var tex = card_data.texture
		var tex_size = tex.get_size()
		var scale_factor = 54.0 / max(tex_size.x, tex_size.y)
		var dest_size = tex_size * scale_factor
		var dest_pos = Vector2(w * 0.5 - dest_size.x * 0.5, 48.0)
		draw_texture_rect(tex, Rect2(dest_pos + Vector2(2, 4), dest_size), false, Color(0, 0, 0, 0.34))
		draw_texture_rect(tex, Rect2(dest_pos, dest_size), false)
		return

	draw_string(ThemeDB.fallback_font, Vector2(0, 84),
		card_data.icon_emoji, HORIZONTAL_ALIGNMENT_CENTER, w, 42, Color.WHITE)

# ── Estatísticas de produção e sinergia ──
func _draw_stats(h: float) -> void:
	var y_offset := 105.0
	var suffix = "" if card_data.is_action else "/d"
	y_offset = _draw_stat_if_positive(y_offset, "Comida", card_data.production_food, suffix, Color(0.8, 1.0, 0.8))
	y_offset = _draw_stat_if_positive(y_offset, "Lenha", card_data.production_wood, suffix, Color(0.95, 0.76, 0.52))
	y_offset = _draw_stat_if_positive(y_offset, "Ouro", card_data.production_gold, suffix, Color(1.0, 0.9, 0.4))
	y_offset = _draw_stat_if_positive(y_offset, "População", card_data.adds_population, "", Color(0.66, 0.9, 1.0))

	if card_data.is_action:
		_draw_badge(Vector2(8, y_offset + 5.0), "ACAO", Color(0.46, 0.22, 0.66, 0.95))
	elif card_data.synergy_target != "":
		# Fonte maior para legibilidade da sinergia
		draw_string(ThemeDB.fallback_font, Vector2(10, y_offset + 10.0),
			"Sinergia (" + card_data.synergy_target.capitalize() + "):", HORIZONTAL_ALIGNMENT_LEFT, size.x - 20.0, 11, Color(0.78, 0.88, 1.0, 0.9))
		
		var syn_text = "+" + str(card_data.synergy_bonus_amount) + " " + _resource_label(card_data.synergy_resource).capitalize()
		draw_string(ThemeDB.fallback_font, Vector2(10, y_offset + 22.0),
			syn_text, HORIZONTAL_ALIGNMENT_LEFT, size.x - 20.0, 12, Color(0.4, 0.9, 0.6, 1.0))

func _draw_stat_if_positive(y: float, label: String, amount: int, suffix: String, color: Color) -> float:
	if amount <= 0:
		return y

	draw_string(ThemeDB.fallback_font, Vector2(12, y),
		label, HORIZONTAL_ALIGNMENT_LEFT, 72.0, 12, Color(0.82, 0.86, 0.92))
	draw_string(ThemeDB.fallback_font, Vector2(86, y),
		"+" + str(amount) + suffix, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)
	return y + 17.0

# ── Rodapé (trabalhadores, tempo de construção, venda) ──
func _draw_footer(w: float, h: float) -> void:
	if card_data.workers_required > 0:
		var trab_style = _make_style(Color(0.15, 0.18, 0.25, 0.8), 4)
		draw_style_box(trab_style, Rect2(Vector2(6, h - 22.0), Vector2(40.0, 18.0)))
		draw_string(ThemeDB.fallback_font, Vector2(10, h - 9.0),
			"👤 " + str(card_data.workers_required), HORIZONTAL_ALIGNMENT_LEFT, 35.0, 12, Color(0.85, 0.9, 1.0))

	if card_data.build_time > 0:
		var time_style = _make_style(Color(0.2, 0.15, 0.1, 0.8), 4)
		draw_style_box(time_style, Rect2(Vector2(w - 42.0, h - 22.0), Vector2(36.0, 18.0)))
		draw_string(ThemeDB.fallback_font, Vector2(w - 38.0, h - 9.0),
			"⏳ " + str(card_data.build_time) + "d", HORIZONTAL_ALIGNMENT_RIGHT, 32.0, 11, Color(1.0, 0.85, 0.6))

	# Barra de venda só aparece ao passar o mouse (menos poluição visual)
	if _is_hovered and not display_only:
		var sell_str = ""
		if card_data.cost_gold > 0: sell_str += str(maxi(1, int(card_data.cost_gold / 2.0))) + "g "
		if card_data.cost_wood > 0: sell_str += str(maxi(1, int(card_data.cost_wood / 2.0))) + "l "
		if card_data.cost_food > 0: sell_str += str(maxi(1, int(card_data.cost_food / 2.0))) + "c "
		
		if sell_str != "":
			var btn_style = _make_style(Color(0.8, 0.3, 0.2, 0.85), 4)
			var btn_y = h - 45.0
			draw_style_box(btn_style, Rect2(Vector2(10, btn_y), Vector2(w - 20, 20)))
			draw_string(ThemeDB.fallback_font, Vector2(0, btn_y + 14.0),
				"Vender: +" + sell_str.strip_edges(), HORIZONTAL_ALIGNMENT_CENTER, w, 10, Color.WHITE)

# Brilho de vidro no topo para efeito premium
func _draw_gloss(w: float, h: float) -> void:
	var gloss_poly = PackedVector2Array([
		Vector2(2, 2),
		Vector2(w - 2, 2),
		Vector2(w - 2, h * 0.42),
		Vector2(2, h * 0.13),
	])
	draw_polygon(gloss_poly, PackedColorArray([
		Color(1, 1, 1, 0.13),
		Color(1, 1, 1, 0.05),
		Color(1, 1, 1, 0.0),
		Color(1, 1, 1, 0.0),
	]))

func _draw_badge(pos: Vector2, text: String, color: Color) -> void:
	var badge_style = _make_style(color, 4)
	draw_style_box(badge_style, Rect2(pos, Vector2(48, 18)))
	draw_string(ThemeDB.fallback_font, pos + Vector2(0, 13),
		text, HORIZONTAL_ALIGNMENT_CENTER, 48, 9, Color(1, 0.94, 1))

# ── Helpers de estilo ──
func _make_style(bg: Color, radius: int) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(radius)
	return style

func _apply_border(style: StyleBoxFlat, color: Color, width: int) -> void:
	style.border_color = color
	style.set_border_width_all(width)

func _resource_label(resource_id: String) -> String:
	match resource_id:
		"food":
			return "comida"
		"wood":
			return "lenha"
		"gold":
			return "ouro"
		_:
			return resource_id

# ── Interação do jogador (clique esquerdo/direito) ──
func _gui_input(event: InputEvent) -> void:
	if display_only:
		return

	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_toggle_selection()
			accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_sell_card()
			accept_event()

func _toggle_selection() -> void:
	if card_data == null:
		return

	GameManager.selected_card = null if GameManager.selected_card == card_data else card_data
	queue_redraw()

func _sell_card() -> void:
	if card_data == null:
		return

	if GameManager.selected_card == card_data:
		GameManager.selected_card = null
	DeckManager.sell_card(card_data)

# ── Detecção de hover para efeitos visuais ──
func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_ENTER:
		_is_hovered = true
		z_index = 10
		queue_redraw()
	elif what == NOTIFICATION_MOUSE_EXIT:
		_is_hovered = false
		z_index = 0
		queue_redraw()
