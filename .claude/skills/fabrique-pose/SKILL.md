---
name: fabrique-pose
description: Add or fix a character image for BossHide (a new expression, gesture, reaction, animation frame or look) through the Fabrique à collègues tool and its export, then wire it into PlayerLook or ManagerLook. Use when a cutscene or level needs a pose that doesn't exist, when an animation looks wrong ("on dirait qu'il danse"), when a character is at the wrong size or height, or when the user asks for a new character look.
---

# A new character image for BossHide

All character images come from the Fabrique à collègues (`f:\informatique\dev\godot\fabrique-collegues`, its own CLAUDE.md and README: read them). **Never edit the SVGs in `assets/characters/` by hand**: the export overwrites them.

## Where things are

| Need | Fabrique (`src/`) | BossHide |
|---|---|---|
| Player reaction (cutscenes) | `PLAYER_REACTIONS` in `bosshide.js` | `PlayerLook.REACTIONS` (`player/player_look.gd`) |
| Player animation frames | `playerFrames`, `TYPE_POSE`/`TYPE_ELBOW`, `SEARCH_*` in `render.js` | `PlayerLook.FPS`, frame counts |
| Boss images | `bossFrames`, `BOSS_LOOK` | `ManagerLook` paths |
| Patrolling manager | `managerFrames` | `ManagerLook` |
| HR (posted manager) | `hrFrames` (`front`, `idle`, `walk_*`) | `ManagerLook.hr_paths` |
| Colleague pose | `COLLEAGUE_POSES` | `ManagerLook.COLLEAGUE_POSES` |
| A new expression | `EXPR` in `data.js` | — |
| Badge looks (player) | `BADGE_LOOKS` in `presets.js` (follows `EmployeeProfile.ICONS`) | `game/employee_profile.gd` |
| Cast specs | `BOSSHIDE_CAST` in `presets.js` | — |

## Steps

1. In the Fabrique: add the pose, expression or frames, with a test (`npm test`, `node --test`), then `npm run build` (regenerates `index.html`, never edited by hand).
2. Export: `node export-bosshide.js` from the Fabrique folder (writes `../bosshide/assets/characters/`, removes stale SVGs).
3. In BossHide: add the name to the matching constant (`PlayerLook.REACTIONS`, `ManagerLook.COLLEAGUE_POSES`...), use it, and reimport: `run_tests.ps1 <tests> -Import` or `godot --headless --path . --import`.
4. Run the related tests (`suite` skill): `test_player_look`, `test_manager_look`, `test_cutscene_beats`...
5. Look at it in place with `capture-scene` (a cutscene beat, the level), not only in the Fabrique.

## Lessons from earlier rounds

- Typing seen from the back looked like dancing until the hands were hidden in front of the torso and the elbows moved in turn with small moves; searching uses larger opposite elbow moves and a head tilt. Any new "busy" animation: small, asymmetric, hands mostly hidden.
- Side view details the user caught: mouth shape, nose too high or big, a line between face and nose, the badge object, hats and headsets misaligned with big haircuts (spiky), long hair cut off under a toque, the shaved cut. Check the side view of any new item or haircut.
- Scale: images are exported at 0.84 (`PLAYER_SCALE`, `PlayerLook.TEXTURE_SCALE`) and shown at 0.56 (`WORLD_SCALE`) so one image pixel is one screen pixel; feet at the bottom of the 32x90 collision. "Tout est trop petit" and "met le joueur à bonne hauteur par rapport au bureau" came from breaking this: a desk top must reach the player's waist.
- Godot's SVG importer ignores `rgba()` fills: use a hex colour and `fill-opacity` (glasses lenses rendered black otherwise).
- A new character or look (the Boss for sketches, a new badge look): propose its spec to the user before exporting.
