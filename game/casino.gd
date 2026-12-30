extends RefCounted

const Geo = preload("res://geometry.gd")
const GOLD = Color("ffbf43")
const IVORY = Color("fff3c6")
const WINE = Color("7e143d")
const ONYX = Color("1c1534")
const FELT = Color("077451")
const RED = Color("ee2942")
const AQUA = Color("70ebff")
var g = Geo.new()

# The two galleries meet in an atrium. The outbound road passes below
# the return leg. Resample by arc length so the vehicle speed stays constant.
static func course():
	var path = Curve2D.new()
	for i in 721:
		var a = TAU*i/720.0
		path.add_point(Vector2(203*sin(a),-109*sin(2*a)+19*sin(3*a)))
	var length = path.get_baked_length()
	var count = roundi(length/2.5)
	var points = []
	for i in count:
		var u = fposmod(float(i)/count-0.09,1.0)
		var p = path.sample_baked(length*u)
		var y = 18.0*(smoothstep(0.18,0.31,u)-smoothstep(0.72,0.86,u))
		points.append([p.x,y,p.y])
	return {"points":points,"step":length/count,"bridges":[]}

static func atrium(p):
	return absf(p.x)<35 and absf(p.z)<37

static func section(t,i,side):
	var carpet = Color("911936") if t.points[i].y<9 else Color("184a58")
	t.band(i,0,side*7.9,0,0,carpet.lightened(0.036 if i%2 else 0))
	for x in [6.68,7.02]:
		t.band(i,side*x,side*(x+0.09),0.012,0.012,GOLD)
	t.band(i,side*7.4,side*10.65,0,0,ONYX)
	t.band(i,side*10.55,side*10.55,-0.46,0.58,WINE)
	t.band(i,side*10.52,side*10.83,0.59,0.59,GOLD)
	t.band(i,side*10.55,side*10.55,0.49,0.59,GOLD)
	if atrium(t.points[i]):
		return
	t.band(i,side*10.65,side*21,-0.03,-0.03,Color("d4ad87") if i%2 else Color("ffe6bc"))
	t.band(i,side*20,side*20,-0.3,15,Color("321532") if i%4 else WINE)
	t.band(i,side*17,side*20,6.1,6.1,GOLD)
	t.band(i,side*17,side*17,6.1,6.8,WINE)
	t.band(i,side*17,side*17,6.8,7.02,GOLD)
	t.band(i,side*20,side*14,15,15,Color("6d2845"))
	t.band(i,side*14,side*13.7,15,15,IVORY)
	t.band(i,side*13.7,0,15,16,Color("261833") if i%8 else GOLD)

func build(t):
	var n = t.points.size()
	for i in range(0,n,4):
		var s = i*t.step
		if atrium(t.points[i]):
			continue
		var bay = i/4
		for side in [-1,1]:
			g.frame = t.pose(s,side*15.3).rotated_local(Vector3.UP,-side*PI/2)
			var k = (bay+(3 if side==1 else 0))%8
			match k:
				0,4: slots()
				2: table(true)
				6: table(false)
				1,5:
					g.tube(Vector3(0,7.5,-1),0.73,0.61,15,IVORY,10)
					for h in [0.4,1.0,5.7,7.4,13.8,14.6]:
						g.tube(Vector3(0,h,-1),0.98,0.98,0.33,GOLD,10)
				3: fountain()
				_: table(bay%3==0)
			for j in 2:
				var p = Vector3(2.23*j-1.1,0,3.47)
				guest(p,bay*5+j+(1 if side>0 else 0))
		g.frame = t.pose(s)
		if bay%4==0:
			chandelier()
		if bay%6==0:
			g.finish(t,142)
	g.frame = t.pose(0)
	for side in [-1,1]:
		g.tube(Vector3(11.4*side,4.0,0),0.77,0.66,8,GOLD)
	g.box(Vector3(0,7.55,0),Vector3(24,2.4,1.1),WINE)
	for j in 29:
		for y in [6.54,8.56]:
			g.ball(Vector3((j-14)*0.82,y,0.59),Vector3.ONE*0.155,IVORY,6,3)
	var title = Label3D.new()
	title.text = "♦   GRAND   ♦"
	title.font_size = 74
	title.pixel_size = 0.024
	title.modulate = GOLD
	title.transform = t.pose(0,0,7.53).translated_local(Vector3.BACK*0.61)
	title.visibility_range_end = 145
	t.add_child(title)
	g.finish(t,160)
	# A shared ceiling and marble floor enclose the open crossing.
	g.frame = Transform3D.IDENTITY
	g.box(Vector3(0,34.8,0),Vector3(156,0.5,156),ONYX)
	for q in 4:
		g.frame = Transform3D(Basis(Vector3.UP,q*PI/2),Vector3.ZERO)
		# Four curtained recesses between the diagonal roadway openings.
		g.box(Vector3(0,16,49),Vector3(45,37,1),WINE)
		for y in [4,12,22,31]:
			g.box(Vector3(0,y,48.3),Vector3(45,0.43,1),GOLD)
		for x in [-19,-10,0,10,19]:
			g.tube(Vector3(x,16,46.6),1.22,1.04,36,IVORY,10)
			for y in [1,13,22,32]:
				g.tube(Vector3(x,y,46.6),1.54,1.54,0.74,GOLD)
	g.frame = Transform3D.IDENTITY
	g.box(Vector3(0,-1.2,0),Vector3(143,0.5,143),Color("684460"))
	for side in [-1,1]:
		g.frame.origin = Vector3(0,-0.93,side*24)
		fountain()
		g.frame.origin.y = 18
		chandelier()
	g.finish(t,210)

