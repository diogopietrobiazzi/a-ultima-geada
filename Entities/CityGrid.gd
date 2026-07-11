class_name CityGrid
extends Node2D

signal building_placed(cell_pos: Vector2i, building_data: CardData)

const ISO_TILE_W = 128.0
const ISO_TILE_H = 64.0
const TILE_DEPTH = 12.0
const MAP_TEXTURE_FOOTPRINT_W = 118.0
const OBSTACLE_COUNT_MIN = 3
const OBSTACLE_COUNT_MAX = 5

const SNOW_LIGHT = Color(0.88, 0.91, 0.96)
const SNOW_DARK = Color(0.78, 0.82, 0.88)
const SNOW_GRID = Color(0.68, 0.72, 0.80, 0.4)
const PLACE_LEFT = Color(0.36, 0.62, 0.42)
const PLACE_RIGHT = Color(0.28, 0.54, 0.36)
const PLACE_TOP = Color(0.55, 0.82, 0.58)
const PLACE_BORDER = Color(0.2, 0.75, 0.36, 0.7)

const FOREST_CARD = preload("res://Data/floresta.tres")
const LAKE_CARD = preload("res://Data/lago.tres")
const NEIGHBOR_DIRECTIONS = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
]

var grid_bounds := Rect2i(0, 0, 5, 5)
var _grid: Dictionary = {}
var _selection_pulse := 0.0
var _synergy_popup: PanelContainer
var _synergy_label: Label

func _ready() -> void:
	GameManager.grid = self
	position = Vector2(get_viewport().get_visible_rect().size.x * 0.5, 140.0)
	_create_synergy_popup()
	_generate_obstacles()

func map_to_iso(grid_pos: Vector2) -> Vector2:
	var iso_x = (grid_pos.x - grid_pos.y) * (ISO_TILE_W * 0.5)
	var iso_y = (grid_pos.x + grid_pos.y) * (ISO_TILE_H * 0.5)
	return Vector2(iso_x, iso_y)

func iso_to_map(screen_pos: Vector2) -> Vector2i:
	var grid_x = (screen_pos.x / (ISO_TILE_W * 0.5) + screen_pos.y / (ISO_TILE_H * 0.5)) * 0.5
	var grid_y = (screen_pos.y / (ISO_TILE_H * 0.5) - screen_pos.x / (ISO_TILE_W * 0.5)) * 0.5
	return Vector2i(floor(grid_x + 0.5), floor(grid_y + 0.5))

func _process(delta: float) -> void:
	_selection_pulse += delta * 3.0
	_update_synergy_popup()
	queue_redraw()

func _draw() -> void:
	var mouse_cell = get_cell_under_mouse()
	var selected_card = GameManager.selected_card
	var can_place_card = selected_card != null and not selected_card.is_action
	var is_exploring = selected_card != null and selected_card.id == "exploracao"

	var draw_bounds = grid_bounds
	if is_exploring:
		draw_bounds = grid_bounds.grow(1)

	for y in range(draw_bounds.position.y, draw_bounds.end.y):
		for x in range(draw_bounds.position.x, draw_bounds.end.x):
			var cell_pos = Vector2i(x, y)
			var tile_pos = map_to_iso(Vector2(x, y))
			var is_hovered = cell_pos == mouse_cell
			
			if grid_bounds.has_point(cell_pos):
				var item = _grid.get(cell_pos)
				if item is BuildingInstance:
					_draw_building(item, tile_pos, is_hovered)
				else:
					_draw_empty_cell(tile_pos, is_hovered, can_place_card)
			elif is_exploring:
				_draw_expansion_tile(tile_pos, is_hovered)
				
	for y in range(grid_bounds.position.y, grid_bounds.end.y):
		for x in range(grid_bounds.position.x, grid_bounds.end.x):
			var cell_pos = Vector2i(x, y)
			var item = _grid.get(cell_pos)
			if item is BuildingInstance:
				var tile_pos = map_to_iso(Vector2(x, y))
				var top_pos = tile_pos + Vector2(0.0, float(item.get_meta("drop_y", 0.0)))
				var is_hovered = cell_pos == mouse_cell
				_draw_building_labels(item, item.card_data, top_pos, is_hovered)
				if _should_outline_building(item, is_hovered):
					_draw_building_outline(item, top_pos, is_hovered)

