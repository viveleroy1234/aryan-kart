extends Node3D
const Racer = preload("res://racer.gd")
const Kart = preload("res://kart.gd")
const Geo = preload("res://geometry.gd")
const ITEMS = ["MONSTER","EVIL EYE","MINE","SHIELD","PULSE","PANZERFAUST","CHOCOLATE","GAS","FLAMETHROWER","COIN","MYSTERY BOX","BOMB","CASINO CHIP"]
const REVEAL_TIME = 0.86
const CASINO_POOL = ["MONSTER","EVIL EYE","MINE","SHIELD","PULSE","PANZERFAUST","CHOCOLATE","GAS","FLAMETHROWER","COIN","BOMB","CASINO CHIP"]
const OBSTACLE_VRIL = 20
const CLOUD = 1
const FLAME = 2
const FLAME_RANGE = 22.0
const PULSE_RANGE = 25.0
const PULSE_DURATION = 0.82
var pulses = []
var trails = {}
const SCORE = [12,9,7,5,4,3,2,1]
const SPEED = [31.0,37.0,43.0]
var lan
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
var weapon_id := 0
var cameras = []
var inventory = []
var lifts = [0.0,0.0,0.0,0.0]
var clock := -3.4
var first_finish := -1.0
var ended := false
var trial: bool
var rng = RandomNumberGenerator.new()

func start(game):
	lan = game.lan
	track = game.track
	sound = game.sound
	controls = game.controls
	humans = game.humans
	controls.solo = humans==1
	laps = 1 if track.id==track.AGARTHA else game.laps
	limit = SPEED[game.speed_class]
	assist = game.assist
	trial = game.mode == 2
	count = humans if game.mode in [2,3] else 8
	if lan.playing:
		count = lan.grid.size()
	cameras = game.cameras
	for i in humans:
		var slot = preload("res://inventory.gd").new()
		add_child(slot)
		inventory.append(slot)
	var ids = []
	for j in (0 if lan.playing else humans):
		ids.append(game.paint[j])
	for id in 8:
		if id not in ids:
			ids.append(id)
	var cast = range(Kart.Cast.COUNT)
	for j in (0 if lan.playing else humans):
		if not game.profiles[j].custom:
			cast.erase(game.stock[j])
	for i in count:
		var kart = Kart.new()
		add_child(kart)
		if lan.playing:
			var profile = lan.members[lan.grid[i]].profile
			kart.build(profile.kart_color,profile,lan.members[lan.grid[i]].vehicle,profile.stock,profile.portrait)
		else:
			var choice = game.vehicles[i] if i<humans else 1+(i+game.course)%(game.Vehicles.MODELS.size()-1)
			var stock = game.stock[i] if i<humans else cast[(i-humans)%cast.size()]
			kart.build(ids[i],game.profiles[i] if i<humans else null,choice,stock,game.admin.faces.get(stock))
		var r = Racer.new(i,i<humans,kart)
		if count==8 and not lan.playing:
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
		if track.id not in [track.FIUME,track.CASINO]:
			make_targets()
	view(0.0,true)

func make_targets():
	if track.id==track.AGARTHA:
		for i in 14:
			var d = track.finish_distance*(1+(i+0.6)/14.0)/3
			var x = [-4,1,5,-2,3,-5,0][i%7]
			var spike = track.Agartha.spike(self)
			spike.transform = track.pose(d,x)
			pickups.append({"node":spike,"p":Vector2(d,x),"cooldown":0.0,"phase":i*2.4,"mark":null})
		return
	if track.beach:
		track.beach.deploy(self)
		return
	# Share the 64-bit LAN visibility mask with item boxes.
	var total = mini(64-pickups.size(),clampi(roundi(track.length/145),6,16))
	if total<=0:
		return
	for i in total:
		var s = track.length*(i+0.5)/total
		for box in track.boxes:
			if absf(track.gap(s,box.x))<15:
				s = box.x+18
		var mesh = target_model(i)
		add_child(mesh)
		pickups.append({"node":mesh,"p":Vector2(s,0),"cooldown":0.0,"phase":i*2.4,"mark":null,
			"rate":0.78+0.09*(i%4),"origin":track.center(s),"right":track.right(s)})
		mesh.transform = track.pose(s).scaled_local(Vector3.ONE*1.14)
		move_target(pickups.back())

