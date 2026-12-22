# End screens and level chaining

## Common

- When a level ends, an end screen appears over the frozen level behind a dark veil.
- Once the level is over, another detection changes nothing.
- The first button has the focus.
- The game passes the level number and whether it is the last level with `configure()`, and the best score with `show_best()`; the texts come from `level/level_result.gd`.

## Success: the toilet paper receipt

- On success a toilet paper dispenser at the top of the screen (`ui/toilet_paper.gd`, `ToiletPaper`) carries a green "VACANT" sign and unrolls a perforated strip with a torn end, split into four sheets (`SHEET_HEIGHT`); each line is printed on it and appears when the paper reaches it (`unroll`, 0.8 s), then a green "NO EVIDENCE" stamp (`LevelResult.APPROVAL_STAMP`) falls on the third sheet and a grey boss's note fills the last one.
- The texts play a boss who suspects everything but can't prove anything: the line under "Level n complete!" and the boss's note are each drawn at random once per level from `LevelResult.SUSPICIONS` and `LevelResult.BOSS_NOTES`.
- The receipt also shows the time, the score, a rank from the score (`LevelResult.rank`: Toilet Ninja from 900, Professional Slacker from 700, Coffee Break Specialist from 500, Overworked Intern from 250, otherwise Employee of the Month) and the best score ("Best: 780", prefixed with "New best!" on the first success or when the record is beaten), the coins earned ("+45 coins", or "+22 coins (overtime, half pay)" on a level already succeeded, `show_coins`, `MessageSucces/Pieces`, just under the perforation of the third sheet, above the stamp), with the buttons "Next mission" ("Clock out" on the last level), to the right of the paper, "Redo it (half pay)" and "Mission list", and to their right the rewards wheel (`MessageSucces/Roue`, the same `WallDeviceButton` `device = "wheel"` as the menu wall, "Rewards" and the balance; Right from the buttons, Left back to Next, the focus stays on the screen): the game calls `show_wheel_offer(balance, ready)` after each success, and when a spin is affordable with outfits left (`RewardWheel.can_spin`) a pulsing red "!" badge (`Notification`, `ui/notification_badge.gd`, `NotificationBadge`) and a tilted post-it "Spin available!" (`PostIt`, `LevelResult.SPIN_AVAILABLE`) pop in on it; pressing it emits `wheel_requested` and the game goes back to the menu with the wheel screen open (`_on_level_wheel_requested`, on the last level too, skipping the ending like "Mission list").

## Game over: the HR warning

- On game over the screen is a written warning from HR (`level/hr_warning.gd`, `HrWarning`): which manager spotted the player (watching or patrolling, remembered by a second `body_spotted` connection bound to the manager), reasons ticked from the player's state (always "Not at desk", "In possession of a stolen key" if carrying the key, "Knows confidential codes" once the post-it was read), a sanction fixed per level, and the time with the wrong codes and wrong answers counted by `LevelScore`.
- A surveillance camera shot is stapled to it: the last frame drawn, cropped around the player (`ui/surveillance_shot.gd`), with a red frame on them and a green CCTV look (`ui/cctv.gdshader`); headless runs have no frame, so it shows "NO SIGNAL".
- A red "BUSTED!" stamp falls on the sheet, with the buttons "Try again" and "Mission list".

## Chaining the levels

- The game loads the levels listed in `Game.LEVELS` one at a time as a child named `Niveau`, shows "Level n/N" at the top, and keeps each level's score (`game/level_sequence.gd`, replaying a level replaces its score).
- After a success, Enter (the focused Next button, or the `next_level` action) loads the next level, unless another button has the focus, which then takes Enter (`level.gd` `_focused_button_takes`) and R replays the same one; after a game over, R replays it.

## Annual review

- After the last level, the game plays the ending, then shows the annual review (`Interface/FinDuJeu`, an instance of `ui/annual_review.tscn`, `AnnualReview`): over a wall, an "Employee of the Year" diploma (`Diplome`, drawn by `ui/annual_diploma.gd`, `AnnualDiploma`: gold frame with ornate corners hung from a nail by a cord, cream parchment with a double rule and a signature line) holding the badge photo (an `IdPhoto`), "Annual review: N points." (the total of the run), the best total ("Best: 8120", prefixed with "New record!" when beaten, `LevelSequence.record_total`), "Your reward: more work." and "- The Boss"; it pops in with the fanfare, then a red "CERTIFIED" seal is stamped.
- The texts come from `LevelResult` (`ANNUAL_*`, `annual_total_line`, `best_total_line`).
- The buttons "Play again" (focused, same as R: back to level 1) and "Mission list" (same as Esc) sit to the right of the diploma, with a hint line below.
- `levels/test_bilan.tscn` is a manual test scene, not in `Game.LEVELS`: it instantiates the game (`Jeu`) and chains the 11 levels with random scores, so pressing F6 opens the diploma directly; it saves to `user://test_bilan.cfg` (kept between runs, so the record is sometimes beaten) and restores `SaveData.path` when it leaves the tree; it turns the story scenes off.
