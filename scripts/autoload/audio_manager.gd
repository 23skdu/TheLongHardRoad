extends Node

## Central audio routing for eerie music and compelling SFX.
##
## Music and SFX ride their own buses (see `default_bus_layout.tres`) so
## settings can mix them independently.

const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"

var music_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer


func _ready() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.name = "MusicPlayer"
	add_child(music_player)

	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "SfxPlayer"
	add_child(sfx_player)

	_assign_buses()


func _assign_buses() -> void:
	if AudioServer.get_bus_index(MUSIC_BUS) != -1:
		music_player.bus = MUSIC_BUS
	if AudioServer.get_bus_index(SFX_BUS) != -1:
		sfx_player.bus = SFX_BUS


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


func _set_bus_volume(bus: String, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index == -1:
		return
	AudioServer.set_bus_volume_db(index, volume_to_db(linear))