func target_model(i):
	if not track.city_guests.is_empty():
		return track.city_guests[i%track.city_guests.size()].duplicate()
	if track.id==track.MONTANA:
		return track.Montana.robot(i)
	if track.mall:
		# Duplicate the promenade rig, sharing its meshes and clothing.
		return track.mall.walkers[i%track.mall.walkers.size()].pivot.duplicate()
	if track.mammoth_mesh:
		var calf = MeshInstance3D.new()
		calf.mesh = track.mammoth_mesh
		calf.material_override = StandardMaterial3D.new()
		calf.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		calf.material_override.vertex_color_use_as_albedo = true
		calf.material_override.vertex_color_is_srgb = true
		calf.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
		calf.visibility_range_end = 185
		return calf
	var group = track.spectator_groups[i%track.spectator_groups.size()]
	var mesh = track.Prison.animated_crowd(group.multimesh.mesh,group.material_override,1)
	mesh.visibility_range_end = 185
	mesh.multimesh.set_instance_transform(0,Transform3D.IDENTITY)
	mesh.multimesh.set_instance_color(0,Color.WHITE)
	mesh.multimesh.set_instance_custom_data(0,Color(fposmod(i*0.618,1),fposmod(i*0.37,1),(i%4+0.5)/4,1))
	return mesh

func move_target(target):
	if track.id==track.AGARTHA:
		return
	if track.beach:
		track.beach.march(target,clock)
		return
	# Derive both hit position and rendering from the shared race clock.
	var offset = 8.0*sin(clock*target.rate+target.phase)
	target.p.y = offset
	target.node.position = target.origin+target.right*offset
	if track.id==track.MONTANA:
		target.node.position.y += 0.13*sin(clock*4+target.phase)
	if not track.city_guests.is_empty() or track.mall or track.mammoth_mesh:
		var direction = cos(clock*target.rate+target.phase)
		var heading = -1.53*clampf(direction*5,-1,1)
		var stride = clock*10+target.phase
		if track.mall:
			track.mall.Walker.animate(target.node,stride)
		var size = 1.14 if track.mall else (0.92 if not track.city_guests.is_empty() else 0.43)
		if not track.city_guests.is_empty():
			target.node.position.y += absf(sin(stride))*0.13
		target.node.basis = (track.pose(target.p.x).basis*Basis(Vector3.UP,heading)*Basis(Vector3.BACK,sin(stride)*0.035)).scaled(Vector3.ONE*size)

func set_pickup_visible(box,show_box):
	if box.node.visible==show_box:
		return
	box.node.visible = show_box
	if not box.has("phase"):
		return
	if show_box:
		box.mark.hide()
		box.mark.queue_free()
		box.mark = null
		return
	# Stamp the road at impact. The hidden target keeps moving independently.
	move_target(box)
	var nearest = 45.0
	for r in racers:
		if r.human:
			nearest = minf(nearest,absf(track.gap(r.distance,box.p.x)))
	sound.obstacle(nearest)
	var g = Geo.new()
	var center = box.node.position+Vector3.UP*0.065
	var last = Vector3.ZERO
	for i in 25:
		var angle = TAU*i/24
		var size = 0.88+0.19*sin(3*angle+box.phase)+0.15*cos(7*angle)
		var edge = track.at(box.p.x+sin(angle)*size*1.35,box.p.y+cos(angle)*size,0.065)
		if i:
			g.tri(center,last,edge,Color("31cce5") if track.id in [track.MONTANA,track.AGARTHA] else Color("ff1712"))
		last = edge
	box.mark = g.finish(self,110)

