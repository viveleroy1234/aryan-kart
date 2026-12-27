extends "res://vehicle.gd"

const TITLE = "Motorcycle Chariot"
const STATS = Vector4i(4,4,2,4)
const SIZE = Vector2(2.76,4.35)

func body():
	lean = 0.035
	seat = Vector3(0,0.19,0.91)
	var leather = Color("78432d")
	var bronze = Color("af8954")
	var enamel = Color("313838")
	for s in [-1,1]:
		var x = s*0.89
		wheel(x,-1.58,0.42,0.24,true,STEEL)
		wheel(x,-0.01,0.42,0.24,false,STEEL)
		oval(x,0.93,-0.93,0.31,0.29,0.55,enamel)
		rod(Vector3(x,0.42,-0.01),Vector3(x,0.83,-0.66),0.078,enamel)
		rod(Vector3(x,0.42,-0.01),Vector3(x,0.91,-0.09),0.061,STEEL)
		rod(Vector3(x,1.21,-1.16),Vector3(s*0.36,1.24,0.32),0.032,leather)
		box(x,1.18,-1.16,0.72,0.068,0.065,STEEL)
		oval(x,0.79,-1.58,0.165,0.13,0.44,enamel)
		oval(x,0.88,-0.06,0.25,0.13,0.32,DARK)
		box(x,0.62,-0.66,0.43,0.46,0.51,STEEL)
		for j in 5:
			box(x,0.51+j*0.07,-0.66,0.46,0.035,0.55,DARK)
		rod(Vector3(x,0.43,-1.58),Vector3(x,1.16,-1.18),0.10,STEEL)
		g.tube(Vector3(x,1.06,-1.42),0.16,0.16,0.12,CREAM,12,PIPE)
		rod(Vector3(x,0.56,0.16),Vector3(s*0.58,0.64,1.01),0.07,STEEL)
		wheel(s*1.17,1.33,0.43,0.32,false,bronze)
		box(s*0.86,0.99,1.22,0.12,0.76,1.40,leather)
		box(s*0.90,1.38,1.19,0.13,0.10,1.43,bronze)
		for j in 3:
			box(s*0.93,0.97,0.77+j*0.37,0.06,0.48,0.08,bronze)
	box(0,0.43,1.33,2.36,0.14,0.14,STEEL)
	box(0,0.58,1.20,1.76,0.29,1.77,DARK)
	box(0,1.05,1.94,1.74,0.82,0.14,leather)
	box(0,1.02,0.51,1.65,0.56,0.11,leather)
	box(0,1.33,0.51,1.69,0.10,0.14,bronze)
	box(0,1.45,2.01,1.78,0.1,0.12,bronze)
	for j in 5:
		box((j-2)*0.32,1.1,2.02,0.06,0.61,0.045,bronze)
	hands(0,1.24,0.32)
