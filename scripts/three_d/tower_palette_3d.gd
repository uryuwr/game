class_name TowerPalette3D
extends Panel

@export var tower_scenes: Array[PackedScene] = []
@export_file("*.json") var config_path: String = "res://resources/data/game_config.json"

signal tower_selected(scene: PackedScene)

var selected_index: int = -1
var tower_infos: Array = []
var button_refs: Array[Button] = []

var is_expanded: bool = true
var collapsed_width: float = 50.0
var expanded_width: float = 260.0
var animation_duration: float = 0.25
var tween: Tween = null
var panel_width: float = 260.0  # 面板实际宽度

@onready var list_container: HBoxContainer = $Margin/VBox/TowerList
@onready var detail_label: RichTextLabel = $Margin/VBox/DetailLabel
@onready var toggle_button: Button = $ToggleButton

func _ready() -> void:
	_load_config()
	# 记录初始宽度
	panel_width = size.x
	_setup_toggle_button()
	_build_entries()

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
	if data.has("ui"):
		var ui_config: Dictionary = data["ui"]
		collapsed_width = float(ui_config.get("palette_collapsed_width", 50))
		expanded_width = float(ui_config.get("palette_expanded_width", 260))
		animation_duration = float(ui_config.get("palette_animation_duration", 0.25))

func _setup_toggle_button() -> void:
	if toggle_button == null:
		toggle_button = Button.new()
		toggle_button.name = "ToggleButton"
		add_child(toggle_button)
	toggle_button.text = "◀"
	toggle_button.custom_minimum_size = Vector2(30, 60)
	toggle_button.focus_mode = Control.FOCUS_NONE
	toggle_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_update_toggle_button_position()
	toggle_button.pressed.connect(_on_toggle_pressed)

func _update_toggle_button_position() -> void:
	if toggle_button:
		toggle_button.position = Vector2(-35, size.y * 0.5 - 30)

func _on_toggle_pressed() -> void:
	if is_expanded:
		collapse()
	else:
		expand()

func collapse() -> void:
	is_expanded = false
	toggle_button.text = "▶"
	_animate_slide(panel_width - collapsed_width)  # 向右滑出大部分

func expand() -> void:
	is_expanded = true
	toggle_button.text = "◀"
	_animate_slide(0.0)  # 完全展开

func _animate_slide(slide_amount: float) -> void:
	# 使用滑动方式：保持面板宽度不变，只改变位置
	# slide_amount = 0 表示完全展开，slide_amount > 0 表示向右滑出
	if tween and tween.is_valid():
		tween.kill()
	tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_CUBIC)
	# 计算目标位置：viewport右边 - 面板宽度 + 滑出量
	var viewport_width: float = get_viewport_rect().size.x
	var target_left: float = viewport_width - panel_width + slide_amount
	var target_right: float = viewport_width + slide_amount
	tween.tween_property(self, "offset_left", target_left, animation_duration)
	tween.parallel().tween_property(self, "offset_right", target_right, animation_duration)

func _build_entries() -> void:
	tower_infos.clear()
	button_refs.clear()
	if list_container == null:
		push_warning("TowerPalette3D: list_container not found, skipping build.")
		return
	for child in list_container.get_children():
		child.queue_free()
	for index in range(tower_scenes.size()):
		var scene: PackedScene = tower_scenes[index]
		if scene == null:
			continue
		var info: Dictionary = _inspect_tower(scene)
		tower_infos.append(info)
		var button: Button = _build_button(info, index)
		list_container.add_child(button)
		button_refs.append(button)
	if tower_infos.is_empty() and detail_label:
		detail_label.text = "当前没有可用的炮塔配置"

func _build_button(info: Dictionary, index: int) -> Button:
	var button: Button = Button.new()
	button.text = str(info.get("name", "炮塔")) + "\n" + str(info.get("cost", 0)) + "G"
	button.toggle_mode = true
	button.custom_minimum_size = Vector2(72, 72)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.pressed.connect(func() -> void:
		_select_index(index)
	)
	if info.has("tooltip"):
		button.tooltip_text = str(info["tooltip"])
	return button

func _select_index(index: int) -> void:
	if index < 0 or index >= tower_infos.size():
		return
	selected_index = index
	for button_index in range(button_refs.size()):
		var button: Button = button_refs[button_index]
		button.button_pressed = (button_index == selected_index)
	var info: Dictionary = tower_infos[index]
	detail_label.text = _format_info(info)
	tower_selected.emit(tower_scenes[index])

func _format_info(info: Dictionary) -> String:
	var name_text: String = str(info.get("name", "未知炮塔"))
	var damage_text: String = str(info.get("damage", 0))
	var range_text: String = str(info.get("range", 0))
	var speed_text: String = str(info.get("speed", 0))
	var desc_text: String = str(info.get("description", ""))
	var header: String = "[center][b]%s[/b][/center]\n" % name_text
	var stats: String = "攻击: %s  射程: %s  攻速: %s\n\n" % [damage_text, range_text, speed_text]
	return header + stats + desc_text

func _inspect_tower(scene: PackedScene) -> Dictionary:
	var info: Dictionary = {}
	var name_guess: String = scene.resource_path.get_file().get_basename()
	var tower_instance: Node = scene.instantiate()
	if tower_instance.has_method("describe_tower"):
		info = tower_instance.describe_tower()
	else:
		info = {
			"name": name_guess,
			"damage": tower_instance.get("damage") if tower_instance.has_method("get") else 0,
			"range": tower_instance.get("attack_range") if tower_instance.has_method("get") else 0,
			"speed": tower_instance.get("attack_speed") if tower_instance.has_method("get") else 0,
			"cost": tower_instance.get("tower_cost") if tower_instance.has_method("get") else 0,
			"description": "基础炮塔，适合前期清怪"
		}
	info["tooltip"] = "DPS " + str(int(round(float(info.get("damage", 0)) * float(info.get("speed", 0)))))
	tower_instance.queue_free()
	return info

func clear_selection() -> void:
	selected_index = -1
	for button in button_refs:
		button.button_pressed = false
	detail_label.text = "点击上方的炮塔以开始预览"
