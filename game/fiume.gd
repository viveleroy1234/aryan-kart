extends RefCounted

const Geo = preload("res://geometry.gd")
const STONE = Color("f5e4bd")
const IRON = Color("24384a")
const ROOF = Color("af5138")
const COPPER = Color("458680")
const PIPE = Basis(Vector3.RIGHT,PI/2)
var g = Geo.new()
var track

# Narrative order follows the lap, not a reconstruction of the street grid.
const STORY = [
	["12 SEP 1919    /    FIUME - RIJEKA","Gabriele D'Annunzio led legionaries into Fiume."],
	["SEP 1919    /    BENITO MUSSOLINI IN MILAN","Mussolini's paper printed D'Annunzio's letters."],
	["20 SEP 1919    /    THE FUND","Mussolini raised money for the occupation."],
	["SEP 1920    /    GOVERNOR'S PALACE","D'Annunzio declared the Regency of Carnaro."],
	["12 NOV 1920    /    TREATY OF RAPALLO","The treaty made Fiume an independent state."],
	["DEC 1920    /    THE BREAK","Mussolini urged D'Annunzio to abandon Fiume."],
	["DEC 1920    /    BLOODY CHRISTMAS","Italian troops forced D'Annunzio out of power."]
]

static func chapter_index(distance,length):
	return int(fposmod(maxf(0,distance),length)/length*STORY.size())%STORY.size()

static func chapter(distance,length):
	return STORY[chapter_index(distance,length)]

static func course():
	var path = Curve2D.new()
	path.bake_interval = 0.5
	path.add_point(Vector2.ZERO)
	# Individual tangent lengths tune the harbour turn, ridge and downhill hook.
	var corners = [Vector2(0,-180),Vector2(155,-180),Vector2(255,-100),
		Vector2(370,-175),Vector2(450,-80),Vector2(440,90),Vector2(300,210),
		Vector2(235,135),Vector2(305,30),Vector2(230,-20),Vector2(0,135)]
	var cuts = [60,45,63,59,53,78,55,43,43,42,79]
	for i in corners.size():
		var corner = corners[i]
		var incoming = (corner-corners[i-1]).normalized()
		var outgoing = (corners[(i+1)%corners.size()]-corner).normalized()
		var angle = incoming.angle_to(outgoing)
		var start = corner-incoming*cuts[i]
		var pivot = start+incoming.orthogonal()*(-cuts[i]/tan(angle*0.5))
		var steps = ceili(absf(angle)*pivot.distance_to(start))
		for j in range(steps+1):
			path.add_point(pivot+(start-pivot).rotated(angle*j/steps))
	path.add_point(Vector2.ZERO)
	var length = path.get_baked_length()
	var count = roundi(length/2.5)
	var points = []
	for i in count:
		var p = path.sample_baked(i*length/count)
		points.append([p.x,elevation(p.x),p.y])
	return {"points":points,"step":length/count,"bridges":[]}

static func elevation(x):
	return 26.0*smoothstep(64,355,x)

func signboard(title,p,width):
	g.box(p,Vector3(width,2.4,0.35),IRON)
	g.box(p+Vector3.UP*1.2,Vector3(width,0.14,0.4),STONE)
	var text = Label3D.new()
	text.text = title
	text.font_size = 64
	text.pixel_size = 0.024
	text.modulate = STONE
	text.outline_size = 0
	text.transform = g.frame*Transform3D(Basis.IDENTITY,p+Vector3.BACK*0.21)
	track.add_child(text)

