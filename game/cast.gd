extends RefCounted

const COUNT = 12
const FACES = preload("res://driver_faces.png")
const SKIN = ["ffd4ae","dadada","df976e","efba90","e1e1e1","dcdcdc","975e31","945c46","c9c9c9","e9b18a","f3bf98","ffffff"]
const COAT = ["bc8450","999999","ac5538","fff5da","303030","494949","f5f3ed","212933","202020","16151c","fff7de","eeeeee"]
const HAIR = ["201b20","323232","2c2022","aa7751","242424","cbcbcb","211713","251d1d","383838","462e22","b2773e","0d0d0d"]
const INK = Color("171717")
const WHITE = Color("fdfdfd")
const GOLD = Color("ffcb58")
const Geo = preload("res://geometry.gd")

static func key(i):
	return "Character-%d"%(i+1)

static func portrait(parent,i):
	return portrait_view(parent,i).get_texture()

static func portrait_view(parent,i,texture=null):
	var vp = SubViewport.new()
	vp.size = Vector2i(160,160) if texture else Vector2i(80,80)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if texture else SubViewport.UPDATE_ONCE
	parent.add_child(vp)
	model(vp,i,false,texture)
	var camera = Camera3D.new()
	vp.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.12
	camera.position = Vector3(-0.74,2.1,-4)
	camera.look_at(Vector3(0,1.99,0))
	return vp

static func model(parent,i,standing=false,portrait_texture=null):
	var g = Geo.new()
	var coat = Color(COAT[i])
	var skin = Color(SKIN[i])
	var metal = Color("dedede") if i in [1,4,5,8,10,11] else GOLD
	var trim = [Color("493329"),INK,Color("14433e"),GOLD,WHITE,INK,WHITE,INK,INK,WHITE,Color("3c2824"),INK][i]
	var glove = [skin,INK,WHITE,WHITE,INK,skin,skin,skin,skin,skin,trim,skin][i]
	var pants = INK if i==11 else Color("172338") if i==10 else coat
	if standing:
		g.frame.origin.y = 0.49
	for s in [-1,1]:
		var x = 0.205*s
		if standing:
			g.tube(Vector3(x,0.28,0),0.147,0.197,0.69,pants,8)
			g.tube(Vector3(x,-0.175,0),0.146,0.159,0.49,INK,8)
			g.ball(Vector3(x,-0.382,-0.069),Vector3(0.17,0.117,0.258),INK)
		else:
			g.ball(Vector3(x,0.62,-0.21),Vector3(0.198,0.168,0.39),pants)
			g.box(Vector3(x,0.43,-0.52),Vector3(0.29,0.42,0.29),INK)
			g.ball(Vector3(x,0.255,-0.61),Vector3(0.16,0.13,0.255),INK)
		var arm = Basis(Vector3.RIGHT,0.14 if standing else 0.89)
		var shoulder = Vector3(s*0.428,1.145,0)
		g.ball(shoulder,Vector3.ONE*0.173,coat)
		g.tube(shoulder-arm.y*0.25,0.127,0.163,0.54,coat,9,arm)
		g.tube(shoulder-arm.y*0.455,0.137,0.143,0.117,trim,9,arm)
		g.ball(shoulder-arm.y*0.585,Vector3.ONE*0.147,glove)
		if i==7:
			g.tube(shoulder-arm.y*0.21,0.158,0.17,0.14,Color("8895a4"),9,arm)
		if i<5:
			g.box(shoulder+Vector3(0,0.16,0),Vector3(0.24,0.045,0.17),metal)
		if s==1 and i==0:
			g.tube(shoulder-arm.y*0.19,0.166,0.172,0.146,Color("bc2924"),10,arm)
	g.tube(Vector3(0,0.917,0),0.435,0.402,0.846,coat,12)
	g.tube(Vector3(0,0.764,0),0.44,0.437,0.15 if i==8 else 0.102,metal if i==8 else INK,12)
	g.box(Vector3(0,0.765,-0.44),Vector3(0.15,0.087,0.035),metal)
	g.tube(Vector3(0,1.31,0),0.35,0.32,0.18,trim)
	if i==6:
		for side in [-1,1]:
			g.box(Vector3(side*0.126,1.175,-0.41),Vector3(0.044,0.43,0.036),GOLD,Basis(Vector3.BACK,-side*0.65))
		g.ball(Vector3(0,1.0,-0.45),Vector3(0.114,0.114,0.055),Color("ef1619"))
	if i==7:
		g.ball(Vector3(0,1.23,0.19),Vector3(0.49,0.245,0.397),coat)
		g.tube(Vector3(0,1,0),0.435,0.43,0.155,Color("8895a4"),12)
		for side in [-1,1]:
			g.box(Vector3(side*0.064,1.12,-0.441),Vector3(0.035,0.397,0.027),INK)
	if i==10:
		scorpion(g)
		g.box(Vector3(0,1,-0.432),Vector3(0.026,0.78,0.026),metal.darkened(0.3))
	if i in [0,4,5,9,10,11]:
		g.tri(Vector3(-0.2,1.33,-0.415),Vector3(0.2,1.33,-0.415),Vector3(0,0.87,-0.433),Color("162442") if i==10 else WHITE)
		g.box(Vector3(0,1.148,-0.442),Vector3(0.086,0.33,0.04),trim)
		for s in [-1,1]:
			g.box(Vector3(0.15*s,1.112,-0.416),Vector3(0.095,0.47,0.043),trim if i==10 else coat.darkened(0.26),Basis(Vector3.BACK,-s*0.46))
	if i in [0,1]:
		g.box(Vector3(0,1.025,-0.48),Vector3(0.074,0.835,0.043),INK,Basis(Vector3.BACK,0.75))
	for s in [-1,1]:
		for j in (3 if i==2 else (1 if i<6 else 0)):
			g.ball(Vector3(s*0.218,1.157-j*0.132,-0.365),Vector3.ONE*0.041,metal,6,4)
	head(g,i,skin)
	var mesh = g.finish(parent)
	mesh.material_override.albedo_texture = null
	fit_face(mesh,portrait_texture if portrait_texture else FACES,i,standing)
	return mesh

