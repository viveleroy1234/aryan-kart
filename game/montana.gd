extends RefCounted

const Geo = preload("res://geometry.gd")
const ITEMS = {"MINE":"PACKAGE BOMB","CHOCOLATE":"SQUIRREL"}
const BARK = Color("65442e")
const DARK = Color("263338")
const GOLD = Color("e39d28")
const CREAM = Color("ffeacc")
const CYAN = Color("5af4ff")
const AXLE = Basis(Vector3.BACK,PI/2)
const CREEK = -110
var track
var g = Geo.new()
var rng = RandomNumberGenerator.new()

static func course():
	var path = Curve2D.new()
	path.bake_interval = 0.4
	# Tangent handles give the two creek crossings straight approaches.
	for k in [[0,0,0,-1,42],[0,-160,0,-1,42],[-69,-258,-0.5,-1,46],
			[9,-344,1,0,54],[141,-262,1,0,56],[280,-365,1,0,64],
			[359,-293,0,1,41],[287,-225,-1,0,43],[204,-179,0,1,28],
			[258,-140,1,0,30],[394,-196,1,0,60],[470,-119,0,1,44],
			[374,0,-1,0,65],[234,-49,-1,0,51],[172,16,0,1,35],
			[261,96,0,1,51],[196,166,-1,0,49],[54,111,-1,-0.45,47],[0,0,0,-1,42]]:
		var handle = Vector2(k[2],k[3]).normalized()*k[4]
		path.add_point(Vector2(k[0],k[1]),-handle,handle)
	var length = path.get_baked_length()
	var count = roundi(length/2.5)
	var points = []
	var bridges = []
	for i in count:
		var p = path.sample_baked(i*length/count)
		points.append([p.x,0.0,p.y])
		if absf(p.y-CREEK)<18:
			bridges.append(i)
	return {"points":points,"step":length/count,"bridges":bridges}

static func parcel(geo):
	geo.box(Vector3.ZERO,Vector3(1.48,1.04,1.2),Color("bc793c"))
	geo.box(Vector3.ZERO,Vector3(0.23,1.07,1.23),Color("f3c973"))
	geo.box(Vector3.ZERO,Vector3(1.5,1.07,0.19),Color("f3c973"))
	for side in [-1,1]:
		geo.box(Vector3(-0.4,0.1,side*0.61),Vector3(0.42,0.31,0.04),CREAM)
		geo.box(Vector3(0.43,0.26,side*0.61),Vector3(0.22,0.23,0.04),Color("bf3329"))
	geo.ball(Vector3(0,0.57,0),Vector3.ONE*0.17,Color("ff4028"),8,4)

static func robot(i):
	var bot = Node3D.new()
	bot.name = "TechBot"
	var geo = Geo.new()
	var trim = [CYAN,Color("98ff76"),Color("ffb64a")][i%3]
	geo.tube(Vector3(0,0.52,0),0.38,0.6,0.53,DARK,8)
	geo.tube(Vector3(0,0.32,0),0.46,0.46,0.1,trim,8)
	geo.box(Vector3(0,1.02,0),Vector3(0.81,0.66,0.66),Color.WHITE)
	geo.box(Vector3(0,1.68,0),Vector3(1.21,0.75,0.81),DARK)
	for side in [-1,1]:
		geo.box(Vector3(0,1.66,side*0.41),Vector3(0.86,0.17,0.06),trim)
		geo.ball(Vector3(side*0.61,1.16,0),Vector3.ONE*0.24,trim,7,4)
		geo.box(Vector3(side*0.79,1.95,0),Vector3(0.08,1.7,0.08),DARK)
	geo.box(Vector3(0,2.77,0),Vector3(2.6,0.78,0.12),trim)
	geo.box(Vector3(0,2.77,0),Vector3(2.49,0.66,0.14),DARK)
	geo.finish(bot,135)
	var banner = Label3D.new()
	banner.text = ["GO TECH!","I LOVE AI","GO DIGITAL"][i%3]
	banner.font_size = 48
	banner.pixel_size = 0.008
	banner.outline_size = 0
	banner.modulate = trim
	banner.position = Vector3(0,2.77,0.09)
	banner.visibility_range_end = 90
	bot.add_child(banner)
	return bot

