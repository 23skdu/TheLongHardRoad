# The Long Hard Road

> *You need to save your own soul; no one is coming to save you.*

A classic Doom-style 3D first-person shooter set in Hell, built with **Godot
4.7.2 (`Forward+`)**. You awaken as a nameless spirit and fight through 18
escalating labyrinths across 3 sets to reclaim your body, recover your armor
and Magic Spear, uncover who betrayed you, and walk out of Hell.

**Play Live in the Browser:**
[Play on GitHub Pages](https://23skdu.github.io/TheLongHardRoad/)

## Campaign Overview

- **Set I (Levels 1-6 — Reclaiming the Body):** Fight other ghosts, collect
  copper, silver, and gold coins from under their tongues, and reclaim your
  Left Leg, Right Leg, Left Arm, Right Arm, Torso, and Bloodied Head.
- **Set II (Levels 7-12 — Remembering and Arming):** Battle 6 demon archetypes,
  visit Soul Shrines, reclaim your Gladius, Shield (block + timed parry),
  Helmet, Breastplate, and **Greaves + Boots** (Level 11), then claim the
  piercing **Magic Spear** from General Khaz-Gorr (Level 12).
- **Set III (Levels 13-18 — The Long Hard Road):** Pay ferryman passage tolls,
  survive magma hazards, recover 6 Past-Life Relics from the final wardens to
  assemble the Identity Dossier of Centurion Marcus Vance, and shatter
  **Malakor's** false condemnation.
- **Zagreus:** An orange flaming cat roams playfully along hallways, walls, and
  ceilings across all 18 levels, leaving fading red paw prints and meowing
  louder as he approaches.

## Controls

| Action | Keyboard / Mouse | Gamepad |
| --- | --- | --- |
| Move | `W A S D` | Left Stick |
| Look | Mouse | Right Stick |
| Sprint / Crouch / Jump | `Shift` / `C` / `Space` | L3 / B / A |
| Primary / Kick / Left Hand | `LMB` / `Q` / `F` | RT |
| Block & Timed Parry | `RMB` | LT |
| Reload / Interact | `R` / `E` | X / Y |
| Switch Weapon | `1`-`9`, `Tab`, `Z` | RB / LB |
| Lore Codex / Pause | `J` / `Esc` | Start |
| Save Screenshot | `F12` (or Pause menu) | Pause menu |
| Fullscreen Mode | `F11` (or Settings) | Settings |
| Switch Theme Song | Main Menu bottom-left bar | UI focus |

## In-Maze Objects

Color-coded pickups and beacons guide you through every maze:

- **Green cylinders** — ammunition pickups (+12 rounds).
- **Yellow cylinders** — health pickups (restore 25 HP).
- **Yellow beacons** — Soul Shrines (spend coins on blessings).
- **Cyan beacons** — checkpoints (autosave).
- **Purple beacons** — exit portals (unseal after the boss).
- **Yellow-orange plaques** — lore clues.
- **Gold/silver/copper cylinders** — coins dropped by defeated ghosts.

## Quick Start

Requires Godot `4.7.2` and Python `3.10+`:

```bash
make deps deps-python   # install GUT + Python dev tools into venv/
make run                # launch the game locally
make check              # full CI gate (lint, security, 100% + line/branch cov)
make gd-coverage        # export GDScript line/branch LCOV & JSON in build/
make build-web          # export Web build + CycloneDX 1.5 SBOM
make build-android      # export Android arm64 APK (with touch controls)
make build-ios          # export iOS arm64 IPA (with touch controls)
make smoke-web          # verify Web artifacts, CSP, SRI, favicon, SBOM
make serve-web          # preview locally at http://127.0.0.1:8080
```

## Documentation

- [Design Document](docs/design.md) — full architecture, combat, and lore spec
- [Boss Compendium](docs/boss.md) — all 18 bosses with lore & high-poly plans
- [Magic Items](docs/magicitems.md) — Levels 7-12 wargear lore & 3D renders
- [Past-Life Relics](docs/relics.md) — Levels 13-18 relic lore & 3D renders
- [Performance Profile](docs/performance.md) — RTX 4060 Vulkan GPU & CPU metrics
- [Roadmap](docs/roadmap.md) — milestone checklist, gap analyses & boss plans
- [Changelog](CHANGELOG.md) — release history (`v1.1.0`)
- [Security Policy](SECURITY.md) — DevSecOps controls and reporting
- [Contributing](CONTRIBUTING.md) — local setup and commit requirements
