extends SceneTree

var failures: Array[String] = []

class TestInput extends "res://controls.gd":
	var ids: Array[int] = [10,11]
	func _connected() -> Array[int]:
		return ids.duplicate()

func test_controllers():
	var pads = TestInput.new()
	for id in pads.ids:
		var axis = InputEventJoypadMotion.new()
		axis.device = id
		axis.axis = JOY_AXIS_LEFT_X
		axis.axis_value = -0.75 if id==10 else 0.6
		Input.parse_input_event(axis)
		var button = InputEventJoypadButton.new()
		button.device = id
		button.button_index = JOY_BUTTON_B if id==10 else JOY_BUTTON_RIGHT_SHOULDER
		button.pressed = true
		Input.parse_input_event(button)
	Input.flush_buffered_events()
	var one = pads.sample(0)
	var two = pads.sample(1)
	check(one.gas==1 and not one.drift and one.steer<0,"gamepad one")
	check(two.gas==0 and two.drift and two.jump and two.steer>0,"gamepad two")
	pads.assign_party(4,[10,11,12,13])
	for id in [12,13]:
		var button = InputEventJoypadButton.new()
		button.device = id
		button.button_index = JOY_BUTTON_Y if id==12 else JOY_BUTTON_A
		button.pressed = true
		Input.parse_input_event(button)
	var trigger = InputEventJoypadMotion.new()
	trigger.device = 12
	trigger.axis = JOY_AXIS_TRIGGER_LEFT
	trigger.axis_value = 0.9
	Input.parse_input_event(trigger)
	Input.flush_buffered_events()
	check(pads.sample(2).look and pads.sample(2).fire and not pads.sample(2).brake,"P3 rear item")
	check(pads.sample(3).brake==1 and not pads.sample(3).fire,"P4 brakes independently")
	var tap = InputEventJoypadButton.new()
	tap.device = 13
	tap.button_index = JOY_BUTTON_RIGHT_SHOULDER
	tap.pressed = true
	pads.capture_pad(tap)
	tap.pressed = false
	pads.capture_pad(tap)
	trigger.device = 13
	pads.capture_pad(trigger)
	trigger.axis_value = 0
	pads.capture_pad(trigger)
	var quick = pads.sample(3)
	check(quick.jump and quick.fire and not pads.sample(3).jump and not pads.sample(3).fire,"short reports captured once")
	pads.ids.assign([10,11,12,14])
	pads._on_joy_connection_changed(14,true)
	check(pads.pad(3)==14 and pads.pad(2)==12,"reconnect replaces missing device only")
	pads.ids.assign([10,11])
	pads.assign_party(1,[])
	pads.ids.erase(10)
	pads.single_to_p2 = true
	check(pads.pad(1)==11 and pads.pad(0)==-1,"single pad on P2")
	pads.single_to_p2 = false
	check(pads.pad(0)==11 and pads.pad(1)==-1,"single pad on P1")
	pads.free()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)

func _initialize() -> void:
	call_deferred("run")

