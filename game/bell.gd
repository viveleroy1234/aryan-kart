extends "res://vehicle.gd"

const TITLE = "Glocke"
const STATS = Vector4i(5,3,5,2)
const SIZE = Vector2(2.42,2.42)

func body():
	var stamp = QuadMesh.new()
	stamp.size = Vector2.ONE*0.71
	stamp.material = ShaderMaterial.new()
	stamp.material.shader = preload("res://bell_mark.gdshader")
	stamp.material.set_shader_parameter("box_face",preload("res://power_box.png"))
	for j in 4:
		var yaw = Basis(Vector3.UP,j*PI/2)
		var badge = MeshInstance3D.new()
		badge.mesh = stamp
		badge.transform = Transform3D(yaw*Basis(Vector3.RIGHT,-0.52),yaw*Vector3(0,0.94,0.947))
		kart.shell.add_child(badge)
	lean = 0.12
	seat = Vector3(0,0.81,0)
	var metal = Color("70777a")
	var brass = Color("aa8957")
	g.tube(Vector3(0,0.49,0),1.21,1.21,0.19,DARK,24)
	g.tube(Vector3(0,0.79,0),1.10,0.79,0.51,metal,24)
	g.tube(Vector3(0,1.15,0),0.79,0.63,0.34,metal,24)
	g.tube(Vector3(0,1.34,0),0.63,0.61,0.14,STEEL,24)
	g.tube(Vector3(0,1.43,0),0.51,0.51,0.10,DARK,24)
	g.tube(Vector3(0,0.27,0),0.82,0.66,0.13,brass,24)
	g.tube(Vector3(0,0.61,0),1.11,1.08,0.08,brass,24)
	g.tube(Vector3(0,1.05,0),0.84,0.8,0.09,brass,24)
	g.tube(Vector3(0,1.55,0),0.52,0.45,0.21,metal,18)
	for i in 12:
		var rot = Basis(Vector3.UP,TAU*i/12)
		g.box(rot*Vector3(1.206,0.49,0),Vector3(0.035,0.10,0.18),brass,rot)
		if i%3==0:
			continue
		rod(rot*Vector3(1.08,0.62,0),rot*Vector3(0.68,1.31,0),0.033,DARK)
		g.ball(rot*Vector3(0.84,1.06,0),Vector3.ONE*0.055,STEEL,6,4)

func animate(_dt,_r,clock):
	kart.shell.position.y += 0.065*sin(clock*3.1)
