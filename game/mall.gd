extends Node3D
const Geo = preload("res://geometry.gd")
const Walker = preload("res://shopper.gd")
const INK = Color("252246")
const CREAM = Color("fff5d8")
const GOLD = Color("ffb735")
const MINT = Color("35e2c6")
const ROSE = Color("ff4074")
const SIGNS = ["SODA POP","PIXEL","GELATO","KICKS","STAR TOYS","BLOOM"]
const TINT = [ROSE,Color("7953ca"),Color("ff8360"),Color("168bb9"),Color("e95087"),Color("009589")]
# First bay, wall side, paint atlas row. Prefer the outside of turns.
const MURALS = {
	12:[1,0],104:[-1,1],180:[1,3],228:[-1,2],320:[1,1],
	452:[1,2],552:[-1,0],644:[1,3],764:[-1,1],820:[-1,2]
}
var paint_rng = RandomNumberGenerator.new()
var track
var g = Geo.new()
var lifts = []
var jumps = []
var descent
var walkers = []

# The upper gallery crosses the start avenue 15 metres above it.
static func course():
	var path = Curve2D.new()
	path.bake_interval = 0.35
	for k in [[0,85,0,-1,24],[0,-142,0,-1,43],[68,-210,1,0,38],
			[139,-171,1,1,34],[211,-140,1,0,26],[279,-77,0,1,35],
			[218,0,-1,0,42],[-157,0,-1,0,38],[-228,68,0,1,42],
			[-179,128,1,0,30],[-114,94,1,0,26],[-70,137,0,1,24],
			[-115,182,-1,0,25],[-194,182,-1,0,25],[-246,234,0,1,30],
			[-178,302,1,0,39],[-82,302,1,0,32],[0,220,0,-1,45],[0,85,0,-1,24]]:
		var v = Vector2(k[2],k[3]).normalized()*k[4]
		path.add_point(Vector2(k[0],k[1]),-v,v)
	var length = path.get_baked_length()
	var count = roundi(length/2.5)
	var up = [Vector2(123,209),Vector2(path.get_closest_offset(Vector2(-36,0)),path.get_closest_offset(Vector2(-135,0)))]
	var down = Vector2(path.get_closest_offset(Vector2(-114,94)),path.get_closest_offset(Vector2(-178,302)))
	var points = []
	for i in count:
		var s = i*length/count
		var p = path.sample_baked(s)
		var y = 15*smoothstep(up[0].x,up[0].y,s)+13*smoothstep(up[1].x,up[1].y,s)-28*smoothstep(down.x,down.y,s)
		points.append([p.x,y,p.y])
	return {"points":points,"step":length/count,"bridges":[],"lifts":up,"descent":down,
		"jumps":[Vector3(path.get_closest_offset(Vector2(143,0)),0,7.3),
			Vector3(path.get_closest_offset(Vector2(-149,182)),3.6,3.55),
			Vector3(length-99,-3.6,3.55)]}

func setup(t,data):
	track = t
	lifts = data.lifts
	jumps = data.jumps
	descent = data.descent
	for s in [38.0,265.0,jumps[0].x-75,lifts[1].x-82,lifts[1].y+92,descent.x+65,descent.y+48]:
		track.add_boxes(s)
	for p in [Vector2(320,-3.4),Vector2(jumps[0].x-38,3.4),Vector2(lifts[1].y+35,-3.4),Vector2(track.length-137,-3.6)]:
		track.pads.append(p)

func lift_at(s):
	for i in lifts.size():
		if s>=lifts[i].x and s<lifts[i].y:
			return 1 if i==0 else -1
	return 0

func ride(r,dt,pressed):
	if r.air.airborne or r.speed<=0 or r.spin>0:
		return
	var s = fposmod(r.distance,track.length)
	var belt = lift_at(s)
	if belt and absf(r.x)<7.8:
		# The mint lane carries karts uphill. The opposite belt resists them.
		if r.x*belt>0:
			r.boost = maxf(r.boost,dt+0.12)
		elif r.boost<=0:
			r.speed = move_toward(r.speed,minf(24,r.speed),dt*29)
	for ramp in jumps:
		var d = s-ramp.x
		if absf(r.x-ramp.y)>ramp.z:
			continue
		if d>=-9 and d<0:
			r.height = 1.15*(1.0+d/9.0)
			# A tap in the last tenth of a second takes off from the ramp.
			if pressed and r.speed>10 and -d<=minf(2.5,r.speed*cos(r.angle)*0.1):
				r.air.launch(r,9.3)
		elif d>=0 and d<r.speed*cos(r.angle)*dt+0.001 and r.speed>10:
			r.height = 1.15
			r.air.launch(r,9.3)

func crossing(s):
	var p = track.center(s)
	return absf(p.x)<29 and absf(p.z)<29

