extends Control

const BOARD_COLUMNS := 10
const BOARD_ROWS := 20
const PREVIEW_COUNT := 5
const LOCK_DELAY := 0.45
const HORIZONTAL_REPEAT_DELAY := 0.16
const HORIZONTAL_REPEAT_INTERVAL := 0.055
const SOFT_DROP_INTERVAL := 0.045
const SOFT_DROP_POINTS := 1
const HARD_DROP_POINTS := 2

const BACKGROUND_COLOR := Color(0.055, 0.062, 0.075)
const BOARD_COLOR := Color(0.12, 0.14, 0.17)
const GRID_COLOR := Color(0.25, 0.28, 0.33)
const GHOST_COLOR := Color(0.80, 0.88, 0.95, 0.18)
const TEXT_COLOR := Color(0.90, 0.92, 0.95)
const MUTED_TEXT_COLOR := Color(0.58, 0.63, 0.70)
const PANEL_COLOR := Color(0.085, 0.095, 0.115)
const WARNING_COLOR := Color(1.00, 0.42, 0.42)
const ASSET_ROOT := "res://assets/vendor/Tetris_Asset_Pack"
const BITBYBIT_FONT_PATH := "res://assets/fonts/bitbybit/bitByBit.ttf"

const PIECE_TYPES: Array[String] = ["I", "J", "L", "O", "S", "T", "Z"]
const PIECE_COLORS := {
	"I": Color(0.25, 0.86, 0.95),
	"J": Color(0.25, 0.45, 0.95),
	"L": Color(0.95, 0.56, 0.22),
	"O": Color(0.95, 0.84, 0.26),
	"S": Color(0.35, 0.82, 0.36),
	"T": Color(0.70, 0.40, 0.95),
	"Z": Color(0.94, 0.30, 0.32),
}
const BLOCK_TEXTURE_PATHS := {
	"I": ASSET_ROOT + "/blocks/purple_block/purple_block.png",
	"J": ASSET_ROOT + "/blocks/pink_block/pink_block.png",
	"L": ASSET_ROOT + "/blocks/green_block/green_block.png",
	"O": ASSET_ROOT + "/blocks/red_block/red_block.png",
	"S": ASSET_ROOT + "/blocks/yellow_block/yellow_block.png",
	"T": ASSET_ROOT + "/blocks/blue_block/blue_block.png",
	"Z": ASSET_ROOT + "/blocks/cyan_block/cyan_block.png",
}
const SOUND_PATHS := {
	"click": ASSET_ROOT + "/sound/click.mp3",
	"drop": ASSET_ROOT + "/sound/drop.mp3",
	"game_over": ASSET_ROOT + "/sound/game_over.mp3",
	"hold": ASSET_ROOT + "/sound/hold.mp3",
	"no_hold": ASSET_ROOT + "/sound/no_hold.mp3",
	"rotation": ASSET_ROOT + "/sound/rotation.mp3",
	"line_clear": ASSET_ROOT + "/sound/line_clear.mp3",
	"tetris_clear": ASSET_ROOT + "/sound/tetris_clear.mp3",
}
const BACKGROUND_TEXTURE_PATH := ASSET_ROOT + "/background/background.png"
const BACKGROUND_CIRCLES_TEXTURE_PATH := ASSET_ROOT + "/background/circles.png"
const GRID_TEXTURE_PATH := ASSET_ROOT + "/UI/grid/grid.png"
const BOARD_BORDER_TEXTURE_PATH := ASSET_ROOT + "/UI/border/border.png"
const HOLD_PANEL_TEXTURE_PATH := ASSET_ROOT + "/UI/hold/hold.png"
const NEXT_PANEL_TEXTURE_PATH := ASSET_ROOT + "/UI/next/next.png"
const PAUSE_TEXTURE_PATH := ASSET_ROOT + "/UI/controls/pause.png"
const MUSIC_PATH := ASSET_ROOT + "/music/Type A.mp3"
const BASE_PIECE_CELLS := {
	"I": [Vector2i(-2, 0), Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0)],
	"J": [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 1)],
	"L": [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)],
	"O": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)],
	"S": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1)],
	"T": [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)],
	"Z": [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)],
}
const LINE_CLEAR_SCORES := {
	1: 100,
	2: 300,
	3: 500,
	4: 800,
}

