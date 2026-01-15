class_name Enemy3D
extends PathFollow3D

## 2D贴图式敌人 - 使用Sprite3D显示，支持可配置贴图和行走动画

@export var enemy_id: String = "basic_enemy"
@export var max_health: float = 120.0
@export var speed: float = 120.0
@export var gold_reward: int = 12
@export var collision_radius: float = 20.0

var health: float = 120.0

signal reached_end
signal died(gold_reward: int)
signal health_changed(enemy: Enemy3D, current: float, maximum: float)

# 贴图相关
var sprite: Sprite3D = null
var sprite_config: Dictionary = {}
var walk_config: Dictionary = {}

# 动画相关
var current_anim: String = "walk"
var anim_frame_index: int = 0
var anim_timer: float = 0.0
var anim_frames: Array = []
var anim_fps: float = 8.0

# 行走动画
var walk_bob_time: float = 0.0
var base_offset_y: float = 32.0

# 血条相关 - 使用Sprite3D实现稳定的2D血条
var health_bar_bg: Sprite3D = null
var health_bar_fill: Sprite3D = null
var health_bar_offset_y: float = 40.0

const HEALTH_BAR_WIDTH: float = 48.0
const HEALTH_BAR_HEIGHT: float = 6.0

func _ready() -> void:
	loop = false
	progress = 0.0
	add_to_group("enemies")
	set_meta("path_progress", 0.0)
	set_meta("collision_radius", collision_radius)
	
	_load_sprite_config()
	_create_sprite()
	_create_health_bar()
	
	health = max_health
	_update_health_bar()
	_set_animation("walk")

func _load_sprite_config() -> void:
	sprite_config = SpriteConfigLoader.get_enemy_config(enemy_id)
	if sprite_config.is_empty():
		push_warning("未找到敌人配置: %s，使用默认值" % enemy_id)
		return
	# 应用配置中的属性
	var stats: Dictionary = sprite_config.get("stats", {}) as Dictionary
	if stats.has("max_health"):
		max_health = float(stats["max_health"])
		health = max_health
	if stats.has("speed"):
		speed = float(stats["speed"])
	if stats.has("gold_reward"):
		gold_reward = int(stats["gold_reward"])
	# 行走类型配置
	var walk_type: String = str(sprite_config.get("walk_type", "bipedal"))
	walk_config = SpriteConfigLoader.get_walk_type_config(walk_type)
	# 偏移配置
	base_offset_y = float(sprite_config.get("offset_y", 32.0))
	health_bar_offset_y = float(sprite_config.get("health_bar_offset_y", 40.0))

func _create_sprite() -> void:
	sprite = Sprite3D.new()
	sprite.name = "Sprite"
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
			# 如果有帧动画，设置hframes/vframes
			var sprite_size: Array = sprite_config.get("sprite_size", [64, 64]) as Array
			if tex.get_width() > int(sprite_size[0]):
				sprite.hframes = tex.get_width() / int(sprite_size[0])
			if tex.get_height() > int(sprite_size[1]):
				sprite.vframes = tex.get_height() / int(sprite_size[1])
	else:
		# 没有贴图时使用程序化占位图
		_create_placeholder_texture()
	
	add_child(sprite)

func _create_placeholder_texture() -> void:
	# 创建一个简单的占位贴图（粉色圆形）
	var img: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var center: Vector2 = Vector2(32, 32)
	for y in range(64):
		for x in range(64):
			var dist: float = Vector2(x, y).distance_to(center)
			if dist < 28:
				img.set_pixel(x, y, Color(0.9, 0.3, 0.9, 1.0))
			elif dist < 30:
				img.set_pixel(x, y, Color(0.7, 0.2, 0.7, 1.0))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	sprite.texture = tex