static func head(g,i,skin):
	if i==11:
		sketch_head(g)
		return
	var hair = Color(HAIR[i])
	var width = [0.595,0.66,0.637,0.685,0.615,0.67,0.616,0.662,0.586,0.642,0.612][i]
	g.ball(Vector3(0,1.989,0),Vector3(width,0.723,0.63),skin,18,12)
	for s in [-1,1]:
		g.ball(Vector3(s*width,1.928,0),Vector3(0.112,0.169,0.115),skin)
		if i not in [2,6]:
			g.ball(Vector3(s*(width-0.058),2.231,0.074),Vector3(0.111,0.255,0.303),hair)
	if i not in [2,6]:
		g.ball(Vector3(0,2.175,0.147),Vector3(width+0.035,0.592,0.557),hair,16,10)
	match i:
		0,4:
			g.ball(Vector3(0,2.55,-0.084),Vector3(width,0.262,0.454),hair,16,8)
			for s in [-1,1]:
				g.ball(Vector3(0.315*s,2.475,-0.273),Vector3(0.263,0.193,0.231),hair)
			if i==0:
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
				g.ball(Vector3(s*0.218,1.432,-0.32),Vector3(0.353,0.369,0.33),hair)
			g.ball(Vector3(0,1.307,-0.413),Vector3(0.329,0.32,0.291),hair)
		6:
			for j in 17:
				var p = Vector2.from_angle(PI*j/16)
				g.ball(Vector3(0.7*p.x,2.14+0.69*p.y,0.12),Vector3(0.167,0.19,0.49),hair)
			g.ball(Vector3(0,2.49,-0.05),Vector3(0.752,0.501,0.574),skin,18,10)
		7:
			g.ball(Vector3(0,2.46,0),Vector3(0.592,0.297,0.51),hair,16,8)
			g.ball(Vector3(0,1.447,-0.412),Vector3(0.31,0.166,0.16),hair)
			for s in [-1,1]:
				g.ball(Vector3(s*0.254,1.657,-0.491),Vector3(0.063,0.178,0.076),hair)
		8,10:
			g.ball(Vector3(0,2.496,0),Vector3(0.633,0.29,0.49),hair,16,8)
			for j in 4:
				g.box(Vector3(0.138-j*0.098,2.508+j*0.054,-0.421+j*0.065),Vector3(0.713,0.148,0.229),hair.lightened(j*0.06),Basis(Vector3.BACK,0.23 if i==10 else -0.22))
		9:
			g.tube(Vector3(0,2.384,0),1.008,1.008,0.073,INK,24)
			g.tube(Vector3(0,2.592,0),0.713,0.551,0.439,Color("24212a"),16)
			g.tube(Vector3(0,2.456,0),0.721,0.69,0.092,INK,16)
			g.ball(Vector3(0,1.318,-0.36),Vector3(0.453,0.343,0.241),hair)
			for s in [-1,1]:
				g.ball(Vector3(s*0.348,1.49,-0.327),Vector3(0.204,0.324,0.215),hair)
				for k in 9:
					g.ball(Vector3(s*(0.596+0.039*sin(k*1.75)),2.272-k*0.125,-0.363),Vector3(0.079,0.104,0.085),hair)

