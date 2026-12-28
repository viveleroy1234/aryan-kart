extends "res://vehicle.gd"

const TITLE = "Tiger"
const STATS = Vector4i(4,4,4,2)
const SIZE = Vector2(1.48,3.8)
var legs: Array[Node3D] = []
var phase := 0.0

func body():
	var orange = Color("e97827")
	var light_orange = Color("f48b32")
	var cream = Color("f2dfb6")
	var stripe = Color("241d1c")
	lean = 0.06
	seat = Vector3(0,0.64,0.18)
	# Compact feline torso with a pale underside, powerful shoulders and haunches.
	oval(0,1.27,0.12,0.48,0.43,0.91,orange)
	oval(0,1.06,-0.06,0.37,0.23,0.68,cream)
	oval(0,1.28,-0.56,0.43,0.42,0.42,light_orange)
	oval(0,1.28,0.70,0.42,0.39,0.42,orange)
	# Low, broad head with cheek ruff and a short muzzle.
	rod(Vector3(0,1.45,-0.65),Vector3(0,1.77,-1.03),0.27,orange,0.24)
	oval(0,1.78,-1.10,0.35,0.32,0.43,orange)
	oval(0,1.62,-1.38,0.27,0.19,0.25,cream)
	oval(0,1.69,-1.52,0.13,0.09,0.09,Color("49302c"))
	for s in [-1,1]:
		# Ears, eyes, cheek patches and expressive brow stripes.
		oval(s*0.25,2.01,-1.02,0.115,0.15,0.13,stripe)
		oval(s*0.25,2.02,-1.035,0.065,0.095,0.075,orange)
		oval(s*0.245,1.84,-1.39,0.046,0.055,0.043,Color("d4ad48"))
		oval(s*0.255,1.84,-1.42,0.017,0.038,0.018,DARK)
		oval(s*0.22,1.61,-1.27,0.14,0.13,0.17,cream)
		rod(Vector3(s*0.12,1.96,-1.44),Vector3(s*0.27,1.97,-1.29),0.035,stripe,0.012)
		rod(Vector3(s*0.31,1.71,-1.28),Vector3(s*0.39,1.75,-1.04),0.04,stripe,0.012)
		rod(Vector3(s*0.33,1.59,-1.19),Vector3(s*0.42,1.66,-0.99),0.036,stripe,0.01)
		# Three dark, tapered bands on each visible flank.
		for i in 3:
			var z = -0.35 + i*0.32
			rod(Vector3(s*0.37,1.58,z-0.10),Vector3(s*0.48,1.23,z+0.03),0.052,stripe,0.012)
			rod(Vector3(s*0.46,1.15,z+0.02),Vector3(s*0.36,0.94,z+0.12),0.033,stripe,0.009)
	# Striped tail curls upward behind the seat.
	rod(Vector3(0,1.37,0.89),Vector3(0,1.16,1.27),0.14,orange,0.105)
	rod(Vector3(0,1.16,1.27),Vector3(0,1.31,1.68),0.105,orange,0.045)
	for i in 3:
		var z = 1.04+i*0.17
		rod(Vector3(-0.11,1.32,z),Vector3(0.11,1.32,z+0.015),0.035,stripe,0.028)
	# Four articulated legs. Local feet reach y ~= 0.04 at the rest pose.
	for s in [-1,1]:
		for z in [-0.62,0.69]:
			var mesh = Geo.new()
			mesh.tube(Vector3(0,-0.27,0),0.155,0.20,0.55,orange,8)
			mesh.tube(Vector3(0,-0.75,0.02),0.105,0.15,0.49,orange,8)
			mesh.ball(Vector3(0,-1.09,-0.04),Vector3(0.16,0.13,0.23),orange,8,5)
			# Narrow rings and ankle bars keep the stripe pattern readable in motion.
			for j in 3:
				var yy = -0.43-j*0.19
				mesh.tube(Vector3(0,yy,0),0.158-j*0.012,0.145-j*0.012,0.06,stripe,8)
			for toe in 3:
				mesh.ball(Vector3((toe-1)*0.075,-1.14,-0.19),Vector3(0.045,0.045,0.11),cream,6,4)
			var leg = mesh.finish(kart.shell)
			leg.position = Vector3(s*0.35,1.24,z)
			legs.append(leg)
	box(0,1.60,0.24,0.88,0.11,0.78,Color("733d2c"))
	hands(0,1.72,0.02)

func animate(dt,r,_clock):
	phase += dt*minf(17,absf(r.speed)*0.66)
	var stride = minf(absf(r.speed)*0.078,0.66)
	for i in legs.size():
		var beat = phase+PI*(i%2)+0.68*(i/2)
		legs[i].rotation.x = sin(beat)*stride
		legs[i].position.y = 1.24+maxf(0,cos(beat))*stride*0.16
	kart.driver.position.y = seat.y+sin(phase*2)*stride*0.07
