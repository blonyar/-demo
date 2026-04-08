# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project scope

This repository is a Godot 4.6 tactics prototype for **Status Chain Tactics**. The playable game lives in `status-chain-tactics-game/`. The sibling `status-chain-tactics/` directory is design and production documentation, not runtime code.

## Common commands

Run commands from `C:/Users/36157/Desktop/创意/status-chain-tactics-game`.

### Launch the project

```bash
"C:/Users/36157/Desktop/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe" --path "C:/Users/36157/Desktop/创意/status-chain-tactics-game"
```

### Launch directly into a specific encounter

```bash
"C:/Users/36157/Desktop/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe" --path "C:/Users/36157/Desktop/创意/status-chain-tactics-game" -- --autostart-encounter=encounter_day_01
```

Useful encounter IDs currently include `encounter_day_01`, `encounter_night_01`, `encounter_day_02`, and `encounter_night_02`.

### Deterministic QA / screenshot capture

Use the built-in CLI hooks in `scripts/game_root.gd` for repeatable verification instead of a separate test runner.

```bash
"C:/Users/36157/Desktop/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe" --path "C:/Users/36157/Desktop/创意/status-chain-tactics-game" -- --autostart-encounter=encounter_day_01 --qa-screenshot="C:/Users/36157/Desktop/创意/status-chain-tactics-game/runtime_logs/day01.png"
```

```bash
"C:/Users/36157/Desktop/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe" --path "C:/Users/36157/Desktop/创意/status-chain-tactics-game" -- --autostart-encounter=encounter_day_01 --qa-force-failure --qa-screenshot="C:/Users/36157/Desktop/创意/status-chain-tactics-game/runtime_logs/day01_failure.png"
```

### Run a single tutorial/demo script path

Tutorial/demo entries are data-driven from `data/tutorial/tutorial_index.json` and can be launched through the same QA entry flow:

```bash
"C:/Users/36157/Desktop/Godot_v4.6.1-stable_win64.exe/Godot_v4.6.1-stable_win64_console.exe" --path "C:/Users/36157/Desktop/创意/status-chain-tactics-game" -- --autostart-encounter=encounter_day_01 --qa-script=task3_combo --qa-demo --qa-no-quit
```

### Logs

Runtime logs are written to both of these locations by the `DebugLogger` autoload:

- `status-chain-tactics-game/runtime_logs/runtime.log`
- Godot user log path returned by `RuntimeLog.get_log_path()`

## Architecture overview

### Boot flow

- `project.godot` sets `res://scenes/game_root.tscn` as the main scene.
- Autoload singletons:
  - `DebugLogger` / `RuntimeLog`: session logging
  - `Loc`: in-memory localization table
- `scripts/game_root.gd` is the top-level orchestrator. It switches between main menu and battle scene, parses QA CLI flags, launches encounters directly, runs scripted demo flows, captures screenshots, and optionally auto-quits.

### Main runtime split

The game is organized around two large runtime surfaces:

- `scenes/main_menu.tscn` + `scripts/ui/main_menu.gd`: front-door UI for selecting encounters and tutorial demos.
- `scenes/battle/battle_scene.tscn` + `scripts/battle/battle_controller.gd`: the actual tactics runtime.

`BattleController` is the hub. It wires together the board, UI, turn flow, status/infection systems, terrain system, AI, and input handlers, then bootstraps a battle from JSON encounter data.

### Data-driven gameplay

Gameplay content is loaded from `data/` through `scripts/data/config_loader.gd`.

The loader expects one JSON file per ID under these groups:

- `data/units/`
- `data/skills/`
- `data/statuses/`
- `data/terrains/`
- `data/maps/`
- `data/encounters/`
- `data/tutorial/`

`ConfigLoader` caches each group in memory. Most gameplay changes should be made in JSON first unless the mechanic itself changes.

### Battle scene responsibilities

`BattleController` owns battle startup, objective setup, unit spawning, undo/redo snapshots, turn transitions, victory/failure handling, and UI refresh.

Its child controllers are intentionally specialized:

- `BoardController`: grid size, tile rendering, move range search, cover calculation, intent/target overlays.
- `ActionResolver`: movement, attacks, skills, push logic, and terrain trigger application when entering cells.
- `TurnController`: current phase (`day` / `night`), current side, and turn counter signals.
- `TerrainManager`: active temporary terrain state plus on-enter trigger resolution using terrain JSON definitions.
- `StatusManager` and `InfectionSystem`: status application and infection-stack logic.
- `InputController`: player-side selection, targeting, shortcuts, and issuing actions.
- `UnitAI`: enemy intent planning and enemy actions.
- `BattleUI`: HUD, persistent help text, inspect panels, result UI, and player-facing controls.

When tracing a gameplay issue, start from `BattleController`, then follow the delegated subsystem rather than treating battle logic as one monolith.

### Units and rendering model

Units are lightweight `Node2D` scene instances (`scenes/units/unit_base.tscn`, script `scripts/units/unit.gd`). Their authoritative gameplay state is still mostly plain dictionaries plus a few runtime fields (`current_hp`, `grid_pos`, action flags, statuses). Visuals are placeholder UI primitives (`ColorRect`, `Label`) rather than final art.

### Combat model

The current prototype is built around:

- square grid movement with BFS-style move range from `BoardController`
- one action plus movement budget per turn
- data-defined attacks/skills/statuses/terrain
- terrain/status combos resolved at runtime when a unit enters a cell
- explicit day/human and night/mutant phase switching via encounter data and `TurnController`

A lot of player readability is handled through HUD text and board overlays rather than separate tutorial scenes.

### Tutorial / QA system

Tutorials are not separate handcrafted scenes. They are built from:

- `data/tutorial/tutorial_index.json` and individual tutorial entries
- main-menu tutorial buttons generated from that data
- scripted QA/demo flows in `scripts/game_root.gd`

That means tutorial work often spans both data and runtime scripting: add/update tutorial metadata in `data/tutorial/`, then implement or extend the matching scripted flow in `game_root.gd` if the tutorial needs deterministic playback.

### Localization

`Loc` is an autoload with an in-script dictionary in `scripts/localization.gd`, currently containing Chinese and English strings. UI and gameplay labels are not sourced from external locale files yet.

## Working guidance for this repo

- Prefer editing JSON in `data/` for balance/content changes and GDScript only for rules/UI/runtime behavior changes.
- For mission-start, objective, and tutorial readability work, check both the encounter JSON (`objective_description`, `failure_hint`) and the persistent help/inspect UI paths in battle code.
- For reproducible verification, prefer the CLI QA hooks over manual menu navigation.
- Design docs in `status-chain-tactics/` are useful product context, but the live implementation source of truth is `status-chain-tactics-game/`.