static func pickup_box(parent):
	var g = Geo.new()
	for normal in [Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT,Vector3.UP,Vector3.DOWN]:
		var up = Vector3.UP if normal.y==0 else Vector3.FORWARD
		var right = up.cross(normal)
		for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			g.vertices.append((normal+right*(2*uv.x-1)+up*(1-2*uv.y))*0.69)
			g.uv.append(uv)
			g.colors.append(Color.WHITE.darkened(0.09-0.09*normal.dot(Geo.SUN.normalized())))
	var proto = g.finish(parent,185)
	proto.material_override.albedo_texture = preload("res://power_box.png")
	return proto

func make_pickups():
	var proto = pickup_box(self)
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
	# Use absolute race distance across lap boundaries. Rank alone misses two-player gaps.
	var behind = maxf(0,order[0].distance-r.distance)
	var rank = float(r.place-1)/maxi(1,count-1)
	var comeback = 0.07+0.20*rank+0.45*smoothstep(12,105,behind)
	if track.id==track.CASINO:
		r.item = "MYSTERY BOX"
	elif rng.randf()<comeback:
		r.item = "CHOCOLATE" if rng.randf()<0.55 else "EVIL EYE"
	else:
		var pool = [2,3,0,2,3,1,7,8,9] if r.place==1 else [0,1,1,2,3,4,7,8,9]
		r.item = ITEMS[pool[rng.randi_range(0,pool.size()-1)]]
	r.item_delay = 0.12 if r.human or lan.playing else rng.randf_range(1.1,3.8)
	r.notice(r.item,0.67)
	fx(r,"item")

func strike(target,owner):
	if target.hit(1 if target.x>=owner.x else -1):
		fx(target,"hit")
		if owner.human:
			owner.notice("DIRECT HIT!")

func roll(r):
	var pool = CASINO_POOL.duplicate()
	if not racers.any(func(other):return other!=r and other.finished<0):
		pool.erase("CASINO CHIP")
	if r.super_boost>0:
		pool.erase("COIN")
	r.item = pool[rng.randi_range(0,pool.size()-1)]
	r.reveal = REVEAL_TIME

func swap_places(r):
	var options = racers.filter(func(other):return other!=r and other.finished<0)
	if options.is_empty():
		r.turbo(2.35,"MONSTER")
		return
	var other = options[rng.randi_range(0,options.size()-1)]
	for field in [&"distance",&"x",&"angle",&"lap",&"lap_start"]:
		var old = other.get(field)
		other.set(field,r.get(field))
		r.set(field,old)
	for kart in [r,other]:
		kart.swap_epoch = (kart.swap_epoch+1)%4
		kart.air.reset(kart)
		kart.push = 0
		kart.touching_rail = false
		kart.last_pad = -1
		kart.x = clampf(kart.x,-kart.rail,kart.rail)
		kart.model.transform = track.pose(kart.distance,kart.x)
		kart.flash = 0.19
		fx(kart,"item")

func explode(s,x):
	var geo = Geo.new()
	for i in 12:
		var rot = Basis(Vector3.UP,i*TAU/12)*Basis(Vector3.RIGHT,0.28+i%3*0.52)
		geo.tube(rot.y*0.97,0.45,0.02,1.9,Color("ff7321") if i%2 else Color("fff490"),5,rot)
	geo.ball(Vector3.ZERO,Vector3.ONE*0.94,Color("ffbb2a"))
	var burst = geo.finish(self)
	burst.position = track.at(s,x,0.82)
	burst.scale = Vector3.ONE*0.12
	var tween = burst.create_tween()
	tween.tween_property(burst,"scale",Vector3.ONE*1.48,0.11)
	tween.tween_property(burst,"scale",Vector3.ONE*0.01,0.23)
	tween.tween_callback(burst.queue_free)

