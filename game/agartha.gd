extends RefCounted

const Geo = preload("res://geometry.gd")
const Cast = preload("res://cast.gd")
const Raptor = preload("res://raptor.gd")
const SNOW = Color("e6f8ff")
const BLUE = Color("6dccee")
const INK = Color("1b3050")
const ORANGE = Color("ff6a21")
# Reserve the connector behind the starting grid for camera and spawn sampling.
const FINISH = 0.94
var g = Geo.new()
var ice = Geo.new()
var animals = []

static func course():
	var path = Curve2D.new()
	for i in 1025:
		var a = TAU*i/1024.0
		var r = 384+56*cos(5*a)+22*cos(8*a)
		path.add_point(Vector2(r*cos(a),-r*sin(a)*0.84))
	var length = path.get_baked_length()
	var n = roundi(length/2.5)
	var points = []
	for i in n:
		var u = float(i)/n
		var p = path.sample_baked(length*u)
		var dip = smoothstep(0.30,0.61,u)-smoothstep(0.962,0.992,u)
		var y = -62*dip+4*sin(10*TAU*u)+3*sin(6*TAU*u)
		points.append([p.x,y,p.y])
	return {"points":points,"step":length/n,"bridges":[]}

static func section(t,i,s):
	var u = float(i)/t.points.size()/FINISH
	var tunnel = u>=1.0/3 and u<2.0/3
	var jungle = u>=2.0/3 and u<1.035
	var bank = Color("427031") if jungle else (BLUE if tunnel else SNOW)
	var road = Color("c48c4e") if jungle else (Color("50a2c2") if tunnel else Color("96c1de"))
	t.band(i,0,s*8,0,0,road,t.Tiles.WOOD if jungle else t.Tiles.ICE)
	t.band(i,7.6*s,8.35*s,0.02,0.02,Color("ffc947") if i%4<2 else INK)
	t.band(i,8.3*s,10.8*s,0,0,bank)
	t.band(i,10.55*s,10.55*s,-0.5,0.65,Color("74391e") if jungle else BLUE)
	t.band(i,10.55*s,11*s,0.65,0.65,bank)
	t.band(i,10.7*s,26*s,-0.03,0.1,bank)
	if tunnel:
		var col = Color("245282").lightened(0.085*sin(i*0.49)+0.1)
		t.band(i,s*23,s*22,0,13,col)
		t.band(i,s*22,s*13,13,17,col.lightened(0.16))
		t.band(i,s*13,0,17,20,col.darkened(0.18))
	else:
		t.band(i,s*26,s*41,0.1,6,bank.darkened(0.09))
		t.band(i,s*41,s*46,6,-76,bank.darkened(0.32))

func build(t):
	for i in t.points.size():
		var d = i*t.step
		var u = d/t.finish_distance
		for side in [-1,1]:
			if u<1.0/3 or u>=1.035:
				if i%6==0:
					g.frame = t.pose(d,side*33)
					var h = t.rng.randf_range(7,22)
					g.tube(Vector3.UP*h*0.34,12,2,h,SNOW,6)
				if i%31==9:
					for k in 4:
						g.frame = t.pose(d+k*1.6,side*(12.7+t.rng.randf()*3))
						g.frame.basis *= Basis(Vector3.UP,side*1.04+t.rng.randf()*0.65)
						penguin()
			elif u<2.0/3:
				var a = t.at(d,side*14)
				var b = t.at(d+t.step,side*14)
				var c = t.at(d+t.step,side*15,12+sin(i+1))
				var e = t.at(d,side*15,12+sin(i))
				var tint = Color("68ddff").lightened(0.11+0.1*sin(i*2.7))
				ice.tri(a,b,c,tint)
				ice.tri(a,c,e,tint.darkened(0.12))
				ice.quad(e,c,t.at(d+t.step,0,16),t.at(d,0,16),tint)
				if i%3==0:
					g.frame = t.pose(d,side*t.rng.randf_range(4,13))
					var h = t.rng.randf_range(2,7)
					g.tube(Vector3.UP*(16-h*0.5),0,1.8,h,BLUE,5)
				if i%9==0:
					g.frame = t.pose(d,side*12.7)
					g.tube(Vector3.UP*2,1.23,0,4.3,SNOW,5)
			else:
				if i%2==0:
					var p = t.pose(d,t.rng.randf_range(17,35)*side)
					var size = t.rng.randf_range(1.0,2.7)
					t.trees.append(p.scaled_local(Vector3.ONE*size))
				if i%5==1:
					g.frame = t.pose(d,side*26)
					var h = t.rng.randf_range(8,21)
					g.tube(Vector3.UP*h*0.5,1.4,0.77,h,Color("593727"),7)
					g.ball(Vector3.UP*h,Vector3(10,6,11),Color("147249").lightened(t.rng.randf()*0.15),7,4)
					g.ball(Vector3(0,1,1),Vector3(6,3,7),Color("408829"),7,4)
				if i%19==0:
					animal(t,d,side*13.8,(i%3==0 or side<0),t.rng.randf_range(0.78,1.72))
		if i%48==47 and g.vertices.size():
			g.finish(t,284)
	for d in [24,48,78,109]:
		g.frame = t.pose(d,19)
		station()
	for j in 6:
		var d = t.finish_distance*(0.36+0.053*j)
		if j%2:
			animal(t,d,-18.3,true,2.7,false)
		else:
			g.frame = t.pose(d,18.3,5.4)
			g.ball(Vector3.ZERO,Vector3(3.9,0.77,3.9),Color("aeb1cd"))
			g.ball(Vector3.UP,Vector3(1.7,1.36,1.7),Color("23f497"))
			for k in 10:
				g.ball(Vector3(3.8*cos(k*TAU/10),0,3.8*sin(k*TAU/10)),Vector3.ONE*0.32,ORANGE)
	for j in [1,2,3]:
		var d = t.finish_distance*j/3
		g.frame = t.pose(d)
		if j==1:
			g.tube(Vector3.UP*18,23,13,11,SNOW,8)
			for s in [-1,1]:
				g.tube(Vector3(21*s,7,0),12,7,19,SNOW,7)
		for s in [-1,1]:
			g.box(Vector3(s*10.4,4,0),Vector3(1.5,9,1.5),INK)
		g.box(Vector3.UP*8.15,Vector3(22,1.4,1.15),ORANGE if j==1 else Color("ffca45"))
		for k in range(-10,11):
			g.box(Vector3(k,8.15,0.6),Vector3(1,1,0.15),INK if k%2 else SNOW)
		if j==3:
			for k in 32:
				for m in 3:
					g.box(Vector3(k*0.5-7.75,0.045,m*0.5),Vector3(0.51,0.05,0.51),SNOW if (k+m)%2 else INK)
	g.finish(t)
	# Keep the service road beyond the finish hidden inside a leafy arch.
	g.frame = t.pose(t.finish_distance+43)
	for side in [-1,1]:
		g.tube(Vector3(14*side,7,0),5,4,19,Color("67412a"))
		g.ball(Vector3(10*side,15,0),Vector3(17,9,10),Color("2d6336"),9,5)
		g.ball(Vector3(17*side,33,-7),Vector3(27,21,16),Color("235c37"),9,5)
	g.box(Vector3(0,7,-4),Vector3(38,23,1),Color("15342b"))
	g.finish(t,170)
	var mat = ice.finish(t).material_override
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1,1,1,0.37)

