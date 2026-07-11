extends Panel
class_name VictoryPanel

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hide()

func _ready() -> void:
	GlobalEvents.game_won.connect(_show_panel)

func _show_panel() -> void:
	for child in get_children():
		child.queue_free()

	# Fundo verde escuro para dar tom de natureza e alívio
	var overlay = ColorRect.new()
	overlay.color = Color(0.05, 0.12, 0.08, 0.0)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)

	var vbox = _create_center_box()
	_add_label(vbox, "✨", 64, Color(1.0, 0.9, 0.45))
	_add_label(vbox, "VITÓRIA", 42, Color(1.0, 0.85, 0.3))
	_add_label(vbox, "A humanidade sobreviveu à última geada.", 18, Color(0.72, 0.88, 0.72))
	_add_label(vbox, _get_stats_text(), 14, Color(0.62, 0.72, 0.66))

	var button = Button.new()
	button.text = "Jogar novamente"
	button.custom_minimum_size = Vector2(220, 50)
	button.pressed.connect(_on_restart)
	vbox.add_child(button)

	show()
	_animate_in(overlay, vbox)
	_spawn_confetti()

# Cria o contêiner central que será animado (bounce)
func _create_center_box() -> VBoxContainer:
	var vbox = VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.offset_left = -280
	vbox.offset_right = 280
	vbox.offset_top = -140
	vbox.offset_bottom = 140
	vbox.add_theme_constant_override("separation", 15)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.pivot_offset = Vector2(280, 140)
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

func _get_stats_text() -> String:
	return "🗓️ Dias: " + str(TimeManager.current_day) \
		+ " | 👥 População Final: " + str(ResourceManager.population) \
		+ " | 💰 Ouro Restante: " + str(ResourceManager.gold)

# Animação suave com elástico na caixa de texto
func _animate_in(overlay: ColorRect, content: Control) -> void:
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(overlay, "color:a", 0.92, 0.55).set_ease(Tween.EASE_OUT)
	tween.tween_property(content, "scale", Vector2.ONE, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(content, "modulate:a", 1.0, 0.35).set_ease(Tween.EASE_OUT)

# Sistema de partículas improvisado usando emojis coloridos
func _spawn_confetti() -> void:
	var viewport_size = get_viewport().get_visible_rect().size
	var symbols = ["🎉", "⭐", "❄️", "✨", "❤️‍🔥"]
	for i in range(14):
		var confetti = Label.new()
		confetti.text = symbols[i % symbols.size()]
		confetti.add_theme_font_size_override("font_size", randi_range(20, 36))
		confetti.add_theme_color_override("font_color", Color(randf_range(0.7, 1.0), randf_range(0.65, 1.0), randf_range(0.3, 0.8)))
		confetti.position = Vector2(randf_range(50, viewport_size.x - 50), -50)
		confetti.modulate.a = 0.0
		add_child(confetti)

		var tween = confetti.create_tween()
		tween.set_parallel(true)
		tween.tween_property(confetti, "position:y", randf_range(100, viewport_size.y - 90), randf_range(1.5, 3.0)).set_delay(i * 0.08).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(confetti, "modulate:a", 1.0, 0.25).set_delay(i * 0.08)
		tween.tween_property(confetti, "rotation", randf_range(-1.0, 1.0), 2.0).set_delay(i * 0.08)

# Recarrega a cena e limpa o estado singleton
func _on_restart() -> void:
	GameManager.is_game_over = false
	GameManager.is_game_won = false
	get_tree().reload_current_scene()