func fire(r,automatic := false):
	if r.item == "" or r.reveal>0 or r.finished>=0 or (not automatic and (r.item_delay>0 or r.spin>0)):
		return
	if r.item=="COIN" and r.super_boost>0 and not automatic:
		return
	fx(r,"fire")
	match r.item:
		"MYSTERY BOX":
			roll(r)
			return
		"BOMB":
			r.guard = 0
			r.immune = 0
			r.hit(0)
			fx(r,"hit")
			explode(r.distance,r.x)
			if lan.playing and lan.host:
				lan.broadcast(["blast",lan.round_id,r.distance,r.x])
		"CASINO CHIP":
			swap_places(r)
		"COIN":
			r.gain_vril(2*OBSTACLE_VRIL)
		"MONSTER":
			r.turbo(2.35,"MONSTER")
		"CHOCOLATE":
			r.turbo(4.0,"CHOCOLATE")
			r.super_boost = 4.0
		"SHIELD":
			r.guard = 6.0
			r.notice("SHIELD UP")
		"PULSE":
			show_pulse(r.distance,r.x)
			if lan.playing and lan.host:
				lan.broadcast(["pulse",lan.round_id,r.distance,r.x])
			for other in racers:
				if other!=r and absf(track.gap(other.distance,r.distance))<PULSE_RANGE:
					strike(other,r)
			r.guard = 1.15
			r.turbo(0.65,"SHOCKWAVE")
		"GAS":
			trails[r] = {"left":5,"delay":0.0,"slowed":{}}
		"FLAMETHROWER":
			emit_area(r,FLAME,2.4)
		"EVIL EYE","PANZERFAUST","MINE":
			var rocket = r.item!="MINE"
			var homing = r.item=="EVIL EYE"
			var direction = -1 if r.rear else 1
			weapon_id = (weapon_id+1)%65536
			weapons.append({"uid":weapon_id,"rocket":rocket,"homing":homing,"direction":direction,"node":weapon_model(rocket,homing),"s":r.distance+(2.2*direction if rocket else -2.7),
				"x":r.x,"owner":r,"ttl":5.0 if rocket else 28.0})
	r.item = ""

func show_pulse(s,x):
	# A fixed origin and track-relative UVs keep the wave on banked turns.
	var mesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(-25,26):
		var offset = PULSE_RANGE*i/25.0
		for lane in [-10.0,10.0]:
			mesh.surface_set_uv(Vector2((lane-x)/PULSE_RANGE,offset/PULSE_RANGE))
			mesh.surface_add_vertex(track.at(s+offset,lane,0.12))
	mesh.surface_end()
	var wave = MeshInstance3D.new()
	wave.mesh = mesh
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://pulse.gdshader")
	wave.material_override = mat
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wave)
	pulses.append({"wave":wave,"start":clock})

func update_pulses():
	for i in range(pulses.size()-1,-1,-1):
		var effect = pulses[i]
		var progress = maxf(0,clock-effect.start)/PULSE_DURATION
		if progress>=1:
			effect.wave.queue_free()
			pulses.remove_at(i)
		else:
			effect.wave.material_override.set_shader_parameter("progress",progress)

func emit_area(r,kind,duration,slowed := {}):
	weapon_id = (weapon_id+1)%65536
	weapons.append({"uid":weapon_id,"rocket":false,"homing":false,"direction":1,
		"area":kind,"slowed":slowed,"node":weapon_model(false,false,kind),"s":r.distance-3.0,
		"x":r.x,"owner":r,"ttl":duration})

func update_area(w):
	var flame = w.area==FLAME
	if flame:
		w.s = w.owner.distance
		w.x = w.owner.x
	w.size = 1.0 if flame else clampf(minf((4.3-w.ttl)*2,w.ttl),0.01,1)
	if flame:
		draw_flame(w.node,w.s,w.x,w.size)
	else:
		w.node.transform = track.pose(w.s,w.x,0.88)
		w.node.scale = Vector3.ONE*w.size
	for r in racers:
		if r==w.owner or r.finished>=0:
			continue
		var d = track.gap(r.distance,w.s)
		var dx = absf(r.x-w.x)
		if flame:
			if d>0 and d<FLAME_RANGE*w.size and dx<flame_width(d):
				strike(r,w.owner)
		elif absf(d)<3*w.size and dx<2.2*w.size:
			# One penalty across the whole trail, even if clouds overlap.
			if r.guard<=0 and r.immune<=0 and not w.slowed.has(r.slot):
				r.speed *= 0.72
				w.slowed[r.slot] = true

