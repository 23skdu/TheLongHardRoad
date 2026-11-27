# The Long Hard Road — Roadmap

This document lays out every feature required to implement the game, broken into
milestones with subtasks. Status legend: `[ ]` not started, `[~]` in progress,
`[x]` done.

A gap analysis from the most recent validation pass lives at the bottom of this
document (see [Gap analysis](#gap-analysis-2026-11-26)).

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
  - [ ] Pin all third-party actions by SHA in workflows (`actions/checkout@v6`,
    `actions/upload-pages-artifact@v5`, `actions/deploy-pages@v5` are tag-pinned).
  - [ ] Add SBOM generation for release artifacts.
  - [ ] Document secure contribution guidelines in `CONTRIBUTING.md`.

## Milestone 1 — Core Engine and Player

- [ ] Implement player controller (first-person, Doom-style movement).
  - [ ] CharacterBody3D with WASD + mouse look.
  - [ ] Sprint, crouch, jump (gated by reclaimed legs).
  - [ ] Collision with maze geometry.
- [ ] Implement camera and view model (weapon in hand).
- [ ] Implement input mapping (keyboard/mouse + gamepad).
- [x] Implement game state machine (menu, playing, paused, dead, victory)
  (`scripts/gameplay/game_state.gd`).
- Subtasks:
  - [x] Unit tests for movement vector math (`scripts/gameplay/movement.gd`,
    `tests/unit/test_movement.gd`, `tests/fuzz/test_movement_fuzz.gd`).
  - [x] Unit tests for game state transitions (`tests/unit/test_game_state.gd`,
    `tests/fuzz/test_state_fuzz.gd`).

## Milestone 2 — Ghost Combat and Body Reclamation

- [x] Implement `GameManager` body-part tracking (parts, clues, coins, set/level).
- [x] Implement ghost combat: punches and kicks with ghost arms/legs.
- [x] Scale damage as real limbs are reclaimed (real limbs do more damage).
- [x] Implement ghost enemies (other ghosts) in Set 1 levels.
- [x] Implement coin drops from defeated ghosts (under the tongue).
- [x] Implement coin denominations: copper (common), silver (uncommon), gold (rare).
- [x] Implement coin wallet and persistence.
- [~] Gate movement/combat/health on reclaimed parts — the gating math exists
  (`movement.gd`, `damage_scaler.gd`, `health_armor.gd`) but nothing consumes it
  yet because there is no player controller (M1).
- [~] Part pickup flow on boss defeat — `pickup.gd` can apply coin/body-part
  payloads, but no boss defeat calls it yet.
- [~] Persist reclamation state across levels — `GameManager.to_dict()` /
  `from_dict()` snapshot parts, clues, coins, set and level with round-trip
  unit and fuzz tests; no file I/O yet (see M13).
- Subtasks:
  - [x] Unit tests for `GameManager` (reclaim, advance, clues).
  - [x] Unit tests for damage scaling by reclaimed limb (`test_damage_scaler.gd`).
  - [~] Unit tests for coin wallet and denomination totals — the total is
    covered; denominations are stored as one weighted total, so per-denomination
    bookkeeping is still to design.
  - [ ] Integration test: defeating boss grants part.
  - [x] Save/load reclamation state (`GameManager.to_dict()`/`from_dict()`,
    unit + fuzz round-trip and malformed-input tests).

## Milestone 3 — Combat

- [ ] Implement hitscan weapons (pistol, shotgun, chaingun).
- [ ] Implement projectile weapons (rocket, plasma).
- [ ] Implement weapon switching (gated by reclaimed arms and equipment).
- [~] Implement ammo and reload system — ammo accounting and per-shot
  consumption exist (`ammo.gd`, `weapon.gd`); there is no reload flow, and no
  weapon is attached to a player.
- [x] Implement damage, health, and armor (`health_armor.gd`, `damage_scaler.gd`).
- [ ] Implement enemy AI (pathfinding, attack patterns) — `enemy.gd` is a data
  stub (health/damage/alive) with no behaviour.
- [ ] Implement at least 6 enemy types (imps, cacodemons, etc.).
- Subtasks:
  - [~] Unit tests for damage calculation — limb scaling and armor absorption are
    tested; the end-to-end player→enemy damage pipeline does not exist yet.
  - [x] Unit tests for ammo accounting (`test_ammo.gd`).
  - [x] Fuzz tests for combat math (`test_combat_fuzz.gd`, `test_ammo_fuzz.gd`).

## Milestone 4 — Set 1 Levels and Mazes (Body Reclamation)

- [ ] Build 6 maze levels for Set 1 (only `scenes/level_1.tscn` exists, an
  untextured blockout).
- [ ] Implement maze generation/loading system.
- [~] Implement level transitions and checkpoints — `level_transition.gd`
  computes and validates next-level scene paths; no scene actually transitions.
- [ ] Place clues and environmental storytelling.
- [ ] Implement boss arenas per level.
- Subtasks:
  - [~] Level validation tooling (collision, reachability) — `level_validator.gd`
    validates set/level indices only; no geometry or reachability checks.
  - [ ] Playtest telemetry collection.

## Milestone 5 — Set 1 Bosses

- [ ] Design and implement 6 bosses (one per level).
- [~] Boss phases and attack patterns — a generic two-phase machine exists
  (`boss.gd`) with no attacks, arena or per-level configuration.
- [ ] Boss defeat triggers body-part reclamation and clue reveal.
- Subtasks:
  - [x] Unit tests for boss state machines (`test_boss.gd`).
  - [ ] Balance pass for Set 1.

## Milestone 6 — Set 2: Memory and Equipment (Levels 7-12)

- [ ] Implement memory/identity system (clues unlock memory fragments).
- [x] Implement equipment inventory and slots (`equipment.gd`).
- [ ] Equipment pickups per level:
  - [ ] Level 7: short gladius sword.
  - [ ] Level 8: shield.
  - [ ] Level 9: helmet.
  - [ ] Level 10: breastplate.
  - [ ] Level 11: greaves.
  - [ ] Level 12: boots.
- [~] Implement equipment stat modifiers (armor, damage, block) — bonuses are
  computed (`equipment.armor_bonus`, `equipment.damage_bonus`, `shield.apply_damage`)
  but no combat code consumes them yet.
- [~] Big boss at level 12 drops the magic spear — `magic_spear.gd` implements
  cooldown/damage mechanics; no boss drops it.
- Subtasks:
  - [x] Unit tests for equipment equip/unequip.
  - [x] Unit tests for armor damage reduction (`test_health_armor.gd`).
  - [ ] Integration test: level 12 boss grants magic spear.

## Milestone 7 — Magic Spear and Set 2 Bosses

- [ ] Design and implement 6 Set 2 bosses.
- [~] Magic spear weapon mechanics (ultimate weapon) — cooldown/use/tick are
  implemented and tested; damage is never applied to anything.
- [ ] Boss defeat triggers equipment grant and clue reveal.
- Subtasks:
  - [~] Unit tests for magic spear damage/abilities — cooldown is covered,
    damage behaviour cannot be tested until it is wired into combat.
  - [ ] Balance pass for Set 2.

## Milestone 8 — Set 3: The Long Hard Road (Levels 13-18)

- [ ] Build 6 final maze levels (ascension out of Hell).
- [ ] Final trials combining all mechanics.
- [ ] Implement ending sequence (escape from Hell).
- Subtasks:
  - [ ] Unit tests for end-game state.
  - [ ] Final boss/ending content.

## Milestone 9 — Clues, Lore, and Memory

- [x] Implement clue collection and storage (`clue_journal.gd`, `GameManager.clues`).
- [ ] Implement memory fragment UI (shown on part reclamation).
- [ ] Implement lore codex / journal.
- [ ] Reveal full identity by final level.
- Subtasks:
  - [x] Unit tests for clue uniqueness (`test_clue_journal.gd`).
  - [ ] Narrative review pass.

## Milestone 10 — Visuals and Textures

- [~] Create realistic 3D textures: flames, skulls, bone, obsidian —
  `shaders/flames.gdshader` and the main-menu backdrop exist; there are no
  in-world materials yet.
- [ ] Doom-style player view model and weapons.
- [ ] Lighting: lava glow, dynamic lights, heat distortion shaders.
- [ ] Particle systems: fire, sparks, blood, spirit wisps.
- [ ] Post-processing: bloom, color grading (red/hell palette).
- Subtasks:
  - [ ] Texture optimization and LOD.
  - [ ] Shader performance profiling.

## Milestone 11 — Audio

- [~] Eerie ambient music tracks (per set and boss) — routing exists
  (`audio_manager.gd`), no tracks are loaded.
- [~] Combat SFX (weapons, enemies, impacts) — routing exists, no streams.
- [ ] Environmental SFX (flames, whispers, footsteps).
- [x] Audio mixing and bus layout (`default_bus_layout.tres` with separate
  `Music` and `SFX` buses; both players are routed per bus).
- [ ] Music intensity system (escalates in combat/boss).
- Subtasks:
  - [~] Audio accessibility options (volume sliders) — `SettingsStore.apply_to()`
    writes `music_volume`/`sfx_volume` onto `AudioManager`, which converts them
    to clamped bus dB; there is still no settings UI to move the sliders.
  - [x] Unit tests for audio manager routing (`test_audio_manager.gd`,
    `test_audio_settings.gd`, `tests/fuzz/test_audio_fuzz.gd`).

## Milestone 12 — UI and HUD

- [~] Main menu, pause menu, settings — main menu scene and start button exist
  (`scenes/main_menu.tscn`, `scripts/presentation/main_menu.gd`); no pause menu
  or settings screen.
- [ ] HUD: health, armor, ammo, body-part status, equipment, minimap.
- [ ] Clue/memory UI.
- [ ] Death and victory screens.
- Subtasks:
  - [~] UI navigation tests — scene smoke tests only (`tests/integration/test_flow.gd`).
  - [ ] Accessibility (colorblind, text scale).

## Milestone 13 — Save System

- [~] Save/load game state — `save_data.gd` provides deep-copy dictionary
  serialization and `GameManager.to_dict()`/`from_dict()` now serializes the
  whole campaign state (parts, clues, coins, set/level); nothing reads or
  writes a file yet.
- [ ] Autosave at level start and checkpoints.
- [ ] Multiple save slots.
- Subtasks:
  - [x] Unit tests for serialization (`test_save_data.gd`, `test_save_fuzz.gd`,
    `test_game_manager.gd`, `test_game_manager_fuzz.gd`).
  - [ ] Corruption handling and recovery.

## Milestone 14 — Testing (100% Godot Unit Tests)

- [x] GUT installed via `make deps`.
- [x] Unit tests for all core scripts (`tests/unit`).
- [~] Integration tests (`tests/integration`) — scene smoke tests only; the
  full menu→level flow is not exercised.
- [x] Fuzz tests for every core script (`tests/fuzz`) — enforced by
  `make check-fuzz-coverage`.
- [x] Regression tests (`tests/regression`).
- [ ] Python utility tests at 100% coverage — measured at **74%** of statements
  (`coverage report`); `serve_web.py` (43%) and `check_parse.py` (49%) are the
  weakest.
- [x] Orphan guard in CI (`make check` → `check-orphans`, enforced in `ci.yml`).
- [x] Pre-commit hook runs full verification (100% unit tests).
- [x] GDScript parse gate (`make check-parse`) — a script that fails to parse is
  silently dropped by GUT, so this gate keeps the suite honest.
- [x] Function-level unit coverage gate (`make check-func-coverage`) — every one
  of the 83 functions under `scripts/` is called by a test of its own script.
- Subtasks:
  - [x] `make check` runs full verification gate.
  - [x] Coverage gate enforced at 100% — at the granularity this toolchain can
    measure: every script is referenced by a unit test (`check-coverage`),
    every script is fuzz-tested (`check-fuzz-coverage`), and every function is
    called by a test (`check-func-coverage`).
  - [ ] Line/branch coverage of GDScript (no line-coverage tool is wired up;
    this remains the honest limitation of the current gate).

## Milestone 15 — Build and Release

- [~] Web export with COOP/COEP (coi-serviceworker) — `make build-web` exists
  with a pinned SHA-256 for the service worker; no local export has been run in
  this validation pass.
- [~] Linux, Windows, macOS exports — `make build-linux` exists; Windows/macOS
  presets are absent.
- [ ] Android/iOS (optional).
- [x] GitHub Pages deployment workflow (`.github/workflows/deploy-pages.yml`).
- [ ] Release notes and versioning (`config/version=0.1.0`, no changelog).
- Subtasks:
  - [ ] Export template automation in CI.
  - [ ] Smoke test exported builds.

## Milestone 16 — Polish and Balance

- [ ] Difficulty tuning across sets.
- [ ] Performance profiling and optimization.
- [ ] Final art and audio pass.
- [ ] Playtesting and bug fixing.
- [ ] Accessibility audit.

## Gap analysis (2026-11-26)

Two passes over the recent work: the validation pass over commits
`46d9085..efb6d88` (combat, equipment, state, progression, pickup, audio
tests) and a follow-up pass that then worked through the P0/P1 roadmap items.

### What was verified (end state of both passes)

- **Full verification** — `make check`: PASS.
- **GDScript parse gate** — `make check-parse`: PASS, 68/68 files parse.
- **GUT suite** — unit + fuzz + regression + integration: PASS, 170 tests in
  43 scripts with 31.1k asserts.
- **Unit coverage gate** — `make check-coverage` (every script referenced by a
  unit test) and `make check-func-coverage` (all 83 functions under `scripts/`
  called by a test of their own script): PASS.
- **Fuzz coverage gate** — `make check-fuzz-coverage`: PASS, all 23 core
  scripts are fuzz-tested.
- **Orphan/leak guard** — `check-orphans` (post-run GUT hook): PASS, 0
  unreleased objects.
- **Dead-code smell scan** — `make deadcode`: PASS, no duplicate basenames.
- **Python utility tests** — `make test-python`: PASS.
- **Python line coverage** — `coverage report`: **74%** against the 100%
  target in M14.

### Defects found and fixed in this pass

1. **Silently dropped tests (high).** `tests/fuzz/test_level_transition_fuzz.gd`
   and `tests/regression/test_regression.gd` failed to parse
   (`Cannot infer the type of "path"`), so GUT reported "all tests passed" while
   skipping them. Fixed the type annotations and added `make check-parse`
   (`scripts/check_parse.py`) so a script that does not parse can never pass the
   gate again.
2. **Runtime crash on malformed pickup (high).** `pickup.apply_to()` passed a
   `null`/non-integer `value` straight into `GameManager.add_coin()` /
   `reclaim_part()`, which raised
   `Cannot convert argument 1 from Nil to int`. Now guarded; unhandled payloads
   are ignored instead of raising. Covered by new unit and fuzz tests.
3. **`next_path()` accepted invalid indices (medium).** `level_transition
   next_path(0, 3)` returned `res://scenes/set0_level4.tscn` — a scene that
   does not exist. It now returns `""` for any out-of-range input, covered by
   unit, fuzz, and regression tests.
4. **Duplicate level-bounds logic (medium).** `level_transition.is_valid()` and
   `level_validator.is_valid_level()` were byte-for-byte identical. The
   transition check now delegates to `LevelValidator`, leaving one source of
   truth.
5. **Duplicate magic-spear API (low).** `magic_spear.is_ready()` was a
   verbatim copy of `can_use()`; removed, with tests updated.
6. **Vacuous assertions (medium).** `assert_true(true)`,
   `assert_true(gm.has_part(part) or true)` and no-op smoke tests in the audio,
   scene manager, fuzz, integration, and regression suites asserted nothing.
   Replaced with real assertions (stream routing, scene wiring, progression
   invariants) and the integration/regression placeholders now exercise the
   shipped scenes and campaign bounds.
7. **Mislabeled fuzz test (low).** `test_pickup_fuzz.gd` fuzzed level
   transitions, not pickups. It now fuzzes `pickup.apply_to()` against
   expected totals, and level transitions have their own fuzz file.

### Roadmap items delivered in pass 2

Every item below landed with unit **and** fuzz tests, and with the coverage
gates updated so the work cannot regress silently.

1. **P0 — single source of truth for progression (M2/M4).** `GameManager` no
   longer keeps a second copy of the campaign rules: it delegates to
   `level_progression.gd`, which now also tracks `finished`/`is_finished()`
   (clamped, never runs past set 3 level 6). One test suite pins both.
2. **P0 — single clue store (M2/M9).** `GameManager.clues` delegates to
   `clue_journal.gd` (`add_clue`, `has_clue`, `clear` via `reset()`).
3. **M13 — campaign state serialization.** `GameManager.to_dict()` /
   `from_dict()` round-trip parts, clues, coins, set/level and completion,
   with malformed-input fuzzing (bad types, out-of-range values, duplicates).
4. **M11 — bus layout and volume wiring.** Added `default_bus_layout.tres`
   (`Music` + `SFX` buses) and routed both players per bus; added
   `AudioManager.set_music_volume()/set_sfx_volume()/apply_settings()` with
   clamped dB conversion, plus `SettingsStore.to_dict()/apply_to()` so settings
   actually reach `AudioServer`.
5. **M14 — 100% fuzz coverage gate.** `check_fuzz_coverage.py` now requires
   every core script (not just `game_manager.gd`) to be fuzz-tested; new fuzz
   suites cover `weapon`, `audio_manager`, `scene_manager` and `main_menu`.
6. **M14 — function-level unit coverage gate.** New `check-func-coverage`
   requires every function under `scripts/` to be called from a test of its own
   script (83/83); `check-fuzz-coverage` and `check-func-coverage` are part of
   `make check` and therefore of CI and the pre-commit hook.
7. **Small hardening.** `SceneManager.go_to()` treats blank paths as no-ops,
   the deliberately-failing scene load is asserted with GUT's error tracker,
   and `weapon.gd` documents that a weapon with no ammo provider is unlimited
   (melee) rather than leaving that as an accidental infinite-ammo bug.

### Memory-leak audit

- Orphan guard reports **0** unreleased objects across the whole suite
  (`make check-orphans`, 170 tests), including every new fixture.
- All `Node`-derived test fixtures use `add_child_autofree()` or an explicit
  `free()`; `RandomNumberGenerator`/`RefCounted` fixtures are collectable.
- Production scripts allocate children only in `audio_manager._ready()` (freed
  with the singleton) and never connect signals without an owner; the new work
  adds no timers, threads, or per-frame allocations.
- The 50x menu instantiation fuzz and the repeated `GameManager` round-trips
  add no unbounded state (asserted: no duplicate parts, no leaked nodes).
- No `Object` leaks, no unbounded caches, no signal-handler accumulation
  detected in the recent work.

### Remaining gaps (prioritized)

#### Blocking gameplay (P0)

1. No player controller, camera, or input map (M1) — every gameplay system is
   an unwired library; nothing is playable beyond the menu and a blockout level.
2. No level content: 1 of 18 levels exists and it is an empty CSG blockout (M4).
3. Boss-defeat reward flow does not exist: pickups, part reclamation, and clue
   drops are never triggered by combat (M2/M5).

#### Correctness/consistency (P1)

1. Settings have no UI: `music_volume`/`sfx_volume` are stored and now applied
   to `AudioServer`, but there is no settings screen or slider to move them
   (M11/M12); `colorblind` is stored and consumed by nothing.
2. `pickup.apply_to()` ignores `EQUIPMENT` and `AMMO` pickup types (documented
   no-op) — the enum promises four types, two do nothing.
3. Python utility coverage is 74% against a stated 100% target; `serve_web.py`
   (43%), `check_parse.py` (49%) and `check_bg.py` (66%) are the gaps.
4. Coverage is enforced at script/function/fuzz granularity — no line/branch
   tool is wired up, so the "100% coverage" wording in §9 of `docs/design.md`
   should be qualified or backed by a real line-coverage tool.

#### DevSecOps and release (P2)

1. Third-party GitHub Actions are tag-pinned, not SHA-pinned; no secret
   scanning, dependency audit, SAST, `CODEOWNERS`, or `CONTRIBUTING.md` (M0).
2. No export has been validated in this pass — `make build-web`/`build-linux`
   and the Pages workflow are unexercised, and exported builds are untested (M15).
3. Audio has a bus layout but still no tracks, SFX assets, or intensity
   system (M11).
4. `docs/design.md` §1 says "666 levels (three sets of six)" while §4 states
   18 levels total — reconcile the wording.
5. Dead-code scanning is limited to duplicate basenames; the new
   `check-func-coverage` catches unused functions, but unused *variables* and
   unreachable branches are still not scanned.
