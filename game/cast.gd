extends RefCounted

const COUNT = 14
const FACES = preload("res://driver_faces.png")
const SKIN = ["ffdbd2","dadada","df976e","efba90","e1e1e1","dcdcdc","975e31","945c46","c9c9c9","e9b18a","f3bf98","ffffff","f7ded2","dfaa87"]
const COAT = ["bc8450","999999","ac5538","fff5da","303030","494949","f5f3ed","212933","202020","16151c","fff7de","eeeeee","174832","849fb4"]
const HAIR = ["201b20","323232","2c2022","aa7751","242424","cbcbcb","211713","251d1d","383838","462e22","b2773e","0d0d0d","211916","302424"]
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
	camera.size = 2.34 if i==6 else 2.12
	camera.position = Vector3(-0.74,2.1,-4)
	camera.look_at(Vector3(0,1.99,0))
	return vp

static func model(parent,i,standing=false,portrait_texture=null,tilt:=0.0,pedaling:=false):
	var g = Geo.new()
	var coat = Color(COAT[i])
	var texture = portrait_texture if portrait_texture else FACES
	var skin = edge_tone(texture,i,Color(SKIN[i]))
	var metal = Color("dedede") if i in [1,4,5,8,10,11] else GOLD
	var trim = [Color("493329"),INK,Color("14433e"),GOLD,WHITE,INK,WHITE,INK,INK,WHITE,Color("3c2824"),INK,INK,Color("263344")][i]
	var glove = [skin,INK,WHITE,WHITE,INK,skin,skin,skin,skin,skin,trim,skin,skin,Color("493329")][i]
	var pants = INK if i==11 else Color("172338") if i==10 else coat
	if standing:
		g.frame.origin.y = 0.49
	for s in [-1,1]:
		var x = 0.205*s
		if standing:
			g.tube(Vector3(x,0.28,0),0.147,0.197,0.69,pants,8)
			g.tube(Vector3(x,-0.175,0),0.146,0.159,0.49,INK,8)
			g.ball(Vector3(x,-0.382,-0.069),Vector3(0.17,0.117,0.258),INK)
		elif not pedaling:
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
	if i==13:
		dress_uniform(g)
	if i==10:
		scorpion(g)
		g.box(Vector3(0,1,-0.432),Vector3(0.026,0.78,0.026),metal.darkened(0.3))
	if i in [0,4,5,9,10,11,12]:
		g.tri(Vector3(-0.2,1.33,-0.415),Vector3(0.2,1.33,-0.415),Vector3(0,0.87,-0.433),Color("162442") if i==10 else WHITE)
		g.box(Vector3(0,1.148,-0.442),Vector3(0.086,0.33,0.04),trim)
		for s in [-1,1]:
			g.box(Vector3(0.15*s,1.112,-0.416),Vector3(0.095,0.47,0.043),trim if i==10 else coat.darkened(0.26),Basis(Vector3.BACK,-s*0.46))
	if i in [0,1]:
		g.box(Vector3(0,1.025,-0.48),Vector3(0.074,0.835,0.043),INK,Basis(Vector3.BACK,0.75))
	for s in [-1,1]:
		for j in (3 if i==2 else (1 if i<6 else 0)):
			g.ball(Vector3(s*0.218,1.157-j*0.132,-0.365),Vector3.ONE*0.041,metal,6,4)
	if tilt==0:
		head(g,i,skin)
	var mesh = g.finish(parent)
	mesh.material_override.albedo_texture = null
	if tilt==0:
		fit_face(mesh,texture,skin,i,standing)
	else:
		head(g,i,skin)
		var upper = g.finish(mesh)
		upper.material_override.albedo_texture = null
		fit_face(upper,texture,skin,i,standing)
		tilt_head(upper,tilt,1.68+g.frame.origin.y)
	return mesh

static func tilt_head(upper,angle,height):
	var pivot = Vector3.UP*height
	upper.rotation.z = angle
	upper.position = pivot-upper.basis*pivot

const WIDTH = [0.595,0.66,0.637,0.685,0.615,0.67,0.616,0.662,0.586,0.642,0.612,0.643,0.601,0.65]
const PORTRAIT = preload("res://portrait.gdshader")

