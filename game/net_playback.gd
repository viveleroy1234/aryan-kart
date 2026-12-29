extends RefCounted

# Time is measured in host physics ticks, not packet numbers. The offset
# includes the unknown difference between the clients' starting clocks.
const HISTORY = 24
const WINDOW = 90
const MAX_COAST = 9.0
const MAX_DELAY = 6.0
var samples = []
var offsets = []
var playhead := -1.0
var delay := 0.0
var coasting := false
var ahead_ticks := 0
var offset_target := 0.0
var previous = []
var resyncs := 0

func push(sample):
	samples.append(sample)
	if samples.size()>HISTORY:
		samples.pop_front()

func sample_pose(r,pose):
	return {"p":pose,"speed":r.speed,"steer":r.steer,"slide":r.slide,
		"height":r.height,"angle":r.air.visual_angle,"vertical":r.air.vertical_velocity,
		"spin":r.spin,"air":r.air.airborne,"reset":r.was_reset}

func advance(tick):
	# Observe the age of the newest usable frame on *every* step, including
	# missing packets. A percentile covers real gaps without letting a single
	# stall permanently increase latency. Fast attack, slow release.
	var newest = samples.back().tick
	offsets.append(tick-newest)
	if offsets.size()>WINDOW:
		offsets.pop_front()
	if offsets.size()<12 or tick%6==0:
		var sorted = offsets.duplicate()
		sorted.sort()
		var base = sorted[0]
		var budget = clampf(sorted[floori((sorted.size()-1)*0.93)]-base,0,MAX_DELAY)
		delay = move_toward(delay,budget,1.0 if budget>delay else 0.25)
		offset_target = base+delay
	var target = tick-offset_target
	if playhead<0 or absf(target-playhead)>HISTORY:
		playhead = minf(target,newest)
		resyncs += 1
	else:
		var error = target-(playhead+1.0)
		playhead += 1.0+clampf(error*0.095,-0.10,0.10)
	# Always keep two real points for the outgoing velocity. Never project
	# indefinitely across a dropout or run an imaginary lap during a stall.
	playhead = minf(playhead,newest+MAX_COAST)
	while samples.size()>2 and samples[1].tick<=playhead:
		samples.pop_front()
	var a = samples.front()
	var b = samples[mini(1,samples.size()-1)]
	var span = maxi(1,b.tick-a.tick)
	var alpha = clampf((playhead-a.tick)/span,0,1)
	var ahead = maxf(0,playhead-b.tick)
	coasting = ahead>0.01
	if coasting:
		ahead_ticks += 1
	return [a,b,alpha,ahead]

func present(race,pair,dt,locals := 1):
	var a = pair[0]
	var b = pair[1]
	var t = pair[2]
	var ahead = pair[3]
	for i in range(locals,race.count):
		var r = race.racers[i]
		var start = a.poses[i]
		var end = b.poses[i]
		var pose: Vector3 = start.p.lerp(end.p,t)
		var teleported = end.reset or absf(end.p.x-start.p.x)>32.0 or absf(end.p.y-start.p.y)>6.0
		if teleported:
			pose = end.p if t>=1 else start.p
		elif ahead>0:
			var scale_s = race.track.beach.advance_scale(end.p.x,end.p.y) if race.track.get("beach") else 1.0
			pose.x += end.speed*cos(end.p.z)*ahead*dt*scale_s
			var rate = (end.p.y-start.p.y)/maxi(1,b.tick-a.tick)
			pose.y += clampf(rate,-0.55,0.55)*minf(ahead,3.0)
		# Carry only the visual residual after extrapolation, never feed it
		# back into the authoritative snapshots or local input simulation.
		while previous.size()<=i:
			previous.append(null)
		var old = previous[i]
		var residual = Vector3.ZERO
		if old!=null and not teleported and race.clock>=0:
			if old.ahead and b.tick!=old.tick:
				residual = old.drawn+old.velocity-pose
			else:
				residual = old.residual*exp(-dt*17)
			if residual.length_squared()>64:
				residual = Vector3.ZERO
		pose += residual
		pose.y = clampf(pose.y,-r.boundary(race.track,pose.x,-1),r.boundary(race.track,pose.x,1))
		var velocity = pose-old.drawn if old!=null else Vector3.ZERO
		previous[i] = {"tick":b.tick,"ahead":ahead>0.01,"drawn":pose,"velocity":velocity,"residual":residual}
		r.distance = pose.x
		r.x = pose.y
		r.angle = pose.z
		r.steer = lerpf(start.steer,end.steer,t)
		r.slide = end.slide if t>=0.5 else start.slide
		r.height = lerpf(start.height,end.height,t)
		r.spin = lerpf(start.spin,end.spin,t) if absf(start.spin-end.spin)<0.4 else end.spin
		r.air.vertical_velocity = lerpf(start.vertical,end.vertical,t)
		r.air.airborne = end.air if t>=0.5 else start.air
		r.air.trick_angle = lerp_angle(start.angle,end.angle,t)
		r.air.tricked = not is_zero_approx(r.air.trick_angle)
		r.model.transform = race.track.pose(r.distance,r.x)
