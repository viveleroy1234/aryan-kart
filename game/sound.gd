extends Node

const RATE := 22050
# Keep one uninterrupted loop until the selected soundtrack changes.
const DEFAULT_MUSIC = "res://music.mp3"
const HYPERBOREA_MUSIC = "res://Svetovid.mp3"
const CITY_MUSIC = "res://newyork.mp3"
const BEACH_MUSIC = "res://beach.mp3"
const CASINO_MUSIC = "res://casino.mp3"
const MONTANA_MUSIC = "res://montana.mp3"
const WARSAW_MUSIC = "res://warsaw_chopin.mp3"
const FIUME_MUSIC = "res://fiume.mp3"
const FUTURISMO = "res://futurismo.wav"
var futurismo := false
const VOICE_COUNT = 7
const MUSIC_BUS = "Music"
const MENU_VOLUME_DB = -12.0
const FIUME_VOLUME_DB = -1.0
const FIUME_DUCK_DB = -8.0
const FX_POOL := 8
const FX_DATA := {
	"move": [440.0, 0.075, 1], "accept": [660.0, 0.12, 2],
	"tick": [880.0, 0.045, 1], "go": [330.0, 0.34, 3],
	"boost": [155.0, 0.24, 4], "hit": [105.0, 0.20, 5],
	"item": [520.0, 0.19, 2], "fire": [240.0, 0.16, 4],
	"lap": [610.0, 0.27, 3], "finish": [490.0, 0.52, 6],
	"skid": [310.0, 0.13, 5]
}

const IMPACTS = [preload("res://impact1.wav"),preload("res://impact2.wav"),
	preload("res://impact3.wav"),preload("res://impact4.wav")]
var _impact := AudioStreamPlayer.new()
var _impact_rng := RandomNumberGenerator.new()
var _last_impact := -1
var _music: AudioStreamPlayer
var _narrator: AudioStreamPlayer
var _voice_clips := {}
var _story_played := {}
var _story_paused := false
var _songs := {}
var _current := ""
var enabled := true:
	set(value):
		enabled = value
		if not enabled:
			_impact.stop()
		_sync_music()
var _fx_players: Array[AudioStreamPlayer] = []
var _fx_cursor := 0
var _engines: Array[AudioStreamPlayer] = []
var _engine_stream: AudioStreamWAV
var _cache := {}

func _sync_music():
	if not _music or not _music.stream:
		return
	if not enabled:
		_music.stream_paused = true
		if _narrator:
			_narrator.stream_paused = true
		return
	_music.stream_paused = false
	if not _music.playing:
		_music.play()
	if _narrator:
		_narrator.stream_paused = _story_paused

func select_music(fiume: bool,hyperborea := false,warsaw := false,montana := false,casino := false,beach := false,city := false):
	if not _music:
		return
	var path = HYPERBOREA_MUSIC if hyperborea else DEFAULT_MUSIC
	if city:
		path = CITY_MUSIC
	if beach:
		path = BEACH_MUSIC
	if casino:
		path = CASINO_MUSIC
	if montana:
		path = MONTANA_MUSIC
	if warsaw:
		path = WARSAW_MUSIC
	if fiume:
		path = FIUME_MUSIC
	if fiume and futurismo:
		path = FUTURISMO
	if path==_current:
		_sync_music()
		return
	if not _songs.has(path):
		var song = _read_song(path)
		if not song:
			if path!=DEFAULT_MUSIC:
				select_music(false)
			return
		if song is AudioStreamWAV:
			song.loop_begin = 0
			song.loop_end = roundi(song.get_length()*song.mix_rate)
			song.loop_mode = AudioStreamWAV.LOOP_FORWARD
		else:
			song.loop = true
		_songs[path] = song
	stop_story()
	_current = path
	_music.stop()
	_music.stream = _songs[path]
	_restore_music_volume()
	_sync_music()

func _read_song(path: String) -> AudioStream:
	# Play.cmd can launch a fresh checkout before the editor imports assets.
	if ResourceLoader.exists(path):
		return load(path) as AudioStream
	if not FileAccess.file_exists(path):
		return null
	if path.get_extension()=="wav":
		return AudioStreamWAV.load_from_file(path)
	return AudioStreamMP3.load_from_file(path)

func _load_music():
	var audio_test = OS.get_cmdline_user_args().has("--audio-test")
	if not audio_test and (DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().has("--test")):
		return
	_music = AudioStreamPlayer.new()
	add_child(_music)
	_music.max_polyphony = 1
	# Keep music independent of window focus. LAN players can alt-tab without
	# permanently silencing their soundtrack. A dedicated bus makes it testable.
	if AudioServer.get_bus_index(MUSIC_BUS)<0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count-1,MUSIC_BUS)
	_music.bus = MUSIC_BUS
	_music.volume_db = MENU_VOLUME_DB
	_narrator = AudioStreamPlayer.new()
	add_child(_narrator)
	_narrator.volume_db = -3.0
	_narrator.finished.connect(_restore_music_volume)
	select_music(false)

# Story audio is local to each racer: the LAN host never broadcasts or
# controls another player's narration. A caption plays only once per race.
func begin_story():
	_story_played.clear()
	stop_story()

func _restore_music_volume():
	if _music:
		_music.volume_db = FIUME_VOLUME_DB if _current==FIUME_MUSIC else MENU_VOLUME_DB
		if _current==FUTURISMO:
			_music.volume_db = -8.0

func stop_story():
	_story_paused = false
	if _narrator:
		_narrator.stop()
		_restore_music_volume()

func pause_race():
	stop_engines()
	if _narrator and _narrator.has_stream_playback():
		_story_paused = true
		_narrator.stream_paused = true
		_restore_music_volume()

