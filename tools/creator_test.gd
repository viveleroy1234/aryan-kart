extends SceneTree

var game
var failures = []
var folder = ProjectSettings.globalize_path("res://../build/")
var capture_ui = false

func check(ok,message):
	if not ok:
		push_error(message)
		failures.append(message)

func _initialize():
	call_deferred("run")

func capture(path):
	if capture_ui:
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder+path+".png")

func input(code,pressed=true,unicode=0):
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	event.unicode = unicode
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code,unicode=0):
	input(code,true,unicode)
	input(code,false,unicode)

func name_driver(text):
	game.cursor = 1
	tap(KEY_ENTER)
	for c in text:
		tap(c.unicode_at(0),c.unicode_at(0))
	tap(KEY_ENTER)
	check(game.creator.active.nickname==text,"typing name "+text)

func fixture():
	# An asymmetric, non-square test face makes flips and stretching visible.
	var face = Image.create(270,320,false,Image.FORMAT_RGBA8)
	face.fill(Color("ffc299"))
	for x in 270:
		for y in 320:
			var p = Vector2(x,y)
			if p.distance_to(Vector2(90,145))<13 or p.distance_to(Vector2(180,145))<13:
				face.set_pixel(x,y,Color("22192b"))
			if p.distance_to(Vector2(85,141))<4 or p.distance_to(Vector2(175,141))<4:
				face.set_pixel(x,y,Color.WHITE)
			if p.distance_to(Vector2(70,178))<14 or p.distance_to(Vector2(200,178))<14:
				face.set_pixel(x,y,Color("ff836d"))
			if absf(p.distance_to(Vector2(135,171))-46)<5 and y>190:
				face.set_pixel(x,y,Color("922936"))
	face.fill_rect(Rect2i(68,109,42,7),Color("623016"))
	face.fill_rect(Rect2i(161,112,41,7),Color("623016"))
	face.fill_rect(Rect2i(59,201,6,6),Color("623016"))
	face.save_png(folder+"test-face.png")
	face.save_jpg(folder+"test-face.jpg")
	face.save_webp(folder+"test-face.webp")

