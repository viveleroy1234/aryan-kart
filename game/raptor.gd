extends "res://vehicle.gd"

const TITLE = "Velociraptor"
const STATS = Vector4i(5,5,3,1)
const SIZE = Vector2(1.52,4.0)
var legs: Array[Node3D] = []
var phase := 0.0

func body():
	var hide = Color("778054")
	var under = Color("c9b57b")
	seat = Vector3(0,0.58,0.20)
	lean = 0.08
	oval(0,1.38,0.13,0.47,0.47,0.88,hide)
	oval(0,1.17,-0.15,0.36,0.25,0.60,under)
	rod(Vector3(0,1.55,-0.44),Vector3(0,2.03,-0.84),0.27,hide,0.22)
	oval(0,2.01,-1.17,0.32,0.25,0.55,hide)
	oval(0,1.87,-1.38,0.26,0.15,0.38,under)
	rod(Vector3(0,1.40,0.68),Vector3(0,1.33,1.26),0.28,hide,0.16)
	rod(Vector3(0,1.33,1.26),Vector3(0,1.55,1.94),0.16,hide,0.018)
	for s in [-1,1]:
		oval(s*0.131,2.05,-1.665,0.038,0.029,0.041,DARK)
		for i in 4:
			oval(s*(0.39-absf(i-1.5)*0.04),1.57,i*0.23-0.18,0.066,0.16,0.062,Color("424832"))
		for i in 3:
			rod(Vector3(s*0.44,1.14,-0.83),Vector3(s*(0.4+i*0.05),1.045,-1.04),0.031,DARK,0.008)
		oval(s*0.29,2.10,-1.25,0.046,0.072,0.071,GOLD)
		oval(s*0.329,2.10,-1.27,0.015,0.043,0.027,DARK)
		for i in 4:
			oval(s*0.21,1.90,-1.20-i*0.11,0.034,0.037,0.053,DARK)
		rod(Vector3(s*0.33,1.48,-0.43),Vector3(s*0.44,1.12,-0.56),0.075,hide)
		rod(Vector3(s*0.44,1.12,-0.56),Vector3(s*0.43,1.17,-0.90),0.057,hide)
		var mesh = Geo.new()
		mesh.ball(Vector3(0,-0.31,-0.16),Vector3(0.25,0.44,0.27),hide)
		mesh.tube(Vector3(0,-0.84,0.03),0.10,0.13,0.63,hide,8,Basis(Vector3.RIGHT,-0.4))
		mesh.ball(Vector3(0,-1.22,-0.13),Vector3(0.18,0.11,0.34),hide)
		for j in 3:
			mesh.ball(Vector3((j-1)*0.09,-1.23,-0.42),Vector3(0.047,0.045,0.15),under)
		var leg = mesh.finish(kart.shell)
		leg.position = Vector3(s*0.43,1.34,0.33)
		legs.append(leg)
	for i in 7:
		g.tube(Vector3(0,1.78-i*0.025,-0.35+i*0.17),0.105,0.012,0.20,hide.darkened(0.28),5)
	box(0,1.67,0.27,0.83,0.10,0.72,Color("694531"))
	hands(0,1.78,-0.05)

func animate(dt,r,_clock):
	phase += dt*minf(19,absf(r.speed)*0.78)
	var stride = minf(absf(r.speed)*0.085,0.68)
	for i in legs.size():
		legs[i].rotation.x = sin(phase+i*PI)*stride
		legs[i].position.y = 1.34+maxf(0,cos(phase+i*PI))*stride*0.22
	kart.driver.position.y = seat.y+sin(phase*2)*stride*0.08
