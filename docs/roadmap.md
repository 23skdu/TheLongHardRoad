# The Long Hard Road — Roadmap

This project is released under the [Unlicense](https://unlicense.org).

This document tracks all completed work, gap analyses, and planned visual
upgrades. Completed Milestones 0-18 and `v1.1.0` are verified with `make check`
(270 tests, 0 orphans, 0 exit leaks, 100% script/function/fuzz/Python coverage,
plus runtime GDScript line and branch coverage).

## Status

- **Milestones 0-18 & `v1.1.0` core campaign:** 100% complete and verified.
- **Upcoming Visual Milestone:** High-Polygon Realistic Boss Overhaul (18
  bosses + shared PBR/rigging/LOD pipeline; detailed specs in `docs/boss.md`).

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
    >=65% branch; currently 90.8% lines / 67.9% branches across all 39 core
    scripts) with LCOV/JSON export (`make gd-coverage`) and 100% Python unit
    test coverage.

## Recent Updates (2026-12-31)

- More health draughts: denser pickup spawns, health-heavy Set 1 mazes, and
  two extra arena draughts on Level 2.
- Defeating any boss fully restores health and permanently grants +10 max
  health and +10 max armor rating per boss (persisted in saves).
- Characters no longer need to pick items up with `E`: health boosts, ammo,
  coin/relic drops, lore clues, and checkpoints all trigger on walk-over
  (`collect_nearby_*()` / `check_checkpoint()` in `LevelController`); only the
  Soul Shrine shop still uses `E`.
- Health gains are now obvious: green heal flash, floating `+N HP` label,
  "Health restored" banner, and a `heal_pickup` chime
  (`HudOverlay.trigger_heal_feedback()`, `heal_flash` shader uniform).
- Health pickups passed over at full health stay in place until needed.

## Improvement Roadmap (2026-12-31) — 10 Steps

Deep analysis of the game and code: no TODO debt remains; the largest
files are `hud_overlay.gd` (1144 lines) and `level_controller.gd` (1010
lines), and every core system (192+ unit tests, fuzz gates, 92% GDScript
line coverage) is in place. The remaining gains are game feel and
readability: kills currently vanish instantly, hits give little feedback,
enemies can stack on one cell, the minimap hides the exit, and healing is
the only pickup with a strong signal. Each step below is implemented with
tests and committed separately; this roadmap commit is pushed first.

- [x] **Step 1 — Death animations:** killed ghosts, demons, and bosses
  fall, spin, flail, sink, and shrink over ~0.85s (1.3s for bosses)
  instead of vanishing instantly (`EnemyActor._start_death_animation()`).
- [x] **Step 2 — Hit reaction:** non-lethal damage punches the target's
  scale/rig briefly so every landed hit reads clearly.
- [x] **Step 3 — Boss enrage visual:** entering Phase II triggers a 1s
  boss pulse (accent spin + rig flare), not just a banner and roar.
- [x] **Step 4 — Enemy separation:** `LevelController.separate_enemies()`
  pushes overlapping enemies apart so packs never occupy one cell.
- [x] **Step 5 — Armor pickups:** blue walk-over pickups restore 20 armor
  in Sets 2-3 (`Pickup.Type.ARMOR`), left in place at full armor.
- [x] **Step 6 — Pickup magnetism:** nearby uncollected pickups drift
  toward the player within 4m, reinforcing walk-over collection.
- [x] **Step 7 — Hitmarker:** a brief crosshair hitmarker flashes on HUD
  whenever a player attack lands (`HudOverlay.trigger_hitmarker()`).
- [x] **Step 8 — Minimap markers:** exit portal (purple) and checkpoint
  (cyan) markers drawn on the live minimap alongside player and boss.
- [x] **Step 9 — Low-health heartbeat:** below 25% HP the screen-edge
  vignette pulses like a heartbeat until healed above the threshold.
- [x] **Step 10 — Auto-pause on focus loss:** losing window focus during
  play opens the pause menu, matching the Esc pause path.

## Recent Updates (2026-12-09)

- Main menu start button renamed to `"Ascend"`.
- Health boosts and ammo pickups (`collect_nearby_pickups()`) are collected
  automatically when walked over (no `E` interact required).
- Defeating a level boss automatically transitions to the next level (unless a
  Set 3 passage toll is not yet paid).

