@tool
extends EditorScript

## 贴图初始化工具 - 在Godot编辑器中运行生成占位贴图
## 使用方法：在编辑器中打开此脚本，按 Ctrl+Shift+X 运行

func _run() -> void:
	print("开始生成占位贴图...")
	_create_directories()
	_create_enemy_sprites()
	_create_tower_sprites()
	_create_terrain_sprites()
	print("贴图初始化完成！")

func _create_directories() -> void:
	var dirs: Array[String] = [
		"res://assets/sprites/enemies",
		"res://assets/sprites/towers",
		"res://assets/sprites/terrain"
	]
	for dir_path in dirs:
		if not DirAccess.dir_exists_absolute(dir_path):
			DirAccess.make_dir_recursive_absolute(dir_path)
			print("创建目录: ", dir_path)

func _create_enemy_sprites() -> void:
	# 基础敌人 - 粉色圆形
	var basic: Image = _create_enemy_image(Color(0.9, 0.3, 0.9), Color(0.7, 0.2, 0.7), 64, 64)
	basic.save_png("res://assets/sprites/enemies/basic_enemy.png")
	print("生成: basic_enemy.png")
	
	# 快速敌人 - 青色菱形
	var fast: Image = _create_diamond_image(Color(0.3, 0.9, 0.9), Color(0.2, 0.7, 0.7), 64, 64)
	fast.save_png("res://assets/sprites/enemies/fast_enemy.png")
	print("生成: fast_enemy.png")
	
	# 重型敌人 - 红色大方块
	var heavy: Image = _create_heavy_image(Color(0.9, 0.25, 0.2), Color(0.7, 0.15, 0.1), 96, 96)
	heavy.save_png("res://assets/sprites/enemies/heavy_enemy.png")
	print("生成: heavy_enemy.png")

func _create_tower_sprites() -> void:
	# 基础炮塔 - 蓝底黄头
	var basic: Image = _create_tower_image(
		Color(0.15, 0.5, 0.85),  # 底座
		Color(1.0, 0.85, 0.4),   # 头部
		Color(1.0, 0.95, 0.6),   # 炮管
		64, 80
	)
	basic.save_png("res://assets/sprites/towers/basic_tower.png")
	print("生成: basic_tower.png")
	
	# 狙击炮塔 - 深蓝底绿头
	var sniper: Image = _create_tower_image(
		Color(0.1, 0.3, 0.6),    # 底座
		Color(0.3, 0.8, 0.4),    # 头部
		Color(0.5, 0.9, 0.5),    # 炮管
		64, 96
	)
	sniper.save_png("res://assets/sprites/towers/sniper_tower.png")
	print("生成: sniper_tower.png")

func _create_terrain_sprites() -> void:
	# 默认地砖
	var default_tile: Image = _create_tile_image(Color(0.12, 0.14, 0.18), Color(0.08, 0.1, 0.14), 80, 80)
	default_tile.save_png("res://assets/sprites/terrain/tile_default.png")
	print("生成: tile_default.png")
	
	# 路径地砖
	var path_tile: Image = _create_tile_image(Color(0.6, 0.25, 0.35), Color(0.45, 0.18, 0.25), 80, 80)
	path_tile.save_png("res://assets/sprites/terrain/tile_path.png")
	print("生成: tile_path.png")
	
	# 可放塔地砖
	var tower_tile: Image = _create_tile_image(Color(0.2, 0.5, 0.45), Color(0.15, 0.38, 0.35), 80, 80)
	tower_tile.save_png("res://assets/sprites/terrain/tile_tower.png")
	print("生成: tile_tower.png")

func _create_enemy_image(fill: Color, outline: Color, w: int, h: int) -> Image:
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var center: Vector2 = Vector2(w / 2.0, h / 2.0)
	var radius: float = min(w, h) / 2.0 - 4.0
	for y in range(h):
		for x in range(w):
			var dist: float = Vector2(x, y).distance_to(center)
			if dist < radius - 2:
				img.set_pixel(x, y, fill)
			elif dist < radius:
				img.set_pixel(x, y, outline)
	return img

func _create_diamond_image(fill: Color, outline: Color, w: int, h: int) -> Image:
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx: float = w / 2.0
	var cy: float = h / 2.0
	var rx: float = w / 2.0 - 4.0
	var ry: float = h / 2.0 - 4.0
	for y in range(h):
		for x in range(w):
			var dx: float = abs(x - cx) / rx
			var dy: float = abs(y - cy) / ry
			var d: float = dx + dy
			if d < 0.85:
				img.set_pixel(x, y, fill)
			elif d < 1.0:
				img.set_pixel(x, y, outline)
	return img

func _create_heavy_image(fill: Color, outline: Color, w: int, h: int) -> Image:
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var margin: int = 6
	for y in range(h):
		for x in range(w):
			if x >= margin and x < w - margin and y >= margin and y < h - margin:
				if x < margin + 3 or x >= w - margin - 3 or y < margin + 3 or y >= h - margin - 3:
					img.set_pixel(x, y, outline)
				else:
					img.set_pixel(x, y, fill)
	return img

func _create_tower_image(base_color: Color, head_color: Color, barrel_color: Color, w: int, h: int) -> Image:
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	
	# 底座 (下半部分)
	var base_top: int = int(h * 0.5)
	var base_margin: int = 8
	for y in range(base_top, h - 4):
		for x in range(base_margin, w - base_margin):
			img.set_pixel(x, y, base_color)
	
	# 头部 (上半部分)
	var head_top: int = int(h * 0.15)
	var head_margin: int = 14
	for y in range(head_top, base_top + 4):
		for x in range(head_margin, w - head_margin):
			img.set_pixel(x, y, head_color)
	
	# 炮管 (右侧突出)
	var barrel_y: int = int(h * 0.32)
	var barrel_h: int = 10
	for y in range(barrel_y, barrel_y + barrel_h):
		for x in range(w - head_margin, w - 2):
			img.set_pixel(x, y, barrel_color)
	
	return img

func _create_tile_image(fill: Color, edge: Color, w: int, h: int) -> Image:
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			if x < 2 or x >= w - 2 or y < 2 or y >= h - 2:
				img.set_pixel(x, y, edge)
			else:
				img.set_pixel(x, y, fill)
	return img
