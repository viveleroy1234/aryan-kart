extends Node3D
const Racer = preload("res://racer.gd")
const Kart = preload("res://kart.gd")
const Geo = preload("res://geometry.gd")
const ITEMS = ["TURBO","ROCKET","MINE","SHIELD","PULSE"]
const SCORE = [12,9,7,5,4,3,2,1]
const SPEED = [31.0,37.0,43.0]
var track
var sound
var controls
var humans: int
var count: int
var laps: int
var limit: float
var assist: bool
var racers = []
var order = []
var pickups = []
var weapons = []
var cameras = []
var clock := -3.4
var first_finish := -1.0
var ended := false
var trial: bool
var rng = RandomNumberGenerator.new()

func start(game):
	track = game.track
	sound = game.sound
	controls = game.controls
	humans = game.humans
	controls.solo = humans==1
	laps = game.laps
	limit = SPEED[game.speed_class]
	assist = game.assist
	trial = game.mode == 2
	count = humans if game.mode in [2,3] else 8
	cameras = game.cameras
	var ids = []
	for j in humans:
		ids.append(game.paint[j])
	for id in 8:
		if id not in ids:
			ids.append(id)
	for i in count:
		var kart = Kart.new()
		add_child(kart)
		kart.build(ids[i],game.profiles[i] if i<humans else null)
		for mesh in kart.find_children("*","MeshInstance3D",true,false):
			mesh.layers = 1 << (i+1)
		var r = Racer.new(i,i<humans,kart)
		if count==8:
			# Put the players together behind the front two rows.
			r.grid((i+4)%8)
		r.bot_skill = 0.815+0.017*(i%7)+game.speed_class*0.024
		if trial:
			r.x = 0
		racers.append(r)
		order.append(r)
		r.model.transform = track.pose(r.distance,r.x)
	order.sort_custom(func(a,b):return a.place<b.place)
	if not trial:
		make_pickups()
	view(0.0,true)

func make_pickups():
	var g = Geo.new()
	g.box(Vector3.ZERO,Vector3.ONE*1.38,Color.WHITE)
	for j in g.vertices.size():
		var vertex = g.vertices[j]
		g.colors[j] = Color.from_hsv(fposmod(vertex.x*0.21+vertex.y*0.35+vertex.z*0.61,1.0),0.91,1.0)
	for s in [-1,1]:
		for t in [-1,1]:
			for axis in 3:
				var p = Vector3(s,t,0)*0.68
				var size = Vector3(0.106,0.106,1.49)
				if axis == 1:
					p = Vector3(0,s,t)*0.68
					size = Vector3(1.49,0.106,0.106)
				elif axis == 2:
					p = Vector3(s,0,t)*0.68
					size = Vector3(0.106,1.49,0.106)
				g.box(p,size,Color("bffffb"))
	for i in 4:
		g.frame = Transform3D(Basis(Vector3.UP,i*PI/2),Vector3.ZERO)
		var mark = ["11110","10011","00011","00110","00100","00000","00100"]
		for row in mark.size():
			for col in 5:
				if mark[row][col]=="1":
					var pos = Vector3((col-2)*0.16,(3-row)*0.16,0.72)
					g.box(pos,Vector3(0.235,0.23,0.046),Color("171259"))
					g.box(pos+Vector3(0,0,0.03),Vector3(0.165,0.165,0.048),Color.WHITE)
	var proto = g.finish(self,185)
	for i in track.boxes.size():
		var p = track.boxes[i]
		var mesh = proto if i==0 else proto.duplicate()
		if i:
			add_child(mesh)
		mesh.position = track.at(p.x,p.y,1.13)
		pickups.append({"node":mesh,"p":p,"cooldown":0.0,"y":mesh.position.y})

func fx(r,key):
	if r.human:
		sound.fx(key,(-0.45 if r.slot==0 else 0.45) if humans==2 else 0.0)

func take(r):
	var list = [2,3,0,2,3,1] if r.place==1 else [0,1,1,2,3,4]
	if r.place > 4:
		list = [0,0,1,4,4,3]
	r.item = ITEMS[list[rng.randi_range(0,list.size()-1)]]
	r.item_delay = 0.12 if r.human else rng.randf_range(1.1,3.8)
	r.notice(r.item,0.67)
	fx(r,"item")

func strike(target,owner):
	if target.hit(1 if target.x>=owner.x else -1):
		fx(target,"hit")
		if owner.human:
			owner.notice("DIRECT HIT!")

