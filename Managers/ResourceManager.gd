extends Node

# ── Recursos Iniciais (generosos para MVP) ──
const STARTING_GOLD: int = 35
const STARTING_POPULATION: int = 8
const STARTING_POPULATION_FREE: int = 8
const STARTING_FOOD: int = 20
const STARTING_WOOD: int = 15

# ── Taxas de Consumo (Balanceamento) ──
const FOOD_CONSUMPTION_LATE: float = 1.5
const FOOD_CONSUMPTION_MID: float = 1.0
const FOOD_CONSUMPTION_EARLY: float = 0.5
const WOOD_CONSUMPTION_FRIO_EXTREMO: float = 1.0
const WOOD_CONSUMPTION_PREP: float = 0.2

var gold: int = STARTING_GOLD
var population: int = STARTING_POPULATION
var population_free: int = STARTING_POPULATION_FREE
var food: int = STARTING_FOOD
var wood: int = STARTING_WOOD

var wood_deficit_days: int = 0
var wood_sufficient_days: int = 0

# ── Sinais locais (internos, para quem precisar) ──
signal gold_changed(new_value: int)
signal population_changed(new_value: int)
signal population_free_changed(new_value: int)
signal food_changed(new_value: int)
signal wood_changed(new_value: int)

# ── Reset para novo jogo ──
func reset() -> void:
	var multiplier := 1.0
	if GameManager.current_difficulty == GameManager.Difficulty.FACIL:
		multiplier = 1.2
	elif GameManager.current_difficulty == GameManager.Difficulty.DIFICIL:
		multiplier = 0.8
		
	gold = int(STARTING_GOLD * multiplier)
	population = STARTING_POPULATION
	population_free = STARTING_POPULATION_FREE
	food = int(STARTING_FOOD * multiplier)
	wood = int(STARTING_WOOD * multiplier)
	wood_deficit_days = 0
	wood_sufficient_days = 0

# ── Modificadores de Recurso (emitem animação via GlobalEvents) ──

func add_gold(amount: int) -> void:
	var old = gold
	gold = maxi(gold + amount, 0)
	gold_changed.emit(gold)
	if amount != 0:
		GlobalEvents.resource_changed.emit("gold", gold - old, gold)

func remove_gold(amount: int) -> bool:
	if amount <= 0:
		return true
	if gold < amount:
		return false
	var old = gold
	gold -= amount
	gold_changed.emit(gold)
	GlobalEvents.resource_changed.emit("gold", gold - old, gold)
	return true

func add_food(amount: int) -> void:
	var old = food
	food = maxi(food + amount, 0)
	food_changed.emit(food)
	if amount != 0:
		GlobalEvents.resource_changed.emit("food", food - old, food)

func remove_food(amount: int) -> bool:
	if amount <= 0:
		return true
	if food < amount:
		return false
	var old = food
	food -= amount
	food_changed.emit(food)
	GlobalEvents.resource_changed.emit("food", food - old, food)
	return true

func add_wood(amount: int) -> void:
	var old = wood
	wood = maxi(wood + amount, 0)
	wood_changed.emit(wood)
	if amount != 0:
		GlobalEvents.resource_changed.emit("wood", wood - old, wood)

func remove_wood(amount: int) -> bool:
	if amount <= 0:
		return true
	if wood < amount:
		return false
	var old = wood
	wood -= amount
	wood_changed.emit(wood)
	GlobalEvents.resource_changed.emit("wood", wood - old, wood)
	return true

func add_population(amount: int) -> void:
	if amount < 0:
		_kill_population(abs(amount))
		return

	var old = population
	population = maxi(population + amount, 0)
	population_free = clampi(population_free + amount, 0, population)
	population_changed.emit(population)
	population_free_changed.emit(population_free)
	if amount != 0:
		GlobalEvents.resource_changed.emit("population", population - old, population)

func allocate_population(amount: int) -> bool:
	if amount <= 0:
		return true
	if population_free < amount:
		return false
	population_free -= amount
	population_free_changed.emit(population_free)
	return true

func deallocate_population(amount: int) -> void:
	if amount <= 0:
		return
	population_free = mini(population_free + amount, population)
	population_free_changed.emit(population_free)

# ── Consumo diário com progressão por estação ──

