# The Long Hard Road — Boss Compendium

Complete guide to all **18 campaign bosses** across the three sets of six
(6-6-6) in *The Long Hard Road*. Every boss enters **Phase II** at 50% health,
gaining +35% attack damage, +25% movement speed, faster attack cadence, and
enraged `Flame Nova` and `Hell Charge` patterns.

Each boss currently uses a lightweight procedural rig in
`scripts/world/enemy_actor.gd` (~1.2K-2.4K triangles). Every entry below pairs
expanded campaign lore with a concrete **High-Poly Upgrade Plan** (also tracked
in `docs/roadmap.md`) for transitioning all 18 wardens to sculpted, PBR-shaded,
rigged `.glb` characters with 3-tier LODs (`LOD0`/`LOD1`/`LOD2`) and Phase II
emissive damage shaders.

## Set I — Reclaiming the Body (Levels 1-6)

### Level 1 — Marrow-Thief Cael

![Marrow-Thief Cael](images/bosses/boss_01.png)

- **Title:** Keeper of the Left Stride
- **Arena:** Ash Corridor of the Nameless (`17x17`)
- **Stats:** 90 HP | 8 DMG | 3.4 Speed
- **Drop:** **Left Leg** (unlocks basic stride and jumping)
- **Intro:** *"A hollow wisp dares crawl? Your left leg belongs to the
  embers."*
- **Defeat:** *"Take your bone and sinew... walk if you can."*
- **Lore:** Before his fall, Cael was an ossuary scavenger who traded stolen
  relatives' bones to necromancers along the outer aqueducts. In Hell, Malakor
  rewarded his avarice by binding him to the Ash Corridor as the first butcher
  who strips newly condemned souls of their gait. When Centurion Marcus Vance's
  murdered spirit sank to the Pit, Cael severed the left leg first so the
  soldier could never march toward the tribunal gates. He hoards calcified
  femurs along his belt like butcher's tallies, terrified that any soul who
  learns to stand upright again will climb past his watch.
- **High-Poly Upgrade Plan:** Sculpt a hunched, sinewy bone-collector
  (`LOD0` 18K / `LOD1` 9K / `LOD2` 3.5K tris) with exposed vertebral ridges,
  asymmetrical curved ram-like horns, tattered leather apron stitched with
  individual femur trophies, and a notched iron bone-cleaver. Use 2K ORM +
  normal maps contrasting dry ash-crusted bone against wet blood-rusted iron,
  plus a 42-bone `Skeleton3D` rig with dragging limp gait and glowing ember
  marrow seams in Phase II.

### Level 2 — Vexis the Hobbler

![Vexis the Hobbler](images/bosses/boss_02.png)

- **Title:** Warden of Broken Gait
- **Arena:** Gallery of Sundered Steps (`17x19`)
- **Stats:** 110 HP | 9 DMG | 3.8 Speed
- **Drop:** **Right Leg** (unlocks full speed, sprinting, and crouching)
- **Intro:** *"Two legs make a runner. No soul outruns these flames."*
- **Defeat:** *"Run then, dead man... deeper into the furnace!"*
- **Lore:** Vexis served as jailer-in-chief of an imperial quarry where runaway
  captives had their tendons hamstrung with iron shackles. Cast down after a
  prison revolt buried him beneath hot slag, he now prowls the Gallery of
  Sundered Steps dragging a spiked iron flail forged from broken leg-irons.
  He took Marcus Vance's right leg specifically because the Seventh Cohort was
  famed for forced marches across mountain ash. Vexis delights in letting
  newly one-legged wisps hop through his corridors before sweeping their knees
  out from under them.
- **High-Poly Upgrade Plan:** Build a muscular, wide-shouldered torture warden
  (`LOD0` 20K / `LOD1` 10K / `LOD2` 4K tris) featuring swept corrugated ram
  horns, riveted iron kneecaps, scarred crimson skin with heat blisters, and a
  multi-link articulated flail with physics-driven chain swing. Author 2K PBR
  maps with scorched hammered-iron roughness variation, sweat-sheen normal
  micro-detail, and sparks emitted from the flail head during Phase II charges.

