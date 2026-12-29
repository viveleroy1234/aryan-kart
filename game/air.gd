extends RefCounted

# Air state stays separate from Racer so the race can advance it in a fixed,
# deterministic place and replicate it as one LAN float.
const PACK_SCALE := 8388608.0 # 2^23
const HEIGHT_MAX := 5.0
const VELOCITY_MAX := 16.0

var airborne := false
var vertical_velocity := 0.0
var tricked := false
var can_trick := false
var trick_angle := 0.0
const GRAVITY := 27.0
const MIN_TRICK_IMPULSE := 8.0

var visual_angle: float:
	get:
		return trick_angle if airborne and tricked else 0.0

func reset(racer = null) -> void:
	airborne = false
	can_trick = false
	vertical_velocity = 0.0
	tricked = false
	trick_angle = 0.0
	if racer != null:
		racer.height = 0.0

func launch(racer, impulse := 5.7) -> void:
	if airborne:
		return
	airborne = true
	vertical_velocity = impulse
	can_trick = impulse >= MIN_TRICK_IMPULSE
	tricked = false
	trick_angle = 0.0
	racer.height = maxf(racer.height,0.001)

func step(racer, dt: float, track, pressed: bool) -> void:
	if racer.spin>0:
		tricked = false
		pressed = false
	if dt <= 0.0:
		return
	if not airborne:
		racer.height = 0.0
	if track.get("beach"):
		track.beach.crest(racer,dt,pressed)
	elif not airborne and track.get("mall"):
		track.mall.ride(racer,dt,pressed)
	if pressed and not airborne and racer.speed > 12.0:
		launch(racer, 6.4)
	if airborne:
		var remaining := (vertical_velocity + sqrt(vertical_velocity*vertical_velocity + 2.0*GRAVITY*maxf(0.0, racer.height))) / GRAVITY
		# Allow the lip and both halves of a big arc, but leave time to rotate.
		if pressed and can_trick and not tricked and remaining>=0.2:
			tricked = true
		if tricked and remaining > 0.0:
			trick_angle = minf(TAU, trick_angle + (TAU-trick_angle) * dt / remaining)
		vertical_velocity -= GRAVITY * dt
		racer.height += vertical_velocity * dt
		if racer.height <= 0.0 and vertical_velocity < 0.0:
			racer.height = 0.0
			airborne = false
			can_trick = false
			vertical_velocity = 0.0
			if tricked:
				racer.gain_vril(35.0)
			tricked = false
			trick_angle = 0.0

# Pack to a normalized 23-bit integer float (the mantissa can represent each
# value exactly). Bits: airborne, jump-held, tricked, height(8), velocity(7),
# trick angle(5). Returns the replicated jump-held state from decode().
func encode(racer, was_jump: bool) -> float:
	var bits := int(airborne)
	bits = (bits << 1) | int(was_jump)
	bits = (bits << 1) | int(tricked)
	var h := clampi(roundi(racer.height / HEIGHT_MAX * 255.0), 0, 255)
	var v := clampi(roundi((clampf(vertical_velocity, -VELOCITY_MAX, VELOCITY_MAX) + VELOCITY_MAX) / (VELOCITY_MAX * 2.0) * 127.0), 0, 127)
	var a := clampi(roundi(clampf(trick_angle, 0.0, TAU) / TAU * 31.0), 0, 31)
	# Before a trick the angle is unused. Carry eligibility through LAN replay.
	if not tricked:
		a = int(can_trick)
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
	var was_jump := bool(bits & 1)
	bits >>= 1
	airborne = bool(bits & 1)
	racer.height = float(h) / 255.0 * HEIGHT_MAX
	vertical_velocity = float(v) / 127.0 * (VELOCITY_MAX * 2.0) - VELOCITY_MAX
	can_trick = airborne and (tricked or a==1)
	trick_angle = float(a) / 31.0 * TAU if tricked else 0.0
	if not airborne:
		vertical_velocity = 0.0
	return was_jump