# Wrap the hairline from the forehead, over the ears and down to the nape.
static func hair_cap(g,width,hair,afro):
	var sides = 48 if afro else 40
	var rings = 20 if afro else 12
	var previous = []
	var rng = RandomNumberGenerator.new()
	rng.seed = 731
	for j in range(rings+1):
		var row = []
		var t = float(j)/rings
		for k in sides:
			var a = TAU*k/sides
			var front = cos(a)
			var limit = 1.48-0.67*front-0.12*absf(sin(2*a))
			var angle = t*limit
			var normal = Vector3(sin(a)*sin(angle),cos(angle),-front*sin(angle))
			var pos = normal*Vector3(width,0.723,0.63)
			if afro:
				var volume = 1.0-smoothstep(0.73,1.0,t)*lerpf(0.65,1.0,smoothstep(0.0,0.8,front))
				var rough = rng.randf_range(-0.038,0.038)+0.022*sin(13*a+j*1.7)
				pos += normal*(0.022+volume*(0.267+rough*smoothstep(0.0,0.3,t)))
				pos.x *= 1.0+0.22*(1.0-t)
				pos.y += 0.045*(1.0-t*t)
				pos.z += 0.1*(1.0-t)
			else:
				pos += normal*(0.028+0.016*(1.0-t))
				pos.z += 0.035*(1.0-t)
				pos = pos.rotated(Vector3.UP,0.13*(1.0-t))
			row.append(pos+Vector3.UP*1.989)
		if j>0:
			for k in sides:
				var p = row[k]
				var shade = clampf((p.y-2.0)*0.072+p.x*0.025,0.0,0.1)
				if afro:
					shade += rng.randf_range(-0.044,0.051)
				else:
					# Narrow comb lines follow the crown from front to back.
					var comb = TAU*(k-0.5)/sides
					shade += 0.028*cos(comb*18)+0.055*pow(maxf(0,cos(comb*12)),4)
				if afro:
					g.tri(previous[k-1],previous[k],p,hair.lightened(shade))
					g.tri(previous[k-1],p,row[k-1],hair.lightened(shade+rng.randf_range(-0.03,0.03)))
				else:
					g.quad(previous[k-1],previous[k],p,row[k-1],hair.lightened(shade))
				if j==rings:
					var center = Vector3.UP*1.989
					g.quad(row[k-1],p,p.lerp(center,0.34),row[k-1].lerp(center,0.34),hair)
		previous = row

static func head(g,i,skin):
	var hair = Color(HAIR[i])
	var width = WIDTH[i]
	for s in [-1,1]:
		g.ball(Vector3(s*width,1.928,0),Vector3(0.112,0.169,0.115),skin)
		if i not in [2,6,12]:
			g.ball(Vector3(s*(width-0.058),2.231,0.074),Vector3(0.111,0.255,0.303),hair)
	if i not in [2,6,12]:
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
			hair_cap(g,width,hair,true)
		7:
			g.ball(Vector3(0,2.46,0),Vector3(0.592,0.297,0.51),hair,16,8)
		13:
			var blue = Color("7891a9")
			g.tube(Vector3(0,2.50,0),0.689,0.717,0.27,Color("4a5e72"),20)
			g.tube(Vector3(0,2.68,0),0.716,0.814,0.17,blue,20)
			g.ball(Vector3(0,2.768,0),Vector3(0.82,0.179,0.80),blue,20,6)
			g.tube(Vector3(0,2.61,0),0.721,0.727,0.034,STEEL,20)
			g.ball(Vector3(0,2.371,-0.43),Vector3(0.606,0.066,0.456),Color("2d3948"),16,6)
			g.tube(Vector3(0,2.44,0),0.704,0.707,0.06,INK,20)
			for s in [-1,1]:
				g.ball(Vector3(s*0.531,2.445,-0.46),Vector3.ONE*0.05,STEEL,7,4)
				for k in 3:
					g.box(Vector3(s*(0.05+0.036*k),2.665+0.026*k,-0.773),Vector3(0.05,0.116,0.05),STEEL,Basis(Vector3.BACK,-s*0.4))
			g.ball(Vector3(0,2.652,-0.785),Vector3(0.065,0.133,0.051),WHITE,8,4)
		12:
			hair_cap(g,width,hair,false)
			var lens = Vector3(-0.21,2.104,-0.62)
			var tilt = Basis(Vector3.UP,0.32)
			for j in 24:
				var angle = TAU*j/24
				var rim = tilt*Basis(Vector3.BACK,angle)
				g.box(lens+rim.x*0.176,Vector3(0.035,0.054,0.034),WHITE if j in [7,8] else GOLD,rim)
			for j in 14:
				var link = Vector3(-0.38-0.055*sin(j*0.31),2.02-j*0.06,-0.562+j*0.012)
				g.ball(link,Vector3(0.016,0.036,0.016),GOLD,6,4)
		8,10:
			g.ball(Vector3(0,2.496,0),Vector3(0.633,0.29,0.49),hair,16,8)
			for j in 4:
				g.box(Vector3(0.138-j*0.098,2.508+j*0.054,-0.421+j*0.065),Vector3(0.713,0.148,0.229),hair.lightened(j*0.06),Basis(Vector3.BACK,0.23 if i==10 else -0.22))
		9:
			g.tube(Vector3(0,2.384,0),1.008,1.008,0.073,INK,24)
			g.tube(Vector3(0,2.592,0),0.713,0.551,0.439,Color("24212a"),16)
			g.tube(Vector3(0,2.456,0),0.721,0.69,0.092,INK,16)
			for s in [-1,1]:
				for k in 9:
					g.ball(Vector3(s*(0.596+0.039*sin(k*1.75)),2.272-k*0.125,-0.363),Vector3(0.079,0.104,0.085),hair)