### Level 3 — Ashen Grasp

![Ashen Grasp](images/bosses/boss_03.png)

- **Title:** Collector of Left Hands
- **Arena:** Vault of Severed Oaths (`19x19`)
- **Stats:** 135 HP | 11 DMG | 4.0 Speed
- **Drop:** **Left Arm** (unlocks real left-arm damage, Pistol, and Shotgun)
- **Intro:** *"Ghost fists bruise nothing. Fight me with smoke and regret!"*
- **Defeat:** *"Your grip returns... steel will remember your palm."*
- **Lore:** Ashen Grasp was born from the fused spirits of perjurers who swore
  false oaths upon the Republic's altar while taking silver behind their backs.
  Malakor appointed the entity keeper of the Vault of Severed Oaths, where it
  collects the left hands of honest witnesses so they can never raise a palm in
  testimony again. Marcus's left arm—the very hand he lifted when swearing
  loyalty to the citizens instead of Magistrate Severus—burns inside the
  warden's violet chest core. Its elongated shadow-forged claws stretch
  unnaturally whenever a soul refuses to bow to false guilt.
- **High-Poly Upgrade Plan:** Sculpt an elongated, spectral-armored fiend
  (`LOD0` 22K / `LOD1` 11K / `LOD2` 4.2K tris) crowned with five asymmetrical
  obsidian oath-spikes, gauntleted multi-fingered claws with trailing violet
  smoke ribbons, and translucent amethyst soul-veins pulsing beneath charred
  platemail. Add custom subsurface-scattering shader accents, cloth-rigged
  tattered vow-scrolls hanging from the waist, and Phase II phantom claw trails.

### Level 4 — Cinder-Duelist Orin

![Cinder-Duelist Orin](images/bosses/boss_04.png)

- **Title:** Binder of the Right Arm
- **Arena:** Furnace of the Sword-Hand (`19x21`)
- **Stats:** 160 HP | 13 DMG | 4.2 Speed
- **Drop:** **Right Arm** (unlocks Chaingun, Rocket Launcher, Plasma Rifle)
- **Intro:** *"Let us see if a half-built spirit still remembers how to strike."*
- **Defeat:** *"Both arms whole... Hell will regret letting you keep them."*
- **Lore:** Once a proud arena champion who sold fixed bouts for patrician
  gold, Orin died with his dueling blade still strapped to his wrist when a
  cheated patron poisoned his wine. Unlike the cruder wardens below him, Orin
  respects martial form and views the Furnace of the Sword-Hand as a proving
  ground. He claimed Marcus Vance's sword arm with grim admiration, sensing
  calluses earned defending the starving quarter rather than staging court
  spectacles. When Marcus matches his footwork and breaks his guard, Orin
  yields the arm almost gratefully—knowing Hell's bureaucrats will pay for it.
- **High-Poly Upgrade Plan:** Model a sleek, bronze-clad gladiatorial demon
  (`LOD0` 24K / `LOD1` 12K / `LOD2` 4.5K tris) wearing a crested Corinthian-
  style hell-helm with scorched horsehair plume, segmented lamellar shoulder
  plates, heat-blued broadsword with glowing fuller runes, and asymmetrical
  manica arm-guards. Use 2K metallic/anisotropic bronze shaders, articulated
  fencing stance blend-spaces, and molten ember arc slashes in Phase II.

### Level 5 — Brimstone Flayer

![Brimstone Flayer](images/bosses/boss_05.png)

- **Title:** Carver of the Vessel
- **Arena:** Ossuary of Hollow Ribs (`21x21`)
- **Stats:** 190 HP | 14 DMG | 4.3 Speed
- **Drop:** **Torso** (+50 max HP and +50 max armor capacity)
- **Intro:** *"Limbs without a heart are puppets. I keep your chest in
  cinders!"*
