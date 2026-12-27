extends "res://bike_body.gd"

const TITLE = "Motorcycle + Basket"
const STATS = Vector4i(4,3,3,3)
const SIZE = Vector2(2.10,3.03)

func body():
	lean = 0.045
	seat = Vector3(-0.44,0.17,0.25)
	build_bike(-0.44)
	var basket = Color("747652")
	for z in [-0.38,0.60]:
		rod(Vector3(-0.43,0.42,z),Vector3(0.85,0.42,z),0.064,STEEL)
	oval(0.47,0.61,0.08,0.47,0.35,1.09,basket)
	box(0.47,0.92,0.19,0.70,0.11,1.15,DARK)
	box(0.47,1.07,0.63,0.6,0.34,0.14,Color("755039"),0.16)
	g.tube(Vector3(0.46,1.16,0.92),0.36,0.36,0.18,RUBBER,14)
	g.tube(Vector3(0.46,1.26,0.92),0.22,0.22,0.04,basket,10)
	g.tube(Vector3(0.47,0.68,-0.96),0.11,0.11,0.12,CREAM,10,PIPE)
	box(0.47,1.00,0.78,0.64,0.38,0.20,basket)
	box(0.47,1.03,-0.39,0.68,0.14,0.09,STEEL)
	for s in [-1,1]:
		box(0.47+s*0.36,0.94,0.21,0.08,0.35,1.13,basket)
	wheel(0.90,0.36,0.37,0.27,false,basket)
	oval(0.90,0.78,0.36,0.23,0.13,0.48,basket)
