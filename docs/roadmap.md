# The Long Hard Road — Roadmap

This document tracks all work and the latest gap analysis. Completed milestones
0-18 and post-release items are verified with `make check` (257 tests, 0
orphans, 100% script/function/fuzz/Python coverage, plus runtime GDScript line
and branch coverage).

## Status

- **100% of roadmap items (Milestones 0-18) are complete and verified.**
- Zero remaining unchecked items.

## Completed Final Items

- [x] **Android/iOS mobile ports (Milestone 15):**
  - Added hardened `Android` (`preset.4`, arm64-v8a APK) and `iOS` (`preset.5`,
    arm64 IPA) export presets in `export_presets.cfg` plus `make build-android`
    and `make build-ios` targets in `Makefile`.
  - Added mobile touch-drag camera look (`InputEventScreenDrag`) in
    `scripts/world/player_controller.gd` and an auto-detected 10-button virtual
    touch HUD (`TouchControls` D-pad + combat/interact pad) in
    `scripts/presentation/hud_overlay.gd` with unit test coverage.
- [x] **Godot 4.7 GDScript line & branch coverage engine (Milestone 14):**
  - Built a runtime GDScript line and branch instrumentation runner in
    `scripts/check_gd_coverage.py` using an isolated temporary workspace and
    `class_name GdCov` static tracker (no upstream plugin required).
  - Enforced via `make check-gd-coverage` inside `make check` (>=85% line,
    >=65% branch; currently 90.7% lines / 67.7% branches across all 39 core
    scripts) with LCOV/JSON export (`make gd-coverage`) and 100% Python unit
    test coverage.

## Gap Analysis (2026-11-27)

Follow-up pass after the latest user-requested changes. All items below are
implemented and verified by `make check`:

- Main menu "Descend" button renamed to "Ascent To Live Again".
- Healing pickups added to mazes (yellow cylinders, +25 HP).
- Set 1 ghosts made less aggressive (lower damage, speed, sight, cooldown).
- Maze object colors documented (green = ammo, yellow = health, etc.).
- **Zagreus the orange flaming cat** added across all 18 levels
  (`scripts/world/zagreus_cat.gd` wired in `LevelController`):
  - [x] Articulated orange flaming cat rig with realistic feline rotary gallop
    animation (spinal flexion, 4 multi-jointed legs, flickering flames,
    sweeping S-curve tail, and ember trail).
  - [x] Playful hallway floor, wall, and ceiling traversal across all 18
    levels (respecting Level 18's open dawn arena ceiling).
  - [x] Pooled fading red cat paw prints stamped flush on floors, walls, and
    ceilings.
  - [x] Non-combat and unattackable invariants (no collider, never registered
    as a target).
  - [x] Procedural feline meow SFX (`SoundBank`) with proximity-scaled 3D
    spatial volume (`AudioManager.play_cat_meow`) growing louder as Zagreus
    approaches.
  - [x] Unit, fuzz, and 18-level integration test coverage
    (`test_zagreus_cat.gd`, `test_zagreus_cat_fuzz.gd`,
    `test_level_controller.gd`).
- **Main Menu Roman marble columns:** Added symmetrical fluted Carrara marble
  columns (`LeftMarbleColumn` / `RightMarbleColumn` via
  `MainMenu.build_roman_column_texture()`) flanking the menu options without
  overlap (`scripts/presentation/main_menu.gd`, `tests/unit/test_main_menu.gd`).
- **v1.1.0 polish, mapping fix, and leak elimination:**
  - [x] Fixed Set 2 equipment mapping in `campaign_data.gd`, `game_manager.gd`,
    `docs/design.md`, `docs/boss.md`, and tests: Level 11 grants **Greaves +
    Boots** (`equipment_pair`) and Level 12 drops **Magic Spear** only
    (`magic_spear`; removed dead `equipment_and_spear` branch).
  - [x] Added **Fullscreen Mode (`F11`)** toggle in `SettingsStore`, Main Menu
    Settings, and Pause Settings.
  - [x] Re-voiced all 8 theme songs and set/boss drones in `SoundBank` with
    creepier Phrygian/Locrian tritones, minor-second scrapes, ghostly vibrato,
    and tolling bronze bell partials.
  - [x] Framed the upper-left in-game status screen (`TopLeftCard`) with a
    carved 9-slice Roman Carrara marble & gold architectural border.
  - [x] Eliminated all 17 exit `AudioStreamPlaybackWAV` ObjectDB leaks on
    `AudioDriverDummy` (`AudioManager._safe_play`, `_notification`, `stop()`
    before stream swaps) and added `_exit_tree()` teardown cleanup in
    `LevelController`, `ZagreusCat`, and `HudOverlay` (0 orphans, 0 ObjectDB
    leaks, 0 dead code).
- All prior fidelity and performance gaps remain closed.

No new gaps found in `docs/design.md` requirements.
