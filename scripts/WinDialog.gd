extends Control
class_name WinDialog

signal play_again()
signal go_home()

@onready var moves_result: Label = $"Panel/DialogBox/Content/VBox/Stats/MovesResult"
@onready var time_result: Label = $"Panel/DialogBox/Content/VBox/Stats/TimeResult"
@onready var new_record: Label = $"Panel/DialogBox/Content/VBox/Stats/NewRecord"
@onready var play_again_button: Button = $"Panel/DialogBox/Content/VBox/Actions/PlayAgainButton"
@onready var home_button: Button = $"Panel/DialogBox/Content/VBox/Actions/HomeButton"
@onready var overlay: ColorRect = $Overlay

func _ready():
	visible = false
	play_again_button.pressed.connect(_on_play_again_pressed)
	home_button.pressed.connect(_on_home_pressed)
	
	# Setup dialog background
	_setup_dialog_style()

func _setup_dialog_style():
	var bg = get_node("Panel/DialogBox/Background") as NinePatchRect
	if bg:
		var style = StyleBoxFlat.new()
		style.bg_color = Color.WHITE
		style.corner_radius_top_left = 20
		style.corner_radius_top_right = 20
		style.corner_radius_bottom_left = 20
		style.corner_radius_bottom_right = 20
		style.border_width_left = 2
		style.border_width_right = 2
		style.border_width_top = 2
		style.border_width_bottom = 2
		style.border_color = Color(0.8, 0.8, 0.8)

func show_results(moves: int, time: float, is_new_record: bool):
	moves_result.text = "Moves: %d" % moves
	time_result.text = "Time: %s" % _format_time(time)
	
	new_record.visible = is_new_record
	
	visible = true
	_animate_in()

func _format_time(time: float) -> String:
	var minutes = int(time) / 60
	var seconds = int(time) % 60
	return "%02d:%02d" % [minutes, seconds]

func _animate_in():
	var dialog_box = get_node("Panel/DialogBox")
	dialog_box.scale = Vector2.ZERO
	
	var tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(dialog_box, "scale", Vector2.ONE, 0.3)

func _on_play_again_pressed():
	_animate_out()
	await get_tree().create_timer(0.2).timeout
	visible = false
	play_again.emit()

func _on_home_pressed():
	_animate_out()
	await get_tree().create_timer(0.2).timeout
	visible = false
	go_home.emit()

func _animate_out():
	var dialog_box = get_node("Panel/DialogBox")
	var tween = create_tween()
	tween.set_ease(Tween.EASE_IN)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(dialog_box, "scale", Vector2.ZERO, 0.2)
