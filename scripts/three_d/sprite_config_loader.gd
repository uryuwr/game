class_name SpriteConfigLoader
extends RefCounted

## 贴图配置加载器 - 统一管理敌人/塔/地形的贴图配置

const CONFIG_PATH: String = "res://resources/data/sprites_config.json"

static var _cached_config: Dictionary = {}
static var _is_loaded: bool = false

static func get_config() -> Dictionary:
	if not _is_loaded:
		_load_config()
	return _cached_config

static func _load_config() -> void:
	_cached_config = {}
	if not FileAccess.file_exists(CONFIG_PATH):
		push_warning("贴图配置文件不存在: %s" % CONFIG_PATH)
		_is_loaded = true
		return
	var file: FileAccess = FileAccess.open(CONFIG_PATH, FileAccess.READ)
	if file == null:
		push_error("无法打开贴图配置文件: %s" % CONFIG_PATH)
		_is_loaded = true
		return
	var json: JSON = JSON.new()
	var err: int = json.parse(file.get_as_text())
	file.close()
	if err != OK:
		push_error("贴图配置JSON解析失败: %s" % json.get_error_message())
		_is_loaded = true
		return
	if json.data is Dictionary:
		_cached_config = json.data
	_is_loaded = true

static func reload_config() -> void:
	_is_loaded = false
	_load_config()

static func get_enemy_config(enemy_id: String) -> Dictionary:
	var config: Dictionary = get_config()
	var enemies: Dictionary = config.get("enemies", {}) as Dictionary
	return enemies.get(enemy_id, {}) as Dictionary

static func get_tower_config(tower_id: String) -> Dictionary:
	var config: Dictionary = get_config()
	var towers: Dictionary = config.get("towers", {}) as Dictionary
	return towers.get(tower_id, {}) as Dictionary

static func get_terrain_config(terrain_id: String) -> Dictionary:
	var config: Dictionary = get_config()
	var terrain: Dictionary = config.get("terrain", {}) as Dictionary
	return terrain.get(terrain_id, {}) as Dictionary

static func get_walk_type_config(walk_type: String) -> Dictionary:
	var config: Dictionary = get_config()
	var walk_types: Dictionary = config.get("walk_types", {}) as Dictionary
	return walk_types.get(walk_type, {}) as Dictionary

static func get_all_enemy_ids() -> Array:
	var config: Dictionary = get_config()
	var enemies: Dictionary = config.get("enemies", {}) as Dictionary
	return enemies.keys()

static func get_all_tower_ids() -> Array:
	var config: Dictionary = get_config()
	var towers: Dictionary = config.get("towers", {}) as Dictionary
	return towers.keys()
