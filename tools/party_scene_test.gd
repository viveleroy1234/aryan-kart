extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var lan = game.lan
	lan.host = true
	lan.joined = true
	lan.saved = [game.course,game.laps,game.mode,game.humans]
	for id in range(1,11):
		var player = lan.avatar()
		player.name = "DRIVER %02d"%id
		player.tag = str(id)
		player.stock = id
		player.vehicle = id
		lan.members[id] = player
		lan.ready_flags[id] = true
	lan.refresh_grid()
	lan.start_local()
	if game.race.count!=10:
		quit(1)
		return
	game.race.clock = 1.0
	lan.disconnected(7)
	for i in 12:
		game.race.tick(1.0/60)
	game.race.racers[0].place = 10
	await process_frame
	await process_frame
	game.controls.mobile = true
	game.race.racers[0].place = 9
	await process_frame
	await process_frame
	game.results()
	await process_frame
	await process_frame
	lan.return_lobby()
	if game.state!="lan" or lan.grid.size()!=9 or lan.members.has(7):
		quit(1)
		return
	print("TEN PLAYER HUD, CPU TAKEOVER AND LOBBY PASS")
	game.free()
	quit()
