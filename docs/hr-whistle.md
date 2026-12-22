# HR manager and whistle (level 11)

## HR manager

- Level 11 introduces the HR manager and the whistle.
- The HR (`manager/hr_manager.tscn`, `hr_manager.gd`, groups `managers` and `hr_managers`, the "Les RH" preset of the Fabrique: blond bun, glasses, grey suit, folder; `assets/characters/hr/`: `front.svg`, `idle.svg`, `walk_0..7.svg`, `ManagerLook.HR_ROOT`, `hr_paths()`, `hr_animation(front, speed)`) stands still at her post facing the camera and watches a band of `ZONE_WIDTH` (200 px) centered under her (orange `ZoneVisuelle` cone from her eyes).
- Her logic is `manager/hr_duty.gd` (`HrDuty`, pure: `POSTED`, `ATTRACTED`, `SEARCHING`, `RETURNING`): `hear(x)` sends her there from any state, walking in side view at `speed` with the patrol's 150 px forward vision (`VISION_LENGTH`, rush steps sound), then she searches `SEARCH_TIME` (3 s) looking left and right in turn every `LOOK_PERIOD` (0.75 s), starting with the side she was going, walks back to her post and faces the camera again; an orange "?" (`Question`, Permanent Marker, popped in) shows from hearing until the end of the search.
- Her `Zone` shape is `resource_local_to_scene` since she resizes it.
- She has a `lane` export like the patrol (corridor 2: mask 2, scale, tint, parallax via `set_view_x`), knows the doors and doesn't see through a closed one.

## Whistle

- The player whistles with the `whistle` action (A by default, remappable), only in a level with an HR, standing and free (not working, busy, switching lane, in the colleague's question or at the keypad), at most every `Whistle.COOLDOWN` (5 s), and stays still `Whistle.FREEZE` (1 s) (`level/whistle.gd`, `Whistle`, pure: `can_whistle`, `start`, `update`, `is_frozen`, `cooldown_ratio`, static `hears(listener_x, player_x, closed_doors_x)`: within `RADIUS`, 450 px horizontally, and no closed door between).
- `level.gd` `_try_whistle` sets the player busy for the freeze (no other input meanwhile, except restart and next), plays `SoundBank.WHISTLE`, rising notes above the head (`Player/NotesSifflet`, `ui/whistle_notes.gd`, `WhistleNotes`) and a flattened ring on the floor growing to the radius (`OndeSifflet`, `ui/whistle_wave.gd`, `WhistleWave`), and sends every HR who hears it (`SoundBank.HR_HEARS`, a hummed "hm?") to the player's x, kept in her own corridor 2 portion for a corridor 2 HR (`_hr_target`, `LaneRules.clamp_to_span`).
- The HUD shows `IndicateurSifflet` (a `KeyHintLabel` "{whistle}: whistle" with a drawn referee whistle, `ui/whistle_icon.gd`, `WhistleIcon`, whose arc fills with `cooldown_ratio`) only in levels with an HR, hidden on the end screens.

## In the game and in the tests

- Spotted by an HR, the HR warning ticks "HR (in person)" (`HrWarning.Spotter.HR`; the line only appears in levels with an HR, `spotted_by(spotter, with_hr)`).
- In level 11, an HR in corridor 1 stands before the keypad door with a corridor 2 opening inside her band (whistle from corridor 2, then come down behind her back) and a corridor 2 HR (`ManagerRHFond`) guards the janitor's closet (whistle from corridor 1 to lure her away).
- `tests/unit/test_levels.gd` (`EXPECTED` field `hr`) counts them apart from the Bosses, treats an HR's band like a zone that must not overlap another manager's, and checks that each HR has a corridor 2 opening outside her band, within whistle range, in her portion.
- `levels/test_sifflet.tscn` is a manual test scene, not in `Game.LEVELS` (root script `levels/test_touches.gd`, `tests/unit/test_test_sifflet.gd`): the player starts 430 px from a posted HR, a filing cabinet just behind them, and a poster names the whistle and work keys.