var board: Array[Array] = []
var next_queue: Array[String] = []
var current_piece := ""
var current_position := Vector2i.ZERO
var current_rotation := 0
var hold_piece := ""
var can_hold := true
var score := 0
var level := 1
var lines_cleared := 0
var fall_timer := 0.0
var lock_timer := 0.0
var horizontal_direction := 0
var horizontal_hold_timer := 0.0
var horizontal_repeat_timer := 0.0
var soft_drop_timer := 0.0
var is_game_over := false
var is_paused := false
var ui_font: Font
var block_textures: Dictionary = {}
var background_texture: Texture2D
var background_circles_texture: Texture2D
var grid_texture: Texture2D
var board_border_texture: Texture2D
var hold_panel_texture: Texture2D
var next_panel_texture: Texture2D
var pause_texture: Texture2D
var audio_players: Dictionary = {}
var music_player: AudioStreamPlayer


func _ready() -> void:
	_load_assets()
	if not _is_headless_run():
		_setup_audio()
	_start_new_game()


func _process(delta: float) -> void:
	if is_game_over or is_paused:
		return

	_handle_held_movement(delta)

	fall_timer += delta
	if _can_move(Vector2i(0, 1)):
		lock_timer = 0.0
		if fall_timer >= _fall_interval():
			_move_piece(Vector2i(0, 1))
			fall_timer = 0.0
	else:
		lock_timer += delta
		if lock_timer >= LOCK_DELAY:
			_lock_piece()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _exit_tree() -> void:
	if music_player != null:
		music_player.stop()
		music_player.stream = null
	for player in audio_players.values():
		var audio_player := player as AudioStreamPlayer
		if audio_player != null:
			audio_player.stop()
			audio_player.stream = null
	audio_players.clear()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		_start_new_game()
		return

	if event.is_action_pressed("pause") and not is_game_over:
		is_paused = not is_paused
		queue_redraw()
		return

	if is_game_over or is_paused:
		return

	if event.is_action_pressed("move_left"):
		_move_piece(Vector2i(-1, 0))
	elif event.is_action_pressed("move_right"):
		_move_piece(Vector2i(1, 0))
	elif event.is_action_pressed("soft_drop"):
		if _move_piece(Vector2i(0, 1)):
			score += SOFT_DROP_POINTS
	elif event.is_action_pressed("hard_drop"):
		_hard_drop()
	elif event.is_action_pressed("rotate_cw"):
		_rotate_piece(1)
	elif event.is_action_pressed("rotate_ccw"):
		_rotate_piece(-1)
	elif event.is_action_pressed("hold"):
		_hold_current_piece()


func _start_new_game() -> void:
	board = []
	for row in range(BOARD_ROWS):
		var board_row: Array[String] = []
		for column in range(BOARD_COLUMNS):
			board_row.append("")
		board.append(board_row)

	next_queue = []
	current_piece = ""
	current_position = Vector2i.ZERO
	current_rotation = 0
	hold_piece = ""
	can_hold = true
	score = 0
	level = 1
	lines_cleared = 0
	fall_timer = 0.0
	lock_timer = 0.0
	horizontal_direction = 0
	horizontal_hold_timer = 0.0
	horizontal_repeat_timer = 0.0
	soft_drop_timer = 0.0
	is_game_over = false
	is_paused = false

	_fill_next_queue()
	_spawn_next_piece()
	queue_redraw()


func _fill_next_queue() -> void:
	while next_queue.size() < PREVIEW_COUNT + 1:
		var bag: Array[String] = PIECE_TYPES.duplicate()
		bag.shuffle()
		next_queue.append_array(bag)


