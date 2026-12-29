extends "res://vehicle.gd"

const TITLE = "Schwerer Gustav"
const STATS = Vector4i(1,1,1,5)
const SIZE = Vector2(2.96,4.82)

func body():
	plus_mark(Vector3(0,0.94,2.36),Vector3.BACK,0.64)
	for side in [-1,1]:
		plus_mark(Vector3(side*0.86,1.61,0.03),Vector3.RIGHT*side,0.68)
	var steel = Color("596169")
	var trim = Color("8a9192")
	seat = Vector3(0,0.89,0.91)
	lean = 0.01
	# A miniature railway-themed racer, not a functional artillery system.
	box(0,0.55,0,2.59,0.39,4.64,DARK)
	box(0,0.90,0,2.42,0.37,4.51,steel)
	box(0,1.23,0.74,1.84,0.44,2.44,steel)
	box(0,1.63,0.08,1.22,0.65,1.20,steel)
	rod(Vector3(0,1.85,-0.24),Vector3(0,2.18,-2.31),0.18,steel)
	rod(Vector3(0,1.85,-0.24),Vector3(0,1.98,-1.06),0.246,trim)
	rod(Vector3(0,2.15,-2.12),Vector3(0,2.19,-2.35),0.211,trim)
	g.tube(Vector3(0,2.19,-2.37),0.145,0.145,0.03,DARK,12,PIPE)
	box(0,0.97,2.29,2.36,0.18,0.11,Color("824130"))
	box(0,1.47,1.65,0.80,0.26,0.39,DARK)
	for s in [-1,1]:
		for z in [-1.92,-1.20,-0.48,0.48,1.20,1.92]:
			wheel(s*1.23,z,0.35,0.35,false,trim)
		box(s*1.07,1.49,-1.04,0.045,0.055,1.93,trim)
		box(s*1.14,1.47,1.24,0.055,0.055,1.8,trim)
		for j in 5:
			box(s*1.14,1.27,0.35+j*0.44,0.055,0.43,0.055,trim)
			box(s*0.64,0.67+0.19*j,2.3,0.46,0.05,0.08,trim)
		box(s*0.71,1.60,0.03,0.19,0.89,0.81,trim)
		g.tube(Vector3(s*0.81,1.79,-0.05),0.21,0.21,0.09,DARK,12,AXLE)
		box(s*1.31,0.83,0,0.18,0.17,4.53,steel)
		for j in 7:
			box(s*1.07,1.27,-1.97+j*0.31,0.05,0.45,0.06,trim)
		box(s*1.14,1.02,2.25,0.19,0.14,0.05,RED)
		box(s*1.14,1.02,-2.25,0.19,0.14,0.05,CREAM)
