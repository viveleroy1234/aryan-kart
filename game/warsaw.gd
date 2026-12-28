extends RefCounted

const Geo = preload("res://geometry.gd")
const EFFECT = preload("res://warsaw_smoke.gdshader")
const FIRELIGHT = preload("res://warsaw_fire.gdshader")
const SOOT = Color("292426")
const LIMESTONE = Color("b1a08b")
const RUST = Color("693d30")
const PIPE = Basis(Vector3.RIGHT,PI/2)
var g = Geo.new()
var rng = RandomNumberGenerator.new()
var track

# The tram avenue feeds a pair of bends, a diagonal run into
# the square and a tight turn around the remains of the column.
static func course():
	var path = Curve2D.new()
	path.bake_interval = 0.4
	# Position, tangent and handle length. Match tangents across the lap seam.
	for k in [[0,0,0,-1,30],[0,-125,0,-1,30],[55,-180,1,0,30],
			[180,-180,1,0,34],[240,-235,0.65,-1,24],[303,-284,1,0,38],
			[390,-200,0,1,49],[342,-132,-1,0.6,30],[239,-80,-1,0,31],
			[175,-80,-1,0,23],[133,-38,0,1,23],[175,4,1,0,23],
			[323,4,1,0,38],[390,70,0,1,38],[298,163,-1,0,45],
			[208,113,-1,0,35],[74,176,-1,0,45],[0,105,0,-1,41],[0,0,0,-1,30]]:
		var handle = Vector2(k[2],k[3]).normalized()*k[4]
		path.add_point(Vector2(k[0],k[1]),-handle,handle)
	var length = path.get_baked_length()
	var count = roundi(length/2.5)
	var points = []
	for i in count:
		var p = path.sample_baked(i*length/count)
		points.append([p.x,0.0,p.y])
	return {"points":points,"step":length/count,"bridges":[]}

func clear_of_road(p,radius):
	for j in range(0,track.points.size(),2):
		if track.points[j].distance_squared_to(p)<radius*radius:
			return false
	return true

func rubble(n):
	for i in n:
		var x = rng.randf_range(-8,8)
		var z = rng.randf_range(0,4)
		var h = rng.randf_range(0.35,1.8)*(1.2-z*0.17)
		var col = [SOOT,RUST,LIMESTONE,Color("675c56")][i%4]
		g.box(Vector3(x,h*0.32,z),Vector3(rng.randf_range(0.7,2.7),h,1.3),col,
			Basis(Vector3.UP,x)*Basis(Vector3.BACK,rng.randf_range(-0.67,0.67)))

func ruin():
	# Gaps between masonry piers are open windows. Break floors away bay by bay.
	var brick = [Color("935443"),Color("705149"),Color("a18670"),Color("796c64")][rng.randi_range(0,3)]
	var floors = rng.randi_range(3,6)
	var breach = rng.randi_range(0,4)
	for bay in 5:
		var x = (bay-2)*3.6
		var levels = mini(floors,absi(bay-breach)*2+rng.randi_range(0,2))
		for floor_index in levels:
			var y = floor_index*3.65
			var color = brick.darkened(rng.randf_range(0.0,0.32))
			g.box(Vector3(x,y+0.58,0),Vector3(3.62,1.16,0.84),color)
			g.box(Vector3(x-1.23,y+2.4,0),Vector3(1.16,2.5,0.84),color)
			g.box(Vector3(x,y+1.14,0.5),Vector3(3.65,0.17,0.5),LIMESTONE)
			if rng.randf()<0.65:
				g.box(Vector3(x,y+1.81,-3),Vector3(3.62,3.62,0.44),SOOT)
			if bay==4:
				g.box(Vector3(x+1.72,y+1.8,-1.7),Vector3(0.65,3.65,4.2),color)
		for part in 3:
			var h = rng.randf_range(0.3,1.7)
			g.box(Vector3(x-1.2+part*1.2,levels*3.65+h*0.5,0),Vector3(1.2,h,0.82),brick.darkened(0.36))
		if levels>1 and rng.randf()<0.55:
			g.box(Vector3(x,levels*3.65,-1),Vector3(5,0.24,0.32),SOOT,Basis(Vector3.BACK,rng.randf_range(-0.6,0.6)))
	g.box(Vector3(-8.6,floors*1.9,-2),Vector3(1.45,floors*4.1,1.6),RUST)
	rubble(24)