func cabin():
	# Enlarge the small plywood cabin so its loft and stovepipe read at speed.
	g.frame = Transform3D(Basis(Vector3.UP,-0.88),Vector3(20,0,-49))
	g.box(Vector3(0,2.36,0),Vector3(7,5.1,8.4),BARK)
	for face in [-1,1]:
		g.tri(Vector3(-3.5,4.9,face*4.2),Vector3(3.5,4.9,face*4.2),Vector3(0,7.15,face*4.2),Color("987553"))
		for i in 14:
			var wood = Color("93704e").darkened(rng.randf_range(0,0.29))
			g.box(Vector3(i*0.5-3.25,2.38,face*4.2),Vector3(0.48,4.98,0.15),wood)
			g.box(Vector3(face*3.5,2.38,i*0.6-3.9),Vector3(0.12,4.98,0.57),wood)
		g.box(Vector3(face*1.98,5.9,0),Vector3(4.85,0.26,9.5),Color("514f49"),Basis(Vector3.BACK,-face*0.57))
		g.box(Vector3(face*0.56,5.52,4.23),Vector3(0.89,0.61,0.1),DARK)
		g.box(Vector3(face*3.63,2.93,0.65),Vector3(0.14,1.73,2.3),CREAM)
		g.box(Vector3(face*3.73,2.93,0.65),Vector3(0.12,1.51,2.1),DARK)
		g.box(Vector3(face*3.81,2.93,0.65),Vector3(0.1,1.53,0.09),CREAM)
	g.box(Vector3(-1,1.93,4.36),Vector3(2.42,3.98,0.19),DARK)
	g.box(Vector3(-1,1.82,4.49),Vector3(2.1,3.74,0.12),Color("856144"))
	g.box(Vector3(-1.75,1.87,4.6),Vector3(0.19,0.22,0.14),GOLD)
	g.box(Vector3(1.64,2.75,4.35),Vector3(1.58,1.35,0.14),DARK)
	g.tube(Vector3(1.9,7.26,-1),0.24,0.24,3.4,DARK,9)
	g.tube(Vector3(1.9,9,-1),0.36,0.24,0.22,DARK,9)
	for i in 9:
		g.tube(Vector3(-5.3+i%3*0.62,0.2+floori(i/3)*0.56,2),0.31,0.31,3.6,BARK,8,Basis(Vector3.RIGHT,PI/2))
	g.finish(track,190)

func bulldozer():
	g.frame = Transform3D(Basis(Vector3.UP,0.94),Vector3(-19,0,-75))
	for side in [-1,1]:
		g.box(Vector3(side*2,1,0),Vector3(1.24,2.1,6.6),DARK)
		for i in 5:
			g.tube(Vector3(side*2.65,0.97,i*1.28-2.55),0.65,0.65,0.23,GOLD,10,AXLE)
		for i in 13:
			g.box(Vector3(side*2,2.1,i*0.52-3.12),Vector3(1.36,0.18,0.28),Color("514b41"))
		g.box(Vector3(side*2.7,0.95,2.9),Vector3(0.26,0.37,3.8),GOLD)
	g.box(Vector3(0,2.35,0),Vector3(3.6,1.76,6.1),GOLD)
	g.box(Vector3(0,2.44,3.1),Vector3(2.8,1.08,0.14),DARK)
	for i in 6:
		g.box(Vector3(i*0.44-1.1,2.44,3.2),Vector3(0.09,1.08,0.14),GOLD)
	g.box(Vector3(0,4.3,-1.3),Vector3(3.05,2.26,2.8),Color("324955"))
	g.box(Vector3(0,5.53,-1.3),Vector3(3.46,0.29,3.32),GOLD)
	g.tube(Vector3(1.12,4.67,1.4),0.2,0.21,3.1,DARK)
	g.box(Vector3(0,1.12,4.63),Vector3(6.7,2.34,0.45),GOLD,Basis(Vector3.RIGHT,-0.18))
	g.box(Vector3(0,0.22,5),Vector3(6.77,0.47,0.32),Color("a8a195"))
	g.finish(track,185)

func animal(kind):
	var fur = [Color("925838"),Color("513934"),Color("d3682d")][kind]
	var deer = kind==0
	var bear = kind==1
	var head = 2.45 if deer else 1.94
	for side in [-1,1]:
		for end in [-1,1]:
			g.tube(Vector3(side*0.36,0.56,end*0.48),0.21 if bear else 0.13,0.22,1.26,fur,7)
	g.ball(Vector3(0,1.28,-0.17),Vector3(0.82 if bear else 0.63,0.76,1.07),fur)
	g.ball(Vector3(0,head,0.42),Vector3.ONE*(0.8 if bear else 0.64),fur)
	if deer:
		g.tube(Vector3(0,1.92,0.38),0.42,0.32,1,fur,8)
	if kind==2:
		g.ball(Vector3(0.86,1,-1.02),Vector3(0.68,0.42,0.42),fur)
		g.ball(Vector3(1.43,1,-0.97),Vector3.ONE*0.28,CREAM)
	for side in [-1,1]:
		if bear:
			g.ball(Vector3(side*0.58,head+0.6,0.37),Vector3.ONE*0.29,fur,8,4)
		else:
			g.tube(Vector3(side*0.42,head+0.57,0.46),0.27,0.01,0.71,fur,7,Basis(Vector3.BACK,-side*0.34))
		if deer:
			for j in 3:
				g.box(Vector3(side*(0.3+j*0.3),head+0.82+j*0.26,0.25),Vector3(0.11,0.8,0.14),BARK,Basis(Vector3.BACK,-side*0.55))
		g.ball(Vector3(side*0.29,head+0.1,1.12 if bear else 0.98),Vector3(0.085,0.13,0.09),DARK,7,4)
	g.ball(Vector3(0,head-0.18,1.05),Vector3(0.39,0.29,0.38),CREAM,8,5)
	g.ball(Vector3(0,head-0.07,1.39),Vector3(0.19,0.13,0.1),DARK,7,4)
	var model = g.finish(track)
	model.visibility_range_end = 145
	return model