func _create_synergy_popup() -> void:
	_synergy_popup = PanelContainer.new()
	_synergy_popup.visible = false
	_synergy_popup.z_index = 100
	_synergy_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.1, 0.12, 0.92)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.border_width_bottom = 2
	style.border_color = Color(0.35, 0.9, 0.55, 0.65)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	_synergy_popup.add_theme_stylebox_override("panel", style)

	_synergy_label = Label.new()
	_synergy_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_synergy_label.add_theme_font_size_override("font_size", 14)
	_synergy_label.add_theme_color_override("font_color", Color(0.64, 1.0, 0.7))
	_synergy_popup.add_child(_synergy_label)
	add_child(_synergy_popup)

func _generate_obstacles() -> void:
	var available_cells: Array[Vector2i] = []
	var center_cell = Vector2i(2, 2)
	for x in range(grid_bounds.position.x, grid_bounds.end.x):
		for y in range(grid_bounds.position.y, grid_bounds.end.y):
			var cell = Vector2i(x, y)
			if cell != center_cell:
				available_cells.append(cell)

	available_cells.shuffle()
	var obstacle_count = randi_range(OBSTACLE_COUNT_MIN, OBSTACLE_COUNT_MAX)
	for i in range(mini(obstacle_count, available_cells.size())):
		var cell = available_cells.pop_back()
		var obstacle_card = FOREST_CARD if randf() < 0.7 else LAKE_CARD
		var obstacle = BuildingInstance.new(obstacle_card, cell)
		obstacle.state = BuildingInstance.BuildingState.COMPLETE
		_grid[cell] = obstacle

func can_expand_at(cell_pos: Vector2i) -> bool:
	if _is_cell_inside_grid(cell_pos): return false
	return grid_bounds.grow(1).has_point(cell_pos)

func expand_bounds(cell_pos: Vector2i) -> void:
	var old_bounds = grid_bounds
	var new_rect = grid_bounds
	if cell_pos.x < grid_bounds.position.x: new_rect.position.x -= 1; new_rect.size.x += 1
	if cell_pos.x >= grid_bounds.end.x: new_rect.size.x += 1
	if cell_pos.y < grid_bounds.position.y: new_rect.position.y -= 1; new_rect.size.y += 1
	if cell_pos.y >= grid_bounds.end.y: new_rect.size.y += 1
	
	grid_bounds = new_rect
	
	var cells_to_spawn: Array[Vector2i] = []
	for x in range(new_rect.position.x, new_rect.end.x):
		for y in range(new_rect.position.y, new_rect.end.y):
			var cell = Vector2i(x, y)
			if not old_bounds.has_point(cell):
				cells_to_spawn.append(cell)
				
	for cell in cells_to_spawn:
		if randf() < 0.2:
			var obstacle_card = FOREST_CARD if randf() < 0.7 else LAKE_CARD
			var obstacle = BuildingInstance.new(obstacle_card, cell)
			obstacle.state = BuildingInstance.BuildingState.COMPLETE
			_grid[cell] = obstacle
	
	queue_redraw()
	GlobalEvents.camera_shake.emit(8.0)

func _update_synergy_popup() -> void:
	var selected_card = GameManager.selected_card
	if selected_card == null or selected_card.is_action:
		_synergy_popup.hide()
		return

	var mouse_cell = get_cell_under_mouse()
	if not is_cell_empty(mouse_cell):
		_synergy_popup.hide()
		return

	var parts = _get_bonus_parts(selected_card, mouse_cell)
	if parts.is_empty():
		_synergy_popup.hide()
		return

	_synergy_label.text = "Sinergia: " + " | ".join(parts)
	_synergy_popup.show()

	var bounce = sin(_selection_pulse * 4.0) * 4.0
	var iso_pos = map_to_iso(Vector2(mouse_cell.x, mouse_cell.y))
	_synergy_popup.position = iso_pos + Vector2(-_synergy_popup.size.x * 0.5, -34.0 + bounce)

func _get_bonus_parts(card: CardData, cell_pos: Vector2i) -> Array[String]:
	var bonus = ResourceManager.get_adjacency_bonus(card, cell_pos)
	var parts: Array[String] = []
	_append_bonus_part(parts, bonus, "wood", "lenha")
	_append_bonus_part(parts, bonus, "food", "comida")
	_append_bonus_part(parts, bonus, "gold", "ouro")
	return parts