- **Defeat:** *"Feel the pulse return... feel how heavy vengeance weighs."*
- **Lore:** The Brimstone Flayer is one of Hell's oldest anatomical executioners,
  tasked with carving out the hearts and ribs of stubborn soldiers who refuse
  to forget their names. In the Ossuary of Hollow Ribs, he hangs empty
  ribcages from sulfur chains like wind-chimes that groan whenever new damned
  arrive. He kept Marcus Vance's torso suspended over a coal brazier so the
  centurion's spear-scarred chest—and the pulse of his memories—could never
  reignite. Wielding twin serrated butcher cleavers, the Flayer mocks every
  reclaimed limb as mere puppetry until Marcus's returning heartbeat shatters
  his bellows.
- **High-Poly Upgrade Plan:** Sculpt a hulking, flayed-muscle executioner
  (`LOD0` 26K / `LOD1` 13K / `LOD2` 5K tris) with layered anatomical tendons,
  an open iron-banded ribcage housing a furnace-like ember heart, curved bull
  horns pierced by brass rings, and twin jagged lava-quenched cleavers. Paint
  2K roughness maps separating wet crimson musculature from matte soot-caked
  bone, driven by a pulsing chest emissive mask and Phase II steam vents.

### Level 6 — Dread-Choir Scribe

![Dread-Choir Scribe](images/bosses/boss_06.png)

- **Title:** Keeper of the Bloodied Head
- **Arena:** Throne of the Bloodied Crown (`21x23`)
- **Stats:** 230 HP | 16 DMG | 4.5 Speed
- **Drop:** **Head** (Set I complete; restores full mortal form)
- **Intro:** *"One final piece—your skull, slick with the blood of false
  judgment!"*
- **Defeat:** *"You are whole again, Marcus Vance. Now remember what they
  took!"*
- **Lore:** Presiding over the threshold between Purgatory's ash corridors and
  the infernal armories, the Dread-Choir Scribe records every sentence handed
  down by corrupt mortal tribunals. Clad in ivory-bleached bone vestments and
  ringed by an iron halo of weeping bells, he chants each prisoner's false
  indictment until the soul accepts its own guilt. He guarded Marcus's bloodied
  head directly atop his lectern so the centurion could never look in a mirror
  and recall Magistrate Severus's treason. When the Scribe's staff breaks, the
  entire chorus falls silent—and Marcus Vance remembers his name and face.
- **High-Poly Upgrade Plan:** Create a tall, gaunt ossuary prelate (`LOD0` 28K
  / `LOD1` 14K / `LOD2` 5.2K tris) draped in layered bone-plate robes, a
  floating segmented filigree halo etched with tiny Latin condemnations, a
  jawless skull cowl, and an ornate censer-staff cradling a bleeding ember orb.
  Use vertex-animated cloth skirts, 2K parchment/bone/crimson-lacquer PBR
  materials, and Phase II orbiting ember glyph particles around the halo.

## Set II — Remembering and Arming (Levels 7-12)

### Level 7 — Pyre-Smith Vulkar

![Pyre-Smith Vulkar](images/bosses/boss_07.png)

- **Title:** Forger of Blood-Iron
- **Arena:** Foundry of the Gladius (`21x23`)
- **Stats:** 260 HP | 17 DMG | 4.4 Speed
- **Drop:** **Short Gladius Sword** (high-reach melee blade + damage bonus)
- **Intro:** *"Your old short sword still screams in my coals, Centurion!"*
- **Defeat:** *"The gladius knows its master's hand."*
- **Lore:** Vulkar runs the blast-forges that melt down confiscated legionary
  steel to arm Hell's lower cohorts. When Severus's henchmen snapped Marcus
  Vance's service gladius and tossed both halves into the funeral pyre, the
  fragments fell straight into Vulkar's crucible. Yet the blade refused to
  soften—its `LEGIO VII` fuller hissed and spat white sparks whenever Vulkar's
  tongs touched it. Enraged by steel that remembered its rightful master, the
  pyre-smith hammered the sword back together as a cursed trophy, never
  expecting its owner to walk into the foundry and reclaim it.
