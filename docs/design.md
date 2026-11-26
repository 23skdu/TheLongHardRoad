# The Long Hard Road — Design Document

> High-level design and game lore only. Implementation details, task breakdowns,
> and scheduling live in `docs/roadmap.md`.

## 1. Premise

You have just died. Unjustly. You arrive in Hell not as a demon, not as a
champion, but as a **ghost spirit** — formless, weightless, and stripped of
every part of yourself. You remember nothing: not your name, not your life,
not why you were condemned. All that remains is a stubborn refusal to stay
dead.

Hell, it turns out, is built like a maze. Each maze ends with a **boss**, and
each boss holds one piece of the body you lost. To become whole again — and to
find out who you were — you must fight through the fire, reclaim yourself piece
by piece, and face whatever waits at the very end.

## 2. Setting and Atmosphere

- **Location:** Hell. Every surface is hostile: walls of living flame, pillars
  of bone, floors of cracked obsidian, and skull motifs carved into every
  corridor.
- **Tone:** Oppressive, eerie, and lonely. The player is a single spirit in a
  world designed to break spirits. Music is low, droning, and unsettling;
  combat sounds are sharp and visceral.
- **Visual style:** Realistic 3D textures in the style of classic Doom's
  protagonist — first-person view, chunky but detailed, high-contrast
  lighting, glowing embers, and heat distortion. Walls are literally made of
  flames and skulls rather than stone.

## 3. Player

- **Starting state:** Ghost spirit. No body parts. The player can move and
  interact but is incomplete; as parts are reclaimed, movement, combat, and
  survivability improve.
- **Progression (body reclamation):** Over the course of the game the player
  recovers, in order:
  1. Left leg
  2. Right leg
  3. Left arm
  4. Right arm
  5. Torso (body)
  6. Head (the final, bloodied piece)
- **Memory:** The player does not remember who they are. Clues discovered
  throughout the mazes slowly reconstruct their identity and the reason they
  were sent to Hell.

## 4. Campaign Structure

- **3 sets of 6 levels** (18 levels total).
- Each set escalates in difficulty, enemy variety, and maze complexity.
- **Each level is a maze** that ends with a boss fight.
- **Defeating the boss grants one body part**, advancing the reclamation
  sequence.
- The 6th level of a set culminates in a **final boss** for that set, after
  which the player reclaims their head and the set concludes.

### Body-Part-to-Level Mapping (per set)

| Level | Reclaimed Part | Gameplay Impact |
| ------- | ---------------- | ----------------- |
| 1 | Left leg | Mobility begins; basic movement unlocked |
| 2 | Right leg | Full movement speed and sprinting |
| 3 | Left arm | First weapon / left-hand ability |
| 4 | Right arm | Second weapon / right-hand ability |
| 5 | Torso (body) | Increased health and armor capacity |
| 6 | Head (final boss) | Full identity restored; set complete |

## 5. Core Gameplay Loop

1. Enter a maze of flame-and-skull corridors.
2. Explore, fight lesser demons, and discover clues.
3. Reach the boss arena at the maze's end.
4. Defeat the boss.
5. Reclaim the body part; receive a clue about your identity.
6. Advance to the next maze.

## 6. Combat

- First-person shooter in the spirit of classic Doom: fast movement, hitscan
  and projectile weapons, strafing, and aggressive enemy AI.
- Weapons and abilities are tied to the arms the player has reclaimed, so the
  arsenal grows with progression.
- Enemies are demonic inhabitants of Hell, themed to the flame/skull aesthetic.

## 7. Clues and Lore

- Scattered throughout mazes: environmental storytelling, inscriptions,
  visions, and boss dialogue.
- Each reclaimed body part unlocks a fragment of memory.
- By the final level of the third set, the player learns the full truth of
  who they were and why they were damned.

## 8. Audio

- **Music:** Eerie, ambient, droning hellscapes that intensify during boss
  fights.
- **Sound effects:** Compelling, weighty combat and movement sounds; ghostly
  whispers and flames for atmosphere.

## 9. Technical Foundation

- **Engine:** Godot 4.7.2 (Forward Plus rendering).
- **Testing:** 100% Godot unit test coverage via GUT.
- **Quality gates:** DevSecOps practices — CI verification, linting, dead-code
  checks, layout checks, and coverage gates (see `docs/roadmap.md`).
- **Targets:** Web, Linux, and additional platforms via export presets.