func _read_voice(index: int) -> AudioStreamOggVorbis:
	var path = "res://fiume_voice/%02d.ogg"%index
	if ResourceLoader.exists(path):
		return load(path) as AudioStreamOggVorbis
	if FileAccess.file_exists(path):
		return AudioStreamOggVorbis.load_from_file(path)
	return null

func story_chapter(index: int):
	if _current!=FIUME_MUSIC:
		return
	if _story_paused and enabled:
		_story_paused = false
		_narrator.stream_paused = false
		_music.volume_db = FIUME_DUCK_DB
	if not _narrator or not enabled or index<0 or index>=VOICE_COUNT or _story_played.has(index):
		return
	if index not in _voice_clips:
		var clip = _read_voice(index)
		if not clip:
			return
		_voice_clips[index] = clip
	_story_played[index] = true
	_narrator.stop()
	_narrator.stream = _voice_clips[index]
	_narrator.stream_paused = false
	_music.volume_db = FIUME_DUCK_DB
	_narrator.play()

func obstacle(distance: float):
	if not enabled or distance>=45.0:
		return
	var index = _impact_rng.randi_range(0,IMPACTS.size()-1 if _last_impact<0 else IMPACTS.size()-2)
	if _last_impact>=0 and index>=_last_impact:
		index += 1
	_last_impact = index
	_impact.stream = IMPACTS[index]
	_impact.volume_db = -11.0+linear_to_db(1.0-distance/45.0)
	_impact.play()

func _ready() -> void:
	add_child(_impact)
	_load_music()
	_engine_stream = _make_tone(62.0, 0.50, 0, true, 0.72)
	for i in FX_POOL:
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		player.volume_db = -5.0
		add_child(player)
		_fx_players.append(player)
	for i in 2:
		var engine := AudioStreamPlayer.new()
		engine.stream = _engine_stream
		engine.volume_db = -80.0
		add_child(engine)
		_engines.append(engine)

func fx(key: String, pan := 0.0) -> void:
	if not enabled or not FX_DATA.has(key):
		return
	var player := _fx_players[_fx_cursor]
	_fx_cursor = (_fx_cursor + 1) % FX_POOL
	var spec: Array = FX_DATA[key]
	var variant_key = key + str(pan)
	if not _cache.has(variant_key):
		_cache[variant_key] = _make_tone(float(spec[0]), float(spec[1]), int(spec[2]), false, 0.53, pan)
	player.stream = _cache[variant_key]
	player.play()

func engine(index: int, speed: float, drifting: bool, boosting: bool, split: bool) -> void:
	if index < 0 or index >= _engines.size():
		return
	var player := _engines[index]
	if not enabled:
		player.volume_db = -80.0
		return
	if not player.playing:
		player.play()
	var velocity := clampf(speed, 0.0, 55.0)
	var target_pitch := 0.78 + velocity / 55.0 * 0.78
	if boosting:
		target_pitch += 0.20
	player.pitch_scale = move_toward(player.pitch_scale, target_pitch, 0.045)
	var loudness := -29.0 + velocity / 55.0 * 9.0
	if drifting:
		loudness += 1.0
	if boosting:
		loudness += 2.0
	if split:
		loudness -= 1.0
	player.volume_db = loudness

func silence() -> void:
	_impact.stop()
	stop_story()
	stop_engines()

func stop_engines() -> void:
	for player in _engines:
		player.volume_db = -80.0
		player.stop()

func _make_tone(freq: float, duration: float, style: int, looping: bool, gain: float, pan := 0.0) -> AudioStreamWAV:
	var frames := maxi(64, int(RATE * duration))
	var stereo := not looping
	var bytes := PackedByteArray()
	bytes.resize(frames * (4 if stereo else 2))
	var left_gain := 1.0
	var right_gain := 1.0
	if stereo:
		var p := clampf(pan, -1.0, 1.0)
		left_gain = sqrt(1.0 - maxf(0.0, p))
		right_gain = sqrt(1.0 - maxf(0.0, -p))
	var phase := 0.0
	for n in frames:
		var t := float(n) / RATE
		var progress := float(n) / float(frames)
		var sweep := 1.0
		if style == 3 or style == 4:
			sweep = 1.0 + (1.0 - progress) * 0.65
		phase += TAU * freq * sweep / RATE
		var sample := sin(phase)
		if style == 0:
			sample = 0.42*sample + 0.26*sin(2*phase) + 0.21*sin(3*phase) + 0.11*sin(5*phase)
		elif style == 2 or style == 3:
			sample = 0.68 * sin(phase) + 0.32 * sin(phase * 1.5)
		elif style == 4 or style == 5:
			sample = 0.72 * sin(phase) + 0.28 * sin(phase * 2.07)
		var env := 1.0
		if not looping:
			env = minf(1.0, t / 0.012) * minf(1.0, (duration - t) / 0.035)
			if style == 6:
				sample *= 0.7 + 0.3 * sin(TAU * 3.0 * t)
		var value := clampf(sample * env * gain, -0.95, 0.95)
		var quantized := int(value * 32767.0)
		var offset := n * (4 if stereo else 2)
		if stereo:
			_write_sample(bytes, offset, int(float(quantized) * left_gain))
			_write_sample(bytes, offset + 2, int(float(quantized) * right_gain))
		else:
			_write_sample(bytes, offset, quantized)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = stereo
	stream.data = bytes
	if looping:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = frames
	return stream

func _write_sample(bytes: PackedByteArray, offset: int, sample: int) -> void:
	var value := sample & 0xffff
	bytes[offset] = value & 0xff
	bytes[offset + 1] = (value >> 8) & 0xff
