extends RefCounted

const COUNT = 6
const SKIN = ["ffd4ae","dadada","df976e","efba90","e1e1e1","dcdcdc"]
const COAT = ["bc8450","999999","ac5538","fff5da","303030","494949"]
const HAIR = ["201b20","323232","2c2022","aa7751","242424","cbcbcb"]
const INK = Color("171717")
const WHITE = Color("fdfdfd")
const GOLD = Color("ffcb58")
const Geo = preload("res://geometry.gd")

static func key(i):
	return "Character-%d"%(i+1)

static func portrait(parent,i):
	var vp = SubViewport.new()
	vp.size = Vector2i(80,80)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	parent.add_child(vp)
	model(vp,i)
	var camera = Camera3D.new()
	vp.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.12
	camera.position = Vector3(-0.74,2.1,-4)
	camera.look_at(Vector3(0,1.99,0))
	return vp.get_texture()

static func model(parent,i,standing=false):
	var g = Geo.new()
	var coat = Color(COAT[i])
	var skin = Color(SKIN[i])
	var metal = Color("dedede") if i in [1,4,5] else GOLD
	var trim = [Color("493329"),INK,Color("14433e"),GOLD,WHITE,INK][i]
	var glove = [skin,INK,WHITE,WHITE,INK,skin][i]
	if standing:
		g.frame.origin.y = 0.49
	for s in [-1,1]:
		var x = 0.205*s
		if standing:
			g.tube(Vector3(x,0.28,0),0.147,0.197,0.69,coat,8)
			g.tube(Vector3(x,-0.175,0),0.146,0.159,0.49,INK,8)
			g.ball(Vector3(x,-0.382,-0.069),Vector3(0.17,0.117,0.258),INK)
		else:
			g.ball(Vector3(x,0.62,-0.21),Vector3(0.198,0.168,0.39),coat)
			g.box(Vector3(x,0.43,-0.52),Vector3(0.29,0.42,0.29),INK)
			g.ball(Vector3(x,0.255,-0.61),Vector3(0.16,0.13,0.255),INK)
		var arm = Basis(Vector3.RIGHT,0.14 if standing else 0.89)
		var shoulder = Vector3(s*0.428,1.145,0)
		g.ball(shoulder,Vector3.ONE*0.173,coat)
		g.tube(shoulder-arm.y*0.25,0.127,0.163,0.54,coat,9,arm)
		g.tube(shoulder-arm.y*0.455,0.137,0.143,0.117,trim,9,arm)
		g.ball(shoulder-arm.y*0.585,Vector3.ONE*0.147,glove)
		if i<5:
			g.box(shoulder+Vector3(0,0.16,0),Vector3(0.24,0.045,0.17),metal)
		if s==1 and i==0:
			g.tube(shoulder-arm.y*0.19,0.166,0.172,0.146,Color("bc2924"),10,arm)
	g.tube(Vector3(0,0.917,0),0.435,0.402,0.846,coat,12)
	g.tube(Vector3(0,0.764,0),0.44,0.437,0.102,INK,12)
	g.box(Vector3(0,0.765,-0.44),Vector3(0.15,0.087,0.035),metal)
	g.tube(Vector3(0,1.31,0),0.35,0.32,0.18,trim)
	if i in [0,4,5]:
		g.tri(Vector3(-0.2,1.33,-0.415),Vector3(0.2,1.33,-0.415),Vector3(0,0.87,-0.433),WHITE)
		g.box(Vector3(0,1.148,-0.442),Vector3(0.086,0.33,0.04),trim)
		for s in [-1,1]:
			g.box(Vector3(0.15*s,1.112,-0.416),Vector3(0.095,0.47,0.043),coat.darkened(0.26),Basis(Vector3.BACK,-s*0.46))
	if i in [0,1]:
		g.box(Vector3(0,1.025,-0.48),Vector3(0.074,0.835,0.043),INK,Basis(Vector3.BACK,0.75))
	for s in [-1,1]:
		for j in (3 if i==2 else 1):
			g.ball(Vector3(s*0.218,1.157-j*0.132,-0.365),Vector3.ONE*0.041,metal,6,4)
	head(g,i,skin)
	var mesh = g.finish(parent)
	mesh.material_override.albedo_texture = null
	return mesh

