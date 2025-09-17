extends Control
class_name PuzzleBoard

signal tile_moved()
signal puzzle_solved()

var grid_size: int = 3
var tiles: Array[Tile] = []
var empty_position: Vector2i
var target_positions: Array[Vector2i] = []
var is_interactive: bool = true
var pet_texture: Texture2D

# Android-safe constants
const TILE_SCENE = preload("res://scenes/Tile.tscn")
const MAX_TEXTURE_SIZE = 256  # Reduced for Android compatibility
const ANDROID_SAFE_FORMAT = Image.FORMAT_RGBA8  # Android-compatible format
const TEXTURE_CACHE_SIZE = 25  # Maximum cached textures

# Texture caching system for Android
var texture_cache: Dictionary = {}
var is_loading_textures: bool = false

func _ready():
	_setup_board_background()

func _setup_board_background():
	var bg = get_node("BoardBackground") as NinePatchRect
	if bg:
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.3, 0.3, 0.3, 0.2)
		style.corner_radius_top_left = 16
		style.corner_radius_top_right = 16
		style.corner_radius_bottom_left = 16
		style.corner_radius_bottom_right = 16
		style.border_width_left = 2
		style.border_width_right = 2
		style.border_width_top = 2
		style.border_width_bottom = 2
		style.border_color = Color(0.5, 0.5, 0.5, 0.5)

func setup_puzzle(pet_id: int, difficulty: int):
	if is_loading_textures:
		print("Already loading textures, please wait...")
		return
	
	grid_size = difficulty
	_clear_tiles()
	
	# Load pet texture asynchronously for Android
	await _load_pet_texture_async(pet_id)
	
	if pet_texture:
		await _create_tiles_async()
		_calculate_board_size()
		# Delay shuffle to ensure tiles are ready
		await get_tree().process_frame
		_shuffle_tiles()
	else:
		print("Error: Could not load pet texture")

func _load_pet_texture_async(pet_id: int):
	is_loading_textures = true
	
	# Check cache first
	var cache_key = "pet_" + str(pet_id)
	if texture_cache.has(cache_key):
		pet_texture = texture_cache[cache_key]
		is_loading_textures = false
		return
	
	var image_paths = [
		"res://images/cat.png",
		"res://images/dog.png", 
		"res://images/bunny.png",
		"res://images/hamster.png"
	]
	
	pet_texture = null
	
	if pet_id < image_paths.size():
		var path = image_paths[pet_id]
		
		# Use ResourceLoader.load_threaded_request for Android
		if ResourceLoader.exists(path):
			ResourceLoader.load_threaded_request(path, "Texture2D")
			
			# Wait for resource to load (Android-safe)
			while ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_LOADED:
				await get_tree().process_frame
			
			var loaded_texture = ResourceLoader.load_threaded_get(path)
			if loaded_texture and loaded_texture is Texture2D:
				pet_texture = await _resize_texture_for_android(loaded_texture)
				print("Successfully loaded texture: ", path)
			else:
				print("Failed to load texture: ", path)
	
	# Fallback to procedural texture
	if not pet_texture:
		pet_texture = await _create_pet_texture_async(pet_id)
	
	# Cache the texture
	if pet_texture and texture_cache.size() < TEXTURE_CACHE_SIZE:
		texture_cache[cache_key] = pet_texture
	
	is_loading_textures = false

func _resize_texture_for_android(texture: Texture2D) -> Texture2D:
	# Process image on separate thread for Android
	await get_tree().process_frame
	
	var image = texture.get_image()
	if not image:
		return texture
	
	var original_size = image.get_size()
	if original_size.x <= MAX_TEXTURE_SIZE and original_size.y <= MAX_TEXTURE_SIZE:
		# Convert to Android-safe format
		if image.get_format() != ANDROID_SAFE_FORMAT:
			image.convert(ANDROID_SAFE_FORMAT)
		
		var new_texture = ImageTexture.new()
		new_texture.set_image(image)
		return new_texture
	
	# Calculate new size maintaining aspect ratio
	var scale = float(MAX_TEXTURE_SIZE) / float(max(original_size.x, original_size.y))
	var new_size = Vector2i(
		max(1, int(original_size.x * scale)),
		max(1, int(original_size.y * scale))
	)
	
	# Yield between operations for Android
	await get_tree().process_frame
	
	# Resize with Android-safe parameters
	image.resize(new_size.x, new_size.y, Image.INTERPOLATE_LANCZOS)
	image.convert(ANDROID_SAFE_FORMAT)
	
	var new_texture = ImageTexture.new()
	new_texture.set_image(image)
	return new_texture

