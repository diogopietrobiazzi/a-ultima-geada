extends Node

class_name FloatingText

func spawn(world_pos: Vector2, text: String, color: Color) -> void:
	var canvas = get_tree().root
	var instance = Label.new()
	instance.text = text
	instance.add_theme_color_override("font_color", color)
	instance.add_theme_font_size_override("font_size", 18)
	instance.add_theme_color_override("font_outline_color", Color.BLACK)
	instance.add_theme_constant_override("outline_size", 4)
	instance.global_position = world_pos
	instance.z_index = 100
	canvas.add_child(instance)

	var tween = instance.create_tween()
	var jump_height = world_pos.y - randf_range(40, 70)
	var land_height = world_pos.y + randf_range(20, 40)
	var side_drift = world_pos.x + randf_range(-30, 30)
	
	tween.tween_property(instance, "global_position:y", jump_height, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(instance, "global_position:x", side_drift, 1.2).set_ease(Tween.EASE_OUT)
	tween.tween_property(instance, "global_position:y", land_height, 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(instance, "modulate:a", 0.0, 0.8).set_delay(0.2)

	await tween.finished
	instance.queue_free()
	queue_free()
