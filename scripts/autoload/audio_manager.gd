extends Node

## Central audio routing for eerie hellscape music, environmental ambience,
## multi-channel pooled SFX, and 3D spatial sound attenuation.
##
## Music and SFX ride their own buses (see `default_bus_layout.tres`) so
## settings can mix them independently, while intensity scaling shifts pitch
## and track selection during combat and boss encounters.

const SoundBank := preload("res://scripts/audio/sound_bank.gd")

const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"
const SFX_POOL_SIZE: int = 6
const SPATIAL_POOL_SIZE: int = 4

enum Intensity {
	CALM,
	COMBAT,
	BOSS,
}

var music_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var ambient_player: AudioStreamPlayer
var sfx_pool: Array[AudioStreamPlayer] = []
var spatial_pool: Array[AudioStreamPlayer3D] = []
var _sfx_cursor: int = 0
var _spatial_cursor: int = 0
var sound_bank: RefCounted
var current_intensity: Intensity = Intensity.CALM
var current_music_set: int = 1
var current_theme_id: String = SoundBank.THEME_ORDER[0]


func _ready() -> void:
	sound_bank = SoundBank.new()

	music_player = AudioStreamPlayer.new()
	music_player.name = "MusicPlayer"
	add_child(music_player)

	sfx_pool.clear()
	for i in range(SFX_POOL_SIZE):
		var vp := AudioStreamPlayer.new()
		vp.name = "SfxPlayer" if i == 0 else "SfxVoice_%d" % i
		add_child(vp)
		sfx_pool.append(vp)
	sfx_player = sfx_pool[0]

	ambient_player = AudioStreamPlayer.new()
	ambient_player.name = "AmbientPlayer"
	add_child(ambient_player)

	spatial_pool.clear()
	for i in range(SPATIAL_POOL_SIZE):
		var sp := AudioStreamPlayer3D.new()
		sp.name = "SpatialVoice_%d" % i
		sp.max_distance = 24.0
		sp.unit_size = 4.0
		add_child(sp)
		spatial_pool.append(sp)

	_assign_buses()


func _exit_tree() -> void:
	stop_all()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		stop_all()


func stop_all() -> void:
	if music_player != null:
		music_player.stop()
		music_player.stream = null
	for vp in sfx_pool:
		if vp != null:
			vp.stop()
			vp.stream = null
	for sp in spatial_pool:
		if sp != null:
			sp.stop()
			sp.stream = null
	if ambient_player != null:
		ambient_player.stop()
		ambient_player.stream = null
	if sound_bank != null:
		sound_bank.clear_cache()


func _assign_buses() -> void:
	if AudioServer.get_bus_index(MUSIC_BUS) != -1:
		music_player.bus = MUSIC_BUS
	if AudioServer.get_bus_index(SFX_BUS) != -1:
		for vp in sfx_pool:
			vp.bus = SFX_BUS
		for sp in spatial_pool:
			sp.bus = SFX_BUS
		if ambient_player != null:
			ambient_player.bus = SFX_BUS


func prewarm_set(set_number: int) -> int:
	if sound_bank == null:
		sound_bank = SoundBank.new()
	return sound_bank.prewarm(set_number)


func _safe_play(player: Node) -> void:
	if player == null:
		return
	# AudioDriverDummy has no mixer thread; calling play() pins an
	# AudioStreamPlaybackWAV inside AudioServer until exit (ObjectDB leak).
	if AudioServer.get_driver_name() == "Dummy":
		return
	player.play()


func play_music(stream: AudioStream) -> void:
	if stream == null:
		return
	music_player.stop()
	music_player.stream = stream
	_safe_play(music_player)


func stop_music() -> void:
	music_player.stop()


func play_sfx(stream: AudioStream) -> void:
	if stream == null:
		return
	var voice := _next_sfx_voice()
	voice.stop()
	voice.stream = stream
	_safe_play(voice)
	sfx_player = voice


func play_named_sfx(sfx_name: String) -> bool:
	if sound_bank == null:
		sound_bank = SoundBank.new()
	var stream: AudioStream = sound_bank.get_sfx_stream(sfx_name)
	if stream == null:
		return false
	play_sfx(stream)
	return true


func play_spatial_sfx(sfx_name: String, world_pos: Vector3) -> bool:
	if sound_bank == null:
		sound_bank = SoundBank.new()
	var stream: AudioStream = sound_bank.get_sfx_stream(sfx_name)
	if stream == null or spatial_pool.is_empty():
		return false
	var voice: AudioStreamPlayer3D = spatial_pool[_spatial_cursor % spatial_pool.size()]
	_spatial_cursor = (_spatial_cursor + 1) % spatial_pool.size()
	voice.stop()
	voice.max_distance = 24.0
	voice.unit_size = 4.0
	voice.volume_db = 0.0
	voice.pitch_scale = 1.0
	voice.global_position = world_pos
	voice.stream = stream
	_safe_play(voice)
	return true


func play_whisper(world_pos: Vector3 = Vector3.ZERO) -> bool:
	return play_spatial_sfx("whisper", world_pos)


static func meow_volume_db_for_distance(distance: float, max_audible_dist: float = 28.0) -> float:
	if is_nan(distance) or is_inf(distance):
		return -36.0
	var max_d := maxf(1.0, max_audible_dist)
	var ratio := clampf(maxf(0.0, distance) / max_d, 0.0, 1.0)
	# Smoothly grows louder as Zagreus approaches: +3 dB right beside player -> -36 dB far away.
	return lerpf(3.0, -36.0, pow(ratio, 0.75))