- **High-Poly Upgrade Plan:** Sculpt a broad-backed volcanic blacksmith (`LOD0`
  26K / `LOD1` 13K / `LOD2` 5K tris) with a scarred slag-encrusted torso, heavy
  forged leather-and-chain apron, twin swept anvil-horns, glowing forge-tongs
  holstered at the hip, and a massive slag-crusted warhammer. Combine cracked
  molten-crust emission maps on his forearms with heat-shimmer distortion and
  Phase II molten splash decals on every ground slam.

### Level 8 — Iron-Maw Bastion

![Iron-Maw Bastion](images/bosses/boss_08.png)

- **Title:** Breaker of Shields
- **Arena:** Bulwark of Charred Oak (`23x23`)
- **Stats:** 295 HP | 19 DMG | 4.5 Speed
- **Drop:** **Shield** (unlocks right-click block & damage-reflecting parry)
- **Intro:** *"Hide behind bone and flame—nothing blocks my hammer!"*
- **Defeat:** *"Stand firm then... parry the storm ahead."*
- **Lore:** Iron-Maw Bastion is a siege demon forged from the wreckage of
  battering rams and shattered city gates. He patrols the Bulwark of Charred
  Oak carrying a slab of furnace-hardened iron alongside a brutal siege maul,
  priding himself on breaking every phalanx that ever descended to Hell. Bound
  to his left vambrace hangs Marcus's charred Roman scutum—the very oak-and-
  brass shield that held the northern gate alone while the Senate fled. Bastion
  kept the eagle-crested shield to mock mortal stubbornness, only to learn that
  timed discipline turns raw demonic fury back upon the striker.
- **High-Poly Upgrade Plan:** Build a fortress-proportioned juggernaut (`LOD0`
  28K / `LOD1` 14K / `LOD2` 5.5K tris) clad in bolted cast-iron siege plates,
  an iron-grill jaw visor vented with orange furnace light, a crested war-helm,
  a spiked siege hammer, and a battle-scarred tower shield bearing recessed
  bolt-heads and glowing gouges. Author heavy edge-wear metallic/roughness PBR
  maps, shield-bash shockwave rings, and Phase II superheated armor plates.

### Level 9 — Gaze of the Cinder-Eye

![Gaze of the Cinder-Eye](images/bosses/boss_09.png)

- **Title:** Crown-Taker
- **Arena:** Catacomb of the Iron Brow (`23x25`)
- **Stats:** 330 HP | 20 DMG | 4.7 Speed
- **Drop:** **Helmet** (+15 armor capacity and armored Centurion portrait)
- **Intro:** *"Fresh head, unarmored skull—easy meat for Hellfire!"*
- **Defeat:** *"Wear your iron crest. Even demons bow to stubborn steel."*
- **Lore:** A single-eyed seer-demon of the Catacomb of the Iron Brow, Gaze of
  the Cinder-Eye specializes in stripping fallen commanders of their helmets
  and reading the final memories seared inside their brows. Through Marcus's
  dented Centurion galea—still scarred by an assassin's poisoned bolt—the
  cyclops witnessed the secret grain ledger Severus sold to border raiders.
  Fascinated by how one honest officer rattled an entire corrupt senate, Gaze
  kept the crimson-crested helmet locked beside its burning staff, daring
  Marcus to face its scorching stare bare-headed.
- **High-Poly Upgrade Plan:** Sculpt a towering cyclopean warlock (`LOD0` 25K /
  `LOD1` 12.5K / `LOD2` 4.8K tris) featuring a deeply recessed, multi-layered
  refractive magma eye with articulated armored eyelids, layered bronze-and-
  obsidian collarbone mantles, trophy helms chained to its belt, and an
  obsidian-ringed focusing staff. Add a parallax iris shader, cornea specular
  glint, and Phase II radial thermal gaze beams.

### Level 10 — Molten Cuirassier

![Molten Cuirassier](images/bosses/boss_10.png)

