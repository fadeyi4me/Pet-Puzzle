extends Control
class_name PuzzleScreen

signal game_completed(stats: Dictionary)
signal return_home()

var pet_id: int
var difficulty: int
var game_time: float = 0.0
var move_count: int = 0
var is_paused: bool = false
var is_game_active: bool = false

@onready var back_button: Button = $"SafeArea/VBox/Header/BackButton"
@onready var moves_label: Label = $"SafeArea/VBox/Header/HeaderCenter/Stats/MovesLabel"
@onready var timer_label: Label = $"SafeArea/VBox/Header/HeaderCenter/Stats/TimerLabel"
@onready var progress_label: Label = $"SafeArea/VBox/Header/HeaderCenter/Progress/ProgressLabel"
@onready var progress_bar: ProgressBar = $"SafeArea/VBox/Header/HeaderCenter/Progress/ProgressBar"
@onready var menu_button: Button = $"SafeArea/VBox/Header/MenuButton"
@onready var puzzle_board: PuzzleBoard = $"SafeArea/VBox/GameArea/PuzzleBoard"
@onready var hint_button: Button = $"SafeArea/VBox/ActionsPanel/HintButton"
@onready var reset_button: Button = $"SafeArea/VBox/ActionsPanel/ResetButton"
@onready var pause_overlay: ColorRect = $"PauseOverlay"
@onready var resume_button: Button = $"PauseOverlay/PausePanel/PauseVBox/PauseButtons/ResumeButton"
@onready var home_from_pause_button: Button = $"PauseOverlay/PausePanel/PauseVBox/PauseButtons/HomeFromPauseButton"

var win_dialog: WinDialog

func _ready():
	_connect_signals()
	_setup_responsive_layout()

func _connect_signals():
	back_button.pressed.connect(_on_back_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	hint_button.pressed.connect(_on_hint_pressed)
	reset_button.pressed.connect(_on_reset_pressed)
	resume_button.pressed.connect(_on_resume_pressed)
	home_from_pause_button.pressed.connect(_on_back_pressed)

func _setup_responsive_layout():
	var screen_size = get_viewport().get_visible_rect().size
	
	# Adjust puzzle board size based on screen
	var board_size = min(screen_size.x - 100, screen_size.y * 0.6)
	puzzle_board.custom_minimum_size = Vector2(board_size, board_size)

func setup_puzzle(pet_id: int, difficulty: int):
	self.pet_id = pet_id
	self.difficulty = difficulty
	self.game_time = 0.0
	self.move_count = 0
	self.is_game_active = true
	self.is_paused = false
	
	# Setup puzzle board
	puzzle_board.setup_puzzle(pet_id, difficulty)
	puzzle_board.tile_moved.connect(_on_tile_moved)
	puzzle_board.puzzle_solved.connect(_on_puzzle_solved)
	
	_update_ui()

func _process(delta):
	if is_game_active and not is_paused:
		game_time += delta
		_update_ui()

func _update_ui():
	moves_label.text = "Moves: %d" % move_count
	timer_label.text = "Time: %s" % _format_time(game_time)
	
	if puzzle_board:
		var progress = puzzle_board.get_completion_percentage()
		progress_bar.value = progress
		progress_label.text = "Progress: %d%%" % int(progress)

func _format_time(time: float) -> String:
	var minutes = int(time) / 60
	var seconds = int(time) % 60
	return "%02d:%02d" % [minutes, seconds]

func _on_tile_moved():
	if is_game_active:
		move_count += 1
		_add_move_feedback()

func _add_move_feedback():
	# Subtle haptic feedback on mobile
	if OS.get_name() == "Android" or OS.get_name() == "iOS":
		Input.vibrate_handheld(50)

func _on_puzzle_solved():
	is_game_active = false
	_show_win_dialog()

func _show_win_dialog():
	if not win_dialog:
		var dialog_scene = preload("res://scenes/WinDialog.tscn")
		win_dialog = dialog_scene.instantiate()
		add_child(win_dialog)
		win_dialog.play_again.connect(_on_play_again)
		win_dialog.go_home.connect(_on_back_pressed)
	
	var game_data = GameData.new()
	var best_time = game_data.get_best_time(pet_id, difficulty)
	var is_new_record = best_time == 0.0 or game_time < best_time
	
	win_dialog.show_results(move_count, game_time, is_new_record)
	
	# Emit completion signal
	var stats = {
		"pet_id": pet_id,
		"difficulty": difficulty,
		"time": game_time,
		"moves": move_count
	}
	game_completed.emit(stats)

func _on_back_pressed():
	return_home.emit()

func _on_menu_pressed():
	_toggle_pause()

func _toggle_pause():
	is_paused = not is_paused
	pause_overlay.visible = is_paused
	
	if is_paused:
		puzzle_board.set_interactive(false)
	else:
		puzzle_board.set_interactive(true)

func _on_resume_pressed():
	_toggle_pause()

func _on_hint_pressed():
	if puzzle_board and is_game_active and not is_paused:
		puzzle_board.show_hint()

func _on_reset_pressed():
	if puzzle_board:
		puzzle_board.reset_puzzle()
		game_time = 0.0
		move_count = 0
		_update_ui()

func _on_play_again():
	setup_puzzle(pet_id, difficulty)
