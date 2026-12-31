extends RefCounted

## Deterministic procedural AudioStreamWAV synthesizer for eerie hellscape music
## and visceral combat/environmental SFX. Uses a 1024-entry sine lookup table
## and phase accumulators for fast PCM synthesis with load-time prewarming.

const SAMPLE_RATE: int = 11025
const LUT_SIZE: int = 1024
const LUT_MASK: int = 1023

const SFX_NAMES: Array[String] = [
	"punch",
	"kick",
	"limb_heavy",
	"sword_slash",
	"shield_block",
	"shield_parry",
	"pistol",
	"shotgun",
	"chaingun",
	"rocket",
	"plasma",
	"magic_spear",
	"coin_pickup",
	"heal_pickup",
	"part_reclaim",
	"clue_found",
	"enemy_hit",
	"enemy_death",
	"player_hurt",
	"boss_roar",
	"footstep",
	"flame_ambience",
	"whisper",
	"cat_meow",
	"ui_click",
	"victory",
]

const THEME_ORDER: Array[String] = [
	"embers_of_the_nameless",
	"obsidian_march",
	"forge_of_blood_iron",
	"catacomb_requiem",
	"wardens_wrath",
	"seventh_cohort_hymn",
	"the_long_hard_road",
	"dawn_beyond_the_pit",
]

const THEME_SPECS: Dictionary = {
	"embers_of_the_nameless": {
		"title": "Embers of the Nameless",
		"root": 43.65,
		"steps": [87.31, 92.50, 123.47, 116.54, 92.50, 87.31, 61.74, 82.41],
		"grit": 0.18,
		"chime": 0.34,
		"dread": 0.38,
		"duration": 4.2,
	},
	"obsidian_march": {
		"title": "Obsidian March",
		"root": 65.41,
		"steps": [65.41, 69.30, 92.50, 69.30, 98.00, 92.50, 69.30, 61.74],
		"grit": 0.42,
		"chime": 0.22,
		"dread": 0.34,
		"duration": 3.4,
	},
	"forge_of_blood_iron": {
		"title": "Forge of Blood-Iron",
		"root": 51.91,
		"steps": [103.83, 110.00, 146.83, 138.59, 110.00, 103.83, 73.42, 98.00],
		"grit": 0.32,
		"chime": 0.36,
		"dread": 0.36,
		"duration": 3.8,
	},
	"catacomb_requiem": {
		"title": "Catacomb Requiem",
		"root": 58.27,
		"steps": [116.54, 123.47, 164.81, 155.56, 123.47, 110.00, 164.81, 116.54],
		"grit": 0.14,
		"chime": 0.42,
		"dread": 0.44,
		"duration": 4.6,
	},
	"wardens_wrath": {
		"title": "Warden's Wrath",
		"root": 73.42,
		"steps": [73.42, 77.78, 103.83, 77.78, 110.00, 103.83, 77.78, 69.30],
		"grit": 0.48,
		"chime": 0.24,
		"dread": 0.36,
		"duration": 3.0,
	},
	"seventh_cohort_hymn": {
		"title": "Hymn of the Seventh Cohort",
		"root": 46.25,
		"steps": [92.50, 98.00, 130.81, 123.47, 138.59, 130.81, 98.00, 92.50],
		"grit": 0.22,
		"chime": 0.38,
		"dread": 0.40,
		"duration": 4.2,
	},
	"the_long_hard_road": {
		"title": "The Long Hard Road",
		"root": 55.00,
		"steps": [110.00, 116.54, 155.56, 146.83, 164.81, 155.56, 116.54, 103.83],
		"grit": 0.30,
		"chime": 0.38,
		"dread": 0.42,
		"duration": 3.8,
	},
	"dawn_beyond_the_pit": {
		"title": "Dawn Beyond the Pit",
		"root": 61.74,
		"steps": [123.47, 130.81, 174.61, 185.00, 174.61, 146.83, 130.81, 123.47],
		"grit": 0.12,
		"chime": 0.44,
		"dread": 0.32,
		"duration": 4.2,
	},
}

var _cache: Dictionary = {}
var _sine_lut: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	_ensure_lut()


func _ensure_lut() -> void:
	if _sine_lut.size() == LUT_SIZE:
		return
	_sine_lut.resize(LUT_SIZE)
	var step := TAU / float(LUT_SIZE)
	for i in range(LUT_SIZE):
		_sine_lut[i] = sin(float(i) * step)


