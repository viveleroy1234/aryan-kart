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
var glow: MeshInstance3D
var glow_alpha := 0.0
var glow_age := 0.0
var jets: MeshInstance3D
var foot_sparks: Array[CPUParticles3D] = []
var shield: MeshInstance3D
var sparks: Node3D
var driver: Node3D
var wave_arm: MeshInstance3D
var custom_wave := false
var wheels = []
var car_id: int
const Vehicles = preload("res://vehicles.gd")
var vehicle_id := 1
var vehicle

func build(id: int,profile=null,choice := 1,character := 0,stock_face=null):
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
	rider(g,profile,paint,stock_face)
	shield.position.y = 1.31+vehicle.seat.y*0.52
	var radius = maxf(2.07,1.81+vehicle.seat.y*0.55)
	shield.scale = Vector3(radius,radius,maxf(radius,size.y*0.55+0.38))
	sparks.position.z = size.y*0.5-1.51

func rider(g,profile,paint,stock_face):
	var custom = profile!=null and profile.custom
	if custom:
		var skin = Cast.edge_tone(profile.portrait,-1,profile.SKIN[profile.skin])
		g.ball(Vector3(0,0.93,0.07),Vector3(0.446,0.51,0.4),paint)
		g.tube(Vector3(0,1.23,0),0.29,0.27,0.35,skin)
		g.ball(Vector3(0,1.15,0),Vector3(0.44,0.13,0.42),paint)
		custom_head(g,profile,paint,skin)
		driver = g.finish(shell)
		custom_wave = true
		var arm = Basis(Vector3.RIGHT,0.89)
		g.tube(-arm.y*0.24,0.122,0.151,0.53,paint,9,arm)
		g.ball(-arm.y*0.57,Vector3.ONE*0.15,skin)
		wave_arm = g.finish(driver)
		wave_arm.position = Vector3(0.42,1.12,0)
		wave_arm.hide()
		if profile.portrait:
			Cast.fit_face(driver,profile.portrait,skin)
	else:
		driver = Cast.model(shell,stock,false,stock_face,0.0,vehicle_id==12,true)
		wave_arm = driver.get_node("RightArm")
	driver.position = vehicle.seat
	if not custom and stock==10 and vehicle_id==1:
		driver.position.y += 0.22 # Clear the high bench back.
	if vehicle_id in [6,7,11]:
		for leg in vehicle.legs:
			make_foot_sparks(leg)
	elif vehicle_id!=12:
		make_exhaust()
	shield = MeshInstance3D.new()
	var orb = SphereMesh.new()
	orb.radial_segments = 40
	orb.rings = 22
	orb.radius = 1.0
	orb.height = 2.0
	shield.mesh = orb
	var field = ShaderMaterial.new()
	field.shader = preload("res://shield.gdshader")
	shield.material_override = field
	shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.add_child(shield)
	shield.hide()
	for s in [-1,1]:
		for k in 6:
			g.box(Vector3(s*(0.78+0.12*k),0.12+0.09*(k%3),1.31+k*0.095),Vector3(0.065,0.064,0.49),Color.WHITE,Basis(Vector3.UP,s*0.48))
	sparks = g.finish(shell)
	sparks.material_override.albedo_texture = null
	sparks.hide()

func make_foot_sparks(leg):
	var spray = CPUParticles3D.new()
	spray.emitting = false
	spray.amount = 18
	spray.lifetime = 0.21
	spray.local_coords = true
	spray.direction = Vector3(signf(leg.position.x)*0.45,0.58,1)
	spray.spread = 36
	spray.initial_velocity_min = 7
	spray.initial_velocity_max = 14
	spray.gravity = Vector3.DOWN*24
	spray.particle_flag_align_y = true
	var shard = BoxMesh.new()
	shard.size = Vector3(0.054,0.24,0.054)
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shard.material = mat
	spray.mesh = shard
	var ramp = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0,0.35,1.0])
	ramp.colors = PackedColorArray([Color.WHITE,Color("ffdf40"),Color("ff541400")])
	spray.color_ramp = ramp
	shell.add_child(spray)
	foot_sparks.append(spray)

