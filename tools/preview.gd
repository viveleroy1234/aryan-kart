extends SceneTree
# Run from the repository root with godot --path game --script ../tools/preview.gd -- --test
var game
func _initialize():
	call_deferred("run")

func capture(path):
	for j in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img = root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://../build/"+path+".png"))

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.sound.enabled = false
	await capture("home")
	game.setup(2)
	await capture("setup")
	game.begin(false)
	await capture("split")
	game.set_physics_process(false)
	game.race.clock = 11.6
	game.race.racers[0].item = "ROCKET"
	game.race.racers[1].item = "SHIELD"
	for r in game.race.racers:
		r.distance = game.track.length*0.32 - (r.place-5)*4.7
		r.speed = 35.6-r.slot
		r.model.transform = game.track.pose(r.distance,r.x)
	game.race.view(0,true)
	await capture("split2")
	game.pause_game()
	await capture("pause")
	game.setup(1)
	game.begin(false)
	game.race.clock = 1.3
	for r in game.race.racers:
		r.distance = 68 - (r.place-5)*4.7
		r.speed = 31.7
		r.model.transform = game.track.pose(r.distance,r.x)
	game.race.view(0,true)
	await capture("race")
	game.results()
	await capture("results")
	game.home()
	game.state="guide"
	await capture("guide")
	if OS.get_cmdline_user_args().has("--courses"):
		game.setup(1)
		game.set_physics_process(false)
		var sheet = Image.create(4*426,ceili(game.courses.size()/4.0)*240,false,Image.FORMAT_RGBA8)
		for i in game.courses.size():
			game.course = game.Circuit.ACTIVE[i]
			game.begin(false)
			var race = game.race
			race.clock = 21
			for j in race.count:
				var r = race.racers[j]
				r.distance = game.track.length*0.32+j*5.2
				r.model.transform = game.track.pose(r.distance,r.x)
			race.view(0,true)
			for j in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var img = game.screens[0].get_child(0).get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(img,Rect2i(0,0,426,240),Vector2i(i%4*426,i/4*240))
		sheet.save_png(ProjectSettings.globalize_path("res://../build/courses.png"))
	quit()
