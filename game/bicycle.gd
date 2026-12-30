extends "res://vehicle.gd"

const TITLE = "Bicycle"
const STATS = Vector4i(3,5,5,1)
const SIZE = Vector2(1.05,3.04)
const LEATHER = Color("974e2b")
const CRANK = Vector3(0,0.42,-0.17)
var pedals = []
var phase = 0.0

func body():
	lean = 0.24
	seat = Vector3(0,0.43,0.22)
	var frame = paint.darkened(0.28)
	var post = Vector3(0,0.94,0.22)
	var stem = Vector3(0,1.08,-0.68)
	var neck = Vector3(0,0.85,-0.76)
	rod(post,CRANK,0.049,frame)
	rod(post,stem,0.041,frame)
	rod(neck,CRANK,0.05,frame)
	rod(neck,stem,0.065,frame)
	rod(post,post+Vector3.UP*0.12,0.04,STEEL)
	oval(0,1.02,0.24,0.22,0.072,0.27,LEATHER)
	rod(stem,Vector3(0,1.24,-0.66),0.041,STEEL)
	g.tube(Vector3(0,1.115,-0.84),0.102,0.124,0.2,GOLD,10,PIPE)
	g.tube(Vector3(0,1.115,-0.952),0.096,0.096,0.04,CREAM,10,PIPE)
	for s in [-1,1]:
		var hub = Vector3(s*0.085,0.5,1)
		rod(hub,CRANK,0.027,frame)
		rod(hub,post,0.029,frame)
		rod(Vector3(s*0.08,0.5,-1),neck,0.033,STEEL)
		var bar = Vector3(s*0.44,1.27,-0.6)
		rod(Vector3(0,1.24,-0.66),bar,0.03,STEEL)
		rod(bar,bar+Vector3.BACK*0.22,0.047,LEATHER)
		rod(hub,Vector3(s*0.135,1.11,1.29),0.018,STEEL)
		rod(Vector3(s*0.135,1.11,1.29),Vector3(s*0.135,1.11,0.64),0.019,STEEL)
		road_wheel(s)
	for i in 5:
		box(0,1.11,0.67+0.15*i,0.29,0.022,0.034,STEEL)
	box(0,1.077,1.32,0.15,0.087,0.05,RED)
	g.tube(CRANK,0.161,0.161,0.1,STEEL,14,AXLE)
	for s in [-1,1]:
		rod(CRANK+Vector3(0.11,0.144*s,0),Vector3(0.11,0.5+s*0.07,1),0.015,DARK)
	g.finish(kart.shell)
	for s in [-1,1]:
		box(0,0,0,0.23,0.055,0.15,DARK)
		oval(0,0.107,-0.048,0.122,0.101,0.19,LEATHER)
		var foot = g.finish(kart.shell)
		rod(Vector3.ZERO,Vector3.UP,0.029,STEEL)
		var arm = g.finish(kart.shell)
		rod(Vector3.ZERO,Vector3.UP,0.113,DARK)
		var thigh = g.finish(kart.shell)
		rod(Vector3.ZERO,Vector3.UP,0.088,RUBBER)
		pedals.append([foot,arm,thigh,g.finish(kart.shell)])
	pedal()

func road_wheel(side):
	var mesh = Geo.new()
	for i in 24:
		var rot = Basis(Vector3.RIGHT,TAU*i/24)
		mesh.box(rot.y*0.459,Vector3(0.094,0.082,0.127),RUBBER,rot)
		mesh.box(rot.y*0.417,Vector3(0.064,0.032,0.118),CREAM,rot)
		if i%2==0:
			mesh.box(rot.y*0.206,Vector3(0.014,0.412,0.014),STEEL,rot)
	mesh.tube(Vector3.ZERO,0.071,0.071,0.2,STEEL,10,AXLE)
	var node = mesh.finish(kart.shell)
	node.position = Vector3(0,0.5,side)
	kart.wheels.append(node)
	for i in range(-4,5):
		var rot = Basis(Vector3.RIGHT,TAU*i/24)
		g.box(node.position+rot.y*0.543,Vector3(0.13,0.025,0.15),paint,rot)

func link(node,a,b):
	node.transform = Transform3D(Basis(Vector3.RIGHT,atan2(b.z-a.z,b.y-a.y))*Basis.from_scale(Vector3(1,a.distance_to(b),1)),a)

func pedal():
	for i in 2:
		var s = 2*i-1
		var pivot = CRANK+Vector3.RIGHT*s*0.234
		var foot = pivot+Vector3(0,s*cos(phase),-s*sin(phase))*0.175
		var hip = Vector3(pivot.x,1.075,0.22)
		var ankle = foot+Vector3.UP*0.135
		var knee = hip.lerp(ankle,0.5)+Vector3.RIGHT.cross(ankle-hip).normalized()*sqrt(maxf(0,0.47*0.47-hip.distance_squared_to(ankle)*0.25))
		var parts = pedals[i]
		parts[0].position = foot
		link(parts[1],pivot,foot)
		link(parts[2],hip,knee)
		link(parts[3],knee,ankle)

func animate(dt,r,_clock):
	phase += dt*clampf(r.speed*0.28,-6,12)
	pedal()
