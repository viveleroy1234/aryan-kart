extends RefCounted

const Geo = preload("res://geometry.gd")
const Effects = preload("res://warsaw.gd")
const LANDINGS = [48,146,238,349,457,561]
const PERIOD = 16.0
const SAND = Color("ceb88f")
const STEEL = Color("485c5d")
const DARK = Color("263338")
const RUST = Color("824733")
const MOSS = Color("808359")
const WHITE = Color("fff0cb")
const CONCRETE = Color("85877a")
var track
var g = Geo.new()
var effects = Effects.new()
var sky = preload("res://beach_sky.gd").new()
var lips = []
var ridge
var cuts = []
var ramps = []
const RUN = 13.0
const RISE = 2.45
const EXTRA = 11.5

# The surf slalom leads into a climbing hook, two switchbacks and a dune bowl.
static func course():
	var path = Curve2D.new()
	path.bake_interval = 0.35
	for k in [[0,0,0,-1,25],[0,-78,0,-1,27],[21,-158,0,-1,32],
			[-3,-244,0,-1,32],[17,-340,0,-1,33],[-5,-440,0,-1,38],
			[9,-560,0,-1,38],[10,-610,0,-1,21],[74,-674,1,0,36],
			[164,-634,1,1,34],[247,-605,1,0,29],[299,-553,0,1,29],
			[247,-501,-1,0,29],[162,-501,-1,0,24],[111,-450,0,1,28],
			[179,-385,1,0,36],[284,-318,0,1,53],[228,-239,-1,0.6,30],
			[179,-160,0,1,43],[225,-49,0,1,38],[143,44,-1,0.3,36],
			[66,76,-1,0,30],[0,10,0,-1,5],[0,0,0,-1,3]]:
		var v = Vector2(k[2],k[3]).normalized()*k[4]
		path.add_point(Vector2(k[0],k[1]),-v,v)
	var length = path.get_baked_length()
	var count = roundi(length/2.5)
	var a = path.get_closest_offset(Vector2(164,-634))
	var b = path.get_closest_offset(Vector2(179,-385))
	var c = path.get_closest_offset(Vector2(179,-160))
	var points = []
	for i in count:
		var s = length*i/count
		var p = path.sample_baked(s)
		var y = 16*smoothstep(585,a,s)-11*smoothstep(a,a+130,s)
		y += 8*smoothstep(b-130,b,s)-12*smoothstep(b,b+167,s)
		y += 7*smoothstep(c-90,c,s)-8*smoothstep(c+40,length-135,s)
		points.append([p.x,y,p.y])
	var cuts = [Vector2(path.get_closest_offset(Vector2(299,-553)),1),
		Vector2(path.get_closest_offset(Vector2(111,-450)),-1)]
	return {"cuts":cuts,"points":points,"step":length/count,"bridges":[],"lips":[a,b],"ridge":c}

func setup(t,data):
	track = t
	effects.track = t
	effects.rng.seed = 61244
	lips = data.lips
	ridge = data.ridge
	cuts = data.cuts
	# Lip distance, lateral centre and half-width, shared with the wedge meshes.
	for lip in lips:
		ramps.append(Vector3(lip,0,10.5))
	for cut in cuts:
		ramps.append(Vector3(cut.x+30,cut.y*15.25,4.25))
	ramps.append(Vector3(323,-3.9,3.8))
	ramps.append(Vector3(t.length-178,3.9,3.8))
	for s in [92,292,510,lips[0]+75,lips[1]-85,lips[1]+143,ridge+72,t.length-110]:
		t.add_boxes(s)
	for p in [Vector2(184,3.8),Vector2(403,-3.8),Vector2(lips[0]-36,3.8),Vector2(lips[1]-39,-3.8),Vector2(ridge+18,3.8)]:
		t.pads.append(p)

# Flare the inside bank gradually so the exit guides racers onto the sand.
func width(s,side):
	for cut in cuts:
		if cut.y==side:
			return EXTRA*(1.0-smoothstep(69,118,absf(track.gap(s,cut.x))))
	return 0.0

