extends StaticBody2D

# 防御塔属性
@export var damage: float = 20.0
@export var attack_speed: float = 1.0  # 每秒攻击次数
@export var attack_range: float = 200.0
@export var tower_cost: int = 50
@export var projectile_speed: float = 600.0
@export var show_attack_range: bool = true
@export var sell_refund_ratio: float = 0.6

var target: Node2D = null
var enemies_in_range: Array = []
var is_hovered: bool = false
var grid_layer: Node2D = null
var grid_settings: Dictionary = {}
var highlighted_cells: Array = []
var game_manager: Node = null
var owner_spot: Node = null

# 节点引用
@onready var attack_timer = $AttackTimer
@onready var attack_range_area = $AttackRange
@onready var attack_range_shape: CollisionShape2D = $AttackRange/CollisionShape2D
@onready var range_indicator: Node2D = $RangeIndicator

func _ready():
	input_pickable = true
	# 设置攻击计时器
	attack_timer.wait_time = 1.0 / attack_speed
	attack_timer.timeout.connect(_on_attack_timer_timeout)
	attack_timer.start()
	
	# 连接范围检测信号
	attack_range_area.body_entered.connect(_on_body_entered_range)
	attack_range_area.body_exited.connect(_on_body_exited_range)
	if attack_range_shape and attack_range_shape.shape:
		var shape = attack_range_shape.shape
		if shape is CircleShape2D:
			shape.radius = attack_range
	attack_range_area.monitoring = true
	attack_range_area.monitorable = true
	if range_indicator and range_indicator is Node2D:
		_update_range_indicator()
	mouse_entered.connect(_on_tower_mouse_entered)
	mouse_exited.connect(_on_tower_mouse_exited)
	add_to_group("towers")
	print("防御塔已建造")

func configure_runtime(grid_node: Node2D, grid_config: Dictionary, gm: Node = null, spot: Node = null) -> void:
	grid_layer = grid_node
	grid_settings = grid_config.duplicate(true)
	game_manager = gm
	owner_spot = spot

func _exit_tree() -> void:
	_clear_range_highlight()
	if owner_spot and owner_spot.has_method("tower_removed"):
		var spot_ref: Node = owner_spot
		owner_spot = null
		spot_ref.tower_removed(self)

func _process(_delta):
	# 始终瞄准目标
	if target and is_instance_valid(target):
		look_at(target.global_position)

func _on_attack_timer_timeout():
	if target == null or not is_instance_valid(target):
		find_target()
	
	if target and is_instance_valid(target):
		attack(target)

func _on_body_entered_range(body):
	# 检查是否是敌人的 PathFollow2D 父节点
	if body.get_parent() and body.get_parent().is_in_group("enemies"):
		var enemy = body.get_parent()
		if not enemies_in_range.has(enemy):
			enemies_in_range.append(enemy)
			if target == null:
				target = enemy

func _on_body_exited_range(body):
	# 检查是否是敌人的 PathFollow2D 父节点
	if body.get_parent() and body.get_parent().is_in_group("enemies"):
		var enemy = body.get_parent()
		if enemies_in_range.has(enemy):
			enemies_in_range.erase(enemy)
			if target == enemy:
				target = null
				find_target()

func find_target():
	# 清理无效的敌人引用
	enemies_in_range = enemies_in_range.filter(func(enemy): return is_instance_valid(enemy))
	
	if enemies_in_range.size() > 0:
		# 选择进度最高的敌人（最接近终点）
		target = enemies_in_range[0]
		for enemy in enemies_in_range:
			if enemy.progress_ratio > target.progress_ratio:
				target = enemy
	else:
		target = null

func attack(enemy):
	if enemy and is_instance_valid(enemy) and enemy.has_method("take_damage"):
		_spawn_tracking_projectile(enemy)

func create_projectile_effect(enemy):
	# 简单的视觉反馈：在控制台输出
	print("防御塔攻击敌人，造成 ", damage, " 点伤害")
	# 未来可以在这里添加子弹/激光等视觉效果

func _update_range_indicator() -> void:
	if range_indicator == null:
		return
	var circle = range_indicator.get_node_or_null("Circle")
	if circle and circle is Line2D:
		circle.clear_points()
		var segments: int = 48
		for i in range(segments + 1):
			var angle: float = TAU * float(i) / float(segments)
			circle.add_point(Vector2(cos(angle), sin(angle)) * attack_range)
		circle.width = 2.0
		circle.default_color = Color(0.5, 0.85, 0.95, 0.5)
	_update_range_indicator_visibility()

func _update_range_indicator_visibility() -> void:
	if range_indicator:
		range_indicator.visible = show_attack_range and is_hovered

func _on_tower_mouse_entered() -> void:
	is_hovered = true
	_update_range_indicator_visibility()
	_highlight_attackable_cells()

