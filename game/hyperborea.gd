extends RefCounted

const Geo = preload("res://geometry.gd")
const SNOW = Color("fff5ed")
const FROST = Color("c2d6f6")
const STONE = Color("7b8eb6")
const SHADE = Color("394572")
const NIGHT = Color("212950")
const GOLD = Color("ffbf56")
const GLOW = Color("fff3ac")
const BLUE = Color("167e9e")
const COPPER = Color("c76b55")
const PIPE = Basis(Vector3.RIGHT,PI/2)
var track
var g = Geo.new()

# Build a closed centreline from straight distances and signed circular turns.
# Positive angles turn right. The final sweep is tangent to the starting grid.
static func course():
	var path = Curve2D.new()
	path.bake_interval = 0.4
	var p = Vector2.ZERO
	var forward = Vector2.UP
	path.add_point(p)
	for part in [[160,0],[68,90],[75,0],[50,-60],[50,60],[40,0],
			[40,180],[120,0],[55,-180],[136,0],[57,90],[110,0],
			[73,90],[27,0],[72,-45],[72,45]]:
		var radius = part[0]
		var angle = deg_to_rad(part[1])
		if angle==0:
			p += forward*radius
			path.add_point(p)
		else:
			var side = forward.rotated(PI/2)*signf(angle)*radius
			var pivot = p+side
			var steps = ceili(absf(angle)*radius)
			for j in range(1,steps+1):
				p = pivot-side.rotated(angle*j/steps)
				path.add_point(p)
			forward = forward.rotated(angle)
	var turn = Vector2(80,p.y-80)
	for j in 121:
		path.add_point(turn+Vector2.DOWN.rotated(PI*0.5*j/120)*80)
	path.add_point(Vector2.ZERO)
	var length = path.get_baked_length()
	var count = roundi(length/2.4)
	var points = []
	for i in count:
		var s = length*i/count
		var point = path.sample_baked(s)
		# High citadel, low frozen lake, then the elevated southern causeway.
		var y = 16.0*(smoothstep(185,454,s)-smoothstep(626,865,s))
		y += 22.0*(smoothstep(980,1260,s)-smoothstep(1410,1690,s))
		points.append([point.x,y,point.y])
	return {"points":points,"step":length/count,"bridges":[]}

static func place_items(t):
	for s in [110,312,481,677,959,1210,1430,1680]:
		t.add_boxes(s)
	for pad in [Vector2(276,-4),Vector2(462,3.8),Vector2(626,-4),Vector2(911,4),
			Vector2(1145,-3.8),Vector2(1368,-4),Vector2(1510,3.8),Vector2(1706,-3.8)]:
		t.pads.append(pad)

func flush():
	g.frame = Transform3D.IDENTITY
	if g.vertices.size():
		g.finish(track,420)