- **Title:** Warden of the Breastplate
- **Arena:** Crucible of the Rib-Plate (`25x25`)
- **Stats:** 370 HP | 22 DMG | 4.6 Speed
- **Drop:** **Breastplate** (+35 torso armor capacity and armored gauntlets)
- **Intro:** *"Your armor cooled in lava. Come rip it from my chest!"*
- **Defeat:** *"Steel meets flesh... the Centurion stands clad again."*
- **Lore:** The Molten Cuirassier was once an imperial armorer who quenched
  traitorous blades in the blood of his apprentices before throwing himself
  into a smelter to escape arrest. Now an armored revenant of cooling magma
  and hammered brass, he wears stolen officers' cuirasses fused straight onto
  his incandescent ribs. Marcus's *lorica musculata*—stripped from him in the
  tribunal courtyard so the crowd would not recognize their defender—cooled
  across the Cuirassier's chest with its inner inscription (*"Unbroken in duty,
  unbowed in death"*) still glowing white-hot against demonic flesh.
- **High-Poly Upgrade Plan:** Craft a heavily armored hell-knight (`LOD0` 30K /
  `LOD1` 15K / `LOD2` 5.8K tris) wearing sculpted Roman-inspired muscle plate
  cracked open along glowing magma seams, layered pteruges metal tassets, a
  plumed officer's crest, and a broad lava-veined spatha sword. Implement
  flowing magma UV-scroll emission inside armor fractures, crisp metallic gold
  trim, and Phase II molten slag droplets dripping from the pauldrons.

### Level 11 — Cinder-Hound Sovereign

![Cinder-Hound Sovereign](images/bosses/boss_11.png)

- **Title:** Stalker of Greaves and Boots
- **Arena:** Trench of Searing Greaves (`25x27`)
- **Stats:** 410 HP | 24 DMG | 5.0 Speed
- **Drop:** **Greaves + Boots** (+20 leg armor, +12 boot armor, 1.2x mobility)
- **Intro:** *"My pack chews through bone and iron alike! Your greaves and
  war-boots are mine!"*
- **Defeat:** *"Take your greaves and boots... the Big Boss awaits above."*
- **Lore:** Alpha of the infernal hunting kennels that run down fleeing souls
  across the ash trenches, the Cinder-Hound Sovereign tracks quarry by the
  scent of scorched leather and legionary oil. When Marcus's stripped wargear
  was scattered through Set II, the Sovereign dragged both his fluted bronze
  greaves and hobnailed *caligae* war-boots into its trench lair so no mortal
  could ever outpace its hounds. Lean, fast, and feral beneath curved ram
  horns and iron-clawed gauntlets, it strikes low to hamstring intruders before
  they can reach General Khaz-Gorr's citadel above.
- **High-Poly Upgrade Plan:** Sculpt a predatory digitigrade beast-lord (`LOD0`
  28K / `LOD1` 14K / `LOD2` 5.4K tris) blending lupine musculature with heavy
  scorched-bronze collar plates, swept serrated horns, articulated clawed
  gauntlets, and smoking fur-tuft alpha cards along the spine and shoulders.
  Drive aggressive lunging run-cycles via a 52-bone rig with jaw-snap animations
  and Phase II blazing paw-trail ember particles.

### Level 12 — General Khaz-Gorr

![General Khaz-Gorr](images/bosses/boss_12.png)

- **Title:** Big Boss of the Armory
- **Arena:** Citadel of the Magic Spear (`27x27`)
- **Stats:** 520 HP | 27 DMG | 4.9 Speed
- **Drop:** **Magic Spear** (piercing ultimate weapon)
- **Intro:** *"I hold the Magic Spear of Dawn! Kneel or burn!"*
- **Defeat:** *"Impossible... the Magic Spear blazes in mortal hands! Walk the
  Long Hard Road!"*
- **Lore:** Supreme marshal of Hell's middle circle and keeper of the Armory
  Citadel, General Khaz-Gorr commands every demon cohort between the ash
  foundries and the Ferryman's Gate. Centuries ago, he seized a solar-forged
  relic—the **Magic Spear of Dawn**—from a fallen herald who tried to expose a
  corrupt mortal pact. Sealed behind obsidian vaults because its light pierces
  lies forged in Hellfire, the Spear burned even Khaz-Gorr's gilded gauntlets
  whenever he raised it. Seeing Marcus arrive fully restored in body and clad
  from helm to war-boots, Khaz-Gorr takes the field with winged gilded plate,
  tower shield, and Spear in hand—marking the mid-campaign turning point.
