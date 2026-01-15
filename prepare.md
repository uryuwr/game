# Godot 塔防游戏 Demo 开发准备文档

## 一、前置开发环境准备

### 1.1 安装 Godot Engine

#### 下载方式
- **官方网站**: https://godotengine.org/download
- **推荐版本**: Godot 4.x (最新稳定版) 或 Godot 3.x (LTS 长期支持版)
- **选择版本**:
  - **Standard版本**: 适合大多数项目，体积较小
  - **Mono版本**: 如果需要使用C#编程，选择此版本

#### 安装步骤
1. 从官网下载对应操作系统的版本
2. Windows: 下载 `.exe` 文件，无需安装，直接运行
3. macOS: 下载 `.dmg` 文件，拖拽到应用程序文件夹
4. Linux: 下载 `.zip` 文件，解压后运行

### 1.2 开发工具（可选）

#### 代码编辑器
虽然 Godot 自带脚本编辑器，但您也可以使用外部编辑器：
- **Visual Studio Code** (推荐)
  - 安装 "godot-tools" 插件
  - 提供语法高亮、代码补全、调试支持
- **其他选择**: Sublime Text, Atom, Vim 等

#### 图形设计工具
- **GIMP** - 免费的图像编辑工具
- **Krita** - 免费的数字绘画工具
- **Aseprite** - 像素艺术编辑器（付费）
- **Inkscape** - 免费的矢量图形编辑器

#### 音频工具
- **Audacity** - 免费的音频编辑器
- **LMMS** - 免费的音乐制作软件

### 1.3 系统要求

#### 最低配置
- **操作系统**: Windows 7/8/10/11, macOS 10.12+, Linux
- **处理器**: x86/x64 架构
- **内存**: 4 GB RAM
- **显卡**: 支持 OpenGL 3.3 / DirectX 11
- **存储空间**: 500 MB 可用空间

#### 推荐配置
- **内存**: 8 GB RAM 或更高
- **显卡**: 独立显卡
- **存储空间**: 2 GB 可用空间（包含项目文件）

---

## 二、创建塔防游戏 Demo 的具体步骤

### 2.1 创建新项目

1. **启动 Godot Engine**
   - 双击 Godot 可执行文件

2. **创建新项目**
   - 在项目管理器中点击 "新建项目"
   - 设置项目名称: `TowerDefenseDemo`
   - 选择项目路径
   - 渲染器选择:
     - **Forward+**: 适合 3D 和高质量 2D (Godot 4.x)
     - **Mobile**: 适合移动设备和低端硬件
     - **Compatibility**: 最大兼容性
   - 点击 "创建并编辑"

### 2.2 项目结构规划

建议创建以下文件夹结构：
```
TowerDefenseDemo/
├── scenes/          # 场景文件
│   ├── main.tscn   # 主游戏场景
│   ├── enemy/      # 敌人场景
│   ├── tower/      # 防御塔场景
│   └── ui/         # UI界面场景
├── scripts/         # 脚本文件
│   ├── game_manager.gd
│   ├── enemy.gd
│   ├── tower.gd
│   └── path.gd
├── assets/          # 资源文件
│   ├── sprites/    # 精灵图
│   ├── audio/      # 音频文件
│   └── fonts/      # 字体文件
└── resources/       # 资源配置
    └── enemy_data/ # 敌人数据
```

### 2.3 核心功能开发步骤

#### 第一步：创建游戏主场景
1. 在场景面板点击 "其他节点"
2. 选择 `Node2D` 作为根节点
3. 保存场景为 `res://scenes/main.tscn`
4. 设置为主场景（右键点击场景 > 设为主场景）

#### 第二步：创建地图路径
1. 添加 `Path2D` 节点到主场景
2. 使用路径编辑器绘制敌人行走路径
3. 添加 `PathFollow2D` 作为 Path2D 的子节点

#### 第三步：创建敌人
1. 创建新场景，根节点为 `CharacterBody2D`
2. 添加以下子节点：
   - `Sprite2D` - 敌人外观
   - `CollisionShape2D` - 碰撞形状
   - `HealthBar` (ProgressBar) - 血条
3. 附加脚本 `enemy.gd`：
```gdscript
extends CharacterBody2D

var health = 100
var max_health = 100
var speed = 100.0

func _ready():
    pass

func _physics_process(delta):
    # 沿路径移动逻辑
    pass

func take_damage(amount):
    health -= amount
    if health <= 0:
        die()

func die():
    queue_free()
```
4. 保存为 `res://scenes/enemy/basic_enemy.tscn`

#### 第四步：创建防御塔
1. 创建新场景，根节点为 `StaticBody2D`
2. 添加以下子节点：
   - `Sprite2D` - 塔的外观
   - `Area2D` - 攻击范围检测
   - `CollisionShape2D` (Area2D的子节点) - 范围形状
   - `Timer` - 攻击间隔计时器
3. 附加脚本 `tower.gd`：
```gdscript
extends StaticBody2D

var damage = 20
var attack_speed = 1.0  # 每秒攻击次数
var attack_range = 200.0
var target = null

func _ready():
    $Timer.wait_time = 1.0 / attack_speed
    $Timer.timeout.connect(_on_attack_timer_timeout)
    $Timer.start()

func _on_attack_timer_timeout():
    if target and is_instance_valid(target):
        attack(target)
    else:
        find_target()

func find_target():
    var enemies = get_tree().get_nodes_in_group("enemies")
    # 找到范围内的敌人
    pass

func attack(enemy):
    enemy.take_damage(damage)
```
4. 保存为 `res://scenes/tower/basic_tower.tscn`

