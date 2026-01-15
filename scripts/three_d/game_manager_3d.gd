class_name GameManager3D
extends Node

@export_file("*.json") var wave_config_path: String = "res://resources/data/waves.json"
@export_file("*.tscn") var enemy_scene_path: String = "res://scenes/enemy/basic_enemy_3d.tscn"
@export var enemy_scene: PackedScene
@export_node_path("Path3D") var path_node_path: NodePath
@export var max_enemies_per_cell: int = 4
@export var cell_size: float = 80.0

const DEFAULT_WAVES: Array = [
	{"name": "第一波", "count": 6, "interval": 1.0, "speed_multiplier": 1.0, "health_multiplier": 1.0, "reward_multiplier": 1.0},
	{"name": "第二波", "count": 10, "interval": 0.9, "speed_multiplier": 1.05, "health_multiplier": 1.2, "reward_multiplier": 1.1},
	{"name": "第三波", "count": 14, "interval": 0.85, "speed_multiplier": 1.15, "health_multiplier": 1.4, "reward_multiplier": 1.2},
	{"name": "无尽循环", "count": 18, "interval": 0.75, "speed_multiplier": 1.25, "health_multiplier": 1.6, "reward_multiplier": 1.3}
]

var gold: int = 200
var lives: int = 20
var wave: int = 0
var is_wave_active: bool = false
var has_wave_started: bool = false
var active_enemies: int = 0

var enemies_to_spawn: int = 0
var spawn_timer: float = 0.0
var spawn_interval: float = 1.0
var current_wave_config: Dictionary = {}
var wave_configs: Array = []
var spawn_queue: Array[Dictionary] = []

signal gold_changed(new_amount: int)
signal lives_changed(new_amount: int)
signal wave_started(wave_number: int)
signal wave_cleared(wave_number: int)
signal game_over

@onready var gold_label: Label = get_node_or_null("../CanvasLayer/UI/HUDTop/GoldPanel/GoldValue")
@onready var lives_label: Label = get_node_or_null("../CanvasLayer/UI/HUDTop/LivesPanel/LivesValue")
@onready var wave_label: Label = get_node_or_null("../CanvasLayer/UI/HUDTop/WavePanel/WaveValue")
@onready var start_wave_button: Button = get_node_or_null("../CanvasLayer/UI/HUDTop/StartWaveButton")
@onready var hint_label: Label = get_node_or_null("../CanvasLayer/UI/HintCard/HintText")
@onready var path_3d: Path3D = _resolve_path_node()

func _ready() -> void:
	_ensure_enemy_scene_loaded()
	load_wave_configs()
	print("GameManager3D: start_wave_button = ", start_wave_button)
	if start_wave_button:
		start_wave_button.pressed.connect(_on_start_wave_button_pressed)
		print("GameManager3D: button connected")
	update_ui()
	update_start_button_state()

func _ensure_enemy_scene_loaded() -> void:
	if enemy_scene != null:
		return
	if enemy_scene_path == "":
		push_warning("未指定敌人场景路径，无法生成敌人。")
		return
	if not ResourceLoader.exists(enemy_scene_path):
		push_error("Enemy scene not found: %s" % enemy_scene_path)
		return
	var loaded: Resource = ResourceLoader.load(enemy_scene_path)
	if loaded is PackedScene:
		enemy_scene = loaded
	else:
		push_error("Enemy scene is not a PackedScene: %s" % enemy_scene_path)

func _resolve_path_node() -> Path3D:
	if path_node_path != NodePath(""):
		return get_node_or_null(path_node_path)
	return get_node_or_null("../Path3D")

func _process(delta: float) -> void:
	if not is_wave_active:
		return
	if enemies_to_spawn <= 0:
		return
	spawn_timer += delta
	if spawn_timer >= spawn_interval:
		spawn_enemy()
		spawn_timer = 0.0

func _on_start_wave_button_pressed() -> void:
	print("Start wave button pressed! is_wave_active=", is_wave_active, " lives=", lives)
	if is_wave_active or lives <= 0:
		return
	start_wave()

func start_wave() -> void:
	wave += 1
	is_wave_active = true
	has_wave_started = true
	spawn_timer = 0.0
	active_enemies = 0
	current_wave_config = get_wave_config_for_wave(wave)
	spawn_interval = float(current_wave_config.get("interval", 1.0))
	enemies_to_spawn = int(current_wave_config.get("count", 5))
	if start_wave_button:
		start_wave_button.disabled = true
	update_start_button_state()
	wave_started.emit(wave)
	update_ui()

func spawn_enemy() -> void:
	if path_3d == null or path_3d.curve == null or path_3d.curve.point_count < 2:
		print("警告: 请先绘制 Path3D 曲线！")
		end_wave()
		return
	if enemy_scene == null:
		push_error("Enemy scene not assigned; cannot spawn enemies.")
		return
	
	# 检查起始位置是否有空间容纳新敌人
	if not _can_spawn_at_start():
		# 延迟生成，等待空间
		return
	
	var enemy: PathFollow3D = enemy_scene.instantiate() as PathFollow3D
	if enemy == null:
		return
	if enemy.has_method("configure_from_wave"):
		enemy.configure_from_wave(current_wave_config)
	path_3d.add_child(enemy)
	enemy.progress = 0.0
	
	# 给敌人一个小的随机偏移，避免完全重叠
	var offset: Vector3 = Vector3(randf_range(-10.0, 10.0), 0, randf_range(-10.0, 10.0))
	if enemy.has_node("Body"):
		var body: Node3D = enemy.get_node("Body") as Node3D
		if body:
			body.position += offset
	
	enemy.reached_end.connect(_on_enemy_reached_end)
	enemy.died.connect(_on_enemy_died)
	enemy.tree_exited.connect(_on_enemy_tree_exited)
	active_enemies += 1
	enemies_to_spawn -= 1
	check_wave_completion()