func _spawn_next_piece() -> void:
	_fill_next_queue()
	current_piece = next_queue.pop_front()
	current_rotation = 0
	current_position = Vector2i(int(BOARD_COLUMNS * 0.5), 0)
	can_hold = true
	fall_timer = 0.0
	lock_timer = 0.0
	_fill_next_queue()

	if not _is_position_valid(current_position, current_rotation):
		_trigger_game_over()

	queue_redraw()


func _hold_current_piece() -> void:
	if not can_hold:
		_play_sound("no_hold")
		return

	if hold_piece.is_empty():
		hold_piece = current_piece
		_spawn_next_piece()
	else:
		var swapped_piece := hold_piece
		hold_piece = current_piece
		current_piece = swapped_piece
		current_position = Vector2i(int(BOARD_COLUMNS * 0.5), 0)
		current_rotation = 0
		fall_timer = 0.0
		lock_timer = 0.0
		if not _is_position_valid(current_position, current_rotation):
			_trigger_game_over()

	can_hold = false
	_play_sound("hold")
	queue_redraw()


func _handle_held_movement(delta: float) -> void:
	_handle_horizontal_hold(delta)
	_handle_soft_drop_hold(delta)


func _handle_horizontal_hold(delta: float) -> void:
	var pressed_direction := int(Input.is_action_pressed("move_right")) - int(Input.is_action_pressed("move_left"))
	if pressed_direction == 0:
		horizontal_direction = 0
		horizontal_hold_timer = 0.0
		horizontal_repeat_timer = 0.0
		return

	if pressed_direction != horizontal_direction:
		horizontal_direction = pressed_direction
		horizontal_hold_timer = 0.0
		horizontal_repeat_timer = 0.0
		return

	horizontal_hold_timer += delta
	if horizontal_hold_timer < HORIZONTAL_REPEAT_DELAY:
		return

	horizontal_repeat_timer += delta
	while horizontal_repeat_timer >= HORIZONTAL_REPEAT_INTERVAL:
		_move_piece(Vector2i(horizontal_direction, 0))
		horizontal_repeat_timer -= HORIZONTAL_REPEAT_INTERVAL


func _handle_soft_drop_hold(delta: float) -> void:
	if not Input.is_action_pressed("soft_drop"):
		soft_drop_timer = 0.0
		return

	soft_drop_timer += delta
	while soft_drop_timer >= SOFT_DROP_INTERVAL:
		if _move_piece(Vector2i(0, 1)):
			score += SOFT_DROP_POINTS
			fall_timer = 0.0
		soft_drop_timer -= SOFT_DROP_INTERVAL


func _move_piece(delta: Vector2i) -> bool:
	if not _can_move(delta):
		return false

	current_position += delta
	if delta.y == 0:
		lock_timer = 0.0
		_play_sound("click")
	queue_redraw()
	return true


func _can_move(delta: Vector2i) -> bool:
	return _is_position_valid(current_position + delta, current_rotation)


func _rotate_piece(direction: int) -> void:
	if current_piece == "O":
		return

	var next_rotation := posmod(current_rotation + direction, 4)
	var kick_tests: Array[Vector2i] = [
		Vector2i.ZERO,
		Vector2i(-1, 0),
		Vector2i(1, 0),
		Vector2i(0, -1),
		Vector2i(-2, 0),
		Vector2i(2, 0),
	]

	for kick in kick_tests:
		if _is_position_valid(current_position + kick, next_rotation):
			current_position += kick
			current_rotation = next_rotation
			lock_timer = 0.0
			_play_sound("rotation")
			queue_redraw()
			return


func _hard_drop() -> void:
	var dropped_rows := 0
	while _can_move(Vector2i(0, 1)):
		current_position += Vector2i(0, 1)
		dropped_rows += 1

	score += dropped_rows * HARD_DROP_POINTS
	_play_sound("drop")
	_lock_piece()


