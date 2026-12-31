extends Node3D
const Geo = preload("res://geometry.gd")
const Tiles = preload("res://tiles.gd")
const Trees = preload("res://foliage.gd")
const Prison = preload("res://prison.gd")
const Fiume = preload("res://fiume.gd")
const Hyperborea = preload("res://hyperborea.gd")
const Beach = preload("res://beach.gd")
const Agartha = preload("res://agartha.gd")
const City = preload("res://city.gd")
const Casino = preload("res://casino.gd")
const Mall = preload("res://mall.gd")
const Warsaw = preload("res://warsaw.gd")
const Montana = preload("res://montana.gd")
const SKY = preload("res://horizon.gdshader")
const WALL = [Color("f12b17"),Color("fcf230"),Color("1376f4"),Color("24d834")]
var trees = []
const NAMES = ["Grand Meadow","Clover Downs","Sunbreak Bay","Copper Mesa",
	"Night Express","Powder Peak","Cocoa Ridge","Autumn Park",
	"Floodlight Arena","Glacier Lake","Crown Gardens","Ember Keep",
	"Canopy Run","Highland Pass","Ghost Pier","Prism Orbit","Prison","Fiume 1919","Hyperborea","Warsaw 1945","Shopping Mall","Beach","Montana","Casino","City","Agartha"]
const PRISON = 16
const FIUME = 17
const HYPERBOREA = 18
const WARSAW = 19
const MALL = 20
const BEACH = 21
const MONTANA = 22
const CASINO = 23
const CITY = 24
const AGARTHA = 25
# Preserve the original wire IDs and record keys even when courses are archived.
const ACTIVE = [PRISON,FIUME,HYPERBOREA,WARSAW,MALL,BEACH,MONTANA,CASINO,CITY,AGARTHA]
const CUP = "Aurora"
const THEMES = ["park","farm","palm","desert","city","snow","desert","autumn",
	"arena","ice","garden","lava","jungle","pine","ghost","space","prison","fiume","hyperborea","warsaw","mall","beach","montana","casino","city","agartha"]
# sky, horizon, ground, foliage, highlands, asphalt, racing stripe
const PALETTE = [
	["1067ed","b5ebff","83df1b","58c51f","39aa50","9b9b97","f72610"],
	["49a8ff","fff4bb","aada44","6bb333","51ac6c","585973","ff9132"],
	["219fff","abfffb","ffda81","26c881","55bda3","537298","ff5161"],
	["ee6b55","ffed99","e89b56","57ac76","c8543d","644957","ffcb32"],
	["141547","b95894","414067","6260ab","363872","343453","fb459d"],
	["4984d9","dfffff","eaffff","369db9","89b9eb","6881aa","ea3666"],
	["fc815c","ffde9a","dc8550","ffb633","ab5041","634750","ffcc47"],
	["559af2","ffedc7","ffbd55","fa653b","b48074","545679","ff433b"],
	["252258","ff796f","603d77","b36586","583574","493959","fd6445"],
	["3775c4","f1fffa","a2edff","89c6ff","7598ea","5a8caf","23fcff"],
	["458cff","ffdeec","84d767","fb88bf","62bbb2","605576","ff5676"],
	["290f36","ff6639","542c40","9a4156","843746","392e43","ff641f"],
	["009bce","faffbb","62c648","119662","298776","426067","ffbc37"],
	["448bdd","ffe6b4","9ac854","228b71","548a83","58576c","ffb73a"],
	["18143d","9786c5","564a76","9269a2","48406c","584762","7df7ce"],
	["0b092f","49289e","363070","b85fe6","272464","2a285c","61edff"],
	["327ec6","ffebcc","9bab58","718d39","617f76","726d70","dc482c"],
	["2876ae","ffe1b6","c4ae91","486d55","668399","716b68","12768b"],
	["254780","ffccb7","dbe8ff","7edacf","8a87af","7096c6","157692"],
	["41444d","ada59a","776e65","443e36","716b67","484547","d57b32"],
	["53b3ef","ffe9d5","ffbe9d","50d2ce","8971ad","fff1d2","ed4176"],
	["508197","c0d8d2","b9a17c","8f966a","6e8d90","e7c696","bc4935"],
	["3a82b0","ffe5bb","819348","25543d","537781","ad8050","c06023"],
	["1a1031","3e1534","261732","fed25c","891334","791631","f0b133"],
	["4b91df","ffd5ae","898292","4fa049","778cba","494659","ea3540"],
	["407eba","c5e1ef","ddf3fa","339543","6485b0","b4dcef","188aca"]]
