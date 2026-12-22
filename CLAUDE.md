# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project overview

BossHide is a simple platformer. The player must reach the end of the level without being spotted, while doing tasks and actions along the way. In the story, an employee is trying to reach the toilets without being seen by the boss.

The project uses Godot 4.3 with the GL Compatibility renderer. `Game.tscn` (`game/game.gd`) is the main scene. The installed Godot is the Mono build and `project.godot` has an assembly name, but the project has no C# code; the existing scripts are GDScript.

`ROADMAP.md` lists the milestones, planned features and open questions. Read it when the user gives a new task, and update the statuses there once a feature is done.

## Rules

- Reply to the user in French.
- Commit without asking once the related tests pass: one commit per topic, a one-line English message like the git log (`add ...`, `give ...`), under the user's name only, with no co-author or attribution line. Push, and above all tag a version (it publishes on itch.io), only when the user asks.
- Keep logic separate from the interface so each can be tested on its own:
  - Logic (rules, detection, task state) goes in classes that don't depend on the scene tree and can be tested alone.
  - Nodes only handle display and input.
  - Interface tests check that scenes instantiate and that signals are connected.
- Write at least one test for each new feature.
- Never weaken or delete a test to make it pass. If a test looks wrong, or you are stuck, stop and ask the user.
- Keep this file short: how the game works is described in `docs/`, not here.

## Cycle

The project skills in `.claude/skills/` hold the details of these steps: `suite` (the whole cycle, with `related_tests.py` to pick the tests to run), `capture-scene` (screenshots to check a screen before showing it), `cutscene` (story scenes and game texts), `fabrique-pose` (character images), `add-sfx` (sounds). `.claude/` is versioned with them, the `code-reviewer` agent and its hook; only `settings.local.json` and the two external Godot skills (installed by `npx skills` from `skills-lock.json` into `.agents/`) stay out of git.

For each new feature:

1. The user gives a task.
2. Claude enters plan mode and asks all the questions needed to define the scope and anticipate problems or contradictions with earlier rules, before writing any code.
3. Claude writes the tests, then the code, and iterates until the tests pass.
4. Claude launches the game (see Commands) and checks the logs for errors. If needed, it also simulates input or takes a screenshot. How the game feels is left to the user's manual tests.
5. Claude gives the user precise tests to run to check the feature themselves, and opens the project in the Godot editor so they can run them: `Start-Process "F:\informatique\Godot_v4.3-stable_mono_win64\Godot_v4.3-stable_mono_win64.exe" -ArgumentList "--path", ".", "-e"`.
6. Claude commits (see Rules) and gives the commit names

For bugs: only report bugs you have actually observed. Fix one by first writing a test that reproduces it; plan mode is not required.

## Game documentation

The details of the game are in `docs/`, one file per topic. **Before planning or changing a topic, read its file**; most tasks need one or two, so don't read them all. After a change, update that file (one bullet per idea, under the right heading), and this index if a file is added.

| File | Read it when the task touches |
|---|---|
| `docs/mechanics.md` | detection, working at a desk, key, post-it code, keypad, colleague's question, timer, score, what E and F do |
| `docs/levels.md` | a level scene: required nodes, adding a level, content of the 11 levels, difficulty, time limits, tutorial posters |
| `docs/level-objects.md` | look and behavior of filing cabinets, doors and dark rooms, toilet door, post-it, keypad panel |
| `docs/corridors-depth.md` | corridor 2, partitions, walls, switching lane, janitor's closet, parallax, blur, shadows, z order |
| `docs/characters.md` | sprites and animations of the player, Boss, patrol and colleague, vision cones |
| `docs/hr-whistle.md` | the HR manager, the whistle, level 11 |
| `docs/menus.md` | main menu, badge photo, level select, pause, Esc, save file, theme and `UiFx` animations |
| `docs/end-screens.md` | success receipt, HR warning, going from one level to the next, annual review |
| `docs/rewards-wheel.md` | coins, rewards wheel, rarities, outfits |
| `docs/story.md` | intro and ending scenes |
| `docs/sound-music.md` | sound effects, music, volume sliders |
| `docs/key-bindings.md` | key remapping, any text that names a key |
| `docs/release.md` | export, Windows and Web builds, itch.io deployment, releasing a version |

Always true, whatever the topic:

