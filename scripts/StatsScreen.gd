extends Control
class_name StatsScreen

signal return_home()

var game_data: GameData

@onready var back_button: Button = $"SafeArea/VBox/Header/BackButton"
@onready var games_played_value: Label = $"SafeArea/VBox/ScrollContainer/StatsContent/OverallStats/OverallPanel/OverallGrid/GamesPlayedValue"
@onready var total_time_value: Label = $"SafeArea/VBox/ScrollContainer/StatsContent/OverallStats/OverallPanel/OverallGrid/TotalTimeValue"
@onready var total_moves_value: Label = $"SafeArea/VBox/ScrollContainer/StatsContent/OverallStats/OverallPanel/OverallGrid/TotalMovesValue"
@onready var best_times_container: VBoxContainer = $"SafeArea/VBox/ScrollContainer/StatsContent/BestTimes/BestTimesContainer"
@onready var clear_stats_button: Button = $"SafeArea/VBox/Actions/ClearStatsButton"
@onready var share_button: Button = $"SafeArea/VBox/Actions/ShareButton"

# Pet data matching HomeScreen
var pets = [
	{"name": " ", "color": Color.ORANGE},
	{"name": " ", "color": Color.BROWN},
	{"name": " ", "color": Color.WHITE},
	{"name": " ", "color": Color.GRAY}
]

var difficulties = ["Easy (3x3)", "Medium (4x4)", "Hard (5x5)"]

func _ready():
	_load_pet_data()
	game_data = GameData.new()
	_connect_signals()
	_load_stats()
	back_button.pressed.connect(_on_back_pressed)

func _load_pet_data():
	# Load the same pet images from your main game
	var pet_paths = [
		"res://images/cat.png",
		"res://images/dog.png", 
		"res://images/bunny.png",
		"res://images/hamster.png"
	]
	
	var pet_names = [
		"Cat",
		"Dog", 
		"Bunny",
		"Hamster"
	]
	
	pets = []
	for i in range(pet_paths.size()):
		var pet_data = {
			"name": pet_names[i], 
			"color": Color.ORANGE
		}
		if ResourceLoader.exists(pet_paths[i]):
			pet_data["image"] = load(pet_paths[i])
			print("Loaded image for pet ", i, ": ", pet_paths[i])
		else:
			print("Image not found: ", pet_paths[i])
		pets.append(pet_data)

func _connect_signals():
	clear_stats_button.pressed.connect(_on_clear_stats_pressed)
	share_button.pressed.connect(_on_share_pressed)

func _load_stats():
	# Load overall stats
	games_played_value.text = str(game_data.stats.games_played)
	total_time_value.text = _format_time(game_data.stats.total_time)
	total_moves_value.text = str(game_data.stats.total_moves)
	
	# Load best times
	_create_best_times_display()

func _format_time(time: float) -> String:
	var hours = int(time) / 3600
	var minutes = (int(time) % 3600) / 60
	var seconds = int(time) % 60
	
	if hours > 0:
		return "%02d:%02d:%02d" % [hours, minutes, seconds]
	else:
		return "%02d:%02d" % [minutes, seconds]

func _create_best_times_display():
	# Clear existing best times
	for child in best_times_container.get_children():
		child.queue_free()
	
	var has_records = false
	
	# Create best time entries for each pet and difficulty
	for pet_id in range(pets.size()):
		for difficulty in [3, 4, 5]:  # Easy, Medium, Hard
			var key = str(pet_id) + "_" + str(difficulty)
			if game_data.stats.best_times.has(key):
				has_records = true
				_create_best_time_entry(pet_id, difficulty, game_data.stats.best_times[key])
	
	if not has_records:
		var no_records = Label.new()
		no_records.text = "No records yet! Play some puzzles to see your best times here."
		no_records.add_theme_font_size_override("font_size", 16)
		no_records.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		no_records.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		best_times_container.add_child(no_records)

func _create_best_time_entry(pet_id: int, difficulty: int, best_time: float):
	var container = HBoxContainer.new()
	container.custom_minimum_size.y = 60
	
	
	# Pet info panel (make it smaller since we have thumbnail)
	var info_panel = Panel.new()
	info_panel.custom_minimum_size = Vector2(150, 50)
	
	# Create horizontal layout for image + text
	var hbox = HBoxContainer.new()
	info_panel.add_child(hbox)
	hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hbox.add_theme_constant_override("separation", 8)