func advance_scale(s,x):
	if absf(x)<=7.5 or width(s,signf(x))<=0:
		return 1.0
	# Inner arcs cover fewer physical metres for the same lap progress.
	var shortening = clampf(track.bend(s,9.0)*x,0.0,0.38)
	return 1.0/(1.0-shortening*smoothstep(7.5,13.0,absf(x)))

func crest(r,dt,pressed):
	for ramp in ramps:
		var d = track.gap(r.distance,ramp.x)
		if d< -RUN or d>6 or absf(r.x-ramp.y)>ramp.z:
			continue
		var pace = r.speed*cos(r.angle)*advance_scale(r.distance,r.x)
		var surface = RISE*minf(1,1.0+d/RUN)
		if r.air.airborne:
			# A rising wedge can catch a hop before it reaches the lip.
			if r.height>surface or r.air.can_trick:
				return
			r.air.reset()
		if d<0:
			r.height = surface
		if (d>=0 and d<pace*dt) or (pressed and d<0 and d>=-minf(2.5,pace*0.1)):
			r.height = RISE
			# Even a slow kart falls from the lip. Faster runs gain hang time.
			r.air.launch(r,clampf(r.speed*0.32,0,11.0))

func wedge(ramp):
	var lip = ramp.x
	var l = ramp.y-ramp.z
	var r = ramp.y+ramp.z
	for i in 13:
		var s = lip-RUN+i
		var h = 0.05+RISE*i/RUN
		var k = h+RISE/RUN
		g.quad(track.at(s,l,h),track.at(s,r,h),track.at(s+1,r,k),track.at(s+1,l,k),Color("ffe574") if i%4==0 else Color("934626"))
		for x in [l,r]:
			g.quad(track.at(s,x),track.at(s,x,h),track.at(s+1,x,k),track.at(s+1,x),DARK if i%2 else STEEL)
			var inner = lerpf(x,ramp.y,0.08)
			g.quad(track.at(s,x,h+0.02),track.at(s,inner,h+0.02),track.at(s+1,inner,k+0.02),track.at(s+1,x,k+0.02),WHITE)
	g.quad(track.at(lip,l),track.at(lip,r),track.at(lip,r,RISE+0.05),track.at(lip,l,RISE+0.05),DARK)
	g.finish(track,190)

func shore(i,side):
	var t = track
	var s = i*t.step
	var end = (i+1)%t.points.size()*t.step
	var edge = 10.74*side
	var e = edge+side*width(s,side)
	var f = edge+side*width(end,side)
	# UVs measure metres along and across the road, including the shortcut lanes.
	g.quad(t.at(s,0),t.at(s,e),t.at(end,f),t.at(end,0),SAND)
	var coords = [Vector2(0,s),Vector2(e,s),Vector2(f,s+t.step),Vector2(0,s+t.step)]
	var offset = g.uv.size()-6
	for j in [0,1,2,0,2,3]:
		g.uv[offset] = coords[j]
		offset += 1
	if e!=edge or f!=edge:
		if absf(e)>18 and i%5==0:
			for dir in [-1,1]:
				var p = t.at(s+2,side*15.6,0.09)
				var q = t.at(s,side*15.6+dir*2.7,0.09)
				var v = t.center(s+1.25)-t.center(s)
				t.g.quad(p,q,q+v,p+v,Color("3b735e"))
	var gap = false
	for base in LANDINGS:
		if absf(s-base)<8:
			gap = true
	if not gap:
		var tint = Color("b89563") if i%2 else Color("d7b984")
		t.g.tile(t.at(s,e,-0.12),t.at(s,e,0.54),t.at(end,f,0.54),t.at(end,f,-0.12),tint,t.Tiles.BRICK,0,1)
		t.g.quad(t.at(s,e,0.54),t.at(s,e+side*0.64,0.54),t.at(end,f+side*0.64,0.54),t.at(end,f,0.54),Color("d4bd91"))
	# Adjacent strips share their end profile, including the lap seam.
	var a = bank(s,side)
	var b = bank((i+1)%t.points.size()*t.step,side)
	for j in 3:
		t.g.quad(a[j],a[j+1],b[j+1],b[j],[SAND,Color("ad9b74"),MOSS][j])

