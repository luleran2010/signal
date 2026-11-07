# Signal — Development guidelines

Every change in this project follows these rules. A task is not done until it meets them.
Source of truth: the "Signal — Game Design & Production Plan" doc (Development guidelines section).

## Workflow and approval
- Work milestone by milestone. Nothing from a later milestone is built before the current gate is approved.
- New ideas go into a backlog, not the current milestone. Leran decides when they enter.
- Each task ends with a short report to Leran: what changed, how to try it, known issues.
- Story, game feel and visual style changes need Leran's approval; technical choices inside the agreed design do not.

## Code (GDScript)
- Static typing everywhere (`var speed: float`, typed function signatures).
  Exception: references to component nodes (Health, Hurtbox, ...) are untyped, because the
  project avoids `class_name` (global classes break when files are loaded before the editor scans them).
- Naming: `snake_case` for files, functions and variables; `PascalCase` for classes and nodes; `UPPER_CASE` for constants.
- One script per scene; keep scripts under about 300 lines, split into components when longer.
- No magic numbers: tuning values are `@export` variables or live in data resources.
- Systems talk through signals and the EventBus, not by reaching into each other's nodes.
- Autoloads only for truly global state (Localization, EventBus, GameState, SaveManager, SceneLoader, later AudioManager).
- Short doc comment (`##`) at the top of every script saying what it is for.

## Scenes and data
- Every reusable thing is its own scene (player, each enemy, pickups, checkpoints, hazards).
- Weapons, enemies, upgrades and documents are `Resource` files in `data/`, not hard-coded.
- Levels are built from shared tiles and scenes; no one-off copies of an enemy with different numbers.

## Art
- All game art uses only the Signal 32 palette (`art/palette/signal32.gpl`).
- Backgrounds, tiles, buildings and props: generated in ComfyUI, then processed by `tools/pixelate.py`.
- Characters and effects: drawn as pixels in code (`tools/art/draw_characters.py`, `tools/art/draw_effects.py`),
  using the house-style ComfyUI concepts as design reference. At 32 px tall, downscaled AI images turn to noise.
- Sizes: 16 × 16 tiles, player about 32 px tall, backgrounds 320 × 180 per layer.
- House style: ZavyChroma XL + pixel-art-xl LoRA + Hyper-SDXL 8-step LoRA.
- Every generated asset records its checkpoint, prompt and seed (saved workflow JSON).
- Raw AI output stays in `tools/art_tests/raw/` and is not committed; only processed art goes in `art/`.
- File names: `type_name_variant.png`, e.g. `enemy_ash_rat_run.png`, `bg_level01_far.png`.
- No text baked into images.

## Levels
- Levels 2 to 4 were first laid out by `tools/levels/build_act1_levels.py` (compact layout, see `level_writer.py`).
  Once a level is tuned in the Godot editor, edit the scene there; re-running the builder overwrites it.
- Dark levels set `dark` on the level root: a CanvasModulate plus a lantern on the player; lamps (`lamp.tscn`) light areas.

## Text and localization
- All player-facing text uses translation keys (`tr("HUD_LEVEL_CLEAR")`) defined in `localization/strings.json`, English first.
- Intel documents store text by key, not inline in the scene.

## Testing and quality
- Tests use their own save file (`SaveManager.save_path`), never the player's save.
- Run the game after every change; Godot output must show zero errors and zero warnings.
- Builders skip level scenes the Godot editor has saved (they may hold hand edits); `--force` overwrites.
- Levels laid out by a builder script must pass `python3 tools/levels/reach_check.py` (every intel, checkpoint, pickup and the exit reachable with the player's jump of about 39 px).
- Every milestone ends with a playtest checklist that Leran plays through.
- Target 60 fps on the Acer Swift Go 14 (Arc 140V).

## Version control
- Git commit after each finished task, with a clear message (`player: add dodge roll`).
- `.godot/`, raw AI output and exports are never committed.
- A tagged commit at each approved gate (`m0-approved`, `m1-approved`).

## Assets and licences
- Any outside asset (sound, music, font) must be CC0 or similarly free for this use, recorded in `CREDITS.md` with its source.
- Generated music follows the art rules: prompt and seed recorded (`tools/music/tracks.json`), raw output kept in `tools/music/raw/` and never committed, only the processed loops in `audio/music/`.