# Add small pet image (like home screen)
	if pets[pet_id].has("image") and pets[pet_id]["image"] != null:
		var pet_image = TextureRect.new()
		pet_image.texture = pets[pet_id]["image"]
		pet_image.custom_minimum_size = Vector2(40, 40)
		pet_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pet_image.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		hbox.add_child(pet_image)
	# Text container
	var text_box = VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(text_box)
	
	
	var pet_label = Label.new()
	pet_label.text = pets[pet_id].name
	pet_label.add_theme_font_size_override("font_size", 16)
	pet_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	var difficulty_label = Label.new()
	difficulty_label.text = difficulties[difficulty - 3]  # Convert 3,4,5 to 0,1,2 index
	difficulty_label.add_theme_font_size_override("font_size", 14)
	difficulty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	difficulty_label.modulate = Color(0.8, 0.8, 0.8)
	
	text_box.add_child(pet_label)
	text_box.add_child(difficulty_label)
	
	# Style the panel
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	info_panel.add_theme_stylebox_override("panel", style)
	
	# Time display
	var time_label = Label.new()
	time_label.text = _format_time(best_time)
	time_label.add_theme_font_size_override("font_size", 20)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	# Add trophy icon for really good times
	if best_time < 60.0:  # Less than 1 minute
		time_label.text = "🏆 " + time_label.text
	elif best_time < 180.0:  # Less than 3 minutes
		time_label.text = "🥇 " + time_label.text
	
	container.add_child(info_panel)
	container.add_child(time_label)
	best_times_container.add_child(container)
	
	# Add separator
	var separator = HSeparator.new()
	separator.custom_minimum_size.y = 10
	best_times_container.add_child(separator)

func _on_back_pressed():
	print("Back button pressed")
	return_home.emit()

func _on_clear_stats_pressed():
	# Show confirmation dialog
	var dialog = AcceptDialog.new()
	dialog.dialog_text = "Are you sure you want to clear all statistics? This cannot be undone."
	dialog.title = "Clear Statistics"
	
	# Create custom dialog with Yes/No buttons
	var confirm_dialog = ConfirmationDialog.new()
	confirm_dialog.dialog_text = "Are you sure you want to clear all statistics? This cannot be undone."
	confirm_dialog.title = "Clear Statistics"
	confirm_dialog.confirmed.connect(_clear_all_stats)
	
	add_child(confirm_dialog)
	confirm_dialog.popup_centered()

func _clear_all_stats():
	# Reset all stats
	game_data.stats = {
		"games_played": 0,
		"total_time": 0.0,
		"best_times": {},
		"total_moves": 0
	}
	game_data.save_data()
	_load_stats()

func _on_share_pressed():
	# Create shareable stats text
	var share_text = "🎮 My Pet Puzzle Stats 🎮\n\n"
	share_text += "Games Played: %d\n" % game_data.stats.games_played
	share_text += "Total Time: %s\n" % _format_time(game_data.stats.total_time)
	share_text += "Total Moves: %d\n\n" % game_data.stats.total_moves
	
	if not game_data.stats.best_times.is_empty():
		share_text += "Best Times:\n"
		for pet_id in range(pets.size()):
			for difficulty in [3, 4, 5]:
				var key = str(pet_id) + "_" + str(difficulty)
				if game_data.stats.best_times.has(key):
					share_text += "%s (%s): %s\n" % [pets[pet_id].name, difficulties[difficulty - 3], _format_time(game_data.stats.best_times[key])]
	
	# Copy to clipboard
	DisplayServer.clipboard_set(share_text)
	
	# Show notification
	var notification = Label.new()
	notification.text = "Stats copied to clipboard!"
	notification.add_theme_font_size_override("font_size", 16)
	notification.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notification.modulate = Color.GREEN
	add_child(notification)
	notification.position = Vector2(get_viewport().get_visible_rect().size.x / 2 - 100, 100)
	
	# Fade out notification
	var tween = create_tween()
	tween.tween_property(notification, "modulate:a", 0.0, 2.0)
	tween.tween_callback(notification.queue_free)

func _create_pet_thumbnail(pet_id: int, size: Vector2 = Vector2(50, 50)) -> Control:
	var thumbnail_container = Control.new()
	thumbnail_container.custom_minimum_size = size
	
	if pets[pet_id].has("image") and pets[pet_id]["image"] != null:
		# Use actual pet image
		var texture_rect = TextureRect.new()
		texture_rect.texture = pets[pet_id]["image"]
		texture_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		
		# Make it circular with clip
		var panel = Panel.new()
		var style = StyleBoxFlat.new()
		style.bg_color = Color.TRANSPARENT
		style.corner_radius_top_left = size.x / 2
		style.corner_radius_top_right = size.x / 2
		style.corner_radius_bottom_left = size.x / 2
		style.corner_radius_bottom_right = size.x / 2
		panel.add_theme_stylebox_override("panel", style)
		panel.clip_contents = true
		panel.size = size
		
		panel.add_child(texture_rect)
		thumbnail_container.add_child(panel)
	else:
		# Fallback to colored circle
		var panel = Panel.new()
		var style = StyleBoxFlat.new()
		style.bg_color = pets[pet_id]["color"]
		style.corner_radius_top_left = size.x / 2
		style.corner_radius_top_right = size.x / 2
		style.corner_radius_bottom_left = size.x / 2
		style.corner_radius_bottom_right = size.x / 2
		panel.add_theme_stylebox_override("panel", style)
		panel.size = size
		thumbnail_container.add_child(panel)
	
	return thumbnail_container
