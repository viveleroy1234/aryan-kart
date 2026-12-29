extends "res://vehicle.gd"

const TITLE = "Kubelwagen"
const STATS = Vector4i(3,4,4,2)
const SIZE = Vector2(2.12,3.32)

func body():
	plus_mark(Vector3(0,0.87,1.55),Vector3.BACK,0.51)
	for side in [-1,1]:
		plus_mark(Vector3(side*0.876,0.86,0.06),Vector3.RIGHT*side,0.5)
	var body_color = Color("bba579")
	seat = Vector3(0,0.12,0.18)
	box(0,0.45,0,1.67,0.32,3.04,DARK)
	box(0,0.68,0,1.6,0.35,3.03,body_color)
	box(0,0.91,-0.97,1.58,0.23,1.04,body_color,-0.1)
	box(0,0.97,1.2,1.61,0.37,0.61,body_color)
	box(0,1.05,0.7,1.36,0.48,0.19,Color("584637"),0.14)
	# Hood-mounted spare and a folded canvas roof.
	g.tube(Vector3(0,1.095,-1.03),0.445,0.445,0.18,RUBBER,16)
	g.tube(Vector3(0,1.19,-1.03),0.277,0.277,0.04,body_color,12)
	g.tube(Vector3(0,1.22,-1.03),0.1,0.1,0.05,STEEL,8)
	g.tube(Vector3(0,1.25,1.15),0.147,0.147,1.63,Color("635846"),10,AXLE)
	for s in [-1,1]:
		box(s*0.77,0.91,0.18,0.12,0.48,1.86,body_color)
		for j in 9:
			box(s*0.844,0.9,j*0.19-0.58,0.05,0.4,0.068,body_color.darkened(0.25))
		box(s*0.83,1.16,0.15,0.09,0.07,1.83,Color("897751"))
		for z in [-1.04,1.01]:
			wheel(s*0.89,z,0.4,0.26,z<0,body_color)
			box(s*0.87,0.849,z,0.42,0.09,0.93,body_color)
		g.tube(Vector3(s*0.637,0.9,-1.54),0.153,0.153,0.14,DARK,10,PIPE)
		g.tube(Vector3(s*0.637,0.9,-1.62),0.123,0.123,0.04,CREAM,10,PIPE)
		box(s*0.65,0.84,1.53,0.2,0.12,0.06,RED)
		box(s*0.47,1.25,1.15,0.085,0.32,0.3,DARK)
		box(s*0.76,1.34,-0.51,0.06,0.64,0.07,DARK,0.19)
	box(0,1.64,-0.45,1.58,0.066,0.071,DARK)
	box(0,0.49,-1.57,1.88,0.115,0.12,STEEL)
	for j in 4:
		box(0,0.78+j*0.075,1.52,0.81,0.04,0.045,DARK)
	hands(0,1.09,-0.35)