func house(x,z,yaw,index):
	g.frame = Transform3D(Basis(Vector3.UP,yaw),Vector3(x,elevation(x),z))
	g.box(Vector3(0,-1.25,0),Vector3(19,2.5,12),STONE)
	var color = [Color("de9665"),Color("eac67e"),Color("c67660"),Color("9fb5a4")][index%4]
	var height = 13+4*(index%2)
	g.box(Vector3(0,height*0.5,0),Vector3(19,height,12),color)
	for side in [-1,1]:
		g.box(Vector3(0,height+1.1,side*3.1),Vector3(20,0.55,7),ROOF,Basis(Vector3.RIGHT,side*0.34))
		g.box(Vector3(side*9,0.5*height,6),Vector3(0.65,height,0.6),STONE)
	for floor_id in range(0,height-1,4):
		g.box(Vector3(0,floor_id+0.4,6),Vector3(19,0.36,0.64),STONE)
		for i in range(-2,3):
			var p = Vector3(i*3.5,floor_id+2.35,6.1)
			g.box(p,Vector3(1.65,2.75,0.22),STONE)
			g.box(p+Vector3.BACK*0.15,Vector3(1.32,2.39,0.14),IRON)
			g.box(p+Vector3.BACK*0.25,Vector3(1.33,0.13,0.1),STONE)
			if floor_id==0:
				g.box(p+Vector3(0,1.3,1),Vector3(3.4,0.21,2.2),COPPER if index%2 else ROOF,Basis(Vector3.RIGHT,0.22))
	if index==2 and z==-202:
		signboard("GIORNALI",Vector3(0,5.3,6.4),13)
	g.finish(track,255)

func palace():
	g.frame = Transform3D(Basis(Vector3.UP,0.6),Vector3(155,elevation(155),-18))
	g.box(Vector3(0,-2.5,0),Vector3(55,5,28),STONE)
	g.box(Vector3(0,9,0),Vector3(53,18,16),STONE)
	for i in range(-6,7):
		for h in [3,9,15]:
			g.box(Vector3(4*i,h,8),Vector3(2.1,3.8,0.4),IRON)
			g.box(Vector3(4*i,h+2,8),Vector3(2.9,0.45,0.95),Color.WHITE)
	for h in [0.6,6,12,18]:
		g.box(Vector3(0,h,0),Vector3(54,0.6,17),Color("dac49d"))
	for i in [-2,-1,1,2]:
		g.tube(Vector3(i*4,8,12),0.73,0.59,16,Color.WHITE,10)
	g.box(Vector3(0,16.5,11),Vector3(20,1,6),STONE)
	g.tri(Vector3(-10,17,14),Vector3(10,17,14),Vector3(0,22,14),STONE)
	for i in 6:
		g.box(Vector3(0,0.17*i,18-i),Vector3(21,0.35,1.1),STONE)
	signboard("CARNARO  1920",Vector3(0,7,13),18)
	g.finish(track)

func ship(z):
	g.frame = Transform3D(Basis(Vector3.UP,PI/2),Vector3(-39,-1.5,z))
	g.box(Vector3.ZERO,Vector3(61,5,12),IRON)
	g.box(Vector3(0,2.7,0),Vector3(60,0.5,12),STONE)
	g.box(Vector3(0,5,0),Vector3(35,4,9),Color("e3e1cf"))
	for i in range(-7,8):
		g.tube(Vector3(i*2.15,5,4.6),0.53,0.53,0.24,IRON,9,PIPE)
	for side in [-1,1]:
		g.tube(Vector3(side*6,10,0),2,2,7,ROOF)
		g.tube(Vector3(side*6,13,0),2.1,2.1,1.7,IRON)
		g.tube(Vector3(side*21,11,0),0.32,0.16,18,IRON)
		g.box(Vector3(side*21,16,0),Vector3(7,0.28,0.28),IRON)
	g.finish(track)