func bank(s,side):
	var coast = 1.0-smoothstep(580,642,s)+smoothstep(track.length-69,track.length-14,s)
	var h = 2.8+2.35*sin(s*0.036+side)+0.4*cos(s*0.21)
	var extra = width(s,side)
	var a = track.at(s,side*(16+extra),0.1)
	var b = track.at(s,side*(23+extra),h)
	var c = track.at(s,side*(32+extra),-track.center(s).y-4.1)
	if side<0:
		a = a.lerp(track.at(s,-22,-0.30),coast)
		b = b.lerp(track.at(s,-34,-1.55),coast)
		c = c.lerp(track.at(s,-39,-4.1),coast)
	else:
		a = a.lerp(track.at(s,32,0.0),coast)
		b = b.lerp(track.at(s,41,5.5),coast)
		c = c.lerp(track.at(s,51,-4.1),coast)
	return [track.at(s,side*(10.74+extra),-0.04),a,b,c]

func build():
	var sand = g.finish(track)
	sand.material_override = ShaderMaterial.new()
	sand.material_override.shader = preload("res://sand.gdshader")
	var sea = MeshInstance3D.new()
	sea.mesh = PlaneMesh.new()
	sea.mesh.size = Vector2(700,1500)
	sea.position = Vector3(-350,-0.72,-324)
	sea.material_override = ShaderMaterial.new()
	sea.material_override.shader = preload("res://surf.gdshader")
	track.add_child(sea)
	# Keep the foamy surf aligned with the winding beach, even inside coves.
	for i in range(-10,238):
		var s = i*track.step
		g.quad(track.at(s,-25,-0.68),track.at(s+track.step,-25,-0.68),
			track.at(s+track.step,-51,-0.68),track.at(s,-51,-0.68),WHITE)
	var shallows = g.finish(track)
	shallows.material_override = sea.material_override
	for i in LANDINGS.size():
		var s = LANDINGS[i]
		var along = track.right(s)
		g.frame = Transform3D(Basis.looking_at(along),track.at(s,-37,-0.67))
		craft(i)
		g.finish(track,220)
		g.frame = Transform3D(Basis.looking_at(-along),track.at(s,33))
		bunker()
		var wall = g.finish(track,225)
		if i%2==0:
			effects.fire(wall,track.at(s+6,27,0.45))
	# Offshore silhouettes, broken barricades and shell craters.
	for i in 12:
		g.frame = Transform3D(Basis(Vector3.UP,-1.55+sin(i)*0.46),Vector3(-92-36*sin(i*8),-0.7,-i*52))
		craft(i)
		var hull = g.finish(track,220)
		if i%4==1:
			effects.fire(hull,g.frame.origin+Vector3.UP)
	for i in 50:
		var s = i*12.0
		var clear = true
		for base in LANDINGS:
			if absf(s-base)<10:
				clear = false
		if not clear:
			continue
		g.frame = track.pose(s,-14-6*absf(sin(i*3.6)),-0.2)
		hedgehog(i)
		if i%3==0:
			g.frame = track.pose(s+3,-24,-0.5)
			hedgehog(i+1)
		g.frame = track.pose(s,18+3*sin(i),0)
		g.ball(Vector3.ZERO,Vector3(4,0.31,3.1),Color("645746"),10,4)
		g.tube(Vector3(0,0.33,0),2.25,2.1,0.12,DARK,10)
		var prop = g.finish(track,178)
		if i%7==0:
			effects.fire(prop,g.frame.origin)
	for i in range(0,track.points.size(),6):
		var s = i*track.step
		for side in [-1,1]:
			if s<600:
				continue
			g.frame = track.pose(s,side*(14+width(s,side)))
			if i%30==0:
				hedgehog(i)
			else:
				for j in 5:
					var v = Vector3(sin(j)*1.3,0.45,j*0.56)
					g.tube(v,0.43,0.02,1.4+j*0.14,MOSS,4,Basis(Vector3.BACK,sin(i+j)*0.5))
		if i%60==0 and g.vertices.size():
			g.finish(track,155)
	if g.vertices.size():
		g.finish(track,155)
	for i in 8:
		var s = 685+i*149
		var side = -1 if i%2 else 1
		g.frame = track.pose(s,side*(22+width(s,side)),1).rotated_local(Vector3.UP,side*1.35)
		bunker()
		var fort = g.finish(track,195)
		if i%2:
			effects.fire(fort,track.at(s,-17,1.2))
	sky.build(track)
	for point in [lips[0]-28,lips[1]+52,ridge+80]:
		g.frame = track.pose(point,24,2.4)
		watchtower()
		g.finish(track,200)
	for lip in lips:
		for side in [-1,1]:
			g.frame = track.pose(lip,side*11)
			g.tube(Vector3(0,2.5,0),0.15,0.11,5.1,DARK,6)
			for j in 3:
				g.box(Vector3(side*1.1,4.84-0.48*j,0),Vector3(2.2,0.48,0.12),DARK if j==1 else Color("ffc44c"))
		g.finish(track,200)
	g.frame = Transform3D.IDENTITY
	for ramp in ramps:
		wedge(ramp)
	for cut in cuts:
		for j in range(-100,101,20):
			var s = cut.x+j
			g.frame = track.pose(s,cut.y*(11+width(s,cut.y)))
			g.tube(Vector3(0,1.5,0),0.11,0.11,3.0,DARK,5)
			g.box(Vector3(0,2.52,0),Vector3(0.94,1.06,0.16),Color("26d59e"))
			g.box(Vector3(0,2.52,0),Vector3(0.58,0.28,0.19),WHITE)
		g.finish(track,170)
	g.frame = track.pose(0)
	for side in [-1,1]:
		g.box(Vector3(side*11,3.7,0),Vector3(0.6,7.6,0.6),DARK)
		for j in 4:
			g.box(Vector3(side*11,1+j*1.6,0),Vector3(0.63,0.66,0.63),WHITE)
	g.box(Vector3(0,7.32,0),Vector3(23,1.6,1),STEEL)
	for j in 28:
		for k in 2:
			g.box(Vector3(j*0.8-10.8,6.92+k*0.8,0.53),Vector3(0.8,0.8,0.07),WHITE if (j+k)%2 else DARK)
	g.finish(track,200)