func build(t):
	track = t
	# Snow banks connect to the frozen sea beneath the high sections.
	for i in t.points.size():
		for side in [-1,1]:
			t.band(i,side*10.7,side*15,-0.06,-0.55,FROST)
			t.band(i,side*15,side*22,-0.55,-4.2-t.points[i].y,STONE)
		if i%50==49:
			t.g.finish(t,370)
	# Terraced temples beside the processional avenue and inside the two loops.
	for site in [Vector3(-54,0,-94),Vector3(-79,0,-173),Vector3(67,0,-146),
			Vector3(242,16,-238),Vector3(164,1,-144),Vector3(285,20,65),
			Vector3(48,0,85),Vector3(196,0,225)]:
		temple(site,1.35 if site.x<0 else 1.0)
		flush()
	# Keep large silhouettes apart, especially at the hairpins.
	for i in 55:
		var s = (i+0.4)*t.length/55
		var side = -1 if i%2 else 1
		var pos = t.at(s,side*t.rng.randf_range(24,41))
		if clear_of_road(pos,21) and s>170 and not (1120<s and s<1250):
			tower(pos,t.rng.randf_range(0.65,1.3),i%3)
		if i%5==4:
			flush()
	# The high road crosses a field of translucent-looking blue ice spires.
	for i in 88:
		var s = (i+0.2)*t.length/88
		var side = 1 if i%2 else -1
		var base = t.at(s,side*18,-3)
		if s>175 and clear_of_road(base,15) and not (1120<s and s<1250):
			for j in 3:
				var h = t.rng.randf_range(4,13)
				var p = base+Vector3(j*1.35,h*0.5,j*1.1)
				g.tube(p,2.1,0.12,h,Color("79bddc") if j!=1 else FROST,5,Basis(Vector3.BACK,side*0.15))
		if i%12==11:
			flush()
	# One gate over the start stripe. Keep the rest of the sky open.
	g.frame = t.pose(0)
	arch()
	flush()
	for site in [Vector3(-23,0,-34),Vector3(-25,0,-142),Vector3(28,0,-158),
			Vector3(-109,0,-87),Vector3(-128,0,-147),Vector3(-45,0,-206)]:
		tower(site,1.6 if site.x<-70 else 0.84,0)
		flush()
	# Longhouses flank the avenue and crown the summit, facing the incoming lane.
	for site in [Vector3(31,0,-68),Vector3(32,0,-119),Vector3(-32,0,-211)]:
		g.frame = Transform3D(Basis(Vector3.UP,-0.23 if site.x>0 else 0.22),site)
		hall()
		flush()
	for side in [-1,1]:
		g.frame = t.pose(1164,side*33).rotated_local(Vector3.UP,-side*0.26)
		hall()
		flush()
		tower(t.at(1222,side*23),0.87,0)
		flush()
	# Keep one local-space copy for the smaller moving herd on the road.
	g.frame = Transform3D.IDENTITY
	mammoth()
	var calf = g.finish(t)
	t.mammoth_mesh = calf.mesh
	calf.free()
	# Mammoths and sleds follow the packed snow beside the opening straight.
	for i in 7:
		g.frame = t.pose(18+i*19,14.4,-0.34).rotated_local(Vector3.UP,PI)
		mammoth()
		g.box(Vector3(0,0.45,7),Vector3(2.4,0.65,4.2),Color("884938"))
		g.tube(Vector3(0,1.15,7),1.25,0.86,1.05,Color("cea077"),8)
		for side in [-1,1]:
			g.box(Vector3(side*0.91,0.2,7),Vector3(0.19,0.25,5.1),NIGHT)
			g.box(Vector3(side*0.96,0.8,3.2),Vector3(0.085,0.09,4.8),GOLD)
		flush()
	for i in range(0,t.points.size(),9):
		for side in [-1,1]:
			g.frame = t.pose(i*t.step,side*11.4)
			g.tube(Vector3(0,1.1,0),0.29,0.18,2.4,NIGHT,6)
			g.tube(Vector3(0,2.36,0),0.37,0.48,0.32,GOLD,6)
			g.tube(Vector3(0,2.87,0),0.46,0.04,0.8,GLOW,6)
		if i%90==0:
			flush()
	flush()

func clear_of_road(p,minimum):
	for j in range(0,track.points.size(),3):
		var d = track.points[j]-p
		if d.x*d.x+d.z*d.z<minimum*minimum:
			return false
	return true

# Raised ribs, tracery and gilt inlays all use the same local XY plane.
func beam(a: Vector3,b: Vector3,width: float,depth: float,color: Color):
	var v = b-a
	g.box((a+b)*0.5,Vector3(v.length()+width*0.25,width,depth),color,Basis(Vector3.BACK,atan2(v.y,v.x)))

func rose(c,r):
	g.tube(c,r,r,0.44,FROST,20,PIPE)
	g.tube(c+Vector3.BACK*0.26,r*0.88,r*0.88,0.22,NIGHT,20,PIPE)
	for i in 12:
		var rot = Basis(Vector3.BACK,TAU*i/12)
		var a = c+Vector3.BACK*0.45
		beam(a,a+rot.x*r*0.91,r*0.067,0.18,STONE)
		g.tri(a+rot.x*r*0.21,a+rot*Vector3(0.69,0.08,0)*r,a+rot*Vector3(0.51,0.22,0)*r,Color("d89b69") if i%2 else FROST)
	g.tube(c+Vector3.BACK*0.61,0.21*r,0.21*r,0.2,GOLD,10,PIPE)