func flame_width(distance):
	return 0.85+distance*0.12

# Cross translucent strips along the course so corners follow the hit volume.
func draw_flame(node,s,x,size):
	var mesh: ImmediateMesh = node.mesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous = []
	for i in 13:
		var u = i/12.0
		var d = u*FLAME_RANGE*size
		var pose = track.pose(s+d,x,0.86+u*0.52)
		for j in 3:
			var direction = pose.basis.x*cos(j*PI/3)+pose.basis.y*sin(j*PI/3)*0.63
			var offset = direction*flame_width(d)*1.16
			var pair = [pose.origin-offset,pose.origin+offset]
			if i==0:
				previous.append(pair)
				continue
			for k in [0,1,2,2,1,3]:
				mesh.surface_set_uv(Vector2(u if k>=2 else u-1.0/12,k%2))
				mesh.surface_set_uv2(Vector2(j*7,0))
				mesh.surface_add_vertex(pair[k%2] if k>=2 else previous[j][k%2])
			previous[j] = pair
	mesh.surface_end()

func weapon_model(rocket,homing,area=0):
	var g = Geo.new()
	if area==CLOUD:
		for i in 9:
			var p = Vector3(sin(i*2.4)*1.13,0.4*sin(i*1.7),cos(i*2.4)*1.65)
			g.ball(p,Vector3(1.16,0.88,1.42),Color(["719b33","aacc43","cae765"][i%3]),7,4)
		var cloud = g.finish(self)
		var mist = StandardMaterial3D.new()
		mist.vertex_color_use_as_albedo = true
		mist.vertex_color_is_srgb = true
		mist.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mist.albedo_color = Color(1,1,1,0.15)
		cloud.material_override = mist
		return cloud
	elif area==FLAME:
		var fire = MeshInstance3D.new()
		fire.mesh = ImmediateMesh.new()
		var material = ShaderMaterial.new()
		material.shader = preload("res://flame.gdshader")
		fire.material_override = material
		add_child(fire)
		return fire
	elif rocket and not homing:
		g.tube(Vector3(0,0,0.49),0.15,0.15,1.42,Color("797347"),9,Kart.PIPE)
		g.tube(Vector3(0,0,-0.24),0.48,0.16,0.64,Color("988451"),10,Kart.PIPE)
		g.tube(Vector3(0,0,-0.74),0.29,0.48,0.38,Color("c4aa69"),10,Kart.PIPE)
		g.tube(Vector3(0,0,-0.54),0.49,0.49,0.09,Color("40392a"),10,Kart.PIPE)
		g.tube(Vector3(0,0,1.56),0.2,0.01,0.8,Color("ffbc1c"),8,Kart.PIPE)
	elif rocket and homing:
		g.ball(Vector3.ZERO,Vector3(0.78,0.78,0.32),Color("173687"),16)
		for side in [-1,1]:
			g.tube(Vector3(0,0,side*0.27),0.56,0.56,0.14,Kart.WHITE,16,Kart.PIPE)
			g.tube(Vector3(0,0,side*0.35),0.38,0.38,0.04,Color("55cbfc"),14,Kart.PIPE)
			g.tube(Vector3(0,0,side*0.39),0.21,0.21,0.06,Color("10162c"),12,Kart.PIPE)
			g.ball(Vector3(-0.09,0.12,side*0.43),Vector3.ONE*0.07,Kart.WHITE)
	elif track.id==track.MONTANA:
		track.Montana.parcel(g)
	else:
		var olive = Color("888765")
		var rim = Color("b4af8b")
		var dark = Color("272834")
		g.tube(Vector3.DOWN*0.135,0.79,0.846,0.47,olive,24)
		g.tube(Vector3.UP*0.1,0.867,0.867,0.062,rim,24)
		g.tube(Vector3.UP*0.14,0.812,0.786,0.04,olive,24)
		g.tube(Vector3.UP*0.18,0.666,0.636,0.055,rim,24)
		g.tube(Vector3.UP*0.22,0.604,0.57,0.067,olive,24)
		g.tube(Vector3.UP*0.27,0.238,0.194,0.087,dark,10)
		g.tube(Vector3.UP*0.32,0.119,0.1,0.037,Color("717581"),8)
		g.ball(Vector3(0.31,0.267,-0.032),Vector3.ONE*0.048,Color("ff3434"))
		for j in 12:
			var rot = Basis(Vector3.UP,TAU*j/12)
			g.box(Vector3(-0.2,0.286,0.226)+rot.z*0.125,Vector3(0.077,0.033,0.035),dark,rot)
	return g.finish(self)