static func head(g,i,skin):
	var hair = Color(HAIR[i])
	var width = [0.595,0.66,0.637,0.685,0.615,0.67][i]
	g.ball(Vector3(0,1.989,0),Vector3(width,0.723,0.63),skin,18,12)
	for s in [-1,1]:
		g.ball(Vector3(s*width,1.928,0),Vector3(0.112,0.169,0.115),skin)
		g.ball(Vector3(s*0.225,2.025,-0.581),Vector3(0.107,0.113,0.046),WHITE)
		g.ball(Vector3(s*0.215,2.025,-0.618),Vector3(0.062,0.093,0.033),INK)
		g.ball(Vector3(s*0.215+0.013,2.063,-0.649),Vector3.ONE*0.019,WHITE,6,4)
		var angle = [0.36,0.19,0.43,0.05,0.18,-0.14][i]
		g.box(Vector3(s*0.227,2.168,-0.576),Vector3(0.285,0.064,0.085),hair if i!=3 else INK,Basis(Vector3.BACK,s*angle))
		if i!=2:
			g.ball(Vector3(s*(width-0.058),2.231,0.074),Vector3(0.111,0.255,0.303),hair)
	g.ball(Vector3(0,1.905,-0.631),Vector3(0.085,0.107,0.087),skin.darkened(0.13),8,5)
	if i==2:
		g.ball(Vector3(0,1.709,-0.579),Vector3(0.102,0.084,0.031),Color("632f27"))
	else:
		g.box(Vector3(0,1.674,-0.566),Vector3(0.269,0.041,0.043),INK)
	if i!=2:
		g.ball(Vector3(0,2.175,0.147),Vector3(width+0.035,0.592,0.557),hair,16,10)
	match i:
		0,4:
			g.ball(Vector3(0,2.55,-0.084),Vector3(width,0.262,0.454),hair,16,8)
			for s in [-1,1]:
				g.ball(Vector3(0.315*s,2.475,-0.273),Vector3(0.263,0.193,0.231),hair)
			if i==0:
				g.box(Vector3(0,1.786,-0.616),Vector3(0.173,0.136,0.065),INK)
				g.box(Vector3(-0.131,2.451,-0.455),Vector3(0.64,0.158,0.121),hair,Basis(Vector3.BACK,0.34))
		1:
			g.tube(Vector3(0,2.565,0),0.603,0.524,0.429,INK,14)
			g.ball(Vector3(0,2.765,0),Vector3(0.53,0.112,0.53),INK)
			g.box(Vector3(0,2.574,-0.582),Vector3(0.156,0.163,0.057),WHITE,Basis(Vector3.BACK,PI/4))
		2:
			g.tube(Vector3(0,2.405,0),0.602,0.493,0.175,WHITE,20)
			g.ball(Vector3(0,2.402,-0.556),Vector3(0.082,0.082,0.033),Color("d52823"))
			for s in [-1,1]:
				g.box(Vector3(0.113*s,2.21,0.582),Vector3(0.117,0.566,0.055),WHITE,Basis(Vector3.BACK,0.32*s))
		3:
			g.tube(Vector3(0,2.432,0),0.658,0.66,0.175,INK,18)
			g.tube(Vector3(0,2.62,0),0.667,0.819,0.274,Color("fff6df"),16)
			g.tube(Vector3(0,2.475,0),0.681,0.682,0.06,GOLD,18)
			g.ball(Vector3(0,2.358,-0.48),Vector3(0.571,0.058,0.405),INK,16,6)
			g.ball(Vector3(0,2.616,-0.734),Vector3(0.123,0.099,0.054),GOLD)
		5:
			for s in [-1,1]:
				for j in 4:
					g.ball(Vector3(s*(0.62+0.055*sin(j)),2.356-j*0.193,0),Vector3(0.217,0.237,0.433),hair)
				g.ball(Vector3(s*0.218,1.52,-0.366),Vector3(0.353,0.369,0.33),hair)
				g.ball(Vector3(s*0.138,1.751,-0.645),Vector3(0.194,0.103,0.093),Color("525252"))
			g.ball(Vector3(0,1.418,-0.462),Vector3(0.329,0.32,0.291),hair)
