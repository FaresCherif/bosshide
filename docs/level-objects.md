# Level objects (cabinets, doors, goal, post-it, keypad)

## Filing cabinets

- Every intermediate desk (`level/desk.tscn`) is a grey filing cabinet with three drawers (`ui/filing_cabinet_visual.gd`, `FilingCabinetVisual`, its top at y = -20, a bit higher than the home desk), the key lying on top: working there plays the search animation and pulls out the top drawer with folders sticking out (`level/desk.gd`: `searching`, false on the home desk, and `set_in_use`, refreshed by the level each frame for the desk under the working player).

## Doors

- The key door (`level/door.tscn`) and the keypad door (`level/keypad_door.tscn`) share `level/door.gd` and are drawn by `ui/door_visual.gd` (`DoorVisual`, `style` `KEY`: a wooden "ARCHIVES" door with a knob and a keyhole; `KEYPAD`: a grey metal "STAFF ONLY" door with a keypad box on the wall to its left, whose light is red, then green once open, `DoorVisual.led_color`); an opened door, seen from the side, has no frame any more (`DoorVisual.frame_rects` paints nothing): a single thin grey line where the leaf is hinged (`hinge_line`, `HINGE_LINE_COLOR`, `OUTLINE_WIDTH`, no contour) on the concrete of its wall (`DepthWalls` `doorway_rect`, painted behind: no hole, the wall runs the whole depth), and its leaf has swung toward the viewer on the right jamb, seen at an angle and sticking out to the right (`DoorVisual.open_leaf`, `LEAF_SWING` wide, the free edge `LEAF_GROW` taller as it is closer), held by a wooden wedge, with a "KEEP THIS DOOR CLOSED" sign taped on it (door texts shrink to fit, `_draw_fitted`); it no longer blocks.
- Each door sits in a concrete partition (`Cloison`, from the door top up to y = -900), and while closed the room behind it is dark: a near-black `Cache` (`z_index` 5, over managers and decor) runs from the door frame to the right wall (`cover_until`, set by `level.gd` from `MurDroit`, `LevelBounds.door_cover_width`) down to 4 px below the floor top (hiding the managers' shoe shadows), so the floor stays visible; opening fades it out in `COVER_FADE` (0.4 s).
- Managers don't see through a closed door: `level.gd` gives every manager the level's doors (`doors`) and they only emit `body_spotted` when no closed door lies between them and the body (`level/line_of_sight.gd`, `LineOfSight`; a manager standing on a closed door is still behind it and sees nothing on the other side).
- An attracted patrol (wrong code or wrong answer) never crosses a closed door: `_attract_patrols` stops it in the dark room, half a door plus its vision length behind the first closed door on its way (`LineOfSight.attraction_stop`, `_attraction_margin`), so neither it nor its vision cone shows.

## Toilet door (goal)

- The goal is the toilet door (`Arrivee/Visuel`, an instance of `level/toilet_door.tscn`, `ui/toilet_door_visual.gd`, `ToiletDoorVisual`: WC pictogram, indicator above the door reading a green "VACANT", `sign_text`/`sign_color`); reaching it hides the player (they went in) and turns the indicator to a red "OCCUPIED" (`occupied`).

## Post-it and keypad panel

- The post-it on the wall is drawn by `ui/post_it_visual.gd` (`PostItVisual`, tilted inside `_draw` so the node keeps a zero rotation, with tape and scribbles), and its code (`PostIt/Code`) shows on a big yellow sticky note in dark Permanent Marker.
- The keypad panel (`Interface/Digicode`) is a grey metal box with a green LCD (`Saisie`) and drawn keys in a phone grid (`Touches`, `ui/keypad_keys.gd`, `KeypadKeys`: `1-9`, then `back`, `0`, `ok`), the typed key sinking for `FLASH_TIME` (`flash`, called by the level for digits, Backspace and Enter).
