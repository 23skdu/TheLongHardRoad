extends RefCounted

## Single source of truth for the 18-level (3 sets of 6) campaign of
## The Long Hard Road: themes, maze dimensions, Set 1 body parts,
## Set 2 equipment + Level 12 magic spear, Set 3 ascension trials,
## all 18 bosses, enemy rosters, environmental clues, and memory fragments.

const LevelValidator := preload("res://scripts/gameplay/level_validator.gd")
const Equipment := preload("res://scripts/gameplay/equipment.gd")
const PastLifeRelics := preload("res://scripts/gameplay/past_life_relics.gd")

const SET_TITLES: Dictionary = {
	1: "Set I — Reclaiming the Body",
	2: "Set II — Remembering and Arming",
	3: "Set III — The Long Hard Road",
}

const LEVELS: Array[Dictionary] = [
	# ---- SET 1: Reclaiming the Body (Ghosts ONLY as regular enemies) ----
	{
		"set": 1, "level": 1, "index": 1,
		"title": "Ash Corridor of the Nameless",
		"maze_width": 17, "maze_height": 17,
		"enemy_types": ["ghost"], "enemy_count": 6,
		"has_shrine": false, "toll_cost": 0,
		"boss": {
			"name": "Marrow-Thief Cael",
			"title": "Keeper of the Left Stride",
			"health": 90.0, "damage": 8.0, "speed": 3.4,
			"intro": "A hollow wisp dares crawl? Your left leg belongs to the embers.",
			"defeat": "Take your bone and sinew... walk if you can.",
			"reward_type": "body_part", "reward_part": 0,  # LEG_LEFT
			"reward_label": "Left Leg",
		},
		"clues": [
			"Carved in obsidian: 'You died with iron at your back, not in your hand.'",
			"A charred legion buckle lies half-melted beside a skull pillar.",
		],
		"memory_fragment": "Memory I (Left Leg): Cold marble under bare heels. A courtroom lit by torches. Someone shouted your rank before the blade fell.",
	},
	{
		"set": 1, "level": 2, "index": 2,
		"title": "Gallery of Sundered Steps",
		"maze_width": 17, "maze_height": 19,
		"enemy_types": ["ghost"], "enemy_count": 7,
		"has_shrine": false, "toll_cost": 0,
		"boss": {
			"name": "Vexis the Hobbler",
			"title": "Warden of Broken Gait",
			"health": 110.0, "damage": 9.0, "speed": 3.8,
			"intro": "Two legs make a runner. No soul outruns these flames.",
			"defeat": "Run then, dead man... deeper into the furnace!",
			"reward_type": "body_part", "reward_part": 1,  # LEG_RIGHT
			"reward_label": "Right Leg",
		},
		"clues": [
			"A whisper from the flames: 'The copper under every tongue was paid to keep you silent.'",
			"Bootprints burned into black stone march stubbornly uphill.",
		],
		"memory_fragment": "Memory II (Right Leg): Marching through ash and rain at the head of the Seventh Cohort. You never broke ranks—even when ordered to betray the city.",
	},
	{
		"set": 1, "level": 3, "index": 3,
		"title": "Vault of Severed Oaths",
		"maze_width": 19, "maze_height": 19,
		"enemy_types": ["ghost"], "enemy_count": 8,
		"has_shrine": false, "toll_cost": 0,
		"boss": {
			"name": "Ashen Grasp",
			"title": "Collector of Left Hands",
			"health": 135.0, "damage": 11.0, "speed": 4.0,
			"intro": "Ghost fists bruise nothing. Fight me with smoke and regret!",
			"defeat": "Your grip returns... steel will remember your palm.",
			"reward_type": "body_part", "reward_part": 2,  # ARM_LEFT
			"reward_label": "Left Arm",
		},
		"clues": [
			"Scorched parchment: 'Witnesses were bribed with silver; the magistrate signed in blood.'",
			"An iron gauntlet imprint glows inside a wall of living fire.",
		],
		"memory_fragment": "Memory III (Left Arm): Raising your left hand to swear loyalty to the Republic—not to Magistrate Severus.",
	},
	{
		"set": 1, "level": 4, "index": 4,
		"title": "Furnace of the Sword-Hand",
		"maze_width": 19, "maze_height": 21,
		"enemy_types": ["ghost"], "enemy_count": 9,
		"has_shrine": false, "toll_cost": 0,
		"boss": {
			"name": "Cinder-Duelist Orin",
			"title": "Binder of the Right Arm",
			"health": 160.0, "damage": 13.0, "speed": 4.2,
			"intro": "Let us see if a half-built spirit still remembers how to strike.",
			"defeat": "Both arms whole... Hell will regret letting you keep them.",
			"reward_type": "body_part", "reward_part": 3,  # ARM_RIGHT
			"reward_label": "Right Arm",
		},
		"clues": [
			"Skull-etched lintel: 'Your own lieutenant wept while locking your chains.'",
			"Gold dust flecks the cracked obsidian near the arena threshold.",
		],
		"memory_fragment": "Memory IV (Right Arm): A calloused sword hand gripping a pommel. You refused to slaughter the starving quarter, so they called you traitor.",
	},
	{
		"set": 1, "level": 5, "index": 5,
		"title": "Ossuary of Hollow Ribs",
		"maze_width": 21, "maze_height": 21,
		"enemy_types": ["ghost"], "enemy_count": 10,
		"has_shrine": false, "toll_cost": 0,
		"boss": {
			"name": "Brimstone Flayer",
			"title": "Carver of the Vessel",
			"health": 190.0, "damage": 14.0, "speed": 4.3,
			"intro": "Limbs without a heart are puppets. I keep your chest in cinders!",
			"defeat": "Feel the pulse return... feel how heavy vengeance weighs.",
			"reward_type": "body_part", "reward_part": 4,  # TORSO
			"reward_label": "Torso",
		},
		"clues": [
			"A bone pillar bears a fresh spear wound matching the scar across your chest.",
			"Whispering embers spell two words: 'MARCUS... VANCE...'",
		],
		"memory_fragment": "Memory V (Torso): Breath floods your lungs for the first time since death. Your name is Marcus Vance, Centurion of the Seventh.",
	},
	{
		"set": 1, "level": 6, "index": 6,
		"title": "Throne of the Bloodied Crown",
		"maze_width": 21, "maze_height": 23,
		"enemy_types": ["ghost"], "enemy_count": 12,
		"has_shrine": false, "toll_cost": 0,
		"boss": {
			"name": "Dread-Choir Scribe",
			"title": "Keeper of the Bloodied Head",
			"health": 230.0, "damage": 16.0, "speed": 4.5,
			"intro": "One final piece—your skull, slick with the blood of false judgment!",
			"defeat": "You are whole again, Marcus Vance. Now remember what they took!",
			"reward_type": "body_part", "reward_part": 5,  # HEAD
			"reward_label": "Head",
		},
		"clues": [
			"A cracked bronze mirror reflects a bloodied skull flickering into a human face.",
			"Inscription: 'Six pieces make a man; six arms make a soldier.'",
		],
		"memory_fragment": "Memory VI (Head): The bloodied head snaps into place. Darkness shatters. You remember your face, your voice, and the false sentence that cast you here.",
	},

	# ---- SET 2: Remembering and Arming (Levels 7-12) ----
	{
		"set": 2, "level": 1, "index": 7,
		"title": "Foundry of the Gladius",
		"maze_width": 21, "maze_height": 23,
		"enemy_types": ["flame_imp", "bone_stalker"], "enemy_count": 10,
		"has_shrine": true, "toll_cost": 0,
		"boss": {
			"name": "Pyre-Smith Vulkar",
			"title": "Forger of Blood-Iron",
			"health": 260.0, "damage": 17.0, "speed": 4.4,
			"intro": "Your old short sword still screams in my coals, Centurion!",
			"defeat": "The gladius knows its master's hand.",
			"reward_type": "equipment", "reward_slot": Equipment.Slot.WEAPON,
			"reward_item": "short_gladius_sword", "reward_label": "Short Gladius Sword",
		},
		"clues": [
			"On the blade's fuller: 'LEGIO VII — MARCUS VANCE.'",
			"A demon-forged tally records coins paid by a living magistrate for your damnation.",
		],
		"memory_fragment": "Memory VII (Gladius): You drew this gladius only to shield civilians. Severus had it snapped and tossed into the pyre beside your body.",
	},
	{
		"set": 2, "level": 2, "index": 8,
		"title": "Bulwark of Charred Oak",
		"maze_width": 23, "maze_height": 23,
		"enemy_types": ["flame_imp", "bone_stalker", "hellhound"], "enemy_count": 11,
		"has_shrine": true, "toll_cost": 0,
		"boss": {
			"name": "Iron-Maw Bastion",
			"title": "Breaker of Shields",
			"health": 295.0, "damage": 19.0, "speed": 4.5,
			"intro": "Hide behind bone and flame—nothing blocks my hammer!",
			"defeat": "Stand firm then... parry the storm ahead.",
			"reward_type": "equipment", "reward_slot": Equipment.Slot.SHIELD,
			"reward_item": "shield", "reward_label": "Shield",
		},
		"clues": [
			"Scorched eagle insignia still gleams beneath layers of soot.",
			"A soul-shrine hums: 'Coins from the dead buy strength for the climbing.'",
		],
		"memory_fragment": "Memory VIII (Shield): Holding the northern gate alone through the night while the Senate fled. Your shield bent, never broke.",
	},
	{
		"set": 2, "level": 3, "index": 9,
		"title": "Catacomb of the Iron Brow",
		"maze_width": 23, "maze_height": 25,
		"enemy_types": ["flame_imp", "hellhound", "cacodemon"], "enemy_count": 12,
		"has_shrine": true, "toll_cost": 0,
		"boss": {
			"name": "Gaze of the Cinder-Eye",
			"title": "Crown-Taker",
			"health": 330.0, "damage": 20.0, "speed": 4.7,
			"intro": "Fresh head, unarmored skull—easy meat for Hellfire!",
			"defeat": "Wear your iron crest. Even demons bow to stubborn steel.",
			"reward_type": "equipment", "reward_slot": Equipment.Slot.HELMET,
			"reward_item": "helmet", "reward_label": "Helmet",
		},
		"clues": [
			"The visor still bears the dent from the assassin's poisoned bolt.",
			"Carved warning: 'Severus struck a pact with the Arch-Warden to bury the truth.'",
		],
		"memory_fragment": "Memory IX (Helmet): The magistrate's secret ledger—grain shipments sold to raiders while citizens starved. You found it, so you had to vanish.",
	},
	{
		"set": 2, "level": 4, "index": 10,
		"title": "Crucible of the Rib-Plate",
		"maze_width": 25, "maze_height": 25,
		"enemy_types": ["bone_stalker", "hellhound", "cacodemon"], "enemy_count": 13,
		"has_shrine": true, "toll_cost": 0,
		"boss": {
			"name": "Molten Cuirassier",
			"title": "Warden of the Breastplate",
			"health": 370.0, "damage": 22.0, "speed": 4.6,
			"intro": "Your armor cooled in lava. Come rip it from my chest!",
			"defeat": "Steel meets flesh... the Centurion stands clad again.",
			"reward_type": "equipment", "reward_slot": Equipment.Slot.BREASTPLATE,
			"reward_item": "breastplate", "reward_label": "Breastplate",
		},
		"clues": [
			"Stamped inside the cuirass: 'Unbroken in duty, unbowed in death.'",
			"Demonic scribes whisper of a sealed spear kept in the Twelfth Chamber.",
		],
		"memory_fragment": "Memory X (Breastplate): They stripped your armor in the courtyard before the false tribunal so the crowd would not recognize their defender.",
	},
	{
		"set": 2, "level": 5, "index": 11,
		"title": "Trench of Searing Greaves",
		"maze_width": 25, "maze_height": 27,
		"enemy_types": ["flame_imp", "bone_stalker", "cacodemon", "obsidian_golem"], "enemy_count": 14,
		"has_shrine": true, "toll_cost": 0,
		"boss": {
			"name": "Cinder-Hound Sovereign",
			"title": "Stalker of Greaves and Boots",
			"health": 410.0, "damage": 24.0, "speed": 5.0,
			"intro": "My pack chews through bone and iron alike! Your greaves and war-boots are mine!",
			"defeat": "Take your greaves and boots... the Big Boss awaits above.",
			"reward_type": "equipment_pair",
			"reward_slot": Equipment.Slot.GREAVES, "reward_item": "greaves",
			"secondary_slot": Equipment.Slot.BOOTS, "secondary_item": "boots",
			"reward_label": "Greaves + Boots",
		},
		"clues": [
			"A torn crimson cloak hangs from a skull sconce.",
			"Inscription: 'Beyond the Twelfth Warden lies the road no damned soul has walked.'",
		],
		"memory_fragment": "Memory XI (Greaves & Boots): Kneeling only once—to lift a fallen standard-bearer—then marching in iron greaves and war-boots that never faltered.",
	},
	{
		"set": 2, "level": 6, "index": 12,
		"title": "Citadel of the Magic Spear",
		"maze_width": 27, "maze_height": 27,
		"enemy_types": ["flame_imp", "hellhound", "cacodemon", "obsidian_golem"], "enemy_count": 15,
		"has_shrine": true, "toll_cost": 0,
		"boss": {
			"name": "General Khaz-Gorr",
			"title": "Big Boss of the Armory",
			"health": 520.0, "damage": 27.0, "speed": 4.9,
			"intro": "I hold the Magic Spear of Dawn! Kneel or burn!",
			"defeat": "Impossible... the Magic Spear blazes in mortal hands! Walk the Long Hard Road!",
			"reward_type": "magic_spear",
			"reward_item": "magic_spear", "reward_label": "Magic Spear",
		},
		"clues": [
			"Runes along the obsidian dais: 'The Magic Spear pierces lies forged in Hellfire.'",
			"A vision shows the final six ascending mazes rising toward pale daylight.",
		],
		"memory_fragment": "Memory XII (Magic Spear): Already clad from helm to boots, you claim the blazing Magic Spear and every fragment of your warrior soul ignites.",
	},

	# ---- SET 3: The Long Hard Road (Levels 13-18) ----
	{
		"set": 3, "level": 1, "index": 13,
		"title": "First Mile — Gate of the Ferryman",
		"maze_width": 27, "maze_height": 27,
		"enemy_types": ["flame_imp", "bone_stalker", "hellhound", "cacodemon", "obsidian_golem"], "enemy_count": 14,
		"has_shrine": true, "toll_cost": 10,
		"boss": {
			"name": "Toll-Keeper Charonax",
			"title": "Warden of the First Mile",
			"health": 560.0, "damage": 28.0, "speed": 5.0,
			"intro": "Coin buys passage; steel buys survival. Show me both!",
			"defeat": "The toll is paid in gold and blood. Take back your house's signet and ascend.",
			"reward_type": "relic",
			"reward_relic": PastLifeRelics.Relic.SIGNET_RING,
			"reward_label": "Tarnished Signet Ring",
			"relic_clue": PastLifeRelics.RELIC_SPECS[PastLifeRelics.Relic.SIGNET_RING]["clue"],
		},
		"clues": [
			"The ferryman's ledger lists Magistrate Severus's soul as collateral.",
			"Faint cool air drifts down a vertical fissure overhead.",
		],
		"memory_fragment": "Memory XIII: You remember the night of your murder—poison in your cup, then a dagger in the dark so no honor guard could witness.",
	},
	{
		"set": 3, "level": 2, "index": 14,
		"title": "Second Mile — Spire of Whispering Skulls",
		"maze_width": 27, "maze_height": 29,
		"enemy_types": ["flame_imp", "hellhound", "cacodemon", "obsidian_golem", "arch_fiend"], "enemy_count": 15,
		"has_shrine": true, "toll_cost": 15,
		"boss": {
			"name": "Sorrow-Weaver Nyx",
			"title": "Warden of the Second Mile",
			"health": 610.0, "damage": 30.0, "speed": 5.2,
			"intro": "All those ghosts you robbed of coins scream behind you!",
			"defeat": "No... they salute their Centurion! Take your bronze medallion and march!",
			"reward_type": "relic",
			"reward_relic": PastLifeRelics.Relic.BRONZE_MEDALLION,
			"reward_label": "Cracked Bronze Medallion",
			"relic_clue": PastLifeRelics.RELIC_SPECS[PastLifeRelics.Relic.BRONZE_MEDALLION]["clue"],
		},
		"clues": [
			"The ghosts of Set 1 gave their coins willingly—hoping one of them would break out.",
			"Obsidian walls begin to crack, revealing iron roots of the mortal world.",
		],
		"memory_fragment": "Memory XIV: The other spirits in Purgatory were also framed by Severus's tribunal—each coin under a tongue was a silent prayer for justice.",
	},
	{
		"set": 3, "level": 3, "index": 15,
		"title": "Third Mile — Bridge of Living Embers",
		"maze_width": 29, "maze_height": 29,
		"enemy_types": ["bone_stalker", "hellhound", "cacodemon", "obsidian_golem", "arch_fiend"], "enemy_count": 16,
		"has_shrine": true, "toll_cost": 20,
		"boss": {
			"name": "Pyroclast Judicator",
			"title": "Warden of the Third Mile",
			"health": 660.0, "damage": 32.0, "speed": 5.2,
			"intro": "Turn back, Centurion! Heaven's gates never open from below!",
			"defeat": "Then kick them off their hinges... and carry your family's locket home.",
			"reward_type": "relic",
			"reward_relic": PastLifeRelics.Relic.FAMILY_LOCKET,
			"reward_label": "Charred Family Locket",
			"relic_clue": PastLifeRelics.RELIC_SPECS[PastLifeRelics.Relic.FAMILY_LOCKET]["clue"],
		},
		"clues": [
			"A shattered statue of Blind Justice stands upright amid the magma.",
			"Your Magic Spear hums brighter as the ceiling of Hell draws closer.",
		],
		"memory_fragment": "Memory XV: Your family survived because you delayed the guards at the bridge. Your sacrifice was never in vain.",
	},
	{
		"set": 3, "level": 4, "index": 16,
		"title": "Fourth Mile — Labyrinth of False Sentences",
		"maze_width": 29, "maze_height": 31,
		"enemy_types": ["flame_imp", "bone_stalker", "cacodemon", "obsidian_golem", "arch_fiend"], "enemy_count": 17,
		"has_shrine": true, "toll_cost": 25,
		"boss": {
			"name": "Inquisitor Vael",
			"title": "Warden of the Fourth Mile",
			"health": 720.0, "damage": 34.0, "speed": 5.4,
			"intro": "Your warrant is sealed in brimstone! Guilt is eternal!",
			"defeat": "My seal... shattered by a mortal spear! Take Severus's blood-stained writ!",
			"reward_type": "relic",
			"reward_relic": PastLifeRelics.Relic.TRIBUNAL_WRIT,
			"reward_label": "Blood-Stained Tribunal Writ",
			"relic_clue": PastLifeRelics.RELIC_SPECS[PastLifeRelics.Relic.TRIBUNAL_WRIT]["clue"],
		},
		"clues": [
			"Burning archives show your acquittal edict—hidden by Severus before dawn.",
			"The skull carvings along these corridors look afraid.",
		],
		"memory_fragment": "Memory XVI: The Senate had already cleared your name—Severus murdered you an hour before the courier arrived.",
	},
	{
		"set": 3, "level": 5, "index": 17,
		"title": "Fifth Mile — Threshold of the Pit",
		"maze_width": 31, "maze_height": 31,
		"enemy_types": ["hellhound", "cacodemon", "obsidian_golem", "arch_fiend"], "enemy_count": 18,
		"has_shrine": true, "toll_cost": 30,
		"boss": {
			"name": "Dread-Seraph Ignis",
			"title": "Warden of the Fifth Mile",
			"health": 790.0, "damage": 36.0, "speed": 5.6,
			"intro": "One mile remains between Hell and breath. I am that mile!",
			"defeat": "Claim the Senate's Silver Acquittal Seal... face the Arch-Warden!",
			"reward_type": "relic",
			"reward_relic": PastLifeRelics.Relic.ACQUITTAL_SEAL,
			"reward_label": "Silver Acquittal Seal",
			"relic_clue": PastLifeRelics.RELIC_SPECS[PastLifeRelics.Relic.ACQUITTAL_SEAL]["clue"],
		},
		"clues": [
			"Sunlight—thin as a needle—pierces the red haze above the arena.",
			"Every limb, plate, and memory aligns into unbreakable resolve.",
		],
		"memory_fragment": "Memory XVII: You did not belong in Hell for a single heartbeat. Only your refusal to stay dead carried you through seventeen circles.",
	},
	{
		"set": 3, "level": 6, "index": 18,
		"title": "Sixth Mile — The Long Hard Road Out of Hell",
		"maze_width": 31, "maze_height": 33,
		"enemy_types": ["bone_stalker", "hellhound", "cacodemon", "obsidian_golem", "arch_fiend"], "enemy_count": 20,
		"has_shrine": true, "toll_cost": 0,
		"boss": {
			"name": "Malakor, Arch-Warden of False Condemnation",
			"title": "Final Boss of Hell",
			"health": 950.0, "damage": 40.0, "speed": 5.8,
			"intro": "I claimed your soul on Severus's crooked writ! Stay dead, Marcus Vance!",
			"defeat": "NO! The shackles shatter and the writ burns! Hell cannot hold the unjustly damned!",
			"reward_type": "victory",
			"reward_relic": PastLifeRelics.Relic.BROKEN_SHACKLES,
			"reward_label": "Broken Shackles of False Condemnation",
			"relic_clue": PastLifeRelics.RELIC_SPECS[PastLifeRelics.Relic.BROKEN_SHACKLES]["clue"],
		},
		"clues": [
			"The contract bearing Magistrate Severus's signature crumbles to white ash.",
			"Ahead climbs a steep obsidian road into cold, honest dawn.",
		],
		"memory_fragment": "Full Truth Revealed: You are Centurion Marcus Vance, framed by Magistrate Severus to hide his treason and sold to Malakor by blood pact. Whole in body, clad in steel, wielding the Magic Spear, you shatter the false sentence and walk the Long Hard Road out of Hell.",
	},
]