func key(code, pressed: bool):
	var ev = InputEventKey.new()
	ev.keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func shift(location,pressed):
	var ev = InputEventKey.new()
	ev.keycode = KEY_SHIFT
	ev.location = location
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func duel_checks(game):
	var controls = game.controls
	key(KEY_SPACE,true)
	check(controls.sample(0).jump and not controls.sample(0).drift,"Space only jumps")
	key(KEY_SPACE,false)
	shift(KEY_LOCATION_LEFT,true)
	key(KEY_E,true)
	check(controls.sample(0).fire and not controls.sample(0).jump,"Shift and E cannot jump")
	key(KEY_E,false)
	check(controls.sample(0).drift and not controls.sample(1).drift,"left shift isolation")
	shift(KEY_LOCATION_RIGHT,true)
	check(controls.sample(0).drift and controls.sample(1).drift,"simultaneous shift")
	shift(KEY_LOCATION_LEFT,false)
	check(not controls.sample(0).drift and controls.sample(1).drift,"independent release")
	shift(KEY_LOCATION_RIGHT,false)
	var race = game.race
	var a = race.racers[0]
	var b = race.racers[1]
	race.clock = 2
	a.distance = 6
	b.distance = race.track.length-25
	a.x = -4
	b.x = 4
	a.item = "EVIL EYE"
	key(KEY_Q,true)
	key(KEY_E,true)
	race.tick(1.0/60)
	key(KEY_E,false)
	key(KEY_Q,false)
	check(race.weapons.size()==1 and race.weapons[0].direction==-1,"reverse launch")
	check(b.incoming and not a.incoming,"targeted warning")
	for i in 35:
		race.tick(1.0/60)
	check(b.spin>0 and not b.incoming,"reverse seeker hits across finish line then clears")
	a.item = "PANZERFAUST"
	race.fire(a)
	check(race.weapons.size()==1 and not race.weapons[0].homing,"Panzerfaust holds lane")
	a.item = "CHOCOLATE"
	race.fire(a)
	check(a.super_boost>3.9,"super turbo duration")
	a.x = 9.4
	b.x = 9.3
	b.distance = a.distance
	a.bump = 0.3
	race.traffic(1.0/60)
	var spacing = (a.dimensions+b.dimensions)*0.5
	check(absf(a.x-b.x)>=spacing.x-0.001 and a.x<=a.rail+0.001 and b.x<=b.rail+0.001,"separate at rail during cooldown")
	a.x = 0
	b.x = 0
	b.distance = a.distance-1.6
	race.traffic(1.0/60)
	race.view(0,true)
	check(a.distance-b.distance>=spacing.y-0.001,"rear collision spacing")
	check(game.cameras[0].cull_mask==0xfffff,"keep chasing kart visible")

func admin_checks(game):
	var previous = game.admin
	var admin = load("res://admin.gd").new()
	admin.path = OS.get_cache_dir().path_join("kart-test-%d.json"%OS.get_process_id())
	admin.load_names()
	game.admin = admin
	var pad = InputEventJoypadButton.new()
	pad.pressed = true
	pad.button_index = JOY_BUTTON_BACK
	game._input(pad)
	check(admin.active and game.controls.blocked,"controller opens admin")
	admin.save()
	pad.button_index = JOY_BUTTON_A
	game._input(pad)
	for letter in "YELLOW":
		var event = InputEventKey.new()
		event.pressed = true
		event.unicode = letter.unicode_at(0)
		event.keycode = event.unicode
		game._input(event)
	pad.button_index = JOY_BUTTON_START
	game._input(pad)
	admin.names.clear()
	admin.load_names()
	check(admin.display("MONSTER")=="YELLOW","power-up rename survives reload")
	pad.button_index = JOY_BUTTON_DPAD_LEFT
	game._input(pad)
	check(admin.page==admin.tracks,"track names page")
	pad.button_index = JOY_BUTTON_A
	game._input(pad)
	admin.buffer = "GOLDEN MILE"
	pad.button_index = JOY_BUTTON_START
	game._input(pad)
	admin.load_names()
	check(admin.track_name(admin.Circuit.ACTIVE[0])=="GOLDEN MILE","track rename survives reload")
	pad.button_index = JOY_BUTTON_DPAD_LEFT
	game._input(pad)
	check(admin.page==admin.vehicles,"vehicle names page")
	pad.button_index = JOY_BUTTON_A
	game._input(pad)
	admin.buffer = "SILVER BULLET"
	pad.button_index = JOY_BUTTON_START
	game._input(pad)
	admin.load_names()
	check(admin.vehicle_name(1)=="SILVER BULLET","vehicle rename survives reload")
	var wheel = InputEventMouseButton.new()
	wheel.pressed = true
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	for i in admin.vehicles.size():
		game._input(wheel)
	check(admin.first>0 and admin.first+admin.ROWS==admin.page.size(),"admin scrolls to last vehicle")
	pad.button_index = JOY_BUTTON_DPAD_RIGHT
	game._input(pad)
	check(admin.first==0 and admin.row==0,"page resets scroll")
	pad.button_index = JOY_BUTTON_B
	game._input(pad)
	check(not admin.active and not game.controls.blocked,"controller closes admin")
	DirAccess.remove_absolute(admin.path)
	game.admin = previous