func _lut_sin(turns: float) -> float:
	var idx := int(turns * float(LUT_SIZE)) & LUT_MASK
	return _sine_lut[idx]


func clear_cache() -> void:
	_cache.clear()


func prewarm(set_number: int) -> int:
	_ensure_lut()
	var warmed := 0
	if get_music_stream(set_number, false) != null:
		warmed += 1
	if get_music_stream(set_number, true) != null:
		warmed += 1
	for sfx in ["punch", "kick", "enemy_hit", "enemy_death", "coin_pickup", "flame_ambience", "whisper", "cat_meow"]:
		if get_sfx_stream(sfx) != null:
			warmed += 1
	return warmed


static func available_theme_ids() -> Array[String]:
	return THEME_ORDER.duplicate()


static func get_theme_title(theme_id: String) -> String:
	var key := theme_id.strip_edges().to_lower()
	if not THEME_SPECS.has(key):
		return str(THEME_SPECS[THEME_ORDER[0]]["title"])
	return str((THEME_SPECS[key] as Dictionary)["title"])


func get_theme_stream(theme_id: String) -> AudioStreamWAV:
	var key := theme_id.strip_edges().to_lower()
	if not THEME_SPECS.has(key):
		key = THEME_ORDER[0]
	var cache_key := "theme_" + key
	if _cache.has(cache_key):
		return _cache[cache_key]
	var stream := _synth_theme(THEME_SPECS[key] as Dictionary)
	_cache[cache_key] = stream
	return stream


func get_music_stream(set_number: int, is_boss: bool = false) -> AudioStreamWAV:
	var clamped_set := clampi(set_number, 1, 3)
	var key := "music_%d_%s" % [clamped_set, "boss" if is_boss else "ambient"]
	if _cache.has(key):
		return _cache[key]
	var base_freq := 46.25  # F#1 eerie drone
	if clamped_set == 2:
		base_freq = 55.0  # A1 warlike drone
	elif clamped_set == 3:
		base_freq = 61.74  # B1 ascending tension
	var stream := _synth_drone(base_freq, 2.0, is_boss)
	_cache[key] = stream
	return stream


func get_sfx_stream(sfx_name: String) -> AudioStreamWAV:
	var normalized := sfx_name.strip_edges().to_lower()
	if normalized == "":
		return null
	if _cache.has(normalized):
		return _cache[normalized]
	var stream := _build_sfx(normalized)
	if stream != null:
		_cache[normalized] = stream
	return stream


func available_sfx() -> Array[String]:
	return SFX_NAMES.duplicate()


func _build_sfx(sfx_name: String) -> AudioStreamWAV:
	match sfx_name:
		"punch":
			return _synth_impact(140.0, 55.0, 0.14, 0.45)
		"kick":
			return _synth_impact(110.0, 42.0, 0.18, 0.55)
		"limb_heavy":
			return _synth_impact(170.0, 38.0, 0.22, 0.70)
		"sword_slash":
			return _synth_sweep(980.0, 220.0, 0.16, 0.35, true)
		"shield_block":
			return _synth_impact(420.0, 190.0, 0.15, 0.25)
		"shield_parry":
			return _synth_chord([660.0, 990.0, 1320.0], 0.28)
		"pistol":
			return _synth_impact(520.0, 95.0, 0.12, 0.65)
		"shotgun":
			return _synth_impact(310.0, 48.0, 0.26, 0.85)
		"chaingun":
			return _synth_impact(600.0, 130.0, 0.08, 0.60)
		"rocket":
			return _synth_sweep(260.0, 65.0, 0.32, 0.75, true)
		"plasma":
			return _synth_sweep(1200.0, 340.0, 0.18, 0.15, false)
		"magic_spear":
			return _synth_chord([440.0, 659.25, 880.0, 1318.5], 0.42)
		"coin_pickup":
			return _synth_chord([1046.5, 1567.98], 0.16)
		"heal_pickup":
			return _synth_chord([523.25, 659.25, 783.99, 1046.5], 0.30)
		"part_reclaim":
			return _synth_chord([220.0, 329.63, 440.0, 659.25], 0.48)
		"clue_found":
			return _synth_chord([392.0, 493.88, 587.33], 0.32)
		"enemy_hit":
			return _synth_impact(210.0, 80.0, 0.10, 0.50)
		"enemy_death":
			return _synth_sweep(340.0, 52.0, 0.34, 0.55, true)
		"player_hurt":
			return _synth_impact(180.0, 60.0, 0.20, 0.60)
		"boss_roar":
			return _synth_sweep(145.0, 36.0, 0.55, 0.65, true)
		"footstep":
			return _synth_impact(95.0, 45.0, 0.08, 0.35)
		"flame_ambience":
			return _synth_ambience(1.2, 72.0, 0.65)
		"whisper":
			return _synth_ambience(0.9, 310.0, 0.80)
		"cat_meow":
			return _synth_cat_meow(0.42)
		"ui_click":
			return _synth_sweep(780.0, 520.0, 0.06, 0.05, false)
		"victory":
			return _synth_chord([261.63, 329.63, 392.0, 523.25], 0.60)
		_:
			return null


