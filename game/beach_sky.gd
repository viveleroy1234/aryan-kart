extends RefCounted

const Geo = preload("res://geometry.gd")
const STEEL = Color("36464a")
const INK = Color("20282d")
var guns = []
var tracers: MultiMesh
var flights = []
var bursts = []

func gun(frame):
	guns.append(frame.translated_local(Vector3(0,3.94,-8.04)))

func build(track):
	var batch = MultiMeshInstance3D.new()
	tracers = MultiMesh.new()
	tracers.transform_format = MultiMesh.TRANSFORM_3D
	tracers.instance_count = guns.size()*6
	tracers.mesh = BoxMesh.new()
	tracers.mesh.size = Vector3(0.13,0.13,3.6)
	var white = StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color(1.6,1.6,1.6)
	batch.material_override = white
	batch.multimesh = tracers
	track.add_child(batch)

	var g = Geo.new()
	for side in [-1,1]:
		var p = Vector3(side*12,2,11)
		g.frame = Transform3D.IDENTITY if side<0 else Transform3D(Basis.IDENTITY,p)
		g.tube(Vector3.ZERO,0.99,0.32,10.6,STEEL,8,Basis(Vector3.RIGHT,PI/2))
		g.ball(Vector3(0,0.67,-1),Vector3(0.65,0.74,1.44),Color("72939a"))
		g.ball(Vector3(0,0,-5.27),Vector3(1,1,1),INK)
		g.box(Vector3(0,0,-6.21),Vector3(3.9,0.24,0.15),INK,Basis(Vector3.BACK,0.68))
		g.box(Vector3(0,0,4.1),Vector3(5,0.24,1.4),INK)
		g.box(Vector3(0,0.87,4.4),Vector3(0.3,1.85,1.7),STEEL)
		for s in [-1,1]:
			var wing = Basis(Vector3.UP,-s*0.13)
			g.box(Vector3(4*s,0,-1),Vector3(8,0.4,2.4),STEEL,wing)
			g.box(Vector3(7*s,0,-0.6),Vector3(0.7,0.43,2.45),Color("dab365"),wing)
	var pair = g.finish(track,245)
	for i in 8:
		var planes = pair if i==0 else pair.duplicate()
		if i:
			track.add_child(planes)
		flights.append(planes)
	g.frame = Transform3D.IDENTITY
	for j in 7:
		var angle = TAU*j/7
		g.ball(Vector3(cos(angle),sin(angle),j%3-1)*1.75,Vector3.ONE*(1.35+j%3*0.4),INK.lightened(0.05*(j%3)),7,5)
	var cloud = g.finish(track,210)
	g.ball(Vector3.ZERO,Vector3.ONE*3.4,Color("ff8b21"),9,6)
	g.ball(Vector3.ZERO,Vector3.ONE*2.7,Color("fff9ac"),8,5)
	for j in 11:
		var rot = Basis(Vector3.BACK,j*2.4)
		g.box(rot.y*4.4,Vector3(0.29,3.1+j%4,0.29),Color("ffcd64"),rot)
	var flash = g.finish(track,210)
	for i in 22:
		var puff = cloud if i==0 else cloud.duplicate()
		var flare = flash if i==0 else flash.duplicate()
		if i:
			track.add_child(puff)
			track.add_child(flare)
		bursts.append([track.at(i*track.length/22,(-1 if i%2 else 1)*(27+i%4*10),21+i%5*4),puff,flare])
	update(0.0)

func update(clock):
	var count = 0
	for i in guns.size():
		var time = fposmod(clock+i*1.77,2.86)
		for j in 6:
			var age = time-j*0.104
			if age<0 or age>0.88:
				continue
			var barrel = guns[i].rotated_local(Vector3.UP,0.035*sin(j*3.7+i))
			var d = age*117.0+1.8
			tracers.set_instance_transform(count,barrel.translated_local(Vector3(0,-d*0.024,-d)))
			count += 1
	tracers.visible_instance_count = count
	for i in flights.size():
		var t = fposmod(clock*34.0+i*137+34,850.0)
		var side = 1 if i%2 else -1
		var pos = Vector3(123+side*(t-425),26+i%3*5,-35-i*89+sin(t*.01)*24)
		var facing = Basis.looking_at(Vector3(side,0,0.24*cos(t*.01)))
		flights[i].transform = Transform3D(facing*Basis(Vector3.BACK,0.34*sin(t*.022)),pos)
	for i in bursts.size():
		var age = fposmod(clock+i*2.37,4.85)
		var b = bursts[i]
		var point = b[0]+Vector3(16*sin(floor((clock+i*2.37)/4.85)+i),0,0)
		b[2].visible = age<0.44
		if b[2].visible:
			b[2].position = point
			b[2].scale = Vector3.ONE*(0.1+sin(age*PI/0.44))
		b[1].visible = age>0.24 and age<3.6
		if b[1].visible:
			b[1].position = point+Vector3(age*1.9,age*1.5,0)
			b[1].scale = Vector3.ONE*(0.15+1.26*sin((age-0.24)*PI/3.36))
