extends RefCounted

const Geo = preload("res://geometry.gd")
const Cast = preload("res://cast.gd")
const BLACK = Color("252539")
const GOLD = Color("ffc029")
const WHITE = Color("fff7de")
var g = Geo.new()

static func course():
	# Round each Manhattan block corner with a quadratic arc, then bake by distance.
	var corners = [Vector2(0,-255),Vector2(250,-255),Vector2(250,-108),
		Vector2(108,-108),Vector2(108,20),Vector2(279,154),Vector2(259,270),
		Vector2(-171,270),Vector2(-171,108),Vector2(0,108)]
	var path = Curve2D.new()
	path.add_point(Vector2.ZERO)
	for i in corners.size():
		var p = corners[i]
		var radius = [56,47,51,54,46,54,53,60,55,50][i]
		var a = p+p.direction_to(corners[i-1])*radius
		var b = p+p.direction_to(corners[(i+1)%corners.size()])*radius
		for j in 33:
			var u = j/32.0
			path.add_point(a.lerp(p,u).lerp(p.lerp(b,u),u))
	path.add_point(Vector2.ZERO)
	var length = path.get_baked_length()
	var n = roundi(length/2.5)
	var points = []
	for i in n:
		var p = path.sample_baked(length*i/n)
		var y = 8.0*smoothstep(83,198,p.y)*(1.0-smoothstep(174,253,p.x))
		points.append([p.x,y,p.y])
	return {"points":points,"step":length/n,"bridges":[]}

static func section(t,i,s):
	t.band(i,0,s*10.65,0,0,t.palette[5],t.Tiles.ROAD)
	t.band(i,s*0.08,s*0.21,0.02,0.02,GOLD)
	if i%4<2:
		t.band(i,4.7*s,4.87*s,0.023,0.023,WHITE)
	if i%44 in [8,10,12]:
		t.band(i,0,s*10.5,0.028,0.028,WHITE)
	t.band(i,s*10.57,s*10.57,-0.5,0.57,Color("858996"))
	t.band(i,s*10.56,s*10.86,0.57,0.57,GOLD if i%4<2 else BLACK)
	t.band(i,s*10.86,s*24,0.13,0.13,Color("b1acaa") if i%2 else Color("bfb8b2"))

func build(t):
	for id in [9,7]:
		var guest = Cast.model(t,id,true)
		guest.visibility_range_end = 107
		guest.get_node("Face").visibility_range_end = 88
		t.city_guests.append(guest)
	for side in [-1,1]:
		var tower = Vector3(23*side,-6,-440+side*18)
		g.frame = Transform3D(Basis(Vector3.UP,0.22).scaled(Vector3(1,0.75,1)),tower)
		g.box(Vector3.UP*79,Vector3(32,158,32),Color("69798f"))
		for j in 4:
			var rot = Basis(Vector3.UP,j*PI/2)
			for k in range(-10,11):
				g.box(rot*Vector3(k*1.55,79,16),Vector3(0.65,158,0.45),Color("d4d8df"),rot)
		for y in [52,105,154]:
			g.box(Vector3.UP*y,Vector3(32.8,2,32.8),Color("a6aaba"))
		if side<0:
			smoke(t,g.frame*Vector3(6,158,0))
			g.tube(Vector3.UP*171,0.65,0.22,27,Color("eae7e1"))
	g.finish(t).material_override.disable_fog = true
	# Setback skyline beyond the course, including the pointed midtown spire.
	for j in 84:
		var theta = TAU*j/84
		var p = Vector3(sin(theta)*471,0,-cos(theta)*432)
		if absf(p.x)<54 and p.z<0:
			continue
		var h = t.rng.randf_range(27,73)
		g.frame = Transform3D(Basis.IDENTITY,p)
		var hue = Color("5b6989").lightened(t.rng.randf()*0.32)
		g.box(Vector3.UP*(h*0.5-4),Vector3(32,h+8,29),hue)
		for y in range(4,int(h),5):
			g.box(Vector3.UP*y,Vector3(32.4,1.8,29.4),hue.darkened(0.26))
		if j%7==0:
			for k in 4:
				g.box(Vector3.UP*(h+4+8*k),Vector3(27-k*6,8,26-k*6),hue)
			g.tube(Vector3.UP*(h+42),2,0.16,22,WHITE)
	g.finish(t).material_override.disable_fog = true
	for i in t.points.size():
		var d = i*t.step
		for side in [-1,1]:
			if i%44==8:
				g.frame = t.pose(d,side*11.2)
				g.tube(Vector3.UP*3.5,0.14,0.12,7,BLACK)
				g.box(Vector3(-side*3,6.91,0),Vector3(6,0.19,0.19),BLACK)
				g.box(Vector3(-side*5,6,0),Vector3(0.84,1.8,0.6),GOLD)
				for k in 3:
					g.ball(Vector3(-side*5,6.52-k*0.53,0.32),Vector3(0.23,0.23,0.1),[Color("732b24"),Color("856320"),Color("52ff93")][k],8,4)
			if i%11==0 and absf(t.bend(d))<0.022:
				g.frame = t.pose(d,side*29)
				block(t.rng,side)
			if i%29==6 and absf(t.bend(d))<0.014:
				g.frame = t.pose(d,side*14,0.14)
				taxi()
			if i%22==3:
				for k in 3:
					var template = t.city_guests[(i/22+k)%2]
					var guest = template if i==3 and side==-1 and k<2 else template.duplicate()
					if not guest.get_parent():
						t.add_child(guest)
					guest.transform = t.pose(d+k*1.64,side*(12.4+k%2),0.15)
					guest.rotate_object_local(Vector3.UP,side*1.16)
					guest.scale = Vector3.ONE*(0.89+0.07*k)
		if i%44==43 and g.vertices.size():
			g.finish(t,248)
	if g.vertices.size():
		g.finish(t,248)