func fire(r):
	if r.item == "" or r.item_delay>0 or r.spin>0:
		return
	fx(r,"fire")
	match r.item:
		"TURBO":
			r.turbo(2.35,"OVERDRIVE")
		"SHIELD":
			r.guard = 6.0
			r.notice("SHIELD UP")
		"PULSE":
			for other in racers:
				if other!=r and absf(track.gap(other.distance,r.distance))<25:
					strike(other,r)
			r.guard = 1.15
			r.turbo(0.65,"SHOCKWAVE")
		"ROCKET","MINE":
			var rocket = r.item=="ROCKET"
			var g = Geo.new()
			if rocket:
				g.tube(Vector3.ZERO,0.36,0.36,1.13,Color("fc464a"),9,Kart.PIPE)
				g.tube(Vector3(0,0,-0.83),0.01,0.36,0.58,Kart.WHITE,9,Kart.PIPE)
				g.tube(Vector3(0,0,1.02),0.32,0,0.93,Color("ffbc1c"),8,Kart.PIPE)
			else:
				g.tube(Vector3.ZERO,0.84,0.49,0.72,Color("e92c5a"))
				g.tube(Vector3(0,0.08,0),0.72,0.63,0.15,Color("ffe730"))
				g.ball(Vector3(0,0.42,0),Vector3.ONE*0.23,Color("fff6b8"))
			weapons.append({"rocket":rocket,"node":g.finish(self),"s":r.distance+(2.2 if rocket else -2.7),
				"x":r.x,"owner":r,"ttl":5.0 if rocket else 28.0})
	r.item = ""

func update_items(dt):
	for box in pickups:
		box.cooldown = maxf(0,box.cooldown-dt)
		box.node.visible = box.cooldown<=0
		if box.cooldown>0:
			continue
		for r in racers:
			if r.finished<0 and r.item=="" and absf(track.gap(r.distance,box.p.x)) < 1.36 and absf(r.x-box.p.y)<1.76:
				take(r)
				box.cooldown = 2.45
				box.node.hide()
				break
	for i in range(weapons.size()-1,-1,-1):
		var w = weapons[i]
		w.ttl -= dt
		if w.rocket:
			var near = 97.0
			var goal = w.x
			for r in racers:
				if r==w.owner or r.finished>=0:
					continue
				var d = track.gap(r.distance,w.s)
				if d>0 and d<near:
					goal = r.x
					near = d
			w.x = move_toward(w.x,goal,dt*19)
			w.s += 64*dt
		w.node.transform = track.pose(w.s,w.x,0.88 if w.rocket else 0.39)
		for r in racers:
			if r!=w.owner and r.finished<0 and absf(track.gap(r.distance,w.s))<1.78 and absf(r.x-w.x)<1.52:
				strike(r,w.owner)
				w.ttl = 0
				break
		if w.ttl<=0:
			w.node.queue_free()
			weapons.remove_at(i)

func traffic(dt):
	for i in count:
		var r = racers[i]
		if r.finished>=0:
			continue
		var drafting = false
		for j in count:
			if j==i or racers[j].finished>=0:
				continue
			var b = racers[j]
			var d = track.gap(b.distance,r.distance)
			var dx = b.x-r.x
			if d>2.6 and d<14 and absf(dx)<1.65 and r.speed>16:
				drafting = true
			if j>i and absf(d)<2.57 and absf(dx)<2.05 and r.bump<=0 and b.bump<=0:
				if r.guard>0 or b.guard>0:
					strike(b,r) if r.guard>0 else strike(r,b)
				var side = 1 if dx>=0 else -1
				r.push = -side*6.6
				b.push = side*6.6
				r.bump = 0.34
				b.bump = 0.34
				var behind = r if d>0 else b
				behind.speed *= 0.9
		r.draft = minf(1.0,r.draft+dt) if drafting else maxf(0,r.draft-dt*1.6)