# Wrap the embroidered tail and claws around the back of the bomber.
static func scorpion(g):
	var rows = [
		".##.........##.",
		"##.#.......#.##",
		"####.......####",
		".##...###...##.",
		"..###########..",
		"......###......",
		"...#########...",
		"..#...###...#..",
		"....#######....",
		"...#..###..#...",
		"......###......",
		"..##...###.....",
		".###....##.....",
		".##.....##.....",
		"..#######......",
		"....####......."]
	for y in rows.size():
		for x in rows[y].length():
			var fill = rows[y][x]=="#"
			if not fill:
				var outline = false
				for j in range(maxi(0,y-1),mini(rows.size(),y+2)):
					if rows[j].substr(maxi(0,x-1),3).contains("#"):
						outline = true
				if not outline:
					continue
			var a = (x-7)*0.141
			var n = Vector3(sin(a),0,cos(a))
			var p = Vector3(0,1.295-y*0.043,0)+n*(0.424+y*0.002)
			var dx = Vector3(n.z,0,-n.x)*0.032
			var dy = Vector3.UP*0.022
			g.quad(p-dx-dy,p+dx-dy,p+dx+dy,p-dx+dy,Color("ffcf00") if fill else Color("66320a"))

static func ink_line(g,a,b,z,weight=0.018):
	var p = (a+b)*0.5
	g.box(Vector3(p.x,p.y,z),Vector3(a.distance_to(b)+0.01,weight,0.012),INK,Basis(Vector3.BACK,(b-a).angle()))

static func sketch_head(g):
	g.ball(Vector3(0,2.1,0.055),Vector3(0.643,0.686,0.61),WHITE,14,9)
	g.ball(Vector3(0,2.57,0.055),Vector3(0.666,0.236,0.515),INK,14,8)
	var rim = [Vector2(0,2.72),Vector2(0.55,2.682),Vector2(0.633,2.298),Vector2(0.561,1.763),Vector2(0.437,1.533),Vector2(0.139,1.327),Vector2(0,1.306)]
	for s in [-1,1]:
		var flip = Vector2(s,1)
		for j in rim.size()-1:
			var a = rim[j]*flip
			var b = rim[j+1]*flip
			var p = Vector3(a.x,a.y,-0.48)
			var q = Vector3(b.x,b.y,-0.48)
			g.tri(p,q,Vector3(0,2,-0.55),WHITE)
			g.quad(p,q,q+Vector3.BACK*0.57,p+Vector3.BACK*0.57,Color("d9d9d9"))
			ink_line(g,a,b,-0.495,0.075 if j==0 else 0.027)
		g.tri(Vector3(0.53*s,2.262,-0.3),Vector3(0.795*s,2.322,-0.3),Vector3(0.55*s,1.955,-0.3),WHITE)

# Fit the portrait to the head with a curved, UV-mapped oval. Screen
# right is kart-local -X when looking at the front of the driver.
static func fit_face(driver,texture: Texture2D,stock := -1,standing := false):
	var height = 0.53 if stock in [1,2,3,9] else 0.602
	var center = 1.89 if stock in [1,2,3,9] else 1.972
	if stock==5:
		center = 2.052
	var mesh = SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for band in 8:
		for i in 32:
			var a = Vector2.from_angle(TAU*i/32)
			var b = Vector2.from_angle(TAU*(i+1)/32)
			var r0 = band/8.0
			var r1 = (band+1)/8.0
			for p in [a*r0,a*r1,b*r1,a*r0,b*r1,b*r0]:
				mesh.set_color(Color.WHITE.darkened(0.20*pow(p.length(),4)))
				var uv = Vector2(0.5,0.5)+p*0.5
				if texture==FACES:
					uv = (Vector2(stock%4,stock/4)+uv.clamp(Vector2.ONE*0.011,Vector2.ONE*0.989))/Vector2(4,3)
				mesh.set_uv(uv)
				if stock<0:
					mesh.add_vertex(Vector3(-0.596*p.x,1.837-0.67*p.y,-0.69+0.341*p.length_squared()))
				else:
					var z = -0.699+0.273*p.length_squared()
					if height<0.6:
						z += 0.046*p.y-0.017
					if stock==11:
						z = -0.645+0.09*p.length_squared()
					mesh.add_vertex(Vector3(-0.575*p.x,center-height*p.y,z))
	var face = MeshInstance3D.new()
	face.name = "Face"
	if standing:
		face.position.y = 0.49
	face.mesh = mesh.commit()
	var material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.albedo_texture = texture
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	face.material_override = material
	driver.add_child(face)
