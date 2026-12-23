# Core mechanics

## Test scene and camera

- This file describes the mechanics through their test scene (`levels/test_mecaniques.tscn`, the former level 1, not in `Game.LEVELS`, tested by `tests/unit/test_level.gd`): a level with the player (`player/`), a manager (`manager/`), two walls, a visual floor and a goal zone.
- The player starts at the left edge, only moves left and right for now, and the camera follows it.
- The two concrete-grey walls (`MurGauche`, `MurDroit`) are the ends of the building: `level.gd` zooms the player camera by `LevelBounds.CAMERA_ZOOM` (1.5, so the screen shows 768x432 of the level; the tutorial posters, up to y = -300, still fit) and sets its `limit_left` and `limit_right` to their outer edges, and `limit_bottom` at the bottom of the floor (`Sol`), so nothing shows below it (`level/level_bounds.gd`, `LevelBounds`), so the camera never shows past them, the player starts on the left of the screen and the floor sits near the bottom of the screen.
- The wall visuals go up to y = -900 to cover the whole screen height.
- Reaching the goal zone near the right wall shows the success screen and freezes the player.

## Managers and desks

- The manager stands in the background in the middle of the level and alternates 10 seconds facing the camera and 5 seconds turned away.
- While facing, they scan the three thirds of the zone around them, 2 seconds each, in the order left, center, right, center, left; being in the watched third shows the game over screen, with the same freeze and restart.
- Their vision cone shows the watched third.
- Two desks (filing cabinets) sit inside that zone: pressing E on one puts the player in a working state where they stay still and the manager can't spot them; pressing E again or a fresh press of a move key ends it.
- A second, patrolling manager walks back and forth across the same zone and spots the player in a short area in front of it (shown by a purple vision cone from its eyes, `ZoneVisuelle`, a `VisionCone`), unless the player is working.

## What E and F do

- In a level, `level/interaction_hint.gd` (`InteractionHint`) decides what E does from what is in reach (keypad, post-it, door, desk, in that priority) and `_press_work` uses it; the key is taken with F instead (`grab_key` action, `InteractionHint.can_grab_key`, even while searching the cabinet it lies on), and a drawn F keycap (`Cle/Touche`, `InteractionHint.grab_key_label()`, the name of the key bound to `grab_key`, F by default, the keycap widening and staying centered for a longer name) pops in above the key only while the player can grab it; likewise a drawn keycap of the `work` key (`Porte/Touche`, `PorteDigicode/Touche`, E by default) pops in above a door only while E acts on it, opening the key door with the key or typing at the keypad (`InteractionHint.door_prompt`, `level.gd` `_refresh_door_prompts`); otherwise levels show no interaction hint.

## Key and locked door

- A key sits on the left desk: a brass key with an "ARCHIVES" cardboard tag lying on the filing cabinet (`ui/key_visual.gd`, `KeyVisual`, drawn in a `BASE_SIZE` frame scaled to the control, with a glint every `GLINT_PERIOD` drawn without moving the key).
- Pressing F there picks it up without changing whether the player works (E on that cabinet searches it like any other): a copy of the key (`Interface/CleEnVol`) flies from the cabinet to the HUD indicator in `KEY_FLIGHT_DURATION`, where the icon (`IndicateurCle/Icone`, a `KeyVisual` without glint) pops in, and "Key borrowed. Totally allowed." (`LevelResult.KEY_TAKEN`, node `TexteCle`) rises above the player's head and fades in `KEY_TEXT_DURATION`; the "Archives Key" indicator shows while the player carries it.
- A locked door between the managers' zone and the goal blocks the way; pressing E against it with the key opens it (the door is drawn open, no longer blocks, and the key is used up).

## Post-it and keypad

- Before the managers' zone, a post-it near the start shows a random 4-digit code while the player stands in front of it after pressing E, and a second door has a keypad: E against it opens a panel where the player types the code (top-row or numpad digits, both read by physical position: the numpad keycode is a plain digit in a browser and Home, End... with Num Lock off; Backspace erases, Enter confirms, Esc or E closes).
- The player can't move while the panel is open, but the game keeps running.
- The right code opens the door; a wrong one costs 100 points, shows "Wrong code" and attracts the patrolling manager, who walks to the keypad even outside their limits (but stops in the dark room behind a closed door), waits 3 seconds and goes back to patrolling.

## Colleague's question

- Just inside the zone, a colleague stops the player the first time they walk into them and asks a random office multiple-choice question (`level/quiz_questions.gd`), answered with 1, 2 or 3.
- The question shows in a speech bubble above the colleague (with "Answer with 1, 2 or 3" in its corner) and the three answers in one thought cloud above and left of the player, lifted above the head; each answer is a row with a drawn keyboard key (`Touche1..3`, the label `Choix<i>` holds only the answer text) and dashed separators (`ui/dashed_line.gd`) between rows (`ui/speech_bubble.gd`, `SpeechBubble`: `place` puts a bubble above a head and keeps it on screen, `avoid` moves the cloud beside the speech bubble when they would overlap; the cloud has no dots of its own, and a `ThoughtTrail` (`ui/thought_trail.gd`) draws evenly spaced dots growing in a straight line from the player's head up to the cloud), over a light veil so the level stays visible.
- While the question is shown the player can't move and neither manager can spot them.
- A wrong answer costs 100 points and makes the patrolling manager rush to the colleague at twice their speed.
- After an answer, a short reaction (`level/quiz_reaction.gd`, `QuizReaction`, 1.2 s) shows the chosen row in green with a hop of the cloud, or in red and struck through (`Rature<i>`) with a shake, and fades the other rows; the player is freed as soon as they answer (no longer protected, and can move and be spotted while the reaction is shown), then the bubbles close; the colleague no longer blocks.

## Timer and score

- A timer in the top right runs from the start of the level and stops at the goal or on game over; reaching the goal shows the time and a score of 1000 minus 10 points per second beyond the level's reference time (`par_time` export on `level.gd`, 0 by default so the test scenes count every second; each level's is `DifficultyEstimate.par_time`, shown nowhere; `LevelScore.score(par)`) and minus the penalties (never below 0), and a game over shows no score.