func beach_checks(race):
	var beach = race.track.beach
	var soldiers = race.pickups.filter(func(box): return box.has("phase"))
	check(soldiers.size()==30 and race.pickups.size()<=64,"six landing waves fit LAN mask")
	if soldiers.is_empty():
		return
	var unit = soldiers[0]
	var clock = beach.PERIOD*31.0/60.0-unit.phase
	beach.march(unit,clock)
	check(absf(unit.p.y)<0.001 and unit.node.position.distance_to(race.track.center(unit.p.x))<0.01,"soldier crosses racing line")
	beach.march(unit,clock+4)
	check(unit.p.y>14,"soldier approaches bunker")
	beach.march(unit,clock+beach.until_wave(unit,clock)+0.1)
	check(unit.p.y< -29,"next wave starts at landing craft")
	# Meet the front soldier on the road, clear him in the air, then hit him.
	var driver = race.racers[0]
	race.clock = clock
	driver.distance = unit.p.x
	driver.x = 0.0
	driver.speed = 35.0
	driver.height = 2.0
	race.update_items(0.0)
	check(unit.node.visible and driver.vril==0,"jump clears a marching soldier")
	driver.height = 0.0
	race.update_items(0.0)
	check(not unit.node.visible and driver.vril==race.OBSTACLE_VRIL and is_equal_approx(driver.speed,32.2),"Beach crossing applies normal obstacle penalty and Vril")
	check(unit.mark!=null and unit.mark.get_aabb().get_center().distance_to(unit.node.position)<0.6,"Beach impact mark at crossing")
	race.update_items(0.0)
	check(driver.vril==race.OBSTACLE_VRIL,"no repeated reward")
	var wait = beach.until_wave(unit,clock)+0.01
	race.clock += wait
	race.update_items(wait)
	check(unit.node.visible and unit.mark==null and unit.p.y< -29,"destroyed soldier returns with next wave")
	for ramp in beach.ramps:
		var r = preload("res://racer.gd").new(0,true,null)
		r.x = ramp.y
		r.speed = 35
		r.distance = ramp.x-6.5
		r.air.step(r,1.0/60,race.track,false)
		check(is_equal_approx(r.height,beach.RISE/2),"wedge follows the driving surface")
		r.distance = ramp.x
		r.air.step(r,1.0/60,race.track,true)
		check(r.air.tricked and r.height>beach.RISE,"jump clears wedge lip")
		for i in 80:
			r.distance += r.speed/60
			r.air.step(r,1.0/60,race.track,false)
		check(not r.air.airborne and r.vril==35,"wedge landing pays once")
	for cut in beach.cuts:
		var seconds = 0.0
		for i in range(-65,65):
			var s = cut.x+i
			var x = 15*cut.y
			check(beach.width(s,cut.y)>10,"open inside lane")
			seconds += 1.0/(35*beach.advance_scale(s,x))
		print("Beach inside lane at 35 m/s saves %.2f seconds over 130 m"%(130.0/35-seconds))
		check(seconds<130.0/35-0.7,"inside cut saves time")

func moving_target_checks(race):
	var targets = race.pickups.filter(func(box): return box.has("phase"))
	check(not targets.is_empty(),"moving obstacles on "+race.track.NAMES[race.track.id])
	if targets.is_empty():
		return
	var target = targets[0]
	var track = race.track
	if track.mall:
		check(target.node.get_child(0).mesh==track.mall.walkers[0].pivot.get_child(0).mesh,"shopper obstacle")
	elif track.mammoth_mesh:
		check(target.node.mesh==track.mammoth_mesh,"mammoth obstacle")
	else:
		var group = track.spectator_groups[0]
		check(target.node.multimesh.mesh==group.multimesh.mesh and target.node.material_override==group.material_override,"crowd obstacle matches stands")
	check(target.mark==null,"no road mark before impact")
	var driver = race.racers[0]
	driver.distance = target.p.x
	driver.speed = 20
	driver.x = 0
	race.clock = PI*0.5/target.rate
	race.update_items(0.01)
	check(target.p.y>7 and target.node.visible,"moving target missed at former position")
	race.clock *= 3
	race.update_items(0.01)
	check(target.p.y < -7 and target.node.position.is_equal_approx(race.track.at(target.p.x,target.p.y)),"target crosses road with its hitbox")
	driver.x = target.p.y
	race.update_items(0.01)
	check(driver.vril==20 and not target.node.visible,"moving target hit and reward")
	check(target.mark!=null and target.mark.get_aabb().get_center().distance_to(target.node.position)<0.6,"road mark at impact")
	driver.speed = 0
	race.clock += 6
	race.update_items(6)
	check(target.node.visible and target.mark==null and driver.vril==20,"target respawn")