# Continuous wall and floor ribbons bend with the racing line.
func section(i,side):
	var s = i*track.step
	var t = track
	var accent = TINT[(i/8)%6]
	for j in 4:
		var a = j*1.98
		var b = (j+1)*1.98
		t.band(i,side*a,side*b,0,0,Color("fcebd9") if (i+j)%2 else Color("f6d8cc"))
	t.band(i,side*10.8,side*19,-0.05,-0.05,Color("f8caaa") if i%2 else Color("ffcfae"))
	t.band(i,side*10.7,side*19,-0.49,-0.49,INK)
	if crossing(s):
		return
	t.band(i,side*18.6,side*18.6,-0.5,15,Color("3a4273"))
	t.band(i,side*17.85,side*17.85,0,5.5,Color("73bed8") if i%3 else Color("89d7dd"))
	t.band(i,side*17.7,side*17.7,0,0.6,INK)
	t.band(i,side*17.4,side*17.4,5.4,7.55,accent)
	t.band(i,side*17.2,side*17.2,5.25,5.44,CREAM)
	t.band(i,side*17.2,side*17.2,7.55,7.82,GOLD)
	t.band(i,side*14,side*19,7.94,7.94,Color("ffcbad"))
	t.band(i,side*14,side*14,7.94,8.52,CREAM)
	t.band(i,side*14,side*14,8.52,8.64,MINT)
	t.band(i,side*18,side*18,9,13,Color("595087") if i%2 else Color("77679b"))
	t.band(i,side*11,side*19,14,14,Color("ffe2be"))
	t.band(i,side*10.8,side*11,14,14,CREAM)
	t.band(i,0,side*11,18,14,Color("9ce1fa") if i%4 else Color("bdf8ff"))
	if i%4==0:
		t.band(i,side*10,side*13,13.94,13.94,Color.WHITE)

func build():
	paint_rng.randomize()
	for i in range(0,track.points.size(),4):
		var s = i*track.step
		if crossing(s):
			continue
		g.frame = track.pose(s)
		for side in [-1,1]:
			bay(i,side)
			if i%12==0 and not (is_mural(i,side) or is_mural(i-4,side) or is_mural(i-8,side)):
				planter(side*12.7)
			if i%8==0:
				var p = Vector3(5.5*side,15.92,0)
				g.box(p,Vector3(11.9,0.34,0.36),CREAM,Basis(Vector3.BACK,-side*0.35))
			if i%8==4 and not lift_at(s):
				var label = Label3D.new()
				label.text = SIGNS[(i/8)%6]
				label.font_size = 48
				label.pixel_size = 0.029
				label.outline_size = 9
				label.outline_modulate = INK
				label.transform = track.pose(s,side*16.98,6.45).rotated_local(Vector3.UP,-side*PI/2)
				label.visibility_range_end = 70
				add_child(label)
		if i%32==0:
			g.finish(self,160)
	if g.vertices.size():
		g.finish(self,160)
	for i in lifts.size():
		escalator(lifts[i],1 if i==0 else -1)
	for ramp in jumps:
		launch_ramp(ramp)
	g.frame = track.pose(0)
	for side in [-1,1]:
		g.tube(Vector3(side*11.4,4,0),0.72,0.72,8,ROSE)
		for j in 5:
			g.tube(Vector3(side*11.4,1+j*1.38,0),0.78,0.78,0.4,GOLD)
	g.box(Vector3(0,7.9,0),Vector3(24,2,1.3),INK)
	for j in 24:
		for k in 2:
			g.box(Vector3(j-11.5,7.4+k,0.7),Vector3(1,1,0.1),CREAM if (j+k)%2 else ROSE)
	g.finish(self,160)
	Walker.populate(self)

func is_mural(i,side):
	return MURALS.has(i) and MURALS[i][0]==side

func shutter(i,side):
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://mall_paint.gdshader")
	mat.set_shader_parameter("paint",preload("res://mall_paint.png"))
	mat.set_shader_parameter("design",float(MURALS[i][1]))
	var hue = paint_rng.randf()
	mat.set_shader_parameter("ink",Color.from_hsv(hue,0.72,1.0))
	mat.set_shader_parameter("shade",Color.from_hsv(fposmod(hue+0.14,1.0),0.98,0.95))
	mat.set_shader_parameter("outline",Color.from_hsv(fposmod(hue+0.56,1.0),0.87,1.0))
	var scale_factor = paint_rng.randf_range(0.86,1.0)
	mat.set_shader_parameter("size",Vector2(scale_factor,scale_factor))
	# Follow the eight wall sections between pillars, including elevation.
	var mesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
	for j in 8:
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			var step = j+corner.x
			var u = step/8.0
			mesh.surface_set_uv(Vector2(1.0-u if side>0 else u,corner.y))
			mesh.surface_add_vertex(track.at((i+step)*track.step,side*16.8,5.25-5.22*corner.y))
	mesh.surface_end()
	var panel = MeshInstance3D.new()
	panel.mesh = mesh
	panel.visibility_range_end = 105
	add_child(panel)

