extends "res://vehicle.gd"

const TITLE = "Horse"
const STATS = Vector4i(3,4,5,1)
const SIZE = Vector2(1.38,3.70)
var legs: Array[Node3D] = []
var phase := 0.0

func body():
	var coat = Color("9b5934")
	var mane = Color("433023")
	lean = 0.055
	seat = Vector3(0,0.65,0.25)
	oval(0,1.31,0.19,0.56,0.48,1.05,coat)
	oval(0,1.47,-0.68,0.38,0.49,0.42,coat)
	rod(Vector3(0,1.38,-0.62),Vector3(0,2.12,-1.03),0.29,coat,0.24)
	oval(0,2.13,-1.26,0.28,0.31,0.46,coat)
	oval(0,1.99,-1.59,0.24,0.19,0.24,coat.lightened(0.18))
	oval(0,2.18,-1.56,0.074,0.21,0.14,Color("eedbc2"))
	oval(0,2.04,-1.57,0.255,0.21,0.055,mane)
	for s in [-1,1]:
		oval(s*0.136,1.99,-1.78,0.043,0.036,0.032,DARK)
		oval(s*0.43,1.43,0.18,0.16,0.26,0.16,Color("694330"))
		box(s*0.51,1.18,0.05,0.19,0.18,0.39,DARK)
		rod(Vector3(s*0.22,2.03,-1.57),Vector3(s*0.25,2.31,-1.14),0.032,mane)
		rod(Vector3(s*0.14,2.32,-1.14),Vector3(s*0.21,2.65,-1.10),0.10,coat,0.035)
		oval(s*0.25,2.18,-1.34,0.035,0.055,0.045,DARK)
		rod(Vector3(s*0.25,1.95,-1.40),Vector3(s*0.39,1.56,0.02),0.025,DARK)
		for z in [-0.66,0.74]:
			var mesh = Geo.new()
			mesh.tube(Vector3(0,-0.33,0),0.14,0.20,0.60,coat,8)
			mesh.tube(Vector3(0,-0.90,0.06),0.09,0.12,0.55,coat,8)
			mesh.box(Vector3(0,-1.14,0.05),Vector3(0.25,0.18,0.29),DARK)
			var leg = mesh.finish(kart.shell)
			leg.position = Vector3(s*0.33,1.24,z)
			legs.append(leg)
	rod(Vector3(0,1.74,0.95),Vector3(0,0.71,1.60),0.16,mane,0.08)
	for i in 6:
		oval(0,1.57+i*0.13,-0.53-i*0.07,0.15,0.25,0.18,mane)
	box(0,1.59,0.28,0.95,0.11,0.94,Color("79332b"))
	box(0,1.68,0.33,0.59,0.12,0.65,DARK)
	hands(0,1.80,-0.08)

func animate(dt,r,_clock):
	phase += dt*minf(16,absf(r.speed)*0.6)
	var stride = minf(absf(r.speed)*0.075,0.72)
	for i in legs.size():
		var beat = phase+PI*(i%2)+0.91*(i/2)
		legs[i].rotation.x = sin(beat)*stride
		legs[i].position.y = 1.24+maxf(0,cos(beat))*stride*0.14
	kart.driver.position.y = seat.y+sin(phase*2)*stride*0.07
