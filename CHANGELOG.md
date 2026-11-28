# Changelog

All notable changes to **The Long Hard Road** are documented in this file.
This project adheres to [Semantic Versioning](https://semver.org/).

## [1.1.0] - 2026-11-27

### Added in 1.1.0

- **Zagreus the orange flaming cat** across all 18 levels
  (`scripts/world/zagreus_cat.gd`): articulated flaming tabby rig with
  realistic feline rotary gallop animation, hallway floor/wall/ceiling
  traversal, pooled fading red cat paw prints, non-combat/unattackable
  invariants, and proximity-scaled procedural meows.
- **Roman architectural UI:** Twin fluted Carrara marble columns framing the
  Main Menu (`main_menu.gd`) and a carved 9-slice Roman marble & gold border
  around the upper-left in-game status panel (`hud_overlay.gd`).
- **Fullscreen mode (`F11`)** persisted in `SettingsStore` and toggleable in
  Main Menu Settings, Pause Settings, or via `F11`.
- **Android & iOS mobile ports:** Hardened arm64 export presets (`preset.4` /
  `preset.5`), `make build-android` / `make build-ios`, touch-drag camera look,
  and an auto-detected 10-button virtual touch controls HUD.
- **Runtime GDScript line & branch coverage engine**
  (`scripts/check_gd_coverage.py`, `make check-gd-coverage`, `make gd-coverage`)
  measuring 90.8% lines and 67.9% branches across all 39 core scripts.

### Changed in 1.1.0

- **Set II equipment-to-level mapping:** Level 11 (`Cinder-Hound Sovereign`)
  now grants both **Greaves + Boots**, and Level 12 (`General Khaz-Gorr`) drops
  the **Magic Spear** only.
- **Creepier soundtrack:** Re-voiced all 8 theme songs and set/boss ambient
  drones in `SoundBank` with Phrygian/Locrian dissonance, beating tritones,
  minor-second scrapes, ghostly vibrato, and inharmonic bronze bell tolls.

### Fixed in 1.1.0

- **Memory leaks & dead code:** Eliminated all `AudioStreamPlaybackWAV`
  ObjectDB exit leaks in `AudioManager`, added `_exit_tree()` resource/array
  cleanup in `LevelController`, `ZagreusCat`, and `HudOverlay`, and removed the
  obsolete `equipment_and_spear` reward branch.

## [1.0.0] - 2026-11-27

### Added in 1.0.0

- **Full 18-level, 3-set Doom-style 3D Hell campaign (Godot 4.7.2 Forward+):**
  - **Set I (Levels 1-6 — Reclaiming the Body):** Ghost-only corridors with
    under-tongue copper/silver/gold coin drops and sequential limb reclamation
    (Left Leg, Right Leg, Left Arm, Right Arm, Torso, Bloodied Head).
  - **Set II (Levels 7-12 — Remembering and Arming):** Demon rosters, Soul
    Shrines, and equipment boss drops (Short Gladius, Shield with timed parry,
    Helmet, Breastplate, Greaves, Boots + Level 12 Magic Spear).
  - **Set III (Levels 13-18 — The Long Hard Road):** Ascending trials with
    lava hazards, passage tolls, 6 Past-Life Relic boss keepsakes revealing
    Centurion Marcus Vance's betrayal, and Final Boss `Malakor`.
- **18 uniquely sculpted 3D bosses** documented with real Vulkan Forward+
  screenshots in [docs/boss.md](docs/boss.md).
- **Articulated human ghost arms & humanoid ghosts** plus enlarged deterministic
  BFS-validated mazes (`17x17` through `31x33`) with `5x5` boss arenas.
- **8 procedural Hell theme songs** with a bottom-left Main Menu switcher,
  `CALM`/`COMBAT`/`BOSS` music intensity escalation, 6-voice SFX pool, and
  4-voice 3D spatial corridor whispers.
- **Screenshot capture (`F12` / Pause menu)** exporting PNG files under
  `user://screenshots` on Desktop and direct downloads on Web builds.
- **Accessibility & HUD:** Non-overlapping anchored HUD, evolving Doom
  portrait, cached static-texture minimap, Colorblind High-Contrast mode,
  `0.85x`-`1.5x` HUD text scaling, independent `Music`/`SFX` buses, and dual
  keyboard/mouse + gamepad controls.
- **Save system & local telemetry:** Multi-slot SHA-256 verified saves with
  atomic `.tmp` writes and `.bak` recovery, plus privacy-safe local
  `PlaytestTelemetry` JSON summaries.
- **DevSecOps, SBOM & Performance:** Static security gate (`check_security.py`),
  CycloneDX 1.5 SBOM (`make sbom`), Main Menu version + commit SHA stamping,
  SHA-pinned CI/Pages workflows, 1-draw-call `MultiMesh` walls, greedy-merged
  colliders, cell-cached enemy BFS, actor LOD culling, and RTX 4060 hardware
  profiling documented in [docs/performance.md](docs/performance.md).
