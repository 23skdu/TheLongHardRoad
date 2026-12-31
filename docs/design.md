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
each boss holds one piece of what you lost. To become whole again — and to
find out who you were — you must fight through the fire, reclaim yourself
piece by piece, and face whatever waits at the very end.

Only after **three sets of six (6-6-6 — 18 levels total)** are you ready to
walk **the long hard road out of Hell**.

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
  flames and skulls rather than stone. The Main Menu frames the title and
  navigation options between twin fluted Roman Carrara marble columns, and the
  in-game upper-left status panel sits inside a carved Roman architectural
  marble and gold frame echoing the protagonist's Roman legion past. Fullscreen
  mode is selectable in Settings or via `F11`.

## 3. Player

- **Starting state:** Ghost spirit. No body parts. The player can move and
  interact but is incomplete.
- **Ghost combat:** At the start the player fights only with **ghost arms and
  ghost legs** — weak punches and kicks. As real body parts are reclaimed,
  those real limbs replace the ghost ones and **do more damage**.
- **Progression (body reclamation):** Over the first set the player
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

## 4. Campaign Structure (666)

- **3 sets of 6 levels** (18 levels total).
- Each set escalates in difficulty, enemy variety, and maze complexity.
- **Each level is a maze** that ends with a boss fight.
- **Defeating the boss grants one reward**, advancing the progression.

### Set 1 — Reclaiming the Body (Levels 1-6)

The ghost becomes whole. Each boss yields one body part (see section 3).

In Set 1 the player encounters only **other ghosts like themselves**. Defeating
a ghost yields the coin hidden **under its tongue**, adding to the player's
growing hoard. Most ghosts carry **copper** coins, some carry **silver**, and
a rare few carry **gold**. Coins persist as currency for the rest of the
game.

### Set 2 — Remembering and Arming (Levels 7-12)

The player begins to remember who they were. Each boss yields equipment in
order:

1. Short gladius sword (Level 7)
2. Shield (Level 8)
3. Helmet (Level 9)
4. Breastplate (Level 10)
5. Greaves and boots (Level 11)
6. Magic spear — the capstone weapon dropped by the 12th boss (Level 12)

### Set 3 — The Long Hard Road (Levels 13-18)

Fully embodied and armed, the player is ready to journey the long hard road
out of Hell. Each of the six Set 3 bosses guards and drops a **past-life
relic** — a tangible keepsake from the player's mortal life that reveals who
they were and why they were unjustly condemned:

1. Tarnished Signet Ring (Level 13)
2. Cracked Bronze Medallion (Level 14)
3. Charred Family Locket (Level 15)
4. Blood-Stained Tribunal Writ (Level 16)
5. Silver Acquittal Seal (Level 17)
6. Broken Shackles of False Condemnation (Level 18 — Final Boss)

Collecting all six relics reconstructs the complete truth of the player's past
life as **Centurion Marcus Vance** and breaks the false pact binding them to
Hell.

### Body-Part-to-Level Mapping (Set 1)

| Level | Reclaimed Part | Gameplay Impact |
| ----- | -------------- | --------------- |
| 1 | Left leg | Mobility begins; basic movement unlocked |
| 2 | Right leg | Full movement speed and sprinting |
| 3 | Left arm | First weapon / left-hand ability |
| 4 | Right arm | Second weapon / right-hand ability |
| 5 | Torso (body) | Increased health and armor capacity |
| 6 | Head (final boss) | Full identity restored; set complete |

### Equipment-to-Level Mapping (Set 2)

| Level | Equipment | Gameplay Impact |
| ----- | --------- | --------------- |
| 7 | Short gladius sword | Melee damage and reach |
| 8 | Shield | Block and parry |
| 9 | Helmet | Head protection |
| 10 | Breastplate | Torso armor |
| 11 | Greaves + Boots | Leg armor + mobility boost |
| 12 | Magic spear (big boss) | Ultimate piercing weapon |

### Past-Life Relic-to-Level Mapping (Set 3)

| Level | Past-Life Relic | Identity Clue & Gameplay Impact |
| ----- | --------------- | ------------------------------- |
| 13 | Tarnished Signet Ring | House Vance crest; +20% coin yield |
| 14 | Cracked Bronze Medallion | *LEGIO VII* rank; armor on kill |
| 15 | Charred Family Locket | Saved spouse/child; +25 HP & leech |
| 16 | Blood-Stained Writ | Severus's forged warrant; +10 DMG, faster spear |
| 17 | Silver Acquittal Seal | Proved innocent; +25 armor, 25% fire resist |
| 18 | Broken Shackles | Breaks Hell pact; full truth & Victory ending |

## 5. Core Gameplay Loop

1. Enter a maze of flame-and-skull corridors.
2. Explore, fight lesser demons, and discover clues.
3. Reach the boss arena at the maze's end.
4. Defeat the boss.
5. Reclaim the body part, equipment, or relic and receive an identity clue.
6. Advance automatically to the next maze (or pay an unpaid Set 3 toll).

## 5.5 Currency and Economy