## Gap Analysis (2026-11-27)

Follow-up pass after recent user-requested changes. All items below are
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

## Future Milestone — High-Polygon Boss Visual Overhaul (18 Bosses)

Upgrade all 18 campaign bosses from procedural primitive rigs in
`scripts/world/enemy_actor.gd` (~1.2K-2.4K tris) to sculpted, realistic,
PBR-shaded, skeleton-rigged `.glb` models with 3-tier LODs and Phase II
transformations (matching per-boss blueprints in `docs/boss.md`).

### Shared High-Poly Boss Production Pipeline

- [ ] **Asset & Rigging Pipeline:** Establish Blender-to-Godot 4.7 `glTF 2.0`
  (`.glb`) export standards under `assets/models/bosses/` with standardized
  `Skeleton3D` humanoid/winged/quadruped bone naming, root-motion-free combat
  clips (`idle`, `walk`, `charge`, `melee`, `nova`, `stagger`, `phase2_roar`,
  `death`), and `AnimationTree` state blending in `EnemyActor`.
- [ ] **PBR & Phase II Shader Suite:** Build shared `ShaderMaterial` /
  `StandardMaterial3D` templates supporting packed 2K/4K ORM
  (Occlusion/Roughness/Metallic), tangent-space normal maps, subsurface skin
  scattering, and a Phase II `enrage_factor` uniform driving molten armor
  cracks, emissive pulse, and `GPUParticles3D` ember/ash emitters.
- [ ] **3-Tier LOD & Budget Verification:** Generate `LOD0` (18K-45K tris),
  `LOD1` (9K-22K tris), and `LOD2` (3.5K-9K tris) meshes via Godot mesh LOD /
  decimation, enforcing `< 4.0 ms` frame time on RTX 4060 Vulkan Forward+ and
  WebGL2 compatibility fallbacks in `docs/performance.md`.
- [ ] **Automated Visual & Asset Gates:** Extend `scripts/check_bg.py` /
  `make check` to validate `.glb` integrity, LOD presence, texture dimensions,
  and refresh `docs/images/bosses/boss_01.png`..`boss_18.png` from live
  high-poly renders.

### Set I High-Poly Boss Models (Levels 1-6)

- [ ] **Level 1 — Marrow-Thief Cael (`18K/9K/3.5K` tris):** Sculpt hunched
  ossuary scavenger with exposed spine ridges, curved ram horns, femur-trophy
  leather apron, notched iron cleaver, 2K ash-bone/blood-iron PBR maps,
  42-bone limping rig, and glowing Phase II marrow seams.
- [ ] **Level 2 — Vexis the Hobbler (`20K/10K/4K` tris):** Sculpt wide-
  shouldered quarry warden with corrugated ram horns, riveted iron kneecaps,
  blistered crimson skin, multi-link physics flail, scorched-iron PBR maps,
  and Phase II spark bursts.
- [ ] **Level 3 — Ashen Grasp (`22K/11K/4.2K` tris):** Sculpt elongated oath-
  collector fiend with five obsidian crown-spikes, articulated clawed gauntlets,
  translucent amethyst chest soul-veins, cloth-rigged vow-scrolls, and Phase II
  phantom claw trails.
- [ ] **Level 4 — Cinder-Duelist Orin (`24K/12K/4.5K` tris):** Model sleek
  bronze gladiatorial demon with crested Corinthian hell-helm, scorched plume,
  lamellar pauldrons, manica arm-guard, rune-etched broadsword, anisotropic
  bronze PBR, and Phase II ember-arc slashes.
- [ ] **Level 5 — Brimstone Flayer (`26K/13K/5K` tris):** Sculpt hulking
  anatomical executioner with flayed tendon layers, iron-banded open ribcage
  housing a furnace heart, pierced bull horns, twin lava-quenched cleavers,
  wet-muscle vs. soot-bone PBR, and Phase II steam vents.
- [ ] **Level 6 — Dread-Choir Scribe (`28K/14K/5.2K` tris):** Model tall
  ossuary prelate in bone-plate vestments, floating Latin-inscribed iron halo,
  jawless skull cowl, ember-orb censer-staff, vertex-animated robes, and Phase
  II orbiting ember glyphs.

### Set II High-Poly Boss Models (Levels 7-12)