func block(rng,side):
	var height = rng.randi_range(5,18)*3.3
	var brick = Color(["a25a48","cd9a72","576580","673e43","938c82"][rng.randi()%5])
	g.box(Vector3(0,height/2-3,0),Vector3(21,height+6,25),brick)
	for y in [4.8,height]:
		g.box(Vector3.UP*y,Vector3(22,0.62,25.9),Color("dcd2b9"))
	for level in range(6,int(height),3):
		for z in range(-10,11,3):
			g.quad(Vector3(-side*10.55,level,z),Vector3(-side*10.55,level+1.93,z),
				Vector3(-side*10.55,level+1.93,z+1.66),Vector3(-side*10.55,level,z+1.66),
				Color("ffe3a2") if rng.randf()<0.23 else Color("283552"))
	if rng.randf()<0.44:
		g.tube(Vector3(0,height+2.7,0),2.6,2.6,5.4,Color("845243"))
		g.tube(Vector3(0,height+6.2,0),3,0,1.8,BLACK)
	var awning = [Color("dc3527"),Color("147662"),Color("224bbc")][rng.randi()%3]
	for z in [-6,6]:
		g.box(Vector3(-side*10.6,2,z),Vector3(0.4,3.8,10.6),Color("2e4759"))
		for k in range(-5,6):
			g.box(Vector3(-side*11.43,3.7,z+k),Vector3(2.2,0.39,1),WHITE if k%2 else awning,Basis(Vector3.BACK,side*0.34))

func taxi():
	g.box(Vector3.UP*0.83,Vector3(2.37,1.14,5.54),GOLD)
	g.box(Vector3.UP*1.8,Vector3(2.05,0.88,2.95),Color("3c465d"))
	g.box(Vector3.UP*2.28,Vector3(2.14,0.14,3.05),GOLD)
	g.box(Vector3.UP*2.53,Vector3(1.16,0.42,0.4),WHITE)
	for s in [-1,1]:
		for z in [-1.76,1.76]:
			g.tube(Vector3(s*1.09,0.5,z),0.51,0.51,0.32,BLACK,10,Basis(Vector3.BACK,PI/2))
			g.box(Vector3(s*0.83,0.88,signf(z)*2.8),Vector3(0.6,0.34,0.14),WHITE if z<0 else Color.RED)
		for k in 12:
			g.box(Vector3(s*1.19,1.14+k%2*0.15,k*0.2-1.1),Vector3(0.04,0.16,0.22),BLACK)

func smoke(t,origin):
	# A single world-space emitter shared by all cameras.
	var plume = CPUParticles3D.new()
	plume.amount = 32
	plume.lifetime = 9
	plume.preprocess = 9
	plume.local_coords = false
	plume.direction = Vector3(0.55,1,0.12)
	plume.spread = 13
	plume.initial_velocity_min = 6
	plume.initial_velocity_max = 9
	plume.gravity = Vector3(1.45,-0.41,0)
	plume.scale_amount_min = 0.8
	plume.scale_amount_max = 1.3
	plume.scale_amount_curve = Curve.new()
	plume.scale_amount_curve.add_point(Vector2(0,0.2))
	plume.scale_amount_curve.add_point(Vector2(1,1))
	plume.color_ramp = Gradient.new()
	plume.color_ramp.offsets = PackedFloat32Array([0,0.16,0.6,1])
	plume.color_ramp.colors = PackedColorArray([Color("22202a99"),Color("24212bdf"),Color("34314090"),Color("534d5900")])
	var puff = QuadMesh.new()
	puff.size = Vector2(32,32)
	var mat = StandardMaterial3D.new()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.disable_fog = true
	var tex = GradientTexture2D.new()
	tex.width = 32
	tex.height = 32
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5,0.5)
	tex.fill_to = Vector2(1,0.5)
	tex.gradient = Gradient.new()
	tex.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	mat.albedo_texture = tex
	puff.material = mat
	plume.mesh = puff
	plume.position = origin
	t.add_child(plume)