func legionary(p,yaw,index):
	var base = g.frame
	g.frame = base*Transform3D(Basis(Vector3.UP,yaw),p)
	var wool = [Color("717763"),Color("535f56"),Color("848875")][index%3]
	var hide = Color("51352a")
	var black = Color("222128")
	var skin = [Color("e1ac84"),Color("c68a62"),Color("e8b99a")][index%3]
	for side in [-1,1]:
		var foot = Vector3(side*0.25,0,side*0.09)
		g.box(foot+Vector3(0,0.12,0.07),Vector3(0.39,0.27,0.58),hide)
		g.tube(foot+Vector3.UP*0.57,0.16,0.2,0.72,wool.darkened(0.3),7)
		g.tube(foot+Vector3.UP*1.03,0.22,0.26,0.55,wool,7)
		g.box(Vector3(side*0.59,1.81,0),Vector3(0.27,0.91,0.42),wool)
		g.box(Vector3(side*0.59,1.31,0.08),Vector3(0.24,0.29,0.29),skin)
	g.box(Vector3(0,1.78,0),Vector3(0.94,1.16,0.59),wool)
	g.box(Vector3(0,1.95,0.32),Vector3(0.14,1.15,0.07),hide,Basis(Vector3.BACK,0.69))
	g.box(Vector3(0,1.56,0),Vector3(1,0.18,0.72),hide)
	g.box(Vector3(0,1.56,0.38),Vector3(0.21,0.15,0.05),Color("cdac62"))
	g.box(Vector3(0,2.29,0.24),Vector3(0.65,0.16,0.22),black)
	g.ball(Vector3(0,2.73,0),Vector3(0.45,0.5,0.43),skin,8,5)
	for side in [-1,1]:
		g.box(Vector3(side*0.16,2.75,0.4),Vector3(0.085,0.12,0.05),black)
	if index%2:
		g.box(Vector3(0,2.57,0.41),Vector3(0.36,0.09,0.06),hide)
	if index%3==0:
		g.tube(Vector3(0,3.04,0),0.53,0.53,0.09,IRON,10)
		g.tube(Vector3(0,3.19,0),0.48,0.33,0.31,wool.darkened(0.25),10)
	else:
		g.tube(Vector3(0,3.18,0),0.46,0.36,0.47,black,10)
		g.box(Vector3(-0.45,3.06,0),Vector3(0.14,0.68,0.15),black)
	if index%4!=0:
		g.box(Vector3(0.69,1.07,0.22),Vector3(0.17,1.98,0.19),hide)
		g.box(Vector3(0.69,2.37,0.22),Vector3(0.085,0.72,0.09),IRON)
	g.frame = base

func checkpoint(s,side):
	g.frame = track.pose(s,side*16)
	g.box(Vector3(0,-2.5,1.5),Vector3(8.5,5,11),STONE)
	var khaki = Color("727353")
	# Canvas-backed transport, steel radiator and lamps facing the grid.
	g.box(Vector3(0,1.1,0),Vector3(3.2,0.65,7),IRON)
	g.box(Vector3(0,2.4,-1.45),Vector3(3.3,2.3,4.1),khaki)
	g.box(Vector3(0,3.55,-1.45),Vector3(3.5,0.24,4.3),Color("afa27b"))
	g.box(Vector3(0,2.2,1.23),Vector3(3,2.1,1.4),khaki)
	g.box(Vector3(0,2.7,1.95),Vector3(2.6,0.89,0.1),IRON)
	g.box(Vector3(0,1.7,2.8),Vector3(2,1.14,1.8),khaki)
	g.box(Vector3(0,1.7,3.74),Vector3(1.34,1,0.12),IRON)
	for direction in [-1,1]:
		g.tube(Vector3(direction*1.12,1.76,3.67),0.25,0.25,0.25,STONE,8,PIPE)
		for z in [-2.3,2.6]:
			g.tube(Vector3(direction*1.55,0.73,z),0.85,0.85,0.52,IRON,12,Basis(Vector3.BACK,PI/2))
	for row in 3:
		for i in 5-row:
			g.box(Vector3((i+row*0.5-2)*1.46,row*0.51+0.2,6),Vector3(1.42,0.52,1),Color("ad9465"))
	for i in 3:
		legionary(Vector3((i-1)*1.7,0,4.7),-0.42,i)
	g.finish(track,210)