# Wrap the embroidered tail and claws around the back of the bomber.
const STEEL = Color("dce5eb")

static func dress_uniform(g):
	var leather = Color("674230")
	var blue = Color("17518d")
	# Carry the striped sash over both sides of the jacket.
	var slope = Basis(Vector3.BACK,-0.69)
	for side in [-1,1]:
		var center = Vector3(0.047,1.015,side*0.427)
		g.box(center,Vector3(0.188,0.86,0.042),blue,slope)
		for stripe in [-1,0,1]:
			g.box(center+slope.x*stripe*0.067+Vector3.BACK*side*0.025,Vector3(0.017,0.87,0.012),Color("81c6e7"),slope)
		g.box(Vector3(side*0.435,1.295,0),Vector3(0.29,0.048,0.184),Color("354963"))
		for j in 3:
			g.box(Vector3(side*(0.397+j*0.052),1.324,0),Vector3(0.023,0.016,0.148),STEEL)
		for j in 4:
			g.box(Vector3(side*(0.052+j*0.065),1.311,-0.345),Vector3(0.023,0.12,0.032),STEEL,Basis(Vector3.BACK,side*0.55))
	g.tube(Vector3(0,0.751,0),0.462,0.459,0.128,leather,16)
	g.box(Vector3(0,0.75,-0.473),Vector3(0.181,0.11,0.035),GOLD)
	g.box(Vector3(0,0.75,-0.495),Vector3(0.126,0.066,0.016),leather)
	for j in 13:
		var t = j/12.0
		g.ball(Vector3(0.49-0.18*t,1.286-0.35*sin(t*2.35),-0.18-0.21*t),Vector3.ONE*0.033,STEEL,6,4)
	for pos in [Vector3(-0.2,0.977,-0.424),Vector3(-0.119,1.195,-0.442)]:
		var r = 0.111 if pos.y<1 else 0.067
		for j in 6:
			g.box(pos,Vector3(0.031,r*2,0.033),GOLD,Basis(Vector3.BACK,j*PI/6))
		g.ball(pos+Vector3.FORWARD*0.022,Vector3.ONE*r*0.52,WHITE,8,4)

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

# Take the median of the outer cheek pixels, excluding hair, chin and alpha.
static func edge_tone(texture,stock,fallback):
	if texture==null or (texture==FACES and stock in [0,12,13]):
		return fallback
	var image = texture.get_image()
	if image==null:
		return fallback
	if image.is_compressed() and image.decompress()!=OK:
		return fallback
	var size = image.get_size()
	var origin = Vector2i.ZERO
	if texture==FACES:
		size = size/Vector2i(4,4)
		origin = Vector2i(stock%4,stock/4)*size
	var channels = [[],[],[]]
	for y in range(int(size.y*0.32),int(size.y*0.78)):
		for side in [-1,1]:
			var taken = 0
			for dx in range(size.x/2):
				var x = dx if side<0 else size.x-1-dx
				var c = image.get_pixel(origin.x+x,origin.y+y)
				if c.a<0.7:
					continue
				for i in 3:
					channels[i].append(c[i])
				taken += 1
				if taken==3:
					break
	if channels[0].is_empty():
		return fallback
	var tone = Color.WHITE
	for i in 3:
		channels[i].sort()
		tone[i] = channels[i][channels[i].size()/2]
	return tone

# A single closed head mesh carries both the portrait and the surrounding skin.
static func fit_face(driver,texture: Texture2D,skin,stock := -1,standing := false):
	var face = MeshInstance3D.new()
	face.name = "Face"
	var sphere = SphereMesh.new()
	sphere.radius = 1
	sphere.height = 2
	sphere.radial_segments = 24
	sphere.rings = 15
	face.mesh = sphere
	face.position.y = (1.84 if stock<0 else 1.989)+(0.49 if standing else 0.0)
	face.scale = Vector3(0.66,0.755,0.652) if stock<0 else Vector3(WIDTH[stock],0.723,0.63)
	var material = ShaderMaterial.new()
	material.shader = PORTRAIT
	material.set_shader_parameter("portrait",texture)
	material.set_shader_parameter("restore_sepia",stock==12 and texture==FACES)
	material.set_shader_parameter("skin",skin)
	var atlas = Vector4(stock%4/4.0,(stock/4)/4.0,0.25,0.25) if texture==FACES else Vector4(0,0,1,1)
	material.set_shader_parameter("crop",atlas)
	var capped = stock in [1,2,3,9,13]
	material.set_shader_parameter("framing",Vector2(-0.13,1.29) if capped else Vector2(0.06 if stock==5 else -0.02,1.1))
	face.material_override = material
	driver.add_child(face)