func process_daily_upkeep() -> void:
	var total_food_produced: int = 0
	var total_wood_produced: int = 0
	var total_gold_produced: int = 0

	# 1. Busca a produção total encapsulada no CityGrid
	if GameManager.grid != null:
		var prod = GameManager.grid.get_daily_production()
		total_food_produced = prod.get("food", 0)
		total_wood_produced = prod.get("wood", 0)
		total_gold_produced = prod.get("gold", 0)

	# 2. Consumo da população (escala com estação e progressão)
	var food_consumed: int = _get_food_consumption()
	var wood_consumed: int = _get_wood_consumption()

	# 3. Produção
	add_food(total_food_produced)
	add_wood(total_wood_produced)
	add_gold(total_gold_produced)

	# 4. Consumo de comida
	var food_deficit: int = 0
	if food >= food_consumed:
		food -= food_consumed
	else:
		food_deficit = food_consumed - food
		food = 0
		_kill_population(food_deficit)
	food_changed.emit(food)
	GlobalEvents.resource_changed.emit("food", -food_consumed, food)

	# 5. Consumo de lenha
	var wood_deficit: int = 0
	if wood >= wood_consumed:
		wood -= wood_consumed
		wood_sufficient_days += 1
		if wood_sufficient_days >= 3:
			wood_deficit_days = 0
	else:
		wood_deficit = wood_consumed - wood
		wood = 0
		wood_sufficient_days = 0
		wood_deficit_days += 1
		
		var death_chance = 0.1 * pow(2.0, wood_deficit_days - 1)
		var deaths = 0
		for i in range(wood_deficit):
			if randf() < death_chance:
				deaths += 1
				
		if deaths > 0:
			_kill_population(deaths)
			
	wood_changed.emit(wood)
	if wood_consumed > 0:
		GlobalEvents.resource_changed.emit("wood", -wood_consumed, wood)


	# 6. Resumo diário
	var summary = {
		"day": TimeManager.current_day,
		"food_produced": total_food_produced,
		"food_consumed": food_consumed,
		"wood_produced": total_wood_produced,
		"wood_consumed": wood_consumed,
		"gold_produced": total_gold_produced,
		"food_deficit": food_deficit,
		"wood_deficit": wood_deficit,
	}
	GlobalEvents.daily_summary.emit(summary)

	# 7. Verificar fim de jogo
	if population <= 0:
		GameManager.trigger_game_over()

# ── Consumo progressivo por estação ──

func _get_food_consumption() -> int:
	var base: float = population * FOOD_CONSUMPTION_EARLY
	var day = TimeManager.current_day
	if day >= 20:
		base = population * FOOD_CONSUMPTION_LATE
	elif day >= 10:
		base = population * FOOD_CONSUMPTION_MID
	return int(ceil(base))

func _get_wood_consumption() -> int:
	var season = TimeManager.current_season
	match season:
		TimeManager.Season.PREP_FRIO:
			return int(ceil(population * WOOD_CONSUMPTION_PREP))
		TimeManager.Season.FRIO_EXTREMO:
			return int(ceil(population * WOOD_CONSUMPTION_FRIO_EXTREMO))
		TimeManager.Season.PREP_SECA:
			return int(ceil(population * WOOD_CONSUMPTION_PREP))
		TimeManager.Season.SECA_EXTREMA:
			return 0
		_:
			return 0

# ── Morte e desalocação ──

func _kill_population(amount: int) -> void:
	if amount <= 0:
		return
	population -= amount
	population = maxi(population, 0)

	population_free -= amount
	if population_free < 0:
		var workers_to_remove = abs(population_free)
		population_free = 0
		_remove_workers_from_buildings(workers_to_remove)

	population_changed.emit(population)
	population_free_changed.emit(population_free)
	GlobalEvents.resource_changed.emit("population", -amount, population)

func _remove_workers_from_buildings(amount: int) -> void:
	if GameManager.grid != null:
		GameManager.grid.remove_workers(amount)

func get_adjacency_bonus(card: CardData, cell_pos: Vector2i) -> Dictionary:
	var bonus = {"wood": 0, "food": 0, "gold": 0}
	if GameManager.grid == null or card == null:
		return bonus
		
	if card.synergy_target != "" and card.synergy_bonus_amount > 0:
		var count = GameManager.grid.count_neighbors(cell_pos, [card.synergy_target])
		if count > 0 and bonus.has(card.synergy_resource):
			bonus[card.synergy_resource] += count * card.synergy_bonus_amount
		
	return bonus
