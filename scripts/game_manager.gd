extends Node

@export_file("*.json") var wave_config_path: String = "res://resources/data/waves.json"

const DEFAULT_WAVES: Array = [
	{"name": "第一波", "count": 6, "interval": 1.0, "speed_multiplier": 1.0, "health_multiplier": 1.0, "reward_multiplier": 1.0},
	{"name": "第二波", "count": 10, "interval": 0.9, "speed_multiplier": 1.05, "health_multiplier": 1.2, "reward_multiplier": 1.1},
	{"name": "第三波", "count": 14, "interval": 0.85, "speed_multiplier": 1.15, "health_multiplier": 1.4, "reward_multiplier": 1.2},
	{"name": "无尽循环", "count": 18, "interval": 0.75, "speed_multiplier": 1.25, "health_multiplier": 1.6, "reward_multiplier": 1.3}
]

# 游戏状态变量
var gold: int = 200
var lives: int = 20
var wave: int = 0
var is_wave_active: bool = false
var has_wave_started: bool = false
var active_enemies: int = 0

# 敌人生成相关
var enemy_scene: PackedScene = preload("res://scenes/enemy/basic_enemy.tscn")
var enemies_to_spawn: int = 0
var spawn_timer: float = 0.0
var spawn_interval: float = 1.0
var current_wave_config: Dictionary = {}
var wave_configs: Array = []

# 信号
signal gold_changed(new_amount)
signal lives_changed(new_amount)
signal wave_started(wave_number)
signal wave_cleared(wave_number)
signal game_over

# UI 引用
@onready var gold_label = $"../CanvasLayer/UI/TopBar/GoldLabel"
@onready var lives_label = $"../CanvasLayer/UI/TopBar/LivesLabel"
@onready var wave_label = $"../CanvasLayer/UI/TopBar/WaveLabel"
@onready var start_wave_button = $"../CanvasLayer/UI/StartWaveButton"
@onready var hint_label = $"../CanvasLayer/UI/HintLabel"
@onready var path_2d = $"../Path2D"

func _ready():
	load_wave_configs()
	start_wave_button.pressed.connect(_on_start_wave_button_pressed)
	update_ui()
	update_start_button_state()
	print("游戏管理器已初始化")
	print("提示: 在编辑器中为 Path2D 节点绘制敌人移动路径")

func _process(delta):
	if not is_wave_active:
		return
	if enemies_to_spawn <= 0:
		return
	spawn_timer += delta
	if spawn_timer >= spawn_interval:
		spawn_enemy()
		spawn_timer = 0.0

func _on_start_wave_button_pressed():
	if is_wave_active or lives <= 0:
		return
	start_wave()

func start_wave():
	wave += 1
	is_wave_active = true
	has_wave_started = true
	spawn_timer = 0.0
	active_enemies = 0
	current_wave_config = get_wave_config_for_wave(wave)
	spawn_interval = float(current_wave_config.get("interval", 1.0))
	enemies_to_spawn = int(current_wave_config.get("count", 5))
	start_wave_button.disabled = true
	update_start_button_state()
	wave_started.emit(wave)
	update_ui()
	var wave_name = current_wave_config.get("name", "第 %d 波" % wave)
	print("开始 ", wave_name, "，共 ", enemies_to_spawn, " 个敌人")

func spawn_enemy():
	if path_2d.curve == null or path_2d.curve.point_count < 2:
		print("警告: 请先在 Path2D 中绘制路径！")
		end_wave()
		return
	var enemy = enemy_scene.instantiate()
	if enemy.has_method("configure_from_wave"):
		enemy.configure_from_wave(current_wave_config)
	path_2d.add_child(enemy)
	enemy.reached_end.connect(_on_enemy_reached_end)
	enemy.died.connect(_on_enemy_died)
	enemy.tree_exited.connect(_on_enemy_tree_exited)
	active_enemies += 1
	enemies_to_spawn -= 1
	print("剩余待生成敌人: ", max(enemies_to_spawn, 0))
	check_wave_completion()

func end_wave():
	if not is_wave_active:
		return
	is_wave_active = false
	current_wave_config = {}
	start_wave_button.disabled = lives <= 0
	update_start_button_state()
	wave_cleared.emit(wave)
	print("第 ", wave, " 波结束")

func check_wave_completion():
	if not is_wave_active:
		return
	if enemies_to_spawn <= 0 and active_enemies <= 0:
		end_wave()

func _on_enemy_tree_exited():
	active_enemies = max(active_enemies - 1, 0)
	check_wave_completion()

func _on_enemy_reached_end():
	change_lives(-1)
	if lives <= 0:
		trigger_game_over()

func _on_enemy_died(gold_reward: int):
	change_gold(gold_reward)

func change_gold(amount: int):
	gold += amount
	gold_changed.emit(gold)
	update_ui()

func change_lives(amount: int):
	lives += amount
	lives_changed.emit(lives)
	update_ui()

func update_ui():
	if gold_label:
		gold_label.text = "金币: " + str(gold)
	if lives_label:
		lives_label.text = "生命: " + str(lives)
	if wave_label:
		wave_label.text = "波次: " + str(wave)
	if hint_label:
		hint_label.text = "波次进行中，防守敌人！" if is_wave_active else "点击绿色圆点放置防御塔，然后开始下一波"

func update_start_button_state():
	if start_wave_button == null:
		return
	if lives <= 0:
		start_wave_button.disabled = true
		start_wave_button.text = "游戏结束"
		return
	start_wave_button.disabled = is_wave_active
	if is_wave_active:
		start_wave_button.text = "波次进行中..."
	else:
		start_wave_button.text = "开始下一波"

func trigger_game_over():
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

func load_wave_configs():
	wave_configs.clear()
	if FileAccess.file_exists(wave_config_path):
		var file = FileAccess.open(wave_config_path, FileAccess.READ)
		if file:
			var json = JSON.new()
			var parse_result = json.parse(file.get_as_text())
			if parse_result == OK and json.data is Array:
				wave_configs = json.data.duplicate(true)
			else:
				print("警告: 波次配置文件解析失败，使用默认配置")
			file.close()
	if wave_configs.is_empty():
		wave_configs = DEFAULT_WAVES.duplicate(true)

func get_wave_config_for_wave(wave_number: int) -> Dictionary:
	var clamped_index = clamp(wave_number - 1, 0, wave_configs.size() - 1)
	var base_config: Dictionary = wave_configs[clamped_index]
	if wave_number <= wave_configs.size():
		return base_config.duplicate(true)
	var extra_waves = wave_number - wave_configs.size()
	var scaled_config = base_config.duplicate(true)
	scaled_config["count"] = int(scaled_config.get("count", 10)) + extra_waves * 3
	scaled_config["speed_multiplier"] = float(scaled_config.get("speed_multiplier", 1.0)) + extra_waves * 0.05
	scaled_config["health_multiplier"] = float(scaled_config.get("health_multiplier", 1.0)) + extra_waves * 0.2
	scaled_config["reward_multiplier"] = float(scaled_config.get("reward_multiplier", 1.0)) + extra_waves * 0.05
	scaled_config["name"] = base_config.get("name", "无尽循环") + " +" + str(extra_waves)
	return scaled_config

func is_wave_running() -> bool:
	return is_wave_active

func has_wave_ever_started() -> bool:
	return has_wave_started
