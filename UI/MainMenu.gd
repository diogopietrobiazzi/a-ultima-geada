extends Control

@onready var difficulty_option = $CenterContainer/VBoxContainer/ActionPanel/MarginContainer/VBox/OptionButton

func _ready() -> void:
	# Seleciona a dificuldade Normal por padrão
	difficulty_option.select(1)
	
func _on_play_button_pressed() -> void:
	match difficulty_option.selected:
		0: GameManager.current_difficulty = GameManager.Difficulty.FACIL
		1: GameManager.current_difficulty = GameManager.Difficulty.NORMAL
		2: GameManager.current_difficulty = GameManager.Difficulty.DIFICIL
		
	get_tree().change_scene_to_file("res://Scenes/main.tscn")
