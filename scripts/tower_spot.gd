extends Area2D

@export var tower_scene: PackedScene
@export var tower_parent_path: NodePath
@export var game_manager_path: NodePath

var tower_parent: Node
var game_manager: Node
var grid_layer: Node2D = null
var grid_settings: Dictionary = {}
var occupied: bool = false
var cell_size: float = 80.0
var grid_coord: Vector2i = Vector2i(-1, -1)
var built_tower: Node = null

const COLOR_AVAILABLE := Color(0.18, 0.85, 0.5, 0.85)
const COLOR_HOVER := Color(0.45, 1.0, 0.7, 0.95)
const COLOR_OCCUPIED := Color(0.96, 0.55, 0.15, 0.9)

var visual: Polygon2D
var collision_shape: CollisionShape2D

func _ready():
	input_pickable = true
	if visual == null:
		visual = get_node_or_null("SpotVisual")
	if collision_shape == null:
		collision_shape = get_node_or_null("CollisionShape2D")
	if tower_parent == null:
		tower_parent = _resolve_node_or_fallback(tower_parent_path, "Towers")
	if game_manager == null:
		game_manager = _resolve_node_or_fallback(game_manager_path, "GameManager")
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	set_cell_size(cell_size)
	update_visual_state()

func _input_event(_viewport, event, _shape_idx):
	if not (event is InputEventMouseButton):
		return
	if event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	if occupied:
		return
	attempt_build()

func attempt_build():
	if tower_scene == null or tower_parent == null or game_manager == null:
		return
	var tower_instance = tower_scene.instantiate()
	var cost_value = tower_instance.get("tower_cost")
	var cost = int(cost_value) if typeof(cost_value) in [TYPE_INT, TYPE_FLOAT] else 0
	if cost > 0 and not game_manager.spend_gold(cost):
		tower_instance.queue_free()
		print("金币不足，无法建造防御塔")
		return
	tower_parent.add_child(tower_instance)
	tower_instance.global_position = global_position
	if tower_instance.has_method("configure_runtime"):
		tower_instance.configure_runtime(grid_layer, grid_settings, game_manager, self)
	built_tower = tower_instance
	occupied = true
	update_visual_state()

func update_visual_state():
	if visual == null:
		return
	visual.modulate = COLOR_OCCUPIED if occupied else COLOR_AVAILABLE

func _on_mouse_entered():
	if occupied or visual == null:
		return
	visual.modulate = COLOR_HOVER

func _on_mouse_exited():
	update_visual_state()

func _resolve_node_or_fallback(path: NodePath, fallback_name: String) -> Node:
	var resolved: Node = null if path.is_empty() else get_node_or_null(path)
	if resolved:
		return resolved
	var scene_root = get_tree().current_scene
	if scene_root:
		return scene_root.get_node_or_null(fallback_name)
	return null

func set_cell_size(size: float) -> void:
	cell_size = size
	var radius: float = cell_size * 0.35
	var collider: CollisionShape2D = (collision_shape if collision_shape else get_node_or_null("CollisionShape2D")) as CollisionShape2D
	if collider and collider.shape and collider.shape is CircleShape2D:
		collider.shape.radius = radius
		collision_shape = collider
	var visual_ref: Polygon2D = (visual if visual else get_node_or_null("SpotVisual")) as Polygon2D
	if visual_ref:
		var half: float = cell_size * 0.4
		visual_ref.polygon = PackedVector2Array([Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)])
		visual = visual_ref

func set_runtime_refs(tower_parent_node: Node, game_manager_node: Node, grid_layer_node: Node = null, grid_config: Dictionary = {}) -> void:
	tower_parent = tower_parent_node
	game_manager = game_manager_node
	grid_layer = grid_layer_node as Node2D
	grid_settings = grid_config.duplicate(true)

func set_grid_coord(coord: Vector2i) -> void:
	grid_coord = coord

func tower_removed(tower_node: Node) -> void:
	if built_tower != tower_node:
		return
	built_tower = null
	occupied = false
	update_visual_state()