func hall():
	var base = g.frame
	var wall = Color("394b70")
	g.box(Vector3(0,-6,0),Vector3(20,40,36),wall)
	# Curved barrel roof with overlapping snow and patterned slate eaves.
	for side in [-1,1]:
		var last = Vector3(0,29,0)
		for j in range(1,10):
			var t = j/9.0
			var p = Vector3(side*12*sin(t*PI/2),14+15*cos(t*PI/2),0)
			beam(last,p,1.05,40,SNOW if j<7 else STONE)
			beam(last+Vector3.BACK*20.3,p+Vector3.BACK*20.3,1.5,1.1,NIGHT)
			beam(last+Vector3.BACK*20.92,p+Vector3.BACK*20.92,0.44,0.2,FROST)
			g.tri(Vector3(0,13,18),last+Vector3.BACK*18,p+Vector3.BACK*18,wall)
			last = p
		for j in 4:
			var x = side*(1.3+j*2.7)
			g.box(Vector3(x,5,18.16),Vector3(1.81,10.3,0.4),NIGHT)
			beam(Vector3(x-0.88,9.9,18.5),Vector3(x,12.3,18.5),0.42,0.56,FROST)
			beam(Vector3(x+0.88,9.9,18.5),Vector3(x,12.3,18.5),0.42,0.56,FROST)
			g.box(Vector3(x,6.2,18.5),Vector3(0.29,6,0.18),GOLD)
		# Tall swept tips projecting beyond the end of the roof.
		var a = Vector3(side*10,12,19)
		for j in 6:
			var b = a+Vector3(side*(1.75-j*0.22),0.65+j*0.47,0)
			beam(a,b,3.3-j*0.5,3.2,NIGHT)
			beam(a+Vector3.UP*(1.6-j*0.26),b+Vector3.UP*(1.4-j*0.26),0.46,3.4,SNOW)
			a = b
		g.frame = base.rotated_local(Vector3.UP,side*PI/2)
		for j in range(-3,4):
			var x = j*5.25
			g.box(Vector3(x,5.6,10.13),Vector3(4.0,12.8,0.38),NIGHT)
			g.box(Vector3(x,6,10.42),Vector3(1.12,8.5,0.26),Color("bc8562"))
			for k in [-1,1]:
				beam(Vector3(x+2*k,10.6,10.6),Vector3(x,13.4,10.6),0.6,0.75,FROST)
				beam(Vector3(x+2*k,13,12.25),Vector3(x,15,12.25),0.4,0.38,SNOW)
				beam(Vector3(x+2*k,14.4,12.25),Vector3(x,16.4,12.25),0.4,0.38,FROST)
			g.box(Vector3(x+2.6,6,10.9),Vector3(0.85,13,2.4),STONE)
			g.tube(Vector3(x+2.6,14,10.9),1.09,0,4.4,SNOW,6)
		g.frame = base
	rose(Vector3(0,20,18.6),6.15)
	g.tube(Vector3(0,30,18),1.15,0,6,GOLD,7)

func temple(pos,k):
	var base = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*k),pos)
	g.frame = base
	g.box(Vector3(0,-15,0),Vector3(43,30,43),SHADE)
	# Four monumental sloping faces with bands of blockwork and snow buttresses.
	for side in 4:
		g.frame = base.rotated_local(Vector3.UP,side*PI/2)
		for i in 10:
			var r = 21.5-i*1.65
			var top = r-1.65
			var h = i*3.8
			var col = Color("eed5b9") if side in [0,1] else Color("94a4c6")
			g.tile(Vector3(-r,h,r),Vector3(r,h,r),Vector3(top,h+3.8,top),Vector3(-top,h+3.8,top),col,track.Tiles.BRICK,0,1)
			g.box(Vector3(0,h+0.33,r),Vector3(r*2,0.76,1.35),SHADE)
			g.box(Vector3(0,h+0.77,r),Vector3(r*2,0.37,1.51),SNOW)
			for j in range(-int(r/3)+1,int(r/3)):
				g.box(Vector3(j*2.65,h+1.6,r-0.42),Vector3(1.12,0.69,0.76),STONE)
		g.box(Vector3(0,19,13.7),Vector3(4.8,42,1.5),FROST,Basis(Vector3.RIGHT,-0.41))
		for j in [-1,1]:
			g.box(Vector3(j*2.62,19,14.2),Vector3(0.48,42,1.69),SNOW,Basis(Vector3.RIGHT,-0.41))
			g.box(Vector3(j*3.3,40.5,4.6),Vector3(1.9,6.6,1.9),STONE)
	g.frame = base
	g.box(Vector3(0,40,0),Vector3(9,6,9),NIGHT)
	for i in 5:
		g.box(Vector3(0,43.6+i*1.42,0),Vector3(11-i*1.6,1.47,11-i*1.6),SNOW if i%2==0 else STONE)
	g.tube(Vector3(0,51,0),1.65,0,5,GOLD,6)