func _can_spawn_at_start() -> bool:
	if path_3d == null or path_3d.curve == null:
		return false
	var spawn_pos: Vector3 = path_3d.curve.get_point_position(0) + path_3d.global_position
	var enemies_at_spawn: int = 0
	var enemy_nodes: Array[Node] = get_tree().get_nodes_in_group("enemies")
	
	for node in enemy_nodes:
		if not is_instance_valid(node):
			continue
		var enemy: Node3D = node as Node3D
		if enemy == null:
			continue
		var distance: float = enemy.global_position.distance_to(spawn_pos)
		if distance < cell_size:
			enemies_at_spawn += 1
	
	return enemies_at_spawn < max_enemies_per_cell

func end_wave() -> void:
	if not is_wave_active:
		return
	is_wave_active = false
	current_wave_config = {}
	if start_wave_button:
		start_wave_button.disabled = lives <= 0
	update_start_button_state()
	wave_cleared.emit(wave)

func check_wave_completion() -> void:
	if not is_wave_active:
		return
	if enemies_to_spawn <= 0 and active_enemies <= 0:
		end_wave()

func _on_enemy_tree_exited() -> void:
	active_enemies = max(active_enemies - 1, 0)
	check_wave_completion()

func _on_enemy_reached_end() -> void:
	change_lives(-1)
	if lives <= 0:
		trigger_game_over()

func _on_enemy_died(gold_reward: int) -> void:
	change_gold(gold_reward)

func change_gold(amount: int) -> void:
	gold += amount
	gold_changed.emit(gold)
	update_ui()

func change_lives(amount: int) -> void:
	lives += amount
	lives_changed.emit(lives)
	update_ui()

func update_ui() -> void:
	if gold_label:
		gold_label.text = "金币 " + str(gold)
	if lives_label:
		lives_label.text = "生命 " + str(lives)
	if wave_label:
		wave_label.text = "波次 " + str(wave)
	if hint_label:
		hint_label.text = "波次进行中，专注火力！" if is_wave_active else "选择右侧炮塔，移动到允许的格子上后点击放置。"

func update_start_button_state() -> void:
	if start_wave_button == null:
		return
	if lives <= 0:
		start_wave_button.disabled = true
		start_wave_button.text = "已阵亡"
		return
	start_wave_button.disabled = is_wave_active
	start_wave_button.text = "波次进行中" if is_wave_active else "开始下一波"

func trigger_game_over() -> void:
	print("游戏结束！")
	game_over.emit()
	is_wave_active = false
	current_wave_config = {}
	update_start_button_state()
	get_tree().paused = true

func can_afford(cost: int) -> bool:
	return gold >= cost

func spend_gold(cost: int) -> bool:
	if can_afford(cost):
		change_gold(-cost)
		return true
	return false

func add_gold(amount: int) -> void:
	change_gold(amount)

func configure_level(level_settings: Dictionary) -> void:
	var new_wave_path: String = str(level_settings.get("wave_config", ""))
	if typeof(new_wave_path) == TYPE_STRING and new_wave_path != "":
		wave_config_path = new_wave_path
	gold = int(level_settings.get("start_gold", gold))
	lives = int(level_settings.get("start_lives", lives))
	wave = 0
	is_wave_active = false
	has_wave_started = false
	active_enemies = 0
	enemies_to_spawn = 0
	spawn_timer = 0.0
	current_wave_config = {}
	get_tree().paused = false
	load_wave_configs()
	update_ui()
	update_start_button_state()

func load_wave_configs() -> void:
	wave_configs.clear()
	if FileAccess.file_exists(wave_config_path):
		var file: FileAccess = FileAccess.open(wave_config_path, FileAccess.READ)
		if file:
			var json: JSON = JSON.new()
			var parse_result: int = json.parse(file.get_as_text())
			if parse_result == OK and json.data is Array:
				wave_configs = json.data.duplicate(true)
			else:
				print("警告: 波次配置文件解析失败，使用默认配置")
			file.close()
	if wave_configs.is_empty():
		wave_configs = DEFAULT_WAVES.duplicate(true)

func get_wave_config_for_wave(wave_number: int) -> Dictionary:
	var clamped_index: int = clamp(wave_number - 1, 0, wave_configs.size() - 1)
	var base_config: Dictionary = wave_configs[clamped_index]
	if wave_number <= wave_configs.size():
		return base_config.duplicate(true)
	var extra_waves: int = wave_number - wave_configs.size()
	var scaled_config: Dictionary = base_config.duplicate(true)
	scaled_config["count"] = int(scaled_config.get("count", 10)) + extra_waves * 3
	scaled_config["speed_multiplier"] = float(scaled_config.get("speed_multiplier", 1.0)) + float(extra_waves) * 0.05
	scaled_config["health_multiplier"] = float(scaled_config.get("health_multiplier", 1.0)) + float(extra_waves) * 0.2
	scaled_config["reward_multiplier"] = float(scaled_config.get("reward_multiplier", 1.0)) + float(extra_waves) * 0.05
	scaled_config["name"] = base_config.get("name", "无尽循环") + " +" + str(extra_waves)
	return scaled_config

func is_wave_running() -> bool:
	return is_wave_active

func has_wave_ever_started() -> bool:
	return has_wave_started
