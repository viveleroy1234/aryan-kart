extends RefCounted

# Air state stays separate from Racer so the race can advance it in a fixed,
# deterministic place and replicate it as one LAN float.
const PACK_SCALE := 8388608.0 # 2^23
const HEIGHT_MAX := 5.0
const VELOCITY_MAX := 16.0

var airborne := false
var vertical_velocity := 0.0
var tricked := false
var trick_angle := 0.0
var ramp_lock := -1

var visual_angle: float:
	get:
		return trick_angle if airborne and tricked else 0.0

func reset(racer = null) -> void:
	airborne = false
	vertical_velocity = 0.0
	tricked = false
	trick_angle = 0.0
	ramp_lock = -1
	if racer != null:
		racer.height = 0.0

func launch(racer, impulse := 5.7) -> void:
	if airborne:
		return
	airborne = true
	vertical_velocity = impulse
	tricked = false
	trick_angle = 0.0
	racer.height = maxf(racer.height,0.001)

func step(racer, dt: float, track, pressed: bool) -> void:
	if racer.spin>0:
		tricked = false
		pressed = false
	if dt <= 0.0:
		return
	if ramp_lock >= 0 and ramp_lock < track.ramps.size():
		if absf(track.gap(racer.distance, track.ramps[ramp_lock].x)) > 12.0:
			ramp_lock = -1
	var just_launched := false
	if not airborne:
		racer.height = 0.0
		for ramp in track.ramps:
			var d = track.gap(racer.distance,ramp.x)
			if d>=-5.5 and d<=0 and absf(racer.x-ramp.y)<=2.8:
				racer.height = (1.0+d/5.5)*0.48
		if pressed and racer.speed > 12.0 and racer.spin <= 0.0:
			launch(racer, 5.6 + minf(racer.speed, 40.0) * 0.025)
			just_launched = true
		else:
			for i in track.ramps.size():
				var ramp: Vector2 = track.ramps[i]
				if i != ramp_lock and absf(track.gap(racer.distance, ramp.x)) <= maxf(0.65, racer.speed * dt) and absf(racer.x-ramp.y) <= 2.8 and racer.speed > 10.0:
					ramp_lock = i
					racer.height = 0.48
					launch(racer, 6.4 + minf(racer.speed, 40.0) * 0.035)
					just_launched = true
					break
	if airborne:
		if pressed and not just_launched and not tricked and vertical_velocity>0:
			tricked = true
		# A compact ballistic arc; only landing pays the reward.
		var remaining := (vertical_velocity + sqrt(vertical_velocity*vertical_velocity + 34.0*maxf(0.0, racer.height))) / 17.0
		if tricked and remaining > 0.0:
			trick_angle = minf(TAU, trick_angle + (TAU-trick_angle) * dt / remaining)
		vertical_velocity -= 17.0 * dt
		racer.height += vertical_velocity * dt
		if racer.height <= 0.0 and vertical_velocity < 0.0:
			racer.height = 0.0
			airborne = false
			vertical_velocity = 0.0
			if tricked:
				racer.gain_vril(35.0)
			tricked = false
			trick_angle = 0.0

# Pack to a normalized 23-bit integer float (the mantissa can represent each
# value exactly). Bits: airborne, drift-held, tricked, height(8), velocity(7),
# trick angle(5). Returns the replicated drift-held state from decode().
func encode(racer, was_drift: bool) -> float:
	var bits := int(airborne)
	bits = (bits << 1) | int(was_drift)
	bits = (bits << 1) | int(tricked)
	var h := clampi(roundi(racer.height / HEIGHT_MAX * 255.0), 0, 255)
	var v := clampi(roundi((clampf(vertical_velocity, -VELOCITY_MAX, VELOCITY_MAX) + VELOCITY_MAX) / (VELOCITY_MAX * 2.0) * 127.0), 0, 127)
	var a := clampi(roundi(clampf(trick_angle, 0.0, TAU) / TAU * 31.0), 0, 31)
	bits = (bits << 8) | h
	bits = (bits << 7) | v
	bits = (bits << 5) | a
	return float(bits) / PACK_SCALE

func decode(racer, packed: float) -> bool:
	var bits := clampi(roundi(clampf(packed, 0.0, 1.0) * PACK_SCALE), 0, 8388607)
	var a := bits & 31
	bits >>= 5
	var v := bits & 127
	bits >>= 7
	var h := bits & 255
	bits >>= 8
	tricked = bool(bits & 1)
	bits >>= 1
	var was_drift := bool(bits & 1)
	bits >>= 1
	airborne = bool(bits & 1)
	racer.height = float(h) / 255.0 * HEIGHT_MAX
	vertical_velocity = float(v) / 127.0 * (VELOCITY_MAX * 2.0) - VELOCITY_MAX
	trick_angle = float(a) / 31.0 * TAU
	ramp_lock = -1
	if not airborne:
		vertical_velocity = 0.0
	return was_drift
