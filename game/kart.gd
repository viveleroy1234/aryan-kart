extends Node3D
const Geo = preload("res://geometry.gd")
const PAINT = [Color("ff393f"),Color("16dafa"),Color("ffe323"),Color("9160ff"),Color("60eb5a"),Color("ff79ad"),Color("ff952a"),Color("e9f2ff")]
const NAMES = ["Rocket","Riptide","Flash","Violet","Kiwi","Bubble","Blaze","Frost"]
const INK = Color("192039")
const WHITE = Color("fff7ef")
const Cast = preload("res://cast.gd")
var stock := 0
const PIPE = Basis(Vector3.RIGHT,PI/2)
var shell: Node3D
var jets: Node3D
var shield: Node3D
var sparks: Node3D
var driver: Node3D
var wheels = []
var car_id: int
const Vehicles = preload("res://vehicles.gd")
var vehicle_id := 1
var vehicle

func build(id: int,profile=null,choice := 1,character := 0):
	stock = character
	car_id = id
	vehicle_id = choice
	var size = Vehicles.dimensions(choice)
	var paint = PAINT[id]
	var g = Geo.new()
	g.ball(Vector3(0,0.026,0),Vector3(size.x*0.50,0.014,size.y*0.48),Color("28293f"),16,4)
	g.finish(self)
	shell = Node3D.new()
	add_child(shell)
	vehicle = Vehicles.MODELS[choice].new()
	vehicle.build(self,paint)
	rider(g,profile,paint)
	jets.position.z = size.y*0.49
	shield.scale = Vector3(size.x/2.28,1,size.y/3.02)
	sparks.position.z = size.y*0.5-1.51

func rider(g,profile,paint):
	var custom = profile!=null and profile.custom
	if custom:
		g.ball(Vector3(0,0.93,0.07),Vector3(0.446,0.51,0.4),paint)
		custom_driver(g,profile,paint)
		driver = g.finish(shell)
	else:
		driver = Cast.model(shell,stock)
	driver.position = vehicle.seat
	if not custom and stock==10 and vehicle_id==1:
		driver.position.y += 0.22 # Clear the high bench back.
	if custom and profile.portrait:
		fit_face(profile.portrait)
	for s in [-1,1]:
		g.tube(Vector3(s*0.37,0.45,0.58),0.23,0,1.16,Color("ff8c14"),7,PIPE)
		g.tube(Vector3(s*0.37,0.45,0.31),0.29,0,0.72,Color("fff745"),7,PIPE)
	jets = g.finish(shell)
	jets.position.z = 1.48
	jets.hide()
	for i in 16:
		var rot = Basis(Vector3.UP,i*TAU/16)
		g.box(rot*Vector3(1.66,0,0),Vector3(0.06,0.13,0.48),Color("52fbff"),rot)
	shield = g.finish(shell)
	shield.hide()
	for s in [-1,1]:
		for k in 6:
			g.box(Vector3(s*(0.78+0.12*k),0.12+0.09*(k%3),1.31+k*0.095),Vector3(0.065,0.064,0.49),Color("54ecff") if k%2 else WHITE,Basis(Vector3.UP,s*0.48))
	sparks = g.finish(shell)
	sparks.hide()

func custom_driver(g,profile,paint):
	var skin = profile.SKIN[profile.skin]
	var hair = profile.HAIR_COLORS[profile.tint]
	g.tube(Vector3(0,1.23,0),0.29,0.27,0.35,skin)
	g.ball(Vector3(0,1.15,0),Vector3(0.44,0.13,0.42),paint)
	g.ball(Vector3(0,1.84,0),Vector3(0.66,0.755,0.652),skin,24,16)
	for side in [-1,1]:
		g.ball(Vector3(side*0.633,1.78,-0.01),Vector3(0.134,0.2,0.126),skin,10,8)
		g.ball(Vector3(side*0.678,1.78,-0.09),Vector3(0.065,0.121,0.054),skin.darkened(0.18))
	if profile.hair!=4:
		g.ball(Vector3(0,2.01,0.163),Vector3(0.701,0.69,0.62),hair,20,12)
		g.ball(Vector3(0,2.393,0.035),Vector3(0.59,0.316,0.54),hair,16,10)
		for side in [-1,1]:
			g.ball(Vector3(side*0.558,2.068,0.032),Vector3(0.138,0.318,0.236),hair)
	match profile.hair:
		1:
			for j in 4:
				g.ball(Vector3(-0.31+j*0.16,2.56+0.053*j,-0.158),Vector3(0.24,0.21,0.275),hair)
		2:
			for j in range(-3,4):
				var angle = j*0.325
				var rot = Basis(Vector3.BACK,angle)
				g.tube(Vector3(0,1.98,0)+rot.y*0.75,0.212,0.018,0.44,hair,7,rot)
		3:
			for side in [-1,1]:
				g.ball(Vector3(side*0.556,2.384,0.226),Vector3.ONE*0.298,hair,14,10)
				g.ball(Vector3(side*0.524,2.302,0.103),Vector3(0.195,0.11,0.22),paint)
	if not profile.portrait:
		for side in [-1,1]:
			g.ball(Vector3(side*0.215,1.88,-0.61),Vector3(0.074,0.12,0.045),INK)
			g.ball(Vector3(side*0.215-0.017,1.93,-0.65),Vector3.ONE*0.022,WHITE)
			g.ball(Vector3(side*0.32,1.705,-0.55),Vector3(0.099,0.049,0.028),skin.lerp(Color("ff5666"),0.54))
			g.box(Vector3(side*0.082,1.574,-0.61),Vector3(0.18,0.036,0.03),INK,Basis(Vector3.BACK,side*0.23))

func animate(dt, r, clock):
	shell.rotation.y = -r.visual_angle() - r.slide*0.31 + TAU*r.spin/0.85
	shell.rotation.z = r.steer*(vehicle.lean if vehicle else 0.045)
	shell.position.y = r.height
	if vehicle:
		vehicle.animate(dt,r,clock)
	driver.rotation.z = -r.steer*0.117
	jets.visible = r.boost > 0
	jets.scale.z = 1.0+sin(clock*54)*0.27
	shield.visible = r.guard > 0
	shield.position.y = 0.8+0.25*sin(clock*6)
	shield.rotation.y = clock*3
	sparks.visible = r.charge > 0.28
	sparks.scale.z = 0.99+0.11*sin(clock*50)
	for w in wheels:
		w.rotation.x -= dt*r.speed/w.position.y
		if w.get_meta("steers",w.position.z < 0):
			w.rotation.y = -r.steer*0.36


# Fit the portrait to the head with a curved, UV-mapped oval. Screen
# right is kart-local -X when looking at the front of the driver.
func fit_face(texture: Texture2D):
	var mesh = SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for band in 8:
		for i in 32:
			var a = Vector2.from_angle(TAU*i/32)
			var b = Vector2.from_angle(TAU*(i+1)/32)
			var r0 = band/8.0
			var r1 = (band+1)/8.0
			for p in [a*r0,a*r1,b*r1,a*r0,b*r1,b*r0]:
				mesh.set_color(Color.WHITE.darkened(0.20*pow(p.length(),4)))
				mesh.set_uv(Vector2(0.5,0.5)+p*0.5)
				mesh.add_vertex(Vector3(-0.596*p.x,1.837-0.67*p.y,-0.69+0.341*p.length_squared()))
	var face = MeshInstance3D.new()
	face.name = "Face"
	face.mesh = mesh.commit()
	var material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.albedo_texture = texture
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	face.material_override = material
	driver.add_child(face)
