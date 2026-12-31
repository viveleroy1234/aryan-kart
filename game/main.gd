extends Node

const Circuit = preload("res://circuit.gd")
const Kart = preload("res://kart.gd")
const Vehicles = preload("res://vehicles.gd")
var stock = [0,1]
var portraits = []
var vehicles = [1,1]
const Race = preload("res://race.gd")
const Controls = preload("res://controls.gd")
const Audio = preload("res://sound.gd")
const Overlay = preload("res://overlay.gd")
const Podium = preload("res://podium.gd")
const Profile = preload("res://profile.gd")
var creator = preload("res://creator.gd").new()
var profiles = []
var pool = []
var selector = preload("res://selector.gd").new()
const MODES = ["Single race","Grand Prix","Time trial","Duel"]
const CLASSES = ["100 cc","150 cc","200 cc"]
var lan = preload("res://lan.gd").new()
var controls = Controls.new()
var admin = preload("res://admin.gd").new()
var sound = Audio.new()
var ui = Overlay.new()
var cameras = []
var screens = []
var courses
var track
var display_kart
var race
var state := "home"
var cursor := 0
var humans := 1
var mode := 0
var course := Circuit.PRISON
var speed_class := 1
var laps := 3
var assist := false
var paint = [0,1]
var tour_round := 0
var points = []
var standings = []
var t := 0.0
var record := false
var config = ConfigFile.new()
var settings_path = "user://settings.cfg"
var results_time := 0.0
var podium

func _ready():
	admin.load_names()
	admin.load_faces()
	courses = {Circuit.PRISON:Circuit.Prison.course(),Circuit.FIUME:Circuit.Fiume.course(),
		Circuit.HYPERBOREA:Circuit.Hyperborea.course(),Circuit.WARSAW:Circuit.Warsaw.course(),
		Circuit.MALL:Circuit.Mall.course(),Circuit.BEACH:Circuit.Beach.course(),Circuit.MONTANA:Circuit.Montana.course(),
		Circuit.CASINO:Circuit.Casino.course(),
		Circuit.CITY:Circuit.City.course(),
		Circuit.AGARTHA:Circuit.Agartha.course()}
	add_child(controls)
	config.load(settings_path)
	sound.enabled = config.get_value("game","audio",true)
	sound.futurismo = config.get_value("game","futurismo",true)
	add_child(sound)
	speed_class = config.get_value("game","speed",1)
	# Old saves wrote assist=true even when the player never chose it.
	assist = config.get_value("game","steer_assist",false)
	paint = config.get_value("game","colors",[0,1])
	var saved_stock = config.get_value("game","stock",paint)
	var choices = config.get_value("game","vehicles",[])
	for i in 2:
		if saved_stock is Array and saved_stock.size()>i:
			stock[i] = posmod(int(saved_stock[i]),Kart.Cast.COUNT)
		if choices is Array and choices.size()>i and Vehicles.valid(choices[i]):
			vehicles[i] = int(choices[i])
	creator.game = self
	add_child(creator)
	selector.game = self
	profiles = Profile.load_all(creator.saved_path,pool)
	lan.game = self
	lan.enabled = not OS.get_cmdline_user_args().has("--test") or OS.get_cmdline_user_args().has("--lan-test")
	add_child(lan)
	for i in 4:
		var frame = SubViewportContainer.new()
		add_child(frame)
		frame.stretch = true
		frame.stretch_shrink = 3
		frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var vp = SubViewport.new()
		frame.add_child(vp)
		vp.world_3d = get_viewport().world_3d
		vp.msaa_3d = Viewport.MSAA_DISABLED
		var cam = Camera3D.new()
		cam.far = 920
		cam.near = 0.12
		vp.add_child(cam)
		cam.current = true
		cameras.append(cam)
		screens.append(frame)
	for i in Kart.Cast.COUNT:
		portraits.append(Kart.Cast.portrait(self,i))
	ui.game = self
	add_child(ui)
	ui.size = Vector2(1280,720)
	home()

