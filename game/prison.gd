extends RefCounted

const Geo = preload("res://geometry.gd")
const Surfaces = preload("res://prison_tiles.gd")
const IRON = Color("252632")
const STONE = Color("b4a893")
const EAVES = Color("4c3434")
const GLASS = Color("365164")
const LAMP = Color("ffdb83")
const GATEHOUSE_S = 69
var g = Geo.new()
var track
var texture = Surfaces.make()
var footprints = []

# Plan coordinates are (x,z) in metres. The grid faces north, along -Z.
static func arc(path: Curve2D, pivot: Vector2, degrees: float):
	var radial = path.get_point_position(path.point_count-1)-pivot
	var n = ceili(absf(deg_to_rad(degrees))*radial.length())
	for i in range(1,n+1):
		path.add_point(pivot+radial.rotated(deg_to_rad(degrees)*i/n))

static func course() -> Dictionary:
	var path = Curve2D.new()
	path.bake_interval = 0.5
	path.add_point(Vector2.ZERO)
	path.add_point(Vector2(0,-112))
	arc(path,Vector2(55,-112),90)
	path.add_point(Vector2(155,-167))
	arc(path,Vector2(155,-133),180)
	path.add_point(Vector2(113,-99))
	arc(path,Vector2(113,-64),-180)
	path.add_point(Vector2(212,-29))
	arc(path,Vector2(212,17),90)
	# Opposing 60 degree arcs with a common tangent.
	path.add_point(Vector2(258,62))
	arc(path,Vector2(214,62),60)
	arc(path,Vector2(258,62+44*sqrt(3.0)),-60)
	path.add_point(Vector2(214,158))
	arc(path,Vector2(161,158),90)
	path.add_point(Vector2(70+38*sqrt(3.0),211))
	arc(path,Vector2(70+38*sqrt(3.0),173),60)
	arc(path,Vector2(70,211),-60)
	path.add_point(Vector2(52,173))
	arc(path,Vector2(52,121),90)
	path.add_point(Vector2.ZERO)
	var length = path.get_baked_length()
	var count = roundi(length/8.0)*4
	var pts = []
	for i in count:
		var p = path.sample_baked(i*length/count)
		pts.append([p.x,0.0,p.y])
	return {"points":pts,"step":length/count,"bridges":[]}

static func place_items(c):
	for s in [91,269,601,753,967,1184]:
		c.add_boxes(s)
	for p in [Vector2(205,3.8),Vector2(412,3.5),Vector2(562,-3.5),
			Vector2(865,-3.7),Vector2(1080,-3.4),Vector2(1214,3.8)]:
		c.pads.append(p)

func flush():
	g.frame = Transform3D.IDENTITY
	var mat = g.finish(track,355.0).material_override
	mat.albedo_texture = texture
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.45

func build(c):
	track = c
	# A level yard lets the parallel blocks and the road share one foundation.
	for z in range(-312,336,12):
		for x in range(-180,456,12):
			var p = Vector3(x,-0.10,z)
			g.tile(p,p+Vector3.RIGHT*12,p+Vector3(12,0,12),p+Vector3.BACK*12,Color.WHITE,Surfaces.TURF,0,1)
	flush()
	gatehouse()
	flush()
	start_gate()
	flush()
	blocks()
	perimeter()
	landscape()
	spectators()

# A wall bay includes the brick bond, stone sill, lintel and window muntins.
func wall(a: Vector3,b: Vector3,floors: int,shade: Color,door := false):
	var n = roundi(a.distance_to(b)/4.0)
	for i in n:
		var p = a.lerp(b,float(i)/n)
		var q = a.lerp(b,float(i+1)/n)
		for j in floors:
			var bottom = Vector3.UP*j*4
			var top = bottom+Vector3.UP*4
			var tile = Surfaces.DOOR if door and j==0 and i==n/2 else Surfaces.WINDOW
			g.tile(p+top,q+top,q+bottom,p+bottom,shade,tile,0,1)