const MILK = Color("fffbed")
const NAVY = Color("202442")
var id: int
var theme: String
var points := PackedVector3Array()
var rights := PackedVector3Array()
var step: float
var length: float
var finish_distance: float
var bounds: Rect2
var minimap := PackedVector2Array()
var pads = []
var mall
var beach
var city_guests = []
var spectator_groups = []
var mammoth_mesh: Mesh
var boxes = []
var rng := RandomNumberGenerator.new()
var palette = []
var low: float
var high: float
var g = Geo.new()
var ocean: bool
var bridges = {}
var dark: bool

func setup(index: int, data):
	id = index
	theme = THEMES[id]
	ocean = theme in ["palm","ice","ghost","lava","space"]
	dark = id!=CITY and theme in ["city","arena","lava","ghost","space"]
	for value in PALETTE[id]:
		palette.append(Color(value))
	rng.seed = 93481+id
	for i in data.bridges:
		bridges[int(i)] = true
	step = data.step
	for p in data.points:
		points.append(Vector3(p[0],p[1],p[2]))
	length = points.size()*step
	finish_distance = length*Agartha.FINISH if id==AGARTHA else length
	low = points[0].y
	high = low
	bounds = Rect2(Vector2(points[0].x,points[0].z),Vector2.ZERO)
	for i in points.size():
		var p = points[i]
		var tangent = points[(i+1)%points.size()]-points[i-1]
		rights.append(tangent.cross(Vector3.UP).normalized())
		low = minf(low,p.y)
		high = maxf(high,p.y)
		bounds = bounds.expand(Vector2(p.x,p.z))
	for i in range(0,ceili(finish_distance/step),4):
		minimap.append(map_at(i*step))
	minimap.append(map_at(finish_distance))
	if id == AGARTHA:
		for j in 11:
			add_boxes(finish_distance*(j+0.38)/11.0)
	elif id == CITY:
		for j in 11:
			add_boxes(length*(j+0.38)/11.0)
	elif id == BEACH:
		beach = Beach.new()
		beach.setup(self,data)
	elif id == CASINO:
		for j in 9:
			add_boxes(length*(j+0.24)/9.0)
	elif id == MALL:
		mall = Mall.new()
		add_child(mall)
		mall.setup(self,data)
	elif id == PRISON:
		Prison.place_items(self)
	elif id == HYPERBOREA:
		Hyperborea.place_items(self)
	else:
		var count = maxi(3,roundi(length/322))
		for i in count:
			add_boxes(length*(i+0.29)/count)
			pads.append(Vector2(length*(i+0.73)/count,3.8 if i%2 else -3.8))
	make_sky()
	build_road()

func add_boxes(s: float):
	for lane in [-5.7,-1.9,1.9,5.7]:
		boxes.append(Vector2(s,lane))

func map_at(s: float) -> Vector2:
	var p = center(s)
	return (Vector2(p.x,p.z)-bounds.get_center())/maxf(bounds.size.x,bounds.size.y)

func center(s: float) -> Vector3:
	var t = fposmod(s,length)/step
	var i = int(t)%points.size()
	return points[i].lerp(points[(i+1)%points.size()],t-floor(t))

func right(s: float) -> Vector3:
	var t = fposmod(s,length)/step
	var i = int(t)%points.size()
	return rights[i].lerp(rights[(i+1)%points.size()],t-floor(t)).normalized()

func at(s: float,x := 0.0,h := 0.0) -> Vector3:
	return center(s)+right(s)*x+Vector3.UP*h

func pose(s: float,x := 0.0,h := 0.0) -> Transform3D:
	var forward = (center(s+1.6)-center(s-1.6)).normalized()
	return Transform3D(Basis.looking_at(forward),at(s,x,h))

func bend(s: float,span := 6.0) -> float:
	var a = right(s-span*0.5)
	var b = right(s+span*0.5)
	return (a.x*b.z-a.z*b.x)/span

