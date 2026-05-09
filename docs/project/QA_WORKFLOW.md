# QA Workflow

This project uses the built-in CLI hooks in `scripts/game_root.gd` for deterministic QA and tutorial/demo verification.

## Output locations

- Screenshots: use `--qa-screenshot=...` and prefer paths under `qa_artifacts/screenshots/` for newly captured evidence.
- Tutorial/demo text summaries: written to `qa_artifacts/tutorial_logs/`.
- Tutorial assertion reports: written to `qa_artifacts/assertions/`.
- Existing runtime log mirroring stays in `runtime_logs/runtime.log` for compatibility with the current logger setup.

## Current usage guidance

1. Launch the game with the existing QA flags from `CLAUDE.md` or other project notes.
2. If you need a screenshot, pass an explicit `--qa-screenshot` path.
3. If the scripted flow writes text evidence, let the runtime write into `qa_artifacts/`.
4. Keep manual review notes or summarized reports under `qa_artifacts/reports/`.

## Notes

- `game_root.gd` writes text artifacts through a helper that creates missing parent directories automatically.
- `runtime_logs/` remains in place in this batch; moving or shrinking it is a later cleanup step.
- The current path strategy is intended for local development workflows inside the Godot project rather than exported builds.
