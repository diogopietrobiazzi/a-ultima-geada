extends Node2D

const FEEDBACK_OK = Color(0.72, 0.9, 1.0)
const FEEDBACK_WARN = Color(1.0, 0.82, 0.28)
const FEEDBACK_ERROR = Color(1.0, 0.32, 0.32)
const FEEDBACK_MAGIC = Color(0.8, 0.55, 1.0)

var snow_particles: CPUParticles2D

func _ready() -> void:
	ResourceManager.reset()
	DeckManager.reset()
	TimeManager.reset()
	GameManager.reset()

	GameManager.grid = $CityGrid
	_setup_snow()

func _setup_snow() -> void:
	snow_particles = CPUParticles2D.new()
	snow_particles.amount = 300
	snow_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow_particles.emission_rect_extents = Vector2(1000, 1)
	snow_particles.position = Vector2(500, -200)
	snow_particles.direction = Vector2(-0.2, 1.0)
	snow_particles.spread = 20.0
	snow_particles.gravity = Vector2(0, 40)
	snow_particles.initial_velocity_min = 50.0
	snow_particles.initial_velocity_max = 100.0
	snow_particles.scale_amount_min = 2.0
	snow_particles.scale_amount_max = 5.0
	snow_particles.color = Color(1.0, 1.0, 1.0, 0.4)
	snow_particles.lifetime = 10.0
	snow_particles.preprocess = 10.0
	add_child(snow_particles)
	move_child(snow_particles, get_child_count() - 1)

	TimeManager.season_changed.connect(_on_season_changed)
	_on_season_changed(TimeManager.current_season)

func _on_season_changed(season: TimeManager.Season) -> void:
	match season:
		TimeManager.Season.PREP_FRIO:
			_configure_snow(300, Vector2(0, 40), 50.0, 100.0)
		TimeManager.Season.FRIO_EXTREMO:
			_configure_snow(800, Vector2(-80, 80), 100.0, 200.0)
		TimeManager.Season.PREP_SECA:
			_configure_snow(150, Vector2(0, 20), 50.0, 60.0)
		TimeManager.Season.SECA_EXTREMA:
			_configure_snow(20, Vector2(0, 10), 50.0, 30.0)

func _configure_snow(amount: int, gravity: Vector2, velocity_min: float, velocity_max: float) -> void:
	if snow_particles == null:
		return

	snow_particles.amount = amount
	snow_particles.gravity = gravity
	snow_particles.initial_velocity_min = velocity_min
	snow_particles.initial_velocity_max = velocity_max

func _unhandled_input(event: InputEvent) -> void:
	if GameManager.is_game_over or GameManager.is_game_won:
		return

	if not _is_left_click(event) or GameManager.grid == null:
		return

	var selected_card = GameManager.selected_card
	var cell_pos = GameManager.grid.get_cell_under_mouse()

	if selected_card != null:
		_handle_card_click(selected_card, cell_pos)
	else:
		_select_building_at(cell_pos)

func _is_left_click(event: InputEvent) -> bool:
	return event is InputEventMouseButton \
		and event.pressed \
		and event.button_index == MOUSE_BUTTON_LEFT

func _handle_card_click(card: CardData, cell_pos: Vector2i) -> void:
	if card.is_action:
		if card.id == "exploracao":
			_try_explore(card, cell_pos)
		else:
			_try_play_action(card)
	else:
		_try_place_building(card, cell_pos)

func _try_explore(card: CardData, cell_pos: Vector2i) -> void:
	var grid = GameManager.grid
	if grid == null or not grid.can_expand_at(cell_pos):
		_show_feedback("Longe da fronteira", FEEDBACK_WARN)
		return

	if not _can_afford(card):
		return

	_deduct_costs(card)
	grid.expand_bounds(cell_pos)

	DeckManager.play_card(card)
	GameManager.selected_card = null
	_show_feedback("Território Expandido!", FEEDBACK_MAGIC)

func _try_play_action(card: CardData) -> void:
	if not _can_afford(card):
		return

	_deduct_costs(card)
	_apply_card_effects(card)
	
	DeckManager.play_card(card)
	GameManager.selected_card = null
	_show_feedback("Magia conjurada", FEEDBACK_MAGIC)

func _try_place_building(card: CardData, cell_pos: Vector2i) -> void:
	var grid = GameManager.grid
	if grid == null or not grid.is_cell_empty(cell_pos):
		_show_feedback("Terreno ocupado", FEEDBACK_WARN)
		return

	if not _can_afford(card):
		return

	if ResourceManager.population_free < card.workers_required:
		_show_feedback("Sem trabalhadores", FEEDBACK_ERROR)
		return

	_deduct_costs(card)
	ResourceManager.allocate_population(card.workers_required)

	var building = grid.place_building(cell_pos, card)
	if building == null:
		# Devolve os recursos se der erro na alocação real
		ResourceManager.add_gold(card.cost_gold)
		ResourceManager.add_wood(card.cost_wood)
		ResourceManager.add_food(card.cost_food)
		ResourceManager.deallocate_population(card.workers_required)
		_show_feedback("Terreno inválido", FEEDBACK_ERROR)
		return

	if card.adds_population > 0:
		ResourceManager.add_population(card.adds_population)

	DeckManager.play_card(card)
	GameManager.selected_card = null
	_show_feedback("Construção iniciada", FEEDBACK_OK)

# --- Métodos Auxiliares de Custo ---

# Retorna verdadeiro se o jogador tiver os recursos necessários
func _can_afford(card: CardData) -> bool:
	if ResourceManager.gold < card.cost_gold:
		_show_feedback("Sem ouro", FEEDBACK_WARN)
		return false
	if ResourceManager.wood < card.cost_wood:
		_show_feedback("Sem lenha", FEEDBACK_WARN)
		return false
	if ResourceManager.food < card.cost_food:
		_show_feedback("Sem comida", FEEDBACK_WARN)
		return false
	return true

# Debita os recursos básicos usados para baixar a carta
func _deduct_costs(card: CardData) -> void:
	ResourceManager.remove_gold(card.cost_gold)
	ResourceManager.remove_wood(card.cost_wood)
	ResourceManager.remove_food(card.cost_food)

func _apply_card_effects(card: CardData) -> void:
	if card.production_food > 0:
		ResourceManager.add_food(card.production_food)
	if card.production_wood > 0:
		ResourceManager.add_wood(card.production_wood)
	if card.production_gold > 0:
		ResourceManager.add_gold(card.production_gold)

func _select_building_at(cell_pos: Vector2i) -> void:
	var building = GameManager.grid.get_building(cell_pos)
	GameManager.selected_building = building if building is BuildingInstance else null
	GlobalEvents.building_selected.emit(GameManager.selected_building)

func _show_feedback(text: String, color: Color) -> void:
	var feedback = FloatingText.new()
	add_child(feedback)
	feedback.spawn(get_global_mouse_position(), text, color)
