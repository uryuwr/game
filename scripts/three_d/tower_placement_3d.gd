class_name TowerPlacement3D
extends Node3D

@export_node_path("Camera3D") var camera_path: NodePath
@export_node_path("Node") var level_manager_path: NodePath
@export_node_path("Node") var game_manager_path: NodePath
@export_node_path("Node3D") var towers_parent_path: NodePath
@export_node_path("Control") var palette_path: NodePath
@export_file("*.json") var config_path: String = "res://resources/data/game_config.json"

var camera_ref: Camera3D = null
var level_manager: LevelManager3D = null
var game_manager: GameManager3D = null
var towers_parent: Node3D = null
var palette_node: TowerPalette3D = null

var current_scene: PackedScene = null
var preview_tower: Node3D = null
var preview_marker: MeshInstance3D = null
var marker_material_valid: StandardMaterial3D = StandardMaterial3D.new()
var marker_material_invalid: StandardMaterial3D = StandardMaterial3D.new()
var preview_cell: Vector2i = Vector2i(-1, -1)
var preview_position: Vector3 = Vector3.ZERO
var preview_valid: bool = false
var selected_cost: int = 0
var ground_plane: Plane = Plane(Vector3.UP, 0.0)

var preview_materials: Array[StandardMaterial3D] = []
var original_materials: Dictionary = {}  # 保存原始材质 mesh_instance -> material
var refund_rate_before_wave: float = 1.0
var refund_rate_after_wave: float = 0.6

func _ready() -> void:
	camera_ref = get_node_or_null(camera_path) as Camera3D
	level_manager = get_node_or_null(level_manager_path) as LevelManager3D
	game_manager = get_node_or_null(game_manager_path) as GameManager3D
	towers_parent = get_node_or_null(towers_parent_path) as Node3D
	palette_node = get_node_or_null(palette_path) as TowerPalette3D
	_load_config()
	_setup_marker()
	if palette_node:
		palette_node.tower_selected.connect(set_selected_tower)

func _load_config() -> void:
	if not FileAccess.file_exists(config_path):
		return
	var file: FileAccess = FileAccess.open(config_path, FileAccess.READ)
	if file == null:
		return
	var json: JSON = JSON.new()
	var err: int = json.parse(file.get_as_text())
	file.close()
	if err != OK or not json.data is Dictionary:
		return
	var data: Dictionary = json.data
	if data.has("tower_refund"):
		var refund_config: Dictionary = data["tower_refund"]
		refund_rate_before_wave = float(refund_config.get("before_wave_start", 1.0))
		refund_rate_after_wave = float(refund_config.get("after_wave_start", 0.6))

func _setup_marker() -> void:
	marker_material_valid.albedo_color = Color(0.35, 0.95, 0.65, 0.6)
	marker_material_valid.emission_enabled = true
	marker_material_valid.emission = Color(0.2, 0.9, 0.5, 1.0)
	marker_material_invalid.albedo_color = Color(0.95, 0.35, 0.35, 0.7)
	marker_material_invalid.emission_enabled = true
	marker_material_invalid.emission = Color(0.9, 0.2, 0.2, 1.0)
	preview_marker = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.height = 0.6
	mesh.top_radius = 32.0
	mesh.bottom_radius = 32.0
	preview_marker.mesh = mesh
	preview_marker.material_override = marker_material_invalid
	preview_marker.visible = false
	add_child(preview_marker)

func _process(_delta: float) -> void:
	if preview_tower == null or camera_ref == null or level_manager == null:
		return
	var mouse_position: Vector2 = get_viewport().get_mouse_position()
	var ray_origin: Vector3 = camera_ref.project_ray_origin(mouse_position)
	var ray_direction: Vector3 = camera_ref.project_ray_normal(mouse_position)
	var intersection: Variant = ground_plane.intersects_ray(ray_origin, ray_direction)
	if typeof(intersection) != TYPE_VECTOR3:
		_hide_preview_marker()
		return
	var world_point: Vector3 = intersection
	if not level_manager.is_world_inside_grid(world_point):
		_hide_preview_marker()
		return
	var cell: Vector2i = level_manager.world_to_cell(world_point)
	var snapped_pos: Vector3 = level_manager.grid_to_world_surface(cell)
	preview_cell = cell
	preview_position = snapped_pos
	preview_tower.global_position = snapped_pos
	preview_marker.global_position = Vector3(snapped_pos.x, snapped_pos.y - 6.0, snapped_pos.z)
	preview_marker.visible = true
	_update_marker_radius()
	preview_valid = level_manager.can_place_tower(cell)
	preview_marker.material_override = marker_material_valid if preview_valid else marker_material_invalid

func _update_marker_radius() -> void:
	if preview_marker == null:
		return
	var mesh: CylinderMesh = preview_marker.mesh as CylinderMesh
	if mesh == null:
		return
	var cell_size: float = 80.0
	if level_manager:
		cell_size = level_manager.get_cell_size()
	var marker_radius: float = cell_size * 0.45
	mesh.top_radius = marker_radius
	mesh.bottom_radius = marker_radius
	mesh.height = 0.6