- **High-Poly Upgrade Plan:** Build a monumental winged warlord (`LOD0` 36K /
  `LOD1` 18K / `LOD2` 7K tris) in ornate gilded-obsidian centurion-parody
  plate, a jagged imperial demon crown, multi-feathered ember wings with alpha-
  tested glowing vanes, an engraved fortress tower shield, and the high-detail
  Magic Spear held at the ready. Include 2K gold-inlay ORM maps, dynamic wing
  flapping bones, and a Phase II solar-corrupted aura burst.

## Set III — The Long Hard Road (Levels 13-18)

### Level 13 — Toll-Keeper Charonax

![Toll-Keeper Charonax](images/bosses/boss_13.png)

- **Title:** Warden of the First Mile
- **Arena:** First Mile — Gate of the Ferryman (`27x27`, Toll: 10 coins)
- **Stats:** 560 HP | 28 DMG | 5.0 Speed
- **Drop:** **Tarnished Signet Ring** (House Vance crest; +20% coin yield)
- **Intro:** *"Coin buys passage; steel buys survival. Show me both!"*
- **Defeat:** *"The toll is paid in gold and blood. Take back your house's
  signet and ascend."*
- **Lore:** Charonax is Hell's chief toll-collector and ledger-keeper at the
  First Mile, where every ascending soul must pay in coins recovered from under
  the tongues of the damned. In his brass-bound register sits a notarized entry
  listing Magistrate Severus's own mortal soul as collateral for keeping Marcus
  Vance buried forever. To seal the transaction, Charonax confiscated Marcus's
  **Tarnished Signet Ring**—etched with the twin-laurel crest of House Vance—as
  proof of noble pedigree reduced to nameless dust. Even after the toll is paid
  in coin, Charonax demands payment in blood before releasing the family crest.
- **High-Poly Upgrade Plan:** Sculpt a hooded, gilded ferryman-warden (`LOD0`
  28K / `LOD1` 14K / `LOD2` 5.5K tris) wrapped in heavy tattered funeral robes
  stitched with rattling bronze coin-scales, a shadowy cowl framing twin golden
  pinpoint eyes, a chained brass ledger at the belt, and an ornate oar-staff
  crowned with a burning lantern orb. Use cloth-simulated sleeves, metallic
  coin-mail specular sparkle, and Phase II swirling spectral gold mist.

### Level 14 — Sorrow-Weaver Nyx

![Sorrow-Weaver Nyx](images/bosses/boss_14.png)

- **Title:** Warden of the Second Mile
- **Arena:** Second Mile — Spire of Whispering Skulls (`27x29`, Toll: 15 coins)
- **Stats:** 610 HP | 30 DMG | 5.2 Speed
- **Drop:** **Cracked Bronze Medallion** (*LEGIO VII* rank; +6 armor on kill)
- **Intro:** *"All those ghosts you robbed of coins scream behind you!"*
- **Defeat:** *"No... they salute their Centurion! Take your bronze medallion
  and march!"*
- **Lore:** Presiding over the Spire of Whispering Skulls, Sorrow-Weaver Nyx
  spins the grief and regrets of damned legions into razor-sharp psychic chains
  and mournful choirs. She hoarded Marcus's **Cracked Bronze Medallion**—stamped
  `LEGIO VII — CENTURION`—hoping to shatter his resolve by weaponizing the
  voices of every ghost whose under-tongue coins he collected in Set I. Instead,
  as Marcus battles beneath her cobalt-lit wings, the chorus reveals the truth:
  the ghosts in Purgatory were also framed by Severus's corrupt tribunal, and
  they gave their copper, silver, and gold willingly so their commander could
  climb out and avenge them all.
