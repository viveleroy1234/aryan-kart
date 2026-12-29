extends SubViewport

const Kart = preload("res://kart.gd")
const Geo = preload("res://geometry.gd")
const METAL = [Color("ffcc29"),Color("c4d5e8"),Color("ed8846")]
const DARK = Color("101a39")
const X = [0.0,-3.6,3.6]
const HEIGHT = [1.46,0.98,0.74]
var actors = []
var shadow
var cables = []
var elapsed = 0.0
var jump_at = 0.85
var trick = 0
var rng = RandomNumberGenerator.new()

func stage(i):
	var g = Geo.new()
	var h = HEIGHT[i]
	var c = METAL[i]
	g.frame.origin.x = X[i]
	g.box(Vector3(0,h/2,0),Vector3(3.43,h,2.1),DARK.lerp(c,0.24))
	g.box(Vector3(0,h-0.08,0),Vector3(3.57,0.16,2.22),c)
	g.box(Vector3(0,0.08,0),Vector3(3.55,0.16,2.22),c.darkened(0.35))
	for side in [-1,1]:
		for k in 4:
			g.box(Vector3(side*(0.68+k*0.25),h*0.5,1.065),Vector3(0.14,h*0.54,0.04),c.darkened(0.18),Basis(Vector3.BACK,-side*0.42))
	g.finish(self)
	if i==0:
		g.ball(Vector3.ZERO,Vector3(0.68,0.014,0.58),Color("956124"),16,4)
		shadow = g.finish(self)
		shadow.position.y = h+0.012

func custom_model(parent,profile,paint,tilt):
	var skin = Kart.Cast.edge_tone(profile.portrait,-1,profile.SKIN[profile.skin])
	var g = Geo.new()
	for side in [-1,1]:
		var x = 0.21*side
		g.tube(Vector3(x,0.61,0),0.15,0.2,0.9,DARK)
		g.ball(Vector3(x,0.15,-0.07),Vector3(0.19,0.15,0.27),paint)
		g.tube(Vector3(x*2,1.39,0),0.12,0.18,0.61,paint)
		g.ball(Vector3(x*2,1.07,-0.04),Vector3.ONE*0.15,skin)
	g.tube(Vector3(0,1.32,0),0.42,0.38,0.87,paint)
	g.tube(Vector3(0,1.78,0),0.26,0.25,0.24,skin)
	g.box(Vector3(0,1.37,-0.4),Vector3(0.05,0.72,0.04),Color.WHITE)
	g.finish(parent)
	Kart.custom_head(g,profile,paint,skin)
	var upper = g.finish(parent)
	if profile.portrait:
		Kart.Cast.fit_face(upper,profile.portrait,skin)
	Kart.Cast.tilt_head(upper,tilt,1.6)
	upper.position.y += 0.62

func harness(actor):
	var g = Geo.new()
	for side in [-1,1]:
		g.box(Vector3(side*0.25,1.47,-0.41),Vector3(0.11,0.74,0.065),DARK,Basis(Vector3.BACK,-side*0.32))
		g.box(Vector3(side*0.64,1.64,0.15),Vector3(0.65,0.12,0.2),METAL[0])
	g.box(Vector3(0,1.22,-0.44),Vector3(0.84,0.16,0.09),DARK)
	g.box(Vector3(0,1.22,-0.5),Vector3(0.22,0.18,0.05),METAL[0])
	g.finish(actor)
	for side in [-1,1]:
		g.tube(Vector3.ZERO,0.039,0.039,1.0,Color("ffca72"),7)
		for j in 35:
			g.tube(Vector3(0,j/35.0-0.49,0),0.041,0.041,0.009,Color("a25b28"),7)
		cables.append(g.finish(self))

func present(game):
	size = Vector2i(760,510)
	own_world_3d = true
	transparent_bg = true
	for i in mini(3,game.standings.size()):
		stage(i)
		var actor = Node3D.new()
		add_child(actor)
		actors.append(actor)
		var r = game.standings[i]
		var profile = game.profiles[r.slot] if r.human and r.slot<game.humans else null
		var face = game.admin.faces.get(r.model.stock)
		if game.lan.playing:
			profile = game.lan.members[game.lan.grid[r.slot]].profile
			face = profile.portrait
		var tilt = signf(X[i])*PI/4
		if profile and profile.custom:
			custom_model(actor,profile,Kart.PAINT[r.model.car_id],tilt)
		else:
			Kart.Cast.model(actor,r.model.stock,true,face,tilt)
		if i:
			harness(actor)
	var camera = Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8.0
	camera.position = Vector3(0,5.3,18)
	camera.look_at(Vector3(0,3.5,0))
	_process(0.0)

func _process(delta):
	elapsed += delta
	if actors.is_empty():
		return
	var t = elapsed-jump_at
	if t>1.08:
		jump_at = elapsed+rng.randf_range(1.7,3.8)
		trick = (trick+1)%3
		t = elapsed-jump_at
	var u = clampf(t/0.93,0,1)
	var lift = 4*u*(1-u)
	shadow.scale = Vector3.ONE*(1.0-0.44*lift)
	var turn = TAU*smoothstep(0.0,1.0,u)
	var spin = Basis([Vector3.UP,Vector3.RIGHT,Vector3.BACK][trick],turn)
	var squash = 0.0
	if t>=-0.16 and t<0:
		squash = sin(-t*PI/0.16)*0.13
	elif t>0.93:
		squash = sin((t-0.93)*PI/0.15)*0.12
	var pivot = Vector3.UP*1.65
	var winner = actors[0]
	winner.transform = Transform3D(spin*Basis(Vector3.UP,PI+0.12*sin(elapsed*2)),Vector3.UP*(HEIGHT[0]+lift*1.23)+pivot-spin*pivot)
	winner.scale = Vector3(1+squash*0.5,1-squash,1+squash*0.5)
	for i in range(1,actors.size()):
		var wave = sin(elapsed*(1.64+i*0.16)+i*2.7)
		var pos = Vector3(X[i]+0.24*wave,HEIGHT[i]+0.69+0.09*sin(2.5*elapsed+i),0)
		var actor = actors[i]
		actor.transform = Transform3D(Basis(Vector3.UP,PI).scaled(Vector3.ONE*0.92),pos)
		for j in 2:
			var side = j*2-1
			var start = actor.transform*Vector3(side*0.92,1.64,0.15)
			var end = Vector3(X[i]-side*1.38,8.3,-0.36)
			var cable = cables[(i-1)*2+j]
			cable.position = (start+end)*0.5
			cable.basis = Basis(Quaternion(Vector3.UP,(end-start).normalized())).scaled_local(Vector3(1,start.distance_to(end),1))
