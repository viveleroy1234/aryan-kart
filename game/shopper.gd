extends RefCounted

const Geo = preload("res://geometry.gd")
const INK = Color("292035")
const SKINS = [Color("ffcea4"),Color("aa6041"),Color("e39864"),Color("ffd6bc")]
const HAIR = [Color("451f20"),Color("201734"),Color("ffb735"),Color("90352d")]
const DRESS = [Color("ee377b"),Color("9b64e8"),Color("248ad9"),Color("ff8133"),Color("21c5ae"),Color("ec3d4d")]
var pivot
var start
var lane
var phase
var rate
var stride = 0.0

# Twelve shared outfits, animated separately on each promenade.
static func populate(mall):
	var looks = []
	for i in 12:
		var g = Geo.new()
		var skin = SKINS[(i*3+i/4)%4]
		var hair = HAIR[i%4]
		var dress = DRESS[i%6]
		g.tube(Vector3(0,0.82,0),0.42,0.24,0.68,dress,9)
		g.tube(Vector3(0,0.53,0),0.43,0.41,0.09,Color.WHITE,9)
		g.tube(Vector3(0,0.91,0),0.35,0.34,0.08,INK,9)
		g.ball(Vector3(0,1.63,0),Vector3(0.52,0.565,0.48),skin,12,8)
		g.ball(Vector3(0,1.79,0.13),Vector3(0.57,0.54,0.49),hair,12,7)
		g.ball(Vector3(-0.15,2,-0.23),Vector3(0.37,0.21,0.25),hair)
		for side in [-1,1]:
			var x = float(side)
			g.ball(Vector3(x*0.49,1.71,0.02),Vector3(0.105,0.31,0.24),hair)
			if i%2==0:
				g.ball(Vector3(x*0.49,2.1,0.14),Vector3.ONE*0.22,hair)
			else:
				g.ball(Vector3(x*0.4,1.44,0.24),Vector3(0.18,0.42,0.25),hair)
			g.ball(Vector3(x*0.189,1.66,-0.444),Vector3(0.05,0.092,0.037),INK)
			g.ball(Vector3(x*0.204,1.695,-0.473),Vector3.ONE*0.019,Color.WHITE)
			g.box(Vector3(x*0.23,1.72,-0.44),Vector3(0.11,0.027,0.031),INK,Basis(Vector3.BACK,x*0.33))
			g.ball(Vector3(x*0.27,1.54,-0.404),Vector3(0.08,0.036,0.031),Color("f57579"))
			g.box(Vector3(x*0.046,1.44,-0.46),Vector3(0.11,0.034,0.027),Color("b72350"),Basis(Vector3.BACK,x*0.3))
			g.tube(Vector3(x*0.36,0.97,0),0.094,0.126,0.42,dress,7,Basis(Vector3.BACK,side*0.33))
			g.ball(Vector3(x*0.45,0.74,0),Vector3.ONE*0.115,skin)
			if i%3==1:
				var bag = Color("ffc53b") if side==1 else Color("48f0db")
				g.box(Vector3(x*0.55,0.41,0),Vector3(0.33,0.43,0.48),bag)
				g.box(Vector3(x*0.55,0.41,0),Vector3(0.35,0.1,0.49),Color.WHITE)
				for z in [-0.12,0.12]:
					g.box(Vector3(x*0.5,0.66,z),Vector3(0.03,0.23,0.035),INK)
		if i%3==0:
			g.box(Vector3(0.409,0.92,0),Vector3(0.06,0.67,0.075),INK)
			g.box(Vector3(0.55,0.64,0),Vector3(0.28,0.33,0.53),Color("73332a"))
			g.box(Vector3(0.7,0.67,0),Vector3(0.05,0.12,0.12),Color("ffc049"))
		var upper = g.finish(mall,93)
		g.tube(Vector3(0,-0.21,0),0.079,0.097,0.46,skin,6)
		g.ball(Vector3(0,-0.45,-0.049),Vector3(0.104,0.09,0.17),INK,7,4)
		var lower = g.finish(mall,93)
		looks.append([upper,lower])
	var t = mall.track
	for i in int(t.length/13):
		var s = i*13.0
		if mall.lift_at(s) or mall.crossing(s):
			continue
		var walker = new()
		walker.start = s
		walker.lane = (1 if i%2 else -1)*(13.8+0.55*(i%3))
		walker.rate = 1.18+0.21*(i%4)
		walker.phase = fmod(i*7.61,32)
		walker.pivot = Node3D.new()
		mall.add_child(walker.pivot)
		var look = looks[(i*5)%looks.size()]
		walker.pivot.add_child(look[0].duplicate())
		for side in [-1,1]:
			var leg = look[1].duplicate()
			leg.position = Vector3(0.15*side,0.55,0)
			walker.pivot.add_child(leg)
		walker.step(t,0)
		mall.walkers.append(walker)
	for look in looks:
		for node in look:
			node.free()

func step(track,dt):
	phase = fmod(phase+dt*rate,32)
	stride += dt*rate*6
	var s = start+pingpong(phase,16)-8
	var frame = track.pose(s,lane,0.0)
	pivot.transform = Transform3D(Basis.looking_at(Vector3(frame.basis.z.x,0,frame.basis.z.z)*(1 if phase<16 else -1)),frame.origin)
	animate(pivot,stride)

static func animate(rig,cycle):
	var body = rig.get_child(0)
	body.position.y = absf(sin(cycle))*0.064
	body.rotation.z = cos(cycle)*0.045
	rig.get_child(1).rotation.x = sin(cycle)*0.48
	rig.get_child(2).rotation.x = -sin(cycle)*0.48
