extends "res://vehicle.gd"

const TITLE = "Panzer IV"
const STATS = Vector4i(2,2,2,5)
const SIZE = Vector2(2.82,4.14)

func body():
	plus_mark(Vector3(0,1.6,1.12),Vector3.BACK,0.36)
	for side in [-1,1]:
		plus_mark(Vector3(side*0.704,1.64,0.55),Vector3.RIGHT*side,0.38)
	var armor = Color("a89a72")
	var trim = Color("756c50")
	seat = Vector3(0,0.93,0.35)
	lean = 0.016
	box(0,0.68,0,1.88,0.58,3.55,DARK)
	box(0,1.03,0,2.1,0.54,3.52,armor)
	box(0,1.14,-1.62,2.1,0.55,0.64,armor,-0.36)
	box(0,1.36,0.04,1.78,0.18,2.66,armor)
	box(0,1.59,0.08,1.39,0.49,1.62,armor)
	box(0,1.82,-0.49,1.13,0.29,0.58,armor,-0.17)
	rod(Vector3(0,1.73,-0.72),Vector3(0,1.79,-1.97),0.105,trim)
	box(0,1.79,-1.94,0.27,0.24,0.25,trim)
	g.tube(Vector3(0,1.79,-2.07),0.085,0.085,0.02,DARK,10,PIPE)
	g.tube(Vector3(0,1.48,-0.04),0.78,0.77,0.15,trim,12)
	box(0,1.59,0.95,1.16,0.38,0.32,trim)
	g.tube(Vector3(0,0.94,1.83),0.13,0.13,1.47,Color("695449"),10,AXLE)
	box(0,1.88,0.35,0.86,0.10,0.77,DARK)
	for s in [-1,1]:
		var x = 1.17*s
		box(x,0.50,0,0.46,0.86,3.77,RUBBER)
		for j in 17:
			for y in [0.105,0.91]:
				box(x,y,-1.76+j*0.22,0.46,0.075,0.15,DARK.lightened(0.13))
		for j in 8:
			wheel(x,-1.47+j*0.42,0.235,0.48,false,armor)
		for z in [-1.83,1.83]:
			g.tube(Vector3(x,0.54,z),0.24,0.24,0.49,DARK,10,AXLE)
			g.tube(Vector3(x,0.54,z),0.16,0.16,0.52,trim,10,AXLE)
		for j in 4:
			box(x,0.72,-1.26+j*0.84,0.49,0.16,0.47,trim)
		box(s*0.73,1.67,0.03,0.08,0.33,0.47,trim)
		box(s*0.78,1.7,0.03,0.05,0.09,0.27,DARK)
		box(s*0.56,1.24,-1.96,0.34,0.10,0.07,DARK)
		for j in 6:
			box(x,0.18+j*0.14,1.89,0.47,0.055,0.045,Color("54514a"))
		box(x,1.05,0,0.48,0.12,3.86,armor)
		box(s*0.86,1.45,-1.15,0.1,0.18,0.22,CREAM)
		box(s*0.81,1.35,1.74,0.17,0.13,0.05,RED)
		for j in 5:
			box(s*0.46,1.43,0.85+j*0.14,0.58,0.06,0.04,DARK)