func _lock_piece() -> void:
	for cell in _current_piece_cells():
		if cell.y < 0:
			_trigger_game_over()
			queue_redraw()
			return
		board[cell.y][cell.x] = current_piece

	var cleared_count := _clear_completed_lines()
	if cleared_count > 0:
		lines_cleared += cleared_count
		score += LINE_CLEAR_SCORES[cleared_count] * level
		level = int(lines_cleared / 10.0) + 1
		_play_sound("tetris_clear" if cleared_count == 4 else "line_clear")

	_spawn_next_piece()


func _clear_completed_lines() -> int:
	var rows_to_keep: Array[Array] = []
	var cleared_count := 0

	for row in board:
		var is_full := true
		for cell in row:
			if String(cell).is_empty():
				is_full = false
				break

		if is_full:
			cleared_count += 1
		else:
			rows_to_keep.append(row)

	while rows_to_keep.size() < BOARD_ROWS:
		var empty_row: Array[String] = []
		for column in range(BOARD_COLUMNS):
			empty_row.append("")
		rows_to_keep.push_front(empty_row)

	board = rows_to_keep
	return cleared_count


func _is_position_valid(piece_position: Vector2i, piece_rotation: int) -> bool:
	for offset in _piece_offsets(current_piece, piece_rotation):
		var cell := piece_position + offset
		if cell.x < 0 or cell.x >= BOARD_COLUMNS:
			return false
		if cell.y >= BOARD_ROWS:
			return false
		if cell.y >= 0 and not String(board[cell.y][cell.x]).is_empty():
			return false

	return true


func _current_piece_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for offset in _piece_offsets(current_piece, current_rotation):
		cells.append(current_position + offset)
	return cells


func _ghost_piece_cells() -> Array[Vector2i]:
	var ghost_position := current_position
	while _is_position_valid(ghost_position + Vector2i(0, 1), current_rotation):
		ghost_position += Vector2i(0, 1)

	var cells: Array[Vector2i] = []
	for offset in _piece_offsets(current_piece, current_rotation):
		cells.append(ghost_position + offset)
	return cells


func _piece_offsets(piece_type: String, piece_rotation: int) -> Array[Vector2i]:
	var offsets: Array[Vector2i] = []
	for base_cell in BASE_PIECE_CELLS[piece_type]:
		var rotated_cell: Vector2i = base_cell
		if piece_type != "O":
			for step in range(piece_rotation):
				rotated_cell = Vector2i(-rotated_cell.y, rotated_cell.x)
		offsets.append(rotated_cell)
	return offsets


func _load_assets() -> void:
	ui_font = get_theme_default_font()
	if ResourceLoader.exists(BITBYBIT_FONT_PATH):
		var loaded_font := load(BITBYBIT_FONT_PATH) as Font
		if loaded_font != null:
			ui_font = loaded_font

	for piece_type in PIECE_TYPES:
		block_textures[piece_type] = _load_texture(BLOCK_TEXTURE_PATHS[piece_type])

	background_texture = _load_texture(BACKGROUND_TEXTURE_PATH)
	background_circles_texture = _load_texture(BACKGROUND_CIRCLES_TEXTURE_PATH)
	grid_texture = _load_texture(GRID_TEXTURE_PATH)
	board_border_texture = _load_texture(BOARD_BORDER_TEXTURE_PATH)
	hold_panel_texture = _load_texture(HOLD_PANEL_TEXTURE_PATH)
	next_panel_texture = _load_texture(NEXT_PANEL_TEXTURE_PATH)
	pause_texture = _load_texture(PAUSE_TEXTURE_PATH)