func save_settings():
	config.set_value("game","audio",sound.enabled)
	config.set_value("game","futurismo",sound.futurismo)
	config.set_value("game","speed",speed_class)
	config.set_value("game","steer_assist",assist)
	config.set_value("game","colors",paint)
	config.set_value("game","stock",stock)
	config.set_value("game","vehicles",vehicles)
	config.save(settings_path)

func layout(split: bool):
	var count = humans if split else 1
	for i in screens.size():
		var frame = screens[i]
		var narrow = count==4 or (count==3 and i>0)
		frame.visible = i<count
		frame.size = Vector2(640 if narrow else 1280,360 if split else 720)
		frame.position = Vector2((i%2 if count==4 else i-1)*640 if narrow else 0,360 if i>=(2 if count==4 else 1) else 0)
		frame.get_child(0).render_target_update_mode = SubViewport.UPDATE_ALWAYS if i<count else SubViewport.UPDATE_DISABLED

func change_track():
	if track!=null and track.id==course:
		return
	if track!=null:
		track.free()
	track = Circuit.new()
	add_child(track)
	track.setup(course,courses[course])

func showcase():
	clear_podium()
	change_track()
	if display_kart!=null:
		display_kart.free()
	display_kart = Kart.new()
	add_child(display_kart)
	if state=="creator":
		display_kart.build(creator.colors[creator.seat],creator.active,1,stock[creator.seat])
	elif state=="select":
		selector.preview(display_kart)
	else:
		var seat = 1 if state=="setup" and rows()[cursor][0].begins_with("P2 ") else 0
		display_kart.build(paint[seat],profiles[seat],vehicles[seat],stock[seat],admin.faces.get(stock[seat]))
	display_kart.transform = track.pose(-10,1.42)
	menu_camera()

func menu_camera():
	var camera = cameras[0]
	camera.v_offset = 0.0
	camera.cull_mask = 0xfffff
	var base = display_kart.transform
	var size = Vehicles.dimensions(display_kart.vehicle_id)
	var framing = maxf(1.0,size.y/3.32)
	var lift = maxf(0.0,display_kart.vehicle.seat.y-0.12) if display_kart.vehicle else 0.0
	if state=="creator":
		camera.transform = base*Transform3D(Basis(Vector3.UP,PI),Vector3(0,1.58,-5.0))
		camera.h_offset = 0
		camera.fov = 34.0
		return
	if state=="select" and cursor<Kart.Cast.COUNT:
		var angle = t*0.77 if cursor==10 else sin(t*0.8)*0.27
		var eye = Vector3(sin(angle)*5.85,1.98,-cos(angle)*5.85)
		camera.transform = base*Transform3D(Basis.looking_at(Vector3(0,1.56,0)-eye),eye)
		camera.h_offset = -1.92
		camera.v_offset = -0.18
		camera.fov = 46.0 if cursor==6 else 43.0
		return
	var choosing = state=="lan" or (state=="select" and selector.previous=="lan") or (state=="setup" and rows()[cursor][0].ends_with(" kart"))
	var a = (-1.11 if choosing else -0.75)+0.20*sin(t*0.36)
	if display_kart.vehicle and display_kart.vehicle.get_script()==preload("res://sidecar.gd"):
		a = -a-0.64
	var radius = 5.35*framing
	var eye = Vector3(sin(a)*radius,(2.75 if choosing else 1.63)+0.32*cos(t*0.45)+lift*0.7,-cos(a)*radius)
	var aim = Vector3(0,1.03+lift*0.6,0)
	var dir = (aim-eye).normalized()
	var basis = Basis.looking_at(dir)
	camera.transform = base*Transform3D(basis,eye)
	camera.h_offset = (-1.72 if state=="home" else -2.04)*framing
	camera.fov = 43.0
	if choosing:
		camera.fov = 61.0
		camera.h_offset = -2.69*framing
		camera.v_offset = -0.75*framing

func home():
	sound.select_music(false)
	if race!=null:
		race.free()
		race = null
	clear_podium()
	sound.silence()
	layout(false)
	state = "home"
	cursor = 0
	showcase()

func stock_name(id):
	return admin.display(Kart.Cast.key(id))

func seat_name(i):
	if profiles[i].custom:
		return profiles[i].nickname if profiles[i].nickname else "Driver %d"%(profiles[i].pool_index+1)
	return stock_name(stock[i])