func _create_pet_texture_async(pet_id: int) -> Texture2D:
	await get_tree().process_frame
	
	var size = 128  # Smaller size for Android
	var image = Image.create(size, size, false, ANDROID_SAFE_FORMAT)
	
	if not image:
		print("Error: Could not create procedural image")
		return null
	
	var colors = [Color.ORANGE, Color.BROWN, Color.WHITE, Color.GRAY]
	var base_color = colors[pet_id % colors.size()]
	
	# Simple fill - avoid per-pixel operations on Android
	image.fill(base_color)
	
	# Yield for Android thread management
	await get_tree().process_frame
	
	var texture = ImageTexture.new()
	texture.set_image(image)
	return texture

func _clear_tiles():
	for tile in tiles:
		if is_instance_valid(tile):
			tile.queue_free()
	tiles.clear()
	
	# Force garbage collection for Android
	if OS.get_name() == "Android":
		await get_tree().process_frame

func _create_tiles_async():
	var total_tiles = grid_size * grid_size
	
	if grid_size <= 0 or grid_size > 10:
		print("Error: Invalid grid_size: ", grid_size)
		return
	
	if not pet_texture:
		print("Warning: No pet texture available")
		return
	
	# Pre-create tile textures with Android-safe batching
	var tile_textures = await _create_tile_textures_batched()
	
	# Create tiles one by one to avoid memory spikes
	for i in range(total_tiles - 1):
		var tile = TILE_SCENE.instantiate() as Tile
		add_child(tile)
		
		var grid_pos = Vector2i(i % grid_size, i / grid_size)
		
		if i < tile_textures.size() and tile_textures[i]:
			tile.setup_with_texture(i, grid_pos, tile_textures[i])
		else:
			print("Warning: No texture available for tile ", i)
			continue
		
		# Connect signal with Android-safe method
		tile.tile_clicked.connect(_on_tile_clicked)
		tiles.append(tile)
		target_positions.append(grid_pos)
		
		# Yield every few tiles for Android memory management
		if i % 3 == 0:
			await get_tree().process_frame
	
	empty_position = Vector2i(grid_size - 1, grid_size - 1)

func _create_tile_textures_batched() -> Array[Texture2D]:
	var textures: Array[Texture2D] = []
	
	if not pet_texture:
		return textures
	
	var full_image = pet_texture.get_image()
	if not full_image:
		return textures
	
	# Ensure Android-safe format
	if full_image.get_format() != ANDROID_SAFE_FORMAT:
		full_image.convert(ANDROID_SAFE_FORMAT)
	
	var full_size = full_image.get_size()
	var tile_width = max(1, full_size.x / grid_size)
	var tile_height = max(1, full_size.y / grid_size)
	
	var total_tiles = grid_size * grid_size
	var batch_size = 3  # Process tiles in small batches for Android
	
	for batch_start in range(0, total_tiles - 1, batch_size):
		var batch_end = min(batch_start + batch_size, total_tiles - 1)
		
		# Process batch
		for i in range(batch_start, batch_end):
			var grid_pos = Vector2i(i % grid_size, i / grid_size)
			var src_rect = Rect2i(
				grid_pos.x * tile_width,
				grid_pos.y * tile_height,
				tile_width,
				tile_height
			)
			
			# Android-safe bounds checking
			src_rect = src_rect.intersection(Rect2i(Vector2i.ZERO, full_size))
			if src_rect.size.x <= 0 or src_rect.size.y <= 0:
				textures.append(null)
				continue
			
			var tile_image = Image.create(tile_width, tile_height, false, ANDROID_SAFE_FORMAT)
			if tile_image:
				# Android-safe blit operation
				tile_image.fill(Color.TRANSPARENT)
				tile_image.blit_rect(full_image, src_rect, Vector2i.ZERO)
				
				var tile_texture = ImageTexture.new()
				tile_texture.set_image(tile_image)
				textures.append(tile_texture)
			else:
				textures.append(null)
		
		# Yield between batches for Android memory management
		await get_tree().process_frame
	
	return textures

