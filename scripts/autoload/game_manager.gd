extends Node

## High-level game state singleton for The Long Hard Road.
##
## Owns and coordinates body-part reclamation (Set 1), equipment + Magic Spear
## (Set 2), ascension & tolls (Set 3), coin economy with per-denomination
## bookkeeping, clues/memories, player vitals/ammo/shield/arsenal, game state,
## settings, and multi-slot save/load with corruption recovery.

const ClueJournal := preload("res://scripts/gameplay/clue_journal.gd")
const LevelProgression := preload("res://scripts/gameplay/level_progression.gd")
const CampaignData := preload("res://scripts/gameplay/campaign_data.gd")
const Equipment := preload("res://scripts/gameplay/equipment.gd")
const HealthArmor := preload("res://scripts/gameplay/health_armor.gd")
const Ammo := preload("res://scripts/gameplay/ammo.gd")
const Shield := preload("res://scripts/gameplay/shield.gd")
const MagicSpear := preload("res://scripts/gameplay/magic_spear.gd")
const GameState := preload("res://scripts/gameplay/game_state.gd")
const SettingsStore := preload("res://scripts/gameplay/settings_store.gd")
const Pickup := preload("res://scripts/gameplay/pickup.gd")
const SaveData := preload("res://scripts/gameplay/save_data.gd")
const PastLifeRelics := preload("res://scripts/gameplay/past_life_relics.gd")

signal state_changed
signal reward_claimed(reward: Dictionary)
signal clue_unlocked(text: String)

enum BodyPart {
	LEG_LEFT,
	LEG_RIGHT,
	ARM_LEFT,
	ARM_RIGHT,
	TORSO,
	HEAD,
}

const BODY_PART_ORDER: Array[int] = [
	BodyPart.LEG_LEFT,
	BodyPart.LEG_RIGHT,
	BodyPart.ARM_LEFT,
	BodyPart.ARM_RIGHT,
	BodyPart.TORSO,
	BodyPart.HEAD,
]

# Campaign shape, owned by LevelProgression.
const LEVELS_PER_SET: int = LevelProgression.LEVELS_PER_SET
const NUM_SETS: int = LevelProgression.NUM_SETS

# Permanent vitality granted for every boss defeated. Killing a boss also
# fully restores health (applied by LevelController when the boss falls).
const BOSS_BONUS_HP_PER_BOSS: float = 10.0
const BOSS_BONUS_ARMOR_PER_BOSS: float = 10.0

# Coin economy (collected from defeated ghosts in Set 1 and demons in Sets 2-3).
enum Coin {
	COPPER = 1,
	SILVER = 5,
	GOLD = 25,
}

var progression := LevelProgression.new()
var journal := ClueJournal.new()
var game_state := GameState.new()
var equipment := Equipment.new()
var vitals := HealthArmor.new()
var ammo := Ammo.new()
var shield := Shield.new()
var magic_spear := MagicSpear.new()
var relics := PastLifeRelics.new()
var settings_store := SettingsStore.new()

var reclaimed_parts: Array[int] = []
var coins: int = 0
var coin_denominations: Dictionary = {
	Coin.COPPER: 0,
	Coin.SILVER: 0,
	Coin.GOLD: 0,
}
var has_magic_spear: bool = false
var damage_upgrade_level: int = 0
var vitality_upgrade_level: int = 0
var bosses_defeated_count: int = 0
var paid_tolls: Array[String] = []
var active_slot: int = 0

var current_set: int:
	get:
		return progression.current_set

var current_level: int:
	get:
		return progression.current_level

var clues: Array[String]:
	get:
		return journal.clues


func _ready() -> void:
	reset()


