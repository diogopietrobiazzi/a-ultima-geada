extends Panel
class_name EventPanel

# Contêiner onde ficam os botões de escolha
var _content_box: VBoxContainer

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hide()

func _ready() -> void:
	GlobalEvents.event_triggered.connect(_on_event)

func _on_event(day: int) -> void:
	for child in get_children():
		child.queue_free()

	_build_overlay()
	var event_data = _get_random_event()
	var button_row = _build_content(day, event_data["desc"])
	for choice in event_data["choices"]:
		_add_choice(button_row, choice["text"], choice["effects"])

	# Prepara estado inicial para animação de entrada
	modulate.a = 0.0
	_content_box.scale = Vector2(0.95, 0.95)
	show()
	
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.3).set_ease(Tween.EASE_OUT)
	tw.tween_property(_content_box, "scale", Vector2.ONE, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

# Fundo escuro para focar a atenção do jogador no evento
func _build_overlay() -> void:
	var overlay = ColorRect.new()
	overlay.color = Color(0.12, 0.06, 0.06, 0.92)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)

func _build_content(day: int, desc_text: String) -> HBoxContainer:
	_content_box = VBoxContainer.new()
	_content_box.set_anchors_preset(Control.PRESET_CENTER)
	_content_box.offset_left = -320
	_content_box.offset_right = 320
	_content_box.offset_top = -160
	_content_box.offset_bottom = 160
	_content_box.add_theme_constant_override("separation", 16)
	_content_box.alignment = BoxContainer.ALIGNMENT_CENTER
	# Pivô no centro para a animação de scale funcionar bem
	_content_box.pivot_offset = Vector2(320, 160)
	add_child(_content_box)

	var title = Label.new()
	title.text = "Evento - Dia " + str(day)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(1.0, 0.72, 0.32))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content_box.add_child(title)

	var desc = Label.new()
	desc.name = "Description"
	desc.text = desc_text
	desc.add_theme_font_size_override("font_size", 16)
	desc.add_theme_color_override("font_color", Color(0.82, 0.8, 0.76))
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content_box.add_child(desc)

	var button_row = HBoxContainer.new()
	button_row.add_theme_constant_override("separation", 16)
	button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_content_box.add_child(button_row)
	return button_row


# Sorteia um evento e cuida de remover a Fé (que foi deletada da economia)
func _get_random_event() -> Dictionary:
	var events_pool = [
		{
			"desc": "Uma onda de frio inesperada castiga a cidade. O povo exige aquecimento extra.",
			"choices": [
				{"text": "Queimar estoques\n-10 lenha", "effects": {"wood": -10}},
				{"text": "Ignorar\n-2 população", "effects": {"population": -2}},
			],
		},
		{
			"desc": "Sobreviventes perdidos chegaram aos portões. Eles estão com fome, mas trazem ouro.",
			"choices": [
				{"text": "Acolher\n+3 pop, +5 ouro, -10 comida", "effects": {"population": 3, "gold": 5, "food": -10}},
				{"text": "Rejeitar\n-2 população", "effects": {"population": -2}},
			],
		},
		{
			"desc": "Comerciantes oferecem suprimentos em troca de ouro. Os preços estão altos.",
			"choices": [
				{"text": "Comprar\n-15 ouro, +10 comida, +10 lenha", "effects": {"gold": -15, "food": 10, "wood": 10}},
				{"text": "Dispensar\nNada acontece", "effects": {}},
			],
		},
		{
			"desc": "Uma tempestade destruiu parte das provisões. O pânico começa a se espalhar.",
			"choices": [
				{"text": "Acalmar o povo\n-5 ouro", "effects": {"gold": -5}},
				{"text": "Ignorar\n-1 população", "effects": {"population": -1}},
			],
		},
		{
			"desc": "Predadores rondam os armazéns e ameaçam a comida da cidade.",
			"choices": [
				{"text": "Contratar guardas\n-10 ouro, +15 comida", "effects": {"gold": -10, "food": 15}},
				{"text": "Trancar portas\n-5 lenha", "effects": {"wood": -5}},
			],
		},
		{
			"desc": "Uma antiga mina congelada foi encontrada durante uma expedição.",
			"choices": [
				{"text": "Restaurar\n-15 lenha", "effects": {"wood": -15}},
				{"text": "Saquear relíquias\n+20 ouro", "effects": {"gold": 20}},
			],
		},
	]

	return events_pool[randi() % events_pool.size()]

func _add_choice(parent: Control, text: String, effects: Dictionary) -> void:
	var button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(244, 72)
	# Se não puder pagar, desabilita a opção
	button.disabled = not _can_pay(effects)
	button.pressed.connect(func():
		_apply_effects(effects)
		_dismiss_panel()
	)
	parent.add_child(button)

# Animação suave de saída antes de fechar de vez
func _dismiss_panel() -> void:
	var tw = create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.25).set_ease(Tween.EASE_IN)
	tw.tween_property(_content_box, "scale", Vector2(0.95, 0.95), 0.25).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func(): hide())

func _can_pay(effects: Dictionary) -> bool:
	return _has_enough("gold", effects, ResourceManager.gold) \
		and _has_enough("wood", effects, ResourceManager.wood) \
		and _has_enough("food", effects, ResourceManager.food) \
		and _has_enough("population", effects, ResourceManager.population)

func _has_enough(key: String, effects: Dictionary, current_amount: int) -> bool:
	var delta = int(effects.get(key, 0))
	return delta >= 0 or current_amount >= abs(delta)

# Aplica os bônus e penalidades do evento escolhido
func _apply_effects(effects: Dictionary) -> void:
	for key in effects.keys():
		var amount = int(effects[key])
		match key:
			"gold":
				ResourceManager.add_gold(amount)
			"food":
				ResourceManager.add_food(amount)
			"wood":
				ResourceManager.add_wood(amount)
			"population":
				ResourceManager.add_population(amount)