func penguin():
	g.ball(Vector3.UP*0.73,Vector3(0.43,0.7,0.42),INK,8,5)
	g.ball(Vector3(0,0.68,-0.2),Vector3(0.35,0.57,0.29),SNOW,8,5)
	g.ball(Vector3.UP*1.37,Vector3.ONE*0.36,INK,9,5)
	g.ball(Vector3(0,1.32,-0.36),Vector3(0.12,0.09,0.21),ORANGE,6,4)
	for s in [-1,1]:
		g.ball(Vector3(0.16*s,1.46,-0.31),Vector3.ONE*0.062,SNOW,6,4)
		g.ball(Vector3(0.18*s,0.09,-0.13),Vector3(0.17,0.1,0.26),ORANGE,6,4)
		g.tube(Vector3(0.46*s,0.81,0),0.04,0.15,0.76,INK,6,Basis(Vector3.BACK,s*0.37))

func station():
	g.box(Vector3.UP*3.1,Vector3(8,4.4,18),ORANGE)
	g.box(Vector3.UP*5.45,Vector3(8.7,0.44,18.6),SNOW)
	for k in range(-7,8,3):
		g.box(Vector3(-4.05,3.67,k),Vector3(0.2,1.51,2.23),INK)
		g.box(Vector3(-3.5,0.5,k),Vector3(0.5,1.5,0.5),INK)
	g.tube(Vector3.UP*7,0.8,0.5,3,INK)
	g.ball(Vector3.UP*10,Vector3.ONE*3.25,SNOW,10,7)
	g.tube(Vector3(0,8,6),0.16,0.12,8,ORANGE)

func animal(t,d,x,bare,size,rider_allowed=true):
	var id = int(not bare and rider_allowed)
	while animals.size()<=id:
		var root = Node3D.new()
		var mount = Raptor.new()
		mount.kart = {"shell":root,"bare":animals.is_empty()}
		mount.paint = Color("bc8450")
		mount.body()
		mount.g.finish(root)
		if animals.size()==1:
			Cast.model(root,0).position = mount.seat
		animals.append(root)
	var actor = animals[id].duplicate() if animals[id].get_parent() else animals[id]
	t.add_child(actor)
	actor.transform = t.pose(d,x)
	actor.rotate_object_local(Vector3.UP,signf(x)*1.11)
	actor.scale = Vector3.ONE*size
	for mesh in actor.find_children("*","MeshInstance3D",true,false):
		mesh.visibility_range_end = 145

static func spike(parent):
	var geo = Geo.new()
	for j in [-1,0,1]:
		var h = 3.1 if j==0 else 1.64
		geo.tube(Vector3(0.5*j,h/2,0),0.55,0,h,SNOW if j else BLUE,5,Basis(Vector3.BACK,-0.2*j))
	return geo.finish(parent,145)