func _make_wav(samples: PackedByteArray, loop: bool = false) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = samples
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size() >> 1
	return wav


func _pack_sample(buf: PackedByteArray, idx: int, val: float) -> void:
	var clamped := clampi(int(round(clampf(val, -1.0, 1.0) * 32767.0)), -32768, 32767)
	buf[idx * 2] = clamped & 0xFF
	buf[idx * 2 + 1] = (clamped >> 8) & 0xFF


func _synth_theme(spec: Dictionary) -> AudioStreamWAV:
	_ensure_lut()
	var duration := clampf(float(spec.get("duration", 4.0)), 0.5, 6.0)
	var count := maxi(1, int(duration * SAMPLE_RATE))
	var buf := PackedByteArray()
	buf.resize(count * 2)
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	var root := maxf(30.0, float(spec.get("root", 55.0)))
	var steps: Array = spec.get("steps", [110.0, 116.54, 155.56, 146.83])
	var n_steps := maxi(1, steps.size())
	var grit := clampf(float(spec.get("grit", 0.22)), 0.0, 0.6)
	var chime := clampf(float(spec.get("chime", 0.32)), 0.0, 0.6)
	var dread := clampf(float(spec.get("dread", 0.36)), 0.0, 0.6)
	var samples_per_step := maxf(1.0, float(count) / float(n_steps))

	# Creepy dissonant organ/catacomb palette: sub-root, beating tritone (1.414),
	# minor-second scrape (1.0595), ghostly wailing lead vibrato, and inharmonic
	# 2.756x bronze tolling bell partials over whispered abyssal wind.
	var p_root := 0.0
	var p_tritone := 0.0
	var p_detune := 0.0
	var p_lead := 0.0
	var p_lead_ghost := 0.0
	var p_bell := 0.0
	var p_lfo := 0.0
	var p_wail := 0.0
	var d_root := root * inv_sr
	var d_tritone := (root * 1.4142) * inv_sr
	var d_detune := (root * 1.0595) * inv_sr
	var d_lfo := (1.0 / duration) * inv_sr
	var d_wail := 0.42 * inv_sr
	var seed_val := 6661
	var breath := 0.0

	for i in range(count):
		var step_f := float(i) / samples_per_step
		var step_idx := mini(n_steps - 1, int(step_f))
		var step_pos := step_f - float(step_idx)
		var note_freq := float(steps[step_idx])
		# Slow eerie pitch drift & haunting attack swell.
		var wail_mod := 1.0 + _lut_sin(p_wail) * 0.022
		var note_env := minf(1.0, step_pos * 5.0) * (1.0 - step_pos * 0.45)

		p_lead += (note_freq * wail_mod) * inv_sr
		p_lead_ghost += (note_freq * 1.013 * wail_mod) * inv_sr
		p_bell += (note_freq * 2.756) * inv_sr

		# Filtered eerie breathy noise swell underneath.
		seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
		var raw_n := (float(seed_val % 2000) * 0.001) - 1.0
		breath = breath * 0.88 + raw_n * 0.12

		var drone := _lut_sin(p_root) * 0.32 + _lut_sin(p_tritone) * 0.22 + _lut_sin(p_detune) * (0.14 * dread)
		var lead := (_lut_sin(p_lead) * 0.24 + _lut_sin(p_lead_ghost) * 0.16) * note_env
		var grind := clampf(_lut_sin(p_lead) * 2.1, -1.0, 1.0) * grit * 0.26 * note_env
		var toll := _lut_sin(p_bell) * chime * 0.36 * (1.0 - step_pos) * (1.0 - step_pos)
		var ghost_wind := breath * (0.18 + 0.16 * dread) * (0.55 + 0.45 * _lut_sin(p_lfo * 2.0))
		var swell := 0.72 + 0.28 * _lut_sin(p_lfo)
		_pack_sample(buf, i, (drone + lead + grind + toll + ghost_wind) * swell * 0.68)
		p_root += d_root
		p_tritone += d_tritone
		p_detune += d_detune
		p_lfo += d_lfo
		p_wail += d_wail
	return _make_wav(buf, true)


