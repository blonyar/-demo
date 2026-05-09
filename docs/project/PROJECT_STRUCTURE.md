# Project Structure

This runtime project lives in `status-chain-tactics-game/` and is the implementation source of truth.

## Core runtime directories

- `art/` - placeholder and future visual assets used by the Godot project.
- `audio/` - audio assets and future sound content.
- `data/` - JSON gameplay data for encounters, units, skills, statuses, terrains, maps, and tutorials.
- `scenes/` - Godot scenes for the menu, battle runtime, and units.
- `scripts/` - GDScript runtime logic.

## Runtime outputs and QA artifacts

- `runtime_logs/` - runtime log mirror and any existing screenshot-based verification flow kept for compatibility.
- `qa_artifacts/screenshots/` - preferred home for curated QA screenshots going forward.
- `qa_artifacts/reports/` - preferred home for QA reports and manual verification notes.
- `qa_artifacts/assertions/` - deterministic tutorial assertion outputs written by `scripts/game_root.gd`.
- `qa_artifacts/tutorial_logs/` - text summaries emitted by scripted QA/demo flows.

## Local project documentation

- `docs/project/` - project-local process notes such as structure conventions and QA workflow guidance.

## Current cleanup boundary

This batch does **not** move `runtime_logs/`, `data/tutorial/`, or other gameplay data folders. It only establishes a clearer home for QA-owned artifacts so later cleanup can happen without mixing runtime logs, screenshots, and text evidence.
