extends RefCounted
class_name GameData

var settings: Dictionary = {
	"sound_enabled": true,
	"vibration_enabled": true,
	"theme": "light"
}

var stats: Dictionary = {
	"games_played": 0,
	"total_time": 0.0,
	"best_times": {},  # pet_id_difficulty: time
	"total_moves": 0
}

const SAVE_PATH = "user://pet_puzzle_data.save"

func _init():
	load_data()

func save_data():
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		var data = {
			"settings": settings,
			"stats": stats,
			"version": "1.0"
		}
		file.store_string(JSON.stringify(data))
		file.close()

func load_data():
	if FileAccess.file_exists(SAVE_PATH):
		var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
		if file:
			var json_string = file.get_as_text()
			file.close()
			
			var json = JSON.new()
			var result = json.parse(json_string)
			
			if result == OK:
				var data = json.data
				settings = data.get("settings", settings)
				stats = data.get("stats", stats)

func record_game(game_stats: Dictionary):
	stats.games_played += 1
	stats.total_time += game_stats.time
	stats.total_moves += game_stats.moves
	
	var key = str(game_stats.pet_id) + "_" + str(game_stats.difficulty)
	if not stats.best_times.has(key) or game_stats.time < stats.best_times[key]:
		stats.best_times[key] = game_stats.time
	
	save_data()

func get_best_time(pet_id: int, difficulty: int) -> float:
	var key = str(pet_id) + "_" + str(difficulty)
	return stats.best_times.get(key, 0.0)