func play_cat_meow(
	world_pos: Vector3,
	listener_pos: Vector3,
	pitch_scale: float = 1.0,
	max_audible_dist: float = 28.0
) -> Dictionary:
	var dist := world_pos.distance_to(listener_pos)
	var db := meow_volume_db_for_distance(dist, max_audible_dist)
	if dist > maxf(1.0, max_audible_dist):
		return {"played": false, "distance": dist, "volume_db": db}
	if sound_bank == null:
		sound_bank = SoundBank.new()
	var stream: AudioStream = sound_bank.get_sfx_stream("cat_meow")
	if stream == null or spatial_pool.is_empty():
		return {"played": false, "distance": dist, "volume_db": db}
	var voice: AudioStreamPlayer3D = spatial_pool[_spatial_cursor % spatial_pool.size()]
	_spatial_cursor = (_spatial_cursor + 1) % spatial_pool.size()
	voice.stop()
	voice.max_distance = maxf(8.0, max_audible_dist + 4.0)
	voice.unit_size = 5.0
	voice.volume_db = db
	voice.pitch_scale = clampf(pitch_scale, 0.82, 1.28)
	voice.global_position = world_pos
	voice.stream = stream
	_safe_play(voice)
	return {"played": true, "distance": dist, "volume_db": db}


func available_themes() -> Array[String]:
	return SoundBank.available_theme_ids()


func current_theme_title() -> String:
	return SoundBank.get_theme_title(current_theme_id)


func play_theme(theme_id: String) -> bool:
	var key := theme_id.strip_edges().to_lower()
	if key not in SoundBank.THEME_ORDER:
		return false
	if sound_bank == null:
		sound_bank = SoundBank.new()
	current_theme_id = key
	current_intensity = Intensity.CALM
	if music_player != null:
		music_player.pitch_scale = 1.0
	var stream: AudioStream = sound_bank.get_theme_stream(key)
	play_music(stream)
	return true


func cycle_theme(step: int = 1) -> String:
	var order := SoundBank.available_theme_ids()
	var idx := order.find(current_theme_id)
	if idx < 0:
		idx = 0
	var next_idx := posmod(idx + step, order.size())
	var next_id := order[next_idx]
	play_theme(next_id)
	return next_id


func play_set_music(set_number: int, intensity: Intensity = Intensity.CALM) -> void:
	if sound_bank == null:
		sound_bank = SoundBank.new()
	current_music_set = clampi(set_number, 1, 3)
	current_intensity = intensity
	var is_boss := intensity == Intensity.BOSS
	var stream: AudioStream = sound_bank.get_music_stream(current_music_set, is_boss)
	_apply_intensity_pitch()
	play_music(stream)


func set_intensity(intensity: Intensity) -> void:
	var was_boss := current_intensity == Intensity.BOSS
	var now_boss := intensity == Intensity.BOSS
	current_intensity = intensity
	_apply_intensity_pitch()
	if was_boss != now_boss:
		play_set_music(current_music_set, intensity)


func start_ambient_sfx(sfx_name: String = "flame_ambience") -> bool:
	if sound_bank == null:
		sound_bank = SoundBank.new()
	var stream: AudioStream = sound_bank.get_sfx_stream(sfx_name)
	if stream == null:
		return false
	ambient_player.stop()
	ambient_player.stream = stream
	_safe_play(ambient_player)
	return true


func stop_ambient_sfx() -> void:
	if ambient_player != null:
		ambient_player.stop()


func set_music_volume(linear: float) -> void:
	_set_bus_volume(MUSIC_BUS, linear)


func set_sfx_volume(linear: float) -> void:
	_set_bus_volume(SFX_BUS, linear)


## Applies a settings dictionary (see `SettingsStore`). Only entries that are
## present and numeric are applied; anything else is ignored rather than
## raising, so a partial dictionary leaves the other bus untouched.
func apply_settings(settings: Dictionary) -> void:
	var music: Variant = settings.get("music_volume")
	if music is int or music is float:
		set_music_volume(float(music))
	var sfx: Variant = settings.get("sfx_volume")
	if sfx is int or sfx is float:
		set_sfx_volume(float(sfx))
	var theme: Variant = settings.get("theme_song")
	if theme is String:
		var key := str(theme).strip_edges().to_lower()
		if key in SoundBank.THEME_ORDER:
			current_theme_id = key


## Linear gain (0.0..4.0, i.e. silence to +12 dB) to a clamped decibel value
## for the audio bus; the engine accepts -80 dB to 24 dB.
static func volume_to_db(linear: float) -> float:
	return clampf(linear_to_db(clampf(linear, 0.0, 4.0)), -80.0, 24.0)


func _next_sfx_voice() -> AudioStreamPlayer:
	for i in range(sfx_pool.size()):
		var idx := (_sfx_cursor + i) % sfx_pool.size()
		if not sfx_pool[idx].playing:
			_sfx_cursor = (idx + 1) % sfx_pool.size()
			return sfx_pool[idx]
	var fallback := sfx_pool[_sfx_cursor % sfx_pool.size()]
	_sfx_cursor = (_sfx_cursor + 1) % sfx_pool.size()
	return fallback


func _apply_intensity_pitch() -> void:
	if music_player == null:
		return
	match current_intensity:
		Intensity.CALM:
			music_player.pitch_scale = 1.0
		Intensity.COMBAT:
			music_player.pitch_scale = 1.08
		Intensity.BOSS:
			music_player.pitch_scale = 1.18


func _set_bus_volume(bus: String, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index == -1:
		return
	AudioServer.set_bus_volume_db(index, volume_to_db(linear))
