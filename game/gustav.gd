extends "res://vehicle.gd"

const TITLE = "Schwerer Gustav"
const STATS = Vector4i(1,1,1,5)
const SIZE = Vector2(2.96,4.82)

func body():
	var steel = paint.lerp(Color("637279"),0.72)
	seat = Vector3(0,0.89,0.91)
	lean = 0.01
	# A miniature railway-themed racer, not a functional artillery system.
	box(0,0.55,0,2.59,0.39,4.64,DARK)
	box(0,0.90,0,2.42,0.37,4.51,steel)
	box(0,1.23,0.74,1.84,0.44,2.44,steel)
	box(0,1.63,0.08,1.22,0.65,1.20,steel)
	rod(Vector3(0,1.85,-0.24),Vector3(0,1.85,-2.31),0.18,steel)
	oval(0,1.85,-2.30,0.21,0.21,0.085,paint)
	box(0,1.47,1.65,0.80,0.26,0.39,DARK)
	for s in [-1,1]:
		for z in [-1.90,-1.25,-0.60,0.65,1.30,1.95]:
			wheel(s*1.23,z,0.35,0.35,false,steel)
		box(s*1.31,0.83,0,0.18,0.17,4.53,steel)
		for j in 7:
			box(s*0.96,1.24,-1.93+j*0.27,0.08,0.34,0.13,DARK)
		box(s*1.14,1.02,2.25,0.19,0.14,0.05,RED)
		box(s*1.14,1.02,-2.25,0.19,0.14,0.05,CREAM)