func block(x: float,z: float,bays: int,floors: int,along_z := false):
	var half = Vector2(6.5,bays*2.0) if along_z else Vector2(bays*2.0,6.5)
	footprints.append(Rect2(Vector2(x,z)-half,half*2))
	g.frame = Transform3D(Basis(Vector3.UP,PI/2 if along_z else 0.0),Vector3(x,0,z))
	var end = bays*2.0
	var h = floors*4.0
	var shade = Color.WHITE.darkened(track.rng.randf_range(0,0.16))
	g.box(Vector3(0,0.12,0),Vector3(end*2+0.3,0.48,12.25),STONE)
	g.box(Vector3(0,-0.075,0.5),Vector3(end*2+2,0.02,14),Color("53603b"))
	for side in [-1,1]:
		var a = Vector3(-end,0,6*side)
		var b = Vector3(end,0,6*side)
		wall(a,b,floors,shade if side==1 else shade.darkened(0.13),true)
		var d = Vector3(end*side,0,-6)
		var e = Vector3(end*side,0,6)
		wall(d,e,floors,shade.darkened(0.21))
		g.tri(d+Vector3.UP*h,e+Vector3.UP*h,Vector3(end*side,h+3,0),Color("874834"))
		g.box(Vector3(end*side,h+1,0),Vector3(0.12,1,1.3),IRON)
		g.box(Vector3(0,h,6.27*side),Vector3(end*2+1,0.32,0.45),EAVES)
		for i in bays:
			var u = lerpf(-end-0.5,end+0.5,float(i)/bays)
			var v = lerpf(-end-0.5,end+0.5,float(i+1)/bays)
			g.tile(Vector3(u,h+3,0),Vector3(v,h+3,0),Vector3(v,h,6.5*side),
				Vector3(u,h,6.5*side),shade if side==1 else shade.darkened(0.23),Surfaces.ROOF,0,1)
	g.box(Vector3(0,h+3,0),Vector3(end*2+1,0.28,0.42),Color("904e3a"))
	for i in range(1,bays,4):
		var pos = Vector3(i*4-end,h+2.9,-1.7)
		g.box(pos,Vector3(1,2.7,1),Color("9e523d"))
		g.box(pos+Vector3.UP*1.25,Vector3(1.3,0.32,1.3),EAVES)

func blocks():
	for s in [-1,1]:
		for z in [-32,24,80]:
			block(s*24,z,10,2,true)
		block(s*24,124,8,2,true)
		block(s*43,-116,13,1,true)
	flush()
	# Long parallel sheds inside each return bend.
	block(111,-133,25,1)
	block(157,-64,25,2)
	for z in [-191,-217]:
		for x in [60,122,184]:
			block(x,z,13,1)
	for x in [221,248]:
		block(x,-121,22,2,true)
	flush()
	for z in [2,31,60,89,118]:
		for x in [80,144]:
			block(x,z,13,2 if z==2 else 1)
	for z in [10,62]:
		block(201,z,10,2,true)
		block(288,z,10,1,true)
	for x in [133,170]:
		block(x,158,9,2,true)
	for x in [63,131,199]:
		block(x,246,14,1)
	block(249,173,16,2,true)
	flush()

# Ironwork is made of solid bars so both cameras can see through the letters.
func bar(a: Vector3,b: Vector3,width: float,col := IRON):
	var delta = b-a
	var up = Vector3.RIGHT if absf(delta.normalized().y)>0.98 else Vector3.UP
	g.box((a+b)*0.5,Vector3(width,width,delta.length()+width*0.4),col,Basis.looking_at(delta,up))

func arch_height(x: float) -> float:
	return 5.85+0.38*cos(x*0.48)+0.13*cos(x*0.96)