func update_items(dt):
	for box in pickups:
		if box.has("phase"):
			move_target(box)
		box.cooldown = maxf(0,box.cooldown-dt)
		set_pickup_visible(box,box.cooldown<=0)
		if box.cooldown>0:
			continue
		for r in racers:
			if box.has("phase"):
				if r.finished<0 and r.height<1.6 and r.speed>5 and absf(track.gap(r.distance,box.p.x))<1.36 and absf(r.x-box.p.y)<1.35:
					r.speed *= 0.92
					r.gain_vril(OBSTACLE_VRIL)
					box.cooldown = track.beach.until_wave(box,clock) if track.beach else 6.0
					set_pickup_visible(box,false)
					break
				continue
			if r.finished<0 and r.item=="" and absf(track.gap(r.distance,box.p.x)) < 1.36 and absf(r.x-box.p.y)<1.76:
				take(r)
				box.cooldown = 2.45
				box.node.hide()
				break
	for r in racers:
		r.incoming = false
	for r in trails.keys():
		var trail = trails[r]
		trail.delay -= dt
		if trail.delay<=0:
			emit_area(r,CLOUD,4.0,trail.slowed)
			trail.left -= 1
			trail.delay += 0.32
		if trail.left==0 or r.finished>=0:
			trails.erase(r)
	for i in range(weapons.size()-1,-1,-1):
		var w = weapons[i]
		w.ttl -= dt
		if w.has("area"):
			if w.ttl<=0:
				w.node.queue_free()
				weapons.remove_at(i)
			else:
				update_area(w)
			continue
		var target = null
		var old_s = w.s
		if w.homing:
			var near = 97.0
			var goal = w.x
			for r in racers:
				if r==w.owner or r.finished>=0:
					continue
				var d = track.gap(r.distance,w.s)*w.direction
				if d>0 and d<near:
					target = r
					goal = r.x
					near = d
			w.x = move_toward(w.x,goal,dt*22)
		if w.rocket:
			w.s += w.direction*(76 if w.homing else 70)*dt
		w.node.transform = track.pose(w.s,w.x,0.88 if w.rocket else 0.39)
		if w.rocket and w.direction<0:
			w.node.rotate_object_local(Vector3.UP,PI)
		for r in racers:
			if r==w.owner or r.finished>=0:
				continue
			var d = track.gap(r.distance,w.s)*w.direction
			var crossed = w.rocket and d<=0 and track.gap(r.distance-r.speed*dt,old_s)*w.direction>=0 and d>-12
			if r.height<(1.25 if w.rocket else 0.52) and (absf(d)<1.78 or crossed) and absf(r.x-w.x)<1.52:
				strike(r,w.owner)
				w.ttl = 0
				break
		if w.rocket and w.ttl>0:
			for i_player in (count if lan.playing else humans):
				var player = racers[i_player]
				var ahead = track.gap(player.distance,w.s)*w.direction
				if player!=w.owner and player.finished<0 and ahead>0 and ahead<56 and (player==target or absf(player.x-w.x)<2.2):
					player.incoming = true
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
		r.draft = minf(1.0,r.draft+dt) if drafting else maxf(0,r.draft-dt*1.6)

	# Resolve contact on every tick, including during impact cooldown.
	# Several passes propagate a correction through a packed group.
	for iteration in 5:
		var changed = false
		for i in count:
			for j in range(i+1,count):
				if separate(racers[i],racers[j]):
					changed = true
		if not changed:
			break
	for r in racers:
		r.model.transform = track.pose(r.distance,r.x)

