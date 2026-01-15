class_name EnvironmentEffects3D
extends Node3D

## 环境特效 - 添加漂浮粒子和氛围灯光

@export var particle_count: int = 30
@export var area_size: Vector3 = Vector3(1200, 400, 1200)
@export var particle_speed: float = 15.0

var particles: Array[MeshInstance3D] = []
var particle_velocities: Array[Vector3] = []
var accent_lights: Array[OmniLight3D] = []

func _ready() -> void:
	_create_floating_particles()
	_create_accent_lights()
	_create_ground_glow()

func _create_floating_particles() -> void:
	var particle_material: StandardMaterial3D = StandardMaterial3D.new()
	particle_material.albedo_color = Color(0.6, 0.8, 1.0, 0.6)
	particle_material.emission_enabled = true
	particle_material.emission = Color(0.4, 0.6, 0.9, 1.0)
	particle_material.emission_energy_multiplier = 2.0
	particle_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	particle_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	
	for i in range(particle_count):
		var mesh_inst: MeshInstance3D = MeshInstance3D.new()
		var sphere: SphereMesh = SphereMesh.new()
		sphere.radius = randf_range(1.5, 4.0)
		sphere.height = sphere.radius * 2.0
		sphere.radial_segments = 8
		sphere.rings = 4
		mesh_inst.mesh = sphere
		mesh_inst.material_override = particle_material
		
		# 随机位置
		mesh_inst.position = Vector3(
			randf_range(-area_size.x * 0.5, area_size.x * 0.5),
			randf_range(50, area_size.y),
			randf_range(-area_size.z * 0.5, area_size.z * 0.5)
		)
		
		add_child(mesh_inst)
		particles.append(mesh_inst)
		
		# 随机速度
		var vel: Vector3 = Vector3(
			randf_range(-1, 1),
			randf_range(-0.3, 0.3),
			randf_range(-1, 1)
		).normalized() * particle_speed * randf_range(0.5, 1.5)
		particle_velocities.append(vel)

func _create_accent_lights() -> void:
	var light_colors: Array[Color] = [
		Color(0.3, 0.5, 1.0, 1.0),   # 蓝色
		Color(0.8, 0.4, 1.0, 1.0),   # 紫色
		Color(0.2, 0.8, 0.6, 1.0),   # 青色
	]
	
	var positions: Array[Vector3] = [
		Vector3(-400, 100, -300),
		Vector3(400, 120, 200),
		Vector3(0, 80, 500),
		Vector3(-300, 90, 400),
	]
	
	for i in range(positions.size()):
		var light: OmniLight3D = OmniLight3D.new()
		light.position = positions[i]
		light.light_color = light_colors[i % light_colors.size()]
		light.light_energy = 0.4
		light.omni_range = 350.0
		light.omni_attenuation = 1.5
		light.shadow_enabled = false
		add_child(light)
		accent_lights.append(light)

func _create_ground_glow() -> void:
	# 创建地面边缘发光效果
	var glow_positions: Array[Vector3] = [
		Vector3(-600, 5, 0),
		Vector3(600, 5, 0),
		Vector3(0, 5, -400),
		Vector3(0, 5, 600),
	]
	
	for pos in glow_positions:
		var glow_light: OmniLight3D = OmniLight3D.new()
		glow_light.position = pos
		glow_light.light_color = Color(0.2, 0.4, 0.8, 1.0)
		glow_light.light_energy = 0.25
		glow_light.omni_range = 500.0
		glow_light.omni_attenuation = 2.0
		glow_light.shadow_enabled = false
		add_child(glow_light)

func _process(delta: float) -> void:
	_update_particles(delta)
	_update_lights(delta)

func _update_particles(delta: float) -> void:
	for i in range(particles.size()):
		var p: MeshInstance3D = particles[i]
		p.position += particle_velocities[i] * delta
		
		# 边界检测，超出则传送到另一边
		if p.position.x > area_size.x * 0.5:
			p.position.x = -area_size.x * 0.5
		elif p.position.x < -area_size.x * 0.5:
			p.position.x = area_size.x * 0.5
		if p.position.z > area_size.z * 0.5:
			p.position.z = -area_size.z * 0.5
		elif p.position.z < -area_size.z * 0.5:
			p.position.z = area_size.z * 0.5
		if p.position.y > area_size.y:
			p.position.y = 50
		elif p.position.y < 50:
			p.position.y = area_size.y

func _update_lights(delta: float) -> void:
	var time: float = Time.get_ticks_msec() * 0.001
	for i in range(accent_lights.size()):
		var light: OmniLight3D = accent_lights[i]
		# 轻微脉动效果
		var pulse: float = sin(time * 0.8 + float(i) * 1.5) * 0.15 + 1.0
		light.light_energy = 0.4 * pulse