func reset() -> void:
	reclaimed_parts.clear()
	progression.reset()
	journal.clear()
	game_state.state = GameState.State.MENU
	equipment = Equipment.new()
	vitals = HealthArmor.new()
	ammo = Ammo.new()
	ammo.add(Ammo.Type.BULLETS, 36)
	ammo.add(Ammo.Type.SHELLS, 12)
	ammo.add(Ammo.Type.ROCKETS, 4)
	ammo.add(Ammo.Type.CELLS, 24)
	shield = Shield.new()
	magic_spear = MagicSpear.new()
	relics = PastLifeRelics.new()
	coins = 0
	coin_denominations = {
		Coin.COPPER: 0,
		Coin.SILVER: 0,
		Coin.GOLD: 0,
	}
	has_magic_spear = false
	damage_upgrade_level = 0
	vitality_upgrade_level = 0
	bosses_defeated_count = 0
	paid_tolls.clear()
	sync_vitals_with_progression()
	state_changed.emit()


func add_coin(denomination: Coin) -> void:
	var val := int(denomination)
	if val <= 0:
		return
	var gained := int(ceil(float(val) * relics.coin_multiplier()))
	coins += gained
	if coin_denominations.has(val):
		coin_denominations[val] = int(coin_denominations[val]) + 1
	state_changed.emit()


func coin_count() -> int:
	return coins


func denomination_count(denomination: Coin) -> int:
	return int(coin_denominations.get(int(denomination), 0))


func spend_coins(amount: int) -> bool:
	if amount <= 0:
		return false
	if coins < amount:
		return false
	coins -= amount
	state_changed.emit()
	return true


func add_ammo(ammo_type: int, amount: int) -> void:
	if amount <= 0:
		return
	ammo.add(ammo_type as Ammo.Type, amount)
	state_changed.emit()


func reclaim_part(part: BodyPart) -> void:
	if part in reclaimed_parts:
		return
	reclaimed_parts.append(part)
	sync_vitals_with_progression()
	if part == BodyPart.TORSO:
		vitals.heal(50.0)
		vitals.add_armor(25.0)
	state_changed.emit()


func has_part(part: BodyPart) -> bool:
	return part in reclaimed_parts


func all_parts_reclaimed() -> bool:
	for part in BODY_PART_ORDER:
		if part not in reclaimed_parts:
			return false
	return true


func reclaim_equipment(slot: int, item_name: String) -> void:
	var clean := item_name.strip_edges()
	if clean == "":
		return
	equipment.equip(slot as Equipment.Slot, clean)
	sync_vitals_with_progression()
	vitals.add_armor(equipment.armor_bonus() * 0.5)
	state_changed.emit()


func grant_magic_spear() -> void:
	has_magic_spear = true
	state_changed.emit()


func reclaim_relic(relic_id: int) -> bool:
	if not relics.collect(relic_id):
		return false
	var spec := PastLifeRelics.get_spec(relic_id)
	var clue_text := str(spec.get("clue", ""))
	if clue_text != "":
		add_clue(clue_text)
	sync_vitals_with_progression()
	if relic_id == PastLifeRelics.Relic.FAMILY_LOCKET:
		vitals.heal(relics.max_health_bonus())
	elif relic_id == PastLifeRelics.Relic.ACQUITTAL_SEAL:
		vitals.add_armor(relics.max_armor_bonus())
	state_changed.emit()
	return true


func has_relic(relic_id: int) -> bool:
	return relics.has_relic(relic_id)


func relic_count() -> int:
	return relics.count()


func all_relics_reclaimed() -> bool:
	return relics.all_collected()