func separate(a,b) -> bool:
	var gap = track.gap(b.distance,a.distance)
	var dx = b.x-a.x
	var size = (a.dimensions+b.dimensions)*0.5
	if absf(dx)>=size.x or absf(gap)>16 or absf(a.height-b.height)>1.65:
		return false
	# On a tight bend the inner lane covers less ground per path metre.
	var scale_s = clampf(1.0-track.bend(a.distance+gap*0.5)*0.5*(a.x+b.x),0.2,1.8)
	var overlap_s = size.y-absf(gap)*scale_s
	if overlap_s<=0:
		return false
	var side = 1 if dx>=0 else -1
	var rear = a if gap>=0 else b
	var front = b if gap>=0 else a
	var impact = a.bump<=0 and b.bump<=0
	if impact:
		if a.guard>0 or b.guard>0:
			strike(b,a) if a.guard>0 else strike(a,b)
		a.bump = 0.34
		b.bump = 0.34
	var overlap_x = size.x-absf(dx)
	if overlap_x<overlap_s:
		var left = a if side>0 else b
		var right = b if side>0 else a
		# Transfer all remaining separation to the free side at a rail.
		left.x = clampf(left.x-overlap_x*right.mass/(left.mass+right.mass),-left.boundary(track,left.distance,-1),right.boundary(track,right.distance,1)-size.x)
		right.x = left.x+size.x
		left.push = minf(left.push,-3.6/left.mass if impact else 0.0)
		right.push = maxf(right.push,3.6/right.mass if impact else 0.0)
	else:
		rear.distance -= overlap_s/scale_s
		rear.speed = minf(rear.speed,front.speed)
		if impact:
			a.push = -side*4.8/a.mass
			b.push = side*4.8/b.mass
	return true

func command(i):
	return lan.command(i) if lan.playing else controls.sample(i)

func tick(dt: float):
	if ended:
		return
	var drivers = count if lan.playing else humans
	var before = clock
	clock += dt
	if before<0:
		for i in drivers:
			var r = racers[i]
			if command(i).gas>0.6:
				if r.throttle_at < -4:
					r.throttle_at = clock
			else:
				r.throttle_at = -5
		if ceili(-before)!=ceili(-clock):
			sound.fx("go" if clock>=0 else "tick")
		if clock<0:
			return
		for i in drivers:
			var r = racers[i]
			if r.throttle_at > -1.05 and r.throttle_at < -0.07:
				r.turbo(1.38,"PERFECT START")
	var lead = racers[0].distance
	if humans==2:
		lead = maxf(lead,racers[1].distance)
	for r in racers:
		if track.id==track.AGARTHA and r.finished>=0 and r.distance>=track.finish_distance+24:
			r.speed = 0
			continue
		var boost_before = r.boost
		var charge_before = r.charge
		var flash_before = r.flash
		if (r.human or (lan.playing and not lan.dropped.has(lan.grid[r.slot]))) and r.finished<0:
			var cmd = command(r.slot)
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
		if r.distance>=track.finish_distance*r.lap and r.finished<0:
			r.best_lap = minf(r.best_lap,clock-r.lap_start)
			r.lap_start = clock
			if r.lap==laps:
				r.finished = clock
				r.rear = false
				if r.human or lan.playing:
					fx(r,"finish")
					if first_finish<0:
						first_finish = clock
			else:
				r.lap += 1
				fx(r,"lap")
				r.notice("FINAL LAP" if r.lap==laps else "LAP %d"%r.lap,1.65)
	# Resolve after every driver has moved, so both sides of a swap use the same tick.
	for r in racers:
		if r.reveal>0:
			r.reveal = maxf(0,r.reveal-dt)
			if r.reveal==0:
				if r.finished<0:
					fire(r,true)
				else:
					r.item = ""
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
		var last_finish = 0.0
		for i in drivers:
			last_finish = maxf(last_finish,racers[i].finished)
			if racers[i].finished<0:
				all_done = false
		if (all_done and clock-last_finish>1.9) or clock-first_finish>=35:
			ended = true

