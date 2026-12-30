extends SubViewport

# Only occupied local inventory slots render. Reuse models throughout the race.
const Geo = preload("res://geometry.gd")
const PIPE = Basis(Vector3.RIGHT,PI/2)
const GOLD = Color("ffc435")
const WHITE = Color("f6f7ed")
const RED = Color("ff303d")
const BLACK = Color("24223e")
const BLUE = Color("257cef")
const CYAN = Color("75ffff")
const LABELS = {"MONSTER":preload("res://boost_can.png"),"CHOCOLATE":preload("res://chocolate_tin.png"),
	"GAS":preload("res://gas_can.png"),"COIN":preload("res://coin.png")}
var cache = {}
var current
var shown = ""

func _init():
	size = Vector2i(64,64)
	transparent_bg = true
	render_target_clear_mode = CLEAR_MODE_ALWAYS
	own_world_3d = true
	render_target_update_mode = UPDATE_DISABLED
	var cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.62
	cam.position = Vector3(0,0.87,4)
	cam.rotation.x = -0.214
	add_child(cam)

func update_slot(race,r):
	if r.item=="":
		if current:
			current.hide()
		render_target_update_mode = UPDATE_DISABLED
		shown = ""
		return
	render_target_update_mode = UPDATE_ALWAYS
	var key = r.item
	if race.track.id==race.track.MONTANA:
		key = race.track.Montana.ITEMS.get(key,key)
	if r.reveal>0.34:
		key = race.CASINO_POOL[int((race.REVEAL_TIME-r.reveal)*20)%race.CASINO_POOL.size()]
	if current==null or key!=shown:
		if current:
			current.hide()
		if not cache.has(key):
			cache[key] = model(key,race)
		current = cache[key]
		current.show()
		shown = key
	var t = race.clock
	current.rotation.y = t*1.35 if r.reveal==0 else r.reveal*3.0
	current.rotation.z = 0.13*sin(t*2.7)
	current.scale = Vector3.ONE*(0.78+0.22*absf(cos(r.reveal*29)) if r.reveal>0.34 else 1.0)

func decal(parent,tex,dimensions,depth,cutout := false):
	for sign_z in [-1,1]:
		var quad = MeshInstance3D.new()
		quad.mesh = QuadMesh.new()
		quad.mesh.size = dimensions
		var mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		if cutout and sign_z<0:
			mat.uv1_scale.x = -1
			mat.uv1_offset.x = 1
		mat.albedo_texture = tex
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		quad.material_override = mat
		quad.position.z = depth*sign_z
		quad.rotation.y = PI if sign_z<0 else 0
		parent.add_child(quad)

