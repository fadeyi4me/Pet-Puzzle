extends Control
class_name SettingsScreen

signal return_home()

var game_data: GameData

@onready var back_button: Button = $"SafeArea/VBox/Header/BackButton"
@onready var settings_list: VBoxContainer = $"SafeArea/VBox/ScrollContainer/SettingsList"

func _ready():
	game_data = GameData.new()
	back_button.pressed.connect(_on_back_pressed)
	_create_settings_ui()

func _create_settings_ui():
	# Sound setting
	_create_toggle_setting("Sound Effects", game_data.settings.sound_enabled, _on_sound_toggled)
	
	# Vibration setting
	_create_toggle_setting("Vibration", game_data.settings.vibration_enabled, _on_vibration_toggled)
	
	# Theme setting
	_create_theme_setting()

func _create_toggle_setting(title: String, initial_value: bool, callback: Callable):
	var container = HBoxContainer.new()
	container.custom_minimum_size.y = 80
	
	var label = Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size", 20)
	
	var toggle = CheckBox.new()
	toggle.button_pressed = initial_value
	toggle.toggled.connect(callback)
	toggle.custom_minimum_size = Vector2(60, 60)
	
	container.add_child(label)
	container.add_child(toggle)
	settings_list.add_child(container)
	
	# Add separator
	var separator = HSeparator.new()
	settings_list.add_child(separator)

func _create_theme_setting():
	var container = VBoxContainer.new()
	
	var label = Label.new()
	label.text = "Theme"
	label.add_theme_font_size_override("font_size", 20)
	container.add_child(label)
	
	var theme_buttons = HBoxContainer.new()
	
	var light_btn = Button.new()
	light_btn.text = "Light"
	light_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	light_btn.pressed.connect(_on_theme_selected.bind("light"))
	
	var dark_btn = Button.new()
	dark_btn.text = "Dark"
	dark_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dark_btn.pressed.connect(_on_theme_selected.bind("dark"))
	
	theme_buttons.add_child(light_btn)
	theme_buttons.add_child(dark_btn)
	container.add_child(theme_buttons)
	
	settings_list.add_child(container)

func _on_sound_toggled(enabled: bool):
	game_data.settings.sound_enabled = enabled
	game_data.save_data()

func _on_vibration_toggled(enabled: bool):
	game_data.settings.vibration_enabled = enabled
	game_data.save_data()

func _on_theme_selected(theme: String):
	game_data.settings.theme = theme
	game_data.save_data()
	# TODO: Apply theme changes

func _on_back_pressed():
	return_home.emit()