func make_exhaust():
	var mesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var size = Vehicles.dimensions(vehicle_id)
	for side in [-1,1]:
		for j in 3:
			var axis = Vector3.RIGHT.rotated(Vector3.BACK,j*PI/3)
			for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				mesh.surface_set_uv(uv)
				mesh.surface_set_uv2(Vector2(j*2.7+side,0))
				var p = Vector3(side*size.x*.20,.48+uv.x*.14,uv.x*1.95)
				mesh.surface_add_vertex(p+axis*(uv.y-.5)*.81)
	mesh.surface_end()
	jets = MeshInstance3D.new()
	jets.mesh = mesh
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://exhaust.gdshader")
	jets.material_override = mat
	jets.position.z = size.y*.44
	jets.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.add_child(jets)
	jets.hide()

static func custom_head(g,profile,paint,skin):
	var hair = profile.HAIR_COLORS[profile.tint]
	if not profile.portrait:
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

func update_glow(dt,active):
	glow_alpha = move_toward(glow_alpha,1.0 if active else 0.0,dt*(5.0 if active else 3.2))
	if glow_alpha<=0:
		glow_age = 0.0
		if glow:
			glow.hide()
		return
	if not glow:
		glow = MeshInstance3D.new()
		var plane = PlaneMesh.new()
		var diameter = maxf(8.0,Vehicles.dimensions(vehicle_id).y*2.3)
		plane.size = Vector2.ONE*diameter
		glow.mesh = plane
		var mat = ShaderMaterial.new()
		mat.shader = preload("res://boost_glow.gdshader")
		mat.set_shader_parameter("box_face",preload("res://power_box.png"))
		glow.material_override = mat
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.position.y = 0.085
		add_child(glow)
	glow.show()
	glow_age += dt
	var pulse = sin(glow_age*11.0)
	var burst = exp(-glow_age*5.0)
	glow.scale = Vector3.ONE*(1.0+0.065*pulse+0.18*burst)
	glow.rotate_y(dt*(2.4+burst*3.0))
	glow.material_override.set_shader_parameter("age",glow_age)
	glow.material_override.set_shader_parameter("strength",smoothstep(0.0,1.0,glow_alpha))

func animate(dt, r, clock):
	update_glow(dt,r.glow_time>0 and r.boost>0)
	# Ease into a half turn and hold the greeting through the apex.
	var progress = fposmod(r.air.visual_angle,TAU)/TAU
	var enter = smoothstep(0.0,0.31,progress)
	var exit = smoothstep(0.69,1.0,progress)
	var wave = enter-exit
	var yaw = -r.visual_angle() - r.slide*(0.14 if r.inward else 0.31)
	shell.rotation.y = yaw*(1.0-wave) + TAU*r.spin/0.85 + PI*(enter+exit)
	if wave_arm:
		wave_arm.visible = not custom_wave or wave>0.01
		wave_arm.basis = Basis(Vector3.BACK,wave*(PI*0.75+0.19*sin(progress*TAU*3)))*Basis(Vector3.RIGHT,-0.89*wave)*Basis.from_scale(Vector3(1,1+0.29*wave,1+0.29*wave))
		if vehicle and vehicle.right_hand:
			vehicle.right_hand.visible = wave<0.01
	shell.rotation.x = clampf(r.air.vertical_velocity*0.019,-0.16,0.16) if r.air.airborne else 0.0
	shell.rotation.z = r.steer*(vehicle.lean if vehicle else 0.045)
	shell.position.y = r.height
	if vehicle:
		vehicle.animate(dt,r,clock)
	driver.rotation.z = -r.steer*0.117
	if jets:
		jets.visible = r.boost>0
		if jets.visible:
			jets.scale.z = (1.22 if r.super_boost>0 else 1.0)+sin(clock*43)*0.09
			jets.material_override.set_shader_parameter("surge",1.0 if r.super_boost>0 else 0.0)
	for i in foot_sparks.size():
		var spray = foot_sparks[i]
		var foot = Vector3(0,-1.14,0.05) if vehicle_id!=7 else Vector3(0,-1.22,-0.13)
		spray.position = vehicle.legs[i].transform*foot
		spray.emitting = r.boost>0 and spray.position.y<0.38
	shield.visible = r.guard > 0
	if shield.visible:
		shield.material_override.set_shader_parameter("charge",r.guard)
	sparks.visible = r.drift_tier()>0
	if sparks.visible:
		sparks.material_override.albedo_color = r.drift_color()
	sparks.scale.z = 0.99+0.11*sin(clock*50)
	for w in wheels:
		w.rotation.x -= dt*r.speed/w.position.y
		if w.get_meta("steers",w.position.z < 0):
			w.rotation.y = -r.steer*0.36