func run():
	capture_ui = DisplayServer.get_name()!="headless"
	DirAccess.make_dir_recursive_absolute(folder)
	var testfile = folder+"driver-test-"+str(Time.get_ticks_usec())
	fixture()
	game = load("res://main.tscn").instantiate()
	var old = ConfigFile.new()
	old.set_value("P2","custom",true)
	old.set_value("P2","nickname","LEGACY")
	old.save(testfile+".old")
	var migrated = []
	var seats = game.Profile.load_all(testfile+".old",migrated)
	check(migrated.size()==1 and seats[1].nickname=="LEGACY" and not seats[0].custom,"legacy slot migration")
	DirAccess.remove_absolute(testfile+".old")
	game.creator.saved_path = testfile+".cfg"
	game.settings_path = testfile+"-settings.cfg"
	game.admin.face_path = testfile+"-faces.cfg"
	root.add_child(game)
	game.sound.enabled = false
	game.set_physics_process(false)
	await process_frame
	tap(KEY_Y)
	tap(KEY_RIGHT)
	var admin = game.admin
	check(admin.on_driver(),"admin driver page")
	await capture("driver-admin")
	tap(KEY_F)
	check(admin.crop!=null and admin.crop.zoom==1.5,"open built-in framing")
	if admin.crop:
		tap(KEY_MINUS)
		await capture("driver-adjust")
		tap(KEY_ESCAPE)
	check(admin.faces.is_empty(),"cancel built-in reframing")
	game.creator.files_dropped(PackedStringArray([folder+"test-face.png"]))
	tap(KEY_EQUAL)
	tap(KEY_RIGHT)
	tap(KEY_R)
	check(admin.crop.zoom>1.0,"admin face crop")
	await capture("driver-crop")
	tap(KEY_ENTER)
	admin.load_faces()
	check(admin.faces.has(0),"admin face reload")
	tap(KEY_F)
	check(admin.crop.zoom>1 and admin.crop.portrait.get_image().get_data()==admin.faces[0].get_image().get_data(),"reopen saved framing")
	tap(KEY_ESCAPE)
	var avatar = game.lan.decode_avatar(game.lan.avatar())
	check(not avatar.custom and avatar.portrait!=null,"stock LAN face")
	check(game.display_kart.driver.get_node("Face").material_override.get_shader_parameter("portrait").get_image().get_data()==avatar.portrait.get_image().get_data(),"face matches LAN preview")
	tap(KEY_DELETE)
	admin.load_faces()
	check(admin.faces.is_empty(),"stock face reset")
	DirAccess.remove_absolute(admin.face_path)
	tap(KEY_ESCAPE)
	tap(KEY_C)
	var creator = game.creator
	check(game.state=="creator","creator opens")
	creator.picker.current_dir = folder
	tap(KEY_ENTER)
	await process_frame
	check(creator.picker.visible and creator.picking,"file browser opens")
	tap(KEY_ESCAPE)
	await process_frame
	check(not creator.picker.visible and not creator.picking and game.state=="creator","cancel picker")
	name_driver("MARLOW")
	await capture("driver")
	for ext in ["jpg","webp","png"]:
		game.cursor = 2
		tap(KEY_ENTER)
		await process_frame
		creator.picker.current_path = folder+"test-face."+ext
		await process_frame
		await capture("picker")
		creator.picker.get_line_edit().grab_focus()
		tap(KEY_ENTER)
		await process_frame
		check(not creator.picker.visible and not creator.picking,"file browser closes after selection")
		check(creator.active.portrait!=null and creator.note=="","import "+ext)
		check(creator.active.portrait.get_size()==Vector2(48,54),"retro portrait size")
	creator.active.magnify(0.1)
	creator.active.pan(Vector2(0.02,0))
	creator.active.rotate(1)
	creator.active.rotate(-1)
	creator.active.hair = 1
	game.showcase()
	await capture("creator")
	check(game.display_kart.driver.has_node("Face"),"driver has portrait")
	game.cursor = 0
	tap(KEY_RIGHT)
	name_driver("KAI")
	game.cursor = 4
	tap(KEY_RIGHT)
	tap(KEY_RIGHT)
	game.cursor = creator.rows().size()-1
	tap(KEY_ENTER)
	check(game.state=="home","save returns home")
	game.profiles = game.Profile.load_all(creator.saved_path,game.pool)
	check(game.profiles[0].nickname=="MARLOW" and game.profiles[1].nickname=="KAI","saved names")
	check(game.profiles[0].photo!=null and game.profiles[1].photo==null,"independent saves")
	check(game.profiles[1].hair==2 and game.profiles[0].hair==1,"saved hair")
	creator.open()
	creator.active.clear()
	tap(KEY_ESCAPE)
	check(game.profiles[0].portrait!=null,"cancel preserves previous face")
	creator.open()
	creator.close(true)
	check(game.state=="home","save can replace existing file")
	game.selector.open(2)
	await capture("select")
	tap(KEY_C)
	name_driver("JULES")
	game.cursor = creator.rows().size()-1
	tap(KEY_ENTER)
	check(game.pool.size()==3 and game.state=="select","add a third driver")
	game.profiles = game.Profile.load_all(creator.saved_path,game.pool)
	check(game.pool.size()==3 and game.pool[0].portrait!=null,"all drivers reload")
	tap(KEY_LEFT)
	tap(KEY_ENTER)
	check(game.selector.seat==1,"second pick")
	game.selector.move_to(game.selector.STOCK+0)
	tap(KEY_ENTER)
	check(game.profiles[0].nickname=="KAI" and game.profiles[1].nickname=="MARLOW","swap seats")
	game.selector.open(2)
	game.selector.move_to(game.selector.STOCK+2)
	tap(KEY_DELETE)
	tap(KEY_ENTER)
	check(game.pool.size()==2,"remove saved driver")
	game.selector.move_to(game.selector.STOCK+0)
	tap(KEY_ENTER)
	game.selector.move_to(game.selector.STOCK+1)
	tap(KEY_ENTER)
	check(game.state=="setup","both players confirmed")
	game.setup(1)
	game.begin(false)
	input(KEY_UP)
	input(KEY_RIGHT)
	for i in 85:
		game.race.tick(0.05)
	check(game.race.racers[0].speed>0 and game.race.racers[0].steer>0,"solo arrows")
	input(KEY_UP,false)
	input(KEY_RIGHT,false)
	game.setup(2)
	await capture("custom-setup")
	game.begin(false)
	game.race.clock = 3.5
	game.race.view(0,true)
	check(game.display_name(game.race.racers[0])=="MARLOW" and game.display_name(game.race.racers[1])=="KAI","racing names")
	check(game.race.racers[0].model.driver.has_node("Face"),"portrait on race model")
	await capture("custom-split")
	var shooter = game.race.racers[1]
	shooter.item = "COIN"
	game.race.fire(shooter)
	check(shooter.vril==40 and shooter.item=="","coin equals two obstacles")
	shooter.vril = 60
	shooter.item = "COIN"
	game.race.fire(shooter)
	check(shooter.vril==0 and shooter.super_boost==4,"coin triggers boost")
	check(shooter.rage_time==shooter.RAGE_DURATION,"full Vril triggers popup")
	shooter.item = "COIN"
	game.race.fire(shooter)
	check(shooter.item=="COIN","keep coin while charging is paused")
	shooter.super_boost = 0
	shooter.boost = 0
	shooter.distance = game.race.racers[0].distance-26
	for r in game.race.racers:
		if not r.human:
			r.distance = game.race.racers[0].distance+8+r.slot*4
		r.model.transform = game.track.pose(r.distance,r.x)
	shooter.item = "PANZERFAUST"
	game.race.fire(shooter)
	game.race.update_items(0.05)
	check(game.race.racers[0].incoming,"player warning")
	shooter.item = "CHOCOLATE"
	game.race.racers[0].item = "PANZERFAUST"
	await capture("warning")
	game.race.racers[0].rear = true
	game.race.view(0,true)
	await capture("custom-rear")
	game.results()
	await capture("custom-results")
	game.free()
	for suffix in [".cfg","-settings.cfg"]:
		DirAccess.remove_absolute(testfile+suffix)
	for ext in ["png","jpg","webp"]:
		DirAccess.remove_absolute(folder+"test-face."+ext)
	await process_frame
	print("CREATOR PASS" if failures.is_empty() else str(failures))
	quit(0 if failures.is_empty() else 1)