func _load_texture(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func _setup_audio() -> void:
	for sound_name in SOUND_PATHS:
		var stream := load(SOUND_PATHS[sound_name]) as AudioStream
		if stream == null:
			continue

		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.volume_db = -6.0
		add_child(player)
		audio_players[sound_name] = player

	var music_stream := load(MUSIC_PATH) as AudioStream
	if music_stream == null:
		return

	music_player = AudioStreamPlayer.new()
	music_player.stream = music_stream
	music_player.volume_db = -18.0
	add_child(music_player)


func _start_music() -> void:
	if _is_headless_run() or music_player == null or music_player.playing:
		return
	music_player.play()


func _play_sound(sound_name: String) -> void:
	if _is_headless_run():
		return
	var player := audio_players.get(sound_name) as AudioStreamPlayer
	if player == null:
		return
	player.stop()
	player.play()


func _trigger_game_over() -> void:
	if is_game_over:
		return
	is_game_over = true
	_play_sound("game_over")


func _is_headless_run() -> bool:
	return DisplayServer.get_name() == "headless"


func _fall_interval() -> float:
	return max(0.08, 0.80 - float(level - 1) * 0.065)


func _draw() -> void:
	var layout := _board_layout()
	var board_origin: Vector2 = layout["origin"]
	var cell_size: float = layout["cell_size"]
	var board_size := Vector2(BOARD_COLUMNS * cell_size, BOARD_ROWS * cell_size)
	var panel_origin := Vector2(board_origin.x + board_size.x + 44.0, board_origin.y)
	var side_cell_size: float = max(16.0, floor(cell_size * 0.55))

	_draw_background()
	_draw_board(board_origin, cell_size)
	_draw_locked_cells(board_origin, cell_size)

	if not current_piece.is_empty():
		_draw_piece_cells(_ghost_piece_cells(), current_piece, GHOST_COLOR, board_origin, cell_size, false)
		_draw_piece_cells(_current_piece_cells(), current_piece, Color.WHITE, board_origin, cell_size, true)

	_draw_text_panel(ui_font, panel_origin)
	_draw_hold_panel(ui_font, panel_origin + Vector2(0.0, 228.0), side_cell_size)
	_draw_next_panel(ui_font, panel_origin + Vector2(160.0, 228.0), side_cell_size)

	if is_paused:
		_draw_center_overlay(ui_font, "Paused", "Press P to resume")
	elif is_game_over:
		_draw_center_overlay(ui_font, "Game Over", "Press R to restart")


func _draw_background() -> void:
	var viewport_size: Vector2 = get_size()
	draw_rect(Rect2(Vector2.ZERO, viewport_size), BACKGROUND_COLOR, true)

	if background_texture != null:
		draw_texture_rect(background_texture, Rect2(Vector2.ZERO, viewport_size), false, Color(0.85, 0.90, 1.0, 0.28))
	if background_circles_texture != null:
		draw_texture_rect(background_circles_texture, Rect2(Vector2.ZERO, viewport_size), false, Color(0.72, 0.80, 1.0, 0.18))


func _board_layout() -> Dictionary:
	var viewport_size: Vector2 = get_size()
	var board_height_limit: float = viewport_size.y - 64.0
	var board_width_limit: float = viewport_size.x - 420.0
	var cell_size: float = floor(min(board_height_limit / BOARD_ROWS, board_width_limit / BOARD_COLUMNS))
	cell_size = max(cell_size, 18.0)

	var board_size := Vector2(BOARD_COLUMNS * cell_size, BOARD_ROWS * cell_size)
	var origin := Vector2(64.0, (viewport_size.y - board_size.y) * 0.5)
	return {
		"origin": origin,
		"cell_size": cell_size,
	}


func _draw_board(board_origin: Vector2, cell_size: float) -> void:
	var board_size := Vector2(BOARD_COLUMNS * cell_size, BOARD_ROWS * cell_size)
	draw_rect(Rect2(board_origin, board_size), BOARD_COLOR, true)

	if grid_texture != null:
		for row in range(BOARD_ROWS):
			for column in range(BOARD_COLUMNS):
				var grid_rect := Rect2(
					board_origin + Vector2(column * cell_size, row * cell_size),
					Vector2(cell_size, cell_size)
				)
				draw_texture_rect(grid_texture, grid_rect, false, Color(1.0, 1.0, 1.0, 0.24))
	else:
		for column in range(BOARD_COLUMNS + 1):
			var x: float = board_origin.x + column * cell_size
			draw_line(Vector2(x, board_origin.y), Vector2(x, board_origin.y + board_size.y), GRID_COLOR, 1.0)

		for row in range(BOARD_ROWS + 1):
			var y: float = board_origin.y + row * cell_size
			draw_line(Vector2(board_origin.x, y), Vector2(board_origin.x + board_size.x, y), GRID_COLOR, 1.0)

	if board_border_texture != null:
		var border_rect := Rect2(
			board_origin - Vector2(cell_size * 0.5, cell_size * 0.5),
			board_size + Vector2(cell_size, cell_size)
		)
		draw_texture_rect(board_border_texture, border_rect, false)
	else:
		draw_rect(Rect2(board_origin - Vector2(2.0, 2.0), board_size + Vector2(4.0, 4.0)), GRID_COLOR, false, 2.0)


func _draw_locked_cells(board_origin: Vector2, cell_size: float) -> void:
	for row in range(BOARD_ROWS):
		for column in range(BOARD_COLUMNS):
			var piece_type := String(board[row][column])
			if piece_type.is_empty():
				continue
			_draw_cell(Vector2i(column, row), piece_type, Color.WHITE, board_origin, cell_size, true)


func _draw_piece_cells(cells: Array[Vector2i], piece_type: String, tint: Color, board_origin: Vector2, cell_size: float, outlined: bool) -> void:
	for cell in cells:
		if cell.y >= 0:
			_draw_cell(cell, piece_type, tint, board_origin, cell_size, outlined)


func _draw_cell(cell: Vector2i, piece_type: String, tint: Color, board_origin: Vector2, cell_size: float, outlined: bool) -> void:
	var cell_position := board_origin + Vector2(cell) * cell_size
	var cell_rect := Rect2(cell_position, Vector2(cell_size, cell_size))
	var texture := block_textures.get(piece_type) as Texture2D

	if texture != null:
		draw_texture_rect(texture, cell_rect, false, tint)
	else:
		var fallback_color: Color = PIECE_COLORS[piece_type]
		fallback_color.a = tint.a
		draw_rect(cell_rect.grow(-2.0), fallback_color, true)
		if outlined:
			draw_rect(cell_rect.grow(-2.0), fallback_color.lightened(0.35), false, 2.0)


func _draw_text_panel(font: Font, panel_origin: Vector2) -> void:
	draw_string(font, panel_origin, "Tetris Roguelike", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 32, TEXT_COLOR)
	draw_string(font, panel_origin + Vector2(0.0, 42.0), "Prototype 1: core Tetris", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, MUTED_TEXT_COLOR)

	_draw_stat(font, panel_origin + Vector2(0.0, 92.0), "Score", str(score))
	_draw_stat(font, panel_origin + Vector2(0.0, 132.0), "Level", str(level))
	_draw_stat(font, panel_origin + Vector2(0.0, 172.0), "Lines", str(lines_cleared))

	draw_string(font, panel_origin + Vector2(0.0, 578.0), "Move: arrows / A D", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, MUTED_TEXT_COLOR)
	draw_string(font, panel_origin + Vector2(0.0, 604.0), "Rotate: Up / X, Z", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, MUTED_TEXT_COLOR)
	draw_string(font, panel_origin + Vector2(0.0, 630.0), "Drop: Down / Space", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, MUTED_TEXT_COLOR)
	draw_string(font, panel_origin + Vector2(0.0, 656.0), "Hold: C   Pause: P   Restart: R", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, MUTED_TEXT_COLOR)


func _draw_stat(font: Font, origin: Vector2, label: String, value: String) -> void:
	draw_string(font, origin, label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, MUTED_TEXT_COLOR)
	draw_string(font, origin + Vector2(0.0, 24.0), value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 28, TEXT_COLOR)


func _draw_hold_panel(font: Font, origin: Vector2, cell_size: float) -> void:
	_draw_mini_panel(font, origin, "Hold", hold_piece, cell_size)


func _draw_next_panel(font: Font, origin: Vector2, cell_size: float) -> void:
	draw_string(font, origin, "Next", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, MUTED_TEXT_COLOR)
	if next_panel_texture != null:
		draw_texture_rect(next_panel_texture, Rect2(origin + Vector2(-8.0, 18.0), Vector2(136.0, 356.0)), false, Color(1.0, 1.0, 1.0, 0.82))
	for index in range(PREVIEW_COUNT):
		if index < next_queue.size():
			_draw_mini_piece(next_queue[index], origin + Vector2(28.0, 32.0 + index * 66.0), cell_size)


func _draw_mini_panel(font: Font, origin: Vector2, label: String, piece_type: String, cell_size: float) -> void:
	draw_string(font, origin, label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, MUTED_TEXT_COLOR)
	var panel_rect := Rect2(origin + Vector2(0.0, 20.0), Vector2(120.0, 92.0))
	if hold_panel_texture != null:
		draw_texture_rect(hold_panel_texture, Rect2(origin + Vector2(-8.0, 18.0), Vector2(136.0, 136.0)), false)
	else:
		draw_rect(panel_rect, PANEL_COLOR, true)
		draw_rect(panel_rect, GRID_COLOR, false, 1.0)

	if not piece_type.is_empty():
		_draw_mini_piece(piece_type, origin + Vector2(58.0, 72.0), cell_size)


func _draw_mini_piece(piece_type: String, origin: Vector2, cell_size: float) -> void:
	var offsets := _piece_offsets(piece_type, 0)
	var bounds := _piece_bounds(offsets)
	var center_offset := Vector2(
		(bounds.position.x + bounds.size.x * 0.5) * cell_size,
		(bounds.position.y + bounds.size.y * 0.5) * cell_size
	)

	for offset in offsets:
		var cell_position := origin + Vector2(offset) * cell_size - center_offset
		var rect := Rect2(cell_position + Vector2(1.0, 1.0), Vector2(cell_size - 2.0, cell_size - 2.0))
		var texture := block_textures.get(piece_type) as Texture2D
		if texture != null:
			draw_texture_rect(texture, rect, false)
		else:
			draw_rect(rect, PIECE_COLORS[piece_type], true)
			draw_rect(rect, PIECE_COLORS[piece_type].lightened(0.35), false, 1.0)


func _piece_bounds(cells: Array[Vector2i]) -> Rect2i:
	var min_cell := cells[0]
	var max_cell := cells[0]
	for cell in cells:
		min_cell.x = mini(min_cell.x, cell.x)
		min_cell.y = mini(min_cell.y, cell.y)
		max_cell.x = maxi(max_cell.x, cell.x)
		max_cell.y = maxi(max_cell.y, cell.y)
	return Rect2i(min_cell, max_cell - min_cell + Vector2i.ONE)


func _draw_center_overlay(font: Font, title: String, subtitle: String) -> void:
	var viewport_size: Vector2 = get_size()
	var overlay_rect := Rect2(Vector2.ZERO, viewport_size)
	draw_rect(overlay_rect, Color(0.02, 0.025, 0.03, 0.72), true)
	if is_paused and pause_texture != null:
		var pause_rect := Rect2((viewport_size - Vector2(100.0, 56.0)) * 0.5 - Vector2(0.0, 94.0), Vector2(100.0, 56.0))
		draw_texture_rect(pause_texture, pause_rect, false)

	var title_size := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 48)
	var subtitle_size := font.get_string_size(subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20)
	var title_origin := (viewport_size - title_size) * 0.5 - Vector2(0.0, 18.0)
	var subtitle_origin := Vector2((viewport_size.x - subtitle_size.x) * 0.5, title_origin.y + 58.0)

	draw_string(font, title_origin, title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 48, WARNING_COLOR if is_game_over else TEXT_COLOR)
	draw_string(font, subtitle_origin, subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20, TEXT_COLOR)
