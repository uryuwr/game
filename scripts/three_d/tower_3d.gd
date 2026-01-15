class_name Tower3D
extends Node3D

## 2D贴图式防御塔 - 使用Sprite3D显示，支持可配置贴图

@export var tower_id: String = "basic_tower"
@export var damage: float = 25.0
@export var attack_speed: float = 1.0
@export var attack_range: float = 200.0
@export var tower_cost: int = 50
@export var projectile_speed: float = 520.0
@export var display_name: String = "晴空炮塔"
@export_multiline var description: String = "入门级炮塔，依靠快速射速和稳定伤害守住前期浪潮。"

var target: Node3D = null
var is_preview: bool = false

# 贴图相关
var sprite: Sprite3D = null
var sprite_config: Dictionary = {}
var base_offset_y: float = 40.0

# 动画相关
var current_anim: String = "idle"
var anim_frame_index: int = 0
var anim_timer: float = 0.0
var anim_frames: Array = []
var anim_fps: float = 8.0

@onready var head_pivot: Node3D = $HeadPivot
@onready var attack_timer: Timer = $AttackTimer

func _ready() -> void:
	_load_sprite_config()
	_create_sprite()
	attack_timer.wait_time = max(0.1, 1.0 / attack_speed)
	attack_timer.timeout.connect(_on_attack_timer_timeout)
	add_to_group("towers")
	if is_preview:
		attack_timer.stop()
	else:
		attack_timer.start()
	_set_animation("idle")

func _load_sprite_config() -> void:
	sprite_config = SpriteConfigLoader.get_tower_config(tower_id)
	if sprite_config.is_empty():
		return
	# 应用配置中的属性
	var stats: Dictionary = sprite_config.get("stats", {}) as Dictionary
	if stats.has("damage"):
		damage = float(stats["damage"])
	if stats.has("range"):
		attack_range = float(stats["range"])
	if stats.has("fire_rate"):
		attack_speed = float(stats["fire_rate"])
	if stats.has("cost"):
		tower_cost = int(stats["cost"])
	base_offset_y = float(sprite_config.get("offset_y", 40.0))

func _create_sprite() -> void:
	sprite = Sprite3D.new()
	sprite.name = "TowerSprite"
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.no_depth_test = false
	sprite.double_sided = true
	sprite.pixel_size = float(sprite_config.get("pixel_size", 1.0))
	sprite.position = Vector3(0, base_offset_y, 0)
	
	# 尝试加载贴图
	var sprite_path: String = str(sprite_config.get("sprite_path", ""))
	if sprite_path != "" and ResourceLoader.exists(sprite_path):
		var tex: Texture2D = load(sprite_path) as Texture2D
		if tex:
			sprite.texture = tex
			var sprite_size: Array = sprite_config.get("sprite_size", [64, 80]) as Array
			if tex.get_width() > int(sprite_size[0]):
				sprite.hframes = tex.get_width() / int(sprite_size[0])
			if tex.get_height() > int(sprite_size[1]):
				sprite.vframes = tex.get_height() / int(sprite_size[1])
	else:
		_create_placeholder_texture()
	
	add_child(sprite)

