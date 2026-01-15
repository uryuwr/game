## Godot 塔防游戏 Demo - 快速开始指南

欢迎来到塔防 Demo！现在的关卡基于 JSON 配置生成，你可以通过修改文件快速定义新的网格、路径和塔位。

### 目录速览
```
TowerDefenseDemo/
├── project.godot               # Godot 项目配置
├── prepare.md / plan.md        # 规划文档
├── scenes/
│   ├── main.tscn               # 主场景（含 UI、关卡加载器）
│   ├── enemy/basic_enemy.tscn  # 敌人预制
│   └── tower/basic_tower.tscn  # 防御塔预制
├── scripts/
│   ├── game_manager.gd         # 波次/经济控制
│   ├── enemy.gd                # 敌人逻辑
│   ├── tower.gd                # 防御塔逻辑
│   ├── tower_spot.gd           # 塔位交互
│   ├── grid_background.gd      # 网格背景渲染
│   └── level_manager.gd        # 关卡数据加载
└── resources/data/
	├── levels.json             # 关卡/路径/塔位配置
	└── waves.json              # 波次配置（可调）
```

---

## 打开项目
1. 启动 Godot 4.x，点击 “导入”，选择 `project.godot`。
2. 或直接在资源管理器中双击 `project.godot`。
3. 打开后加载 `scenes/main.tscn` 即可开始编辑。

---

## 初始化步骤

### 1. 运行场景
1. 打开 `scenes/main.tscn` 并运行（F5）。
2. `LevelManager` 会读取 `resources/data/levels.json` 中的第一个关卡自动生成路径、塔位和网格背景，无需手动绘制。

### 2. 放置防御塔
1. 绿色半透明网格即为可放置塔位（由 JSON `tower_spots` 数组定义）。
2. 点击任一塔位，若金币足够（默认 50），系统会自动扣费并放置 `BasicTower`。

### 3. 发起波次
1. 点击顶部的 “开始下一波” 按钮。
2. 敌人将按 `resources/data/waves.json`（或关卡指定文件）的配置生成，并沿路径前进。
3. 观察塔自动选取目标并输出伤害；敌人被击败后返还金币。

---

## 配置说明

### levels.json（关卡）
- `grid`：定义列数、行数与单元尺寸（默认 16×9 × 80px），`grid_background.gd` 将据此绘制底图。
- `path`：按网格坐标列出敌人移动路线（相邻格移动）。`LevelManager` 会将其转换为 `Path2D` 的曲线点。
- `tower_spots`：可放置塔位的网格坐标，系统会自动实例化塔位并确保不与路径重叠。
- `start_gold` / `start_lives` / `wave_config`：为每关设置初始经济与波次文件，可实现多关卡切换。
- 在编辑器中选择 `Main > LevelManager`，即可通过 `level_index` 导出变量切换默认加载的关卡。

### waves.json（波次）
- 定义每一波的敌人数量、生成间隔、血量/速度/奖励倍率。
- 修改后重新运行项目即可生效；超出列表的波次会根据最后一波自动递增。

---

## 已实现内容
- **完整核心循环**：建塔 → 触发波次 → 击杀 → 结算。
- **交互式塔位**：`tower_spot.gd` 支持塔位点击、费用校验、视觉反馈。
- **可配置波次**：`game_manager.gd` 读取 JSON，按配置调整敌人的血量/速度/奖励，并追踪剩余敌人，直到波次真正清空。
- **UI 与提示**：顶部状态条显示金币/生命/波次，底部提示引导玩家完成操作。

---

## 调试与测试
- 运行项目后，查看控制台输出可了解波次流程、敌人生成与金币变化。
- 如果需要重新放置塔，重启场景即可（塔位目前不可拆除）。
- 调整 `BasicTower`、`BasicEnemy` 的导出变量即可快速调优攻击力、范围、速度等数值。
- 在提交或请求自动化帮助前，运行 `python tools/check_types.py`，保证所有新变量都已写明类型而非 `:=` 推断。

---

## 常见问题
- **没有敌人生成**：确认 `levels.json` 中的 `path` 至少包含两个相邻坐标且没有拼写错误。
- **无法放置塔**：检查金币是否 ≥50，或确认该格是否已被标记为 `tower_spots`。
- **波次无法结束**：确保路径没有闭环（敌人需进入终点），同时确认 `waves.json` 配置有效。

---

享受调试与扩展塔防玩法的过程吧！如需更详细的背景与扩展建议，请参阅 `prepare.md` 与 `plan.md`。祝开发顺利！
