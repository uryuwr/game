# Godot 塔防游戏 Demo 实施方案

## 1. 项目概述
- **目标**：在 Godot 4.x 中实现一个可运行的塔防 Demo，完成基础循环（建塔→生成敌人→战斗→结算）。
- **范围**：仅覆盖单张地图、基础敌人/防御塔、波次系统、最小 UI，重点演示核心玩法与可扩展结构。
- **产出**：一套符合 prepare 文档规划的场景结构、脚本、资源目录及运行说明。

## 2. 功能设计
### 2.1 核心循环
1. 玩家在可放置区域部署防御塔，消耗金币。
2. 玩家触发波次，敌人沿路径移动；塔自动寻找范围内敌人并攻击。
3. 敌人死亡返还金币；到达终点扣减生命值。
4. 当波次结束，根据剩余生命/金币提示玩家，可以继续下一波。

### 2.2 模块细分
- **地图与路径**：基于网格（默认 16×9 单元）渲染背景；`LevelManager` 读取 JSON 中的路径坐标，自动更新 `Path2D + PathFollow2D`。
- **敌人系统**：
  - 敌人分组 `enemies`，包含生命、速度、路径跟随逻辑。
  - 支持基础属性配置（生命、移动速度、奖励）。
- **防御塔系统**：
  - 静态塔节点，含攻击范围 `Area2D`、冷却 `Timer`。
  - 选取最近/最前方敌人；调用 `take_damage()`。
- **波次/生成系统**：
  - `GameManager` 维护波次数据（数组或 JSON），按定时器生成敌人。
  - 可配置波次参数：数量、间隔、敌人类型。
- **资源/经济系统**：
  - 金币管理、建塔成本、击杀奖励；死亡/胜利条件。
- **UI 系统**：
  - 顶部状态条：金币、生命、当前波次。
  - 控制面板：开始波次按钮、塔选择按钮。
  - 提示反馈（状态文本/弹窗）。

### 2.3 非功能需求
- 可扩展：通过新增场景与数据即可添加新的敌人/塔。
- 性能：控制 `_process` 使用，尽量依赖信号与 Timer。
- 可调试：脚本中保留 `export` 属性方便 Inspector 调参。

## 3. 技术设计
### 3.1 场景/目录结构
```
TowerDefenseDemo/
├── scenes/
│   ├── main.tscn            # 主场景，包含地图、管理器、UI、关卡加载
│   ├── enemy/
│   │   └── basic_enemy.tscn # 基础敌人预制
│   ├── tower/
│   │   └── basic_tower.tscn # 基础防御塔预制
│   └── ui/
│       └── hud.tscn         # UI 子场景
├── scripts/
│   ├── game_manager.gd
│   ├── enemy.gd
│   ├── tower.gd
│   ├── grid_background.gd   # 网格渲染
│   ├── tower_spot.gd        # 塔位交互
│   └── level_manager.gd     # JSON 关卡加载
├── resources/
│   └── data/
│       ├── waves.json       # 波次配置
│       └── levels.json      # 关卡/路径/塔位配置
└── assets/
	├── sprites/
	├── audio/
	└── fonts/
```

### 3.2 主要节点结构
- `Main (Node2D)`
  - `GameManager (Node)`
  - `GridLayer (Node2D)`：负责绘制底层网格/高亮
  - `Path2D`
	- `PathFollow2D` (用于敌人实例)
  - `Towers (Node2D)` / `TowerSpots (Node2D)`
  - `LevelManager (Node)`：加载 JSON 数据、配置 Path 与塔位
  - `CanvasLayer`
	- `HUD` (子场景)

### 3.3 脚本职责
- `game_manager.gd`
  - 维护 `gold`, `lives`, `wave`, `wave_configs`，并可被 `LevelManager` 注入起始数值与波次文件。
  - 对外信号：`gold_changed`, `lives_changed`, `wave_started`, `wave_cleared`。
  - `start_wave()`：读取配置→定时生成敌人实例→绑定路径。
  - `spawn_enemy(enemy_type: String)`：加载 PackedScene、实例化、设置初始属性。