const UPGRADES: Dictionary = {
	"heal_pack": {"name": "Soul Draught (+50 HP)", "cost": 5, "kind": "heal", "amount": 50.0},
	"armor_pack": {"name": "Forged Plates (+40 Armor)", "cost": 8, "kind": "armor", "amount": 40.0},
	"ammo_pack": {"name": "Hellfire Munitions", "cost": 6, "kind": "ammo", "amount": 20},
	"vitality_up": {"name": "Blood Vitality (+20 Max HP)", "cost": 15, "kind": "vitality", "amount": 20.0},
	"damage_up": {"name": "Tempered Fury (+5 Base DMG)", "cost": 20, "kind": "damage", "amount": 5.0},
}


static func get_level_spec_readonly(set_num: int, level_num: int) -> Dictionary:
	if not LevelValidator.is_valid_level(set_num, level_num):
		return {}
	var idx := (set_num - 1) * 6 + (level_num - 1)
	return LEVELS[idx]


static func get_level_spec(set_num: int, level_num: int) -> Dictionary:
	var spec := get_level_spec_readonly(set_num, level_num)
	if spec.is_empty():
		return {}
	return spec.duplicate(true)


static func get_set_title(set_num: int) -> String:
	return str(SET_TITLES.get(set_num, ""))


static func all_level_specs() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in LEVELS:
		out.append(entry.duplicate(true))
	return out


static func get_upgrade_spec(upgrade_id: String) -> Dictionary:
	if not UPGRADES.has(upgrade_id):
		return {}
	return UPGRADES[upgrade_id].duplicate(true)


static func available_upgrades() -> Array[String]:
	var ids: Array[String] = []
	for k in UPGRADES.keys():
		ids.append(str(k))
	ids.sort()
	return ids


static func get_past_life_relic_spec(level_num: int) -> Dictionary:
	var relic_id := PastLifeRelics.relic_for_set3_level(level_num)
	if relic_id < 0:
		return {}
	return PastLifeRelics.get_spec(relic_id)
