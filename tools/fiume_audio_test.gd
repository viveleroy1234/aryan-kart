extends SceneTree

var failures := 0
func _initialize():
	call_deferred("run")

func check(ok: bool,msg: String):
	if not ok:
		failures += 1
		push_error(msg)

func run():
	var sound = load("res://sound.gd").new()
	root.add_child(sound)
	sound.enabled = true
	sound.select_music(true)
	check(sound._current==sound.FIUME_MUSIC,"Fiume music selected")
	check(sound._music.stream!=null and sound._music.stream.get_length()>30.0,"Fiume music loaded")
	check(sound._music.stream.loop and sound._music.playing,"Fiume music playing and looping")
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not sound._music.stream_paused and sound._music.playing,"Focus loss does not mute music")
	var capture = AudioEffectCapture.new()
	var bus = AudioServer.get_bus_index(sound.MUSIC_BUS)
	AudioServer.add_bus_effect(bus,capture)
	await create_timer(0.35).timeout
	var frames = capture.get_buffer(capture.get_frames_available())
	var energy := 0.0
	var peak := 0.0
	for frame in frames:
		energy += frame.length_squared()*0.5
		peak = maxf(peak,maxf(absf(frame.x),absf(frame.y)))
	var rms = sqrt(energy/maxi(1,frames.size()))
	print("Fiume mixed music frames=",frames.size()," RMS=",rms," peak=",peak)
	check(frames.size()>2000 and rms>0.06 and peak>0.20,"Audible music PCM on the Music bus")
	AudioServer.remove_bus_effect(bus,0)
	sound.begin_story()
	for chapter in sound.VOICE_COUNT:
		sound.story_chapter(chapter)
		check(sound._narrator.stream!=null and sound._narrator.stream.get_length()>1.0,"Voice clip %d loaded"%chapter)
		check(sound._narrator.playing and sound._story_played.has(chapter),"Voice clip %d playing"%chapter)
		check(sound._music.volume_db==sound.FIUME_DUCK_DB,"Music ducked")
		await create_timer(0.06).timeout
		sound.stop_story()
		await create_timer(0.06).timeout
		sound.story_chapter(chapter)
		check(not sound._narrator.playing,"Chapter must not repeat")
	check(sound._voice_clips.size()==7,"All seven narration clips loaded")
	sound.begin_story()
	sound.story_chapter(0)
	check(sound._narrator.playing,"New race replays narration")
	await create_timer(0.25).timeout
	sound.pause_race()
	var position = sound._narrator.get_playback_position()
	check(sound._narrator.stream_paused and sound._music.volume_db==sound.FIUME_VOLUME_DB,"Pause holds narration and restores music")
	sound.enabled = false
	sound.enabled = true
	check(sound._narrator.stream_paused,"Sound toggle respects paused narration")
	sound.story_chapter(0)
	await create_timer(0.15).timeout
	check(sound._narrator.get_playback_position()>position and sound._music.volume_db==sound.FIUME_DUCK_DB,"Resume continues the interrupted chapter")
	sound.enabled = false
	check(sound._music.stream_paused and sound._narrator.stream_paused,"Mute pauses both tracks")
	sound.enabled = true
	check(not sound._music.stream_paused and not sound._narrator.stream_paused,"Unmute resumes both tracks")
	sound.stop_story()
	check(sound._music.volume_db==sound.FIUME_VOLUME_DB,"Music volume restored")
	sound.futurismo = true
	sound.select_music(true)
	sound.begin_story()
	sound.story_chapter(0)
	var italian = sound._music.stream as AudioStreamWAV
	check(sound._current==sound.FUTURISMO and italian and italian.loop_mode==AudioStreamWAV.LOOP_FORWARD,"Italian mix selected")
	check(italian and italian.format==AudioStreamWAV.FORMAT_16_BITS and italian.stereo and italian.mix_rate==44100 and abs(italian.get_length()-78.065)<0.001,"Full stereo Italian mix")
	check(not sound._narrator.playing,"No second narrator over the Italian mix")
	capture.clear_buffer()
	AudioServer.add_bus_effect(bus,capture)
	await create_timer(0.55).timeout
	frames = capture.get_buffer(capture.get_frames_available())
	energy = 0.0
	for frame in frames:
		energy += frame.length_squared()*0.5
	check(frames.size()>2000 and sqrt(energy/frames.size())>0.025,"Italian mix audible on the Music bus")
	AudioServer.remove_bus_effect(bus,0)
	sound._music.seek(sound._music.stream.get_length()-0.15)
	await create_timer(0.65).timeout
	check(sound._music.playing and sound._music.get_playback_position()<1,"Italian mix loops")
	sound.select_music(false,true)
	check(sound._current==sound.HYPERBOREA_MUSIC and sound._music.stream.loop,"Svetovid selected for Hyperborea")
	check(not sound._narrator.playing and sound._music.playing,"Hyperborea playback without narration")
	sound._music.seek(sound._music.stream.get_length()-0.15)
	await create_timer(0.65).timeout
	check(sound._music.playing and sound._music.get_playback_position()<1,"Svetovid loops")
	sound.select_music(false,false,true)
	check(sound._current==sound.WARSAW_MUSIC and sound._music.stream.loop,"Warsaw march selected")
	check(sound._music.stream.get_length()>140 and not sound._narrator.playing,"Warsaw full track without narration")
	sound._music.seek(sound._music.stream.get_length()-0.15)
	await create_timer(0.65).timeout
	check(sound._music.playing and sound._music.get_playback_position()<1,"Warsaw march loops")
	sound.select_music(false)
	check(sound._current==sound.DEFAULT_MUSIC,"Menu music restored")
	sound._music.stop()
	sound.stop_story()
	await create_timer(0.25).timeout
	sound.queue_free()
	await process_frame
	await process_frame
	print("FIUME AUDIO PASS" if failures==0 else "FIUME AUDIO FAIL")
	quit(failures)
