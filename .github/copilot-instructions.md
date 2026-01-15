# Copilot Agent Playbook

## Project Snapshot
- Godot 4.x tower-defense demo rooted at `scenes/main.tscn`. Core systems live in `scripts/` and data in `resources/data/`.
- Gameplay loop: grid-based tower placement → JSON-driven enemy pathing → wave spawning managed by `scripts/game_manager.gd`.

## Architecture & Responsibilities
- `scenes/main.tscn`: wires `GameManager`, `GridLayer`, `Path2D`, `TowerSpots`, and `LevelManager`. Treat this scene as the single entry point when referencing nodes from scripts.
- `scripts/level_manager.gd`: loads `resources/data/levels.json`, draws the `Path2D`, spawns tower-spot scenes, injects starting gold/lives+wave file into `GameManager`. Always ensure new features respect this JSON-driven flow instead of hardcoding nodes.
- `scripts/grid_background.gd`: renders the board using colors supplied by each level. Highlight squares via `update_highlights(path_cells, tower_cells)` rather than adding extra sprites.
- `scripts/tower_spot.gd`: click-to-build interaction. When instanced dynamically, immediately call `set_cell_size()` and `set_runtime_refs()` before placing it in the scene tree.
- `scripts/game_manager.gd`: emits signals, spawns enemies (`scenes/enemy/basic_enemy.tscn`), and reads `resources/data/waves.json`. Use `configure_level()` whenever level-specific state must be reset.

## Data & Configuration Patterns
- Levels: `resources/data/levels.json` defines grid size, path coordinates, tower cells, start economy, and custom palette (`background_base`, `path_color`, etc.). Add new keys cautiously—`LevelManager` forwards only known colors to `GridLayer`.
- Waves: `resources/data/waves.json` (or a level-specific override) lists `count`, `interval`, and multipliers. Extra waves past the JSON list are procedurally scaled inside `GameManager`.
- Enemy/tower tuning: prefer exported variables inside `scripts/enemy.gd` and `scripts/tower.gd`, or scene overrides in `scenes/enemy/*.tscn` and `scenes/tower/*.tscn`.

## Workflow Tips
- Always run through the Godot editor (F5) to validate changes; there is no CLI build step.
- After editing scripts, save (`Ctrl+S`) or use `Ctrl+Shift+R` to force Godot to reload; stale scripts lead to missing tower spots.
- Observability comes from the Godot Output panel—`print()` statements already exist in `GameManager`/`LevelManager` for common scenarios.
- Before sending fixes or asking Copilot to inspect scripts, run `python tools/check_types.py` from the repo root; treat any reported `:=` declarations as blockers until the variable is explicitly typed.

## Coding Conventions
- Godot warnings are treated as errors: avoid `var foo := dict.get(...)` or `var x := clamp(...)` without types. Always declare the target type (`var config: Dictionary = ...`, `var inset: float = clamp(...)`). If the source is a `Variant`, cast with `str()`, `int()`, etc. immediately.
- Prefer dictionaries/arrays that mirror the JSON layout. When adding new JSON-driven features, extend `LevelManager` and `GridLayer` in tandem.
- All placement logic assumes towers live under `Main/Towers` and spots under `Main/TowerSpots`. Maintain these parent nodes or update `tower_spot.gd` fallback paths accordingly.
- Use soft, readable colors for grid overlays; `GridLayer` already supports `path_color`, `tower_color`, border variants, and `cell_inset`—override via JSON instead of hardcoding in scripts.

## Common Pitfalls
- Forgetting to set `loop = false` on new `PathFollow2D`-based enemies causes them to wrap around the path forever—see `scripts/enemy.gd` for the pattern.
- Tower spots require the scene `scenes/tower/tower_spot.tscn` plus runtime refs. If you add alternative tower scenes, ensure `tower_scene` is exported in `LevelManager` and propagated to every spot.
- UI root (`CanvasLayer/UI`) has `mouse_filter = Ignore` so gameplay clicks reach the board. Preserve this when editing the UI tree, or tower placement will break.

_Review these notes whenever you extend gameplay systems or add new levels. Update this file if new patterns emerge._