func sync_vitals_with_progression() -> void:
	var torso_hp := 50.0 if has_part(BodyPart.TORSO) else 0.0
	var torso_armor := 50.0 if has_part(BodyPart.TORSO) else 0.0
	var equip_armor := equipment.armor_bonus()
	var vit_hp := float(vitality_upgrade_level) * 20.0
	var boss_hp := BOSS_BONUS_HP_PER_BOSS * float(bosses_defeated_count)
	var boss_armor := BOSS_BONUS_ARMOR_PER_BOSS * float(bosses_defeated_count)
	var relic_hp := relics.max_health_bonus()
	var relic_armor := relics.max_armor_bonus()
	vitals.max_health = 100.0 + torso_hp + vit_hp + boss_hp + relic_hp
	vitals.max_armor = 100.0 + torso_armor + equip_armor + boss_armor + relic_armor
	vitals.health = minf(vitals.health, vitals.max_health)
	vitals.armor = minf(vitals.armor, vitals.max_armor)
	if magic_spear != null:
		magic_spear.cooldown = maxf(1.5, 5.0 - relics.spear_cooldown_reduction())


func damage_upgrade_bonus() -> float:
	return float(damage_upgrade_level) * 5.0


## Cumulative max-health (and max-armor) bonus earned from defeated bosses.
func boss_vitality_bonus() -> float:
	return BOSS_BONUS_HP_PER_BOSS * float(bosses_defeated_count)


## Canonical boss-defeat reward pipeline: uses Pickup to grant Set 1 body parts,
## Set 2 equipment (+ Level 12 Magic Spear), and records the unlocked memory fragment.
func apply_boss_reward(set_num: int, level_num: int) -> Dictionary:
	var spec := CampaignData.get_level_spec(set_num, level_num)
	if spec.is_empty():
		return {}
	var boss_spec: Dictionary = spec.get("boss", {})
	var reward_type := str(boss_spec.get("reward_type", ""))
	var reward_label := str(boss_spec.get("reward_label", ""))

	match reward_type:
		"body_part":
			var part_val := int(boss_spec.get("reward_part", 0))
			var p := Pickup.new(Pickup.Type.BODY_PART, part_val)
			p.apply_to(self)
		"equipment":
			var p := Pickup.new(Pickup.Type.EQUIPMENT, {
				"slot": int(boss_spec.get("reward_slot", 0)),
				"item": str(boss_spec.get("reward_item", "")),
			})
			p.apply_to(self)
		"equipment_pair":
			var primary_pickup := Pickup.new(Pickup.Type.EQUIPMENT, {
				"slot": int(boss_spec.get("reward_slot", Equipment.Slot.GREAVES)),
				"item": str(boss_spec.get("reward_item", "greaves")),
			})
			primary_pickup.apply_to(self)
			var secondary_pickup := Pickup.new(Pickup.Type.EQUIPMENT, {
				"slot": int(boss_spec.get("secondary_slot", Equipment.Slot.BOOTS)),
				"item": str(boss_spec.get("secondary_item", "boots")),
			})
			secondary_pickup.apply_to(self)
		"magic_spear":
			var spear_pickup := Pickup.new(Pickup.Type.EQUIPMENT, "magic_spear")
			spear_pickup.apply_to(self)
		"relic":
			if boss_spec.has("reward_relic"):
				var relic_pickup := Pickup.new(Pickup.Type.RELIC, int(boss_spec["reward_relic"]))
				relic_pickup.apply_to(self)
		"victory":
			if boss_spec.has("reward_relic"):
				var final_relic := Pickup.new(Pickup.Type.RELIC, int(boss_spec["reward_relic"]))
				final_relic.apply_to(self)
			if game_state.is_playing():
				game_state.transition(GameState.State.VICTORY)
		_:
			pass

	var memory := str(spec.get("memory_fragment", ""))
	if memory != "":
		add_clue(memory)

	# Every boss kill permanently raises max health and max armor rating;
	# LevelController additionally restores health to full on boss defeat.
	bosses_defeated_count += 1
	sync_vitals_with_progression()

	var result := {
		"set": set_num,
		"level": level_num,
		"boss_name": str(boss_spec.get("name", "")),
		"defeat_line": str(boss_spec.get("defeat", "")),
		"reward_type": reward_type,
		"reward_label": reward_label,
		"reward_relic": int(boss_spec.get("reward_relic", -1)),
		"relic_clue": str(boss_spec.get("relic_clue", "")),
		"memory_fragment": memory,
		"bosses_defeated_count": bosses_defeated_count,
	}
	state_changed.emit()
	reward_claimed.emit(result)
	return result