func _hide_preview_marker() -> void:
	preview_valid = false
	preview_marker.visible = false
	preview_cell = Vector2i(-1, -1)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			if preview_tower != null:
				_attempt_place_tower()
		elif mouse_event.button_index == MOUSE_BUTTON_RIGHT and mouse_event.pressed:
			if preview_tower != null:
				cancel_selection()
			else:
				_attempt_sell_tower()

func set_selected_tower(scene: PackedScene) -> void:
	_clear_preview()
	current_scene = scene
	_preview_scene(scene)

func _preview_scene(scene: PackedScene) -> void:
	if scene == null:
		return
	preview_tower = scene.instantiate() as Node3D
	if preview_tower == null:
		return
	add_child(preview_tower)
	if preview_tower.has_method("set_preview_mode"):
		preview_tower.set_preview_mode(true)
	var cost_value: Variant = preview_tower.get("tower_cost")
	if typeof(cost_value) in [TYPE_INT, TYPE_FLOAT]:
		selected_cost = int(cost_value)
	else:
		selected_cost = 0
	_apply_ghost_effect(preview_tower)

func _apply_ghost_effect(node: Node3D) -> void:
	preview_materials.clear()
	original_materials.clear()
	var mesh_instances: Array[Node] = []
	_find_mesh_instances(node, mesh_instances)
	for mesh_node in mesh_instances:
		var mesh_inst: MeshInstance3D = mesh_node as MeshInstance3D
		if mesh_inst == null:
			continue
		# 保存原始材质
		original_materials[mesh_inst] = mesh_inst.material_override
		# 应用半透明幽灵效果
		var ghost_material: StandardMaterial3D = StandardMaterial3D.new()
		ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost_material.albedo_color = Color(0.5, 0.8, 1.0, 0.4)
		ghost_material.emission_enabled = true
		ghost_material.emission = Color(0.3, 0.6, 1.0, 1.0)
		ghost_material.emission_energy_multiplier = 0.5
		mesh_inst.material_override = ghost_material
		preview_materials.append(ghost_material)

func _find_mesh_instances(node: Node, result: Array[Node]) -> void:
	if node is MeshInstance3D:
		result.append(node)
	for child in node.get_children():
		_find_mesh_instances(child, result)

func _remove_ghost_effect(node: Node3D) -> void:
	var mesh_instances: Array[Node] = []
	_find_mesh_instances(node, mesh_instances)
	for mesh_node in mesh_instances:
		var mesh_inst: MeshInstance3D = mesh_node as MeshInstance3D
		if mesh_inst:
			# 恢复原始材质
			if original_materials.has(mesh_inst):
				mesh_inst.material_override = original_materials[mesh_inst]
			else:
				mesh_inst.material_override = null
	preview_materials.clear()
	original_materials.clear()

func _attempt_place_tower() -> void:
	if not preview_valid or current_scene == null:
		return
	if preview_cell.x < 0 or preview_cell.y < 0:
		return
	if game_manager and not game_manager.spend_gold(selected_cost):
		return
	var placed_tower: Node3D = preview_tower
	preview_tower = null
	_remove_ghost_effect(placed_tower)
	if placed_tower.has_method("set_preview_mode"):
		placed_tower.set_preview_mode(false)
	remove_child(placed_tower)
	var parent_node: Node3D = towers_parent if towers_parent else get_tree().current_scene as Node3D
	if parent_node:
		parent_node.add_child(placed_tower)
	placed_tower.global_position = preview_position
	placed_tower.set_meta("tower_cost", selected_cost)
	placed_tower.set_meta("cell", preview_cell)
	if level_manager:
		level_manager.register_tower(preview_cell, placed_tower)
	_preview_scene(current_scene)

func _attempt_sell_tower() -> void:
	if camera_ref == null or level_manager == null:
		return
	var mouse_position: Vector2 = get_viewport().get_mouse_position()
	var ray_origin: Vector3 = camera_ref.project_ray_origin(mouse_position)
	var ray_direction: Vector3 = camera_ref.project_ray_normal(mouse_position)
	var intersection: Variant = ground_plane.intersects_ray(ray_origin, ray_direction)
	if typeof(intersection) != TYPE_VECTOR3:
		return
	var world_point: Vector3 = intersection
	var cell: Vector2i = level_manager.world_to_cell(world_point)
	var tower: Node3D = level_manager.get_tower_at_cell(cell)
	if tower == null:
		return
	var tower_cost: int = 0
	if tower.has_meta("tower_cost"):
		tower_cost = int(tower.get_meta("tower_cost"))
	var refund_rate: float = refund_rate_before_wave
	if game_manager and game_manager.has_wave_started:
		refund_rate = refund_rate_after_wave
	var refund_amount: int = int(tower_cost * refund_rate)
	if game_manager:
		game_manager.add_gold(refund_amount)
	level_manager.unregister_tower(cell)
	tower.queue_free()

func cancel_selection() -> void:
	current_scene = null
	_clear_preview()
	preview_marker.visible = false
	if palette_node:
		palette_node.clear_selection()

func _clear_preview() -> void:
	if preview_tower and is_instance_valid(preview_tower):
		preview_tower.queue_free()
	preview_tower = null
	preview_cell = Vector2i(-1, -1)
	preview_valid = false
	selected_cost = 0

func is_placing() -> bool:
	return preview_tower != null
