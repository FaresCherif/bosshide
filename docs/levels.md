# Levels: structure, content, difficulty

## Structure of a level scene

- Each level is its own scene in `levels/` using `level/level.gd`, which emits `succeeded(score)`, `restart_requested`, `next_requested`, `menu_requested` and `pause_requested` for the game.
- A level must contain `Player`, `Arrivee` (goal) and `Interface` (an instance of `level/hud.tscn`, which holds the messages, timer and panels).
- In `_ready`, `level.gd` adds an open-space backdrop behind every level that has no `Decor` node (`level/office_backdrop.tscn`: a `ParallaxBackground` whose layer scrolls at half speed and repeats a 1200 px tile drawn by `level/office_backdrop.gd`, `OfficeBackdrop`: a tiled false ceiling down to y = -480 (`CEILING_Y`), wall, ceiling neons, windows with sky and buildings, "SYNERGY" and falling "Q4 GOALS" posters, a clock, low partitions, a plant, skirting and carpet, in dark muted colors so the gameplay rectangles stand out).
- It also adds the player's own desk under their starting point when the level has no `BureauPerso` (`level/home_desk.tscn`, a real desk in the `desks` group, drawn by `ui/home_desk_visual.gd` with a screen, a TODO pile, a mug, a "YOU" plate and the badge photo, which `set_employee_icon()` updates), placed just before `Player` so the player is drawn in front.
- Desks and managers are found by group (`desks`, `managers`, `patrolling_managers`, set in their scenes), so a level can hold any number of them.
- The key and door (`Cle`, `Porte`), post-it and keypad door (`PostIt`, `PorteDigicode`), colleague (`Collegue`) and janitor's keys and closet (`CleConcierge`, `Placard`) are optional, with at most one of each per level; corridor 2s are found by group.
- To add a level, create a scene in `levels/` with those nodes and add its path to `Game.LEVELS`; `tests/unit/test_levels.gd` checks every listed level.

## Content of the 11 levels

- The game has 11 levels (`levels/level_01.tscn` to `level_11.tscn`), longer and harder one after the other, each introducing one mechanic: 1 one watching manager, 2 two watching managers out of sync (half a sweep apart), 3 key and door, 4 two patrolling managers and no watching manager, the second round faster (170 px/s), 5 post-it and keypad, 6 colleague, 7 a fast watching manager with a patrol and key/door, 8 two watching managers, a patrol, keypad and colleague, 9 and 10 everything with a time limit (10 adds a second, faster patrol), 11 the HR (see `docs/hr-whistle.md`) on top of everything of level 10, with a time limit.
- In every level, the managers' watched areas don't overlap (a watching manager's zone, a patrol's limits plus its vision), and every watching manager never turns away and sweeps left-center-right-center in a loop (`back_duration` 0) above a single desk in the middle of their zone, which holds the key when the level has one.
- `tests/unit/test_levels.gd` holds the expected content of each level (`EXPECTED`) and checks those two rules, every patrol a desk between its limits, the doors, key and post-it in order on the way, and that the levels get longer.

## Difficulty

- The difficulty curve is checked in theory (`level/difficulty_estimate.gd`, `DifficultyEstimate`, pure, on a Dictionary read from the scene by `level/level_layout.gd`, `LevelLayout.read`, which only counts the mandatory path: the Bosses, and the corridor 1 patrols and HR): `expert_time` adds the walk at `PlayerMovement.DEFAULT_SPEED`, the interactions (`KEY_TIME`, `DOOR_TIME`, `POST_IT_TIME`, `KEYPAD_TIME`, `QUIZ_TIME`), half the cycle of each Boss, half the round trip of each patrol and the luring of each HR (`hr_wait`); `par_time` and `time_limit_for(layout, factor)` round it up to 5 s; `index` weighs Bosses (by speed), patrols (by speed), HR, key, code, colleague, length and the time pressure (`*_WEIGHT`); `saw_tooth_faults(indices, intro_levels)` lists the levels out of a saw-tooth curve (each level above the one two before, a level that introduces no mechanic above the previous one, the last the hardest).
- `test_levels.gd` checks that each level's `par_time` is its estimate, that the timed levels' limits are the estimate times a margin that tightens (`EXPECTED` field `time_factor`: 2.0, 1.75, 1.5) and that the indices follow the saw-tooth with `INTRO_LEVELS` (3, 4, 5, 6, 11); it prints the table (level, expert time, par, limit, index) with `gut.p`.

## Tuning

- Managers are tuned per level with exports: `facing_duration`, `back_duration`, `sector_duration` and `start_offset` (time already spent in the cycle, so that two watching managers of a level are out of sync; keep `facing_duration` at 5 x `sector_duration` so the scan covers its five steps; a `back_duration` of 0 makes the manager never turn away and sweep left, center, right, center in a loop, stopping 1 s on each side (`ManagerWatch.SWEEP_ORDER`, `SIDE_PAUSE`, `facing_duration` is then ignored), the cone and the detection sliding along) on `manager/manager.gd`, and `speed` on `manager/patrolling_manager.gd`; the defaults are the constants of `ManagerWatch` and `ManagerPatrol`.
- A level can have a time limit (`time_limit` export on `level.gd`, 0 = none, used by levels 9 to 11, 70 s each, from `DifficultyEstimate.time_limit_for`): the timer then counts down (`LevelScore.chrono_seconds`) and turns red in the last 10 seconds (`LevelScore.TIME_WARNING`); when it reaches zero the level fails even if the player is working, and the HR warning reads "Shift over, still not at desk." instead of "Spotted by", stamped "TOO LATE!" (`HrWarning.Spotter.TIME_UP`, `HrWarning.stamp_text`).
- A level can hold tutorial posters (`level/tutorial_sign.tscn`, `TutorialSign`, with a `text` export): a sheet taped on the wall above the heads, written in Permanent Marker, purely decorative; levels 1, 3, 4, 5, 6, 9 and 11 have one next to their new mechanic.
- A poster's `text` can name a key with `{action}` (`{work}`, `{grab_key}`...), shown as the key the player bound (`TutorialSign.displayed_text()`).

## Manual test scenes

- `levels/test_collegue.tscn` is a manual test scene, not in `Game.LEVELS`: the player starts right before the colleague with no manager, so opening it and pressing F6 shows the question after one step to the right.
- `levels/test_reussite.tscn` is another manual test scene, not in `Game.LEVELS`: the player starts just before the goal with no manager, so pressing F6 and one step to the right shows the success screen.