func fire(mesh,source):
	# The game's geometry is unshaded. Tint nearby masonry and the smoke
	# from the same clock so the blast lights the wall as it fades.
	var phase = rng.randf_range(0,7)
	var mat = ShaderMaterial.new()
	mat.shader = FIRELIGHT
	mat.set_shader_parameter("source_pos",source)
	mat.set_shader_parameter("phase",phase)
	mesh.material_override = mat
	var plume = MeshInstance3D.new()
	plume.name = "Smoke"
	plume.mesh = QuadMesh.new()
	plume.mesh.size = Vector2(26,35)
	plume.position = source+Vector3.UP*15
	plume.visibility_range_end = 160
	var smoke = ShaderMaterial.new()
	smoke.shader = EFFECT
	smoke.set_shader_parameter("phase",phase)
	plume.material_override = smoke
	track.add_child(plume)

func tram():
	var red = Color("883426")
	g.box(Vector3(0,1,0),Vector3(12,1.7,3.1),red)
	g.box(Vector3(0,2.85,0),Vector3(11.9,2,2.8),SOOT)
	for i in 9:
		g.box(Vector3(i*1.45-5.8,2.82,1.49),Vector3(0.17,2,0.2),LIMESTONE)
	g.box(Vector3(0,3.94,0),Vector3(12.4,0.35,3.38),LIMESTONE)
	for side in [-1,1]:
		g.tube(Vector3(side*3.4,0.47,1.36),0.66,0.66,0.44,SOOT,10,PIPE)
		g.box(Vector3(side*1.15,5,0),Vector3(3,0.11,0.15),SOOT,Basis(Vector3.BACK,-side*0.6))
		g.tube(Vector3(side*6.1,1.32,0),0.3,0.3,0.21,LIMESTONE,10,Basis(Vector3.BACK,PI/2))

func square():
	# Fallen shaft, empty plinth and surviving section of an arcade.
	g.frame = Transform3D(Basis.IDENTITY,Vector3(175,0,-38))
	for i in 4:
		g.box(Vector3(0,i*0.68,0),Vector3(12-i*1.8,0.75,12-i*1.8),LIMESTONE)
	g.box(Vector3(0,4,0),Vector3(4,4,4),Color("73645f"))
	g.tube(Vector3(0,6.2,0),2.6,2.5,0.55,LIMESTONE)
	for i in 3:
		g.tube(Vector3(-6-i*5.2,1.2,i*0.9),1.16,1.08,4.9,Color("af8273"),12,Basis(Vector3.BACK,1.55+i*0.06))
	for i in 4:
		g.box(Vector3(18+i*6,5,0),Vector3(1.8,10,3),LIMESTONE)
		if i<3:
			for j in 10:
				var a = PI*(j+0.5)/10
				g.box(Vector3(21+i*6+cos(a)*3,7+sin(a)*3,0),Vector3(1.45,1.04,3),LIMESTONE,Basis(Vector3.BACK,a))
	g.finish(track,165)

func skyline():
	# A broken high-rise frame overlooks the first turn.
	g.frame = Transform3D(Basis.IDENTITY,Vector3(26,0,-218))
	for floor_id in 15:
		var y = floor_id*3.5
		var width = 24 if floor_id<4 else 16
		g.box(Vector3(0,y,-1),Vector3(width,0.65,14),LIMESTONE)
		if floor_id<11:
			g.box(Vector3(0,y+1.6,-1),Vector3(width-2,3.5,12),SOOT)
		for i in 6:
			if i+floor_id<18:
				g.box(Vector3((i-2.5)*(width-1)/5.0,y+1.8,5.8),Vector3(0.9,3.6,1),Color("978879"))
	g.finish(track,165)
	for x in range(-65,470,34):
		for z in range(-348,255,36):
			var p = Vector3(x,0,z)
			if not clear_of_road(p,37) or p.distance_to(Vector3(175,0,-38))<60:
				continue
			g.frame = Transform3D(Basis.IDENTITY,p)
			for i in 3:
				var h = rng.randf_range(7,29)
				g.box(Vector3(i*8-8,h/2,0),Vector3(8.1,h,15),Color("514945"))
				g.box(Vector3(i*8-6,h,2),Vector3(1.7,6,1.8),SOOT)
			for i in 4:
				g.box(Vector3(i*6-10,9,7.8),Vector3(1.0,18,0.8),RUST)
		if not g.vertices.is_empty():
			g.finish(track,155)