func _create_placeholder_texture() -> void:
	# 创建塔的占位贴图（蓝色方块+黄色头部）
	var img: Image = Image.create(64, 80, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# 底座
	for y in range(50, 80):
		for x in range(10, 54):
			img.set_pixel(x, y, Color(0.15, 0.5, 0.85, 1.0))
	# 头部
	for y in range(20, 50):
		for x in range(18, 46):
			img.set_pixel(x, y, Color(1.0, 0.85, 0.4, 1.0))
	# 炮管
	for y in range(30, 40):
		for x in range(46, 64):
			img.set_pixel(x, y, Color(1.0, 0.95, 0.6, 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	sprite.texture = tex

func _set_animation(anim_name: String) -> void:
	if current_anim == anim_name:
		return
	current_anim = anim_name
	anim_frame_index = 0
	anim_timer = 0.0
	
	var animation_dict: Dictionary = sprite_config.get("animation", {}) as Dictionary
	var anim_data: Dictionary = animation_dict.get(anim_name, {}) as Dictionary
	anim_frames = anim_data.get("frames", [0]) as Array
	anim_fps = float(anim_data.get("fps", 8.0))

func _update_animation(delta: float) -> void:
	if sprite == null or anim_frames.is_empty():
		return
	anim_timer += delta
	var frame_duration: float = 1.0 / anim_fps
	if anim_timer >= frame_duration:
		anim_timer -= frame_duration
		anim_frame_index = (anim_frame_index + 1) % anim_frames.size()
		var frame_index: int = int(anim_frames[anim_frame_index])
		sprite.frame = frame_index

func set_preview_mode(enable: bool) -> void:
	is_preview = enable
	if not is_inside_tree():
		return
	if enable:
		attack_timer.stop()
		# 预览模式半透明
		if sprite:
			sprite.modulate = Color(1, 1, 1, 0.6)
	else:
		attack_timer.start()
		if sprite:
			sprite.modulate = Color(1, 1, 1, 1)

func _process(delta: float) -> void:
	if is_preview:
		return
	_update_animation(delta)
	if not is_instance_valid(target) or not _is_valid_enemy(target):
		target = _acquire_target()
		if target == null:
			_set_animation("idle")
	if target:
		_set_animation("attack")
		# 贴图水平翻转朝向敌人
		_face_target(target)

func _on_attack_timer_timeout() -> void:
	if is_preview:
		return
	if not is_instance_valid(target) or not _is_valid_enemy(target):
		target = _acquire_target()
	if target:
		_fire_projectile(target)

func _acquire_target() -> Node3D:
	var best_enemy: Node3D = null
	var best_progress: float = -1.0
	var enemy_nodes: Array[Node] = get_tree().get_nodes_in_group("enemies")
	for node in enemy_nodes:
		if not is_instance_valid(node):
			continue
		if not _is_valid_enemy(node):
			continue
		var enemy: Node3D = node as Node3D
		if enemy == null:
			continue
		var distance: float = enemy.global_position.distance_to(global_position)
		if distance > attack_range:
			continue
		var progress: float = 0.0
		if enemy.has_meta("path_progress"):
			progress = float(enemy.get_meta("path_progress"))
		if progress > best_progress:
			best_progress = progress
			best_enemy = enemy
	return best_enemy

func _is_valid_enemy(node: Node) -> bool:
	return node != null and is_instance_valid(node) and node.is_in_group("enemies")

func _face_target(enemy: Node3D) -> void:
	if sprite == null or enemy == null:
		return
	# 根据敌人相对位置决定贴图朝向（水平翻转）
	var dir_x: float = enemy.global_position.x - global_position.x
	if dir_x < 0:
		sprite.flip_h = true
	else:
		sprite.flip_h = false

func _fire_projectile(enemy: Node3D) -> void:
	if not is_inside_tree():
		return
	var projectile: BeamProjectile = BeamProjectile.new()
	projectile.target = enemy
	projectile.speed = projectile_speed
	projectile.damage = damage
	var spawn_pos: Vector3 = global_position + Vector3(0.0, 15.0, 0.0)
	var projectile_parent: Node = get_parent() if get_parent() else get_tree().current_scene
	projectile_parent.add_child(projectile)
	projectile.global_position = spawn_pos

class BeamProjectile extends Node3D:
	const HIT_DISTANCE: float = 12.0
	var target: Node3D = null
	var speed: float = 500.0
	var damage: float = 20.0
	var mesh_instance: MeshInstance3D = null

	func _ready() -> void:
		mesh_instance = MeshInstance3D.new()
		var mesh: SphereMesh = SphereMesh.new()
		mesh.radius = 4.0
		mesh_instance.mesh = mesh
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = Color(1.0, 0.9, 0.5, 1.0)
		material.emission_enabled = true
		material.emission = Color(1.0, 0.7, 0.2, 1.0)
		mesh_instance.material_override = material
		add_child(mesh_instance)

	func _physics_process(delta: float) -> void:
		if target == null or not is_instance_valid(target):
			queue_free()
			return
		var to_target: Vector3 = target.global_position - global_position
		if to_target.length() <= HIT_DISTANCE:
			if target.has_method("take_damage"):
				target.take_damage(damage)
			queue_free()
			return
		var direction: Vector3 = to_target.normalized()
		global_position += direction * speed * delta

func describe_tower() -> Dictionary:
	return {
		"name": display_name,
		"damage": damage,
		"range": attack_range,
		"speed": attack_speed,
		"cost": tower_cost,
		"description": description
	}