func gap(a: float,b: float) -> float:
	return wrapf(a-b,-length*0.5,length*0.5)

func make_sky():
	var world = WorldEnvironment.new()
	var env = Environment.new()
	world.environment = env
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky = ShaderMaterial.new()
	sky.shader = SKY
	sky.set_shader_parameter("solar",preload("res://solar.png"))
	sky.set_shader_parameter("zenith",palette[0])
	sky.set_shader_parameter("haze",palette[1])
	sky.set_shader_parameter("ridge",palette[4])
	sky.set_shader_parameter("night",dark)
	sky.set_shader_parameter("hollow",id==AGARTHA)
	sky.set_shader_parameter("downtown",id==CITY)
	sky.set_shader_parameter("polar",id==HYPERBOREA)
	sky.set_shader_parameter("overcast",id in [WARSAW,BEACH])
	env.sky.sky_material = sky
	env.fog_enabled = true
	env.fog_sky_affect = 0
	env.fog_light_color = palette[1]
	env.fog_light_energy = 1.0
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 67
	env.fog_depth_end = 292
	env.fog_depth_curve = 1.1
	if id==CITY:
		env.fog_depth_end = 385
	elif id==BEACH:
		env.fog_depth_begin = 33
		env.fog_depth_end = 212
	elif id==WARSAW:
		env.fog_depth_begin = 12
		env.fog_depth_end = 145
		env.fog_depth_curve = 0.88
	add_child(world)
	var c = bounds.get_center()
	var origin = Vector3(c.x,low-4,c.y)
	var floor_color = palette[2].darkened(0.06)
	if ocean:
		floor_color = {"palm":Color("22d7d4"),"ice":Color("61bfea"),"ghost":Color("393362"),"lava":Color("ff4a24"),"space":Color("160e37")}[theme]
	g.box(origin-Vector3.UP*2,Vector3(2500,4,2500),floor_color)
	var radius = bounds.size.length()*0.49
	if not dark and id < PRISON:
		for i in 8:
			var p = origin+Basis(Vector3.UP,TAU*i/8).z*radius*0.65+Vector3.UP*(high-low+rng.randf_range(22,47))
			var col = [Color("ff444c"),Color("ffbd28"),Color("395fea")][i%3]
			g.ball(p,Vector3(4.6,5.75,4.6),col,12,8)
			g.tube(p,4.57,4.57,1.45,MILK,12)
			g.tube(p-Vector3.UP*4,1.2,3.7,4,col,12)
			g.box(p-Vector3.UP*6.8,Vector3(1.7,1.5,1.7),Color("814731"))
	g.finish(self)

func band(i: int,l: float,r: float,y: float,h: float,col: Color,tile := 0,period := 4):
	var j = (i+1)%points.size()
	var a = points[i]+rights[i]*l+Vector3.UP*y
	var b = points[i]+rights[i]*r+Vector3.UP*h
	var c = points[j]+rights[j]*r+Vector3.UP*h
	var d = points[j]+rights[j]*l+Vector3.UP*y
	if tile:
		g.tile(a,b,c,d,col,tile,float(i%period)/period,float(i%period+1)/period,tile==Tiles.BLOCK)
	else:
		g.quad(a,b,c,d,col)