func tick(dt: float):
	if ended:
		return
	var before = clock
	clock += dt
	if before<0:
		for i in humans:
			var r = racers[i]
			if controls.sample(i).gas>0.6:
				if r.throttle_at < -4:
					r.throttle_at = clock
			else:
				r.throttle_at = -5
		if ceili(-before)!=ceili(-clock):
			sound.fx("go" if clock>=0 else "tick")
		if clock<0:
			return
		for i in humans:
			var r = racers[i]
			if r.throttle_at > -1.05 and r.throttle_at < -0.07:
				r.turbo(1.38,"PERFECT START")
	var lead = racers[0].distance
	if humans==2:
		lead = maxf(lead,racers[1].distance)
	for r in racers:
		var boost_before = r.boost
		var charge_before = r.charge
		var flash_before = r.flash
		if r.human and r.finished<0:
			var cmd = controls.sample(r.slot)
			r.drive(dt,cmd,track,assist,limit)
			if cmd.fire and not r.was_fire:
				fire(r)
			r.was_fire = cmd.fire
		else:
			var catchup = clampf((lead-r.distance)*0.036,-3.0,3.5)
			r.autopilot(dt,track,limit,catchup,clock)
			if r.finished<0:
				fire(r)
		r.update(dt,track)
		if r.boost > boost_before:
			fx(r,"boost")
		if r.charge>0 and charge_before==0:
			fx(r,"skid")
		if r.flash>flash_before:
			fx(r,"hit")
		if r.distance>=track.length*r.lap and r.finished<0:
			r.best_lap = minf(r.best_lap,clock-r.lap_start)
			r.lap_start = clock
			if r.lap==laps:
				r.finished = clock
				r.rear = false
				if r.human:
					fx(r,"finish")
					if first_finish<0:
						first_finish = clock
			else:
				r.lap += 1
				fx(r,"lap")
				r.notice("FINAL LAP" if r.lap==laps else "LAP %d"%r.lap,1.65)
	traffic(dt)
	update_items(dt)
	order.sort_custom(func(a,b):
		if a.finished>=0 or b.finished>=0:
			return a.finished>=0 and (b.finished<0 or a.finished<b.finished)
		return a.distance>b.distance)
	for i in count:
		order[i].place = i+1
	if first_finish>=0:
		var all_done = true
		for i in humans:
			if racers[i].finished<0:
				all_done = false
		if (all_done and clock-maxf(racers[0].finished,racers[humans-1].finished)>1.9) or clock-first_finish>=35:
			ended = true

func view(dt: float,snap := false):
	for r in racers:
		r.model.animate(dt,r,clock)
	for i in pickups.size():
		var box = pickups[i]
		box.node.rotation = Vector3(0.14*sin(clock*2.7),clock*1.8+i*0.65,0.30)
		box.node.position.y = box.y+sin(clock*3+i)*0.14
	for i in humans:
		var r = racers[i]
		var camera = cameras[i]
		# A racer passing directly between a camera and its driver must
		# remain visible in the other player's view.
		for other in racers:
			var behind = track.gap(r.distance,other.distance)*(-1 if r.rear else 1)
			var overlaps = behind>1.3 and behind<9.5 and absf(other.x-r.x)<1.9
			camera.set_cull_mask_value(other.slot+2,not overlaps)
		var split = humans==2
		var back = 1.0 if not r.rear else -1.0
		var offset = 8.6 if split else 7.3
		var cam_x = clampf(r.x-r.angle*2.85*back,-9.6,9.6)
		var origin = track.at(r.distance-back*offset,cam_x,3.85 if split else 3.64)
		var aim = track.at(r.distance+back*6.0,r.x+r.angle*2.8*back,1.22 if split else 1.04)
		var kart_pos = track.at(r.distance,r.x,1.08)
		# Aim through the kart even on hairpins where a fixed arc distance
		# would put the camera almost on top of the inside rail.
		var from_kart = origin-kart_pos
		var flat = Vector3(from_kart.x,0,from_kart.z)
		if flat.length()<offset*0.83:
			var behind = track.pose(r.distance).basis.z*back
			origin = kart_pos + Vector3(behind.x,0,behind.z).normalized()*offset + Vector3.UP*from_kart.y
		var target_dir = (kart_pos-origin).normalized()
		var aim_dir = (aim-origin).normalized()
		var view_dir = Vector3(target_dir.x,aim_dir.y,target_dir.z).normalized()
		var target = Transform3D(Basis.looking_at(view_dir),origin)
		var target_fov = (44.0 if split else 62.0)+clampf(r.speed/limit,0,1)*4.0+(4.5 if r.boost>0 else 0.0)
		if snap or camera.transform.basis.z.dot(target.basis.z)<0:
			camera.transform = target
			camera.fov = target_fov
		else:
			camera.position = origin
			camera.basis = camera.basis.slerp(target.basis,1.0-exp(-dt*12.0))
			camera.fov = lerpf(camera.fov,target_fov,1-exp(-dt*6))
		if not snap:
			sound.engine(i,r.speed,r.slide!=0,r.boost>0,split)