func _append_bonus_part(parts: Array[String], bonus: Dictionary, key: String, label: String) -> void:
	var amount = int(bonus.get(key, 0))
	if amount > 0:
		parts.append("+" + str(amount) + " " + label)

func get_iso_polygon(center: Vector2, width: float, height: float) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0, -height * 0.5),
		center + Vector2(width * 0.5, 0),
		center + Vector2(0, height * 0.5),
		center + Vector2(-width * 0.5, 0),
	])

func _draw_empty_cell(tile_pos: Vector2, is_hovered: bool, can_place_card: bool) -> void:
	if is_hovered and can_place_card:
		_draw_placement_tile(tile_pos)
	else:
		_draw_snow_tile(tile_pos, is_hovered)

func _draw_placement_tile(tile_pos: Vector2) -> void:
	var top_poly = get_iso_polygon(tile_pos, ISO_TILE_W, ISO_TILE_H)
	var left_face = PackedVector2Array([
		tile_pos + Vector2(-ISO_TILE_W * 0.5, 0),
		tile_pos + Vector2(0, ISO_TILE_H * 0.5),
		tile_pos + Vector2(0, ISO_TILE_H * 0.5 + TILE_DEPTH),
		tile_pos + Vector2(-ISO_TILE_W * 0.5, TILE_DEPTH),
	])
	var right_face = PackedVector2Array([
		tile_pos + Vector2(0, ISO_TILE_H * 0.5),
		tile_pos + Vector2(ISO_TILE_W * 0.5, 0),
		tile_pos + Vector2(ISO_TILE_W * 0.5, TILE_DEPTH),
		tile_pos + Vector2(0, ISO_TILE_H * 0.5 + TILE_DEPTH),
	])

	draw_polygon(left_face, PackedColorArray([PLACE_LEFT]))
	draw_polygon(right_face, PackedColorArray([PLACE_RIGHT]))
	draw_polygon(top_poly, PackedColorArray([PLACE_TOP]))
	_draw_polyline_closed(top_poly, PLACE_BORDER, 2.0)

func _draw_expansion_tile(tile_pos: Vector2, is_hovered: bool) -> void:
	var top_poly = get_iso_polygon(tile_pos, ISO_TILE_W, ISO_TILE_H)
	var color = Color(0.9, 0.7, 0.2, 0.4) if is_hovered else Color(0.9, 0.7, 0.2, 0.15)
	draw_polygon(top_poly, PackedColorArray([color]))
	_draw_polyline_closed(top_poly, Color(0.9, 0.7, 0.2, 0.8), 2.0)

# Desenha um prédio na grade, incluindo a neve embaixo e efeitos visuais
func _draw_building(item: BuildingInstance, tile_pos: Vector2, is_hovered: bool) -> void:
	var card = item.card_data
	var top_pos = tile_pos + Vector2(0.0, float(item.get_meta("drop_y", 0.0)))

	_draw_snow_tile(tile_pos, is_hovered)
	if card == null:
		return

	# Destaca visualmente se estiver em construção
	var mod_color = Color(0.35, 0.65, 1.0, 0.65) if item.state == BuildingInstance.BuildingState.CONSTRUCTING else Color.WHITE
	_draw_card_texture(card, top_pos, mod_color)

	# Efeitos ociosos de fumaça e brilho se a construção já terminou
	if item.state == BuildingInstance.BuildingState.COMPLETE and not card.is_obstacle:
		_draw_idle_effects(item, top_pos)

# Efeito charmoso de fumaça e calor saindo das construções ativas
func _draw_idle_effects(item: BuildingInstance, top_pos: Vector2) -> void:
	var time_sec = Time.get_ticks_msec() / 1000.0
	var smoke_y = -20.0 - fmod(time_sec * 15.0 + item.position.x * 5.0 + item.position.y * 3.0, 30.0)
	var smoke_x = sin(time_sec * 3.0 + item.position.y) * 8.0
	var smoke_alpha = 1.0 - (abs(smoke_y + 20.0) / 30.0)

	draw_circle(top_pos + Vector2(smoke_x, smoke_y), 4.0, Color(1, 1, 1, smoke_alpha * 0.38))
	draw_circle(top_pos + Vector2(smoke_x * 0.5, smoke_y + 10.0), 3.0, Color(1, 1, 1, smoke_alpha * 0.18))

