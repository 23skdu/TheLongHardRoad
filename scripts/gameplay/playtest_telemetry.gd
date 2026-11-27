extends RefCounted

## Privacy-safe local playtest telemetry collector for difficulty & balance tuning.
## Writes JSON summaries only under validated `user://` directories (zero network I/O).

const DEFAULT_DIR: String = "user://telemetry"
const MAX_STORED_RUNS: int = 128
const MAX_STRING_LEN: int = 96

var session_id: String = ""
var level_runs: Array[Dictionary] = []
var current_run: Dictionary = {}
var totals: Dictionary = {}


func _init() -> void:
	reset()


static func is_safe_telemetry_dir(dir_path: String) -> bool:
	var clean := dir_path.strip_edges()
	if not clean.begins_with("user://"):
		return false
	if clean.contains("..") or clean.contains("\\") or clean.contains("\n") or clean.contains("\r"):
		return false
	return clean.length() > "user://".length()


func reset() -> void:
	var dt := Time.get_datetime_dict_from_system()
	session_id = "session_%04d%02d%02d_%02d%02d%02d_%03d" % [
		int(dt.get("year", 2026)),
		int(dt.get("month", 1)),
		int(dt.get("day", 1)),
		int(dt.get("hour", 0)),
		int(dt.get("minute", 0)),
		int(dt.get("second", 0)),
		Time.get_ticks_msec() % 1000,
	]
	level_runs.clear()
	current_run = {}
	totals = {
		"kills": 0,
		"bosses_defeated": 0,
		"deaths": 0,
		"damage_taken": 0.0,
		"coins_earned": 0,
		"upgrades_bought": 0,
		"clues_found": 0,
		"screenshots_taken": 0,
		"relics_collected": 0,
		"levels_cleared": 0,
	}


func begin_level(set_num: int, level_num: int) -> void:
	var s := clampi(set_num, 1, 3)
	var l := clampi(level_num, 1, 6)
	current_run = {
		"set": s,
		"level": l,
		"global_level": (s - 1) * 6 + l,
		"elapsed_sec": 0.0,
		"kills": 0,
		"deaths": 0,
		"damage_taken": 0.0,
		"coins_earned": 0,
		"clues_found": 0,
		"upgrades": [],
		"boss_defeated": false,
		"boss_name": "",
		"reward_label": "",
		"relic_collected": false,
		"completed": false,
	}


func record_damage(amount: float) -> void:
	if is_nan(amount) or is_inf(amount) or amount <= 0.0:
		return
	var clamped := minf(amount, 100000.0)
	totals["damage_taken"] = float(totals["damage_taken"]) + clamped
	if not current_run.is_empty():
		current_run["damage_taken"] = float(current_run["damage_taken"]) + clamped


func record_kill(coins: int) -> void:
	var safe_coins := clampi(coins, 0, 100000)
	totals["kills"] = int(totals["kills"]) + 1
	totals["coins_earned"] = int(totals["coins_earned"]) + safe_coins
	if not current_run.is_empty():
		current_run["kills"] = int(current_run["kills"]) + 1
		current_run["coins_earned"] = int(current_run["coins_earned"]) + safe_coins


func record_boss_defeat(boss_name: String, reward_label: String, is_relic: bool = false) -> void:
	var safe_boss := boss_name.strip_edges().left(MAX_STRING_LEN)
	var safe_reward := reward_label.strip_edges().left(MAX_STRING_LEN)
	totals["bosses_defeated"] = int(totals["bosses_defeated"]) + 1
	if is_relic:
		totals["relics_collected"] = int(totals["relics_collected"]) + 1
	if not current_run.is_empty():
		current_run["boss_defeated"] = true
		current_run["boss_name"] = safe_boss
		current_run["reward_label"] = safe_reward
		if is_relic:
			current_run["relic_collected"] = true


func record_death() -> void:
	totals["deaths"] = int(totals["deaths"]) + 1
	if not current_run.is_empty():
		current_run["deaths"] = int(current_run["deaths"]) + 1


func record_upgrade(upgrade_id: String) -> void:
	var clean_id := upgrade_id.strip_edges().left(MAX_STRING_LEN)
	if clean_id == "":
		return
	totals["upgrades_bought"] = int(totals["upgrades_bought"]) + 1
	if not current_run.is_empty():
		var upg: Array = current_run["upgrades"]
		if upg.size() < 64:
			upg.append(clean_id)


func record_clue() -> void:
	totals["clues_found"] = int(totals["clues_found"]) + 1
	if not current_run.is_empty():
		current_run["clues_found"] = int(current_run["clues_found"]) + 1


func record_screenshot() -> void:
	totals["screenshots_taken"] = int(totals["screenshots_taken"]) + 1


func complete_level(elapsed_sec: float) -> Dictionary:
	var safe_elapsed := 0.0
	if not is_nan(elapsed_sec) and not is_inf(elapsed_sec):
		safe_elapsed = clampf(elapsed_sec, 0.0, 86400.0)
	if current_run.is_empty():
		begin_level(1, 1)
	current_run["elapsed_sec"] = snappedf(safe_elapsed, 0.01)
	current_run["completed"] = true
	var summary := current_run.duplicate(true)
	if level_runs.size() >= MAX_STORED_RUNS:
		level_runs.pop_front()
	level_runs.append(summary)
	totals["levels_cleared"] = int(totals["levels_cleared"]) + 1
	return summary


func to_dict() -> Dictionary:
	return {
		"schema": "tlhr-playtest-telemetry/1.0",
		"session_id": session_id,
		"totals": totals.duplicate(true),
		"current_run": current_run.duplicate(true),
		"level_runs": level_runs.duplicate(true),
	}


func save_report(dir_path: String = DEFAULT_DIR) -> Dictionary:
	var fail := {"ok": false, "path": "", "bytes": 0}
	if not is_safe_telemetry_dir(dir_path):
		return fail
	var abs_dir := ProjectSettings.globalize_path(dir_path)
	var mk_err := DirAccess.make_dir_recursive_absolute(abs_dir)
	if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
		return fail
	var res_path := dir_path.rstrip("/") + "/" + session_id + ".json"
	var abs_file := ProjectSettings.globalize_path(res_path)
	var json_str := JSON.stringify(to_dict(), "\t")
	var fh := FileAccess.open(abs_file, FileAccess.WRITE)
	if fh == null:
		return fail
	fh.store_string(json_str)
	fh.close()
	return {"ok": true, "path": res_path, "bytes": json_str.to_utf8_buffer().size()}
