extends "res://vehicle.gd"

func build_bike(x: float):
	var enamel = Color("454e40") if x else Color("662e28")
	wheel(x,-0.98,0.44,0.23,true,STEEL)
	wheel(x,0.99,0.44,0.28,false,STEEL)
	for s in [-1,1]:
		rod(Vector3(x+s*0.13,0.47,-0.98),Vector3(x+s*0.13,1.10,-0.62),0.057,STEEL)
		rod(Vector3(x+s*0.17,0.47,0.98),Vector3(x+s*0.17,0.70,0.01),0.045,DARK)
		rod(Vector3(x+s*0.19,0.53,0.15),Vector3(x+s*0.21,0.48,1.35),0.087,STEEL)
		oval(x+s*0.04,0.79,-0.98,0.20,0.17,0.49,enamel)
		oval(x+s*0.04,0.79,0.99,0.20,0.20,0.52,enamel)
		rod(Vector3(x+s*0.21,0.48,1.33),Vector3(x+s*0.21,0.48,1.38),0.066,RUBBER)
		rod(Vector3(x+s*0.41,1.2,-0.62),Vector3(x+s*0.46,1.43,-0.56),0.023,STEEL)
		oval(x+s*0.46,1.43,-0.56,0.085,0.075,0.036,DARK)
		oval(x+s*0.34,0.82,0.15,0.13,0.28,0.18,Color("564437"))
		box(x+s*0.34,0.54,0.09,0.22,0.15,0.4,RUBBER)
		rod(Vector3(x+s*0.10,1.09,-0.61),Vector3(x+s*0.45,1.20,-0.63),0.037,STEEL)
		oval(x+s*0.31,0.64,0,0.19,0.19,0.20,DARK)
	box(x,0.65,0,0.47,0.48,0.57,STEEL)
	for i in 5:
		box(x,0.53+i*0.074,0,0.49,0.039,0.61,DARK)
	oval(x,1.03,-0.29,0.32,0.32,0.58,enamel)
	oval(x,1.03,0.42,0.29,0.11,0.46,Color("53392a"))
	g.tube(Vector3(x,1.34,-0.32),0.084,0.084,0.04,STEEL,8)
	g.tube(Vector3(x,1.10,-0.78),0.19,0.19,0.13,DARK,12,PIPE)
	g.tube(Vector3(x,1.10,-0.86),0.15,0.15,0.04,CREAM,12,PIPE)
	box(x,0.96,1.31,0.22,0.12,0.06,RED)
	hands(x,1.18,-0.64)
