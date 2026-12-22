# Menus, save and interface theme

## Main menu

- The game opens on a main menu drawn as an employee ID badge hanging from a lanyard on an office wall (`MenuPrincipal/Decor`: a clock showing the PC time, `ui/office_clock.gd`; an "Employee of the Month" frame with the boss, "The Boss (again)"; a dark "TEAMWORK" poster; a "TOILETS ->" sign taped "OUT OF ORDER DURING WORK HOURS"; skirting board and carpet), the badge and swinging slowly (`UiFx.swing` around the top of the cord, `Game.BADGE_PIVOT`): company header with a status light, an ID photo (`ui/id_photo.gd`), the "BossHide" title, employee details and a barcode (`ui/barcode.gd`), then the slogan and a row of buttons drawn as objects fixed to the wall (`ui/wall_device_button.gd`, `WallDeviceButton`, with the `TimeClockButton`, `ClipboardButton`, `ShredderButton` and `AlarmButton` theme variations; the script only draws the details above the text, since a script `_draw` paints over the button text): a time clock "Clock in" which starts level 1, a clipboard "Pick a mission" for the level select, a shredder "Shred my file" that erases the progress, and a red "BREAK GLASS" box "Resign" to quit, hidden in the Web build since a browser tab can't be closed (`Game.can_quit`).
- The shredder opens a confirmation over the menu (`ConfirmationBroyage`, "Shred your employee file?", the menu buttons disabled like with the photo picker): "Keep it" (focused) or Esc cancels, "Shred it" deletes the save file and resets the unlocked levels, best scores, best annual total, badge photo, coins and won outfits.
- "Clock in" turns the light green, stamps a green "ACCESS GRANTED" on the badge and disables the buttons, then after `clock_in_delay` seconds (0.5 by default; the game tests set it to 0) plays the intro, then starts level 1; going back to the menu resets the badge.
- Menus work with the arrow keys and Enter or the mouse.
- In the menu, the badge photo and the wall objects are `GlowButton`s (`ui/glow_button.gd`): a yellow halo pulses softly at rest and lights up on hover (drawn once in its own internal node, `halo`, only its transparency changes), with a hand cursor; the time clock light blinks and "Click to change ^" sits under the photo, while the decorative wall objects stay still.

## Badge photo picker

- Clicking the badge photo (a flat `BoutonPhoto` over it, also reachable with Up from the menu buttons) opens "Pick your ID photo", a grid of 14 post-its in two rows of 7 drawn by `IdPhoto` (ten employee types and four office objects, listed in `game/employee_profile.gd`), with a note "Locked outfits are won at the Rewards wheel."; only the outfits the player owns can be worn: the others stay reachable with the keyboard but look like a faded post-it, their photo darkened under a centered red "LOCKED" stamp (`_refresh_picker`); each post-it but The Classic's has a band in its rarity's color with the rarity's name at the top (`Rarete`, `_new_rarity_band`), and picking one plays the wrong-code buzzer, shakes the stamp and turns the note red ("Middle Manager is locked. Win it at the Rewards wheel."); the names are clipped with an ellipsis to stay on their post-it; picking one changes the badge photo, Esc or "Keep this one" cancels, and the menu buttons are disabled while it is open.
- The choice is saved (`EmployeeProfile`), and the game passes it to each level with `set_employee_icon()`, which staples it as an ID photo on the HR warning.

## Level select

- The level select screen ("Today's missions") has one button per level plus "Back to lobby" (Esc also goes back); a locked level reads "(locked by HR)"; only unlocked levels are playable, level 1 at first, and succeeding at level N unlocks N+1.
- A level already succeeded shows its best score under its name ("Best: 780"); replaying worse keeps the best, while the end screen total still adds up the latest score of each level.
- The level select screen is a cork board (`ui/cork_board.gd`, `CorkBoard`) where each level is a ruled yellow post-it (`StickyButton` variation, drawn by the scripted StyleBox `ui/ruled_sticky_style.gd`, `RuledStickyStyle`) pinned by its top-left corner (`ui/push_pin.gd`, `PushPin`) and tilted by a fixed angle (`Game.TILTS`); the grid resets rotation when it sorts, so the game re-applies the tilts on its `sort_children` signal.
- A locked level is a faded post-it with a small red "LOCKED" stamp.

## Save file

- The unlocked levels, the best score of each level, the best annual review total, the badge icon, the owned outfits and the coins (`profile/owned`, `profile/coins`; an older save without `owned` keeps its chosen photo as owned) are saved in `user://save.cfg` (`game/save_data.gd`, `SaveData`, a `ConfigFile`; the scores of the current run and the annual review total are not): the game loads it in `_ready` and saves after each success and each photo choice.
- A missing or unreadable file gives the defaults, and wrong values are ignored one by one (`LevelSequence.restore`, `EmployeeProfile.select`); a level with a best score unlocks the next one.

## Pause and Esc

- Esc during a level pauses it: the level stays loaded but is disabled (`PROCESS_MODE_DISABLED`, so the player, managers and timer freeze) and a "Coffee break" menu offers "Back to work" (or Esc again), "Change mission" (level select) and "Go home early" (main menu), the last two abandoning the level; the restart key (R by default) restarts the mission from the pause with the cup sound (`_restart_from_pause`), as a hint line at the bottom of the sheet says (`Pause/Aide`, a `KeyHintLabel`: "{restart}: redo the mission - Esc: back to work").
- Esc on a level's end screen, or on the end screen of the game, returns to the level select screen.
- Esc closes the keypad panel and is ignored during the colleague's question.
- The level marks Esc as handled so the game doesn't process the same press again.

## Theme and animations

- The whole interface uses one theme, `ui/theme.tres`, set as `gui/theme/custom` in `project.godot`: sarcastic office look with yellow post-it buttons (red marker outline on focus), memo-paper panels, Patrick Hand as the default font and Permanent Marker for titles (`assets/fonts/`, with their licenses).
- Labels shown over the level use the `HudLabel` variation (white with an outline); `TitleLabel`, `StampLabel` and `VacantLabel` are the other variations.
- `ui/ui_fx.gd` (`UiFx`) holds the Tween animations (`pop_in`, `stamp`, `shake`, `wobble`); don't use them on a Container's child, which resets scale and rotation.
- The game over warning is a beige memo signed "- The Boss".
- Interface tests that check the layout put the scene in a `SubViewport` at the game size, because the headless window is tiny.
