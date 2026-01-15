## Godot Tower Defense Demo

基于 Godot 4.x 的轻量塔防示例项目，包含网格化战场、塔放置、波次管理与最小 UI。所有关卡均通过 JSON 配置，可快速迭代路径、塔位和数值。项目结构和实施步骤参考 `prepare.md` 与 `plan.md`。

### 玩法速览
1. 在 Godot 中打开并运行 `scenes/main.tscn`（F5）。
2. `LevelManager` 会从 `resources/data/levels.json` 中读取关卡，自动生成网格背景、固定路径和可用塔位。
3. 点击绿色塔位即可根据配置花费金币放置基础防御塔。
4. 点击 “开始下一波” 启动敌人生成；塔会自动锁定范围内最靠前的敌人。
5. 敌人被击败返还金币，抵达终点扣除生命；波次清空后可继续挑战或切换关卡。

### 已实现特性
- `grid_background.gd` 渲染 16×9（默认）网格背景，并用颜色高亮路径与可放置塔的网格。
- `level_manager.gd` 读取 `resources/data/levels.json`，根据 JSON 自动构建 Path2D、塔位、起始金币/生命，并可扩展到多关卡。
- `game_manager.gd` 动态加载每关的 `wave_config`，支持波次参数化、敌人清零检测以及金币/生命 UI 更新。
- `enemy.gd` 支持血量与奖励动态倍率，沿路径自动推进。
- `tower.gd` 自动寻找范围内进度最高的敌人，并根据导出参数调节射速/范围/伤害。
- `tower_spot.gd` 提供交互式塔位，占位检测与缺钱提示（保持静默，只阻止建造）。

### 快速开始
- 详细配置和调试指南请见 [QUICKSTART.md](QUICKSTART.md)。
- 若需要扩展更多塔或敌人类型，可复制现有场景并在 Inspector 中调整导出变量。

### 自定义
- 修改 `resources/data/levels.json` 调整关卡网格（尺寸、颜色）、敌人路径、塔位坐标、初始金币/生命与波次配置文件。
- 修改 `resources/data/waves.json` 控制每一波的敌人数量、间隔及血量/速度/奖励倍率。
- 调整 `scenes/tower/basic_tower.tscn` 与 `scripts/tower.gd` 的导出值即可快速调节成本、伤害和攻速。

### 开发检查
- 在根目录执行 `python tools/check_types.py` 可列出所有仍使用 `var foo :=` 的 GDScript 声明；若存在输出，请为这些变量补充显式类型后再提交或继续开发。

### 下一步建议
- 增加多种塔类型、投射物特效或升级系统。
- 在现有塔位约束的基础上，扩展为自由放置或炙烤格子占用系统。
- 优化美术资源和音效，补充关卡背景与 UI 动画。