func _create_health_bar() -> void:
	# 血条背景
	health_bar_bg = Sprite3D.new()
	health_bar_bg.name = "HealthBarBG"
	health_bar_bg.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	health_bar_bg.no_depth_test = false
	health_bar_bg.pixel_size = 1.0
	health_bar_bg.position = Vector3(0, base_offset_y + health_bar_offset_y, 0)
	
	var bg_img: Image = Image.create(int(HEALTH_BAR_WIDTH) + 4, int(HEALTH_BAR_HEIGHT) + 4, false, Image.FORMAT_RGBA8)
	bg_img.fill(Color(0.05, 0.05, 0.08, 0.9))
	# 边框
	for x in range(int(HEALTH_BAR_WIDTH) + 4):
		bg_img.set_pixel(x, 0, Color(0.2, 0.25, 0.3, 1.0))
		bg_img.set_pixel(x, int(HEALTH_BAR_HEIGHT) + 3, Color(0.2, 0.25, 0.3, 1.0))
	for y in range(int(HEALTH_BAR_HEIGHT) + 4):
		bg_img.set_pixel(0, y, Color(0.2, 0.25, 0.3, 1.0))
		bg_img.set_pixel(int(HEALTH_BAR_WIDTH) + 3, y, Color(0.2, 0.25, 0.3, 1.0))
	health_bar_bg.texture = ImageTexture.create_from_image(bg_img)
	add_child(health_bar_bg)
	
	# 血条填充
	health_bar_fill = Sprite3D.new()
	health_bar_fill.name = "HealthBarFill"
	health_bar_fill.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	health_bar_fill.no_depth_test = false
	health_bar_fill.pixel_size = 1.0
	health_bar_fill.position = Vector3(0, base_offset_y + health_bar_offset_y, 0.1)
	_update_health_bar_texture(1.0)
	add_child(health_bar_fill)

func _update_health_bar_texture(ratio: float) -> void:
	if health_bar_fill == null:
		return
	var clamped: float = clamp(ratio, 0.0, 1.0)
	var fill_width: int = int(HEALTH_BAR_WIDTH * clamped)
	fill_width = max(fill_width, 1)
	
	# 使用固定宽度贴图，确保居中
	var full_width: int = int(HEALTH_BAR_WIDTH)
	var fill_img: Image = Image.create(full_width, int(HEALTH_BAR_HEIGHT), false, Image.FORMAT_RGBA8)
	fill_img.fill(Color(0, 0, 0, 0))  # 透明背景
	# 颜色渐变：绿->黄->红
	var hue: float = 0.33 * clamped
	var color: Color = Color.from_hsv(hue, 0.9, 1.0, 1.0)
	# 只填充左侧部分
	for y in range(int(HEALTH_BAR_HEIGHT)):
		for x in range(fill_width):
			fill_img.set_pixel(x, y, color)
	
	health_bar_fill.texture = ImageTexture.create_from_image(fill_img)
	# 血条居中显示，不偏移
	health_bar_fill.position.x = 0

func _update_health_bar() -> void:
	var ratio: float = health / max_health
	_update_health_bar_texture(ratio)
	health_changed.emit(self, health, max_health)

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

func _process(delta: float) -> void:
	# 移动
	progress += speed * delta
	var ratio: float = progress_ratio
	set_meta("path_progress", ratio)
	
	# 帧动画更新
	_update_animation(delta)
	
	# 行走动画（上下摆动）
	_update_walk_bob(delta)
	
	if ratio >= 1.0:
		_reach_end()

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

func _update_walk_bob(delta: float) -> void:
	if sprite == null:
		return
	var amplitude: float = float(walk_config.get("bob_amplitude", 3.0))
	var frequency: float = float(walk_config.get("bob_frequency", 8.0))
	walk_bob_time += delta * frequency
	var bob_offset: float = sin(walk_bob_time) * amplitude
	sprite.position.y = base_offset_y + bob_offset
	# 血条跟随
	if health_bar_bg:
		health_bar_bg.position.y = base_offset_y + health_bar_offset_y + bob_offset
	if health_bar_fill:
		health_bar_fill.position.y = base_offset_y + health_bar_offset_y + bob_offset

func configure_from_wave(config: Dictionary) -> void:
	if config.has("speed_multiplier"):
		speed *= float(config["speed_multiplier"])
	if config.has("health_multiplier"):
		max_health *= float(config["health_multiplier"])
		health = max_health
		_update_health_bar()
	if config.has("reward_multiplier"):
		gold_reward = int(round(gold_reward * float(config["reward_multiplier"])))

func take_damage(amount: float) -> void:
	health -= amount
	_update_health_bar()
	if health <= 0.0:
		_die()

func _reach_end() -> void:
	reached_end.emit()
	queue_free()

func _die() -> void:
	died.emit(gold_reward)
	queue_free()
