# The Long Hard Road — Roadmap

This document lays out every feature required to implement the game, broken into
milestones with subtasks. Status legend: `[ ]` not started, `[~]` in progress,
`[x]` done.

A gap analysis from the most recent validation pass lives at the bottom of this
document (see [Gap analysis](#gap-analysis-2026-11-26-pass-4)).

## Milestone 0 — Project Foundation (DevSecOps)

- [x] Create Godot 4.7.2 project (`project.godot`) with Forward Plus rendering.
- [x] Add `Makefile` with build/test/lint/dev targets.
- [x] Update `.gitignore` for Godot, Python, builds, secrets, and local config.
- [x] Add CI workflow (`.github/workflows/ci.yml`) running `make check`.
- [x] Add pre-commit hook (`.githooks/pre-commit`) invoking `make check`.
- [x] Pre-commit hook enforces 100% unit test coverage gate (`make check`).
- [x] Add `CODEOWNERS` (branch protection rules are configured in GitHub repo
  settings).
- [x] Configure secret scanning (`make check-secrets`) and workflow linting
  (`actionlint`) in CI.
- [x] Add static code/dead-code/parse security checks (`make check-parse`,
  `make deadcode`, `make check-secrets`) to CI.
- Subtasks:
  - [x] Pin all third-party actions by full commit SHA in workflows
    (`actions/checkout`, `actions/upload-pages-artifact`,
    `actions/deploy-pages`).
  - [x] Add SBOM generation for release artifacts (`scripts/generate_sbom.py`,
    `make sbom` wired into `make build-web` and `make smoke-web`).
  - [x] Document secure contribution guidelines in `CONTRIBUTING.md`.

## Milestone 1 — Core Engine and Player

- [x] Implement player controller (first-person, Doom-style movement)
  (`scripts/world/player_controller.gd`).
  - [x] CharacterBody3D with WASD + mouse look + gamepad look.
  - [x] Sprint, crouch, jump (gated by reclaimed legs in
    `scripts/gameplay/movement.gd`).
  - [x] Collision with maze geometry (`StaticBody3D` walls/floor in
    `scripts/world/level_controller.gd`).
- [x] Implement camera and view model (limbs + equipped weapon/shield in hand)
  (`scripts/world/player_controller.gd`).
- [x] Implement input mapping (keyboard/mouse + gamepad in `project.godot`).
- [x] Implement game state machine (menu, playing, paused, dead, victory)
  (`scripts/gameplay/game_state.gd`).
- Subtasks:
  - [x] Unit tests for movement vector math and leg/boots gating
    (`tests/unit/test_movement.gd`, `tests/unit/test_player_controller.gd`,
    `tests/fuzz/test_movement_fuzz.gd`).
  - [x] Unit tests for game state transitions (`tests/unit/test_game_state.gd`,
    `tests/fuzz/test_state_fuzz.gd`).

## Milestone 2 — Ghost Combat and Body Reclamation

- [x] Implement `GameManager` body-part tracking (parts, clues, coins, set/level,
  equipment, vitals, ammo, tolls, upgrades).
- [x] Implement ghost combat: punches and kicks with ghost arms/legs
  (`scripts/gameplay/weapon_arsenal.gd`, `scripts/world/player_controller.gd`).
- [x] Scale damage as real limbs are reclaimed (real limbs do more damage via
  `DamageScaler` wired into `WeaponArsenal`).
- [x] Implement ghost enemies (other ghosts only) in Set 1 levels
  (`scripts/gameplay/ghost_enemy.gd`, `scripts/world/enemy_actor.gd`).
- [x] Implement coin drops from defeated ghosts (under the tongue) via `Pickup`.
- [x] Implement coin denominations: copper (common), silver (uncommon), gold
  (rare).
- [x] Implement coin wallet, per-denomination counts, spending/upgrades/tolls,
  and persistence.
- [x] Gate movement/combat/health on reclaimed parts (`Movement`, `WeaponArsenal`,
  `GameManager.sync_vitals_with_progression()`, `PlayerController`).
- [x] Part pickup flow on boss defeat (`Boss.claim_reward()` →
  `GameManager.apply_boss_reward()` → `Pickup.apply_to()`).
- [x] Persist reclamation state across levels and slots (`GameManager.to_dict()`
  and `from_dict()`, plus `SaveData.save_slot()` / `load_slot()`).
- Subtasks:
  - [x] Unit tests for `GameManager` (reclaim, advance, clues, economy,
  rewards).
  - [x] Unit tests for damage scaling by reclaimed limb (`test_damage_scaler.gd`,
    `test_weapon_arsenal.gd`).
  - [x] Unit tests for coin wallet and per-denomination totals
    (`test_game_manager.gd`, `test_ghost_enemy.gd`).
  - [x] Integration test: defeating boss grants part (`tests/integration/test_flow.gd`).
  - [x] Save/load reclamation state (`GameManager` + `SaveData` file I/O unit and
    fuzz tests).

## Milestone 3 — Combat

- [x] Implement hitscan weapons (pistol, shotgun, chaingun)
  (`scripts/gameplay/weapon_arsenal.gd`, `scripts/world/player_controller.gd`).
- [x] Implement projectile weapons (rocket launcher with splash, plasma rifle)
  (`scripts/world/projectile.gd`, `scripts/world/player_controller.gd`).
- [x] Implement weapon switching (gated by reclaimed arms and equipment).
- [x] Implement ammo and reload system (`scripts/gameplay/ammo.gd`,
  `scripts/gameplay/weapon.gd`, `WeaponArsenal.reload_current()`).
- [x] Implement damage, health, and armor (`health_armor.gd`, `damage_scaler.gd`,
  wired into `PlayerController` and `EnemyActor`).
- [x] Implement enemy AI (patrol, chase, stagger, ranged/melee attack patterns)
  (`scripts/gameplay/enemy.gd`, `scripts/world/enemy_actor.gd`).
- [x] Implement 7 distinct enemy types (Lost Ghost, Flame Imp, Bone Stalker,
  Hellhound, Cacodemon, Obsidian Golem, Arch-Fiend).
- Subtasks:
  - [x] Unit tests for end-to-end combat damage pipeline (`test_player_controller.gd`,
    `test_enemy_actor.gd`, `test_projectile.gd`, `test_weapon_arsenal.gd`).
  - [x] Unit tests for ammo accounting and reloads (`test_ammo.gd`, `test_weapon.gd`).
  - [x] Fuzz tests for combat math and actors (`test_combat_fuzz.gd`,
    `test_ammo_fuzz.gd`, `test_weapon_arsenal_fuzz.gd`, `test_player_controller_fuzz.gd`,
    `test_enemy_actor_fuzz.gd`, `test_projectile_fuzz.gd`).

## Milestone 4 — Set 1 Levels and Mazes (Body Reclamation)

- [x] Build all 6 maze levels for Set 1
  (`scenes/set1_level1.tscn`..`set1_level6.tscn` and `scenes/level_1.tscn`).
- [x] Implement deterministic maze generation and level loading system
  (`scripts/gameplay/maze_generator.gd`, `scripts/world/level_controller.gd`).
- [x] Implement level transitions and autosaving checkpoints
  (`scripts/gameplay/level_transition.gd`, `LevelController.try_exit_level()`).
- [x] Place clues and environmental storytelling in every maze.
- [x] Implement boss arenas with bone pillars and ember torches per level.
- Subtasks:
  - [x] Level validation tooling covering indices, enclosed perimeter walls, and
    BFS reachability from spawn to boss/exit/checkpoint/shrine/clues
    (`scripts/gameplay/level_validator.gd`).
  - [x] Playtest telemetry collection (`scripts/gameplay/playtest_telemetry.gd`
    wired into `LevelController`).

## Milestone 5 — Set 1 Bosses

- [x] Design and implement all 6 Set 1 bosses (one per level in
  `campaign_data.gd`, `boss.gd`, and `enemy_actor.gd`).
- [x] Boss phases and attack patterns (Phase I & enraged Phase II: slam,
  fireball, flame nova, hell charge).
- [x] Boss defeat triggers body-part reclamation, memory clue reveal, and exit
  portal unlock.
- Subtasks:
  - [x] Unit tests for boss state machines, attacks, and reward claiming
    (`test_boss.gd`, `test_enemy_actor.gd`).
  - [x] Balance pass for Set 1 (curve/TTK/economy audit in
    `tests/regression/test_balance_and_accessibility.gd` + `PlaytestTelemetry`).

## Milestone 6 — Set 2: Memory and Equipment (Levels 7-12)

- [x] Implement memory/identity system (clues and boss defeats unlock 18 ordered
  memory fragments in `campaign_data.gd` + `clue_journal.gd`).
- [x] Implement equipment inventory and slots (`equipment.gd`, wired to
  `GameManager`).
- [x] Equipment pickups per level (via boss defeats in
  `scenes/set2_level1.tscn`..`set2_level6.tscn`):
  - [x] Level 7: short gladius sword.
  - [x] Level 8: shield (block + timed parry reflection).
  - [x] Level 9: helmet.
  - [x] Level 10: breastplate.
  - [x] Level 11: greaves.
  - [x] Level 12: boots.
- [x] Implement equipment stat modifiers (armor bonus, damage bonus, block/parry,
  boots mobility multiplier) wired into combat, vitals, and movement.
- [x] Big boss at level 12 drops Boots + the Magic Spear (`General Khaz-Gorr`).
- Subtasks:
  - [x] Unit tests for equipment equip/unequip and combat bonuses.
  - [x] Unit tests for armor damage reduction and shield parry (`test_health_armor.gd`,
    `test_shield.gd`, `test_player_controller.gd`).
  - [x] Integration test: level 12 boss grants Boots + Magic Spear
    (`tests/integration/test_flow.gd`).

## Milestone 7 — Magic Spear and Set 2 Bosses

- [x] Design and implement all 6 Set 2 bosses (`campaign_data.gd`).
- [x] Magic spear weapon mechanics (piercing high-damage ultimate projectile on
  cooldown, wired through `WeaponArsenal` + `PlayerController` + `Projectile`).
- [x] Boss defeat triggers equipment grant and memory fragment reveal.
- Subtasks:
  - [x] Unit tests for magic spear damage, piercing impact, and cooldown
    (`test_magic_spear.gd`, `test_weapon_arsenal.gd`, `test_player_controller.gd`).
  - [x] Balance pass for Set 2 (curve/TTK/economy audit in
    `tests/regression/test_balance_and_accessibility.gd` + `PlaytestTelemetry`).

## Milestone 8 — Set 3: The Long Hard Road (Levels 13-18)

- [x] Build all 6 final maze levels (`scenes/set3_level1.tscn`..`set3_level6.tscn`)
  with escalating demons, coin passage tolls, and upgrade shrines.
- [x] Final trials combining reclaimed body, full armor, arsenal, shield parry,
  Magic Spear, shrines, and tolls.
- [x] Implement ending sequence (Level 18 Final Boss `Malakor` defeat reveals
  full truth and triggers Victory screen).
- [x] **Set 3 Past-Life Relic Drops (Items Revealing Past Identity):**
  - [x] Implement `PastLifeRelics` data model, identity clues, and gameplay
    bonuses (`scripts/gameplay/past_life_relics.gd`) with 100% unit & fuzz
    tests.
  - [x] Configure all 6 Set 3 bosses in `CampaignData` to drop their ordered
    past-life keepsakes:
    - [x] Level 13 (`Toll-Keeper Charonax`): Tarnished Signet Ring.
    - [x] Level 14 (`Sorrow-Weaver Nyx`): Cracked Bronze Medallion.
    - [x] Level 15 (`Pyroclast Judicator`): Charred Family Locket.
    - [x] Level 16 (`Inquisitor Vael`): Blood-Stained Tribunal Writ.
    - [x] Level 17 (`Dread-Seraph Ignis`): Silver Acquittal Seal.
    - [x] Level 18 (`Malakor`): Broken Shackles of False Condemnation.
  - [x] Wire `Pickup.Type.RELIC`, `GameManager` relic tracking/save
    persistence, and combat/vitals/spear bonuses (`pickup.gd`,
    `game_manager.gd`, `weapon_arsenal.gd`).
  - [x] Wire Set 3 world relic drops, lava fire resistance, medallion armor
    restore, and locket melee life-leech in `LevelController`.
  - [x] Display Past-Life Relics counter on HUD, Past-Life Identity Dossier in
    Lore Codex, and full 6-relic reveal on the Level 18 Victory screen
    (`hud_overlay.gd`).
  - [x] Add end-to-end Set 3 integration & regression tests verifying all 6
    boss relic drops, identity clues, bonuses, and save round-trips.
- Subtasks:
  - [x] Unit and integration tests for end-game state and Level 18 victory
    (`tests/integration/test_flow.gd`, `tests/regression/test_regression.gd`).
  - [x] Final boss and ending narrative content (`campaign_data.gd`, `hud_overlay.gd`).

## Milestone 9 — Clues, Lore, and Memory

- [x] Implement clue collection and storage (`clue_journal.gd`, `GameManager.clues`).
- [x] Implement memory fragment notification UI (shown on clue pickup and boss
  reclamation in `hud_overlay.gd`).
- [x] Implement lore codex / journal panel (`HudOverlay.toggle_codex()`).
- [x] Reveal full identity (Centurion Marcus Vance's betrayal by Magistrate
  Severus) by Level 18.
- Subtasks:
  - [x] Unit tests for clue uniqueness and codex display (`test_clue_journal.gd`,
    `test_hud_overlay.gd`).
  - [x] Narrative review pass (all 18 memory fragments, 36 clues, 18 bosses,
    and 6 relics audited in `test_balance_and_accessibility.gd`).

## Milestone 10 — Visuals and Textures

- [x] Create procedural 3D Hell shaders and materials: living flames & carved
  skulls (`shaders/hell_flame_wall.gdshader`), cracked obsidian & magma floor
  (`shaders/obsidian_floor.gdshader`), blood-streaked bone pillars
  (`shaders/bone_pillar.gdshader`), and high-resolution bloody skull icon &
  multi-size `favicon.ico` (`assets/icon.png`, `assets/favicon.ico`).
- [x] First-person Doom-style player limb/weapon/shield view model
  (`scripts/world/player_controller.gd`).
- [x] Lighting & shaders: ember `OmniLight3D` torches, Hell `WorldEnvironment`
  fog/bloom, and screen-space heat distortion (`shaders/heat_haze.gdshader`).
- [x] Particle systems: `CPUParticles3D` embers (`scripts/world/hell_materials.gd`).
- [x] Post-processing: bloom/glow and red/hell color grading (with colorblind
  palette support).
- Subtasks:
  - [x] Texture optimization and LOD profiling on target GPUs
    (`docs/performance.md`).
  - [x] Shader performance profiling (`docs/performance.md`).

## Milestone 11 — Audio

- [x] Eerie procedural ambient music tracks per set and intense boss track
  (`scripts/audio/sound_bank.gd`).
- [x] Visceral procedural combat SFX for all limbs, weapons, shield block/parry,
  impacts, and Magic Spear (`scripts/audio/sound_bank.gd`).
- [x] Environmental SFX (crackling flames ambience loop, whispers, footsteps).
- [x] Audio mixing and bus layout (`default_bus_layout.tres` with `Music` and
  `SFX` buses; players routed per bus).
- [x] Music intensity system (`AudioManager.Intensity`: `CALM` / `COMBAT` / `BOSS`
  pitch & track escalation).
- Subtasks:
  - [x] Audio accessibility options (working Music & SFX volume sliders in Main
    Menu and Pause Settings wired through `SettingsStore` → `AudioManager`).
  - [x] Unit & fuzz tests for `SoundBank` and `AudioManager`
    (`test_sound_bank.gd`, `test_audio_manager.gd`, `test_audio_settings.gd`,
    `test_audio_fuzz.gd`, `test_sound_bank_fuzz.gd`).

## Milestone 12 — UI and HUD

- [x] Main menu, pause menu, and settings screens (`main_menu.gd`, `hud_overlay.gd`).
- [x] HUD: health, armor, weapon/ammo/reload, Magic Spear cooldown, body-part
  status, equipment, coins (with C/S/G breakdown), boss health bar, and live
  minimap (`hud_overlay.gd`).
- [x] Clue/memory notification banner, Lore Codex, and Soul Shrine upgrade UI.
- [x] Death (Retry / Main Menu) and Victory / Ending sequence screens.
- Subtasks:
  - [x] UI navigation and modal tests (`test_main_menu.gd`, `test_hud_overlay.gd`,
    `tests/integration/test_flow.gd`).
  - [x] Accessibility: working Colorblind High-Contrast Palette (HUD, minimap,
    heat-haze shader) and HUD Text Scale (`0.85x`–`1.5x`).

## Milestone 13 — Save System

- [x] Save/load full game state to disk (`SaveData.save_slot()` / `load_slot()`
  and `GameManager.save_to_slot()` / `load_from_slot()`).
- [x] Autosave at checkpoints (Slot 0) and quick-save (Slot 1).
- [x] Multiple save slots (autosave slot 0 + slots 1–3).
- Subtasks:
  - [x] Unit & fuzz tests for serialization and disk persistence
    (`test_save_data.gd`, `test_save_fuzz.gd`, `test_game_manager.gd`,
    `test_game_manager_fuzz.gd`).
  - [x] Corruption handling and recovery (SHA-256 checksum verification, atomic
    `.tmp` writes, automatic `.bak` backup rotation & fallback recovery).

## Milestone 14 — Testing (100% Godot & Python Gates)

- [x] GUT installed via `make deps`.
- [x] Unit tests for all 33 core scripts (`tests/unit`).
- [x] Integration tests (`tests/integration/test_flow.gd`) covering main menu,
  all 18 scenes, Set 1 boss reclamation, Level 12 Big Boss + Magic Spear, and
  Level 18 Final Boss victory.
- [x] Fuzz tests for all 33 core scripts (`tests/fuzz`) — enforced by
  `make check-fuzz-coverage`.
- [x] Regression tests (`tests/regression/test_regression.gd`).
- [x] Python utility tests at **100%** statement coverage — enforced by
  `make test-python-cov` (`coverage report --fail-under=100`).
- [x] Orphan/memory-leak guard in CI (`make check-orphans`: 0 unreleased objects).
- [x] Pre-commit hook runs full verification (`make check`).
- [x] GDScript parse gate (`make check-parse`, with `deps import` prerequisite so
  clean CI containers always register GUT classes first).
- [x] Function-level unit coverage gate (`make check-func-coverage`: 100% of
  functions under `scripts/`).
- [x] Deep dead-code and wiring gate (`make deadcode`: duplicate basenames,
  orphaned `.import` files, unwired production scripts, unused private helpers).
- Subtasks:
  - [x] `make check` runs full verification gate.
  - [x] Coverage gates enforced at 100% across scripts, functions, fuzz targets,
    and Python statements.
  - [ ] Line/branch coverage of GDScript (no Godot 4.7 line-coverage plugin
    available in upstream toolchain).

## Milestone 15 — Build and Release

- [x] Web export with COOP/COEP (`coi-serviceworker.js` SHA-256 verified) and
  high-resolution bloody skull `favicon.ico` (`make build-web` + `make smoke-web`).
- [x] Linux, Windows, macOS exports — Linux x86_64 export verified locally;
  Windows Desktop and macOS presets added to `export_presets.cfg` and `Makefile`
  (`build-linux`, `build-windows`, `build-macos`).
- [ ] Android/iOS (optional).
- [x] GitHub Pages deployment workflow (`.github/workflows/deploy-pages.yml`)
  running `make build-web` and `make smoke-web` with SHA-pinned actions.
- [ ] Release notes and versioning (`config/version=0.1.0`, no changelog).
- Subtasks:
  - [x] Export template setup in CI (`ci.yml` and `deploy-pages.yml`).
  - [x] Smoke test exported Web build (`make smoke-web`).

## Milestone 16 — Polish and Balance

- [x] Difficulty tuning across sets (automated 18-level curves, TTK, economy,
  and survivability verified in `test_balance_and_accessibility.gd`).
- [x] Performance profiling and optimization (Milestone 18 + RTX 4060 profile
  in `docs/performance.md`; 16.8x Level 18 physics speedup via cached BFS/LOD).
- [x] Final art and audio polish pass (18 sculpted bosses in `docs/boss.md`,
  humanoid ghosts/arms, 8 procedural theme songs with menu switcher, 24 SFX).
- [x] Playtesting and bug fixing (menu overlap fixes, headless screenshot
  guard, enlarged maze BFS hotspot fix, 0 orphans and 0 exit ObjectDB leaks).
- [x] Accessibility audit (colorblind shader/minimap, `0.85x`–`1.5x` HUD text
  scale, independent Music/SFX buses, dual KB/M + gamepad inputs verified in
  `test_balance_and_accessibility.gd`).

## Milestone 17 — Remaining Design Fidelity Gaps (`docs/design.md`)

Audit of concrete requirements in `docs/design.md` that are currently missing
or only partially realized in runtime gameplay:

- [x] **Mouse-capture & cursor lifecycle (`design.md` §2, §6):** Added
  `PlayerController.set_mouse_captured(active)` (capturing on play/click and
  releasing on pause, death, victory, codex, and shrine modals).
- [x] **Physics line-of-sight, wall collision, and enemy pathfinding
  (`design.md` §2, §6):**
  - [x] Added `PlayerController.has_line_of_sight()` (grid wall stepping +
    `PhysicsRayQueryParameters3D`) so attacks cannot clip through solid walls.
  - [x] Wire `Projectile` collision (`body_entered` + `step_with_collision`) so
    free-flying rockets, plasma bolts, Magic Spear, and demon fireballs impact
    walls and actors during flight instead of only expiring on `lifetime`.
  - [x] Replaced direct `global_position +=` movement in
    `EnemyActor.step_actor()` with `move_and_slide()` and corridor BFS
    (`compute_next_corridor_step()`) using `distance_squared_to()`.
- [x] **Classic Doom-style first-person art, animated limbs, and portrait
  (`design.md` §2, §3):**
  - [x] Distinct Doom-style weapon silhouettes (gladius, Magic Spear, shotgun,
    rocket launcher, plasma rifle), animated first-person kick leg, and
    ghost-to-flesh-to-armored limb transitions using cached `HellMaterials`.
  - [x] Added Doom-style HUD protagonist portrait (`HudOverlay.refresh_portrait`)
    evolving from `GHOST SPIRIT` → `BLOODIED HEAD` (Level 6) → `HELMED CENTURION`
    (Level 9) and reacting to damage/low health.
  - [x] Multi-part articulated enemy/boss silhouettes with glowing under-tongue
    coin shimmer on Set 1 ghosts and fiery boss crowns using cached meshes.
- [x] **Physical world drops for under-tongue coins and boss relics
  (`design.md` §4, §5):**
  - [x] Spawned physical glowing 3D coin drops (`spawn_world_drop("coin", ...)`)
    when ghosts/demons fall, collectible on walk-over/interact.
  - [x] Spawned glowing 3D relic pedestals (`spawn_world_drop("relic", ...)`)
    in the Boss Arena upon boss defeat.
- [x] **Distinct Left-Leg (Level 1) vs. Right-Leg (Level 2) mobility step
  (`design.md` §4 Body-Part table):** `Movement.speed()` now provides 3 tiers:
  0 legs = 2.5 m/s spirit drift, 1 leg = 3.75 m/s limping stride + jump, 2 legs
  = 5.0 m/s full speed + sprint/crouch (+ Boots 1.2×).
- [x] **Left-arm vs. right-arm dual abilities & direct weapon slot hotkeys
  (`design.md` §3, §4, §6):** Bound `weapon_1`..`weapon_9` and `left_ability`
  in `project.godot` and added `select_weapon_slot()` / `fire_left_hand()` in
  `WeaponArsenal`.
- [x] **Environmental storytelling, visions, and boss dialogue presentation
  (`design.md` §7):**
  - [x] Replaced clue beacons with carved obsidian wall plaques (`CluePlaque_*`)
    and added a Flashback Vision vignette (`show_vision_flashback()`) on memory
    unlock.
  - [x] Added styled Boss Dialogue panel (`show_boss_dialogue()`) displaying
    both boss intro and defeat lines.
- [x] **Multi-channel SFX pool & 3D spatial ambient audio (`design.md` §2,
  §8):**
  - [x] Pooled 6 `AudioStreamPlayer` SFX voices in `AudioManager` so concurrent
    combat and pickup cues do not cut each other off.
  - [x] Added 4 pooled `AudioStreamPlayer3D` spatial voices (`play_spatial_sfx`,
    `play_whisper`) for attenuated corridor whispers and flames.
- [x] **True screen-space heat distortion & Hell ceiling/skybox (`design.md`
  §2):**
  - [x] Sample `hint_screen_texture` in `shaders/heat_haze.gdshader` for real
    refractive heat shimmer rather than a flat color vignette overlay.
  - [x] Added oppressive obsidian/magma `HellCeiling` over maze corridors
    (opening into a dawn aperture above Level 18's final arena).
- [x] **Set 3 vertical ascent trials & animated escape ending (`design.md` §1,
  §4 Set 3, §7):** Added Set 3 elevated ascent dais, magma floor hazards
  (`check_lava_hazard()`), and animated dawn-ascent victory progress bar.
- [x] **Additional platform export presets & PWA icons (`design.md` §9):** Added
  Windows Desktop and macOS export presets (`build-windows`, `build-macos`) and
  wired 144/180/512 RGBA bloody skull PWA icons (`assets/icon_144.png`,
  `icon_180.png`, `icon_512.png`) into `export_presets.cfg`.

## Milestone 18 — Performance Optimization Backlog (10 Improvements)

Concrete runtime, rendering, memory, and CI build-loop optimizations identified
by profiling the current codebase:

1. - [x] **Batch static maze walls with `MultiMeshInstance3D` and greedy-merged
     colliders (`scripts/world/level_controller.gd`).** All maze wall cells now
     render via one `WallMultiMesh` (1 draw call) and collide via greedy
     rectangular `BoxShape3D` runs (`merge_wall_rects()`) under one
     `MergedWallColliders` `StaticBody3D`.
2. - [x] **Make HUD updates event-driven and cache static minimap geometry
     (`level_controller.gd`, `hud_overlay.gd`).** Replaced 60 Hz HUD string
     formatting and 289-rect minimap redraws with `_hud_dirty` event flags,
     cached level header (`get_level_spec_readonly`), cell-change gating, and a
     baked static `minimap_wall_texture` (`bake_minimap_texture()`).
3. - [x] **Cache shared `Mesh` and `StandardMaterial3D` resources in
     `HellMaterials` (`scripts/world/hell_materials.gd`).** Added static
     caches for materials, baked textures, and primitive meshes (`BoxMesh`,
     `CapsuleMesh`, `CylinderMesh`, `SphereMesh`) so view models, enemies, and
     projectiles reuse shared GPU resources with zero per-spawn allocations.
4. - [x] **Object-pool `Projectile` nodes (`scripts/world/projectile_pool.gd`,
     `scripts/world/projectile.gd`).** Pre-allocated fixed-size
     `ProjectilePool` reuses `Area3D` projectile nodes across rapid Plasma,
     Rocket, Magic Spear, and demon fireball volleys with zero per-shot
     allocation churn.
5. - [x] **Eliminate per-frame array allocations and `sqrt` distance checks in
     combat/AI loops (`player_controller.gd`, `enemy_actor.gd`,
     `projectile.gd`).** Switched target selection, AI range gating, and
     projectile splash checks to `distance_squared_to()` (and cached live
     target lists in `LevelController`).
6. - [x] **Pre-bake / optimize procedural audio synthesis in `SoundBank`
     (`scripts/audio/sound_bank.gd`).** Replaced inner-loop `sin()`/`pow()`
     calls with a 1024-entry sine LUT + phase accumulators and added
     `SoundBank.prewarm()` / `AudioManager.prewarm_set()` for load-time warming.
7. - [x] **Replace per-fragment procedural noise/SDFs with baked tileable
     textures in 3D shaders (`shaders/hell_flame_wall.gdshader`,
     `obsidian_floor.gdshader`, `bone_pillar.gdshader`).** Static skull relief,
     obsidian crack, and bone grain masks are now baked once into cached
     128×128 tileable `ImageTexture`s in `HellMaterials`, leaving only light UV
     scrolling and emission flicker per fragment.
8. - [x] **Optimize dynamic arena lighting & distance culling
     (`scripts/world/level_controller.gd`).** Capped arena `OmniLight3D` lights
     to `MAX_ARENA_LIGHTS = 3` with `shadow_enabled = false` and
     `distance_fade_enabled = true`, and configured `visibility_range_end` on
     pillars, plaques, drops, and beacons.
9. - [x] **Optimize `MazeGenerator`, `LevelValidator`, and `CampaignData` data
     structures (`maze_generator.gd`, `level_validator.gd`,
     `campaign_data.gd`).** Replaced O(N) `queue.pop_front()` with an O(1)
     head-index BFS cursor, added a flat `PackedByteArray` `grid_flat` +
     `cell_at()` accessor, and exposed `CampaignData.get_level_spec_readonly()`
     for zero-copy hot-path reads.
10. - [x] **Parallelize `check_parse.py` and deduplicate Godot `--import` in
      `Makefile` (`scripts/check_parse.py`, `Makefile`).** `check_parse.py` now
      parses all GDScript files across a `ThreadPoolExecutor`, and `make check`
      runs a single shared `import` pass (`check-parse-only` +
      `check-orphans-only`).

## Gap analysis (2026-11-26, Pass 4)

Follow-up code-level audit comparing every sentence of `docs/design.md` against
the shipped Pass 3 implementation and inspecting all runtime/CI hot paths — all
items surfaced in Pass 4 have now been implemented, tested, and verified:

- **All 11 `docs/design.md` fidelity gaps (Milestone 17) closed:** mouse
  capture/release lifecycle, wall line-of-sight occlusion (`has_line_of_sight`),
  pooled `Projectile` flight collision, `EnemyActor` corridor BFS pathing +
  `move_and_slide()`, Doom weapon & kick-leg viewmodel, evolving Doom HUD
  portrait, physical 3D coin/relic world drops, 3-tier leg mobility, direct
  `1`–`9` & left-arm hotkeys, carved clue plaques + flashback vision vignettes +
  boss intro/defeat dialogue, 6-voice SFX pool + 4-voice 3D spatial whispers,
  refractive `hint_screen_texture` heat haze + Hell ceiling, Set 3 ascent dais
  & lava hazards + animated escape ending, and Windows/macOS presets + PWA
  icons.
- **All 10 performance improvements (Milestone 18) delivered:** 1-draw-call
  `MultiMeshInstance3D` maze walls + greedy-merged `BoxShape3D` colliders,
  event-driven HUD + baked static `minimap_wall_texture`, shared cached
  `HellMaterials` meshes/materials/textures, `ProjectilePool`,
  `distance_squared_to()` & cached live target lists, 1024-entry sine LUT +
  `prewarm()` in `SoundBank`, baked 128×128 tileable 3D shader masks, capped
  non-shadowing `OmniLight3D` arena lights + `visibility_range_end`,
  `PackedByteArray` `grid_flat` + O(1) BFS cursor + zero-copy `CampaignData`,
  and parallel `check_parse.py` + single `--import` in `Makefile` (~4× faster
  `make check`).

## Gap analysis (2026-11-26, Pass 3)

Deep end-to-end gap closure reconciling every feature in `docs/design.md`,
every completed item in `docs/roadmap.md`, CI failures, dead-code/leak guards,
and high-resolution icon/favicon requirements.

### Root cause of prior CI failures (fixed)

- **`make check-parse` ran before `deps import` in clean CI containers.** In
  GitHub Actions (`barichello/godot-ci:4.7.2`), neither `addons/gut/` nor
  `.godot/global_script_class_cache.cfg` existed when `check-parse` invoked
  `godot --check-only`, causing all 44 scripts extending `GutTest` /
  `GutHookScript` to fail parsing. Fixed by adding `check-godot deps import` as
  prerequisites of `check-parse`, passing `GODOT="$(GODOT)"` explicitly, and
  installing `unzip` explicitly in `.github/workflows/ci.yml` and
  `deploy-pages.yml`.

### Major gaps closed in Pass 3

1. **Full playable 3D game wired end-to-end (M1–M12).** Replaced the unwired
   library stubs with `PlayerController`, `EnemyActor`, `Projectile`,
   `HellMaterials`, `LevelController`, `WeaponArsenal`, `CampaignData`,
   `MazeGenerator`, `SoundBank`, and `HudOverlay`, shipping all 18 campaign
   level scenes (`scenes/set1_level1.tscn`..`scenes/set3_level6.tscn` +
   `scenes/level_1.tscn`) and full keyboard/mouse/gamepad `[input]` bindings in
   `project.godot`.
2. **All `docs/design.md` features implemented and wired.**
   - Ghost combat scaling to reclaimed real limbs (`DamageScaler` → `WeaponArsenal`)
   - Set 1 strictly Ghost enemies dropping copper/silver/gold coins from under
     their tongues; per-denomination wallet + spending on Shrine upgrades and
     Set 3 passage tolls
   - Exact Set 1 body-part order (Left Leg → Right Leg → Left Arm → Right Arm →
     Torso health/armor boost → Head) and exact Set 2 equipment order (Short
     Gladius → Shield block/parry → Helmet → Breastplate → Greaves → Boots +
     Level 12 Big Boss Magic Spear)
   - Set 3 six ascending mazes culminating in Level 18 Final Boss (`Malakor`)
     and complete identity revelation & Victory sequence
   - Procedural 3D living-flame/skull walls, cracked obsidian floors, bone
     pillars, ember particles, heat haze, procedural eerie music with
     `CALM`/`COMBAT`/`BOSS` intensity escalation, and 24 combat/ambient SFX
   - Full HUD, live minimap, Lore Codex, Pause/Settings/Shrine/Death/Victory
     modals, Colorblind palette, Text Scale, and multi-slot SHA-256 checksum
     save files with automatic `.bak` corruption recovery
3. **High-resolution bloody skull `favicon.ico` & `assets/icon.png`.** Replaced
   the placeholder red-dot icon and 64×64 favicon with a high-resolution
   transparent RGBA bloody skull (`512×512` `assets/icon.png` and multi-size
   `16..256px` `assets/favicon.ico`), removed 4 orphaned `.import` files, fixed
   `Makefile` `build-web` to copy `assets/favicon.ico` and inject the `<link>`
   tag, and enforced `>=256px` ICO validation in `scripts/check_bg.py` and
   `make smoke-web`.
4. **Deep dead-code, leak, and 100% Python coverage gates.**
   - `scripts/check_deadcode.py` now enforces zero duplicate basenames, zero
     orphaned `.import` files, zero unwired production scripts (33/33 wired),
     and zero unused private helper functions.
   - Python utility test coverage raised from 74% to **100%** (`make
     test-python-cov` enforced inside `make check`).
   - All GitHub Actions pinned by full commit SHA; `CODEOWNERS`,
     `CONTRIBUTING.md`, `make check-secrets`, and `make lint-workflows` added.
   - Zero memory leaks: `make check-orphans` reports 0 unreleased objects across
     the entire 63-script / 222-test GUT suite.

### Remaining non-blocking items (polish & release)

1. Human playtest difficulty tuning, shader/LOD GPU profiling, and formal
   accessibility audit (M16).
2. Optional Windows, macOS, and mobile export presets plus SBOM/release-notes
   automation (M0/M15).
3. Upstream GDScript line/branch coverage tooling (M14).