func build(circuit):
	track = circuit
	# Cut a level roadbed into the slope. The terrain must clear both edges
	# even when the centreline runs across the gradient.
	var ground = Color("c8b79c")
	for x in range(-15,625,5):
		var a = Vector3(x,elevation(x-13)-0.16,0)
		var b = Vector3(x+5,elevation(x-8)-0.16,0)
		var half = Vector3.BACK*385
		g.quad(a-half,b-half,b+half,a+half,ground)
	for i in track.points.size():
		for side in [-1,1]:
			track.band(i,side*10.65,side*11.1,-0.12,-4.0,STONE)
	track.g.finish(track)
	g.box(Vector3(-14,-2.18,0),Vector3(2,4,770),STONE)
	g.box(Vector3(-315,-3.3,0),Vector3(600,1,780),Color("297e9a"))
	for i in 145:
		g.box(Vector3(-20-(i*29)%117,-2.76,(i*47)%410-205),Vector3(3+i%9,0.1,0.32),Color("6fbec4"))
	for i in range(-16,17):
		g.tube(Vector3(-14,0.55,i*10),0.45,0.38,1.45,IRON)
		g.tube(Vector3(-14,1.3,i*10),0.52,0.52,0.2,STONE)
	g.finish(track)
	ship(-81)
	ship(68)
	for i in 9:
		house(22,-115+i*20,-PI/2,i)
	for i in 10:
		house(60+i*20,-202,0,i)
		house(260+i*20,240,PI,i)
		house(473,-103+i*22,-PI/2,i)
		house(330+i*20,-203,0,i)
	for i in 6:
		house(102+i*23,101-i*13,-0.59+PI,i)
	palace()
	for i in 9:
		legionary(Vector3((i-4)*2.1,1,13.7),0.12*(4-i),i)
	g.finish(track,180)
	for s in [18,51,86,310,526,608,715,946,1090,1200,1310,1410]:
		for i in 6:
			g.frame = track.pose(s+i*2.2,12.65+0.35*(i%2))
			g.box(Vector3(0,-2.5,0),Vector3(3.5,5,2.4),STONE)
			legionary(Vector3.ZERO,-0.94+0.14*(i%3),i)
		g.finish(track,140)
	for s in [250,365,466,820,905,1030,1140,1260,1360]:
		checkpoint(s,1)
	# Cypresses along the outer ridge and the inner boulevard.
	for i in 40:
		var x = 340+i%2*34
		var z = -107+i*6
		g.frame = Transform3D(Basis.IDENTITY,Vector3(x,elevation(x-13),z))
		g.tube(Vector3(0,1.7,0),0.44,0.3,4,Color("684737"),7)
		g.ball(Vector3(0,6,0),Vector3(2.4,5+i%4,2.4),Color("315741") if i%3 else Color("47684a"),7,5)
	g.finish(track,255)
	for i in 68:
		g.frame = track.pose(i*track.length/68,-11.65)
		g.tube(Vector3(0,2.65,0),0.16,0.085,5.3,IRON,6)
		g.tube(Vector3(0,-1.7,0),0.34,0.24,5.4,IRON,8)
		g.tube(Vector3(0,5.72,0),0.36,0.52,0.93,Color("ffdc84"),6)
		g.tube(Vector3(0,6.45,0),0.64,0.05,0.58,IRON,6)
	g.finish(track,215)
	# Civic clock tower and its copper cupola at the first bend.
	g.frame = Transform3D(Basis.IDENTITY,Vector3(8,0,-168))
	g.box(Vector3(0,12,0),Vector3(12,24,12),Color("e2af55"))
	for h in [1,11,16,23]:
		g.box(Vector3(0,h,0),Vector3(13,0.8,13),STONE)
	g.ball(Vector3(0,24,0),Vector3(6.7,7,6.7),COPPER,14)
	g.tube(Vector3(0,32,0),1.2,0.04,6,COPPER)
	g.tube(Vector3(0,19.5,6.1),3,3,0.42,IRON,24,PIPE)
	g.tube(Vector3(0,19.5,6.4),2.75,2.75,0.28,STONE,24,PIPE)
	g.box(Vector3(0,20.6,6.6),Vector3(0.24,2.3,0.18),IRON)
	g.box(Vector3(0.84,19.5,6.6),Vector3(1.85,0.25,0.18),IRON)
	signboard("FIUME  1919",Vector3(0,8,6.3),12)
	g.finish(track)