func purchase_upgrade(upgrade_id: String) -> bool:
	var spec := CampaignData.get_upgrade_spec(upgrade_id)
	if spec.is_empty():
		return false
	var cost := int(spec.get("cost", 0))
	if not spend_coins(cost):
		return false
	var kind := str(spec.get("kind", ""))
	match kind:
		"heal":
			vitals.heal(float(spec.get("amount", 50.0)))
		"armor":
			vitals.add_armor(float(spec.get("amount", 40.0)))
		"ammo":
			var amt := int(spec.get("amount", 20))
			ammo.add(Ammo.Type.BULLETS, amt)
			ammo.add(Ammo.Type.SHELLS, maxi(1, int(float(amt) / 2.0)))
			ammo.add(Ammo.Type.ROCKETS, maxi(1, int(float(amt) / 5.0)))
			ammo.add(Ammo.Type.CELLS, amt)
		"vitality":
			vitality_upgrade_level += 1
			sync_vitals_with_progression()
			vitals.heal(20.0)
		"damage":
			damage_upgrade_level += 1
	state_changed.emit()
	return true


func pay_passage_toll(set_num: int, level_num: int, cost: int) -> bool:
	var toll_key := "%d_%d" % [set_num, level_num]
	if toll_key in paid_tolls:
		return true
	if cost <= 0:
		paid_tolls.append(toll_key)
		return true
	if not spend_coins(cost):
		return false
	paid_tolls.append(toll_key)
	state_changed.emit()
	return true


func has_paid_toll(set_num: int, level_num: int) -> bool:
	return ("%d_%d" % [set_num, level_num]) in paid_tolls


func advance_level() -> void:
	progression.advance()
	state_changed.emit()


func set_level_position(set_num: int, level_num: int) -> void:
	progression.current_set = clampi(set_num, 1, NUM_SETS)
	progression.current_level = clampi(level_num, 1, LEVELS_PER_SET)
	state_changed.emit()


func add_clue(text: String) -> void:
	if journal.add_clue(text):
		clue_unlocked.emit(text.strip_edges())
		state_changed.emit()


func has_clue(text: String) -> bool:
	return journal.has_clue(text)


func campaign_complete() -> bool:
	return progression.is_finished()


## Snapshot of everything the save system needs to restore this state.
func to_dict() -> Dictionary:
	var equip_map: Dictionary = {}
	for s in Equipment.Slot.values():
		var item := equipment.item_in(s)
		if item != "":
			equip_map[str(s)] = item
	var ammo_map: Dictionary = {}
	for t in Ammo.Type.values():
		ammo_map[str(t)] = ammo.get_count(t)
	return {
		"reclaimed_parts": reclaimed_parts.duplicate(),
		"clues": journal.clues.duplicate(),
		"coins": coins,
		"coin_denominations": {
			"copper": denomination_count(Coin.COPPER),
			"silver": denomination_count(Coin.SILVER),
			"gold": denomination_count(Coin.GOLD),
		},
		"equipment": equip_map,
		"has_magic_spear": has_magic_spear,
		"past_life_relics": relics.to_array(),
		"ammo": ammo_map,
		"health": vitals.health,
		"armor": vitals.armor,
		"damage_upgrade_level": damage_upgrade_level,
		"vitality_upgrade_level": vitality_upgrade_level,
		"bosses_defeated_count": bosses_defeated_count,
		"paid_tolls": paid_tolls.duplicate(),
		"set": progression.current_set,
		"level": progression.current_level,
		"finished": progression.is_finished(),
	}


