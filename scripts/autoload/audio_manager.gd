extends Node

## Central audio routing for eerie hellscape music, environmental ambience,
## and visceral combat SFX.
##
## Music and SFX ride their own buses (see `default_bus_layout.tres`) so
## settings can mix them independently, while intensity scaling shifts pitch
## and track selection during combat and boss encounters.

const SoundBank := preload("res://scripts/audio/sound_bank.gd")

const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"

enum Intensity {
	CALM,
	COMBAT,
	BOSS,
}

var music_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var ambient_player: AudioStreamPlayer
var sound_bank: RefCounted
var current_intensity: Intensity = Intensity.CALM
var current_music_set: int = 1


func _ready() -> void:
	sound_bank = SoundBank.new()

	music_player = AudioStreamPlayer.new()
	music_player.name = "MusicPlayer"
	add_child(music_player)

	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "SfxPlayer"
	add_child(sfx_player)

	ambient_player = AudioStreamPlayer.new()
	ambient_player.name = "AmbientPlayer"
	add_child(ambient_player)

	_assign_buses()


func _exit_tree() -> void:
	stop_all()


func stop_all() -> void:
	if music_player != null:
		music_player.stop()
		music_player.stream = null
	if sfx_player != null:
		sfx_player.stop()
		sfx_player.stream = null
	if ambient_player != null:
		ambient_player.stop()
		ambient_player.stream = null
	if sound_bank != null:
		sound_bank.clear_cache()


func _assign_buses() -> void:
	if AudioServer.get_bus_index(MUSIC_BUS) != -1:
		music_player.bus = MUSIC_BUS
	if AudioServer.get_bus_index(SFX_BUS) != -1:
		sfx_player.bus = SFX_BUS
		if ambient_player != null:
			ambient_player.bus = SFX_BUS


func play_music(stream: AudioStream) -> void:
	if stream == null:
		return
	music_player.stream = stream
	music_player.play()


func stop_music() -> void:
	music_player.stop()


func play_sfx(stream: AudioStream) -> void:
	if stream == null:
		return
	sfx_player.stream = stream
	sfx_player.play()


func play_named_sfx(sfx_name: String) -> bool:
	if sound_bank == null:
		sound_bank = SoundBank.new()
	var stream: AudioStream = sound_bank.get_sfx_stream(sfx_name)
	if stream == null:
		return false
	play_sfx(stream)
	return true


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
	ambient_player.stream = stream
	ambient_player.play()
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


## Linear gain (0.0..4.0, i.e. silence to +12 dB) to a clamped decibel value
## for the audio bus; the engine accepts -80 dB to 24 dB.
static func volume_to_db(linear: float) -> float:
	return clampf(linear_to_db(clampf(linear, 0.0, 4.0)), -80.0, 24.0)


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
