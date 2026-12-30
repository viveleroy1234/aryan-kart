extends RefCounted

const RAIL_LIMIT = 9.42
const Vehicles = preload("res://vehicles.gd")
var dimensions = Vehicles.dimensions(1)
var top_speed := 1.0
var acceleration := 1.0
var handling := 1.0
var mass := 1.0
var rail := RAIL_LIMIT
var touching_rail := false
var model
var slot: int
var human: bool
var distance: float
var x: float
var speed := 0.0
var angle := 0.0
var steer := 0.0
var slide := 0.0
var charge := 0.0
var was_jump := false
var inward := false
const TIERS = [0.46,1.10,1.82]
const BURSTS = [0.0,0.74,1.32,1.90]

func drift_tier():
	return int(charge>=TIERS[0])+int(charge>=TIERS[1])+int(charge>=TIERS[2])

func drift_color():
	return [Color.WHITE,Color("25caff"),Color("ff8624"),Color("ec54ff")][drift_tier()]

func cancel_slide():
	slide = 0
	charge = 0

var vril := 0.0
const RAGE_DURATION = 1.35
var rage_time := 0.0

func gain_vril(amount: float):
	if super_boost>0:
		return
	vril = minf(100,vril+amount)
	if vril>=100:
		vril = 0
		rage_time = RAGE_DURATION
		super_boost = 4.0
		turbo(4.0,"VRIL BOOST")
var height := 0.0
var air = preload("res://air.gd").new()
var jump_pressed := false
# Preserve the existing one-float slot for LAN snapshots and replay.
var hop: float:
	get:
		return air.encode(self,was_jump)
	set(value):
		was_jump = air.decode(self,value)
var push := 0.0
var boost := 0.0
var glow_time := 0.0
var super_boost := 0.0
var incoming := false
var guard := 0.0
var spin := 0.0
var immune := 0.0
var bump := 0.0
var draft := 0.0
var item := ""
var item_delay := 0.0
var reveal := 0.0
var swap_epoch := 0
var last_pad := -1
var place := 0
var finished := -1.0
var lap := 1
var lap_start := 0.0
var best_lap := INF
var message := ""
var message_time := 0.0
var rear := false
var was_fire := false
var was_reset := false
var throttle_at := -5.0
var bot_lane := 0.0
var bot_skill := 1.0
var flash := 0.0

func _init(index: int,local: bool,kart):
	slot = index
	human = local
	model = kart
	if kart:
		inward = Vehicles.inward(kart.vehicle_id)
		var stats = Vehicles.stats(kart.vehicle_id)
		dimensions = Vehicles.dimensions(kart.vehicle_id)
		top_speed += (stats.x-3)*0.035
		acceleration += (stats.y-3)*0.125
		handling += (stats.z-3)*0.075
		mass += (stats.w-3)*0.18
		rail = 10.56-dimensions.x*0.5
	grid(index)

func grid(index: int):
	distance = -6.8-5.8*(index/2)-0.58*(index%2)
	x = -2.35 if index%2 == 0 else 2.35
	place = index+1
	bot_lane = x

func notice(msg: String,seconds := 1.1):
	message = msg
	message_time = seconds

func hit(direction: float) -> bool:
	if guard > 0 or immune > 0 or finished >= 0:
		return false
	spin = 0.85
	immune = 2.4
	speed *= 0.33
	push = direction*4/mass
	boost = 0
	glow_time = 0
	super_boost = 0
	# Spin temporarily blocks charging without spending the held drift.
	notice("SPIN OUT!")
	return true

func turbo(time: float,source: String):
	boost = maxf(time,boost)
	if source in ["MONSTER","CHOCOLATE","VRIL BOOST"]:
		glow_time = maxf(glow_time,time)
	notice(source,0.82)

# Ease the displayed heading parallel to the rail before contact. Keep
# the actual approach speed and let the driver steer away immediately.
func visual_angle() -> float:
	if angle*x>0:
		return angle*smoothstep(0.0,1.6,rail-absf(x))
	return angle

func boundary(track,s,side):
	return rail+track.beach.width(s,side) if track.get("beach") else rail

# Take up the first part of the steering rack immediately, then build to
# full lock. A reversal must never spend a tick yawing in the old direction.
# Use the same state on the host and when replaying unacknowledged inputs.
func steer_toward(target: float,dt: float) -> void:
	if steer*target<=0:
		steer = target*0.22
	var rate := 22.0 if absf(target)<absf(steer) else 12.5
	steer = move_toward(steer,target,dt*rate*handling)

