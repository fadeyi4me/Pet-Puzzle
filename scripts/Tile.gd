extends Control
class_name Tile

signal tile_clicked(tile: Tile)

var tile_id: int
var grid_position: Vector2i
var target_position: Vector2i
var is_interactive: bool = true

# Android-safe click prevention
var last_click_time: float = 0.0
const CLICK_COOLDOWN: float = 0.15

@onready var background: NinePatchRect = $Background
@onready var tile_image: TextureRect = $TileImage
@onready var button: Button = $Button

func _ready():
	button.pressed.connect(_on_button_pressed)
	_setup_tile_style()
	
	# Android-specific optimizations
	if OS.get_name() == "Android":
		button.flat = true
		# Reduce button sensitivity for touch screens
		button.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE

func _setup_tile_style():
	if background:
		var style = StyleBoxFlat.new()
		style.bg_color = Color.WHITE
		style.corner_radius_top_left = 8
		style.corner_radius_top_right = 8
		style.corner_radius_bottom_left = 8
		style.corner_radius_bottom_right = 8
		style.border_width_left = 1
		style.border_width_right = 1
		style.border_width_top = 1
		style.border_width_bottom = 1
		style.border_color = Color(0.7, 0.7, 0.7)

# Android-optimized texture setup method
func setup_with_texture(id: int, pos: Vector2i, texture: Texture2D):
	tile_id = id
	grid_position = pos
	target_position = pos
	
	if texture and is_instance_valid(texture):
		tile_image.texture = texture
		# Android optimization: ensure texture is properly loaded
		await get_tree().process_frame
	else:
		print("Warning: Invalid texture for tile ", id)
		_create_simple_fallback()

# Simplified legacy method - avoid complex texture operations on Android
func setup(id: int, pos: Vector2i, full_texture: Texture2D, grid_size: int):
	tile_id = id
	grid_position = pos
	target_position = pos
	
	# Skip complex texture slicing on Android - use solid color instead
	if OS.get_name() == "Android":
		_create_android_fallback(id)
		return
	
	# Desktop fallback to original method
	if full_texture and grid_size > 0 and pos.x >= 0 and pos.y >= 0:
		_create_tile_texture_safe(full_texture, grid_size)
	else:
		_create_simple_fallback()

func _create_tile_texture_safe(full_texture: Texture2D, grid_size: int):
	# Simplified for better Android compatibility
	if not full_texture:
		_create_simple_fallback()
		return
	
	var full_image = full_texture.get_image()
	if not full_image:
		_create_simple_fallback()
		return
	
	var full_size = full_image.get_size()
	if full_size.x <= 0 or full_size.y <= 0:
		_create_simple_fallback()
		return
	
	var tile_width = max(1, full_size.x / grid_size)
	var tile_height = max(1, full_size.y / grid_size)
	
	var src_rect = Rect2i(
		grid_position.x * tile_width,
		grid_position.y * tile_height,
		tile_width,
		tile_height
	)
	
	# Bounds checking with safe fallback
	if (src_rect.position.x < 0 or src_rect.position.y < 0 or 
		src_rect.end.x > full_size.x or src_rect.end.y > full_size.y):
		_create_simple_fallback()
		return
	
	# Android-safe image creation
	var tile_image_data = Image.create(tile_width, tile_height, false, Image.FORMAT_RGBA8)
	if not tile_image_data:
		_create_simple_fallback()
		return
	
	# Safe blit with error handling
	tile_image_data.blit_rect(full_image, src_rect, Vector2i.ZERO)
	
	var tile_texture = ImageTexture.new()
	if tile_texture:
		tile_texture.set_image(tile_image_data)
		tile_image.texture = tile_texture
	else:
		_create_simple_fallback()

func _on_button_pressed():
	var current_time = Time.get_time_dict_from_system()
	var time_float = current_time.get("hour", 0) * 3600 + current_time.get("minute", 0) * 60 + current_time.get("second", 0)
	
	if not is_interactive or (time_float - last_click_time) < CLICK_COOLDOWN:
		return
	
	last_click_time = time_float
	
	# Disable button briefly to prevent double-clicks on Android
	button.disabled = true
	tile_clicked.emit(self)
	
	# Re-enable after cooldown
	get_tree().create_timer(CLICK_COOLDOWN).timeout.connect(func(): 
		if is_instance_valid(self) and is_instance_valid(button):
			button.disabled = false
	)

func show_hint_animation():
	if not is_instance_valid(self):
		return
	
	# Simplified animation for Android performance
	var tween = create_tween()
	tween.set_loops(1)  # Single loop for Android
	tween.tween_property(self, "modulate", Color.YELLOW, 0.15)
	tween.tween_property(self, "modulate", Color.WHITE, 0.15)

func set_interactive(interactive: bool):
	is_interactive = interactive
	if button and is_instance_valid(button):
		button.disabled = not interactive

# Android-optimized fallback texture
func _create_android_fallback(tile_id: int):
	var colors = [
		Color.LIGHT_BLUE, Color.LIGHT_GREEN, Color.LIGHT_CORAL, Color.LIGHT_PINK,
		Color.LIGHT_YELLOW, Color.LIGHT_GRAY, Color.LIGHT_CYAN, Color.LIGHT_SALMON
	]
	
	var color = colors[tile_id % colors.size()]
	
	# Use ColorRect instead of texture for Android
	var color_rect = ColorRect.new()
	color_rect.color = color
	color_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	# Add number label for identification
	var label = Label.new()
	label.text = str(tile_id + 1)
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	
	# Replace texture with colored background
	tile_image.visible = false
	add_child(color_rect)
	add_child(label)

# Simplified fallback for any platform
func _create_simple_fallback():
	if OS.get_name() == "Android":
		_create_android_fallback(tile_id)
		return
	
	# Desktop simple fallback
	var size = 64
	var image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	if not image:
		return
	
	var gray_color = Color.GRAY
	if tile_id >= 0:
		var colors = [Color.ORANGE, Color.BLUE, Color.GREEN, Color.RED, Color.PURPLE, Color.YELLOW]
		gray_color = colors[tile_id % colors.size()]
	
	image.fill(gray_color)
	
	var texture = ImageTexture.new()
	if texture:
		texture.set_image(image)
		tile_image.texture = texture

# Android memory cleanup
func _exit_tree():
	if tile_image and tile_image.texture:
		tile_image.texture = null
