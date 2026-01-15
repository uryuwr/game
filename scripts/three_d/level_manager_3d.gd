class_name LevelManager3D
extends Node

@export_file("*.json") var level_config_path: String = "res://resources/data/levels.json"
@export var level_index: int = 0
@export_file("*.tscn") var tower_scene_path: String = "res://scenes/tower/tower_3d.tscn"
@export var tower_scene: PackedScene

const TILE_THICKNESS: float = 6.0
const TOWER_SURFACE_OFFSET: float = 10.0

var levels: Array = []
var current_level: Dictionary = {}
var grid_settings: Dictionary = {}
var tower_cells: Array[Vector2i] = []
var path_cells: Array[Vector2i] = []
var occupied_cells: Dictionary = {}

@onready var grid_root: Node3D = get_node_or_null("../GridRoot")
@onready var path_node: Path3D = get_node_or_null("../Path3D")
@onready var game_manager: Node = get_node_or_null("../GameManager3D")

func _ready() -> void:
	_ensure_tower_scene_loaded()
	load_levels()
	apply_level(level_index)

func _ensure_tower_scene_loaded() -> void:
	if tower_scene != null:
		return
	if tower_scene_path == "":
		push_warning("未指定塔场景路径，塔位将无法自动生成预制件。")
		return
	if not ResourceLoader.exists(tower_scene_path):
		push_error("Tower scene not found: %s" % tower_scene_path)
		return
	var loaded: Resource = ResourceLoader.load(tower_scene_path)
	if loaded is PackedScene:
		tower_scene = loaded
	else:
		push_error("Tower scene is not a PackedScene: %s" % tower_scene_path)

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
		push_warning("Level config missing or invalid, falling back to default grid.")
		levels.append(_fallback_level())

func apply_level(index: int) -> void:
	if levels.is_empty():
		return
	var clamped: int = clamp(index, 0, levels.size() - 1)
	current_level = levels[clamped]
	grid_settings = current_level.get("grid", {})
	path_cells = _convert_cells(current_level.get("path", []))
	tower_cells = _convert_cells(current_level.get("tower_spots", []))
	occupied_cells.clear()
	_build_grid()
	_build_path()
	_configure_game_state()

func _build_grid() -> void:
	if grid_root == null:
		push_warning("LevelManager3D: grid_root not found, skipping grid build.")
		return
	for child in grid_root.get_children():
		child.queue_free()
	var cols: int = int(grid_settings.get("cols", 16))
	var rows: int = int(grid_settings.get("rows", 9))
	var size: float = float(grid_settings.get("cell_size", 80))
	for col in range(cols):
		for row in range(rows):
			var cell: Vector2i = Vector2i(col, row)
			var is_path: bool = _cell_in_array(cell, path_cells)
			var is_tower: bool = _cell_in_array(cell, tower_cells)
			# 基础地板（深色）
			var base_tile: MeshInstance3D = MeshInstance3D.new()
			var base_mesh: BoxMesh = BoxMesh.new()
			base_mesh.size = Vector3(size * 0.94, TILE_THICKNESS * 0.5, size * 0.94)
			base_tile.mesh = base_mesh
			base_tile.position = _cell_to_world(cell) + Vector3(0.0, TILE_THICKNESS * 0.25, 0.0)
			var base_mat: StandardMaterial3D = StandardMaterial3D.new()
			base_mat.albedo_color = _color_from_level("background_base", Color(0.08, 0.1, 0.16, 1.0))
			base_mat.roughness = 0.8
			base_mat.metallic = 0.0
			base_tile.material_override = base_mat
			grid_root.add_child(base_tile)
			# 特殊格子只画边框
			if is_path or is_tower:
				_create_border_frame(cell, size, is_path)

## 创建圆润边框样式的格子
func _create_border_frame(cell: Vector2i, size: float, is_path: bool) -> void:
	var border_radius: float = 1.8  # 边框粗细（圆柱半径）
	var corner_radius: float = 2.2  # 角落球体半径
	var inner_size: float = size * 0.94
	var center: Vector3 = _cell_to_world(cell)
	var y_pos: float = TILE_THICKNESS * 0.5 + border_radius
	var color: Color = Color(1.0, 0.45, 0.55, 1.0) if is_path else Color(0.35, 1.0, 0.75, 1.0)
	var emit_color: Color = Color(0.95, 0.25, 0.35, 1.0) if is_path else Color(0.2, 0.85, 0.55, 1.0)
	
	# 创建材质 - 平滑渲染
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = 0.3
	mat.roughness = 0.2
	mat.emission_enabled = true
	mat.emission = emit_color
	mat.emission_energy_multiplier = 0.8
	
	var half: float = inner_size * 0.5
	
	# 四条边 - 使用高细分圆柱体
	# 前后边（沿X轴）
	for z_offset in [-half, half]:
		var edge: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = border_radius
		cyl.bottom_radius = border_radius
		cyl.height = inner_size - corner_radius * 2
		cyl.radial_segments = 24  # 更多分段
		cyl.rings = 1
		edge.mesh = cyl
		edge.rotation_degrees = Vector3(0, 0, 90)
		edge.position = center + Vector3(0, y_pos, z_offset)
		edge.material_override = mat
		grid_root.add_child(edge)
	
	# 左右边（沿Z轴）
	for x_offset in [-half, half]:
		var edge: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = border_radius
		cyl.bottom_radius = border_radius
		cyl.height = inner_size - corner_radius * 2
		cyl.radial_segments = 24
		cyl.rings = 1
		edge.mesh = cyl
		edge.rotation_degrees = Vector3(90, 0, 0)
		edge.position = center + Vector3(x_offset, y_pos, 0)
		edge.material_override = mat
		grid_root.add_child(edge)
	
	# 四个角 - 使用高细分球体
	var corners: Array[Vector3] = [
		Vector3(-half, y_pos, -half),
		Vector3(half, y_pos, -half),
		Vector3(-half, y_pos, half),
		Vector3(half, y_pos, half),
	]
	for corner_offset in corners:
		var corner: MeshInstance3D = MeshInstance3D.new()
		var sphere: SphereMesh = SphereMesh.new()
		sphere.radius = corner_radius
		sphere.height = corner_radius * 2
		sphere.radial_segments = 24  # 更多分段
		sphere.rings = 12
		corner.mesh = sphere
		corner.position = center + corner_offset
		corner.material_override = mat
		grid_root.add_child(corner)