func _draw_building_labels(item: BuildingInstance, card: CardData, top_pos: Vector2, is_hovered: bool) -> void:
	if item.state == BuildingInstance.BuildingState.CONSTRUCTING:
		var days_left = maxi(item.build_time_total - item.build_progress, 0)
		var progress_ratio = 1.0
		if item.build_time_total > 0:
			progress_ratio = float(item.build_progress) / float(item.build_time_total)
			
		var bar_w = 32.0
		var bar_h = 4.0
		var bar_pos = top_pos + Vector2(-bar_w * 0.5, 6.0)
		
		draw_rect(Rect2(bar_pos - Vector2(2, 2), Vector2(bar_w + 4, bar_h + 4)), Color(0.08, 0.08, 0.08, 0.9))
		if progress_ratio > 0.0:
			draw_rect(Rect2(bar_pos, Vector2(bar_w * progress_ratio, bar_h)), Color(0.2, 0.85, 0.35, 0.95))
			
		var text = str(days_left) + "d"
		draw_string(ThemeDB.fallback_font, bar_pos + Vector2(0, -4), text, HORIZONTAL_ALIGNMENT_CENTER, bar_w, 10, Color(0.9, 0.95, 1.0, 0.9))
		return

	var selected = GameManager.selected_building == item
	var show_details = selected or is_hovered
	
	if show_details and item.workers_assigned > 0 and card.workers_slot > 0:
		var w_total = card.workers_slot
		var w_assigned = item.workers_assigned
		var dot_radius = 2.5
		var spacing = 8.0
		var total_width = (w_total - 1) * spacing
		var start_pos = top_pos + Vector2(-total_width * 0.5, 14.0)
		
		var bg_w = total_width + 12.0
		var bg_rect = Rect2(start_pos + Vector2(-6, -5), Vector2(bg_w, 10))
		draw_rect(bg_rect, Color(0, 0, 0, 0.75))
		
		for i in range(w_total):
			var dot_pos = start_pos + Vector2(i * spacing, 0)
			var color = Color(0.95, 0.85, 0.25) if i < w_assigned else Color(0.3, 0.3, 0.3)
			draw_circle(dot_pos, dot_radius, color)

func _should_outline_building(item: BuildingInstance, is_hovered: bool) -> bool:
	return GameManager.selected_building == item or (is_hovered and GameManager.selected_card == null)

func _draw_building_outline(item: BuildingInstance, top_pos: Vector2, is_hovered: bool) -> void:
	var pulse = (sin(_selection_pulse) + 1.0) * 0.5
	var outline_color = Color(1.0, 0.85, 0.3, 0.42 + pulse * 0.38)
	if GameManager.selected_building != item and is_hovered:
		outline_color = Color(1.0, 1.0, 1.0, 0.35)
	_draw_polyline_closed(get_iso_polygon(top_pos, ISO_TILE_W, ISO_TILE_H), outline_color, 3.0)

func _draw_snow_tile(tile_pos: Vector2, is_hovered: bool = false) -> void:
	var top_poly = get_iso_polygon(tile_pos, ISO_TILE_W, ISO_TILE_H)
	var left_face = PackedVector2Array([
		tile_pos + Vector2(-ISO_TILE_W * 0.5, 0),
		tile_pos + Vector2(0, ISO_TILE_H * 0.5),
		tile_pos + Vector2(0, ISO_TILE_H * 0.5 + TILE_DEPTH),
		tile_pos + Vector2(-ISO_TILE_W * 0.5, TILE_DEPTH),
	])
	var right_face = PackedVector2Array([
		tile_pos + Vector2(0, ISO_TILE_H * 0.5),
		tile_pos + Vector2(ISO_TILE_W * 0.5, 0),
		tile_pos + Vector2(ISO_TILE_W * 0.5, TILE_DEPTH),
		tile_pos + Vector2(0, ISO_TILE_H * 0.5 + TILE_DEPTH),
	])

	draw_polygon(left_face, PackedColorArray([SNOW_DARK.darkened(0.2)]))
	draw_polygon(right_face, PackedColorArray([SNOW_DARK.darkened(0.3)]))
	draw_polygon(top_poly, PackedColorArray([SNOW_LIGHT.lightened(0.2) if is_hovered else SNOW_LIGHT]))
	_draw_polyline_closed(top_poly, SNOW_GRID, 1.0)

