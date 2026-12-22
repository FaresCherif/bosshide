---
name: suite
description: Run BossHide's full feature cycle end to end (roadmap → questions → tests → code → related tests only → launch → manual test scene → open Godot on it → docs → commit), so the user never has to ask for the missing steps. Use when the user asks "quelle est la prochaine étape / la suite / tâche suivante", "fais cette étape", "passe à l'étape suivante", gives a new gameplay or interface feature, or asks to run only the relevant tests.
---

# Feature cycle ("la suite")

CLAUDE.md gives the rules; this skill is the order of operations and the steps the user had to ask for again and again ("lance godot", "mets-moi un niveau où j'arrive directement dessus", "ouvre godot sur cette scène", "donne-moi un nom de commit"). Do every step without being asked. Reply in French.

**Don't stop between steps.** Once the plan (or a list of tasks) is approved, carry it through to the end and report once. Ask only for a scope decision that is really the user's, a test that would have to be weakened or deleted, or something hard to undo (publishing, deleting, rewriting git history); group those questions. Commit without asking (Rules in CLAUDE.md); push and tag only when asked.

## 1. Pick the task

- "Quelle est la prochaine étape ?": read `ROADMAP.md`, give the next unchecked item and one or two alternatives in a few lines, with your recommendation. Wait for the user's choice.
- A task given directly: read `ROADMAP.md` anyway to find where it fits and what it touches, then the files of `docs/` for those topics (index in CLAUDE.md).

## 2. Plan mode and questions

Enter plan mode. Ask every scope question at once with AskUserQuestion (recommended option first, `(Recommandé)`), including:
- conflicts with earlier rules in CLAUDE.md, the topic's file in `docs/` or tests that would have to change (ask before changing any test: never weaken one);
- for anything visual: the look, in the game's office-satire theme (memo paper, post-its, stamps, the Boss who suspects everything);
- for any text: the tone (see the `cutscene` skill, "Writing tone").

## 3. Tests, then code

- Logic in pure classes (`RefCounted`, no scene tree), tested alone; nodes only display and read input. At least one test per feature, French comments without accents, English in-game text.
- Run **only the related tests**:

  ```bash
  python .claude/skills/suite/related_tests.py          # from git status, or pass files
  powershell -NoProfile -ExecutionPolicy Bypass -File run_tests.ps1 test_a test_b   # the command it prints
  ```

  The finder follows `res://` paths, `class_name`s, autoload names and scene instancing from the changed files up to the tests that cite them, and says when to run the whole suite (theme, `project.godot`, GUT config, more than 60% of the files). Add `-Import` after creating a `class_name`; `-Name <part>` filters by test name. Never call `gut_cmdln.gd -gtest=` directly: `.gutconfig.json` would add the whole `tests/` folder.
- Any changed file counts, even without code (`.gitignore`, workflows, `run_tests.ps1`): tests read some of them. Never skip the related tests because "no code changed".
- Helpers shared by several tests go in `tests/support/bosshide_test.gd` (a test uses them with `extends "res://tests/support/bosshide_test.gd"`), not in a copy.
- Iterate until green. If a test looks wrong, stop and ask.
- When the change is large (a new mechanic, or more than about 300 lines of game code), run the `code-reviewer` agent on the diff, then fix the bugs it confirms before handing over.

## 4. Launch and look

1. Launch the game and check the logs (no output = no errors):

   ```bash
   "/f/informatique/Godot_v4.3-stable_mono_win64/Godot_v4.3-stable_mono_win64_console.exe" --path . --quit-after 120 2>&1 | grep -E "ERROR|SCRIPT"
   ```

2. For anything visible, use the `capture-scene` skill: capture the new screen, read the PNG, fix overlaps and clipping before showing it to the user.

## 5. A scene that lands on the feature

If the feature can't be seen within a few seconds of F6 on an existing scene, add a manual test scene in `levels/` (like `test_collegue.tscn`, `test_reussite.tscn`, `test_bilan.tscn`): the player starts right before the feature, with no manager unless the feature needs one. Keep it out of `Game.LEVELS`, add it to the export exclusions (`test_export.gd` checks them), give it a small test (`test_test_*.gd`), and describe it in the topic's file in `docs/`.

## 6. Hand over

1. Open the editor **on the scene to test**, not just the project:

   ```bash
   powershell -NoProfile -Command "Start-Process 'F:\informatique\Godot_v4.3-stable_mono_win64\Godot_v4.3-stable_mono_win64.exe' -ArgumentList '--path', '.', '-e', 'res://levels/test_xxx.tscn'"
   ```

   To show a scene running directly (a cutscene, for example), leave out `-e`.
2. Give precise manual tests: which scene, F6 or F5, which keys, what should be seen and heard.
3. Update the topic's file in `docs/` (the feature, its files and classes, one bullet per idea; a new topic gets its own file and a line in the index of CLAUDE.md, which stays short) and tick the item in `ROADMAP.md`.
4. Commit (English, lower case, imperative, like the git log: `add ...`, `give ...`; no co-author line) and give the commit names. Don't push or tag unless asked.

## Bugs

No plan mode: write a test that reproduces the observed bug, see it fail, fix, run the related tests, then steps 4 and 6.