func _build_path() -> void:
	if path_node == null:
		return
	var curve: Curve3D = Curve3D.new()
	for cell in path_cells:
		var point: Vector3 = _cell_to_world(cell)
		curve.add_point(point + Vector3(0.0, 20.0, 0.0))
	path_node.curve = curve

func _configure_game_state() -> void:
	if game_manager == null:
		return
	var config_wave: String = str(current_level.get("wave_config", "res://resources/data/waves.json"))
	var start_gold: int = int(current_level.get("start_gold", 200))
	var start_lives: int = int(current_level.get("start_lives", 20))
	if game_manager.has_method("configure_level"):
		game_manager.configure_level({
			"wave_config": config_wave,
			"start_gold": start_gold,
			"start_lives": start_lives
		})

func _convert_cells(raw_cells: Variant) -> Array[Vector2i]:
	var converted: Array[Vector2i] = []
	if raw_cells is Array:
		for entry in raw_cells:
			if entry is Vector2i:
				converted.append(entry)
			elif entry is Array and entry.size() >= 2:
				converted.append(Vector2i(int(entry[0]), int(entry[1])))
	return converted

func _cell_in_array(cell: Vector2i, list: Array[Vector2i]) -> bool:
	for item in list:
		if item == cell:
			return true
	return false

func _color_from_level(key: String, fallback: Color) -> Color:
	if not current_level.has(key):
		return fallback
	var raw_value: Variant = current_level[key]
	if typeof(raw_value) == TYPE_COLOR:
		return raw_value
	if typeof(raw_value) == TYPE_STRING:
		return Color(raw_value)
	return fallback

func _cell_to_world(cell: Vector2i) -> Vector3:
	var size: float = float(grid_settings.get("cell_size", 80))
	var cols: int = int(grid_settings.get("cols", 16))
	var rows: int = int(grid_settings.get("rows", 9))
	var origin_x: float = -cols * size * 0.5 + size * 0.5
	var origin_z: float = -rows * size * 0.5 + size * 0.5
	return Vector3(origin_x + float(cell.x) * size, 0.0, origin_z + float(cell.y) * size)

func world_to_cell(world_position: Vector3) -> Vector2i:
	var size: float = float(grid_settings.get("cell_size", 80))
	var cols: int = int(grid_settings.get("cols", 16))
	var rows: int = int(grid_settings.get("rows", 9))
	var origin_x: float = -cols * size * 0.5 + size * 0.5
	var origin_z: float = -rows * size * 0.5 + size * 0.5
	var col: int = clamp(int(round((world_position.x - origin_x) / size)), 0, cols - 1)
	var row: int = clamp(int(round((world_position.z - origin_z) / size)), 0, rows - 1)
	return Vector2i(col, row)

func can_place_tower(cell: Vector2i) -> bool:
	return _cell_in_array(cell, tower_cells) and not occupied_cells.has(cell)

func register_tower(cell: Vector2i, tower: Node) -> void:
	occupied_cells[cell] = tower

func unregister_tower(cell: Vector2i) -> void:
	if occupied_cells.has(cell):
		occupied_cells.erase(cell)

func get_tower_at_cell(cell: Vector2i) -> Node3D:
	if occupied_cells.has(cell):
		var tower: Variant = occupied_cells[cell]
		if is_instance_valid(tower) and tower is Node3D:
			return tower as Node3D
	return null

func grid_to_world_surface(cell: Vector2i) -> Vector3:
	return _cell_to_world(cell) + Vector3(0.0, TOWER_SURFACE_OFFSET, 0.0)

func get_tower_cells() -> Array[Vector2i]:
	var copy: Array[Vector2i] = []
	for cell in tower_cells:
		copy.append(cell)
	return copy

func get_cell_size() -> float:
	return float(grid_settings.get("cell_size", 80))

func get_grid_settings() -> Dictionary:
	return grid_settings.duplicate(true)

func get_path_node() -> Path3D:
	return path_node

func is_world_inside_grid(world_position: Vector3) -> bool:
	var size: float = float(grid_settings.get("cell_size", 80))
	var cols: int = int(grid_settings.get("cols", 16))
	var rows: int = int(grid_settings.get("rows", 9))
	var half_width: float = cols * size * 0.5
	var half_depth: float = rows * size * 0.5
	return abs(world_position.x) <= half_width and abs(world_position.z) <= half_depth

func _fallback_level() -> Dictionary:
	return {
		"name": "3D Default",
		"grid": {"cols": 12, "rows": 8, "cell_size": 80},
		"path": [Vector2i(0, 4), Vector2i(11, 4)],
		"tower_spots": [Vector2i(2, 3), Vector2i(4, 5), Vector2i(6, 3)],
		"start_gold": 250,
		"start_lives": 15,
		"wave_config": "res://resources/data/waves.json",
		"background_base": "#142032",
		"path_color": "#ff8a8a",
		"tower_color": "#5fe0a8"
	}