- **Coins** are collected from defeated ghosts (Set 1) and other enemies.
- **Denominations:** copper (common), silver (uncommon), gold (rare).
- Coins are stored as a single total with denomination weighting.
- Coins may be spent on upgrades, items, or passage in later sets.

## 5.6 Maze Landmarks and Pickups

Maze corridors and the boss arena contain glowing pickups and landmarks.
Characters only have to pass over items to use them — no pickup key is
needed. **Health pickups, ammunition pickups, coin/relic drops, lore clues,
and checkpoints trigger automatically when walked over**; only the Soul
Shrine shop (and a still-locked exit) uses `E` (`Interact`):

| Color | Object | Effect |
| ----- | ------ | ------ |
| Green cylinder | Ammunition pickup | +12 rounds on walk-over |
| Blue cylinder | Armor pickup | Restores 20 armor on walk-over (Sets 2-3) |
| Yellow cylinder | Health pickup | Restores 25 HP on walk-over |
| Yellow beacon | Soul Shrine | Spend coins on blessings (`E`) |
| Cyan beacon | Checkpoint | Autosaves progress to slot 0 on walk-over |
| Purple beacon | Exit portal | Auto-advances on boss defeat |
| Yellow-orange plaque | Lore clue | Carved obsidian plaque, read on walk-over |
| Gold/silver/copper cylinder | Coin drop | Auto-collected on walk-over |

Green and yellow pickups are the two most common free-standing items found
throughout every maze; green means ammunition, yellow means healing. A health
pickup passed over at full health is left in place for later (likewise armor
plates at full armor), and uncollected pickups within 4m drift toward the
player. Gaining health
is made obvious with a green heal flash across the screen edges, a floating
`+N HP` label under the crosshair, a "Health restored" banner for pickups,
and a distinct heal chime. Set 1 mazes spawn mostly health draughts (Level 2
adds two extra draughts flanking its boss arena), and defeating the level
boss immediately advances to the next level (unless a Set 3 passage toll
still needs to be paid at the exit portal). Every boss kill fully restores
health and permanently grants +10 maximum health and +10 maximum armor
rating (saved with the campaign).

## 5.7 Zagreus — The Flaming Cat of Hell

An orange flaming cat named **Zagreus** roams playfully through every single
labyrinth across all **18 levels** (Sets 1, 2, and 3):

- **Appearance & animation:** Vivid orange flaming tabby sprite/3D rig with
  blazing mane, emerald-gold eyes, flickering ear and tail flames, ember spark
  trail, and a realistic feline rotary gallop (flexing/extending spine, bouncy
  suspension arc, four articulated multi-jointed legs, and sweeping S-curve
  tail).
- **Surface traversal:** Runs playfully down hallways, leaps effortlessly onto
  the flaming corridor walls, and sprints upside-down across ceilings (staying
  off the open dawn aperture in Level 18's final arena).
- **Red fading paw prints:** Stamps glowing crimson cat paw prints flush on
  floors, walls, and ceilings as he bounds along, each fading smoothly to
  invisible over time.
- **Non-combat ambient companion:** Zagreus never attacks the player and cannot
  be attacked, hit, or harmed by any weapon. His playful meows are spatially
  attenuated and grow louder as he approaches the player.

## 6. Combat

- First-person shooter in the spirit of classic Doom: fast movement, hitscan
  and projectile weapons, strafing, and aggressive enemy AI.
- Weapons and abilities are tied to the arms the player has reclaimed, so the
  arsenal grows with progression.
- Enemies are demonic inhabitants of Hell, themed to the flame/skull aesthetic.
- Killed enemies and bosses play a death animation (fall, spin, limb flail,
  sink, and shrink) instead of vanishing instantly; bosses fall slower.
- Landed player hits flash a brief crosshair hitmarker on the HUD.
- Below 25% health the screen edges pulse like a heartbeat until healed.
- Damage scales with real reclaimed limbs replacing ghost limbs.

## 7. Clues and Lore

- Scattered throughout mazes: environmental storytelling, inscriptions,
  visions, and boss dialogue.
- Each reclaimed body part unlocks a fragment of memory.
- By the final level of the third set, the player learns the full truth of
  who they were and why they were damned.

## 8. Audio

- **Music:** Creepy, dissonant Phrygian/Locrian hellscape themes and drones
  layered with beating tritones, minor-second scrapes, haunted vibrato, bronze
  bell tolls, and abyssal wind that intensify during boss fights.
- **Sound effects:** Compelling, weighty combat and movement sounds; ghostly
  whispers and flames for atmosphere.

## 9. Technical Foundation

- **Engine:** Godot 4.7.2 (Forward Plus rendering).
- **Testing:** 100% Godot script, function, and fuzz coverage via GUT (with
  0-orphan memory leak enforcement), runtime GDScript line and branch coverage
  (`make check-gd-coverage` / LCOV), and 100% Python utility statement coverage.
- **Quality gates:** DevSecOps practices — CI verification, linting, dead-code
  checks, layout checks, and coverage gates (see `docs/roadmap.md`).
- **Targets:** Web, Linux, Windows, macOS, Android, and iOS export presets with
  keyboard/mouse, gamepad, and mobile virtual touch controls.
