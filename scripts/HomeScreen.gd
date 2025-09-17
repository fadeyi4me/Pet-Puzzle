extends Control
class_name HomeScreen

signal start_puzzle(pet_id: int, difficulty: int)
signal open_settings()
signal open_stats()

var selected_pet: int = 0
var selected_difficulty: int = 3
var pet_buttons: Array[Button] = []
var difficulty_buttons: Array[Button] = []

# Pet data
var pets = [
	{"name": " ", "color": Color.ORANGE},
	{"name": " ", "color": Color.BROWN},
	{"name": " ", "color": Color.WHITE},
	{"name": " ", "color": Color.GRAY}
]

var difficulties = [
	{"name": "Easy", "size": 3, "color": Color.GREEN},
	{"name": "Medium", "size": 4, "color": Color.ORANGE},
	{"name": "Hard", "size": 5, "color": Color.RED}
]

@onready var pet_grid: GridContainer = $"SafeArea/VBox/GameSetup/PetSelection/PetGrid"
@onready var difficulty_container: HBoxContainer = $"SafeArea/VBox/GameSetup/DifficultySection/DifficultyButtons"
@onready var start_button: Button = $"SafeArea/VBox/Actions/StartButton"
@onready var settings_button: Button = $"SafeArea/VBox/Actions/BottomButtons/SettingsButton"
@onready var stats_button: Button = $"SafeArea/VBox/Actions/BottomButtons/StatsButton"

func _ready():
	_create_pet_buttons()
	_create_difficulty_buttons()
	_connect_signals()
	_update_start_button()
	
	var actions_container = $"SafeArea/VBox/Actions"
	actions_container.size_flags_vertical = Control.SIZE_SHRINK_END

func _create_pet_buttons():
	var image_paths = [
		"res://images/cat.png",
		"res://images/dog.png", 
		"res://images/bunny.png",
		"res://images/hamster.png"
	]
	
	for i in range(pets.size()):
		var button = Button.new()
		button.custom_minimum_size = Vector2(160, 120)
		button.text = pets[i].name
		button.flat = false
		
		# Try to load and set image as button icon
		if i < image_paths.size() and ResourceLoader.exists(image_paths[i]):
			var texture = load(image_paths[i])
			button.icon = texture
			button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
			# Make button show image above text
			button.expand_icon = true
		else:
			# Fallback to colored background
			var style = StyleBoxFlat.new()
			style.bg_color = pets[i].color
			style.corner_radius_top_left = 12
			style.corner_radius_top_right = 12
			style.corner_radius_bottom_left = 12
			style.corner_radius_bottom_right = 12
			button.add_theme_stylebox_override("normal", style)
		
		button.pressed.connect(_on_pet_selected.bind(i))
		pet_grid.add_child(button)
		pet_buttons.append(button)

func _create_difficulty_buttons():
	for i in range(difficulties.size()):
		var button = Button.new()
		button.custom_minimum_size = Vector2(100, 80)
		button.text = difficulties[i].name + "\n%dx%d" % [difficulties[i].size, difficulties[i].size]
		button.pressed.connect(_on_difficulty_selected.bind(i))
		
		difficulty_container.add_child(button)
		difficulty_buttons.append(button)

func _connect_signals():
	start_button.pressed.connect(_on_start_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	stats_button.pressed.connect(_on_stats_pressed)

func _on_pet_selected(pet_id: int):
	selected_pet = pet_id
	_update_pet_selection()

func _on_difficulty_selected(difficulty_id: int):
	selected_difficulty = difficulties[difficulty_id].size
	_update_difficulty_selection()

func _update_pet_selection():
	for i in range(pet_buttons.size()):
		if i == selected_pet:
			pet_buttons[i].modulate = Color.WHITE
			# Add selection indicator
			var style = pet_buttons[i].get_theme_stylebox("normal").duplicate()
			style.border_width_left = 4
			style.border_width_right = 4
			style.border_width_top = 4
			style.border_width_bottom = 4
			style.border_color = Color.BLUE
			pet_buttons[i].add_theme_stylebox_override("normal", style)
		else:
			pet_buttons[i].modulate = Color(0.8, 0.8, 0.8)
			pet_buttons[i].remove_theme_stylebox_override("normal")

func _update_difficulty_selection():
	for i in range(difficulty_buttons.size()):
		if difficulties[i].size == selected_difficulty:
			difficulty_buttons[i].modulate = Color.WHITE
			var style = StyleBoxFlat.new()
			style.bg_color = difficulties[i].color
			style.corner_radius_top_left = 8
			style.corner_radius_top_right = 8
			style.corner_radius_bottom_left = 8
			style.corner_radius_bottom_right = 8
			style.border_width_left = 3
			style.border_width_right = 3
			style.border_width_top = 3
			style.border_width_bottom = 3
			style.border_color = Color.WHITE
			difficulty_buttons[i].add_theme_stylebox_override("normal", style)
		else:
			difficulty_buttons[i].modulate = Color(0.7, 0.7, 0.7)
			difficulty_buttons[i].remove_theme_stylebox_override("normal")

func _update_start_button():
	start_button.disabled = false
	start_button.text = "Start %s Puzzle" % pets[selected_pet].name

func _on_start_pressed():
	start_puzzle.emit(selected_pet, selected_difficulty)

func _on_settings_pressed():
	open_settings.emit()

func _on_stats_pressed():
	open_stats.emit()