func run() -> void:
	test_controllers()
	var packed: PackedScene = load("res://main.tscn")
	var game = packed.instantiate()
	root.add_child(game)
	game.sound.enabled = false
	game.set_physics_process(false)
	await process_frame
	admin_checks(game)
	check(game.courses.keys() == game.Circuit.ACTIVE, "active courses")

	# Build each course and exercise the real race camera at representative turns.
	game.setup(1)
	game.cursor = 2
	for expected in [game.Circuit.FIUME,game.Circuit.HYPERBOREA,game.Circuit.WARSAW,game.Circuit.MALL,game.Circuit.BEACH,game.Circuit.MONTANA,game.Circuit.CASINO,game.Circuit.CITY,game.Circuit.AGARTHA,game.Circuit.PRISON]:
		game.adjust(1)
		check(game.course==expected,"track selection excludes archived routes")
	game.adjust(-1)
	check(game.course==game.Circuit.ACTIVE.back(),"reverse track wrap")
	for i in game.Circuit.ACTIVE:
		game.course = i
		game.change_track()
		game.mode = 0
		game.laps = 1
		game.begin(false)
		if i==game.Circuit.AGARTHA:
			check(game.race.laps==1 and game.track.finish_distance<game.track.length,"three stages in one run")
			check(game.race.pickups.size()==game.track.boxes.size()+14,"tunnel ice obstacles")
		if i==game.Circuit.MONTANA:
			check(game.race.pickups.size()>game.track.boxes.size(),"Montana has robot obstacles")
			var parcel = game.race.weapon_model(false,false)
			check(parcel.get_aabb().size.y>1.0,"Montana mine uses parcel model")
			parcel.queue_free()
		if i==game.Circuit.BEACH:
			beach_checks(game.race)
		if i==game.Circuit.FIUME:
			check(game.race.pickups.size()==game.track.boxes.size(),"Fiume has no obstacles")
		if i==game.Circuit.HYPERBOREA:
			check(game.track.find_children("*","Label3D",true,false).is_empty(),"no text above Hyperborea")
			for pad in game.track.pads:
				check(pad.x>=0 and pad.x<game.track.length,"boost pad lies on lap")
			for j in game.track.points.size():
				var road = game.track
				check(absf(road.bend(j*road.step))<0.028,"continuous turns at %d"%j)
		check(game.race.racers.size() == 8, "course %d did not start solo field" % i)
		for k in range(0, game.track.points.size(), maxi(1, int(game.track.points.size() / 8))):
			var s = k * game.track.step
			var pose = game.track.pose(s)
			check(pose.origin.is_finite() and pose.basis.z.is_finite(), "course %d has invalid pose at %d" % [i, k])
			game.race.racers[0].distance = s
			game.race.view(0.016)
			check(game.cameras[0].global_transform.origin.is_finite(), "course %d camera invalid at %d" % [i, k])
		game.race.free()
		game.race = null

	# Drift release should convert charge into boost.
	var Racer = load("res://racer.gd")
	var r = Racer.new(0, true, null)
	r.speed = 20
	r.drive(0.1, {"steer":1.0,"gas":1.0,"brake":0.0,"drift":true,"fire":false,"reset":false,"look":false}, game.track, true, 37.0)
	check(r.slide != 0 and r.charge > 0, "drift failed to engage")
	for j in 8:
		r.drive(0.1, {"steer":1.0,"gas":1.0,"brake":0.0,"drift":true,"fire":false,"reset":false,"look":false}, game.track, true, 37.0)
	r.drive(0.016, {"steer":0.0,"gas":1.0,"brake":0.0,"drift":false,"fire":false,"reset":false,"look":false}, game.track, true, 37.0)
	check(r.boost > 0 and r.vril==0, "mini-turbo without Vril")
	# This drive-only fixture skips update(), where the entry hop lands.
	r.air.reset(r)
	r.boost = 0
	var held = {"steer":1.0,"gas":1.0,"brake":0.0,"drift":true,"reset":false,"look":false}
	for j in 35:
		r.drive(0.1,held,game.track,true,37.0)
		if j in [5,12,20]:
			check(r.drift_tier()==[5,12,20].find(j)+1,"drift spark tier")
	check(r.slide!=0 and r.charge==r.TIERS[2] and r.boost==0,"fully charged drift holds indefinitely")
	r.hit(1)
	r.drive(0.016,held,game.track,true,37.0)
	check(r.drift_tier()==3 and r.slide!=0,"spin preserves held charge")
	held.drift = false
	r.drive(0.016,held,game.track,true,37.0)
	check(r.slide==0 and r.charge==0 and r.boost==r.BURSTS[3],"release spends max drift once")

	# Two human racers, item collection/use path, and split camera.
	# Keep the collision fixture independent of saved kart choices.
	game.vehicles = [1,1]
	game.course = game.Circuit.HYPERBOREA
	game.mode = 3
	game.setup(2)
	game.laps = 1
	for course in [game.Circuit.PRISON,game.Circuit.MALL,game.Circuit.WARSAW,game.Circuit.HYPERBOREA]:
		game.course = course
		game.begin(false)
		moving_target_checks(game.race)
	game.begin(false)
	duel_checks(game)
	game.begin(false)
	check(game.race.racers.size() == 2 and game.screens[1].visible, "duel did not create split screen")
	var race = game.race
	var human = race.racers[0]
	key(KEY_W,true)
	key(KEY_UP,true)
	key(KEY_A,true)
	key(KEY_RIGHT,true)
	for j in 87:
		race.tick(0.05)
	check(human.speed>0 and race.racers[1].speed>0, "both throttle inputs should work")
	check(human.steer < 0 and race.racers[1].steer > 0, "independent opposing steering")
	for code in [KEY_W,KEY_UP,KEY_A,KEY_RIGHT]:
		key(code,false)
	var pad_event = InputEventJoypadButton.new()
	pad_event.pressed = true
	pad_event.button_index = JOY_BUTTON_START
	game._input(pad_event)
	check(game.state=="pause","start should pause")
	game._input(pad_event)
	check(game.state=="race","start should resume")
	# The ground effect belongs to boost items and Vril, not pads.
	human.glow_time = 0
	human.turbo(1.16,"TURBO STRIP")
	check(human.glow_time==0,"pad should not trigger rainbow")
	for source in ["MONSTER","CHOCOLATE","VRIL BOOST"]:
		human.turbo(2.35,source)
		human.model.animate(0.1,human,race.clock)
		check(human.model.glow_alpha>0 and human.model.glow_alpha<1,"boost fade in")
		var scale_before = human.model.glow.scale.x
		human.model.animate(0.1,human,race.clock)
		check(human.model.glow.scale.x!=scale_before,"boost pulse")
		human.glow_time = 0
		human.model.animate(0.1,human,race.clock)
		check(human.model.glow.visible,"boost fades gradually")
		human.model.animate(0.3,human,race.clock)
		check(not human.model.glow.visible,"boost fade out")
	for name in race.ITEMS.slice(0,10):
		human.super_boost = 0
		human.item_delay = 0
		human.item = name
		race.fire(human)
		check(human.item=="","failed to use "+name)
		if name=="PULSE":
			check(not race.pulses.is_empty(),"pulse starts a visible wave")
		if name=="SHIELD":
			human.model.animate(0.016,human,race.clock)
			check(human.model.shield.visible and human.model.shield.mesh is SphereMesh,"shield surrounds driver")
	race.tick(0.05)
	race.take(human)
	check(human.item != "", "item pickup did not grant an item")
	human.item_delay = 0
	race.fire(human)
	check(human.item == "" or human.boost > 0 or human.guard > 0 or race.weapons.size() > 0, "item use had no effect")
	race.view(0.016, true)
	check(game.cameras[1].global_transform.origin.is_finite(), "second split camera invalid")

	var target = race.racers[1]
	target.guard = 0
	target.spin = 0
	target.immune = 0
	target.x = human.x
	target.distance = human.distance-3
	target.speed = 25
	var slowed = {}
	for i in 2:
		race.emit_area(human,race.CLOUD,4.0,slowed)
		race.update_area(race.weapons.back())
	check(is_equal_approx(target.speed,18.0) and target.spin==0 and target.immune==0,"gas slows once without stun")
	race.emit_area(human,race.FLAME,2.4)
	var flame = race.weapons.back()
	target.distance = human.distance+22.1
	race.update_area(flame)
	check(target.spin==0,"flame exceeded range")
	target.distance = human.distance+21.9
	race.update_area(flame)
	check(target.spin>0,"flame missed extended range")

	race.clock += race.PULSE_DURATION+0.1
	race.update_pulses()
	check(race.pulses.is_empty(),"pulse wave expires")

	# Simulate one lap to completion with autopilot, then check results transition.
	game.mode = 2
	game.humans = 1
	game.course = game.Circuit.HYPERBOREA
	game.laps = 1
	game.begin(false)
	game.race.racers[0].human = false
	for j in 12000:
		game.race.tick(0.05)
		# Switch back before a boosted AI tick can cross the line as a CPU.
		if game.race.racers[0].distance >= game.track.length - 10.0:
			game.race.racers[0].human = true
			game.race.racers[0].distance = game.track.length + 1.0
			game.race.tick(0.05)
			break
	check(game.race.racers[0].finished >= 0, "autopilot racer did not finish one lap")
	for j in 50:
		game.race.tick(0.05)
		if game.race.ended:
			break
	check(game.race.ended, "race did not reach ended state")
	game.mode = 0 # Avoid time-trial record persistence in results().
	game.results()
	check(game.state == "results", "results transition failed")
	check(game.podium.actors.size()==1 and game.podium.cables.is_empty(),"solo podium")

	# Finish a full cup with two simultaneous throttle inputs.
	game.mode = 1
	game.points = [0,0,0,0,0,0,0,0]
	game.setup(2)
	game.begin(false)
	game.speed_class = 1
	for round_index in game.Circuit.ACTIVE.size():
		check(game.tour_round==round_index and game.course==game.Circuit.ACTIVE[round_index],"cup course order")
		key(KEY_W,true)
		key(KEY_UP,true)
		game.race.rng.seed = 993+round_index
		for j in 3200:
			game.race.tick(0.05)
			if game.race.ended:
				break
		key(KEY_W,false)
		key(KEY_UP,false)
		check(game.race.ended,"race timeout on %d"%round_index)
		check(game.race.racers[0].finished>0 and game.race.racers[1].finished>0,"two finishes expected")
		game.results()
		var stage = game.podium
		check(stage.actors.size()==3 and stage.cables.size()==2,"top three and suspension ropes")
		var feet = stage.actors[0].position.y
		stage._process(stage.jump_at+0.465)
		check(stage.actors[0].position.y>feet+1.0,"podium trick clears platform")
		stage._process(0.465)
		check(is_equal_approx(stage.actors[0].position.y,feet),"podium winner lands")
		for j in stage.cables.size():
			var rope = stage.cables[j]
			check(rope.position.x==stage.actors[j+1].position.x and rope.basis.y.normalized().is_equal_approx(Vector3.UP),"centered vertical rope")
			check((rope.transform*(Vector3.UP*0.5)).y>8,"ropes reach above podium")
		check(game.points.reduce(func(a,b):return a+b)==43*(round_index+1),"cup points")
		print("Round %d: %.2fs / %.2fs. Places %d, %d"%[round_index+1,game.race.racers[0].finished,game.race.racers[1].finished,game.race.racers[0].place,game.race.racers[1].place])
		if round_index<game.Circuit.ACTIVE.size()-1:
			game.results_time = game.t-1
			pad_event.button_index = JOY_BUTTON_A
			game._input(pad_event)
	game.free()
	await process_frame
	if failures.is_empty():
		print("SMOKE PASS")
	else:
		printerr("SMOKE FAIL: %d issue(s)" % failures.size())
	quit(0 if failures.is_empty() else 1)