func tram_poles():
	for side in [-1,1]:
		for j in range(-3,5):
			g.frame = track.pose(j*25,side*11.85)
			var tilt = side*0.035*(j%3)
			g.box(Vector3(0,4.7,0),Vector3(0.24,9.6,0.24),SOOT,Basis(Vector3.BACK,tilt))
			g.box(Vector3(-side*2,8.6,0),Vector3(5.5,0.22,0.24),SOOT)
			if j==4 or j==side:
				continue
			for k in 8:
				var t = (k+0.5)/8
				var sag = 5*t*(1-t)
				g.box(Vector3(-side*4,8.6-sag,-25*t),Vector3(0.075,0.075,3.22),SOOT,Basis(Vector3.RIGHT,0.2*(2*t-1)))
	g.finish(track,165)

func civilian(i):
	# Winter layers and remade fabrics inspired by the Museum of Warsaw
	# collection and the postwar blanket coats documented on dzieje.pl.
	var coat = [Color("43505b"),Color("99958e"),Color("6b5b4b"),Color("67483d"),Color("535a49"),Color("544855")][i]
	var scarf = [Color("a05e40"),Color("693839"),Color("bab09a"),Color("76909d"),Color("756659"),Color("b29a7a")][i]
	var hair = [SOOT,RUST,Color("946139"),Color("47322d")][i%4]
	var skin = [Color("e4d3c9"),Color("eee0d5"),Color("d9c6ba"),Color("f1e2d9")][i%4]
	var leather = Color("392823")
	var trim = coat.darkened(0.35)
	var hem = [0.42,0.28,0.6,0.36,0.55,0.31][i]
	for side in [-1,1]:
		g.box(Vector3(side*0.17,0.33,0),Vector3(0.28,0.64,0.32),SOOT)
		g.box(Vector3(side*0.17,0.11,0.06),Vector3(0.31,0.21,0.45),leather)
		g.box(Vector3(side*0.17,0.24,0),Vector3(0.3,0.24,0.35),leather)
		g.box(Vector3(side*0.14,1.17,0.26),Vector3(0.16,0.37,0.04),trim,Basis(Vector3.BACK,-side*0.49))
		g.box(Vector3(side*0.24,0.71,0.26),Vector3(0.18,0.16,0.04),scarf if i==3 else trim)
	g.box(Vector3(0,(1.37+hem)/2,0),Vector3(0.72,1.37-hem,0.49),coat)
	if i%2:
		g.tube(Vector3(0,hem+0.16,0),0.44,0.36,0.32,coat,10)
	if i in [1,4]:
		g.box(Vector3(0,0.92,0),Vector3(0.74,0.09,0.54),trim)
		g.box(Vector3(0.09,0.92,0.28),Vector3(0.13,0.08,0.02),LIMESTONE)
	for j in 3:
		for x in ([-0.09,0.09] if i in [0,2] else [0.0]):
			g.box(Vector3(x,0.68+j*0.17,0.26),Vector3(0.05,0.05,0.05),LIMESTONE)
	track.Prison.arms(g,coat,trim,leather if i%2 else skin)
	track.Prison.face(g,skin,hair)
	g.tube(Vector3(0,1.37,0),0.39,0.4,0.18,scarf,10)
	if i in [1,3]:
		# Kerchief folded around the cheeks and tied under the chin.
		g.ball(Vector3(0,1.96,-0.13),Vector3(0.6,0.54,0.52),scarf,10,6)
		for side in [-1,1]:
			g.box(Vector3(side*0.46,1.82,0.11),Vector3(0.17,0.75,0.38),scarf,Basis(Vector3.BACK,-side*0.28))
			g.box(Vector3(side*0.12,1.31,0.39),Vector3(0.12,0.29,0.08),scarf,Basis(Vector3.BACK,side*0.53))
		g.ball(Vector3(0,1.44,0.4),Vector3.ONE*0.11,scarf,6,4)
	else:
		g.box(Vector3(-0.19,1.07,0.29),Vector3(0.15,0.58,0.09),scarf)
		if i==2:
			g.tube(Vector3(0,2.11,0),0.71,0.71,0.065,trim,14)
			g.tube(Vector3(0,2.29,0),0.49,0.43,0.35,coat,12)
			g.tube(Vector3(0,2.19,0),0.5,0.49,0.09,leather,12)
		else:
			g.tube(Vector3(0,2.11,0.08),0.56,0.56,0.065,trim,12)
			g.ball(Vector3(-0.09 if i==5 else 0,2.21,0),Vector3(0.58,0.22,0.52),coat,10,5)