func _on_tower_mouse_exited() -> void:
	is_hovered = false
	_update_range_indicator_visibility()
	_clear_range_highlight()

func _input_event(_viewport, event, _shape_idx):
	if not (event is InputEventMouseButton):
		return
	var mouse_event: InputEventMouseButton = event
	if mouse_event.button_index == MOUSE_BUTTON_RIGHT and mouse_event.pressed:
		_sell_tower()

func _spawn_tracking_projectile(enemy: Node2D) -> void:
	var projectile: DashProjectile = DashProjectile.new()
	projectile.target = enemy
	projectile.speed = projectile_speed
	projectile.damage = damage
	projectile.dash_gradient = _projectile_gradient()
	var parent_node: Node = get_parent()
	var spawn_parent: Node = parent_node if parent_node else get_tree().current_scene
	projectile.global_position = global_position
	spawn_parent.add_child(projectile)

func _sell_tower() -> void:
	var refund_ratio: float = sell_refund_ratio
	var wave_running: bool = false
	if game_manager and game_manager.has_method("is_wave_running"):
		wave_running = game_manager.is_wave_running()
	var has_wave_started: bool = false
	if game_manager and game_manager.has_method("has_wave_ever_started"):
		has_wave_started = game_manager.has_wave_ever_started()
	if not wave_running and not has_wave_started:
		refund_ratio = 1.0
	var refund: int = int(round(float(tower_cost) * refund_ratio))
	if refund > 0 and game_manager and game_manager.has_method("change_gold"):
		game_manager.change_gold(refund)
	queue_free()

func _projectile_gradient() -> Gradient:
	var gradient: Gradient = Gradient.new()
	gradient.colors = [Color(1, 0.9, 0.5, 0.9), Color(1, 0.4, 0.1, 0.0)]
	gradient.offsets = [0.0, 1.0]
	return gradient

class DashProjectile extends Node2D:
	const HIT_DISTANCE: float = 12.0

	var target: Node2D = null
	var speed: float = 600.0
	var damage: float = 20.0
	var dash_gradient: Gradient = null
	var lifetime: float = 2.0
	var elapsed: float = 0.0
	var dash_length: float = 32.0
	var dash_line: Line2D = null

	func _ready() -> void:
		dash_line = Line2D.new()
		dash_line.width = 3.0
		dash_line.joint_mode = Line2D.LINE_JOINT_ROUND
		dash_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		dash_line.end_cap_mode = Line2D.LINE_CAP_ROUND
		dash_line.default_color = Color(1.0, 0.8, 0.45, 0.85)
		dash_line.gradient = dash_gradient
		dash_line.points = _build_dash_points(dash_length)
		add_child(dash_line)

	func _physics_process(delta: float) -> void:
		elapsed += delta
		if elapsed >= lifetime or target == null or not is_instance_valid(target):
			queue_free()
			return
		var to_target: Vector2 = target.global_position - global_position
		if to_target.length() <= HIT_DISTANCE:
			if target.has_method("take_damage"):
				target.take_damage(damage)
			queue_free()
			return
		var direction: Vector2 = to_target.normalized()
		global_position += direction * speed * delta
		rotation = direction.angle()

	func _build_dash_points(length: float) -> PackedVector2Array:
		var points: PackedVector2Array = PackedVector2Array()
		var dash_segment: float = 8.0
		var gap_segment: float = 4.0
		var cursor: float = 0.0
		while cursor < length:
			points.append(Vector2(cursor, 0))
			var dash_end: float = min(cursor + dash_segment, length)
			points.append(Vector2(dash_end, 0))
			cursor = dash_end + gap_segment
		return points

func _highlight_attackable_cells() -> void:
	if not show_attack_range:
		return
	if grid_layer == null or not grid_layer.has_method("update_range_highlights"):
		return
	var cells: Array = _compute_cells_in_range()
	highlighted_cells = cells
	grid_layer.update_range_highlights(cells)

func _clear_range_highlight() -> void:
	highlighted_cells.clear()
	if grid_layer and grid_layer.has_method("clear_range_highlights"):
		grid_layer.clear_range_highlights()

func _compute_cells_in_range() -> Array:
	if grid_settings.is_empty():
		return []
	var cell_size: float = float(grid_settings.get("cell_size", 80))
	var cols: int = int(grid_settings.get("cols", 16))
	var rows: int = int(grid_settings.get("rows", 9))
	var origin: Vector2 = _grid_origin()
	var cells: Array = []
	for x in range(cols):
		for y in range(rows):
			var cell_center: Vector2 = origin + Vector2((x + 0.5) * cell_size, (y + 0.5) * cell_size)
			if cell_center.distance_to(global_position) <= attack_range:
				cells.append(Vector2i(x, y))
	return cells

func _grid_origin() -> Vector2:
	if grid_layer:
		return grid_layer.global_position
	return Vector2.ZERO