- **High-Poly Upgrade Plan:** Model a slender, floating spectral seraph of
  sorrow (`LOD0` 32K / `LOD1` 16K / `LOD2` 6K tris) adorned in iridescent
  violet-and-silver filigree armor, a cracked lunar halo trailing weeping blue
  wisps, gossamer translucent wings with animated edge dissolve, and a tuning-
  fork resonance staff. Author custom fresnel ghost-veil shaders, flowing scarf
  physics, and Phase II orbiting translucent whisper-skulls.

### Level 15 — Pyroclast Judicator

![Pyroclast Judicator](images/bosses/boss_15.png)

- **Title:** Warden of the Third Mile
- **Arena:** Third Mile — Bridge of Living Embers (`29x29`, Toll: 20 coins)
- **Stats:** 660 HP | 32 DMG | 5.2 Speed
- **Drop:** **Charred Family Locket** (spouse/child portrait; +25 max HP and
  +5 melee life-leech)
- **Intro:** *"Turn back, Centurion! Heaven's gates never open from below!"*
- **Defeat:** *"Then kick them off their hinges... and carry your family's
  locket home."*
- **Lore:** Guarding the Third Mile's magma span beside a shattered statue of
  Blind Justice, the Pyroclast Judicator enforces Hell's iron law that no
  verdict—however cruel—may ever be appealed from below. He taunts ascending
  souls with their deepest mortal attachments, holding Marcus's **Charred Family
  Locket** inside his volcanic gauntlet to convince the centurion that his
  sacrifice at the mortal bridge failed. Yet when Marcus splits the Judicator's
  halberd and pries open the soot-stained oval portrait of his spouse and child,
  the warmth inside proves they escaped Severus's purge alive.
- **High-Poly Upgrade Plan:** Sculpt a massive magma-plated magistrate knight
  (`LOD0` 32K / `LOD1` 16K / `LOD2` 6.2K tris) wearing a spiked basalt crown,
  layered volcanic obsidian cuirass glowing orange at every joint, heavy scale-
  of-fire pauldrons, and a towering double-headed executioner's halberd. Pair
  2K volcanic basalt + cooling lava-vein PBR textures with heat-haze distortion
  and Phase II erupting volcanic vents along the shoulders.

### Level 16 — Inquisitor Vael

![Inquisitor Vael](images/bosses/boss_16.png)

- **Title:** Warden of the Fourth Mile
- **Arena:** Fourth Mile — Labyrinth of False Sentences (`29x31`, Toll: 25
  coins)
- **Stats:** 720 HP | 34 DMG | 5.4 Speed
- **Drop:** **Blood-Stained Tribunal Writ** (Severus's forged warrant; +10
  weapon DMG and 3.75s Magic Spear cooldown)
- **Intro:** *"Your warrant is sealed in brimstone! Guilt is eternal!"*
- **Defeat:** *"My seal... shattered by a mortal spear! Take Severus's
  blood-stained writ!"*
- **Lore:** Chief archivist and torturer of the Fourth Mile, Inquisitor Vael
  personally countersigned Magistrate Severus's forged treason warrant in
  brimstone wax so Marcus's soul would drop straight past neutral judgment.
  Within the Labyrinth of False Sentences, Vael maintains burning stacks of
  doctored confessions and bribed testimonies, carving fresh verdicts with twin
  crimson-edged cleavers. He wears the **Blood-Stained Tribunal Writ** pinned to
  his gorget like a medal of office—and panics for the first time in millennia
  when the Magic Spear of Dawn punches straight through his infernal seal.
- **High-Poly Upgrade Plan:** Design an austere, razor-silhouetted inquisitor
  (`LOD0` 30K / `LOD1` 15K / `LOD2` 5.8K tris) in blackened iron ecclesiastical
  armor crowned with a five-spike iron penitent diadem, wax-sealed parchment
  purity seals flapping from shoulder clasps, a riveted iron face-mask, and
  twin rune-etched execution cleavers. Use high-contrast specular lacquer vs.
  charred parchment textures and Phase II crimson-ink slash trails.

### Level 17 — Dread-Seraph Ignis