func _calculate_board_size():
	var screen_size = get_viewport().get_visible_rect().size
	var max_size = min(screen_size.x - 100, screen_size.y * 0.6)
	
	custom_minimum_size = Vector2(max_size, max_size)
	size = Vector2(max_size, max_size)
	
	# Use call_deferred for Android UI updates
	call_deferred("_update_tile_positions")

func _update_tile_positions():
	if tiles.is_empty():
		return
		
	var tile_size = size.x / grid_size
	
	for tile in tiles:
		if is_instance_valid(tile):
			var pos = tile.grid_position
			tile.position = Vector2(pos.x * tile_size, pos.y * tile_size)
			tile.size = Vector2(tile_size - 2, tile_size - 2)

func _shuffle_tiles():
	# Reduced shuffle complexity for Android
	var shuffle_moves = min(grid_size * grid_size * 5, 50)
	
	for i in range(shuffle_moves):
		var moveable_tiles = _get_moveable_tiles()
		if not moveable_tiles.is_empty():
			var random_tile = moveable_tiles[randi() % moveable_tiles.size()]
			_move_tile(random_tile, false)
		
		# Yield occasionally during shuffle for Android
		if i % 10 == 0:
			await get_tree().process_frame

func _get_moveable_tiles() -> Array[Tile]:
	var moveable: Array[Tile] = []
	
	for tile in tiles:
		if is_instance_valid(tile) and _can_move_tile(tile):
			moveable.append(tile)
	
	return moveable

func _can_move_tile(tile: Tile) -> bool:
	if not is_instance_valid(tile):
		return false
	var diff = tile.grid_position - empty_position
	return abs(diff.x) + abs(diff.y) == 1

func _move_tile(tile: Tile, animate: bool = true):
	if not is_instance_valid(tile):
		return
	
	var old_empty = empty_position
	empty_position = tile.grid_position
	tile.grid_position = old_empty
	
	if animate:
		_animate_tile_movement(tile)
	else:
		_update_tile_positions()

func _animate_tile_movement(tile: Tile):
	if not is_instance_valid(tile):
		return
	
	var tile_size = size.x / grid_size
	var target_pos = Vector2(tile.grid_position.x * tile_size, tile.grid_position.y * tile_size)
	
	# Simplified animation for Android performance
	var tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_QUART)
	tween.tween_property(tile, "position", target_pos, 0.12)  # Faster animation

func _on_tile_clicked(tile: Tile):
	if not is_interactive or not is_instance_valid(tile) or not _can_move_tile(tile):
		return
	
	_move_tile(tile, true)
	tile_moved.emit()
	
	# Check win condition
	call_deferred("_check_puzzle_solved")

func _check_puzzle_solved():
	if _is_puzzle_solved():
		puzzle_solved.emit()

func _is_puzzle_solved() -> bool:
	for i in range(tiles.size()):
		if not is_instance_valid(tiles[i]):
			continue
		if tiles[i].grid_position != target_positions[i]:
			return false
	return true

func get_completion_percentage() -> float:
	if tiles.is_empty():
		return 0.0
	
	var correct = 0
	for i in range(tiles.size()):
		if is_instance_valid(tiles[i]) and tiles[i].grid_position == target_positions[i]:
			correct += 1
	
	return (float(correct) / float(tiles.size())) * 100.0

func show_hint():
	var hint_tile = _find_best_hint_tile()
	if hint_tile:
		hint_tile.show_hint_animation()

func _find_best_hint_tile() -> Tile:
	var moveable = _get_moveable_tiles()
	
	for tile in moveable:
		if is_instance_valid(tile) and tile.grid_position != target_positions[tile.tile_id]:
			return tile
	
	if not moveable.is_empty():
		return moveable[0]
	
	return null

func reset_puzzle():
	for i in range(tiles.size()):
		if is_instance_valid(tiles[i]):
			tiles[i].grid_position = target_positions[i]
	
	empty_position = Vector2i(grid_size - 1, grid_size - 1)
	_update_tile_positions()
	call_deferred("_shuffle_tiles")

func set_interactive(interactive: bool):
	is_interactive = interactive
	
	for tile in tiles:
		if is_instance_valid(tile):
			tile.set_interactive(interactive)

# Cleanup method for Android memory management
func _exit_tree():
	texture_cache.clear()
	for tile in tiles:
		if is_instance_valid(tile):
			tile.queue_free()
	tiles.clear()