func model(key,race):
	var pivot = Node3D.new()
	add_child(pivot)
	var g = Geo.new()
	match key:
		"PACKAGE BOMB":
			preload("res://montana.gd").parcel(g)
		"EVIL EYE","PANZERFAUST","MINE":
			var shot = race.weapon_model(key in ["EVIL EYE","PANZERFAUST"],key=="EVIL EYE")
			shot.reparent(pivot,false)
			if key=="PANZERFAUST":
				shot.rotation = Vector3(0.6,PI*0.5,-0.6)
				shot.scale = Vector3.ONE*0.69
				shot.position = -(shot.basis*shot.get_aabb().get_center())
			elif key=="MINE":
				shot.rotation.x = 0.76
				shot.scale = Vector3.ONE*1.17
			elif key=="EVIL EYE":
				shot.scale = Vector3.ONE*1.23
		"MYSTERY BOX":
			race.pickup_box(pivot)
		"MONSTER","GAS":
			var slim = key=="MONSTER"
			var radius = 0.42 if slim else 0.73
			var h = 2.02 if slim else 1.52
			var metal = Color("bcc8d8") if slim else Color("b18c52")
			for side in [-1,1]:
				g.tube(Vector3.UP*h*side*0.49,radius+0.026,radius+0.026,0.073,metal,16)
			wrap_can(pivot,LABELS[key],radius,h,slim)
		"CHOCOLATE","COIN","CASINO CHIP":
			var chip = key=="CASINO CHIP"
			var depth = 0.27 if key=="CHOCOLATE" else 0.135
			g.tube(Vector3.ZERO,0.94,0.94,depth*2,RED if chip else GOLD,18,PIPE)
			if chip:
				for j in 8:
					var rot = Basis(Vector3.BACK,j*PI/4)
					g.box(rot.y*0.82,Vector3(0.27,0.25,0.31),WHITE,rot)
				g.tube(Vector3.ZERO,0.61,0.61,0.32,WHITE,16,PIPE)
				g.box(Vector3.ZERO,Vector3(0.55,0.55,0.38),RED,Basis(Vector3.BACK,PI/4))
			else:
				decal(pivot,LABELS[key],Vector2.ONE*1.91,depth+0.01)
		"BOMB":
			g.ball(Vector3.DOWN*0.16,Vector3.ONE*0.8,BLACK,12,7)
			g.tube(Vector3.UP*0.61,0.29,0.28,0.29,Color("69728a"))
			g.tube(Vector3(0.1,0.86,0),0.067,0.067,0.39,GOLD,6,Basis(Vector3.BACK,-0.68))
			g.ball(Vector3(0.25,1.02,0),Vector3.ONE*0.17,RED,6,4)
			g.ball(Vector3(-0.33,0.22,0.58),Vector3.ONE*0.16,WHITE,7,4)
		"SHIELD":
			g.ball(Vector3.ZERO,Vector3.ONE*0.83,BLUE,10,6)
			for j in 12:
				var ring = Basis(Vector3.BACK,j*PI/6)
				g.box(ring.y*0.87,Vector3(0.48,0.11,0.18),CYAN,ring)
			for side in [-1,1]:
				g.box(Vector3(0,0,side*0.834),Vector3(0.53,0.53,0.12),WHITE,Basis(Vector3.BACK,PI/4))
		"PULSE":
			var casing = Color("414651")
			var seam = Color("181c25")
			var steel = Color("999fac")
			var axial = Basis(Vector3.FORWARD,PI/2)
			g.ball(Vector3(0.27,0,0),Vector3(0.85,0.55,0.55),casing,18,10)
			g.tube(Vector3(-0.41,0,0),0.29,0.513,0.52,casing,16,axial)
			for x in [-0.62,0.13,0.93]:
				var radius = 0.32 if x!=0.13 else 0.552
				g.tube(Vector3.RIGHT*x,radius,radius,0.026,seam,16,axial)
			for j in 4:
				var rot = Basis(Vector3.RIGHT,j*PI/2)
				g.box(Vector3(-0.88,0,0)+rot.y*0.49,Vector3(0.39,0.04,1.01),steel,rot)
				g.tri(Vector3(-0.58,0,0),Vector3(-1.06,0,0)+rot.y*0.49+rot.z*0.49,
					Vector3(-0.67,0,0)+rot.y*0.49+rot.z*0.49,casing)
				g.box(Vector3.RIGHT*0.12+rot.z*0.55,Vector3(0.13,0.072,0.028),steel,rot)
		"FLAMETHROWER":
			flame_pack(g)
		"SQUIRREL":
			# A white card behind the enclosed gap preserves the original orange fur.
			var outline = squirrel_card()
			for i in range(1,outline.size()-1):
				g.tri(outline[0],outline[i],outline[i+1],Color.WHITE)
			decal(pivot,preload("res://squirrel.png"),Vector2(1.59,2.32),0.006,true)
	if g.vertices.size():
		g.finish(pivot)
	return pivot

