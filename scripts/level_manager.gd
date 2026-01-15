extends Node

@export_file("*.json") var level_config_path: String = "res://resources/data/levels.json"
@export var level_index: int = 0
@export var tower_spot_scene: PackedScene = preload("res://scenes/tower/tower_spot.tscn")
@export var tower_scene: PackedScene = preload("res://scenes/tower/basic_tower.tscn")

var levels: Array = []
var current_level: Dictionary = {}

@onready var game_manager: Node = $"../GameManager"
@onready var path_2d: Path2D = $"../Path2D"
@onready var tower_spots_parent: Node = $"../TowerSpots"
@onready var towers_parent: Node = $"../Towers"
@onready var grid_layer: Node = $"../GridLayer"

func _ready() -> void:
	load_levels()
	call_deferred("_apply_loaded_level")

func _apply_loaded_level() -> void:
	if game_manager == null:
		game_manager = get_node_or_null("../GameManager")
	apply_level(level_index)

func load_levels() -> void:
	levels.clear()
	if FileAccess.file_exists(level_config_path):
		var file: FileAccess = FileAccess.open(level_config_path, FileAccess.READ)
		if file:
			var json: JSON = JSON.new()
			var err: int = json.parse(file.get_as_text())
			if err == OK and json.data is Dictionary:
				levels = json.data.get("levels", [])
			else:
				push_warning("Level config parse failed, using fallback level")
			file.close()
	if levels.is_empty():
		levels.append(_fallback_level())

func apply_level(index: int) -> void:
	if levels.is_empty():
		return
	var clamped: int = clamp(index, 0, levels.size() - 1)
	current_level = levels[clamped]
	_setup_grid()
	_setup_path()
	_setup_tower_spots()
	_configure_game_state()
	print("已加载关卡: ", current_level.get("name", "未命名关卡"))

func _configure_game_state() -> void:
	if game_manager == null:
		return
	var config_wave: String = str(current_level.get("wave_config", ""))
	var start_gold: int = int(current_level.get("start_gold", 200))
	var start_lives: int = int(current_level.get("start_lives", 20))
	if game_manager.has_method("configure_level"):
		game_manager.configure_level({
			"wave_config": config_wave,
			"start_gold": start_gold,
			"start_lives": start_lives
		})

func _setup_grid() -> void:
	if grid_layer == null:
		return
	var grid_settings: Dictionary = current_level.get("grid", {})
	if grid_layer.has_method("configure_grid"):
		var colors: Dictionary = {
			"cols": grid_settings.get("cols", 16),
			"rows": grid_settings.get("rows", 9),
			"cell_size": grid_settings.get("cell_size", 80),
			"base_color": current_level.get("background_base", "#141925"),
			"grid_color": current_level.get("background_grid", "#1f2737"),
			"path_color": current_level.get("path_color", "#f2c94c6e"),
			"tower_color": current_level.get("tower_color", "#5fe0a86e"),
			"range_color": current_level.get("range_color", "#4a9bff59"),
			"range_border_color": current_level.get("range_border_color", "#9ed2ffb0")
		}
		grid_layer.configure_grid(colors)
	if grid_layer.has_method("update_highlights"):
		grid_layer.update_highlights(
			current_level.get("path", []),
			current_level.get("tower_spots", [])
		)

func _setup_path() -> void:
	if path_2d == null:
		return
	var points: Array = current_level.get("path", [])
	if points.size() < 2:
		push_warning("当前关卡路径点不足，将使用默认直线路径")
		points = [Vector2i(0, 4), Vector2i(15, 4)]
	var grid_settings: Dictionary = current_level.get("grid", {})
	var curve: Curve2D = path_2d.curve
	if curve == null:
		curve = Curve2D.new()
		path_2d.curve = curve
	curve.clear_points()
	for cell in points:
		curve.add_point(_cell_center(cell, grid_settings))

func _setup_tower_spots() -> void:
	if tower_spots_parent == null or tower_spot_scene == null:
		return
	for child in tower_spots_parent.get_children():
		child.queue_free()
	var grid_settings: Dictionary = current_level.get("grid", {})
	var tower_cells: Array = current_level.get("tower_spots", [])
	for cell in tower_cells:
		var spot: Node = tower_spot_scene.instantiate()
		if spot.has_method("set_cell_size"):
			spot.set_cell_size(float(grid_settings.get("cell_size", 80)))
		if spot.has_method("set_runtime_refs"):
			spot.set_runtime_refs(towers_parent, game_manager, grid_layer, grid_settings)
		if spot.has_method("set_grid_coord"):
			spot.set_grid_coord(_cell_to_vec2i(cell))
		spot.tower_scene = tower_scene
		spot.global_position = _cell_center(cell, grid_settings)
		tower_spots_parent.add_child(spot)

func _cell_center(cell: Variant, grid_settings: Dictionary) -> Vector2:
	var cols: int = int(grid_settings.get("cols", 16))
	var rows: int = int(grid_settings.get("rows", 9))
	var size: float = float(grid_settings.get("cell_size", 80))
	var col: int = 0
	var row: int = 0
	if typeof(cell) == TYPE_VECTOR2I:
		col = cell.x
		row = cell.y
	elif typeof(cell) == TYPE_ARRAY and cell.size() >= 2:
		col = int(cell[0])
		row = int(cell[1])
	return Vector2(clamp(col, 0, cols - 1) * size + size * 0.5, clamp(row, 0, rows - 1) * size + size * 0.5)

func _cell_to_vec2i(cell: Variant) -> Vector2i:
	if typeof(cell) == TYPE_VECTOR2I:
		return cell
	elif typeof(cell) == TYPE_ARRAY and cell.size() >= 2:
		return Vector2i(int(cell[0]), int(cell[1]))
	return Vector2i.ZERO

func _fallback_level() -> Dictionary:
	return {
		"name": "默认关卡",
		"grid": {"cols": 16, "rows": 9, "cell_size": 80},
		"path": [Vector2i(0, 4), Vector2i(7, 4), Vector2i(7, 2), Vector2i(15, 2)],
		"tower_spots": [Vector2i(2, 3), Vector2i(5, 5), Vector2i(10, 3)],
		"start_gold": 200,
		"start_lives": 20,
		"wave_config": "res://resources/data/waves.json"
	}
