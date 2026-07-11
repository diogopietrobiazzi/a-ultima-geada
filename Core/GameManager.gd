extends Node2D
# Gerenciador global de estado. Guarda as referências principais e flags de fim de jogo.

enum Difficulty { FACIL, NORMAL, DIFICIL }
var current_difficulty: Difficulty = Difficulty.NORMAL

var grid: CityGrid = null
var selected_card: CardData = null
var selected_building: BuildingInstance = null
var dragging_card: CardUI = null
var is_game_over := false
var is_game_won := false

func reset() -> void:
	grid = null
	selected_card = null
	selected_building = null
	dragging_card = null
	is_game_over = false
	is_game_won = false

func trigger_game_won() -> void:
	if is_game_over or is_game_won:
		return

	is_game_won = true
	GlobalEvents.game_won.emit()
	print("VITORIA - Voce sobreviveu a Ultima Geada!")

func trigger_game_over() -> void:
	if is_game_over:
		return

	is_game_over = true
	GlobalEvents.game_over.emit()
	print("GAME OVER - A populacao pereceu.")

func advance_day() -> void:
	if is_game_over or is_game_won:
		return

	TimeManager.advance_day()

	if grid != null:
		grid.advance_constructions()

	ResourceManager.process_daily_upkeep()
	DeckManager.draw_card()
	_run_day_milestones(TimeManager.current_day)

	if TimeManager.current_day >= 30:
		trigger_game_won()

func _run_day_milestones(day: int) -> void:
	if day % 3 == 0:
		GlobalEvents.reward_phase.emit()

	if day in [5, 10, 15, 20, 25]:
		GlobalEvents.event_triggered.emit(day)