![Dread-Seraph Ignis](images/bosses/boss_17.png)

- **Title:** Warden of the Fifth Mile
- **Arena:** Fifth Mile — Threshold of the Pit (`31x31`, Toll: 30 coins)
- **Stats:** 790 HP | 36 DMG | 5.6 Speed
- **Drop:** **Silver Acquittal Seal** (intercepted Senate exoneration; +25 max
  armor and 25% lava/fire hazard resistance)
- **Intro:** *"One mile remains between Hell and breath. I am that mile!"*
- **Defeat:** *"Claim the Senate's Silver Acquittal Seal... face the
  Arch-Warden!"*
- **Lore:** Fallen from an older order of celestial gatekeepers who chose rigid
  obedience over mercy, Dread-Seraph Ignis stands watch at the Fifth Mile where
  a single needle of pale daylight pierces Hell's red haze. Even after the
  First Consul signed Marcus Vance's full exoneration an hour before Severus's
  dagger struck, Ignis intercepted the **Silver Acquittal Seal** at the Pit's
  threshold rather than admit Hell's bureaucracy could err. Armed with radiant
  ivory-and-silver plate, blazing six-span wings, longsword, and mirror-bright
  shield, Ignis tests whether Marcus's conviction can withstand blinding fire.
- **High-Poly Upgrade Plan:** Build a majestic fallen-angel sentinel (`LOD0`
  38K / `LOD1` 19K / `LOD2` 7.5K tris) clad in fluted silver-and-alabaster
  cathedral plate marred by ash burns, a cracked golden sun-halo spinning behind
  the helm, multi-layered feathered fire-wings (individual primary/secondary
  vane cards), an etched kite shield, and a sun-forged longsword. Combine
  clearcoat silver PBR shaders with volumetric god-ray halo glow in Phase II.

### Level 18 — Malakor, Arch-Warden of False Condemnation

![Malakor, Arch-Warden of False Condemnation](images/bosses/boss_18.png)

- **Title:** Final Boss of Hell
- **Arena:** Sixth Mile — The Long Hard Road Out of Hell (`31x33`)
- **Stats:** 950 HP | 40 DMG | 5.8 Speed
- **Drop:** **Broken Shackles of False Condemnation** (shatters Malakor's blood
  pact, restores the full truth of Centurion Marcus Vance, and opens Victory)
- **Intro:** *"I claimed your soul on Severus's crooked writ! Stay dead, Marcus
  Vance!"*
- **Defeat:** *"NO! The shackles shatter and the writ burns! Hell cannot hold
  the unjustly damned!"*
- **Lore:** Lord of the Sixth Mile and architect of mortal-infernal blood
  pacts, Malakor feeds on the despair of the innocent far more greedily than
  the wicked—for an honest soul convinced of false guilt burns brightest in his
  chains. He personally struck the midnight bargain with Magistrate Severus,
  trading political immunity and hidden grain gold for Centurion Marcus Vance's
  murdered spirit. Beneath the open crimson-to-dawn sky of the final arena,
  Malakor towers in blood-lacquered obsidian plate and sovereign horns,
  wielding a colossal verdict greatsword forged from melted tribunal irons. His
  defeat shatters the **Broken Shackles of False Condemnation**, burns Severus's
  contract to white ash, and clears the Long Hard Road back to mortal dawn.
- **High-Poly Upgrade Plan:** Craft a flagship hero-tier final boss (`LOD0`
  45K / `LOD1` 22K / `LOD2` 9K tris) with an articulated 64-bone skeletal rig,
  sculpted demonic facial blendshapes (snarl, roar, shatter anguish), layered
  crimson-obsidian baroque plate with engraved pact runes, shredded sovereign
  cloak (soft-body cloth), tattered bat-seraph hybrid wings with veined ember
  membranes, broken shackle chains rattling from his wrists, and a two-handed
  molten-core verdict greatsword. Author 4K hero PBR textures (albedo, normal,
  ORM, emission, subsurface) plus a dynamic Phase II cracking-armor shader
  that bleeds blinding dawn light as his pact unravels.