func _synth_drone(base_freq: float, duration: float, is_boss: bool) -> AudioStreamWAV:
	_ensure_lut()
	var count := maxi(1, int(duration * SAMPLE_RATE))
	var buf := PackedByteArray()
	buf.resize(count * 2)
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	var d_base := base_freq * inv_sr
	var d_tritone := (base_freq * 1.4142) * inv_sr
	var d_minor2 := (base_freq * 1.0595) * inv_sr
	var d_sub := (base_freq * 0.5) * inv_sr
	var d_wail := (0.65 if is_boss else 0.32) * inv_sr
	var d_lfo := (4.4 if is_boss else 0.45) * inv_sr
	var p_base := 0.0
	var p_tritone := 0.0
	var p_minor2 := 0.0
	var p_sub := 0.0
	var p_spectral := 0.0
	var p_wail := 0.0
	var p_lfo := 0.0
	var seed_val := 7717
	var hiss := 0.0
	for i in range(count):
		var lfo := 0.62 + 0.38 * _lut_sin(p_lfo)
		# Slow ghostly spectral wail sweeping ominously across dissonant overtones.
		var wail_hz := (base_freq * 4.5) + _lut_sin(p_wail) * (base_freq * 0.85)
		p_spectral += wail_hz * inv_sr
		seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
		var raw_n := (float(seed_val % 2000) * 0.001) - 1.0
		hiss = hiss * 0.86 + raw_n * 0.14
		var s := (
			_lut_sin(p_base) * 0.34
			+ _lut_sin(p_tritone) * 0.24
			+ _lut_sin(p_minor2) * 0.14
			+ _lut_sin(p_sub) * 0.28
			+ _lut_sin(p_spectral) * 0.15
			+ hiss * 0.16
		)
		if is_boss:
			s += clampf(_lut_sin(p_tritone * 2.0) * 2.2, -1.0, 1.0) * 0.22
		_pack_sample(buf, i, s * lfo * 0.60)
		p_base += d_base
		p_tritone += d_tritone
		p_minor2 += d_minor2
		p_sub += d_sub
		p_wail += d_wail
		p_lfo += d_lfo
	return _make_wav(buf, true)


func _synth_impact(start_freq: float, end_freq: float, duration: float, noise_mix: float) -> AudioStreamWAV:
	_ensure_lut()
	var count := maxi(1, int(duration * SAMPLE_RATE))
	var buf := PackedByteArray()
	buf.resize(count * 2)
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	var inv_count := 1.0 / float(count)
	var turns := 0.0
	var seed_val := 1337
	for i in range(count):
		var frac := float(i) * inv_count
		var rem := 1.0 - frac
		var env := rem * rem
		turns += lerpf(start_freq, end_freq, frac) * inv_sr
		seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
		var noise := (float(seed_val % 2000) * 0.001) - 1.0
		var val := (_lut_sin(turns) * (1.0 - noise_mix) + noise * noise_mix) * env * 0.85
		_pack_sample(buf, i, val)
	return _make_wav(buf, false)


func _synth_sweep(start_freq: float, end_freq: float, duration: float, noise_mix: float, gritty: bool) -> AudioStreamWAV:
	_ensure_lut()
	var count := maxi(1, int(duration * SAMPLE_RATE))
	var buf := PackedByteArray()
	buf.resize(count * 2)
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	var inv_count := 1.0 / float(count)
	var turns := 0.0
	var seed_val := 4242
	for i in range(count):
		var frac := float(i) * inv_count
		var env := _lut_sin(frac * 0.5) * (1.0 - frac * 0.4)
		turns += lerpf(start_freq, end_freq, frac) * inv_sr
		seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
		var noise := (float(seed_val % 2000) * 0.001) - 1.0
		var wave := _lut_sin(turns)
		if gritty:
			wave = clampf(wave * 1.8, -1.0, 1.0)
		_pack_sample(buf, i, (wave * (1.0 - noise_mix) + noise * noise_mix) * env * 0.75)
	return _make_wav(buf, false)


