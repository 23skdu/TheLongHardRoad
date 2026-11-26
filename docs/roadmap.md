# The Long Hard Road — Roadmap

This document lays out every feature required to implement the game, broken into
milestones with subtasks. Status legend: `[ ]` not started, `[~]` in progress,
`[x]` done.

## Milestone 0 — Project Foundation (DevSecOps)

- [x] Create Godot 4.7.2 project (`project.godot`) with Forward Plus rendering.
- [x] Add `Makefile` with build/test/lint/dev targets.
- [x] Update `.gitignore` for Godot, Python, builds, secrets, and local config.
- [x] Add CI workflow (`.github/workflows/ci.yml`) running `make check`.
- [x] Add pre-commit hook (`.githooks/pre-commit`) invoking `make check`.
- [ ] Add `CODEOWNERS` and branch protection rules.
- [ ] Configure secret scanning and dependency auditing in CI.
- [ ] Add SAST (static application security testing) step to CI.
- Subtasks:
  - [ ] Pin all third-party actions by SHA in workflows.
  - [ ] Add SBOM generation for release artifacts.
  - [ ] Document secure contribution guidelines in `CONTRIBUTING.md`.

## Milestone 1 — Core Engine and Player

- [ ] Implement player controller (first-person, Doom-style movement).
  - [ ] CharacterBody3D with WASD + mouse look.
  - [ ] Sprint, crouch, jump (gated by reclaimed legs).
  - [ ] Collision with maze geometry.
- [ ] Implement camera and view model (weapon in hand).
- [ ] Implement input mapping (keyboard/mouse + gamepad).
- [ ] Implement game state machine (menu, playing, paused, dead, victory).
- Subtasks:
  - [ ] Add unit tests for movement vector math.
  - [ ] Add unit tests for game state transitions.

## Milestone 2 — Body Reclamation System

- [ ] Implement `GameManager` body-part tracking (done: skeleton).
- [ ] Gate movement/combat/health on reclaimed parts.
- [ ] Implement part pickup flow on boss defeat.
- [ ] Persist reclamation state across levels.
- Subtasks:
  - [x] Unit tests for `GameManager` (reclaim, advance, clues).
  - [ ] Integration test: defeating boss grants part.
  - [ ] Save/load reclamation state.

## Milestone 3 — Combat

- [ ] Implement hitscan weapons (pistol, shotgun, chaingun).
- [ ] Implement projectile weapons (rocket, plasma).
- [ ] Implement weapon switching (gated by reclaimed arms).
- [ ] Implement ammo and reload system.
- [ ] Implement damage, health, and armor.
- [ ] Implement enemy AI (pathfinding, attack patterns).
- [ ] Implement at least 6 enemy types (imps, cacodemons, etc.).
- Subtasks:
  - [ ] Unit tests for damage calculation.
  - [ ] Unit tests for ammo accounting.
  - [ ] Fuzz tests for combat math.

## Milestone 4 — Levels and Mazes

- [ ] Build 18 maze levels (3 sets × 6).
- [ ] Implement maze generation/loading system.
- [ ] Implement level transitions and checkpoints.
- [ ] Place clues and environmental storytelling.
- [ ] Implement boss arenas per level.
- Subtasks:
  - [ ] Level validation tooling (collision, reachability).
  - [ ] Playtest telemetry collection.

## Milestone 5 — Bosses

- [ ] Design and implement 18 bosses (one per level).
- [ ] Boss phases and attack patterns.
- [ ] Boss defeat triggers body-part reclamation and clue reveal.
- [ ] Final boss of set 3 (ultimate confrontation).
- Subtasks:
  - [ ] Unit tests for boss state machines.
  - [ ] Balance pass per set.

## Milestone 6 — Clues, Lore, and Memory

- [ ] Implement clue collection and storage.
- [ ] Implement memory fragment UI (shown on part reclamation).
- [ ] Implement lore codex / journal.
- [ ] Reveal full identity by final level.
- Subtasks:
  - [ ] Unit tests for clue uniqueness.
  - [ ] Narrative review pass.

## Milestone 7 — Visuals and Textures

- [ ] Create realistic 3D textures: flames, skulls, bone, obsidian.
- [ ] Doom-style player view model and weapons.
- [ ] Lighting: lava glow, dynamic lights, heat distortion shaders.
- [ ] Particle systems: fire, sparks, blood, spirit wisps.
- [ ] Post-processing: bloom, color grading (red/hell palette).
- Subtasks:
  - [ ] Texture optimization and LOD.
  - [ ] Shader performance profiling.

## Milestone 8 — Audio

- [ ] Eerie ambient music tracks (per set and boss).
- [ ] Combat SFX (weapons, enemies, impacts).
- [ ] Environmental SFX (flames, whispers, footsteps).
- [ ] Audio mixing and bus layout (`default_bus_layout.tres`).
- [ ] Music intensity system (escalates in combat/boss).
- Subtasks:
  - [ ] Audio accessibility options (volume sliders).
  - [ ] Unit tests for audio manager routing.

## Milestone 9 — UI and HUD

- [ ] Main menu, pause menu, settings.
- [ ] HUD: health, armor, ammo, body-part status, minimap.
- [ ] Clue/memory UI.
- [ ] Death and victory screens.
- Subtasks:
  - [ ] UI navigation tests.
  - [ ] Accessibility (colorblind, text scale).

## Milestone 10 — Save System

- [ ] Save/load game state (progress, parts, clues, settings).
- [ ] Autosave at level start and checkpoints.
- [ ] Multiple save slots.
- Subtasks:
  - [ ] Unit tests for serialization.
  - [ ] Corruption handling and recovery.

## Milestone 11 — Testing (100% Godot Unit Tests)

- [ ] GUT installed via `make deps`.
- [ ] Unit tests for all core scripts (`tests/unit`).
- [ ] Integration tests (`tests/integration`).
- [ ] Fuzz tests for high-risk modules (`tests/fuzz`).
- [ ] Regression tests (`tests/regression`).
- [ ] Python utility tests (`tests/python`) at 100% coverage.
- [ ] Orphan guard in CI.
- Subtasks:
  - [x] `make check` runs full verification gate.
  - [ ] Coverage gate enforced at 100%.

## Milestone 12 — Build and Release

- [ ] Web export with COOP/COEP (coi-serviceworker).
- [ ] Linux, Windows, macOS exports.
- [ ] Android/iOS (optional).
- [ ] GitHub Pages deployment workflow.
- [ ] Release notes and versioning.
- Subtasks:
  - [ ] Export template automation in CI.
  - [ ] Smoke test exported builds.

## Milestone 13 — Polish and Balance

- [ ] Difficulty tuning across sets.
- [ ] Performance profiling and optimization.
- [ ] Final art and audio pass.
- [ ] Playtesting and bug fixing.
- [ ] Accessibility audit.