func start_gate():
	for s in [-1,1]:
		var x = 11.6*s
		g.box(Vector3(x,3.8,0),Vector3(0.82,8.0,0.84),STONE)
		g.box(Vector3(x,7.88,0),Vector3(1.05,0.25,1.05),IRON)
		g.box(Vector3(x,8.21,0),Vector3(0.58,0.52,0.58),LAMP)
		g.tube(Vector3(x,8.62,0),0.7,0.07,0.38,IRON,4)
		for j in 9:
			g.box(Vector3(x,0.45+j*0.84,0.43),Vector3(0.45,0.28,0.06),IRON)
		for i in 3:
			for j in 4:
				g.box(Vector3(s*(10.15+0.42*i),arch_height(10.6)+0.22+0.44*j,0),
					Vector3(0.42,0.44,0.14),Color("fff1cb") if (i+j)%2 else IRON)
		fence(Vector3(x,0,0),Vector3(x,0,-12),4.6)
		for z in [-12,-6,0]:
			bar(Vector3(x,0,z),Vector3(x,5,z),0.22)
		for j in 4:
			var z = 6.8+j*5.8+(0.58 if s==1 else 0.0)
			g.box(Vector3(s*2.35,0.024,z-1.6),Vector3(3.2,0.02,0.17),Color("fff2cb"))
			for dx in [-1.52,1.52]:
				g.box(Vector3(s*2.35+dx,0.024,z-1.1),Vector3(0.16,0.02,1.1),Color("fff2cb"))
	for i in range(-23,23):
		var x = i*0.5
		for h in [0.0,1.86]:
			bar(Vector3(x,h+arch_height(x),0),Vector3(x+0.5,h+arch_height(x+0.5),0),0.17)
	# Letter strokes use a four-unit square with the origin at bottom left.
	var letters = {
		"A": [[0,0,2,4,4,0],[0.7,1.4,3.3,1.4]],
		"B": [[0,0,0,4,3,4,4,3.5,4,2.5,3,2,0,2],[3,2,4,1.5,4,0.5,3,0,0,0]],
		"C": [[4,3.5,3,4,1,4,0,3.5,0,0.5,1,0,3,0,4,0.5]],
		"E": [[4,4,0,4,0,0,4,0],[0,2,3.5,2]],
		"F": [[0,0,0,4,4,4],[0,2,3.5,2]],
		"H": [[0,0,0,4],[4,0,4,4],[0,2,4,2]],
		"I": [[0.6,4,3.4,4],[2,4,2,0],[0.6,0,3.4,0]],
		"M": [[0,0,0,4,2,1.9,4,4,4,0]],
		"R": [[0,0,0,4,3,4,4,3.5,4,2.5,3,2,0,2],[1.8,2,4,0]],
		"T": [[0,4,4,4],[2,4,2,0]],
		" ": []
	}
	var inscription = "ARBEIT MACHT FREI"
	var pitch = 19.4/inscription.length()
	for i in inscription.length():
		var center_x = (i-(inscription.length()-1)*0.5)*pitch
		for stroke in letters[inscription[i]]:
			var prev = Vector3.ZERO
			for j in range(0,stroke.size(),2):
				var x = center_x+(stroke[j]-2)*0.195
				var p = Vector3(x,arch_height(x)+0.1+stroke[j+1]*0.415,0.16)
				if j>0:
					# Pale trim keeps the lettering distinct from the gatehouse behind it.
					bar(prev,p,0.27,Color("ffe2a0"))
					bar(prev+Vector3.BACK*0.09,p+Vector3.BACK*0.09,0.17)
				prev = p

func hip_roof(y: float,w: float,d: float,rise: float):
	g.box(Vector3(0,y,0),Vector3(w*2,0.38,d*2),EAVES)
	for s in [-1,1]:
		var ridge = Vector3(s*(w-d),y+rise,0)
		var a = Vector3(w*s,y,-d)
		var b = Vector3(w*s,y,d)
		g.tri(a,b,ridge,Color("824234"))
		for i in 5:
			var x = i*0.4-1
			var u = Vector3(x*(w-d),y+rise,0)
			var v = Vector3((x+0.4)*(w-d),y+rise,0)
			g.tile(u,v,Vector3((x+0.4)*w,y,s*d),Vector3(x*w,y,s*d),Color.WHITE,Surfaces.ROOF,0,1)
	g.box(Vector3(0,y+rise,0),Vector3(2*(w-d),0.26,0.33),EAVES)

