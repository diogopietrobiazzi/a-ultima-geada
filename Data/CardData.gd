extends Resource
class_name CardData

@export var id: String = ""
@export var card_name: String = "Nova Carta"
@export var cost_gold: int = 0
@export var cost_wood: int = 0
@export var cost_food: int = 0
@export var icon_emoji: String = "?"
@export var texture: Texture2D

# Offset fino aplicado depois que a textura e ancorada no chao do tile.
# Y positivo afunda a arte, Y negativo levanta.
@export var texture_offset: Vector2 = Vector2.ZERO
@export var texture_scale: float = 1.0
@export var color: Color = Color(0.4, 0.5, 0.6)

@export_group("Production")
@export var production_food: int = 0
@export var production_wood: int = 0
@export var production_gold: int = 0
@export var adds_population: int = 0

@export_group("Construction")
@export var build_time: int = 0
@export var workers_required: int = 0
@export var workers_slot: int = 0

@export_group("Card Type")
@export var is_action: bool = false
@export var is_obstacle: bool = false

@export_group("Synergy")
@export var synergy_target: String = ""
@export var synergy_resource: String = ""
@export var synergy_bonus_amount: int = 0