func bay(i,side):
	var x = 16.8*side
	if not is_mural(i-4,side):
		g.box(Vector3(x,4,0),Vector3(0.65,8.1,0.68),CREAM)
		g.box(Vector3(x,4.87,0),Vector3(1.3,0.31,0.96),GOLD)
	g.box(Vector3(14*side,9,0),Vector3(0.16,1.48,0.16),INK)
	g.box(Vector3(14*side,9.67,0),Vector3(0.18,0.16,12),INK)
	g.box(Vector3(16*side,11,0),Vector3(0.4,6,0.45),CREAM)
	g.box(Vector3(16*side,12,0),Vector3(0.5,0.29,12),GOLD)
	if is_mural(i,side):
		shutter(i,side)
		return
	if is_mural(i-4,side):
		return
	var accent = TINT[(i/8)%6]
	# Striped awnings with scalloped fronts, display plinths and merchandise.
	for j in 6:
		var z = (j+0.5)*track.step*4/6
		var c = accent if j%2 else CREAM
		g.box(Vector3(16.2*side,5.1,-z),Vector3(2.6,0.18,1.72),c,Basis(Vector3.BACK,side*0.23))
		g.box(Vector3(14.97*side,4.58,-z),Vector3(0.13,0.5,1.72),c)
	if absf(track.bend(i*track.step))>0.014 or lift_at(i*track.step):
		return
	g.box(Vector3(x,0.54,-4.8),Vector3(1.38,1.02,6),INK)
	for j in 3:
		var p = Vector3(x,1.69,-3-j*1.85)
		var c = TINT[(j+i/4)%6]
		if i%12==0:
			g.tube(p,0.5,0.46,1.42,c,8)
			g.ball(p+Vector3.UP*0.67,Vector3.ONE*0.52,CREAM,7,4)
		else:
			g.box(p,Vector3(1,1.3,1.43),c)
			g.box(p,Vector3(1.04,1.33,0.22),GOLD)

func planter(x):
	var p = Vector3(x,0.55,0)
	g.tube(p,0.57,0.86,1.15,ROSE,8)
	g.tube(p+Vector3.UP*0.5,0.9,0.9,0.19,CREAM,8)
	g.tube(p+Vector3.UP*1.6,0.18,0.11,2.4,Color("905133"),7)
	for j in 7:
		var rot = Basis(Vector3.UP,j*TAU/7)*Basis(Vector3.BACK,0.5+0.27*(j%2))
		var tip = p+Vector3.UP*2.7
		g.tube(tip+rot.y*0.84,0.42,0.03,1.75,Color("1ec780") if j%2 else Color("118971"),4,rot)

func escalator(span,direction):
	var mesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		var steps = ceili((span.y-span.x)/1.2)
		for j in steps:
			for u in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
				var s = lerpf(span.x,span.y,(j+u.y)/steps)
				mesh.surface_set_uv(Vector2(u.x,side*direction*(s-span.x)))
				mesh.surface_set_color(MINT if side==direction else ROSE)
				mesh.surface_add_vertex(track.at(s,side*(0.1+7.13*u.x),0.065))
		for j in 17:
			var s = lerpf(span.x,span.y,(j+0.5)/17.0)
			g.frame = track.pose(s,side*9.3)
			g.box(Vector3(0,1,0),Vector3(0.48,0.27,6.1),INK)
			g.box(Vector3(0,0.49,0),Vector3(0.24,0.9,6.1),MINT if side==direction else ROSE)
	mesh.surface_end()
	var belt = MeshInstance3D.new()
	belt.mesh = mesh
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://escalator.gdshader")
	belt.material_override = mat
	add_child(belt)
	g.finish(self,170)

func launch_ramp(ramp):
	var s = ramp.x
	var w = ramp.z
	g.frame = track.pose(s,ramp.y)
	var a = Vector3(-w,0.055,9)
	var b = Vector3(-w,1.15,0)
	var across = Vector3.RIGHT*w*2
	g.quad(a,b,b+across,a+across,Color("d83e62"))
	g.quad(b,b+across,b+across-Vector3.UP,b-Vector3.UP,INK)
	for side in [-1,1]:
		var edge = across if side>0 else Vector3.ZERO
		g.tri(a+edge,b+edge,b+edge-Vector3.UP,INK)
		for j in 3:
			var p = Vector3(0,1.14-j*0.335,0.42+j*2.75)
			var q = p+Vector3(w*side,-0.17,1.4)
			var d = Vector3(0,-0.13,1.08)
			g.quad(p,q,q+d,p+d,GOLD if j==1 else CREAM)
	g.finish(self,165)

func _process(delta):
	for walker in walkers:
		walker.step(track,delta)