func wildlife():
	for kind in 3:
		var proto = animal(kind)
		var used = false
		for i in 12:
			var s = (i*3+kind)*track.length/36+14
			var side = 1 if (kind+i)%2==0 else -1
			if absf(track.center(s).z-CREEK)<25 or (s>24 and s<90):
				continue
			for j in rng.randi_range(2,4):
				var d = s+j*4.6
				var pos = track.at(d,side*13.4,-0.12)
				if absf(pos.z-CREEK)<21:
					continue
				var node = proto if not used else proto.duplicate()
				if used:
					track.add_child(node)
				used = true
				var facing = Basis.looking_at(track.right(d)*side).rotated(Vector3.UP,side*rng.randf_range(0.28,0.72))
				var size = [1.12,1.31,0.88][kind]*rng.randf_range(0.87,1.12)
				node.transform = Transform3D(facing.scaled(Vector3.ONE*size),pos)

func forest():
	# Precompute an exclusion strip instead of testing every pine against the lap.
	var reserved = {}
	for p in track.points:
		var cell = Vector2i(floori(p.x/5),floori(p.z/5))
		for x in range(-3,4):
			for z in range(-3,4):
				reserved[cell+Vector2i(x,z)] = true
	for variant in 3:
		var leaf = [Color("275439"),Color("497043"),Color("21604e")][variant]
		g.tube(Vector3.UP*3.1,0.42,0.22,6.6,BARK,7)
		for layer in 4:
			g.tube(Vector3.UP*(4.7+layer*2.35),3.7-layer*0.61,0.06,5.9,leaf.lightened(layer*0.05),7)
		var model = g.finish(track)
		var pines = MultiMeshInstance3D.new()
		pines.multimesh = MultiMesh.new()
		pines.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		pines.multimesh.mesh = model.mesh
		pines.material_override = model.material_override
		model.free()
		var transforms = []
		for i in 1450:
			var x = rng.randf_range(-190,590)
			var z = rng.randf_range(-455,275)
			if reserved.has(Vector2i(floori(x/5),floori(z/5))) or absf(z-CREEK)<21:
				continue
			if absf(x)<36 and z>-97 and z<4:
				continue
			var size = rng.randf_range(0.6,1.72)
			transforms.append(Transform3D(Basis(Vector3.UP,x).scaled(Vector3.ONE*size),Vector3(x,-0.12,z)))
		pines.multimesh.instance_count = transforms.size()
		for i in transforms.size():
			pines.multimesh.set_instance_transform(i,transforms[i])
		track.add_child(pines)

func build(circuit):
	track = circuit
	rng.seed = 406
	for side in [-1,1]:
		g.box(Vector3(180,-2.16,CREEK+side*417),Vector3(1300,4,800),Color("83934c"))
		g.box(Vector3(180,-2.7,CREEK+side*17),Vector3(1300,4,4),Color("a99367"))
	g.box(Vector3(180,-2.5,CREEK),Vector3(1300,2,34),Color("33929a"))
	for i in 205:
		g.box(Vector3(rng.randf_range(-120,610),-1.49,CREEK+rng.randf_range(-14,14)),Vector3(rng.randf_range(2,9),0.04,0.2),Color("9ee3da"))
	for i in track.bridges:
		if i%2==0:
			for side in [-1,1]:
				g.box(track.at(i*track.step,side*10.4,-0.7),Vector3(0.54,4.6,0.54),BARK)
	g.finish(track)
	for i in 26:
		var p = Vector3(185,0,-103)+Basis(Vector3.UP,i*TAU/26).z*530
		var h = rng.randf_range(110,220)
		g.tube(p,154,3,h*2,Color("526d73"),7)
		g.tube(p+Vector3.UP*h*0.86,46,3,h*0.29,CREAM,7)
	g.finish(track)
	forest()
	wildlife()
	cabin()
	bulldozer()
	g.frame = Transform3D.IDENTITY
	for side in [-1,1]:
		g.tube(Vector3(side*9.8,4,0),0.43,0.36,8.5,BARK,9)
		for j in 4:
			g.box(Vector3(side*(5.6+j*1.1),7.1,0.4),Vector3(0.87,1.4,0.2),GOLD if j%2 else CREAM)
	g.box(Vector3(0,7.15,0),Vector3(21,2.4,0.76),BARK)
	g.finish(track,230)
	var signpost = Label3D.new()
	signpost.text = "MONTANA"
	signpost.position = Vector3(0,7.15,0.45)
	signpost.font_size = 64
	signpost.pixel_size = 0.026
	signpost.modulate = CREAM
	track.add_child(signpost)