func watchtower():
	for side in [-1,1]:
		for z in [-2,2]:
			g.box(Vector3(2*side,4,z),Vector3(0.42,14,0.42),DARK)
			for level in [2,7]:
				g.box(Vector3(0,level,z),Vector3(0.27,6.6,0.32),STEEL,Basis(Vector3.BACK,side*0.68))
	g.box(Vector3(0,10,0),Vector3(6,0.6,6),STEEL)
	g.box(Vector3(0,11.4,0),Vector3(5,2.4,5),MOSS)
	g.box(Vector3(0,12.95,0),Vector3(4.85,0.87,4.85),DARK)
	g.box(Vector3(0,13.65,0),Vector3(5.8,0.52,5.8),STEEL)
	g.tube(Vector3(0,16,0),0.11,0.07,5.8,DARK,6)
	g.box(Vector3(0.99,18,0),Vector3(2,1.22,0.12),RUST)
	g.ball(Vector3(0,13,-2.61),Vector3(0.72,0.72,0.56),WHITE)

func hedgehog(i):
	var turn = Basis(Vector3.UP,i*1.16)
	for rot in [Basis(Vector3.BACK,0.79),Basis(Vector3.BACK,-0.79),Basis(Vector3.RIGHT,1.47)]:
		var b = turn*rot
		var p = Vector3.UP*1.24
		g.box(p,Vector3(0.21,4.12,0.36),DARK,b)
		g.box(p,Vector3(0.45,4.13,0.13),STEEL,b)
	g.box(Vector3.UP*1.22,Vector3.ONE*0.69,RUST,turn)