func spectators(sites):
	var material = ShaderMaterial.new()
	material.shader = preload("res://crowd.gdshader")
	material.set_shader_parameter("subdued",true)
	var groups = [[],[],[],[],[],[]]
	var spots = []
	for site in sites:
		var side = site.y
		for j in 4:
			var s = site.x+(j-1.5)*5.35
			var from_line = track.gap(s,0)
			if from_line>-80 and from_line<110 and absf(wrapf(from_line,-12.5,12.5))<1.6:
				continue
			var pos = track.at(s,side*12.25,-0.15)
			# Check actual spacing on the inside of curves.
			if not spots.is_empty() and spots.back().origin.distance_to(pos)<4.5:
				continue
			var facing = Basis.looking_at(track.right(s)*side).rotated(Vector3.UP,side*rng.randf_range(0.25,0.53))
			spots.append(Transform3D(facing,pos))
	# Sample the entire lap evenly, leaving gaps between small groups.
	var count = mini(100,spots.size())
	for i in count:
		var pose = spots[floori((i+0.5)*spots.size()/count)]
		var size = rng.randf_range(1.23,1.39)
		groups[rng.randi_range(0,groups.size()-1)].append(pose.scaled_local(Vector3.ONE*size))
	g.frame = Transform3D.IDENTITY
	for i in groups.size():
		civilian(i)
		var model = g.finish(track)
		var crowd = track.Prison.animated_crowd(model.mesh,material,groups[i].size())
		model.free()
		for j in groups[i].size():
			crowd.multimesh.set_instance_transform(j,groups[i][j])
			crowd.multimesh.set_instance_color(j,Color.WHITE)
			crowd.multimesh.set_instance_custom_data(j,Color(rng.randf(),rng.randf(),rng.randf(),1))
		track.add_child(crowd)
		track.spectator_groups.append(crowd)

func build(circuit):
	track = circuit
	rng.seed = 19450117
	g.box(Vector3(180,-1.15,-50),Vector3(800,2,800),Color("685e55"))
	g.finish(track)
	square()
	skyline()
	tram_poles()
	for i in track.points.size():
		if i*track.step<125 or i*track.step>track.length-90:
			for x in [-3.6,-2.1,2.1,3.6]:
				track.band(i,x-0.09,x+0.09,0.016,0.016,Color("9d968c"))
	track.g.finish(track)
	var sites = []
	for side in [-1,1]:
		for i in int(track.length/22):
			var s = i*22.0+9
			var p = track.at(s,side*19)
			if not clear_of_road(p,17.5) or p.distance_to(Vector3(175,0,-38))<42:
				continue
			g.frame = track.pose(s,side*19).rotated_local(Vector3.UP,-side*PI/2)
			if i%19==2 and side==1:
				tram()
			elif i%6==4:
				rubble(34)
			else:
				ruin()
			var mesh = g.finish(track,165)
			if i%4==(1 if side==1 else 3):
				fire(mesh,g.frame*Vector3(0,1.3,4.5))
			elif absf(track.bend(s))<0.018:
				sites.append(Vector2(s,side))
	# Generate spectators last so their variation never moves the ruins or fires.
	spectators(sites)
	# A battered street gantry marks the line.
	g.frame = Transform3D.IDENTITY
	for side in [-1,1]:
		g.box(Vector3(side*10,4,0),Vector3(0.47,8,0.58),SOOT)
	g.box(Vector3(0,7.3,0),Vector3(21,2.3,0.55),Color("303637"))
	for i in 2:
		for j in 4:
			for side in [-1,1]:
				if (i+j)%2==0:
					g.box(Vector3(side*(7+j*0.9),6.85+i*0.9,0.32),Vector3(0.9,0.9,0.12),LIMESTONE)
	g.finish(track,160)
	var title = Label3D.new()
	title.text = "WARSZAWA  1945"
	title.font_size = 64
	title.pixel_size = 0.021
	title.position = Vector3(0,7.3,0.4)
	title.modulate = Color("f6dfb1")
	track.add_child(title)
