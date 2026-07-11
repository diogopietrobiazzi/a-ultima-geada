extends Panel
class_name GameOverPanel

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hide()

func _ready() -> void:
	GlobalEvents.game_over.connect(_show_panel)

func _show_panel() -> void:
	for child in get_children():
		child.queue_free()

	# Fundo vermelho escuro para indicar falha e perigo
	var overlay = ColorRect.new()
	overlay.color = Color(0.15, 0.05, 0.05, 0.0)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)

	var vbox = _create_center_box()
	_add_label(vbox, "❄️", 64, Color(0.8, 0.9, 1.0))
	_add_label(vbox, "A CIDADE CONGELOU", 36, Color(0.9, 0.3, 0.3))
	_add_label(vbox, _get_subtitle(), 18, Color(0.72, 0.64, 0.64))
	_add_label(vbox, _get_stats_text(), 14, Color(0.62, 0.54, 0.54))

	var button = Button.new()
	button.text = "Tentar novamente"
	button.custom_minimum_size = Vector2(220, 50)
	button.pressed.connect(_on_restart)
	vbox.add_child(button)

	show()
	_animate_in(overlay, vbox)

# Caixa centralizada que aparece com animação elástica
func _create_center_box() -> VBoxContainer:
	var vbox = VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.offset_left = -250
	vbox.offset_right = 250
	vbox.offset_top = -140
	vbox.offset_bottom = 140
	vbox.add_theme_constant_override("separation", 15)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.pivot_offset = Vector2(250, 140)
	vbox.scale = Vector2(0.7, 0.7)
	vbox.modulate.a = 0.0
	add_child(vbox)
	return vbox

func _add_label(parent: Control, text: String, font_size: int, color: Color) -> void:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)

func _get_subtitle() -> String:
	if ResourceManager.population <= 0:
		return "A população pereceu no dia " + str(TimeManager.current_day) + "."
	return "O frio venceu no dia " + str(TimeManager.current_day) + "."

func _get_stats_text() -> String:
	return "🗓️ Dias Sobrevividos: " + str(TimeManager.current_day) \
		+ " | 👥 População Restante: " + str(ResourceManager.population)

# Animação suave para revelar a tela de derrota
func _animate_in(overlay: ColorRect, content: Control) -> void:
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(overlay, "color:a", 0.92, 0.55).set_ease(Tween.EASE_OUT)
	tween.tween_property(content, "scale", Vector2.ONE, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(content, "modulate:a", 1.0, 0.35).set_ease(Tween.EASE_OUT)

# Reseta as flags e recarrega a cena
func _on_restart() -> void:
	GameManager.is_game_over = false
	GameManager.is_game_won = false
	get_tree().reload_current_scene()