func craft(i):
	g.box(Vector3(0,0.24,0),Vector3(7,1.16,15),STEEL)
	g.box(Vector3(0,0.83,0),Vector3(6,0.08,14),DARK)
	for side in [-1,1]:
		g.box(Vector3(side*3.47,1.4,0),Vector3(0.53,2.7,15.2),STEEL)
		g.box(Vector3(side*3.47,2.82,0),Vector3(0.58,0.16,15.2),DARK)
		for j in 6:
			g.box(Vector3(side*3.8,1.28,-6+j*2.46),Vector3(0.2,2.51,0.28),STEEL)
		for j in 3:
			g.box(Vector3(side*3.77,1.8,-5+j*0.51),Vector3(0.16,0.87,0.29),WHITE if j<=i%3 else RUST)
	g.box(Vector3(0,2.08,5.46),Vector3(6.6,3.8,4.26),STEEL)
	g.box(Vector3(1,4.55,5.8),Vector3(3.2,1.92,2.4),STEEL)
	g.box(Vector3(1,4.89,4.53),Vector3(2.84,0.52,0.2),DARK)
	g.box(Vector3(1,5.55,5.8),Vector3(3.52,0.23,2.58),DARK)
	g.tube(Vector3(-2,5.24,6.1),0.47,0.47,2.73,DARK,8)
	g.tube(Vector3(1,7.46,6),0.074,0.055,4,STEEL,6)
	g.box(Vector3(1.59,9.12,6),Vector3(1.19,0.65,0.1),RUST)
	g.box(Vector3(0,0.38,-9.6),Vector3(6.5,0.21,4.6),STEEL,Basis(Vector3.RIGHT,-0.18))
	for j in 6:
		g.box(Vector3(0,0.86-j*0.13,-7.7-j*0.68),Vector3(6.4,0.12,0.2),DARK)

func bunker():
	sky.gun(g.frame)
	g.box(Vector3(0,1.36,0),Vector3(15,4.2,9),CONCRETE)
	g.box(Vector3(0,3.85,0),Vector3(14,1.3,8.35),DARK)
	for x in [-6,-2,2,6]:
		g.box(Vector3(x,3.92,-3.9),Vector3(0.85,1.6,1.26),CONCRETE)
	g.box(Vector3(0,5.07,0),Vector3(16,1.37,10),CONCRETE)
	g.box(Vector3(0,5.89,0),Vector3(14.5,0.41,9.4),MOSS)
	g.tube(Vector3(0,3.94,-5.7),0.28,0.28,4.66,DARK,8,Basis(Vector3.RIGHT,PI/2))
	for side in [-1,1]:
		g.box(Vector3(side*7.82,1.85,0),Vector3(2.6,5.6,8.75),CONCRETE,Basis(Vector3.BACK,side*0.25))
		for j in 6:
			g.box(Vector3(side*(9+j*1.55),0.99,-1),Vector3(1.6,2.4,3.4),Color("928a68"))
	g.tube(Vector3(5,8,1),0.09,0.06,5.2,DARK,6)
	g.box(Vector3(5,9.26,1),Vector3(2.52,0.13,0.13),DARK)

# Five staggered walkers per landing. Keep each slot stable across peers.
func deploy(race):
	var models = []
	for i in 5:
		models.append(soldier(race,i))
	for group in LANDINGS.size():
		for j in 5:
			var s = LANDINGS[group]+(j-2)*2.18
			var node = models[j] if group==0 else models[j].duplicate()
			if group:
				race.add_child(node)
			var target = {"node":node,"p":Vector2(s,0),"cooldown":0.0,"mark":null,
				"phase":group*5.79+5.0-j*0.54,"base":LANDINGS[group]}
			race.pickups.append(target)
			march(target,race.clock)

