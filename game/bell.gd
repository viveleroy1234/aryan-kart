extends "res://vehicle.gd"

const TITLE = "Glocke"
const STATS = Vector4i(5,3,5,2)
const SIZE = Vector2(2.42,2.42)

func body():
	lean = 0.12
	seat = Vector3(0,0.81,0)
	var metal = paint.lerp(Color("788e9d"),0.54)
	g.tube(Vector3(0,0.49,0),1.21,1.21,0.19,DARK,24)
	g.tube(Vector3(0,0.79,0),1.10,0.79,0.51,metal,24)
	g.tube(Vector3(0,1.15,0),0.79,0.63,0.34,metal,24)
	g.tube(Vector3(0,1.34,0),0.63,0.61,0.14,STEEL,24)
	g.tube(Vector3(0,1.43,0),0.51,0.51,0.10,DARK,24)
	g.tube(Vector3(0,0.27,0),0.82,0.66,0.13,Color("79f6fc"),24)
	for i in 12:
		var rot = Basis(Vector3.UP,TAU*i/12)
		g.box(rot*Vector3(0.99,0.54,0),Vector3(0.10,0.13,0.22),paint.lightened(0.45),rot)