func _synth_chord(freqs: Array, duration: float) -> AudioStreamWAV:
	_ensure_lut()
	var count := maxi(1, int(duration * SAMPLE_RATE))
	var buf := PackedByteArray()
	buf.resize(count * 2)
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	var inv_count := 1.0 / float(count)
	var inv_n := 1.0 / maxf(1.0, float(freqs.size()))
	var n_freqs := freqs.size()
	var phases := PackedFloat32Array()
	var deltas := PackedFloat32Array()
	phases.resize(n_freqs)
	deltas.resize(n_freqs)
	for j in range(n_freqs):
		phases[j] = 0.0
		deltas[j] = float(freqs[j]) * inv_sr
	for i in range(count):
		var frac := float(i) * inv_count
		var rem := 1.0 - frac
		var env := minf(1.0, frac * 12.0) * rem * sqrt(rem)
		var sum := 0.0
		for j in range(n_freqs):
			sum += _lut_sin(phases[j])
			phases[j] += deltas[j]
		_pack_sample(buf, i, sum * inv_n * env * 0.8)
	return _make_wav(buf, false)


func _synth_ambience(duration: float, rumble_freq: float, noise_mix: float) -> AudioStreamWAV:
	_ensure_lut()
	var count := maxi(1, int(duration * SAMPLE_RATE))
	var buf := PackedByteArray()
	buf.resize(count * 2)
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	var d_rumble := rumble_freq * inv_sr
	var d_mod := 1.5 * inv_sr
	var p_rumble := 0.0
	var p_mod := 0.0
	var seed_val := 9001
	var prev := 0.0
	for i in range(count):
		seed_val = (seed_val * 1103515245 + 12345) & 0x7FFFFFFF
		var raw_noise := (float(seed_val % 2000) * 0.001) - 1.0
		prev = prev * 0.78 + raw_noise * 0.22
		var rumble := _lut_sin(p_rumble) * 0.5
		var mod := 0.6 + 0.4 * _lut_sin(p_mod)
		_pack_sample(buf, i, (rumble * (1.0 - noise_mix) + prev * noise_mix) * mod * 0.5)
		p_rumble += d_rumble
		p_mod += d_mod
	return _make_wav(buf, true)


func _synth_cat_meow(duration: float = 0.42) -> AudioStreamWAV:
	_ensure_lut()
	var dur := clampf(duration, 0.12, 1.0)
	var count := maxi(1, int(dur * SAMPLE_RATE))
	var buf := PackedByteArray()
	buf.resize(count * 2)
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	var inv_count := 1.0 / float(count)
	var p_f0 := 0.0
	var p_f1 := 0.0
	var p_f2 := 0.0
	var p_trill := 0.0
	for i in range(count):
		var frac := float(i) * inv_count
		# Playful feline pitch contour: quick upward chirp ("mrr-EE") then gentle glide down ("-oww").
		var pitch := 500.0
		if frac < 0.28:
			pitch = lerpf(460.0, 760.0, frac / 0.28)
		elif frac < 0.56:
			pitch = lerpf(760.0, 690.0, (frac - 0.28) / 0.28)
		else:
			pitch = lerpf(690.0, 410.0, (frac - 0.56) / 0.44)
		# Subtle playful feline trill/vibrato on the rising edge.
		var trill := _lut_sin(p_trill) * (22.0 * (1.0 - frac * 0.65))
		var freq := pitch + trill
		p_f0 += freq * inv_sr
		p_f1 += (freq * 2.0) * inv_sr
		p_f2 += (freq * 3.0) * inv_sr
		p_trill += 26.0 * inv_sr
		# Smooth attack + sustained vowel body + soft trailing release.
		var env := minf(1.0, frac * 11.0) * pow(maxf(0.0, 1.0 - frac), 0.72)
		var vowel := _lut_sin(p_f0) * 0.52 + _lut_sin(p_f1) * 0.30 + _lut_sin(p_f2) * 0.14
		_pack_sample(buf, i, vowel * env * 0.80)
	return _make_wav(buf, false)