func slots():
	for j in 3:
		var x = (j-1)*1.86
		var coat = [RED,Color("492897"),FELT][j]
		g.box(Vector3(x,1.66,0),Vector3(1.79,3.33,1.44),coat)
		g.box(Vector3(x,2.12,0.74),Vector3(1.71,1.06,0.13),GOLD)
		g.box(Vector3(x,1.39,0.89),Vector3(1.7,0.17,0.61),ONYX)
		g.box(Vector3(x,3.1,0.74),Vector3(1.48,0.32,0.15),IVORY)
		for k in [-1,0,1]:
			var p = Vector3(x+k*0.51,2.12,0.84)
			g.box(p,Vector3(0.45,0.86,0.1),IVORY)
			g.box(p+Vector3.BACK*0.072,Vector3(0.249,0.249,0.044),RED if j==0 or k==0 else ONYX,Basis(Vector3.BACK,PI/4))
			g.ball(Vector3(p.x,1.52,1.01),Vector3.ONE*0.101,GOLD,6,4)
		g.ball(Vector3(x,3.51,0),Vector3.ONE*0.27,RED,8,4)

func table(roulette):
	g.tube(Vector3(0,0.74,0),1.27,0.87,1.5,ONYX)
	g.tube(Vector3(0,1.51,0),2.73,2.75,0.28,GOLD,22)
	g.tube(Vector3(0,1.66,0),2.59,2.59,0.14,FELT,22)
	if roulette:
		g.tube(Vector3(0,1.8,0),1.83,1.92,0.21,ONYX,24)
		for j in 24:
			var rot = Basis(Vector3.UP,j*TAU/24)
			g.box(rot.z*1.41+Vector3.UP*1.94,Vector3(0.34,0.09,0.73),RED if j%2 else ONYX,rot)
		g.tube(Vector3(0,2.04,0),1,0.21,0.42,GOLD)
		g.ball(Vector3(1.3,2.11,0),Vector3.ONE*0.16,IVORY)
	else:
		for j in 5:
			var rot = Basis(Vector3.UP,(j-2)*0.57)
			for k in 2:
				var pos = rot.z*1.68+rot.x*(k-0.5)*0.47+Vector3.UP*1.76
				g.box(pos,Vector3(0.41,0.04,0.63),IVORY,rot)
				g.box(pos+Vector3.UP*0.03,Vector3(0.17,0.04,0.17),RED if k else ONYX,rot*Basis(Vector3.UP,PI/4))
			g.tube(rot.z+Vector3.UP*1.87,0.16,0.16,0.28,RED if j%2 else GOLD)

func chandelier():
	g.tube(Vector3(0,13.7,0),0.12,0.12,4.8,GOLD)
	for j in 3:
		var r = 1.28+j*0.77
		var h = 9+j*1.31
		g.tube(Vector3(0,h,0),r,r,0.25,GOLD,16)
		for k in 12:
			var pos = Vector3(sin(k*PI/6)*r,h-0.5,cos(k*PI/6)*r)
			g.tube(pos,0.05,0.27,1.13,IVORY,5)

func fountain():
	for j in 3:
		var r = 2.71-0.98*j
		var h = 0.61+1.35*j
		g.tube(Vector3(0,h-0.47,0),0.59,0.39,1.37,IVORY)
		g.tube(Vector3(0,h,0),r*0.76,r,0.46,GOLD,16)
		g.tube(Vector3(0,h+0.24,0),r*0.94,r*0.94,0.07,AQUA,16)
		for k in 10:
			var v = Basis(Vector3.UP,k*TAU/10).z
			g.tube(v*r+Vector3.UP*(h-0.34),0.12,0.07,1.14,AQUA,5)
	g.tube(Vector3(0,4.11,0),0.31,0.045,1.35,AQUA)

func guest(p,id):
	var dress = id%2==0
	var cloth = [Color("c82551"),ONYX,Color("008379"),Color("212944"),Color("794393"),Color("efe3c6")][id%6]
	var skin = [Color("f9ba88"),Color("a66646"),Color("ffdab5")][id%3]
	g.tube(p+Vector3.UP*0.84,0.51 if dress else 0.36,0.29,1.64,cloth,8)
	g.tri(p+Vector3(-0.2,1.56,0.28),p+Vector3(0.2,1.56,0.28),p+Vector3(0,1.01,0.38),IVORY)
	g.ball(p+Vector3(0,1.46,0.316),Vector3(0.15,0.077,0.08),GOLD if dress else RED,6,4)
	g.ball(p+Vector3.UP*2.03,Vector3(0.46,0.53,0.45),skin,9,5)
	g.ball(p+Vector3(0,2.29,-0.08),Vector3(0.49,0.31,0.49),Color("492526") if id%3 else GOLD,8,4)
	if dress:
		g.ball(p+Vector3(0,2.58,-0.18),Vector3.ONE*0.26,Color("492526"),7,4)
	elif id%3:
		g.tube(p+Vector3.UP*2.37,0.62,0.62,0.09,ONYX)
		g.tube(p+Vector3.UP*2.61,0.44,0.48,0.49,ONYX)
	for s in [-1,1]:
		g.ball(p+Vector3(s*0.161,2.08,0.409),Vector3(0.046,0.09,0.04),ONYX,5,3)
		g.tube(p+Vector3(s*0.38,1.19,0),0.089,0.112,0.7,cloth,6)
		g.ball(p+Vector3(s*0.38,0.87,0),Vector3.ONE*0.12,skin,6,4)
		if dress:
			g.ball(p+Vector3(s*0.446,1.9,0.08),Vector3.ONE*0.075,GOLD,6,3)
