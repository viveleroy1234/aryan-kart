extends SceneTree

var game
var host
var fiume := false
var stage = 0
var began
var start_distance
var next_log = 0
func capture(label):
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/lan-"+label+".png"))

func _initialize():
	call_deferred("run")

func run():
	host = OS.get_cmdline_user_args().has("--host")
	fiume = OS.get_cmdline_user_args().has("--fiume")
	game = load("res://main.tscn").instantiate()
	game.settings_path = "user://lan-sandbox.cfg"
	game.creator.saved_path = "user://lan-sandbox-drivers.cfg"
	root.add_child(game)
	game.sound.enabled = OS.get_cmdline_user_args().has("--audio-test")
	game.sound.futurismo = host
	var driver = game.profiles[0]
	driver.custom = true
	driver.nickname = "FOX" if host else "BEAR"
	var img = Image.create(48,54,false,Image.FORMAT_RGBA8)
	img.fill(Color.RED if host else Color.BLUE)
	img.fill_rect(Rect2i(12,18,5,7),Color.WHITE)
	img.fill_rect(Rect2i(31,18,5,7),Color.WHITE)
	img.fill_rect(Rect2i(16,36,16,3),Color.WHITE)
	driver.portrait = ImageTexture.create_from_image(img)
	game.paint[0] = 0 if host else 1
	if host and fiume:
		game.course = game.Circuit.FIUME
	elif host and OS.get_cmdline_user_args().has("--beach"):
		game.course = game.Circuit.BEACH
	elif host and OS.get_cmdline_user_args().has("--hyperborea"):
		game.course = game.Circuit.HYPERBOREA
	var full = OS.get_cmdline_user_args().has("--full")
	var shared = full or OS.get_cmdline_user_args().has("--shared")
	if full and host:
		game.course = game.Circuit.AGARTHA
	if shared:
		game.lan.seat_count = (2 if full else 3) if host else 4
	game.lan.open()
	game.lan.diagnostics = true
	began = Time.get_ticks_msec()
	while Time.get_ticks_msec()-began<24000:
		await process_frame
		var l = game.lan
		if game.t>next_log:
			print("stage ",stage," port ",l.port," peers ",l.peers.size()," grid ",l.grid," ",l.message)
			next_log = game.t+2
		if stage==0:
			if host:
				for id in l.peers:
					if l.peers[id].name.begins_with("BEAR ") and (not full or l.peers.values().filter(func(p):return p.name.begins_with("BEAR ")).size()>=2):
						l.invite(id)
						stage = 1
			elif not l.invites.is_empty():
				l.accept(l.invites.keys()[0])
				stage = 1
		elif stage==1 and l.grid.size()==(10 if full else (7 if shared else 2)):
			var remote = l.members[l.grid[l.local_count]].profile
			if remote.portrait==null or remote.portrait.get_image().get_pixel(0,0)!=(Color.BLUE if host else Color.RED):
				push_error("Missing remote avatar")
				quit(1)
				return
			if not host:
				await process_frame
				await capture("lobby")
				l.action("accept")
			stage = 2
		elif stage==2:
			if host and not l.playing and not l.ready_flags.values().has(false):
				l.action("accept")
			if l.playing:
				if OS.get_cmdline_user_args().has("--beach") and (game.race.track.id!=game.Circuit.BEACH or game.race.pickups.size()!=62):
					push_error("Beach landing waves not synchronized")
					quit(1)
					return
				if OS.get_cmdline_user_args().has("--hyperborea") and game.race.track.id!=game.Circuit.HYPERBOREA:
					push_error("Hyperborea not synchronized")
					quit(1)
					return
				if fiume and (game.course!=game.Circuit.FIUME or game.race.track.id!=game.Circuit.FIUME):
					push_error("Expected Fiume on both clients")
					quit(1)
					return
				start_distance = game.race.racers[l.local_count].distance
				if shared:
					if game.humans!=game.lan.seat_count or (full and (game.course!=game.Circuit.AGARTHA or (host and not l.motion.pack_frames))):
						quit(1)
						return
					game.controls.assign_party(game.humans,[10,11,12])
					for i in range(1,game.humans):
						var press = InputEventJoypadButton.new()
						press.device = game.controls.pad(i)
						press.button_index = JOY_BUTTON_B
						press.pressed = true
						Input.parse_input_event(press)
				var key = InputEventKey.new()
				key.keycode = KEY_W
				key.pressed = true
				Input.parse_input_event(key)
				stage = 3
		elif stage==3 and l.playing and game.race.clock>1.0:
			if fiume and OS.get_cmdline_user_args().has("--audio-test"):
				var mix = game.sound.FUTURISMO if host else game.sound.FIUME_MUSIC
				if game.sound._current!=mix or not game.sound._music.playing or game.sound._story_played.has(0)==host:
					push_error("Missing Fiume music or local narration on LAN")
					quit(1)
					return
			if not host and l.motion.frames_used+l.motion.merged<l.motion.tick*0.80:
				push_error("Snapshots throttled during an unloaded loopback race")
				quit(1)
				return
			if l.stats_lines.size()<3:
				push_error("Missing live LAN stats")
				quit(1)
				return
			print(l.stats_lines," throttle ",l.net.get_peer(l.grid[l.local_count] if host else 1).get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE), " tick ",l.motion.tick," frames ",l.motion.frames_used)
			var rival = game.race.racers[l.local_count]
			if shared:
				for racer in game.race.racers:
					if racer.speed<1.0:
						push_error("Missing seat input %d"%racer.slot)
						quit(1)
						return
			if rival.distance<=start_distance+3 or not rival.model.driver.has_node("Face"):
				push_error("Missing remote input or face")
				quit(1)
				return
			await capture("race")
			stage = 4
		elif stage==4:
			if host and game.race.clock>2.0 and game.state=="race":
				for r in game.race.racers:
					if r.finished<0:
						r.lap = game.race.laps
						r.distance = game.track.finish_distance*game.race.laps-0.1
			if game.state=="results":
				print("RESULTS ",game.display_name(game.standings[0]))
				await capture("results")
				if not host:
					l.return_lobby()
					if not l.joined or not l.waiting_host:
						quit(1)
						return
				stage = 5
		elif stage==5:
			if host and game.t-game.results_time>1.2:
				l.return_lobby()
				stage = 6
			if not host and game.state=="lan" and not l.waiting_host:
				stage = 6
		elif stage==6:
			if game.state=="lan":
				if host and shared and (l.ready_flags[1]!=true or l.owned(1).any(func(id):return not l.ready_flags[id])):
					push_error("Shared host seats not ready for rematch")
					quit(1)
					return
				print("FIUME LAN PASS" if fiume else "LAN PASS")
				if game.sound._music:
					game.sound._music.stop()
				game.sound.silence()
				await create_timer(0.5).timeout
				quit()
				return
	printerr("LAN TEST TIMEOUT ",stage)
	quit(1)
