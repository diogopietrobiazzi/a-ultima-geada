extends Node

# Day 1-7: preparation for cold, low wood consumption.
# Day 8-15: extreme cold, high wood consumption.
# Day 16-22: dry-season preparation, hunger pressure rises.
# Day 23-30: extreme dry season, no wood consumption, high food pressure.
enum Season {
	PREP_FRIO,
	FRIO_EXTREMO,
	PREP_SECA,
	SECA_EXTREMA
}

var current_day: int = 1
var current_season: Season = Season.PREP_FRIO

signal season_changed(new_season: Season)

func reset() -> void:
	current_day = 1
	current_season = Season.PREP_FRIO
	season_changed.emit(current_season)

func advance_day() -> void:
	current_day += 1

	var old_season = current_season
	_update_season()
	if old_season != current_season:
		season_changed.emit(current_season)

func _update_season() -> void:
	if current_day <= 7:
		current_season = Season.PREP_FRIO
	elif current_day <= 15:
		current_season = Season.FRIO_EXTREMO
	elif current_day <= 22:
		current_season = Season.PREP_SECA
	else:
		current_season = Season.SECA_EXTREMA

func get_season_description() -> String:
	match current_season:
		Season.PREP_FRIO:
			return "O frio se aproxima. Estoque lenha."
		Season.FRIO_EXTREMO:
			return "Frio mortal. Lenha e vital."
		Season.PREP_SECA:
			return "O frio cede, mas a fome cresce."
		Season.SECA_EXTREMA:
			return "Sem frio, mas a fome e brutal."
	return ""
