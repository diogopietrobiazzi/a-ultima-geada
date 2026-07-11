extends Resource
class_name BuildingInstance

enum BuildingState { CONSTRUCTING, COMPLETE }

var card_data: CardData
var position: Vector2i
var state: BuildingState = BuildingState.CONSTRUCTING
var build_progress: int = 0  # Dias passados
var build_time_total: int = 0  # Dias necessários
var workers_assigned: int = 0  # Trabalhadores alocados

func _init(p_card_data: CardData = null, p_position: Vector2i = Vector2i.ZERO) -> void:
	card_data = p_card_data
	position = p_position
	if card_data != null:
		build_time_total = card_data.build_time
		workers_assigned = card_data.workers_required
		if build_time_total == 0:
			state = BuildingState.COMPLETE
