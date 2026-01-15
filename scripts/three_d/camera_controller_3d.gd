class_name CameraController3D
extends Node3D

## 相机控制器 - 支持拖动和缩放，不支持旋转

@export var min_zoom: float = 400.0
@export var max_zoom: float = 1600.0
@export var zoom_speed: float = 50.0
@export var pan_speed: float = 1.0
@export var smoothing: float = 8.0

var target_position: Vector3 = Vector3.ZERO
var target_zoom: float = 800.0
var is_panning: bool = false
var last_mouse_position: Vector2 = Vector2.ZERO

@onready var camera: Camera3D = $GameCamera

func _ready() -> void:
	target_position = global_position
	if camera:
		# 从当前相机位置推算zoom距离
		target_zoom = camera.position.y

func _unhandled_input(event: InputEvent) -> void:
	# 鼠标滚轮缩放
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
			target_zoom = clamp(target_zoom - zoom_speed, min_zoom, max_zoom)
			get_viewport().set_input_as_handled()
		elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			target_zoom = clamp(target_zoom + zoom_speed, min_zoom, max_zoom)
			get_viewport().set_input_as_handled()
		elif mouse_event.button_index == MOUSE_BUTTON_MIDDLE or mouse_event.button_index == MOUSE_BUTTON_RIGHT:
			# 中键或右键拖动
			is_panning = mouse_event.pressed
			last_mouse_position = mouse_event.position
			get_viewport().set_input_as_handled()
	
	# 拖动移动
	if event is InputEventMouseMotion and is_panning:
		var motion_event: InputEventMouseMotion = event as InputEventMouseMotion
		var delta: Vector2 = motion_event.position - last_mouse_position
		last_mouse_position = motion_event.position
		
		# 计算世界空间移动量（考虑45度相机角度）
		var move_x: float = -delta.x * pan_speed * (target_zoom / 800.0)
		var move_z: float = -delta.y * pan_speed * (target_zoom / 800.0) * 1.414  # sqrt(2) 补偿45度角
		
		target_position.x += move_x
		target_position.z += move_z
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	# 平滑移动
	global_position = global_position.lerp(target_position, smoothing * delta)
	
	# 平滑缩放（保持45度角）
	if camera:
		var current_zoom: float = camera.position.y
		var new_zoom: float = lerp(current_zoom, target_zoom, smoothing * delta)
		camera.position.y = new_zoom
		camera.position.z = new_zoom  # 保持45度角：y = z

func reset_view(center: Vector3, zoom: float = 800.0) -> void:
	target_position = center
	target_zoom = clamp(zoom, min_zoom, max_zoom)
