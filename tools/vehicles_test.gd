extends SceneTree

const Vehicles = preload("res://vehicles.gd")
const Kart = preload("res://kart.gd")
const Racer = preload("res://racer.gd")
const Profile = preload("res://profile.gd")
var failures := 0

func _initialize():
	call_deferred("run")

func check(ok: bool,msg: String):
	if not ok:
		failures += 1
		push_error(msg)

func run():
	var names = [null,"Kubelwagen","Panzer IV","Six Wheel Mercedes","Motorcycle","Motorcycle + Basket","Horse","Velociraptor","Glocke","Schwerer Gustav","Motorcycle Chariot","Tiger","Bicycle"]
	check(Vehicles.MODELS.size()==names.size(),"catalog count")
	check(not Vehicles.valid(0) and not Vehicles.valid(-1) and not Vehicles.valid(names.size()),"reject invalid catalog IDs")
	var profile = Profile.new()
	profile.custom = true
	for id in range(1,Vehicles.MODELS.size()):
		check(Vehicles.valid(id) and Vehicles.title(id)==names[id],"stable catalog id %d"%id)
		var stats = Vehicles.stats(id)
		for j in 4:
			check(stats[j]>=1 and stats[j]<=5,"stat range: %d"%id)
		var model = Kart.new()
		root.add_child(model)
		model.build(id%8,profile,id)
		var r = Racer.new(0,true,model)
		check(r.dimensions==Vehicles.dimensions(id),"collision dimensions: %d"%id)
		check(model.driver!=null and model.shell.get_child_count()>3,"build model: %d"%id)
		r.speed = 24
		r.steer = 0.65
		for i in 12:
			model.animate(1.0/60,r,i/60.0)
		for node in model.shell.get_children():
			check(node.transform.is_finite(),"finite model transform: %d"%id)
		model.free()
	var game = load("res://main.tscn").instantiate()
	game.settings_path = "user://vehicle-test-settings.cfg"
	game.creator.saved_path = "user://vehicle-test-drivers.cfg"
	root.add_child(game)
	await process_frame
	game.sound.enabled = false
	game.set_physics_process(false)
	game.setup(2)
	game.mode = 3
	game.cursor = 0
	game.vehicles = [1,1]
	for id in range(1,Vehicles.MODELS.size()):
		game.choose_vehicle(0,1)
		check(game.vehicles[0]==wrapi(id+1,1,Vehicles.MODELS.size()),"P1 menu selection and wrap")
	for id in range(1,Vehicles.MODELS.size()):
		game.vehicles[0] = id
		var avatar = game.lan.avatar()
		var wire = JSON.parse_string(JSON.stringify(avatar))
		check(game.lan.decode_avatar(wire)!=null and wire.vehicle==id,"LAN catalog ID: %d"%id)
	game.vehicles = [9,7]
	game.save_settings()
	var saved = ConfigFile.new()
	check(saved.load(game.settings_path)==OK and saved.get_value("game","vehicles")==[9,7],"persist both vehicle choices")
	game.begin(false)
	check(game.race.racers[0].model.vehicle_id==9 and game.race.racers[1].model.vehicle_id==7,"split screen vehicle selection")
	game.race.view(0.016,true)
	for cam in game.cameras:
		check(cam.transform.is_finite(),"split camera finite")
	game.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://vehicle-test-settings.cfg"))
	print("VEHICLES PASS" if failures==0 else "VEHICLES FAIL: %d"%failures)
	quit(failures)