func drive(dt: float,cmd: Dictionary,track,assist: bool,limit: float):
	limit *= top_speed
	steer_toward(cmd.steer,dt)
	rear = cmd.look
	if cmd.reset and not was_reset:
		air.reset(self)
		x = 0
		angle = 0
		push = 0
		speed = 0
		charge = 0
		slide = 0
		boost = 0
		glow_time = 0
		super_boost = 0
		notice("RECOVERED")
	was_reset = cmd.reset
	var jump = cmd.get("jump",false)
	jump_pressed = jump and not was_jump and not cmd.reset
	was_jump = jump
	var can_slide = speed>12 and spin<=0 and not touching_rail and cmd.brake<0.7
	if slide==0 and cmd.drift and not air.airborne and can_slide and absf(cmd.steer)>0.29:
		slide = signf(cmd.steer)
		if not jump_pressed:
			air.launch(self,3.2)
	if slide!=0:
		if not cmd.drift:
			var tier = drift_tier()
			if tier>0:
				turbo(BURSTS[tier],"DRIFT BOOST")
			cancel_slide()
		elif can_slide:
			charge = minf(TIERS[2],charge+dt*(0.75+0.25*steer*slide))
	var max_speed = limit + (3.4 if draft > 0.35 else 0.0)
	if boost > 0:
		speed = move_toward(speed,limit*(1.68 if super_boost>0 else 1.41),dt*38)
	elif cmd.brake > 0.05:
		speed = move_toward(speed,-10.0,dt*cmd.brake*(34 if speed>0 else 12))
	elif cmd.gas > 0.04 and spin <= 0:
		speed = move_toward(speed,max_speed*cmd.gas,dt*acceleration*(28-11*clampf(speed/limit,0,1)))
	else:
		speed = move_toward(speed,0,dt*11.5)
	# Extra low-speed lock for hairpins, gentler corrections under turbo.
	var turn = steer*lerpf(1.94,1.58,smoothstep(12.0,44.0,absf(speed)))
	if slide != 0:
		# A committed slide always arcs into the locked direction.
		var input = clampf(steer*slide,-1,1)
		turn = slide*lerpf(0.24,2.12,(input+1.0)*0.5)
		if inward:
			turn *= 1.18
		else:
			turn *= lerpf(0.77,1.0,smoothstep(0.0,0.31,charge))
	turn *= handling*(0.70 if air.airborne and slide==0 else 1.0)
	if speed < 0:
		turn = -turn
	var scale_s = track.beach.advance_scale(distance,x) if track.get("beach") else 1.0
	if assist:
		var curvature = track.bend(distance+speed*0.15,10.0)
		var extra = boundary(track,distance,signf(x))-rail
		if absf(x)>5.1+extra and x*steer>=-0.01:
			turn -= signf(x)*(absf(x)-5.1-extra)*0.054
		angle = clampf(angle+(turn-curvature*speed*0.84-angle*3.1)*dt*1.35,-0.69,0.69)
		if spin>0:
			angle = 0
		x += absf(speed)*sin(angle)*dt
		distance += speed*cos(angle)*dt*scale_s
		return

	# Manual heading is relative to the moving road frame. Subtract the
	# rotation traversed this tick, without pulling the nose toward the lane.
	var yaw = turn*dt*minf(1.0,absf(speed)/9.0)
	var travel = speed*dt
	if spin>0:
		angle = 0
		distance += travel*scale_s
		return
	var along = travel*cos(angle+yaw*0.5)*scale_s
	var road_yaw = 0.0
	if absf(along)>0.0001:
		var curvature = track.bend(distance+along*0.5,absf(along))
		road_yaw = asin(clampf(curvature*along,-1,1))
	var next = clampf(angle+yaw-road_yaw,-0.69,0.69)
	var mid = (angle+next)*0.5
	x += travel*sin(mid)
	distance += along
	angle = next

func autopilot(dt: float,track,limit: float,catchup: float,clock: float):
	limit *= top_speed
	var curve = track.bend(distance+18,20)
	var goal = clampf(curve*77+sin(0.73*clock+slot*3.3)*2.9,-5.7,5.7)
	for pad in track.pads:
		var ahead = track.gap(pad.x,distance)
		if ahead > -4 and ahead < 42 and slot%3 != 0:
			goal = pad.y
	if item == "":
		for j in range(0,track.boxes.size(),4):
			var ahead = track.gap(track.boxes[j].x,distance)
			if ahead > 0 and ahead < 29:
				goal = track.boxes[j+slot%4].y
	bot_lane = move_toward(bot_lane,goal,dt*6.8)
	var pace = 1.0-clampf(absf(curve)*3.9,0,0.23)
	var target = limit*bot_skill*pace+catchup
	if boost > 0:
		target = limit*(1.63 if super_boost>0 else 1.36)
	if spin > 0:
		target = 5
	speed = move_toward(speed,target,dt*(31 if boost>0 else 14*acceleration))
	angle = clampf((bot_lane-x)*0.096,-0.32,0.32)
	steer = clampf(angle*3.3+curve*10,-1,1)
	x += sin(angle)*speed*dt
	distance += cos(angle)*speed*dt

func update(dt: float,track,place_model := true):
	for key in ["boost","rage_time","glow_time","super_boost","guard","spin","immune","bump","message_time","item_delay","flash"]:
		set(key,maxf(0,get(key)-dt))
	air.step(self,dt,track,jump_pressed)
	jump_pressed = false
	x += push*dt
	push = move_toward(push,0,dt*19)
	var wall = boundary(track,distance,signf(x))
	if absf(x)>7.95+wall-rail and boost<=0 and not air.airborne:
		speed = move_toward(speed,clampf(speed,-8,20),dt*39)
	if absf(x)>=wall:
		var side = signf(x)
		x = side*wall
		# Cancel only motion into the rail. Reversing it every tick causes
		# repeated impacts while the driver holds the same steering input.
		if angle*side>0:
			angle = 0
		if push*side>0:
			push = 0
		if not touching_rail and bump<=0 and wall<=rail:
			speed *= 0.72
			bump = 0.55
			flash = 0.17
		touching_rail = true
	elif absf(x)<wall-0.25:
		touching_rail = false
	for j in track.pads.size():
		var p = track.pads[j]
		if absf(track.gap(distance,p.x)) < 4.1 and absf(x-p.y) < 2.7:
			if j != last_pad and speed > 0 and not air.airborne:
				last_pad = j
				turbo(1.16,"TURBO STRIP")
		elif j == last_pad:
			last_pad = -1
	if place_model:
		model.transform = track.pose(distance,x)
