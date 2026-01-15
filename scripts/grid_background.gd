extends Node2D

var cols: int = 16
var rows: int = 9
var cell_size: float = 80.0
var base_color: Color = Color(0.08, 0.1, 0.16)
var grid_color: Color = Color(0.25, 0.3, 0.4)
var path_color: Color = Color(0.95, 0.8, 0.45, 0.5)
var tower_color: Color = Color(0.4, 0.9, 0.75, 0.55)
var path_border_color: Color = Color(0.98, 0.87, 0.6, 0.9)
var tower_border_color: Color = Color(0.35, 0.75, 0.65, 0.9)
var range_color: Color = Color(0.45, 0.7, 1.0, 0.35)
var range_border_color: Color = Color(0.65, 0.85, 1.0, 0.85)
var cell_inset: float = 6.0

var path_cells: Array = []
var tower_cells: Array = []
var range_cells: Array = []

func configure_grid(config: Dictionary) -> void:
	cols = int(config.get("cols", cols))
	rows = int(config.get("rows", rows))
	cell_size = float(config.get("cell_size", cell_size))
	if config.has("base_color"):
		base_color = Color(config["base_color"])
	if config.has("grid_color"):
		grid_color = Color(config["grid_color"])
	if config.has("path_color"):
		path_color = Color(config["path_color"])
	if config.has("tower_color"):
		tower_color = Color(config["tower_color"])
	if config.has("path_border_color"):
		path_border_color = Color(config["path_border_color"])
	if config.has("tower_border_color"):
		tower_border_color = Color(config["tower_border_color"])
	if config.has("range_color"):
		range_color = Color(config["range_color"])
	if config.has("range_border_color"):
		range_border_color = Color(config["range_border_color"])
	cell_inset = float(config.get("cell_inset", cell_inset))
	queue_redraw()

func update_highlights(path_array: Array, tower_array: Array) -> void:
	path_cells = path_array.duplicate(true)
	tower_cells = tower_array.duplicate(true)
	queue_redraw()

func update_range_highlights(range_array: Array) -> void:
	range_cells = range_array.duplicate(true)
	queue_redraw()

func clear_range_highlights() -> void:
	if range_cells.is_empty():
		return
	range_cells.clear()
	queue_redraw()

func _draw() -> void:
	var total_size: Vector2 = Vector2(cols * cell_size, rows * cell_size)
	draw_rect(Rect2(Vector2.ZERO, total_size), base_color, true)
	for cell in path_cells:
		_draw_cell(cell, path_color, path_border_color)
	for cell in range_cells:
		_draw_cell(cell, range_color, range_border_color)
	for cell in tower_cells:
		_draw_cell(cell, tower_color, tower_border_color)
	for x in range(cols + 1):
		var from: Vector2 = Vector2(x * cell_size, 0)
		var to: Vector2 = from + Vector2(0, rows * cell_size)
		draw_line(from, to, grid_color, 1.0)
	for y in range(rows + 1):
		var from_y: Vector2 = Vector2(0, y * cell_size)
		var to_y: Vector2 = from_y + Vector2(cols * cell_size, 0)
		draw_line(from_y, to_y, grid_color, 1.0)

func _draw_cell(cell: Variant, fill_color: Color, border_color: Color) -> void:
	if typeof(cell) == TYPE_VECTOR2I:
		_draw_cell_from_coords(cell.x, cell.y, fill_color, border_color)
	elif typeof(cell) == TYPE_ARRAY and cell.size() >= 2:
		var col: int = int(cell[0])
		var row: int = int(cell[1])
		_draw_cell_from_coords(col, row, fill_color, border_color)

func _draw_cell_from_coords(col: int, row: int, fill_color: Color, border_color: Color) -> void:
	var inset: float = clamp(cell_inset, 0.0, cell_size * 0.45)
	var top_left: Vector2 = Vector2(col * cell_size + inset, row * cell_size + inset)
	var size: Vector2 = Vector2(cell_size - inset * 2.0, cell_size - inset * 2.0)
	var rect: Rect2 = Rect2(top_left, size)
	draw_rect(rect, fill_color, true)
	draw_rect(rect, border_color, false, 2.0)

func cell_center(cell: Variant) -> Vector2:
	var col: int = 0
	var row: int = 0
	if typeof(cell) == TYPE_VECTOR2I:
		col = cell.x
		row = cell.y
	elif typeof(cell) == TYPE_ARRAY and cell.size() >= 2:
		col = int(cell[0])
		row = int(cell[1])
	return Vector2(col * cell_size + cell_size * 0.5, row * cell_size + cell_size * 0.5)
