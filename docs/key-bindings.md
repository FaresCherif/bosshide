# Key bindings

## Rules and saving

- The player can remap the keys of nine actions (`move_left`, `move_right`, `move_up`, `move_down`, `work`, `grab_key`, `whistle`, `restart`, `next_level`; Esc, the quiz 1-2-3 and the keypad digits stay fixed), two slots each, a main key and a spare one.
- The rules are in `game/key_bindings.gd` (`KeyBindings`): `DEFAULTS` mirror `project.godot` (Left/Q, Right/D, Up/Z, Down/S, E, F, A, R, Enter/Kp Enter; `KEY_NONE` is an empty spare slot), `assign(action, slot, keycode, physical)` returns OK, SWAPPED (the key was in another slot, which receives the old one), RESERVED (Esc, Backspace, Delete, the digits by keycode or by physical position, so the AZERTY `&` key of the 1 is refused, as is a numpad digit with Num Lock off), DENIED (a swap would leave a main slot empty) or UNCHANGED; `clear` only empties a spare slot; `apply()` rewrites the InputMap (keycode events, like `project.godot`); the static `label(action)` and `format(text)` read the InputMap, `format` turning `{work}`, `{grab_key}`... into key names.
- They are saved in the `keys` section of `user://settings.cfg` (`KeyBindings.path`, redirected by the GUT pre-run hook and by the capture script), next to the volume, so shredding the file keeps them; `KeyBindings.save` and `SoundSettings.save` both reload the file first so neither erases the other; a wrong value keeps that action's defaults, and a file where two actions share a key gives all the defaults.
- The game loads and applies them in `_ready`.

## Remapping form

- They are changed on a memo-paper HR form, `ui/key_form.tscn` (`KeyForm`, `Interface/Touches`, over everything): "Keyboard Accommodation Request", one row per action (`Lignes/<action>/Nom`, `Touche0`, `Touche1`, drawn keycaps, `slot_button`; the 9 rows are 32 px high, 2 px apart, the sheet and the note, signature and buttons under them placed to fit them), a red marker `Note`, "Approved (reluctantly) - The Boss", "Reset to default" and "Submit" (focused).
- Clicking a slot turns it yellow, "Press a key...", and the next key pressed goes in it (`_input`, handled before the game): Esc cancels, Delete empties a spare slot, a reserved or denied key shows the note with the wrong-code buzzer (a reserved one keeps listening); every change is applied and saved at once (`bindings_changed`), and the game then calls `refresh_keys` on the `key_labels` group (`KeyHintLabel.GROUP`).
- The form opens from a fifth wall object of the menu, a beige keyboard hanging by its coiled cable under the Employee of the Month frame (`MenuPrincipal/Clavier`, `WallDeviceButton` `device = "keyboard"`, `KeyboardButton` theme variation, "Remap keys", one of `_menu_buttons()`; Down or Left from Clock in reaches it), and from a "Keyboard settings" button of the coffee break (`Pause/Boutons/Touches`, between "Change mission" and "Go home early").
- `Screen.KEYS` remembers the screen under it (`_keys_return`, menu with its buttons disabled, or pause with the level still frozen); Esc (outside listening) or Submit returns there, the focus back on the button that opened it.

## Texts that name a key

- Texts naming a key follow the bindings: `ui/key_hint_label.gd` (`KeyHintLabel`, a Label whose text is a template formatted by `KeyBindings.format`) for the "{restart}: play again" hints of `level/hud.tscn` and `ui/annual_review.tscn`, the tutorial posters (`TutorialSign`, also in the group), the keycap above the key, the `InteractionHint` labels (`{work}: ...`) and the HUD's whistle (`{whistle}: whistle`).

## Manual test scene

- `levels/test_touches.tscn` is a manual test scene, not in `Game.LEVELS`: its root script (`levels/test_touches.gd`, extends `level.gd`) applies the saved keys itself since F6 skips the game, and the player starts just left of the key's filing cabinet, with no manager, a poster naming the grab, work and restart keys and the archives door further right.
