# Copilot Agent Playbook

## Project Snapshot
- **Godot 4.5.1** 3D tower-defense demo rooted at `scenes/main_3d.tscn`. Core 3D systems live in `scripts/three_d/` and data in `resources/data/`.
- Gameplay loop: 3D grid-based tower placement → JSON-driven `Path3D` enemy pathing → wave spawning managed by `scripts/three_d/game_manager_3d.gd`.
- Fixed 45° isometric camera view with procedurally generated 3D terrain tiles.

## Architecture & Responsibilities
- `scenes/main_3d.tscn`: wires `GameManager3D`, `LevelManager3D`, `TowerPlacement3D`, `Path3D`, `Towers`, `GridRoot`, and `CameraRig`. Treat this scene as the single entry point when referencing nodes from scripts.
- `scripts/three_d/level_manager_3d.gd`: loads `resources/data/levels.json`, builds `Path3D` from coordinates, spawns 3D grid tiles with `MeshInstance3D`, injects starting gold/lives into `GameManager3D`. Always ensure new features respect this JSON-driven flow instead of hardcoding nodes.
- `scripts/three_d/game_manager_3d.gd`: emits signals (`gold_changed`, `lives_changed`, `wave_started`, `wave_cleared`, `game_over`), spawns enemies (`scenes/enemy/basic_enemy_3d.tscn`), and reads `resources/data/waves.json`. Use `configure_level()` whenever level-specific state must be reset.
- `scripts/three_d/tower_3d.gd`: base tower class with `describe_tower()` API for UI display. Contains attack logic, targeting via `Area3D`, and `BeamProjectile` inner class for visual feedback.
- `scripts/three_d/enemy_3d.gd`: `PathFollow3D`-based enemy movement. Uses `set_meta("path_progress", ...)` for tower targeting priority. Health bar via `SubViewport`.
- `scripts/three_d/tower_palette_3d.gd`: right-side UI panel for tower selection. Dynamically builds buttons from `tower_scenes` array, emits `tower_selected(scene)` signal.
- `scripts/three_d/tower_placement_3d.gd`: handles mouse raycasting to ground plane, preview mesh display, and tower instantiation on valid grid cells.

## Data & Configuration Patterns
- Levels: `resources/data/levels.json` defines grid size, path coordinates (converted to 3D Vector3), tower cells, start economy, and custom palette. Add new keys cautiously—`LevelManager3D` forwards only known properties.
- Waves: `resources/data/waves.json` (or a level-specific override) lists `count`, `interval`, and multipliers. Extra waves past the JSON list are procedurally scaled inside `GameManager3D`.
- Enemy/tower tuning: prefer exported variables inside `scripts/three_d/enemy_3d.gd` and `scripts/three_d/tower_3d.gd`, or scene overrides in `scenes/enemy/*.tscn` and `scenes/tower/*.tscn`.

## 3D-Specific Patterns
- All 3D meshes use procedural generation: `CylinderMesh` (with `top_radius`/`bottom_radius` for Godot 4.x), `SphereMesh`, `BoxMesh`.
- Camera: `Camera3D` under `CameraRig` node, positioned at 45° angle looking down at grid center.
- Ground plane raycasting uses `PhysicsDirectSpaceState3D.intersect_ray()` with collision mask for placement detection.
- Tower targeting: enemies store path progress in metadata; towers prioritize enemies closest to path end.

## Workflow Tips
- Always run through the Godot editor (F5) to validate changes; there is no CLI build step.
- After editing scripts, save (`Ctrl+S`) or use `Ctrl+Shift+R` to force Godot to reload; stale scripts cause unexpected behavior.
- Observability comes from the Godot Output panel—`print()` statements already exist in `GameManager3D`/`LevelManager3D` for common scenarios.
- Before sending fixes or asking Copilot to inspect scripts, run `python tools/check_types.py` from the repo root; treat any reported `:=` declarations as blockers until the variable is explicitly typed.

## Coding Conventions
- Godot warnings are treated as errors: avoid `var foo := dict.get(...)` or `var x := clamp(...)` without types. Always declare the target type (`var config: Dictionary = ...`, `var inset: float = clamp(...)`). If the source is a `Variant`, cast with `str()`, `int()`, etc. immediately.
- Use `top_radius`/`bottom_radius` for `CylinderMesh` (not `radius` which was deprecated).
- Prefer `HORIZONTAL_ALIGNMENT_LEFT` over `Button.TEXT_ALIGNMENT_LEFT` for button text alignment.
- Prefer dictionaries/arrays that mirror the JSON layout. When adding new JSON-driven features, extend `LevelManager3D` accordingly.
- All placement logic assumes towers live under `Main/Towers`. Maintain this parent node structure.
- UI lives under `CanvasLayer/UI` with `mouse_filter = Ignore` on the root Control so 3D raycasting works for placement.

## Common Pitfalls
- Forgetting to set `loop = false` on `PathFollow3D`-based enemies causes them to wrap around the path forever—see `scripts/three_d/enemy_3d.gd` for the pattern.
- `preload()` fails at parse time if resource doesn't exist yet. Use runtime loading: `var scene: PackedScene = load(path) as PackedScene`.
- C-style ternary `a ? b : c` is invalid in GDScript; use `b if a else c`.
- Node paths in `@onready` must match the actual scene hierarchy exactly—verify after any scene restructuring.
- UI panels using anchor presets: `anchors_preset = 0` with manual anchor values is more reliable than preset constants which vary by Godot version.

## Scene Structure Reference
```
Main (Node3D)
├── WorldEnvironment
├── DirectionalLight3D
├── CameraRig (Node3D)
│   └── GameCamera (Camera3D)
├── GridRoot (Node3D) — procedural grid tiles
├── Path3D — enemy movement path
├── Towers (Node3D) — placed tower instances
├── GameManager3D (Node)
├── LevelManager3D (Node)
├── TowerPlacement3D (Node3D)
└── CanvasLayer
    └── UI (Control, mouse_filter=Ignore)
        ├── HUDTop (HBoxContainer)
        ├── HintCard (Panel)
        └── TowerPalette (Panel) — tower selection UI
```

_Review these notes whenever you extend gameplay systems or add new levels. Update this file if new patterns emerge._