#### 第五步：创建游戏管理器
1. 在主场景添加 `Node` 节点，命名为 `GameManager`
2. 附加脚本 `game_manager.gd`：
```gdscript
extends Node

var gold = 200
var lives = 20
var wave = 0

signal gold_changed(new_amount)
signal lives_changed(new_amount)
signal wave_started(wave_number)

func _ready():
    pass

func spawn_enemy():
    # 生成敌人逻辑
    pass

func start_wave():
    wave += 1
    wave_started.emit(wave)
    # 开始生成敌人
```

#### 第六步：创建 UI 界面
1. 添加 `CanvasLayer` 节点到主场景
2. 添加以下 UI 元素：
   - `Label` - 显示金币
   - `Label` - 显示生命值
   - `Button` - 开始波次按钮
   - `Panel` - 防御塔选择面板
3. 连接信号和更新 UI 逻辑

#### 第七步：实现游戏逻辑
1. **敌人生成系统**
   - 使用 Timer 定时生成敌人
   - 将敌人实例添加到路径上
   
2. **塔放置系统**
   - 检测鼠标点击位置
   - 验证是否可以放置（金币、位置）
   - 实例化防御塔
   
3. **碰撞检测**
   - 敌人到达终点减少生命值
   - 击败敌人获得金币
   
4. **波次系统**
   - 每波敌人数量递增
   - 敌人属性增强

### 2.4 运行和测试

1. **运行游戏**
   - 点击编辑器右上角的 "运行项目" 按钮 (F5)
   - 或点击 "运行当前场景" (F6)

2. **调试**
   - 使用 `print()` 输出调试信息
   - 查看 "调试器" 面板中的输出
   - 使用断点调试功能

3. **测试检查清单**
   - ✓ 敌人是否沿路径正确移动
   - ✓ 防御塔是否能正确攻击范围内的敌人
   - ✓ UI 是否正确显示金币和生命值
   - ✓ 游戏逻辑是否符合预期

---

## 三、资源准备建议

### 3.1 美术资源

#### 临时资源（快速原型）
- 使用 Godot 内置的几何形状（ColorRect, Polygon2D）
- 使用纯色块代表不同对象

#### 免费资源网站
- **OpenGameArt.org** - 免费游戏素材
- **Kenney.nl** - 高质量免费游戏素材包
- **itch.io** - 有免费和付费素材
- **Freesound.org** - 免费音效库

### 3.2 推荐的塔防游戏素材包
- Kenney's Tower Defense Pack
- Simple Tower Defense Set
- Top-Down Tank/Tower Sprites

---

## 四、学习资源

### 4.1 官方文档
- **Godot 官方文档**: https://docs.godotengine.org/
- **中文文档**: https://docs.godotengine.org/zh_CN/

### 4.2 视频教程
- **Godot 官方 YouTube 频道**
- **Brackeys** (英文，Godot 入门)
- **HeartBeast** (英文，塔防教程)
- **Bilibili** 上的 Godot 中文教程

### 4.3 社区资源
- **Godot 中文论坛**: https://godot-cn.com/
- **Godot Discord 社区**
- **Reddit**: r/godot

---

## 五、开发技巧和最佳实践

### 5.1 场景组织
- 每个游戏对象创建独立场景（敌人、塔、子弹等）
- 使用场景实例化实现复用
- 合理使用节点层级结构

### 5.2 脚本编写
- 使用 `@export` 变量在编辑器中调整参数
- 善用信号 (signals) 进行组件通信
- 遵循 GDScript 命名规范（snake_case）

### 5.3 性能优化
- 使用对象池管理频繁创建/销毁的对象
- 减少不必要的 `_process()` 和 `_physics_process()`
- 使用 Groups 管理相同类型的节点

### 5.4 版本控制
- 使用 Git 管理项目代码
- `.gitignore` 中添加：
  ```
  .import/
  .godot/
  *.translation
  ```

---

## 六、快速启动检查清单

- [ ] 下载并安装 Godot Engine
- [ ] 创建新项目 `TowerDefenseDemo`
- [ ] 规划项目文件夹结构
- [ ] 创建主游戏场景
- [ ] 实现敌人基础功能
- [ ] 实现防御塔基础功能
- [ ] 创建游戏管理器
- [ ] 设计并实现 UI 界面
- [ ] 测试游戏核心循环
- [ ] 准备或下载游戏资源
- [ ] 运行第一个可玩版本

---

## 七、常见问题解答

### Q1: Godot 3.x 和 4.x 应该选择哪个？
**A**: 
- 如果是新项目，推荐使用 Godot 4.x（更现代的功能）
- 如果需要更多社区教程和资源，Godot 3.x 生态更成熟
- 塔防游戏两个版本都能很好支持

### Q2: 我不会编程，可以做塔防游戏吗？
**A**: Godot 的可视化脚本（Visual Script，仅限 3.x）可以帮助非程序员，但建议学习基础的 GDScript，它语法简单类似 Python。

### Q3: 项目需要多久能完成一个基础 Demo？
**A**: 
- 有编程基础：1-2 天可以完成核心玩法
- 零基础：1-2 周学习 + 开发

### Q4: 手机上可以运行吗？
**A**: 可以！Godot 支持导出到 Android 和 iOS，但需要配置相应的导出模板。

---

## 八、下一步计划

完成基础 Demo 后，可以考虑添加：

1. **高级功能**
   - 多种类型的敌人（飞行、装甲等）
   - 多种类型的防御塔（群攻、减速、魔法等）
   - 塔升级系统
   - 技能系统

2. **游戏体验**
   - 粒子效果
   - 音效和背景音乐
   - 关卡设计
   - 存档系统

3. **发布**
   - 导出为可执行文件
   - 发布到 itch.io
   - 收集玩家反馈

---

**祝您开发顺利！享受用 Godot 创建游戏的乐趣！** 🎮🎯
