extends "res://vehicle.gd"

const TITLE = "Six Wheel Mercedes"
const STATS = Vector4i(4,3,2,4)
const SIZE = Vector2(2.52,4.30)

func body():
	var body_color = paint.lerp(Color("28372c"),0.42)
	seat = Vector3(0,0.23,0.30)
	lean = 0.028
	box(0,0.53,0,1.73,0.26,4.1,DARK)
	box(0,0.75,0,1.65,0.38,4.1,body_color)
	box(0,1.00,-1.18,1.08,0.54,1.76,body_color)
	box(0,1.17,-2.02,0.72,0.61,0.12,STEEL)
	box(0,1.17,-2.09,0.58,0.51,0.05,DARK)
	for i in 7:
		box(-0.25+i*0.083,1.17,-2.13,0.028,0.45,0.025,STEEL)
	box(0,0.50,-2.08,2.09,0.12,0.10,STEEL)
	box(0,1.07,1.34,1.73,0.46,1.40,body_color)
	box(0,1.34,0.95,1.45,0.45,0.20,DARK)
	for s in [-1,1]:
		box(s*0.79,1.10,0.13,0.13,0.47,1.60,body_color)
		box(s*0.82,1.37,0.13,0.10,0.08,1.64,STEEL)
		box(s*0.78,1.62,-0.38,0.055,0.54,0.055,STEEL,0.12)
		for z in [-1.46,0.84,1.58]:
			wheel(s*1.04,z,0.41,0.36,z<0,body_color)
			oval(s*1.01,0.78,z,0.25,0.18,0.59,body_color)
		g.tube(Vector3(s*0.77,1.01,-1.91),0.19,0.19,0.15,STEEL,12,PIPE)
		g.tube(Vector3(s*0.77,1.01,-2.00),0.155,0.155,0.05,CREAM,12,PIPE)
		box(s*0.71,0.83,2.05,0.18,0.12,0.05,RED)
		# Running boards and hood louvers.
		box(s*0.94,0.50,-0.30,0.29,0.09,1.25,DARK)
		for j in 9:
			box(s*0.56,0.98,-1.76+j*0.13,0.027,0.30,0.049,DARK)
	box(0,1.88,-0.35,1.59,0.065,0.065,STEEL)
	hands(0,1.23,-0.39)
