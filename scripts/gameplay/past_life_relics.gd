extends RefCounted

## Past-life keepsakes dropped by the six Set 3 bosses (Levels 13-18).
## Each relic reveals a concrete clue about Centurion Marcus Vance's mortal
## identity and betrayal by Magistrate Severus, and grants a tangible gameplay
## bonus on the Long Hard Road out of Hell.

enum Relic {
	SIGNET_RING,
	BRONZE_MEDALLION,
	FAMILY_LOCKET,
	TRIBUNAL_WRIT,
	ACQUITTAL_SEAL,
	BROKEN_SHACKLES,
}

const RELIC_ORDER: Array[int] = [
	Relic.SIGNET_RING,
	Relic.BRONZE_MEDALLION,
	Relic.FAMILY_LOCKET,
	Relic.TRIBUNAL_WRIT,
	Relic.ACQUITTAL_SEAL,
	Relic.BROKEN_SHACKLES,
]

const RELIC_SPECS: Dictionary = {
	Relic.SIGNET_RING: {
		"id": "signet_ring",
		"name": "Tarnished Signet Ring",
		"level": 13,
		"boss": "Toll-Keeper Charonax",
		"clue": "Past-Life Relic I (Tarnished Signet Ring): Etched with the twin-laurel crest of House Vance — you were a noble-born officer, never a nameless criminal.",
		"impact": "+20% coin yield from fallen demons",
	},
	Relic.BRONZE_MEDALLION: {
		"id": "bronze_medallion",
		"name": "Cracked Bronze Medallion",
		"level": 14,
		"boss": "Sorrow-Weaver Nyx",
		"clue": "Past-Life Relic II (Cracked Bronze Medallion): Stamped 'LEGIO VII — CENTURION' on scorched bronze — you commanded the Seventh Cohort and earned the civic wreath.",
		"impact": "Restores armor on enemy defeat",
	},
	Relic.FAMILY_LOCKET: {
		"id": "family_locket",
		"name": "Charred Family Locket",
		"level": 15,
		"boss": "Pyroclast Judicator",
		"clue": "Past-Life Relic III (Charred Family Locket): Inside sits a soot-stained portrait of your spouse and child — you held the bridge alone so they could escape the purge.",
		"impact": "+25 max HP and melee life-leech",
	},
	Relic.TRIBUNAL_WRIT: {
		"id": "tribunal_writ",
		"name": "Blood-Stained Tribunal Writ",
		"level": 16,
		"boss": "Inquisitor Vael",
		"clue": "Past-Life Relic IV (Blood-Stained Tribunal Writ): A forged treason warrant signed by Magistrate Severus to silence your testimony about his stolen grain ledgers.",
		"impact": "+10 weapon damage and faster Magic Spear cooldown",
	},
	Relic.ACQUITTAL_SEAL: {
		"id": "acquittal_seal",
		"name": "Silver Acquittal Seal",
		"level": 17,
		"boss": "Dread-Seraph Ignis",
		"clue": "Past-Life Relic V (Silver Acquittal Seal): Intercepted Senate exoneration bearing the First Consul's wax — you were declared innocent an hour before Severus's dagger struck.",
		"impact": "+25 max armor and 25% lava/fire hazard resistance",
	},
	Relic.BROKEN_SHACKLES: {
		"id": "broken_shackles",
		"name": "Broken Shackles of False Condemnation",
		"level": 18,
		"boss": "Malakor, Arch-Warden of False Condemnation",
		"clue": "Past-Life Relic VI (Broken Shackles): Severus's blood-pact irons shatter in your hands, restoring the full truth of Centurion Marcus Vance and opening the road out of Hell.",
		"impact": "Shatters Malakor's blood pact and opens the Victory ascent",
	},
}

var collected: Array[int] = []


static func is_valid_relic(relic_id: int) -> bool:
	return RELIC_SPECS.has(relic_id)


static func get_spec(relic_id: int) -> Dictionary:
	if not RELIC_SPECS.has(relic_id):
		return {}
	return (RELIC_SPECS[relic_id] as Dictionary).duplicate(true)


static func relic_for_set3_level(level_num: int) -> int:
	if level_num < 1 or level_num > RELIC_ORDER.size():
		return -1
	return RELIC_ORDER[level_num - 1]


func collect(relic_id: int) -> bool:
	if not is_valid_relic(relic_id):
		return false
	if relic_id in collected:
		return false
	collected.append(relic_id)
	return true


func has_relic(relic_id: int) -> bool:
	return relic_id in collected


func count() -> int:
	return collected.size()


func all_collected() -> bool:
	for r in RELIC_ORDER:
		if r not in collected:
			return false
	return true


func clear() -> void:
	collected.clear()


func collected_ids() -> Array[int]:
	var ordered: Array[int] = []
	for r in RELIC_ORDER:
		if r in collected:
			ordered.append(r)
	return ordered


func max_health_bonus() -> float:
	return 25.0 if has_relic(Relic.FAMILY_LOCKET) else 0.0


func max_armor_bonus() -> float:
	return 25.0 if has_relic(Relic.ACQUITTAL_SEAL) else 0.0


func damage_bonus() -> float:
	return 10.0 if has_relic(Relic.TRIBUNAL_WRIT) else 0.0


func spear_cooldown_reduction() -> float:
	return 1.25 if has_relic(Relic.TRIBUNAL_WRIT) else 0.0


func coin_multiplier() -> float:
	return 1.2 if has_relic(Relic.SIGNET_RING) else 1.0


func kill_armor_restore() -> float:
	return 6.0 if has_relic(Relic.BRONZE_MEDALLION) else 0.0


func melee_life_leech() -> float:
	return 5.0 if has_relic(Relic.FAMILY_LOCKET) else 0.0


func fire_resistance() -> float:
	return 0.25 if has_relic(Relic.ACQUITTAL_SEAL) else 0.0


func identity_dossier() -> Array[String]:
	var entries: Array[String] = []
	for r in RELIC_ORDER:
		if r in collected:
			var spec: Dictionary = RELIC_SPECS[r]
			entries.append("%s — %s" % [str(spec["name"]), str(spec["clue"])])
	return entries


func to_array() -> Array[int]:
	return collected_ids()


func from_array(raw: Array) -> void:
	clear()
	for item in raw:
		if item is int or item is float:
			collect(int(item))