func display_name(racer):
	if lan.playing:
		return lan.members[lan.grid[racer.slot]].profile.nickname
	if racer.human:
		return seat_name(racer.slot)
	return stock_name(racer.model.stock)

func rows() -> Array:
	match state:
		"home":
			if OS.has_feature("web"):
				return [["Single player"],["Browser party"],["How to play"]]
			return [["Single player"],["2P split screen"],["LAN party"],["Character creator"],["How to play"],["Quit"]]
		"creator":
			return creator.rows()
		"setup":
			var is_gp = mode==1
			var list = [["Start cup" if is_gp else "Start race"],["Mode",MODES[mode]],
				["Cup" if is_gp else "Track",Circuit.CUP if is_gp else admin.track_name(course)],
				["Engine",CLASSES[speed_class]],["Stages","3"] if course==Circuit.AGARTHA else ["Laps",str(laps)],["P1 kart",admin.vehicle_name(vehicles[0])]]
			if humans==2:
				list.append(["P2 kart",admin.vehicle_name(vehicles[1])])
			for i in humans:
				list.append(["P%d paint"%(i+1),Kart.NAMES[paint[i]]])
			if humans==2:
				if Input.get_connected_joypads().size()==1:
					list.append(["Gamepad","P2" if controls.single_to_p2 else "P1"])
			list.append(["Steer assist","On" if assist else "Off"])
			list.append(["Sound","On" if sound.enabled else "Off"])
			list.append(["Choose drivers"])
			return list
		"pause":
			return [["Resume"],["Restart race"],["How to play"],["Sound", "On" if sound.enabled else "Off"],["Main menu"]]
		"results":
			if lan.playing:
				return [["Return to lobby"]]
			return [["Next race" if mode==1 and tour_round<Circuit.ACTIVE.size()-1 else "Race again"],["Race setup"],["Main menu"]]
	return []

func adjust(delta: int):
	var key = rows()[cursor][0]
	match key:
		"Mode":
			var choices = [0,1,2] if humans==1 else [0,1,3]
			mode = choices[wrapi(choices.find(mode)+delta,0,choices.size())]
			if mode==1:
				course = Circuit.ACTIVE[0]
				showcase()
		"Track":
			course = Circuit.ACTIVE[wrapi(Circuit.ACTIVE.find(course)+delta,0,Circuit.ACTIVE.size())]
			showcase()
		"Engine":
			speed_class = wrapi(speed_class+delta,0,3)
		"Laps":
			laps = wrapi(laps+delta,1,6)
		"P1 kart","P2 kart":
			choose_vehicle(1 if key=="P2 kart" else 0,delta)
		"P1 paint","P2 paint":
			var i = 1 if key=="P2 paint" else 0
			paint[i] = wrapi(paint[i]+delta,0,8)
			if paint[i]==paint[1-i]:
				paint[i] = wrapi(paint[i]+delta,0,8)
			showcase()
		"Steer assist":
			assist = not assist
		"Sound":
			sound.enabled = not sound.enabled
			save_settings()
		"Gamepad":
			controls.single_to_p2 = not controls.single_to_p2

func choose_vehicle(seat,delta):
	vehicles[seat] = wrapi(vehicles[seat]+delta,1,Vehicles.MODELS.size())
	showcase()
	save_settings()

func setup(players: int):
	sound.select_music(false)
	if race!=null:
		race.free()
		race = null
	humans = players
	if humans==1:
		controls.single_to_p2 = false
	if (players==1 and mode==3) or (players==2 and mode==2):
		mode = 0
	if mode==1:
		course = Circuit.ACTIVE[0]
	layout(false)
	cursor = 0
	state = "setup"
	showcase()