func tower(pos,k,style):
	g.frame = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*k),pos)
	g.tube(Vector3(0,-8,0),7,5.9,56,STONE,12)
	for y in [4,16,20]:
		g.tube(Vector3(0,y,0),6.6,6.65,0.86,SHADE,12)
		g.tube(Vector3(0,y+0.6,0),6.7,6.57,0.55,SNOW,12)
	for j in 12:
		var rot = Basis(Vector3.UP,TAU*j/12)
		g.box(rot*Vector3(0,12,6.05),Vector3(1.26,4.4,0.4),NIGHT,rot)
		g.box(rot*Vector3(0,12,6.28),Vector3(0.57,3.3,0.25),GLOW,rot)
	if style==0:
		dome(20.8,1.0)
	else:
		g.tube(Vector3(0,30,0),8,0.36,19,SHADE,10)
		for j in 4:
			g.tube(Vector3(0,22+j*4,0),8.6-j*1.68,7.2-j*1.68,2.1,FROST,10)
		g.tube(Vector3(0,36,0),0.73,0.04,13,GOLD,7)

func dome(y,k):
	var radii = [5.4,6.6,7.1,6.9,6.1,4.7,2.8,1.3,0.52,0.24]
	for i in radii.size()-1:
		var col = SHADE if i==0 else (STONE if i==1 else SNOW)
		g.tube(Vector3(0,y+(i+0.5)*1.44*k,0),radii[i]*k,radii[i+1]*k,1.44*k,col,14)
	g.tube(Vector3(0,y+14*k,0),0.49*k,0.045*k,5.6*k,GOLD,7)

func arch():
	var base = g.frame
	for side in [-1,1]:
		g.frame = base.translated_local(Vector3(side*13.4,0,0))
		g.tube(Vector3(0,5,0),2.72,2.37,12,STONE,10)
		for y in [0.7,6.9,10.6]:
			g.tube(Vector3(0,y,0),2.96,2.96,0.45,NIGHT,10)
			g.tube(Vector3(0,y+0.35,0),3.08,2.95,0.34,SNOW,10)
		dome(11,0.43)
		g.frame = base
		# Snow cornice over a pointed arch, with a second rib on its inner edge.
		var a = Vector3(side*11.68,3.8,0)
		for j in range(1,11):
			var t = j/10.0
			var b = Vector3(side*11.68*cos(t*PI*0.5),3.8+6.78*sin(t*PI*0.5)+1.85*t*t,0)
			beam(a,b,1.54,2.7,SHADE)
			beam(a+Vector3.UP*0.84,b+Vector3.UP*0.84,0.51,2.99,SNOW)
			for z in [-1.4,1.4]:
				beam(a+Vector3(0,0,z),b+Vector3(0,0,z),0.26,0.19,GOLD)
			a = b
		for j in 5:
			var x = side*(3.45+j*1.35)
			g.tube(Vector3(x,11.02-j*0.54,0),0.71,0.04,3.6-j*0.24,FROST,7)
	rose(Vector3(0,12.25,1.47),2.56)
	g.frame = base.rotated_local(Vector3.UP,PI)
	rose(Vector3(0,12.25,1.47),2.56)
	g.frame = base

func mammoth():
	var fur = Color("784337")
	g.ball(Vector3(0,2.97,0),Vector3(1.77,1.96,2.64),fur,10,7)
	g.ball(Vector3(0,3.46,-2.14),Vector3(1.48,1.55,1.28),fur,9,6)
	g.box(Vector3(0,4.33,0),Vector3(3.3,0.54,2.81),COPPER)
	for side in [-1,1]:
		for z in [-1.22,1.22]:
			g.tube(Vector3(side*0.91,1.15,z),0.53,0.69,2.63,fur,7)
		g.ball(Vector3(side*1.32,3.42,-1.96),Vector3(0.57,1.1,0.63),fur.darkened(0.26))
		g.ball(Vector3(side*0.89,3.6,-3.08),Vector3.ONE*0.135,NIGHT)
		for j in 6:
			var angle = j*0.42
			g.tube(Vector3(side*(0.78+0.14*j),3.18-sin(angle)*1.46,-4.39+cos(angle)*1.46),0.19-j*0.025,0.21-j*0.025,0.73,SNOW,6,Basis(Vector3.RIGHT,angle))
	g.tube(Vector3(0,2.18,-3.33),0.29,0.54,2.92,fur,7,Basis(Vector3.RIGHT,0.23))
