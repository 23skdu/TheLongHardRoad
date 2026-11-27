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
- All prior fidelity and performance gaps remain closed.

No new gaps found in `docs/design.md` requirements.