## Restore a snapshot produced by to_dict(); malformed entries are ignored.
func from_dict(data: Dictionary) -> void:
	reset()
	var parts: Variant = data.get("reclaimed_parts", [])
	if parts is Array:
		for part in parts:
			if part is int or part is float:
				var p_int := int(part)
				if p_int >= 0 and p_int < BODY_PART_ORDER.size() and p_int not in reclaimed_parts:
					reclaimed_parts.append(p_int)
	var clue_list: Variant = data.get("clues", [])
	if clue_list is Array:
		for clue in clue_list:
			journal.add_clue(str(clue))
	var stash: Variant = data.get("coins", 0)
	if stash is int or stash is float:
		coins = maxi(0, int(stash))
	var denoms: Variant = data.get("coin_denominations", {})
	if denoms is Dictionary:
		coin_denominations[Coin.COPPER] = maxi(0, int(denoms.get("copper", 0)))
		coin_denominations[Coin.SILVER] = maxi(0, int(denoms.get("silver", 0)))
		coin_denominations[Coin.GOLD] = maxi(0, int(denoms.get("gold", 0)))
	var eq_data: Variant = data.get("equipment", {})
	if eq_data is Dictionary:
		for k in eq_data.keys():
			if str(k).is_valid_int():
				var slot_id := int(str(k))
				if slot_id in Equipment.Slot.values():
					var item_str := str(eq_data[k]).strip_edges()
					if item_str != "":
						equipment.equip(slot_id as Equipment.Slot, item_str)
	has_magic_spear = bool(data.get("has_magic_spear", false))
	var relic_data: Variant = data.get("past_life_relics", [])
	if relic_data is Array:
		relics.from_array(relic_data)
	var ammo_data: Variant = data.get("ammo", {})
	if ammo_data is Dictionary and not ammo_data.is_empty():
		ammo = Ammo.new()
		for k in ammo_data.keys():
			if str(k).is_valid_int():
				var t_id := int(str(k))
				if t_id in Ammo.Type.values():
					ammo.add(t_id as Ammo.Type, maxi(0, int(ammo_data[k])))
	damage_upgrade_level = maxi(0, int(data.get("damage_upgrade_level", 0)))
	vitality_upgrade_level = maxi(0, int(data.get("vitality_upgrade_level", 0)))
	bosses_defeated_count = maxi(0, int(data.get("bosses_defeated_count", 0)))
	var tolls_data: Variant = data.get("paid_tolls", [])
	if tolls_data is Array:
		for tk in tolls_data:
			var s_tk := str(tk)
			if s_tk != "" and s_tk not in paid_tolls:
				paid_tolls.append(s_tk)
	sync_vitals_with_progression()
	var hp_val: Variant = data.get("health", vitals.max_health)
	if hp_val is int or hp_val is float:
		vitals.health = clampf(float(hp_val), 0.0, vitals.max_health)
	var ar_val: Variant = data.get("armor", 0.0)
	if ar_val is int or ar_val is float:
		vitals.armor = clampf(float(ar_val), 0.0, vitals.max_armor)
	var loaded_set: Variant = data.get("set", 1)
	var loaded_level: Variant = data.get("level", 1)
	progression.current_set = clampi(int(loaded_set), 1, NUM_SETS)
	progression.current_level = clampi(int(loaded_level), 1, LEVELS_PER_SET)
	progression.finished = bool(data.get("finished", false))
	state_changed.emit()


func save_to_slot(slot: int = 0, base_dir: String = SaveData.DEFAULT_SAVE_DIR) -> bool:
	active_slot = clampi(slot, 0, SaveData.MAX_SLOTS)
	return SaveData.save_slot(active_slot, to_dict(), base_dir)


func load_from_slot(slot: int = 0, base_dir: String = SaveData.DEFAULT_SAVE_DIR) -> bool:
	var loaded := SaveData.load_slot(slot, base_dir)
	if loaded.is_empty():
		return false
	active_slot = clampi(slot, 0, SaveData.MAX_SLOTS)
	from_dict(loaded)
	return true