- `enemy.gd`
  - 属性：`@export var max_health`, `speed`, `reward`。
  - `_physics_process(delta)`：沿 `PathFollow2D` 前进；到终点发信号。
  - `take_damage(amount)`：触发死亡动画、奖励金币。
- `tower.gd`
  - 属性：`damage`, `range`, `attack_speed`, `cost`。
  - `Area2D` 进入/退出信号更新可攻击列表。
  - `Timer` 超时时选择目标→创建 `projectile` 或直接调用 `take_damage`。
- `projectile.gd`（可选）
  - 简单的 `Node2D`，追踪目标，碰撞后造成伤害。
- `hud.gd`
  - 订阅 `GameManager` 信号更新 Label/Text。
  - 触发 `start_wave` 按钮事件。

### 3.4 数据与配置
- `levels.json`：
  - 记录网格大小、路径坐标、可放置塔位、初始金币/生命及 `wave_config` 路径，实现多关卡。
- `waves.tres`/`JSON` 示例：
  ```
  waves = [
	{"enemy": "basic_enemy", "count": 10, "interval": 1.2},
	{"enemy": "basic_enemy", "count": 15, "interval": 1.0, "speed": 1.1}
  ]
  ```
- 敌人/塔属性可利用 `@export` 直接在场景中配置，或集中在 `resources/data`。

### 3.5 UI 设计
- **HUD**：
  - 左：金币、生命（图标 + Label）。
  - 中：波次信息。
  - 右：`Start Wave`/`Next Wave` 按钮。
- **塔放置面板**：
  - 显示可建塔列表、价格；点击后进入放置模式。
  - 放置时显示可建区域网格/阴影。

### 3.6 信号/交互流程
1. `HUD` 点击开始 → 调用 `GameManager.start_wave()`。
2. `GameManager` 定时生成敌人，将节点添加到 `enemies` 组。
3. 敌人进入塔 `Area2D` → 塔记录目标；`Timer` 驱动攻击。
4. 敌人死亡 → 向 `GameManager` 发射 `enemy_killed(reward)` → 更新金币信号。
5. 敌人到终点 → `GameManager.reduce_life()`；若 `lives <= 0`，广播游戏结束。

## 4. 实施阶段
1. **环境与框架**（0.5 天）
   - 初始化 Godot 项目、目录、Git；创建空场景/脚本骨架。
2. **路径与敌人移动**（1 天）
  - 确定网格尺寸与 JSON 结构；由 `LevelManager` 自动生成路径；实现敌人沿 Path 运行动画与死亡逻辑。
3. **防御塔与战斗** (1 天)
   - 塔放置、目标选择、攻击/投射物。
4. **波次与经济系统** (0.5 天)
   - `GameManager` 管理波次、金币、生命、信号。
5. **UI/UX** (0.5 天)
   - HUD、波次按钮、提示；连接信号。
6. **调试与打磨** (0.5 天)
   - 验证循环、数值、性能，编写 README/运行指南。

## 5. 测试计划
- **单元级**：脚本中使用 `assert`/日志验证关键变量（生命、金币）。
- **集成级**：
  - 波次生成是否按配置执行。
  - 塔攻速/范围是否反映 Inspector 设置。
  - 敌人到终点后生命值变化。
- **回归检查**：新增敌人/塔后，旧逻辑仍可运行。

## 6. 风险与对策
- **路径逻辑复杂**：提前锁定单一路径，后续再扩展多路径。
- **性能瓶颈**：限制场上实例数，必要时引入对象池。
- **UI 交互**：先实现基础按钮，复杂放置交互可迭代。

## 7. 下一步
- 根据本计划创建 `scenes` 与 `scripts` 目录，提交初始骨架。
- 制定波次配置样例，开始实现 GameManager 与敌人脚本。
