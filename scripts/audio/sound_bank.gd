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
	"part_reclaim",
	"clue_found",
	"enemy_hit",
	"enemy_death",
	"player_hurt",
	"boss_roar",
	"footstep",
	"flame_ambience",
	"whisper",
	"ui_click",
	"victory",
]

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
	for sfx in ["punch", "kick", "enemy_hit", "enemy_death", "coin_pickup", "flame_ambience", "whisper"]:
		if get_sfx_stream(sfx) != null:
			warmed += 1
	return warmed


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


func _synth_drone(base_freq: float, duration: float, is_boss: bool) -> AudioStreamWAV:
	_ensure_lut()
	var count := maxi(1, int(duration * SAMPLE_RATE))
	var buf := PackedByteArray()
	buf.resize(count * 2)
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	var d_base := base_freq * inv_sr
	var d_fifth := (base_freq * 1.498) * inv_sr
	var d_sub := (base_freq * 0.5) * inv_sr
	var d_lfo := (4.0 if is_boss else 0.5) * inv_sr
	var p_base := 0.0
	var p_fifth := 0.0
	var p_sub := 0.0
	var p_lfo := 0.0
	for i in range(count):
		var lfo := 0.65 + 0.35 * _lut_sin(p_lfo)
		var s := _lut_sin(p_base) * 0.45 + _lut_sin(p_fifth) * 0.25 + _lut_sin(p_sub) * 0.30
		if is_boss:
			s += (1.0 if _lut_sin(p_base * 2.0) >= 0.0 else -1.0) * 0.18
		_pack_sample(buf, i, s * lfo * 0.55)
		p_base += d_base
		p_fifth += d_fifth
		p_sub += d_sub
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