func build_road():
	for i in points.size():
		var s = i*step
		if id==AGARTHA and s>finish_distance+48 and s<length-24:
			continue
		var stripe = palette[6]
		if theme == "space":
			stripe = Color.from_hsv(fposmod(i*0.008,1.0),0.72,1.0)
		var road = palette[5].lightened(0.13 if id!=0 else 0)
		if id == PRISON and absf(s+step*0.5-Prison.GATEHOUSE_S)<6.0:
			road = road.darkened(0.4)
		var surface = Tiles.ROAD
		if id==MONTANA and bridges.has(i):
			surface = Tiles.WOOD
			road = Color("976541")
		if id==HYPERBOREA:
			surface = Tiles.ICE
		elif theme == "space":
			road = road.lerp(stripe,0.82)
			surface = Tiles.PRISM
		elif theme == "ghost":
			road = Color("ab6843")
			surface = Tiles.WOOD
		elif theme in ["ice","snow"]:
			road = Color("b2d8fa")
			surface = Tiles.ICE
		elif theme in ["lava","garden","fiume","warsaw"]:
			surface = Tiles.BRICK
		elif theme in ["desert","farm","palm","jungle","arena"]:
			road = [Color("df9653"),Color("dbad72"),Color("ffde89"),Color("c27b47"),Color("d99d57")][["desert","farm","palm","jungle","arena"].find(theme)]
		band(i,-10.65,10.65,-0.43,-0.43,NAVY)
		for side in [-1,1]:
			if id==AGARTHA:
				Agartha.section(self,i,side)
			elif id==CITY:
				City.section(self,i,side)
			elif id==CASINO:
				Casino.section(self,i,side)
			elif not beach:
				if mall:
					mall.section(i,side)
				else:
					band(i,0,side*7.9,0,0,road,surface)
				band(i,side*7.22,side*7.5,0.018,0.018,MILK)
				band(i,side*7.5,side*8.46,0.027,0.027,stripe if i%2 else MILK,Tiles.BLOCK,1)
				band(i,side*8,side*10.8,-0.02,-0.02,palette[2],0 if mall else Tiles.GRASS,2)
			if beach:
				beach.shore(i,side)
			elif id!=PRISON and id!=CASINO and id!=CITY and id!=AGARTHA:
				var block = WALL[(i/2)%4] if theme in ["park","garden","autumn","arena","farm"] else (stripe if i%4<2 else MILK)
				band(i,side*10.59,side*10.59,-0.44,0.85,block,Tiles.BLOCK,2)
				band(i,side*10.56,side*10.97,0.86,0.86,block.lightened(0.36))
			if not ocean and id < PRISON and not bridges.has(i):
				band(i,side*10.72,side*20,-0.07,-1.45,palette[2],Tiles.GRASS)
				band(i,side*20,side*30,-1.45,low-points[i].y-4.1,palette[2].darkened(0.04),Tiles.GRASS)
			if (not beach or beach.width(s,side)==0) and i%4 == 0 and absf(bend(s)) > (0.013 if id==HYPERBOREA else 0.019) and bend(s)*side < 0:
				g.frame = pose(s,side*(10.3 if id==PRISON else 10.8),1.24)
				g.box(Vector3.ZERO,Vector3(1.45,1.27,0.14),NAVY)
				for k in [-1,1]:
					g.box(Vector3(0,k*0.21,0.09),Vector3(0.85,0.24,0.06),Color("ffe545"),Basis(Vector3.BACK,k*side*0.58))
				g.frame = Transform3D.IDENTITY
			if id < PRISON and not bridges.has(i) and i%5 == (2 if side == 1 else 0):
				decorate(s,side)
		if i%40 == 39:
			g.finish(self,365.0)
	if g.vertices.size():
		g.finish(self,365.0)
	for pad in pads:
		for j in range(-3,3):
			var a = pad.x+j*1.35
			var b = a+1.35
			for side in [-1,1]:
				var x = pad.y+side*2.35
				g.quad(at(a,x,0.08),at(a+0.9,pad.y,0.08),at(b+0.9,pad.y,0.08),at(b,x,0.08),Color("ff7226") if j%2 else Color("fff44a"))
	if beach:
		beach.build()
	elif id==AGARTHA:
		Agartha.new().build(self)
	elif id==CITY:
		City.new().build(self)
	elif id==CASINO:
		Casino.new().build(self)
	elif mall:
		mall.build()
	elif id == PRISON:
		Prison.new().build(self)
	elif id == FIUME:
		Fiume.new().build(self)
	elif id == WARSAW:
		Warsaw.new().build(self)
	elif id == MONTANA:
		Montana.new().build(self)
	elif id == HYPERBOREA:
		Hyperborea.new().build(self)
	if not trees.is_empty():
		var foliage = MultiMeshInstance3D.new()
		foliage.multimesh = MultiMesh.new()
		foliage.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		foliage.multimesh.mesh = Trees.tree("jungle" if id==AGARTHA else theme,palette[3])
		foliage.multimesh.instance_count = trees.size()
		for j in trees.size():
			foliage.multimesh.set_instance_transform(j,trees[j])
		add_child(foliage)
	start_line()
	g.finish(self)

