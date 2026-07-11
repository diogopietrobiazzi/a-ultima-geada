extends Node

signal game_over
signal game_won
signal reward_phase
signal event_triggered(event_id: int)
signal building_selected(building: BuildingInstance)
signal camera_shake(intensity: float)

# Sinal para animações de recurso no HUD (tipo, delta, novo_valor)
signal resource_changed(resource_name: String, delta: int, new_value: int)

# Sinal para o resumo diário
signal daily_summary(summary: Dictionary)