func gatehouse():
	for s in [-1,1]:
		block(s*37,-GATEHOUSE_S,11,1)
	g.frame = Transform3D(Basis.IDENTITY,Vector3(0,0,-GATEHOUSE_S))
	for side in [-1,1]:
		var edge = 11.35*side
		g.box(Vector3(edge,3.4,0),Vector3(0.46,7,12.5),EAVES)
		g.box(Vector3(13.45*side,5,0),Vector3(4.1,10,12),Color("834936"))
		for z in [-6.1,6.1]:
			for j in 3:
				var p = Vector3(edge,10.0/3*j,z)
				var q = p+Vector3.RIGHT*4.25*side
				g.tile(p+Vector3.UP*(10.0/3),q+Vector3.UP*(10.0/3),q,p,Color.WHITE,Surfaces.BRICK,0,1)
		var a = Vector3(-15.6,10,6.1*side)
		var b = Vector3(15.6,10,6.1*side)
		wall(a,b,1,Color.WHITE)
		wall(b,Vector3(b.x,b.y,-b.z),1,Color("b8a799"))
		for i in 16:
			var x = (i-8)*1.42
			var p = Vector3(x,6.6+2.25*(1-pow(x/11.36,2)),6.1*side)
			var q = Vector3(x+1.42,6.6+2.25*(1-pow((x+1.42)/11.36,2)),6.1*side)
			g.tile(Vector3(x,10,p.z),Vector3(q.x,10,q.z),q,p,Color.WHITE,Surfaces.BRICK,0,1)
			bar(p,q,0.34,EAVES)
			if side==1:
				g.quad(p,q,q+Vector3.FORWARD*12.2,p+Vector3.FORWARD*12.2,Color("4a3534"))
	g.box(Vector3(0,14,0),Vector3(32,0.48,12.8),EAVES)
	g.box(Vector3(0,15.4,0),Vector3(30.8,2.7,11.9),GLASS)
	for s in [-1,1]:
		for i in range(-5,6):
			g.box(Vector3(i*3.06,15.43,6*s),Vector3(0.32,2.7,0.36),IRON)
		for j in range(-1,2):
			g.box(Vector3(s*15.3,15.43,j*3),Vector3(0.42,2.7,0.3),IRON)
		g.box(Vector3(0,15,6*s),Vector3(31,0.14,0.28),STONE)
	hip_roof(16.8,16.3,6.8,5.3)
	g.tube(Vector3(0,23.1,0),0.19,0.1,2.2,IRON,6)
	g.ball(Vector3(0,24,0),Vector3.ONE*0.38,IRON,6,4)
	# Flush steel rails embedded in the approach road.
	for s in [-1,1]:
		for i in 2:
			var x = s*(4.15+1.72*i)
			g.box(Vector3(x,0.015,21),Vector3(0.24,0.02,97),IRON)
			g.box(Vector3(x,0.032,21),Vector3(0.112,0.018,97),Color("c4bcb0"))

func fence(a: Vector3,b: Vector3,h: float):
	var n = maxi(1,roundi(a.distance_to(b)/4.0))
	var up = Vector3.UP*h
	for i in n:
		var p = a.lerp(b,float(i)/n)
		var q = a.lerp(b,float(i+1)/n)
		g.tile(p+up,q+up,q,p,Color.WHITE,Surfaces.MESH,0,1)
	bar(a+up,b+up,0.12)
	bar(a+up*0.19,b+up*0.19,0.09)

func lookout(x: float,z: float):
	g.frame = Transform3D(Basis.IDENTITY,Vector3(x,0,z))
	for s in [-1,1]:
		for t in [-1,1]:
			var p = Vector3(s*2.35,0,t*2.35)
			bar(p,p+Vector3.UP*12,0.42,EAVES)
			bar(p,Vector3(-p.x,8,p.z),0.24,EAVES)
			bar(p,Vector3(p.x,8,-p.z),0.24,EAVES)
		for j in [-1,0,1]:
			g.box(Vector3(s*2.35,10.6,j*1.25),Vector3(0.18,2.4,0.16),IRON)
			g.box(Vector3(j*1.25,10.6,s*2.35),Vector3(0.16,2.4,0.18),IRON)
	g.box(Vector3(0,8.7,0),Vector3(5.3,1.8,5.3),Color("93563c"))
	g.box(Vector3(0,10.6,0),Vector3(4.66,2.3,4.66),GLASS)
	hip_roof(11.8,3.5,3.4,2.8)
	g.frame = Transform3D.IDENTITY