func decorate(s: float,side: int):
	var x = side*rng.randf_range(14,19)
	var p = at(s,x)
	# Keep trees and buildings clear of the driving surface at switchbacks.
	for j in range(0,points.size(),4):
		var d = points[j]-p
		if d.x*d.x+d.z*d.z < 13.4*13.4:
			return
	var h = rng.randf_range(3.8,8.5)
	var col = palette[3].lightened(rng.randf()*0.2)
	g.frame = Transform3D(Basis.looking_at(right(s).cross(Vector3.UP)*-1),p)
	if dark or theme == "ice":
		if theme == "city" or theme == "lava":
			h *= rng.randf_range(1.5,3.9)
			g.box(Vector3(0,h*0.5-2,0),Vector3(5.4,h+4,6.6),palette[4])
			for j in range(1,int(h),3):
				g.box(Vector3(-side*2.74,j,0),Vector3(0.12,0.48,5),palette[6] if j%2 else Color("f5cd73"))
		elif theme == "ice":
			g.tube(Vector3(0,1,0),4,0.14,h+8,col,5)
		elif theme != "space":
			g.box(Vector3(0,1.5,0),Vector3(0.24,12,0.24),NAVY)
			g.box(Vector3(0,7.5,0),Vector3(3.6,1,0.6),MILK)
			g.box(Vector3(0,3,0),Vector3(0.41,2,0.41),palette[6])
		else:
			g.tube(Vector3(0,1,0),1.9,0,h,col,5)
			g.tube(Vector3(0,1-h,0),0,1.9,h,col,5)
	elif theme == "desert":
		g.tube(Vector3(0,h*0.32-1.5,0),2.9,1.7,h+2,palette[4],7)
		g.tube(Vector3(0,h*0.82-0.8,0),1.95,1.79,0.63,palette[2],7)
	else:
		var scale_factor = rng.randf_range(0.75,1.35)
		trees.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale_factor),p-Vector3.UP*0.93))
		g.ball(Vector3(0,-0.78,0),Vector3(3.2,0.28,2.4),palette[2].darkened(0.38),7,4)
	g.frame = Transform3D.IDENTITY

func start_line():
	g.frame = pose(0)
	for j in 32:
		for k in 3:
			g.box(Vector3(j*0.5-7.75,0.028,k*0.5-0.5),Vector3(0.5,0.03,0.5),MILK if (j+k)%2 else NAVY)
	if id in [PRISON,HYPERBOREA,WARSAW,MALL,BEACH,MONTANA,CASINO,CITY,AGARTHA]:
		g.frame = Transform3D.IDENTITY
		return
	for side in [-1,1]:
		g.box(Vector3(side*9.33,3,0),Vector3(0.9,7.6,1.2),NAVY)
		g.box(Vector3(side*9.33,2.7,0),Vector3(1.16,4.3,1.35),palette[6])
		for j in 8:
			var s = 13+j*9
			g.frame = pose(s,side*10.8)
			g.box(Vector3(0,2.7,0),Vector3(0.11,5.4,0.11),MILK)
			g.box(Vector3(0,4.2,0),Vector3(0.14,2.6,1.56),palette[6] if j%2 else Color("ffd42c"))
			g.box(Vector3(0,3.6,0),Vector3(0.17,0.35,1.57),MILK)
		g.frame = pose(0)
		for j in 8:
			for k in 4:
				g.box(Vector3(side*(6.3+j*0.45),5.9+k*0.45,0.59),Vector3(0.45,0.45,0.06),MILK if (j+k)%2 else NAVY)
	g.box(Vector3(0,6.56,0),Vector3(20,1.95,1.1),NAVY)
	g.box(Vector3(0,7.57,0),Vector3(20.3,0.21,1.22),palette[6])
	var title = Label3D.new()
	title.text = "ARYAN KART"
	title.font = preload("res://pixel_font.gd").make()
	title.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	title.font_size = 92
	title.pixel_size = 0.013
	title.modulate = Color("ffe23b")
	title.no_depth_test = false
	title.shaded = false
	title.transform = pose(0)*Transform3D(Basis.IDENTITY,Vector3(0,6.52,0.588))
	add_child(title)
	g.frame = Transform3D.IDENTITY
