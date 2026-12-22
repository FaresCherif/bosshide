---
name: cutscene
description: Write and stage BossHide's story scenes (intro, ending, any new cutscene) and the game's funny texts (success lines, boss notes, HR warnings, posters), in the tone the user wants, then turn them into CutsceneBeats with facial expressions on every line and preview them. Use when the user asks for scenario ideas, "plus drôle / plus piquant", a new or reworked intro or ending, dialogue, in-game jokes or texts, or more expressions in a scene.
---

# Story scenes and game texts

## Writing tone (from the user's corrections)

The premise, never to be lost:
- The employee wants to **do nothing**, not to use the toilets: the toilets are the only room the Boss can't see. Never make it about urinating ("L'idée est plus de ne rien faire que d'uriner"). Lean on laziness and work avoidance.
- The core fantasy is **not being seen**. The Boss suspects everything and can prove nothing ("suspicious but can't prove anything"). Never write lines where the Boss checks the toilets or meets the player on purpose.
- The Boss is toxic in a corporate way: "we're a big family", exceptional productivity, weekends included, his "children" get disowned with no severance. Smiles only when someone flatters him.

Style:
- Sharp, deadpan, corporate sarcasm ("plus piquant"). Few puns. Every line must make sense literally: "Approved by nobody" was rejected as meaningless.
- Build on the characters' personalities in the scene (the Boss's ego, the player's laziness, the colleague's enthusiasm), not on generic office jokes.
- Short lines, a beat of silence or a thought before the punchline (the player's "..." then a hesitant "Uh... synergy?").
- Don't force a parallel with another scene unless asked ("tu n'es pas obligé de faire un parallèle").
- Times and details must fit the joke's logic (the player stays in the toilets all day, so 4:59 p.m. made no sense for the last day; morning does).
- English in game. The user often rewrites a key line: keep their wording, only polish the English.

## Pitching (to avoid rounds of "trouve plus drôle")

1. Give 2 or 3 different ideas in a few lines each (situation + punchline), with your recommendation.
2. Once one is chosen, write the full dialogue as a **numbered list**, one line per beat, with who speaks, says or thinks, and the expression. The user answers line by line ("14 : What have I done.", "Pour le 7, ...").
3. Apply the changes and show only the changed lines, then ask to generate the scene.

## Staging in the game

Data: `story/cutscene_beats.gd` (`INTRO_BEATS`, `ENDING_BEATS`; actions and keys described at the top of the file, checked by `is_valid` and `tests/unit/test_cutscene_beats.gd`). Scenes: `story/intro.tscn`, `story/ending.tscn`, actors under `Acteurs` (`Joueur`, `Boss`, `Manager`, `Collegue`, `Porte`).

- **Expressions on every line by default**: the speaker gets a `frame` on `say`/`think`, the listeners a `faces` dict. The user asked for "plus d'expressions faciales" once; don't wait for it again. Available images: `PlayerLook.REACTIONS` (player), `ManagerLook` (Boss `front_left/center/right`, `front_smile`, `back`; colleague `COLLEAGUE_POSES`). A missing expression or gesture: use the `fabrique-pose` skill to add it, never edit the SVGs.
- Keep actors' facing consistent (frames keep it; `pose` with `facing_left` turns them).
- Durations: about 0.35 s per word, at least 1.2 s; a walk takes its distance over `WALK_SPEEDS`.
- Characters stand where the set makes sense (the toilet door against the end wall, desks and coworkers filling the open space).
- Run the related tests (`suite` skill, `related_tests.py`), then capture a few beats with `capture-scene` (`key:Enter wait:20 shot:beatN`) to check bubbles, faces and positions.
- Open the scene for the user: running it directly shows it like in the game:

  ```bash
  powershell -NoProfile -Command "Start-Process 'F:\informatique\Godot_v4.3-stable_mono_win64\Godot_v4.3-stable_mono_win64.exe' -ArgumentList '--path', '.', 'res://story/ending.tscn'"
  ```

  Add `'-e'` before the scene to open it in the editor instead.
- Update the story paragraph of CLAUDE.md (the beats are summarised there) and give a commit name.

## Other game texts

Success lines and boss notes (`LevelResult.SUSPICIONS`, `BOSS_NOTES`), HR warning reasons and sanctions (`HrWarning`), annual review lines, tutorial posters: same tone, same pitching. Pools drawn at random must each work alone; check their length on screen with `capture-scene` (the receipt and the memo have fixed widths).
