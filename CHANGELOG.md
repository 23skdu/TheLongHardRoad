# Changelog

All notable changes to **The Long Hard Road** are documented in this file.
This project adheres to [Semantic Versioning](https://semver.org/).

## [1.0.0] - 2026-11-27

### Added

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