func perimeter():
	for side in [-1,1]:
		# Follow every road segment, including the seam across the start line.
		var up = Vector3.UP*4.30
		for i in track.points.size():
			var a = track.at(i*track.step,side*10.59,-0.1)
			var b = track.at((i+1)*track.step,side*10.59,-0.1)
			# Keep the original mesh spacing and put barbed strands only at the top.
			var mid = up*0.5
			g.tile(a+up,b+up,b+mid,a+mid,Color.WHITE,Surfaces.BARRIER,0,1)
			for j in 2:
				var low = mid*0.5*j
				var high = low+mid*0.5
				g.tile(a+high,b+high,b+low,a+low,Color.WHITE,Surfaces.BARRIER,0.5,1)
			if i%2==0:
				g.box(a+mid,Vector3(0.14,up.y+0.03,0.14),Color("66676a"))
				g.box(a+Vector3.UP*0.21,Vector3(0.29,0.45,0.29),STONE)
			if i%64==63:
				flush()
		for i in range(0,track.points.size(),12):
			var s = i*track.step
			if absf(track.gap(s,0))<14 or absf(s-GATEHOUSE_S)<11:
				continue
			var a = track.at(s,side*12.7)
			bar(a,a+Vector3.UP*6,0.16)
			var tip = a+Vector3.UP*6-track.right(s)*side*1.35
			bar(a+Vector3.UP*5.6,tip,0.17)
			g.box(tip,Vector3(0.85,0.38,0.85),IRON)
			g.box(tip-Vector3.UP*0.22,Vector3(0.7,0.14,0.7),LAMP)
			if i%60==0:
				flush()
	flush()
	for p in [Vector2(-19,-91),Vector2(27,-130),Vector2(213,-165),Vector2(169,-133),
			Vector2(58,-66),Vector2(274,6),Vector2(234,74),Vector2(229,190),
			Vector2(108,158),Vector2(29,193),Vector2(-24,167)]:
		lookout(p.x,p.y)
	flush()

func landscape():
	for i in 115:
		var center = Vector2(track.rng.randf_range(-100,342),track.rng.randf_range(-265,288))
		for j in track.rng.randi_range(3,8):
			var offset = Vector2.from_angle(track.rng.randf()*TAU)*track.rng.randf_range(0,22)
			tree(center+offset)
	flush()

func tree(p: Vector2):
	var size = track.rng.randf_range(0.82,1.55)
	var pos = Vector3(p.x,-0.13,p.y)
	# Allow for the barrier, full billboard radius and half a sample step.
	var clearance = 11.0+3.5*size+track.step*0.5
	for point in track.points:
		if point.distance_squared_to(pos)<clearance*clearance:
			return
	for rect in footprints:
		if rect.grow(2.5*size).has_point(p):
			return
	for other in track.trees:
		if pos.distance_squared_to(other.origin)<32:
			return
	track.trees.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.92,1.18,0.92)*size),pos))
	g.tube(pos+Vector3.UP*0.045,2.75*size,2.75*size,0.04,Color("586238"),8)