func view(dt: float,snap := false):
	if track.beach:
		track.beach.sky.update(clock)
	update_pulses()
	for r in racers:
		r.model.animate(dt,r,clock)
	for i in pickups.size():
		var box = pickups[i]
		if box.has("phase"):
			if clock<0 or snap or (lan.playing and not lan.host):
				move_target(box)
			continue
		box.node.rotation = Vector3(0.14*sin(clock*2.7),clock*1.8+i*0.65,0.30)
		box.node.position.y = box.y+sin(clock*3+i)*0.14
	for i in humans:
		var r = racers[i]
		inventory[i].update_slot(self,r)
		var camera = cameras[i]
		# Lift the view over nearby karts without toggling their visibility.
		var lift = 0.0
		for other in racers:
			var behind = track.gap(r.distance,other.distance)*(-1 if r.rear else 1)
			if behind>0 and behind<10:
				var weight = smoothstep(0.5,3.0,behind)*(1.0-smoothstep(7.0,10.0,behind))
				lift = maxf(lift,weight*(1.0-smoothstep(0.4,2.4,absf(other.x-r.x))))
		lifts[i] = lift if snap else move_toward(lifts[i],lift,dt*3.5)
		var split = humans==2 or (humans==3 and i==0)
		var back = 1.0 if not r.rear else -1.0
		# Frame the iron arch during the countdown, easing into chase view at GO.
		var intro = 1.0-smoothstep(-2.2,0.0,clock) if track.theme=="prison" else 0.0
		var offset = (8.6 if split else 7.3)+maxf(0.0,r.dimensions.y-3.32)*0.43
		var vehicle_lift = maxf(0.0,r.model.vehicle.seat.y-0.12) if r.model.vehicle else 0.0
		offset += intro*2.0
		var heading = r.visual_angle()*back
		var cam_x = clampf(r.x-heading*2.85,-r.boundary(track,r.distance,-1)-0.18,r.boundary(track,r.distance,1)+0.18)
		var aim = track.at(r.distance+back*6.0,r.x+heading*2.8,1.22 if split else 1.04)
		var kart_pos = track.at(r.distance,r.x,1.08)
		# Use the centreline chord for the chase direction at every lane
		# width. The inside lane shortens on bends, but the boom stays fixed.
		var follow_s = r.distance-back*offset
		var chord = track.center(follow_s)-track.center(r.distance)
		chord.y = 0
		var origin = kart_pos + chord.normalized()*offset + track.right(follow_s)*(cam_x-r.x)
		origin.y = track.center(follow_s).y + (3.85 if split else 3.64) + lifts[i]*1.65 + vehicle_lift*0.83
		origin.y += r.height*0.55
		aim.y += vehicle_lift*0.30-lifts[i]*0.75+r.height*0.4
		aim.y += intro*(1.9 if split else 1.2)
		var target_dir = (kart_pos-origin).normalized()
		var aim_dir = (aim-origin).normalized()
		var view_dir = Vector3(target_dir.x,aim_dir.y,target_dir.z).normalized()
		var target = Transform3D(Basis.looking_at(view_dir),origin)
		var target_fov = (44.0 if split else 62.0)+clampf(r.speed/limit,0,1)*4.0+(4.5 if r.boost>0 else 0.0)
		target_fov += intro*(10 if split else 4)
		if snap or camera.transform.basis.z.dot(target.basis.z)<0:
			camera.transform = target
			camera.fov = target_fov
		else:
			camera.position = origin
			camera.basis = camera.basis.slerp(target.basis,1.0-exp(-dt*18.0))
			camera.fov = lerpf(camera.fov,target_fov,1-exp(-dt*6))
		if not snap:
			sound.engine(i,r.speed,r.slide!=0,r.boost>0,split)