- [ ] **Level 7 — Pyre-Smith Vulkar (`26K/13K/5K` tris):** Sculpt broad-backed
  volcanic smith with slag-crusted torso, chain-stitched leather apron, anvil
  horns, belt forge-tongs, massive slag warhammer, cracked forearm magma
  emission, and Phase II molten slam decals.
- [ ] **Level 8 — Iron-Maw Bastion (`28K/14K/5.5K` tris):** Model fortress-
  proportioned siege juggernaut in bolted cast-iron plate, vented furnace jaw-
  grill, crested helm, spiked siege maul, battle-scarred tower shield, heavy
  edge-wear PBR, and Phase II superheated armor glow.
- [ ] **Level 9 — Gaze of the Cinder-Eye (`25K/12.5K/4.8K` tris):** Sculpt
  cyclopean warlock with multi-layered parallax magma eye and armored eyelids,
  bronze-obsidian mantle, belt trophy helms, obsidian focusing staff, and
  Phase II radial thermal gaze VFX.
- [ ] **Level 10 — Molten Cuirassier (`30K/15K/5.8K` tris):** Model armored
  hell-knight in magma-cracked Roman *lorica musculata*, metal pteruges
  tassets, plumed officer crest, lava-veined spatha sword, scrolling magma
  fracture shader, and Phase II dripping slag particles.
- [ ] **Level 11 — Cinder-Hound Sovereign (`28K/14K/5.4K` tris):** Sculpt
  predatory digitigrade beast-lord with lupine musculature, scorched-bronze
  collar plates, serrated ram horns, clawed gauntlets, smoking fur alpha cards,
  52-bone lunging/jaw-snap rig, and Phase II flaming paw trails.
- [ ] **Level 12 — General Khaz-Gorr (`36K/18K/7K` tris):** Build monumental
  winged armory warlord in gilded-obsidian imperial plate, jagged crown,
  multi-feathered ember wings, engraved fortress tower shield, high-detail
  Magic Spear, 2K gold-inlay ORM maps, and Phase II solar-corrupted aura.

### Set III High-Poly Boss Models (Levels 13-18)

- [ ] **Level 13 — Toll-Keeper Charonax (`28K/14K/5.5K` tris):** Sculpt hooded
  ferryman warden in tattered bronze coin-scale funeral robes, glowing golden
  pinpoint eyes, chained brass soul-ledger, lantern-orb oar-staff, cloth-
  simulated sleeves, and Phase II spectral gold mist.
- [ ] **Level 14 — Sorrow-Weaver Nyx (`32K/16K/6K` tris):** Model floating
  spectral seraph in violet-and-silver filigree plate, cracked lunar halo,
  gossamer dissolve-edge wings, resonance staff, fresnel ghost-veil shader,
  and Phase II orbiting whisper-skulls.
- [ ] **Level 15 — Pyroclast Judicator (`32K/16K/6.2K` tris):** Sculpt basalt-
  crowned volcanic magistrate knight with glowing obsidian joint seams,
  scale-of-fire pauldrons, colossal executioner halberd, cooling-lava PBR
  textures, and Phase II erupting shoulder vents.
- [ ] **Level 16 — Inquisitor Vael (`30K/15K/5.8K` tris):** Model blackened-
  iron ecclesiastical inquisitor with five-spike penitent crown, riveted iron
  mask, flapping wax-sealed parchment purity seals, twin rune cleavers, and
  Phase II crimson-ink slash trails.
- [ ] **Level 17 — Dread-Seraph Ignis (`38K/19K/7.5K` tris):** Build fallen-
  angel cathedral sentinel in ash-scarred fluted silver-alabaster plate,
  spinning cracked sun-halo, layered feathered fire-wings, etched kite shield,
  sun-forged longsword, clearcoat silver PBR, and Phase II god-ray glow.
- [ ] **Level 18 — Malakor, Arch-Warden (`45K/22K/9K` tris):** Craft hero-tier
  final boss with 64-bone rig + facial roar/anguish blendshapes, engraved
  crimson-obsidian baroque plate, soft-body sovereign cloak, veined bat-seraph
  wings, rattling broken shackle chains, molten-core verdict greatsword, 4K
  hero PBR textures, and Phase II dawn-light armor fracture shader.
