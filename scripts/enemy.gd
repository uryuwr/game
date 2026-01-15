extends PathFollow2D

# 敌人属性
@export var max_health: float = 100.0
@export var speed: float = 100.0
@export var gold_reward: int = 10

var health: float = 100.0

# 信号
signal reached_end
signal died(gold_reward: int)

# 节点引用
@onready var health_bar = $CharacterBody2D/HealthBar

func configure_from_wave(config: Dictionary) -> void:
	# 允许 GameManager 在生成时调整敌人参数
	if config.has("speed_multiplier"):
		speed *= float(config["speed_multiplier"])
	if config.has("health_multiplier"):
		max_health *= float(config["health_multiplier"])
		health = max_health
	if config.has("reward_multiplier"):
		gold_reward = int(round(gold_reward * float(config["reward_multiplier"])))

func _ready():
	loop = false
	health = max_health
	update_health_bar()
	add_to_group("enemies")
	print("敌人已生成")

func _process(delta):
	# 沿路径移动
	progress += speed * delta
	
	# 检查是否到达终点
	if progress_ratio >= 1.0:
		reach_end()

func take_damage(amount: float):
	health -= amount
	update_health_bar()
	
	if health <= 0:
		die()

func update_health_bar():
	if health_bar:
		health_bar.value = (health / max_health) * 100.0

func reach_end():
	reached_end.emit()
	queue_free()

func die():
	died.emit(gold_reward)
	queue_free()
	print("敌人被击败，获得金币: ", gold_reward)