func until_wave(target,clock):
	return PERIOD-fposmod(clock+target.phase,PERIOD)

func march(target,clock):
	var age = fposmod(clock+target.phase,PERIOD)
	var x = lerpf(-31,29,age/PERIOD)
	var s = target.p.x
	target.p.y = x
	var base = target.base
	var origin = track.at(base,x)
	var u = smoothstep(-30,-12,x)
	var p = origin.lerp(track.at(s,x),u)
	p -= track.right(base).cross(Vector3.UP)*(s-base)*0.43*(1.0-u)
	p.y -= maxf(0,-x-11)*0.024
	var size = maxf(0.001,minf(1,minf(age*3,(PERIOD-age)*2)))
	var rig = target.node
	rig.transform = Transform3D(Basis.looking_at(track.right(s)).scaled(Vector3.ONE*size),p)
	var swing = sin(age*10.4)
	rig.get_child(0).position.y = 0.065*absf(swing)
	rig.get_child(0).rotation.z = swing*0.055
	for i in 2:
		rig.get_child(1+i).rotation.x = swing*(0.62 if i else -0.62)
		rig.get_child(3+i).rotation.x = swing*(-0.55 if i else 0.55)

func soldier(parent,i):
	var rig = Node3D.new()
	parent.add_child(rig)
	var cloth = [Color("747749"),Color("727b64"),Color("a78b59"),Color("5f725a"),Color("928a58")][i]
	var skin = [Color("f9ba82"),Color("a86543"),Color("ed9b67"),Color("ffcca2"),Color("c78460")][i]
	g.frame = Transform3D.IDENTITY
	g.tube(Vector3(0,1.09,0),0.44,0.4,0.87,cloth,10)
	g.tube(Vector3(0,0.87,0),0.46,0.45,0.14,DARK,10)
	g.box(Vector3(0,1.15,0.35),Vector3(0.82,0.83,0.42),MOSS)
	g.ball(Vector3(0,1.98,0),Vector3(0.62,0.64,0.57),skin,12,8)
	for side in [-1,1]:
		g.ball(Vector3(side*0.23,1.96,-0.53),Vector3(0.069,0.114,0.055),DARK,7,5)
		g.box(Vector3(side*0.23,2.11,-0.53),Vector3(0.22,0.059,0.065),DARK,Basis(Vector3.BACK,side*0.25))
		g.ball(Vector3(side*0.59,1.88,0),Vector3(0.105,0.16,0.09),skin)
		g.box(Vector3(side*0.25,1.3,-0.36),Vector3(0.115,0.51,0.14),MOSS)
		g.box(Vector3(side*0.27,0.99,-0.39),Vector3(0.29,0.28,0.18),Color("6d5737"))
	g.box(Vector3(0,1.71,-0.511),Vector3(0.24,0.049,0.04),DARK)
	g.ball(Vector3(0,2.31,0),Vector3(0.68,0.49,0.665),cloth.darkened(0.12),12,7)
	g.tube(Vector3(0,2.23,0),0.75,0.67,0.13,cloth,12)
	g.tube(Vector3(0,2.39,0),0.674,0.645,0.11,DARK,12)
	g.finish(rig,150)
	for side in [-1,1]:
		g.tube(Vector3(0,-0.32,0),0.145,0.18,0.6,cloth,7)
		g.box(Vector3(0,-0.56,-0.053),Vector3(0.29,0.27,0.44),DARK)
		g.finish(rig,150).position = Vector3(side*0.19,0.7,0)
	for side in [-1,1]:
		g.tube(Vector3(0,-0.23,0),0.131,0.164,0.56,cloth,7)
		g.ball(Vector3(0,-0.59,0),Vector3.ONE*0.15,skin,7,4)
		g.finish(rig,150).position = Vector3(side*0.51,1.43,0)
	return rig