func _draw_card_texture(card: CardData, top_pos: Vector2, mod_color: Color = Color.WHITE) -> void:
	if card.texture == null:
		return

	var tex_size = card.texture.get_size()
	if tex_size.x <= 0.0:
		return

	var target_width = MAP_TEXTURE_FOOTPRINT_W * card.texture_scale
	var scale_factor = target_width / tex_size.x
	var dest_size = tex_size * scale_factor
	var dest_pos = Vector2(
		top_pos.x - dest_size.x * 0.5,
		top_pos.y - dest_size.y * 0.5
	) + card.texture_offset

	draw_texture_rect(card.texture, Rect2(dest_pos, dest_size), false, mod_color)

func _draw_polyline_closed(points: PackedVector2Array, color: Color, width: float) -> void:
	var outline = PackedVector2Array(points)
	outline.append(points[0])
	draw_polyline(outline, color, width)

func is_cell_empty(cell_pos: Vector2i) -> bool:
	return _is_cell_inside_grid(cell_pos) and not _grid.has(cell_pos)

func _is_cell_inside_grid(cell_pos: Vector2i) -> bool:
	return grid_bounds.has_point(cell_pos)

func get_building(cell_pos: Vector2i):
	return _grid.get(cell_pos, null)

func count_neighbors(cell_pos: Vector2i, accepted_names: Array) -> int:
	var count = 0
	for direction in NEIGHBOR_DIRECTIONS:
		var neighbor = get_building(cell_pos + direction)
		if neighbor is BuildingInstance and neighbor.card_data != null and neighbor.card_data.id in accepted_names:
			count += 1
	return count

func place_building(cell_pos: Vector2i, building_data: CardData) -> BuildingInstance:
	if not is_cell_empty(cell_pos):
		return null

	var building = BuildingInstance.new(building_data, cell_pos)
	_grid[cell_pos] = building
	building.set_meta("drop_y", -150.0)

	var tween = create_tween()
	tween.tween_method(func(value: float): _set_building_drop(value, building), -150.0, 0.0, 0.4) \
		.set_ease(Tween.EASE_OUT) \
		.set_trans(Tween.TRANS_BOUNCE)
	tween.tween_callback(func(): GlobalEvents.camera_shake.emit(6.0))

	queue_redraw()
	building_placed.emit(cell_pos, building_data)
	return building

func _set_building_drop(value: float, building: BuildingInstance) -> void:
	building.set_meta("drop_y", value)
	queue_redraw()

func demolish_building(cell_pos: Vector2i) -> void:
	if _grid.has(cell_pos):
		_grid.erase(cell_pos)
		queue_redraw()

func advance_constructions() -> void:
	for cell_pos in _grid.keys():
		var item = _grid[cell_pos]
		if item is BuildingInstance and item.state == BuildingInstance.BuildingState.CONSTRUCTING:
			item.build_progress += 1
			if item.build_progress >= item.build_time_total:
				item.state = BuildingInstance.BuildingState.COMPLETE
	queue_redraw()

func get_cell_under_mouse() -> Vector2i:
	return iso_to_map(to_local(get_global_mouse_position()))

func get_daily_production() -> Dictionary:
	var production = {"wood": 0, "food": 0, "gold": 0}
	for cell_pos in _grid.keys():
		var item = _grid[cell_pos]
		if _can_produce(item):
			_add_card_production(production, item.card_data)
			_add_adjacency_production(production, item.card_data, cell_pos)
	return production

func _can_produce(item) -> bool:
	return item is BuildingInstance \
		and item.card_data != null \
		and item.state == BuildingInstance.BuildingState.COMPLETE \
		and not item.card_data.is_obstacle \
		and (item.workers_assigned > 0 or item.card_data.workers_slot == 0)

func _add_card_production(production: Dictionary, card: CardData) -> void:
	production["food"] += card.production_food
	production["wood"] += card.production_wood
	production["gold"] += card.production_gold

func _add_adjacency_production(production: Dictionary, card: CardData, cell_pos: Vector2i) -> void:
	var bonus = ResourceManager.get_adjacency_bonus(card, cell_pos)
	for key in production.keys():
		production[key] += int(bonus.get(key, 0))

func remove_workers(amount: int) -> void:
	var remaining = amount
	for cell_pos in _grid.keys():
		if remaining <= 0:
			return

		var item = _grid[cell_pos]
		if item is BuildingInstance and item.workers_assigned > 0:
			var removed = mini(item.workers_assigned, remaining)
			item.workers_assigned -= removed
			remaining -= removed
