# The Long Hard Road — Roadmap

This document tracks remaining work and the latest gap analysis. Completed
milestones 0-18 have been removed after verification with `make check`
(252 tests, 0 orphans, 100% function/fuzz/Python coverage).

## Status

- All core milestones 0-18 are complete and verified.
- Remaining items are optional/upstream only.

## Remaining Work

- [ ] Optional Android/iOS mobile ports (Milestone 15).
- [ ] Upstream Godot 4.7 GDScript line/branch coverage plugin (Milestone 14).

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
- All prior fidelity and performance gaps remain closed.

No new gaps found in `docs/design.md` requirements.
