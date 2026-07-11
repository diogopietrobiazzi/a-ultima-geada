extends Panel
class_name RewardPanel

# Contêiner que guarda as cartas lado a lado
var _card_container: HBoxContainer

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hide()

func _ready() -> void:
	# Ouve o sinal global de recompensas
	GlobalEvents.reward_phase.connect(_show_rewards)

func _show_rewards() -> void:
	for child in get_children():
		child.queue_free()

	modulate.a = 1.0
	_build_overlay()
	
	var content = _build_content()
	_card_container = _build_card_row(content)
	
	# Botão opcional para pular caso não queira inflar o deck
	_build_skip_button()
	
	_add_reward_cards(DeckManager.get_random_cards(3))
	show()

# Cria o fundo escurecido que destaca as cartas
func _build_overlay() -> void:
	var overlay = ColorRect.new()
	overlay.color = Color(0.05, 0.06, 0.12, 0.0)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)

	var overlay_tween = create_tween()
	overlay_tween.tween_property(overlay, "color:a", 0.92, 0.35).set_ease(Tween.EASE_OUT)

# Caixa central com o título
func _build_content() -> VBoxContainer:
	var vbox = VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.offset_left = -400
	vbox.offset_right = 400
	vbox.offset_top = -200
	vbox.offset_bottom = 200
	vbox.add_theme_constant_override("separation", 28)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(vbox)

	var title = Label.new()
	title.text = "Escolha uma carta para o seu baralho"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	title.add_theme_constant_override("shadow_offset_y", 2)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	title.modulate.a = 0.0
	title.create_tween().tween_property(title, "modulate:a", 1.0, 0.25)
	return vbox

func _build_card_row(parent: Control) -> HBoxContainer:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 36)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(row)
	return row

func _build_skip_button() -> void:
	var btn = Button.new()
	btn.text = "Pular Recompensa"
	btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	btn.offset_left = -220
	btn.offset_top = -80
	btn.offset_right = -40
	btn.offset_bottom = -40
	btn.pressed.connect(_dismiss_panel)
	add_child(btn)

# Preenche as opções de cartas
func _add_reward_cards(cards: Array[CardData]) -> void:
	for index in range(cards.size()):
		var card = cards[index]
		var card_ui = CardUI.new()
		
		# A interação padrão é bloqueada, lidaremos via código
		card_ui.display_only = true
		card_ui.setup(card)
		_card_container.add_child(card_ui)
		
		# Conecta feedback visual de hover
		card_ui.gui_input.connect(_on_card_input.bind(card, card_ui))
		card_ui.mouse_entered.connect(_on_card_hover.bind(card_ui, true))
		card_ui.mouse_exited.connect(_on_card_hover.bind(card_ui, false))

		card_ui.modulate.a = 0.0
		card_ui.create_tween().tween_property(card_ui, "modulate:a", 1.0, 0.3).set_delay(index * 0.12).set_ease(Tween.EASE_OUT)
		card_ui.animate_in(index * 0.12)

# Faz a carta saltar levemente ao receber o mouse
func _on_card_hover(card_ui: CardUI, is_hovering: bool) -> void:
	var tween = card_ui.create_tween()
	tween.set_parallel(true)
	if is_hovering:
		tween.tween_property(card_ui, "scale", Vector2(1.08, 1.08), 0.15).set_ease(Tween.EASE_OUT)
		tween.tween_property(card_ui, "position:y", -15.0, 0.15).set_ease(Tween.EASE_OUT)
	else:
		tween.tween_property(card_ui, "scale", Vector2.ONE, 0.15).set_ease(Tween.EASE_OUT)
		tween.tween_property(card_ui, "position:y", 0.0, 0.15).set_ease(Tween.EASE_OUT)

func _on_card_input(event: InputEvent, card: CardData, card_ui: CardUI) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_card_chosen(card, card_ui)
		card_ui.accept_event()

# Animação principal: as cartas rejeitadas encolhem e a escolhida voa pro deck
func _on_card_chosen(card: CardData, original_ui: CardUI) -> void:
	for child in _card_container.get_children():
		if child != original_ui:
			var tw = child.create_tween()
			tw.set_parallel(true)
			tw.tween_property(child, "scale", Vector2(0.5, 0.5), 0.3)
			tw.tween_property(child, "modulate:a", 0.0, 0.3)

	var flying_card = CardUI.new()
	flying_card.display_only = true
	flying_card.is_animating = true
	flying_card.setup(card)
	flying_card.global_position = original_ui.global_position
	get_parent().add_child(flying_card)

	original_ui.hide()

	var panel_tween = create_tween()
	panel_tween.tween_property(self, "modulate:a", 0.0, 0.25)
	panel_tween.tween_callback(func(): hide())

	var viewport_size = get_viewport().get_visible_rect().size
	var target_pos = Vector2(viewport_size.x * 0.5 - 60.0, viewport_size.y - 140.0)
	var fly_tween = flying_card.create_tween()
	fly_tween.set_parallel(true)
	fly_tween.tween_property(flying_card, "global_position", target_pos, 0.55).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	fly_tween.tween_property(flying_card, "scale", Vector2(0.5, 0.5), 0.55)
	fly_tween.chain().tween_callback(func():
		flying_card.queue_free()
		DeckManager.add_card_to_deck(card)
	)

func _dismiss_panel() -> void:
	var tw = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.2)
	tw.tween_callback(func(): hide())