# Repeat the printed panel on opposite halves of a closed cylindrical wall.
func wrap_can(parent,texture,r,h,slim):
	var wall = Geo.new()
	var crop = Rect2(0.13,0.116,0.74,0.77) if slim else Rect2(0.093,0.115,0.815,0.765)
	for j in 16:
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			var angle = (j+corner.x)*TAU/16-PI/2
			wall.vertices.append(Vector3(r*sin(angle),h*(0.5-corner.y),r*cos(angle)))
			wall.uv.append(crop.position+Vector2((j%8+corner.x)/8.0,corner.y)*crop.size)
			wall.colors.append(Color.WHITE.darkened(0.16-0.16*cos(angle+0.6)))
	var mesh = wall.finish(parent)
	mesh.material_override.albedo_texture = texture
	mesh.material_override.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST

func flame_pack(g):
	var olive = Color("849658")
	var steel = Color("656973")
	var rubber = Color("282832")
	g.box(Vector3(-0.3,-0.01,-0.21),Vector3(1.05,1.39,0.12),rubber)
	for x in [-0.57,-0.03]:
		var p = Vector3(x,-0.06,0.02)
		g.tube(p,0.259,0.259,1.08,olive,10)
		for side in [-1,1]:
			g.ball(p+Vector3.UP*side*0.54,Vector3(0.26,0.18,0.26),olive,10,5)
			g.tube(p+Vector3.UP*side*0.38,0.27,0.27,0.067,Color("495131"),10)
		g.tube(p+Vector3.UP*0.73,0.105,0.105,0.105,steel,8)
		g.box(p+Vector3(0,0.02,0.255),Vector3(0.2,0.077,0.02),Color("e9deb5"))
	var top = Vector3(-0.3,0.59,0.258)
	var crossbar = Basis(Vector3.BACK,PI/2)
	g.tube(top,0.146,0.146,0.84,Color("abb078"),10,crossbar)
	for side in [-1,1]:
		g.tube(top+Vector3.RIGHT*side*0.32,0.154,0.154,0.062,rubber,8,crossbar)
		g.ball(top+Vector3.RIGHT*side*0.42,Vector3(0.095,0.146,0.146),olive)
	var hose = [Vector3(-0.53,-0.61,0.12),Vector3(-0.52,-0.88,0.2),Vector3(-0.22,-1.035,0.25),
		Vector3(0.24,-1.04,0.26),Vector3(0.53,-0.87,0.23),Vector3(0.54,-0.58,0.22)]
	for j in range(1,hose.size()):
		var d = hose[j]-hose[j-1]
		g.tube(hose[j]-d*0.5,0.062,0.062,d.length()+0.035,rubber,7,Basis(Quaternion(Vector3.UP,d.normalized())))
	var rot = Basis(Vector3.FORWARD,0.095)
	var p = Vector3(0.6,0.06,0.22)
	g.tube(p,0.069,0.069,1.41,steel,8,rot)
	for offset in [-0.46,0.14]:
		var hub = p+rot.y*offset
		g.tube(hub,0.105,0.105,0.24,olive,8,rot)
		g.box(hub+rot.x*0.16,Vector3(0.33,0.115,0.12),rubber,rot)
		g.box(hub+rot.x*0.17+rot.y*0.096,Vector3(0.14,0.05,0.06),steel,rot)
	g.tube(p+rot.y*0.61,0.125,0.145,0.29,rubber,10,rot)
	g.tube(p+rot.y*0.75,0.146,0.146,0.057,Color("d59347"),10,rot)
	g.tube(p+rot.y*0.926,0.113,0,0.31,Color("ff5912"),7,rot)
	g.tube(p+rot.y*0.85+Vector3.BACK*0.074,0.076,0,0.18,Color("ffeb42"),7,rot)

static func squirrel_card():
	var points = PackedVector3Array()
	for uv in [Vector2(0.22,0.09),Vector2(0.57,0.076),Vector2(0.62,0.419),Vector2(0.44,0.54),Vector2(0.30,0.735),Vector2(0.133,0.737)]:
		points.append(Vector3((uv.x-0.5)*1.59,(0.5-uv.y)*2.32,0))
	return points
