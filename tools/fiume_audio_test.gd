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
	sound._focused = true
	sound.select_music(true)
	check(sound._current==sound.FIUME_MUSIC,"Fiume music selected")
	check(sound._music.stream!=null and sound._music.stream.get_length()>30.0,"Fiume music loaded")
	check(sound._music.stream.loop and sound._music.playing,"Fiume music playing and looping")
	sound.begin_story()
	for chapter in sound.VOICE_COUNT:
		sound.story_chapter(chapter)
		check(sound._narrator.stream!=null and sound._narrator.stream.get_length()>1.0,"Voice clip %d loaded"%chapter)
		check(sound._narrator.playing and sound._story_played.has(chapter),"Voice clip %d playing"%chapter)
		check(sound._music.volume_db==-21.0,"Music ducked")
		await create_timer(0.06).timeout
		sound.stop_story()
		await create_timer(0.06).timeout
		sound.story_chapter(chapter)
		check(not sound._narrator.playing,"Chapter must not repeat")
	check(sound._voice_clips.size()==7,"All seven narration clips loaded")
	sound.begin_story()
	sound.story_chapter(0)
	check(sound._narrator.playing,"New race replays narration")
	sound.enabled = false
	check(sound._music.stream_paused and sound._narrator.stream_paused,"Mute pauses both tracks")
	sound.enabled = true
	check(not sound._music.stream_paused and not sound._narrator.stream_paused,"Unmute resumes both tracks")
	sound.stop_story()
	check(sound._music.volume_db==-12.0,"Music volume restored")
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
