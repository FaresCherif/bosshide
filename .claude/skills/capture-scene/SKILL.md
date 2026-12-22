---
name: capture-scene
description: Take PNG screenshots of a BossHide scene (a level, the game menu, a cutscene, an end screen), optionally after scripted input, and inspect them for visual defects before showing the user. Use after any visual change (UI, decor, sprites, bubbles, cutscene staging, camera), when the user says something "dépasse", "chevauche", "est sur les boutons", "fait vide", "on voit sous le sol", or asks to screenshot or check a screen.
---

# Capture a scene and check it

Headless runs draw nothing, so this runs Godot **with a window** for a few seconds. `capture.gd` (next to this file) loads a scene after the first frame (once the `Sfx` autoload exists), plays the steps given on the command line and writes PNGs at the game size (1152x648). It copies the player's save and volume to `user://capture_save.cfg` / `capture_settings.cfg` first: the scene starts from the same state (badge photo, unlocked levels) and the real files are never written.

## Command

Run from the project root, output in the session scratchpad (`$S`):

```bash
GODOT="/f/informatique/Godot_v4.3-stable_mono_win64/Godot_v4.3-stable_mono_win64_console.exe"
"$GODOT" --path . -s .claude/skills/capture-scene/capture.gd -- <scene> "$S/cap" <steps...> 2>&1 | grep -E "CAPTURE|ERROR|SCRIPT"
```

Steps (default `wait:30 shot:capture`):

| Step | Effect |
|---|---|
| `wait:N` | wait N frames (60 per second) |
| `hold:action:N` | hold an input action N frames (`move_left`, `move_right`, `work`, `grab_key`, `restart`, `next_level`) |
| `tap:action` | press and release an action |
| `key:NAME` | press and release a key (`Enter`, `Escape`, `E`, `F`, `1`, `Backspace`...) |
| `click:x,y` | left click at a window position |
| `set:path:prop=value` | set a property (path relative to the scene, `.` for its root; value parsed by `str_to_var`) |
| `call:path:method` | call a method with no argument |
| `shot:name` | save `<dir>/name.png` |

Recipes:
- Level, start of the level: `res://levels/level_03.tscn wait:20 shot:start`; walk: `hold:move_right:90 shot:walk`.
- Success screen: `res://levels/test_reussite.tscn wait:20 hold:move_right:40 wait:90 shot:success` (the paper unrolls for about 1.5 s).
- Colleague question: `res://levels/test_collegue.tscn wait:20 hold:move_right:30 wait:30 shot:quiz`.
- Whole game: `res://Game.tscn set:.:story_enabled=false set:.:clock_in_delay=0 wait:30 shot:menu key:Enter wait:60 shot:level1 key:Escape wait:20 shot:pause`.
- Annual review: `res://levels/test_bilan.tscn wait:240 shot:diploma`.
- Cutscene: `res://story/ending.tscn wait:240 shot:a key:Enter wait:30 shot:b` (Enter jumps to the next beat). For a beat-by-beat review, alternate `key:Enter wait:20 shot:beatN`.

Then read each PNG with the Read tool. To look at four at once, tile them (ffmpeg from `imageio-ffmpeg`, installed in the scratchpad only: `python -m pip install --quiet --target "$S/pylib" imageio-ffmpeg`):

```bash
FF=$(ls "$S"/pylib/imageio_ffmpeg/binaries/ffmpeg*.exe)
"$FF" -y -loglevel error -i a.png -i b.png -i c.png -i d.png \
  -filter_complex "[0][1][2][3]xstack=inputs=4:layout=0_0|w0_0|0_h0|w0_h0,scale=1152:-1" tile.png
```

## What to check (the user's past corrections)

- Nothing cut by the screen or its frame: stamps, labels, bubbles, the end of a text.
- Nothing on top of something it shouldn't cover: a stamp over the buttons, a bubble over a face or another bubble, the HUD over the content.
- No empty band: below the floor, an empty background ("fait vide"), a panel with nothing in it.
- Lines and trails straight and even (thought-cloud dots), shapes aligned with what they belong to (hat on hair, character at desk height, feet on the floor).
- Depth reads right: an open door must look like a passage, not a hole in a wall; things behind a closed door stay hidden.
- Characters at the right height relative to desks and doors; facing the right way.
- Interactive things are recognisable as such; decorative ones aren't confused with buttons.
- Text in the right language (English in game) and in the theme's fonts.

Fix what you find and capture again before telling the user it's ready. Say what you checked; feel and timing are left to the user's own test.