func spectators():
	# All four meshes share the shader. Each instance has its own beat and gesture.
	var material = ShaderMaterial.new()
	material.shader = preload("res://crowd.gdshader")
	var groups = [[],[],[],[]]
	for s in [18,94,153,194,251,318,365,418,467,526,594,643,705,764,817,880,930,985,1040,1095,1154,1202,1250]:
		for side in [-1,1]:
			var d = s+track.rng.randf_range(-3,3)
			for j in track.rng.randi_range(8,12):
				var pos = track.at(d,side*track.rng.randf_range(11.65,11.88),-0.09)
				var facing = Basis.looking_at(track.right(d)*side).rotated(Vector3.UP,side*track.rng.randf_range(0.32,0.57))
				var size = track.rng.randf_range(1.29,1.49)
				groups[track.rng.randi_range(0,3)].append(Transform3D(facing.scaled(Vector3.ONE*size),pos))
				# Keep spacing consistent around the inside of a bend.
				d += track.rng.randf_range(2.26,2.52)/(1.0-side*11.8*track.bend(d))
	for i in groups.size():
		person(g,i)
		var model = g.finish(track)
		var crowd = animated_crowd(model.mesh,material,groups[i].size())
		for j in groups[i].size():
			crowd.multimesh.set_instance_transform(j,groups[i][j])
			crowd.multimesh.set_instance_color(j,Color.WHITE)
			crowd.multimesh.set_instance_custom_data(j,Color(track.rng.randf(),track.rng.randf(),track.rng.randf(),1))
		model.free()
		track.add_child(crowd)
		track.spectator_groups.append(crowd)

static func animated_crowd(mesh,material,count):
	var crowd = MultiMeshInstance3D.new()
	crowd.multimesh = MultiMesh.new()
	crowd.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	crowd.multimesh.use_custom_data = true
	crowd.multimesh.use_colors = true
	crowd.multimesh.mesh = mesh
	crowd.material_override = material
	crowd.extra_cull_margin = 1.0
	crowd.multimesh.instance_count = count
	return crowd

static func person(geo: Geo,i: int):
	var blue = Color("869aaa")
	var white = Color("dfded4")
	var skin = [Color("f3cfb9"),Color("efd2c4"),Color("ebc8b7"),Color("f6dfca")][i]
	var hair = [IRON,Color("713a23"),Color("39242a"),Color("b87733")][i]
	for side in [-1,1]:
		geo.box(Vector3(side*0.17,0.35,0),Vector3(0.29,0.68,0.34),blue)
		geo.box(Vector3(side*0.17,0.12,0.05),Vector3(0.31,0.21,0.44),IRON)
	arms(geo,blue,white,skin)
	for j in 7:
		geo.box(Vector3(0,0.99+(j-3)*0.113,0),Vector3(0.7,0.113,0.47),white if j%2 else blue)
	geo.box(Vector3(0.17,1.18,0.248),Vector3(0.23,0.17,0.02),Color("c3ab65"))
	face(geo,skin,hair)
	geo.tube(Vector3(0,2.11,0),0.54,0.55,0.14,blue,12)
	geo.tube(Vector3(0,2.24,0),0.55,0.49,0.13,white,12)
	geo.tube(Vector3(0,2.35,0),0.49,0.32,0.1,blue,12)

static func arms(geo: Geo,sleeve,cuff,skin):
	for side in [-1,1]:
		# UV.x identifies the shoulder for the crowd vertex shader.
		var first = geo.vertices.size()
		var shoulder = Vector3(side*0.43,1.23,0)
		geo.tube(shoulder-Vector3.UP*0.24,0.12,0.135,0.58,sleeve,6)
		geo.tube(shoulder-Vector3.UP*0.38,0.13,0.13,0.11,cuff,6)
		geo.ball(shoulder-Vector3.UP*0.6,Vector3.ONE*0.14,skin,6,4)
		for v in range(first,geo.vertices.size()):
			geo.uv[v] = Vector2(side,0)

static func face(geo: Geo,skin,hair):
	geo.ball(Vector3(0,1.79,0),Vector3(0.51,0.55,0.47),skin,9,6)
	geo.ball(Vector3(0,1.93,-0.10),Vector3(0.54,0.49,0.45),hair,8,5)
	for side in [-1,1]:
		geo.ball(Vector3(side*0.5,1.77,0),Vector3(0.1,0.13,0.09),skin,6,4)
		geo.ball(Vector3(side*0.18,1.82,0.434),Vector3(0.051,0.09,0.034),IRON,7,4)
		geo.box(Vector3(side*0.18,1.96,0.418),Vector3(0.16,0.035,0.035),hair)
	geo.box(Vector3(0,1.59,0.439),Vector3(0.18,0.031,0.026),IRON)
