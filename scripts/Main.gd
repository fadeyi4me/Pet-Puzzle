extends Control
class_name Main

enum GameState { HOME, PUZZLE, SETTINGS, STATS }

var current_state: GameState = GameState.HOME
var current_scene: Control
var game_data: GameData

@onready var scene_container: Control = $SceneContainer

# Scene resources
var scenes = {
	GameState.HOME: preload("res://scenes/HomeScreen.tscn"),
	GameState.PUZZLE: preload("res://scenes/PuzzleScreen.tscn"),
	GameState.SETTINGS: preload("res://scenes/SettingsScreen.tscn"),
	GameState.STATS: preload("res://scenes/StatsScreen.tscn")
	}

func _ready():
	# Initialize game data
	game_data = GameData.new()
	
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	get_window().size = Vector2i(800, 600)
	# Set up responsive design
	_setup_responsive_design()
	
	# Load home screen
	_load_scene(GameState.HOME)
	
	# Handle back button on mobile
	get_viewport().gui_disable_input = false
	
	# Android-specific optimizations
	if OS.get_name() == "Android":
		Engine.max_fps = 60  # Cap FPS to save battery
		get_window().vsync_mode = DisplayServer.VSYNC_ENABLED

func _setup_responsive_design():
	# Adjust for different screen sizes
	var screen_size = get_viewport().get_visible_rect().size
	var scale_factor = min(screen_size.x / 1080.0, screen_size.y / 1920.0)
	
	# Apply global scaling if needed
	

func _load_scene(state: GameState, data: Dictionary = {}):
	if current_scene:
		current_scene.queue_free()
	
	current_state = state
	current_scene = scenes[state].instantiate()
	scene_container.add_child(current_scene)
	
	# Connect scene-specific signals
	_connect_scene_signals(state, data)

func _connect_scene_signals(state: GameState, data: Dictionary):
	match state:
		GameState.HOME:
			current_scene.start_puzzle.connect(_on_start_puzzle)
			current_scene.open_settings.connect(_on_open_settings)
			current_scene.open_stats.connect(_on_open_stats)
		GameState.PUZZLE:
			current_scene.game_completed.connect(_on_game_completed)
			current_scene.return_home.connect(_on_return_home)
			if data.has("pet_id") and data.has("difficulty"):
				current_scene.setup_puzzle(data.pet_id, data.difficulty)
		GameState.SETTINGS:
			current_scene.return_home.connect(_on_return_home)
		GameState.STATS:
			current_scene.return_home.connect(_on_return_home)

func _on_start_puzzle(pet_id: int, difficulty: int):
	_load_scene(GameState.PUZZLE, {"pet_id": pet_id, "difficulty": difficulty})

func _on_open_settings():
	_load_scene(GameState.SETTINGS)

func _on_open_stats():
	# TODO: Implement stats screen
	_load_scene(GameState.STATS)

func _on_game_completed(stats: Dictionary):
	game_data.record_game(stats)

func _on_return_home():
	_load_scene(GameState.HOME)

func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Handle Android back button
		match current_state:
			GameState.HOME:
				get_tree().quit()
			_:
				_on_return_home()