func begin(new_series := false):
	clear_podium()
	if new_series:
		points = [0,0,0,0,0,0,0,0]
		tour_round = 0
		if mode==1:
			course = Circuit.ACTIVE[0]
		save_settings()
	if display_kart!=null:
		display_kart.free()
		display_kart = null
	if race!=null:
		race.free()
	change_track()
	layout(humans>=2)
	cameras[0].h_offset = 0
	cameras[0].v_offset = 0
	state = "race"
	sound.select_music(course==Circuit.FIUME,course==Circuit.HYPERBOREA,course==Circuit.WARSAW,course==Circuit.MONTANA,course==Circuit.CASINO,course==Circuit.BEACH,course==Circuit.CITY)
	sound.begin_story()
	race = Race.new()
	add_child(race)
	race.start(self)
	cursor = 0

func record_key():
	var key = "%d-%d-%d-%d"%[course,speed_class,1 if course==Circuit.AGARTHA else laps,int(assist)]
	if course==Circuit.FIUME:
		key += "-ridge"
	return key+"-v"+str(vehicles[0])

func results():
	sound.silence()
	layout(false)
	state = "results"
	results_time = t
	cursor = 0
	record = false
	standings = race.order.duplicate()
	if mode==1:
		for r in standings:
			points[r.slot] += Race.SCORE[r.place-1]
		standings.sort_custom(func(a,b):
			return points[a.slot]>points[b.slot] if points[a.slot]!=points[b.slot] else a.place<b.place)
	if mode==2:
		var time = race.racers[0].finished
		if time<config.get_value("records",record_key(),INF):
			record = true
			config.set_value("records",record_key(),time)
			save_settings()
	podium = Podium.new()
	add_child(podium)
	podium.present(self)

func clear_podium():
	if podium!=null and is_instance_valid(podium):
		podium.queue_free()
	podium = null

func pause_game():
	state = "pause"
	cursor = 0
	sound.pause_race()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and state=="race" and not lan.playing and not OS.has_feature("headless") and not OS.get_cmdline_user_args().has("--test"):
		pause_game()

