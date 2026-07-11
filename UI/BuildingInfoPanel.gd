extends Panel
class_name BuildingInfoPanel

const PANEL_WIDTH = 230.0

var active_building: BuildingInstance
var _content_vbox: VBoxContainer

# ── Inicialização e posicionamento ──
func _init() -> void:
	set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	offset_left = -PANEL_WIDTH
	offset_top = 70
	offset_bottom = -180
	hide()

func _ready() -> void:
	GlobalEvents.building_selected.connect(_on_building_selected)
	_content_vbox = VBoxContainer.new()
	_content_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content_vbox.offset_left = 12
	_content_vbox.offset_right = -12
	_content_vbox.offset_top = 12
	_content_vbox.offset_bottom = -12
	_content_vbox.add_theme_constant_override("separation", 8)
	add_child(_content_vbox)

# ── Seleção de edifício ──
func _on_building_selected(building: BuildingInstance) -> void:
	if building == null:
		_hide_panel()
		return

	active_building = building
	_rebuild_ui()
	_show_panel()

# ── Animações de entrada/saída do painel ──
func _hide_panel() -> void:
	var tween = create_tween()
	tween.tween_property(self, "offset_left", 0.0, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(func():
		hide()
		active_building = null
	)

func _show_panel() -> void:
	offset_left = 0
	modulate.a = 0.0
	show()
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "offset_left", -PANEL_WIDTH, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(self, "modulate:a", 1.0, 0.22)

# ── Reconstrução completa da interface ──
func _rebuild_ui() -> void:
	for child in _content_vbox.get_children():
		child.queue_free()

	if active_building == null or active_building.card_data == null:
		return

	var card = active_building.card_data
	_add_header(card)
	_add_separator()
	_add_status(card)
	_add_production(card)
	_add_separator()
	_add_worker_controls(card)
	_add_separator()
	_add_demolish_button(card)

# ── Cabeçalho com nome do edifício ──
func _add_header(card: CardData) -> void:
	var header = Label.new()
	header.text = card.card_name
	header.add_theme_font_size_override("font_size", 22)
	header.add_theme_color_override("font_color", Color(1.0, 0.9, 0.7))
	header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content_vbox.add_child(header)

# ── Status atual (construindo, operacional, obstáculo) ──
func _add_status(card: CardData) -> void:
	var status = Label.new()
	status.add_theme_font_size_override("font_size", 14)
	status.add_theme_color_override("font_color", Color(0.8, 0.84, 0.9))

	if card.is_obstacle:
		status.text = "Obstáculo natural"
	elif active_building.state == BuildingInstance.BuildingState.CONSTRUCTING:
		status.text = "Construindo: " + str(active_building.build_progress) + "/" + str(active_building.build_time_total)
	else:
		status.text = "Operacional"

	_content_vbox.add_child(status)

# ── Produção de recursos com emojis ──
func _add_production(card: CardData) -> void:
	_add_stat_if_positive("🌾 Comida", card.production_food, "/dia")
	_add_stat_if_positive("🪵 Lenha", card.production_wood, "/dia")
	_add_stat_if_positive("💰 Ouro", card.production_gold, "/dia")

	if card.synergy_target != "":
		_add_stat("Sinergia: +" + str(card.synergy_bonus_amount) + " " + card.synergy_resource + " perto de " + card.synergy_target)

# ── Controle de trabalhadores ──
func _add_worker_controls(card: CardData) -> void:
	if card.workers_slot <= 0 or card.is_obstacle:
		_add_stat("Não usa trabalhadores")
		return

	var worker_label = Label.new()
	worker_label.text = "Trabalhadores: " + str(active_building.workers_assigned) + "/" + str(card.workers_slot)
	worker_label.add_theme_font_size_override("font_size", 16)
	_content_vbox.add_child(worker_label)

	var btn_row = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	_content_vbox.add_child(btn_row)

	var btn_sub = Button.new()
	btn_sub.text = "-"
	btn_sub.custom_minimum_size = Vector2(60, 38)
	btn_sub.pressed.connect(_on_sub_worker)
	btn_row.add_child(btn_sub)

	var btn_add = Button.new()
	btn_add.text = "+"
	btn_add.custom_minimum_size = Vector2(60, 38)
	btn_add.pressed.connect(_on_add_worker)
	btn_row.add_child(btn_add)

# ── Botão de demolição/limpeza ──
func _add_demolish_button(card: CardData) -> void:
	var btn_demolish = Button.new()
	
	if card.is_obstacle:
		btn_demolish.text = "Limpar (-10 Ouro)"
		if ResourceManager.gold < 10:
			btn_demolish.disabled = true
	else:
		var refund_gold = floori(card.cost_gold * 0.5)
		var refund_wood = floori(card.cost_wood * 0.5)
		var refund_text = ""
		if refund_gold > 0: refund_text += "+%d Ouro " % refund_gold
		if refund_wood > 0: refund_text += "+%d Lenha " % refund_wood
		
		if refund_text != "":
			btn_demolish.text = "Demolir (" + refund_text.strip_edges() + ")"
		else:
			btn_demolish.text = "Demolir"

	btn_demolish.custom_minimum_size = Vector2(132, 40)
	btn_demolish.add_theme_font_size_override("font_size", 12)
	btn_demolish.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))
	btn_demolish.pressed.connect(_on_demolish)
	_content_vbox.add_child(btn_demolish)

func _add_separator() -> void:
	_content_vbox.add_child(HSeparator.new())

func _add_stat_if_positive(label: String, amount: int, suffix: String) -> void:
	if amount > 0:
		_add_stat(label + ": +" + str(amount) + suffix)

func _add_stat(text: String) -> void:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(0.75, 0.8, 0.85))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content_vbox.add_child(label)

# ── Ações de trabalhadores ──
func _on_add_worker() -> void:
	if active_building == null:
		return

	var card = active_building.card_data
	if card != null and active_building.workers_assigned < card.workers_slot and ResourceManager.allocate_population(1):
		active_building.workers_assigned += 1
		_rebuild_ui()

func _on_sub_worker() -> void:
	if active_building == null or active_building.workers_assigned <= 0:
		return

	ResourceManager.deallocate_population(1)
	active_building.workers_assigned -= 1
	_rebuild_ui()

# ── Demolição do edifício ──
func _on_demolish() -> void:
	if active_building == null:
		return

	var card = active_building.card_data

	if card.is_obstacle:
		if not ResourceManager.remove_gold(10):
			return
	else:
		var refund_gold = floor(card.cost_gold * 0.5)
		var refund_wood = floor(card.cost_wood * 0.5)
		if refund_gold > 0: ResourceManager.add_gold(refund_gold)
		if refund_wood > 0: ResourceManager.add_wood(refund_wood)

	if active_building.workers_assigned > 0:
		ResourceManager.deallocate_population(active_building.workers_assigned)

	if GameManager.grid != null:
		GameManager.grid.demolish_building(active_building.position)

	GameManager.selected_building = null
	GlobalEvents.building_selected.emit(null)
