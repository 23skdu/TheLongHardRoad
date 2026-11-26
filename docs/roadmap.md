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
- [x] Pre-commit hook enforces 100% unit test coverage gate (`make check`).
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

## Milestone 2 — Ghost Combat and Body Reclamation

- [ ] Implement `GameManager` body-part tracking (done: skeleton).
- [ ] Implement ghost combat: punches and kicks with ghost arms/legs.
- [ ] Scale damage as real limbs are reclaimed (real limbs do more damage).
- [ ] Implement ghost enemies (other ghosts) in Set 1 levels.
- [ ] Implement coin drops from defeated ghosts (under the tongue).
- [ ] Implement coin denominations: copper (common), silver (uncommon), gold (rare).
- [ ] Implement coin wallet and persistence.
- [ ] Gate movement/combat/health on reclaimed parts.
- [ ] Implement part pickup flow on boss defeat.
- [ ] Persist reclamation state across levels.
- Subtasks:
  - [x] Unit tests for `GameManager` (reclaim, advance, clues).
  - [ ] Unit tests for damage scaling by reclaimed limb.
  - [ ] Unit tests for coin wallet and denomination totals.
  - [ ] Integration test: defeating boss grants part.
  - [ ] Save/load reclamation state.

## Milestone 3 — Combat

- [ ] Implement hitscan weapons (pistol, shotgun, chaingun).
- [ ] Implement projectile weapons (rocket, plasma).
- [ ] Implement weapon switching (gated by reclaimed arms and equipment).
- [ ] Implement ammo and reload system.
- [ ] Implement damage, health, and armor.
- [ ] Implement enemy AI (pathfinding, attack patterns).
- [ ] Implement at least 6 enemy types (imps, cacodemons, etc.).
- Subtasks:
  - [ ] Unit tests for damage calculation.
  - [ ] Unit tests for ammo accounting.
  - [ ] Fuzz tests for combat math.

## Milestone 4 — Set 1 Levels and Mazes (Body Reclamation)

- [ ] Build 6 maze levels for Set 1.
- [ ] Implement maze generation/loading system.
- [ ] Implement level transitions and checkpoints.
- [ ] Place clues and environmental storytelling.
- [ ] Implement boss arenas per level.
- Subtasks:
  - [ ] Level validation tooling (collision, reachability).
  - [ ] Playtest telemetry collection.

## Milestone 5 — Set 1 Bosses

- [ ] Design and implement 6 bosses (one per level).
- [ ] Boss phases and attack patterns.
- [ ] Boss defeat triggers body-part reclamation and clue reveal.
- Subtasks:
  - [ ] Unit tests for boss state machines.
  - [ ] Balance pass for Set 1.

## Milestone 6 — Set 2: Memory and Equipment (Levels 7-12)

- [ ] Implement memory/identity system (clues unlock memory fragments).
- [ ] Implement equipment inventory and slots.
- [ ] Equipment pickups per level:
  - [ ] Level 7: short gladius sword.
  - [ ] Level 8: shield.
  - [ ] Level 9: helmet.
  - [ ] Level 10: breastplate.
  - [ ] Level 11: greaves.
  - [ ] Level 12: boots.
- [ ] Implement equipment stat modifiers (armor, damage, block).
- [ ] Big boss at level 12 drops the magic spear.
- Subtasks:
  - [ ] Unit tests for equipment equip/unequip.
  - [ ] Unit tests for armor damage reduction.
  - [ ] Integration test: level 12 boss grants magic spear.

## Milestone 7 — Magic Spear and Set 2 Bosses

- [ ] Design and implement 6 Set 2 bosses.
- [ ] Magic spear weapon mechanics (ultimate weapon).
- [ ] Boss defeat triggers equipment grant and clue reveal.
- Subtasks:
  - [ ] Unit tests for magic spear damage/abilities.
  - [ ] Balance pass for Set 2.

## Milestone 8 — Set 3: The Long Hard Road (Levels 13-18)

- [ ] Build 6 final maze levels (ascension out of Hell).
- [ ] Final trials combining all mechanics.
- [ ] Implement ending sequence (escape from Hell).
- Subtasks:
  - [ ] Unit tests for end-game state.
  - [ ] Final boss/ending content.

## Milestone 9 — Clues, Lore, and Memory

- [ ] Implement clue collection and storage.
- [ ] Implement memory fragment UI (shown on part reclamation).
- [ ] Implement lore codex / journal.
- [ ] Reveal full identity by final level.
- Subtasks:
  - [ ] Unit tests for clue uniqueness.
  - [ ] Narrative review pass.

## Milestone 10 — Visuals and Textures

- [ ] Create realistic 3D textures: flames, skulls, bone, obsidian.
- [ ] Doom-style player view model and weapons.
- [ ] Lighting: lava glow, dynamic lights, heat distortion shaders.
- [ ] Particle systems: fire, sparks, blood, spirit wisps.
- [ ] Post-processing: bloom, color grading (red/hell palette).
- Subtasks:
  - [ ] Texture optimization and LOD.
  - [ ] Shader performance profiling.

## Milestone 11 — Audio

- [ ] Eerie ambient music tracks (per set and boss).
- [ ] Combat SFX (weapons, enemies, impacts).
- [ ] Environmental SFX (flames, whispers, footsteps).
- [ ] Audio mixing and bus layout (`default_bus_layout.tres`).
- [ ] Music intensity system (escalates in combat/boss).
- Subtasks:
  - [ ] Audio accessibility options (volume sliders).
  - [ ] Unit tests for audio manager routing.

## Milestone 12 — UI and HUD

- [ ] Main menu, pause menu, settings.
- [ ] HUD: health, armor, ammo, body-part status, equipment, minimap.
- [ ] Clue/memory UI.
- [ ] Death and victory screens.
- Subtasks:
  - [ ] UI navigation tests.
  - [ ] Accessibility (colorblind, text scale).

## Milestone 13 — Save System

- [ ] Save/load game state (progress, parts, equipment, clues, settings).
- [ ] Autosave at level start and checkpoints.
- [ ] Multiple save slots.
- Subtasks:
  - [ ] Unit tests for serialization.
  - [ ] Corruption handling and recovery.

## Milestone 14 — Testing (100% Godot Unit Tests)

- [ ] GUT installed via `make deps`.
- [ ] Unit tests for all core scripts (`tests/unit`).
- [ ] Integration tests (`tests/integration`).
- [ ] Fuzz tests for high-risk modules (`tests/fuzz`).
- [ ] Regression tests (`tests/regression`).
- [ ] Python utility tests (`tests/python`) at 100% coverage.
- [ ] Orphan guard in CI.
- [ ] Pre-commit hook runs full verification (100% unit tests).
- Subtasks:
  - [x] `make check` runs full verification gate.
  - [ ] Coverage gate enforced at 100%.

## Milestone 15 — Build and Release

- [ ] Web export with COOP/COEP (coi-serviceworker).
- [ ] Linux, Windows, macOS exports.
- [ ] Android/iOS (optional).
- [ ] GitHub Pages deployment workflow.
- [ ] Release notes and versioning.
- Subtasks:
  - [ ] Export template automation in CI.
  - [ ] Smoke test exported builds.

## Milestone 16 — Polish and Balance

- [ ] Difficulty tuning across sets.
- [ ] Performance profiling and optimization.
- [ ] Final art and audio pass.
- [ ] Playtesting and bug fixing.
- [ ] Accessibility audit.