func _input(event):
	if state=="creator" and creator.typing:
		creator.name_input(event)
		return
	if creator.picking:
		return
	if admin.active:
		var action = controls.menu_event(event)
		if not admin.face_input(self,event,action):
			admin.handle(event,action)
		controls.blocked = admin.active
		return
	if (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_Y) or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_BACK):
		admin.open()
		controls.blocked = true
		if state=="race" and not lan.playing:
			sound.pause_race()
		return
	if event is InputEventMouse:
		if state=="results" and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			for i in rows().size():
				if Rect2(44+i*405,610,389,45).has_point(event.position) and t-results_time>=0.6:
					cursor = i
					if lan.playing:
						lan.return_lobby()
					else:
						menu_action("accept")
					return
		if state=="creator":
			creator.pointer(event)
		elif state=="select" and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			selector.pointer(event.position)
		elif state=="home" and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			if Rect2(83,Overlay.HOME_Y,396,rows().size()*Overlay.HOME_STEP).has_point(event.position):
				cursor = int((event.position.y-Overlay.HOME_Y)/Overlay.HOME_STEP)
				menu_action("accept")
		elif state=="setup" and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			var pitch = mini(42,455/rows().size())
			if Rect2(50,139,496,rows().size()*pitch).has_point(event.position):
				cursor = int((event.position.y-139)/pitch)
				menu_action("left" if rows()[cursor].size()>1 and event.position.x<300 else "accept")
		elif state=="lan" and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			lan.pointer(event.position)
		return
	if event is InputEventKey and event.pressed and event.keycode==KEY_C and state in ["home","setup"] and not event.echo:
		creator.open(1 if rows()[cursor][0].begins_with("P2 ") else 0)
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F3 and lan.playing:
		lan.diagnostics = not lan.diagnostics
		lan.last_render = 0
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F6 and state=="race" and course==Circuit.FIUME:
		sound.futurismo = not sound.futurismo
		sound.select_music(true)
		save_settings()
		return
	if event is InputEventKey and event.pressed and event.keycode==KEY_F11 and not event.echo:
		var win = get_window()
		win.mode = Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_L and lan.available() and state!="lan":
		lan.open()
		return
	if state=="race" and (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		controls.capture_pad(event)
	var action = controls.menu_event(event)
	if state=="lan":
		if action:
			lan.action(action)
		return
	if lan.playing:
		if state=="results" and t-results_time<0.6:
			return
		if (state=="results" and action in ["accept","back","pause"]) or action=="pause" or (event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE):
			if state=="results" or lan.host:
				lan.return_lobby()
			else:
				lan.leave("Left race")
		return
	if state=="select":
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode==KEY_C:
				action = "new"
			elif event.keycode==KEY_DELETE:
				action = "delete"
		if action:
			selector.action(action)
		return
	if state=="creator" and event is InputEventKey and event.echo and event.pressed and cursor in [7,8,9]:
		if event.keycode in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
			action = "left" if event.keycode in [KEY_LEFT,KEY_A] else "right"
	if action=="":
		return
	if state=="creator":
		creator.action(action)
		return
	if state=="race":
		if action=="pause" or (event is InputEventKey and event.keycode==KEY_ESCAPE):
			pause_game()
		return
	menu_action(action)

func menu_action(action):
	if state=="results" and t-results_time<0.6:
		return
	if state in ["guide","paused_guide"]:
		if action in ["back","accept","pause"]:
			state = "home" if state=="guide" else "pause"
			sound.fx("accept")
		return
	if action=="back" or (action=="pause" and state=="pause"):
		if state=="pause":
			state = "race"
		elif state in ["setup","results"]:
			save_settings()
			home()
		elif state=="home":
			cursor = rows().size()-1
		return
	var list = rows()
	cursor = clampi(cursor,0,list.size()-1)
	if state=="results" and action in ["left","right"]:
		action = "up" if action=="left" else "down"
	if action in ["up","down"]:
		var was_p2 = list[cursor][0].begins_with("P2 ")
		cursor = wrapi(cursor+(1 if action=="down" else -1),0,list.size())
		if state=="setup" and was_p2!=list[cursor][0].begins_with("P2 "):
			showcase()
		sound.fx("move")
		return
	if action in ["left","right"]:
		if list[cursor].size()>1:
			adjust(1 if action=="right" else -1)
			sound.fx("move")
		return
	if action=="pause" and state=="setup":
		begin(true)
		return
	if action not in ["accept","pause"]:
		return
	sound.fx("accept")
	match list[cursor][0]:
		"LAN party","Browser party": lan.open()
		"Single player": selector.open(1)
		"2P split screen": selector.open(2)
		"Choose drivers": selector.open(humans)
		"Character creator": creator.open()
		"How to play": state = "paused_guide" if state=="pause" else "guide"
		"Quit": get_tree().quit()
		"Start race","Start cup","Race again": begin(true)
		"Resume": state = "race"
		"Restart race": begin()
		"Main menu": home()
		"Race setup": setup(humans)
		"Next race":
			tour_round += 1
			course = Circuit.ACTIVE[tour_round]
			begin()
		_: adjust(1)

const WEB_KEYS = {"left":KEY_LEFT,"right":KEY_RIGHT,"up":KEY_UP,"down":KEY_DOWN,
	"accept":KEY_ENTER,"back":KEY_ESCAPE,"pause":KEY_P}

func browser_controls():
	var raw = lan.web.controls(state,lan.playing)
	if not raw:
		return
	var touch = JSON.parse_string(raw)
	if state=="home" and touch[0]:
		lan.browser_name = touch[0]
	controls.touch = touch
	controls.mobile = touch[10]
	if WEB_KEYS.has(touch[1]):
		var event = InputEventKey.new()
		event.keycode = WEB_KEYS[touch[1]]
		event.pressed = true
		_input(event)

func _physics_process(dt):
	if lan.web:
		browser_controls()
	lan.poll()
	if admin.active and not lan.playing:
		return
	if state=="race":
		if lan.playing:
			lan.physics(dt)
			return
		race.tick(dt)
		if race.ended:
			results()

func _process(dt):
	t += dt
	if state in ["home","setup","guide","creator","select","lan"]:
		menu_camera()
	elif state=="race":
		race.view(dt)
		if race.track.id==Circuit.FIUME and race.clock>=0 and race.racers[0].finished<0 and (lan.playing or not admin.active):
			sound.story_chapter(Circuit.Fiume.chapter_index(race.racers[0].distance,race.track.length))
	ui.queue_redraw()