- Never edit the SVGs in `assets/characters/` by hand: the Fabrique (`../fabrique-collegues`) generates them. The WAVs come from `tools/make_sounds.py` and `tools/make_music.py`.
- The levels played are listed in `Game.LEVELS`; the `levels/test_*.tscn` scenes are for manual tests only and are left out of the export.
- `user://save.cfg` holds the progress, `user://settings.cfg` the volumes and keys; tests redirect both.
- Drawing is what makes the Web build lag (the browser relays each draw one by one): never `queue_redraw()` each frame for something that didn't change (guard the setter), draw several shapes with a `PolygonBatch` (`ui/polygon_batch.gd`), skip what is off screen (`DepthRules.on_screen`), and animate an alpha or a transform rather than a drawing. `tests/unit/test_redraws.gd` checks it.
- A text that names a key uses `{action}` (`{work}`, `{grab_key}`...), never a hard-coded key.

## Commands

Tests use GUT 9.4.0 (`addons/gut/`), configured by `.gutconfig.json`. It picks up `test_*.gd` files anywhere under `res://tests/`.

```powershell
# Run all tests headless, in several Godot processes at once (exit code 0 = success)
.\run_tests.ps1
# In a single process, with the whole GUT output
.\run_tests.ps1 -Jobs 1

# Run only some files of tests/unit/ (name with or without .gd), or only the tests in them whose name contains a string
.\run_tests.ps1 test_game test_level
.\run_tests.ps1 test_scene -Name instantiates
# Add -Import after adding a new class_name or addon
.\run_tests.ps1 test_new_feature -Import
```

From the bash tool: `powershell -NoProfile -ExecutionPolicy Bypass -File run_tests.ps1 test_game test_level`. A targeted run takes about 40 s (16 s of it is Godot Mono starting), the full suite about 2 min (3 min with `-Jobs 1`), more if the PC is busy.

From 16 test files on, `run_tests.ps1` splits them between half the cores, 4 processes at most (`-Jobs N` to choose), each with its own `user://` (`APPDATA` redirected to a temporary folder) so they don't erase each other's test save. It prints the GUT output of a part only if it fails, and also fails when a test file didn't run: GUT ignores an unreadable script and still exits with 0.

Don't call `gut_cmdln.gd` with `-gtest` directly: `.gutconfig.json` always adds its `dirs`, so the whole suite runs anyway (and an unknown file is silently ignored). With test files, `run_tests.ps1` passes `-gconfig=` to skip the config and gives back the pre-run hook itself (`-gpre_run_script`, so the player's save is never touched), `-gexit` and the log level; it stops with an error if a file doesn't exist (`tests/unit/test_run_tests_script.gd` checks this).

`run_tests.ps1` uses the path above unless `GODOT_BIN` is set. Use the `_console.exe` binary so that output and exit codes reach the shell.

The script runs `--import` first for the full suite (or with `-Import`) because it registers `class_name`s such as `GutTest`. When calling Godot directly after a fresh clone or after adding an addon or a new `class_name`, run this first:

```powershell
& $godot --headless --path . --import
```

To launch the game for about 2 seconds and list any errors (no output = no errors):

```powershell
& $godot --path . --quit-after 120 *>&1 | Out-String -Stream | Select-String "ERROR"
```

Always check the logs: Godot exits with code 0 even after a script error. `--quit-after` counts frames.

GitHub Actions runs the full suite on every push to `master` and on pull requests (`.github/workflows/tests.yml`, checked by `tests/unit/test_ci.gd`).

In headless tests, events sent with `Input.parse_input_event` stay buffered until something flushes them, so call `Input.flush_buffered_events()` right after; otherwise a test may pass in the full suite and fail when run alone.

## Conventions

- Tests extend `GutTest` and live in `tests/unit/`; helpers used by several tests are in `tests/support/bosshide_test.gd`, which they extend instead. The GUT pre-run hook `tests/pre_run_hook.gd` (`pre_run_script` in `.gutconfig.json`) points `SaveData.path` to `user://test_save.cfg` and deletes it, so tests never touch the player's save; `test_game.gd` deletes it before each test so every game starts at level 1. Wrap instantiated nodes in `autofree()` so they don't leak.
- Comments and assertion messages are in French, written without accents.
- In-game text is in English by default.
- `.gitattributes` normalizes text files to LF.
- `addons/gut/` is third-party code, so don't edit it. The test suite depends on it.
- `run/main_scene` in `project.godot` points to `res://Game.tscn`. `tests/unit/test_scene.gd` and `tests/unit/test_level.gd` each hold that path in their own constant, and `test_level.gd`, `test_level_02.gd` and `test_game.gd` hold the paths of the scenes they load, so update them if a scene moves.
