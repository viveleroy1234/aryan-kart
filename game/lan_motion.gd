extends RefCounted

# Per-race transport. All packets start with kind, round and sequence.
const DRIVE = 1
const FRAME = 2
const FINISH = 3
const INPUT_BYTES = 14
const SAMPLE_BYTES = 5
const WINDOW = 5
# A few samples behind the newest command absorb bursts. Never run more
# than one driver step per host tick or let an old queue grow without bound.
const BACKLOG = 4
var recent = PackedByteArray()
var inbox = {}
var last_gap = {}
var received = {}
var recovered_inputs = 0
var skipped_inputs = 0
const HEADER = 26
const WEAPON_BYTES = 9
# Include the hidden integrator state needed to replay steering, drift and rail hits.
const FIELDS = [&"distance",&"x",&"angle",&"speed",&"steer",&"slide",&"charge",
	&"boost",&"draft",&"push",&"bump",&"hop",&"flash",&"finished",
	&"super_boost",&"guard",&"spin",&"immune",&"vril"]
# Peer ID, last consumed input, floats, item, then lap/place/pad/flags.
var stride = 13+4*FIELDS.size()
const HISTORY = 12
const INTERVAL = 2
const Racer = preload("res://racer.gd")
var tick := 0
var newest := -1
var ticks_without_frame := 0
var pending = []
var predicted
var correction := Vector2.ZERO
var heading_error := 0.0
var last_host_clock := 0.0
var samples = []
var playhead := -1.0
var jitter := 0.0
var last_arrival := 0
const REPLAY_LIMIT = 48
var fire_count := 0
var held := false
var fired = {}
var projectiles = {}

func packet(kind: int,round_id: int,size: int) -> PackedByteArray:
	var data = PackedByteArray()
	data.resize(size)
	data[0] = kind
	data.encode_u32(1,round_id)
	data.encode_u32(5,tick)
	return data

func publish(lan):
	tick += 1
	var race = lan.game.race
	if tick%INTERVAL and not race.ended:
		return
	var count = mini(48,race.weapons.size())
	var weapon_start = HEADER+stride*race.count
	var data = packet(FINISH if race.ended else FRAME,lan.round_id,weapon_start+count*WEAPON_BYTES)
	data.encode_float(9,race.clock)
	data.encode_float(13,race.first_finish)
	var hidden = 0
	for i in race.pickups.size():
		if race.pickups[i].cooldown>0:
			hidden |= 1<<i
	data.encode_s64(17,hidden)
	data[25] = count
	for i in count:
		var w = race.weapons[race.weapons.size()-1-i]
		var pos = weapon_start+i*WEAPON_BYTES
		data.encode_u16(pos,w.uid)
		data.encode_float(pos+2,w.s)
		data.encode_s16(pos+6,roundi(w.x*100))
		data[pos+8] = int(w.rocket) | (int(w.homing)<<1) | (int(w.direction<0)<<2)
		# Area effects reuse the orientation bit and four scale bits.
		if w.has("area"):
			data[pos+8] = 8 | ((w.area-1)<<2) | (clampi(roundi(w.size*15),1,15)<<4)
	for r in race.racers:
		var id = lan.grid[r.slot]
		var offset = HEADER+r.slot*stride
		data.encode_u32(offset,id)
		data.encode_u32(offset+4,lan.inputs.get(id,{}).get("seq",0))
		for j in FIELDS.size():
			data.encode_float(offset+8+4*j,r.get(FIELDS[j]))
		data[offset+stride-5] = race.ITEMS.find(r.item)+1
		data[offset+stride-4] = r.lap
		data[offset+stride-3] = r.place
		data[offset+stride-2] = r.last_pad+1
		data[offset+stride-1] = int(r.touching_rail) | (int(r.was_reset)<<1) | (int(r.incoming)<<2) | (int(r.glow_time>0)<<3)
		# Pack the Vril popup's remaining time into the unused upper nibble.
		data[offset+stride-1] |= roundi(15*r.rage_time/Racer.RAGE_DURATION)<<4
	# Encode once, including for eight-player rooms. Only the result needs retries.
	var old_frame = PackedByteArray()
	for id in lan.grid:
		if id!=1:
			var legacy = lan.members[id].get("legacy",false)
			if legacy and old_frame.is_empty():
				old_frame = convert_frame(data,race.count,true)
			lan.send_bytes(id,old_frame if legacy else data,not race.ended)

# Protocols 5 and 6 lack the final float (Vril) before each kart's flags.
func convert_frame(data: PackedByteArray,count: int,to_old: bool):
	var result = data.slice(0,HEADER)
	var offset = HEADER
	var source_size = stride if to_old else stride-4
	for i in count:
		result.append_array(data.slice(offset,offset+stride-9))
		if not to_old:
			result.append_array(PackedByteArray([0,0,0,0]))
		offset += source_size
		result.append_array(data.slice(offset-5,offset))
	result.append_array(data.slice(offset))
	return result

func read_command(data: PackedByteArray,offset:int):
	return {"gas":data[offset]/255.0,"brake":data[offset+1]/255.0,
		"steer":clampf(data.decode_s8(offset+2)/127.0,-1,1),"drift":bool(data[offset+3]&1),
		"reset":bool(data[offset+3]&2),"look":bool(data[offset+3]&4),"fire":false,
		"press":data[offset+4]}

func buffer_inputs(lan,id,seq,data):
	if not lan.loaded.has(id) or seq<=received.get(id,0):
		return
	var slots = 1
	if data.size()!=INPUT_BYTES:
		if data.size()!=9+WINDOW*SAMPLE_BYTES or lan.members[id].get("drive_window",0)!=1:
			return
		slots = WINDOW
	var last = received.get(id,0)
	if seq-last>1:
		last_gap[id] = tick
	received[id] = seq
	if not inbox.has(id):
		inbox[id] = []
	var queue = inbox[id]
	# Samples on the wire are newest first. Sequence zero is startup padding.
	for age in range(mini(seq-last,slots)-1,-1,-1):
		var cmd = read_command(data,9+age*SAMPLE_BYTES)
		cmd.seq = seq-age
		cmd.time = lan.game.t
		if age>0:
			recovered_inputs += 1
		queue.append(cmd)
	while queue.size()>BACKLOG:
		# Collapse continuous steering before dropping a button transition.
		var drop = 0
		var prev = lan.inputs.get(id,queue[0])
		for j in queue.size()-1:
			var sample = queue[j]
			if sample.drift==prev.drift and sample.reset==prev.reset and sample.press==prev.press:
				drop = j
				break
			prev = sample
		queue.remove_at(drop)
		skipped_inputs += 1

func consume_inputs(lan):
	for id in inbox:
		var queue = inbox[id]
		if queue.is_empty():
			last_gap[id] = tick
			continue
		# Shed one redundant tick after a quiet second, without eating an edge.
		if queue.size()>1 and tick-last_gap.get(id,0)>=60:
			var a = queue[0]
			var b = queue[1]
			if a.drift==b.drift and a.press==b.press and a.reset==b.reset and a.look==b.look:
				queue.pop_front()
				last_gap[id] = tick
		if not queue.is_empty():
			# publish() acknowledges this exact sample, never the latest arrival.
			lan.inputs[id] = queue.pop_front()

func receive(lan,id,data: PackedByteArray):
	if data.size()<9 or data.decode_u32(1)!=lan.round_id:
		return
	var seq = data.decode_u32(5)
	if lan.host:
		if data[0]==DRIVE:
			buffer_inputs(lan,id,seq,data)
		return
	if id!=1 or seq<=newest or data[0] not in [FRAME,FINISH] or data.size()<HEADER:
		return
	var weapon_start = HEADER+stride*lan.grid.size()
	var legacy = data.size()==weapon_start-4*lan.grid.size()+WEAPON_BYTES*data[25]
	if legacy:
		data = convert_frame(data,lan.grid.size(),false)
	if data[25]>48 or data.size()!=weapon_start+WEAPON_BYTES*data[25]:
		return
	var clock = data.decode_float(9)
	var first = data.decode_float(13)
	if not is_finite(clock) or not is_finite(first):
		return
	var offsets = []
	offsets.resize(lan.grid.size())
	for j in offsets.size():
		var offset = HEADER+j*stride
		var slot = lan.grid.find(data.decode_u32(offset))
		if slot<0 or offsets[slot]!=null:
			return
		for k in FIELDS.size():
			if not is_finite(data.decode_float(offset+8+4*k)):
				return
		offsets[slot] = offset
	var race = lan.game.race
	last_host_clock = clock
	if newest<0 or data[0]==FINISH:
		race.clock = clock
	race.first_finish = first
	var done = data[0]==FINISH
	var poses = []
	for i in offsets.size():
		var offset = offsets[i]
		var r = race.racers[i]
		var pose = Vector3(data.decode_float(offset+8),data.decode_float(offset+12),data.decode_float(offset+16))
		poses.append(pose)
		var local = i==0 and not done
		if local and predicted==null:
			predicted = Racer.new(0,true,r.model)
		var dest = predicted if local else r
		for j in FIELDS.size():
			if not local and j<3 and newest>=0 and not done:
				continue
			dest.set(FIELDS[j],data.decode_float(offset+8+j*4))
		dest.touching_rail = bool(data[offset+stride-1]&1)
		dest.was_reset = bool(data[offset+stride-1]&2)
		r.incoming = bool(data[offset+stride-1]&4)
		r.glow_time = dest.boost if data[offset+stride-1]&8 else 0.0
		r.rage_time = (data[offset+stride-1]>>4)*Racer.RAGE_DURATION/15.0
		dest.last_pad = data[offset+stride-2]-1
		r.lap = clampi(data[offset+stride-4],1,race.laps)
		r.place = clampi(data[offset+stride-3],1,race.count)
		var item = data[offset+stride-5]-1
		var next_item = race.ITEMS[item] if item>=0 and item<race.ITEMS.size() else ""
		if local and next_item!=r.item:
			race.fx(r,"item" if next_item else "fire")
		r.item = next_item
		r.finished = dest.finished
		if local:
			reconcile(race,r,data.decode_u32(offset+4))
		elif done or newest<0:
			r.model.transform = race.track.pose(r.distance,r.x)
	var hidden = data.decode_s64(17)
	for i in race.pickups.size():
		if legacy and race.pickups[i].has("phase"):
			race.pickups[i].node.hide()
		else:
			race.set_pickup_visible(race.pickups[i],(hidden & (1<<i))==0)
	sync_weapons(race,data,weapon_start)
	if newest>=0:
		var variance = absf((tick-last_arrival)-(seq-newest))
		jitter = lerpf(jitter,minf(variance,8),0.18 if variance>jitter else 0.035)
	last_arrival = tick
	newest = seq
	ticks_without_frame = 0
	if done:
		race.order.sort_custom(func(a,b):return a.place<b.place)
		lan.game.results()
		return
	samples.append({"tick":seq,"poses":poses})
	if samples.size()>HISTORY:
		samples.pop_front()

func predict(race,cmd,dt):
	predicted.drive(dt,cmd,race.track,race.assist,race.limit)
	predicted.update(dt,race.track,false)

func reconcile(race,r,ack):
	while not pending.is_empty() and pending[0].seq<=ack:
		pending.pop_front()
	if last_host_clock<0 or r.finished>=0:
		pending.clear()
		correction = Vector2.ZERO
		heading_error = 0
		return
	for entry in pending:
		predict(race,entry.cmd,entry.dt)
	# Only reset discontinuities. Ordinary drift is paid back over several ticks.
	correction = Vector2(r.distance-predicted.distance,r.x-predicted.x)
	heading_error = r.angle-predicted.angle
	if newest<0 or correction.length_squared()>2500 or predicted.was_reset:
		correction = Vector2.ZERO
		heading_error = 0

func advance(lan,dt):
	tick += 1
	var race = lan.game.race
	var r = race.racers[0]
	var cmd = lan.command(0)
	var windowed = lan.get("members")!=null and lan.members.get(1,{}).get("drive_window",0)==1
	var data = packet(DRIVE,lan.round_id,9+WINDOW*SAMPLE_BYTES if windowed else INPUT_BYTES)
	data[9] = roundi(cmd.gas*255)
	data[10] = roundi(cmd.brake*255)
	data.encode_s8(11,roundi(cmd.steer*127))
	data[12] = int(cmd.drift) | (int(cmd.reset)<<1) | (int(cmd.look)<<2)
	if cmd.fire and not held:
		fire_count = (fire_count+1)%256
	held = cmd.fire
	data[13] = fire_count
	if windowed:
		for i in recent.size():
			data[INPUT_BYTES+i] = recent[i]
		recent = data.slice(9,9+(WINDOW-1)*SAMPLE_BYTES)
	# Replay exactly the same quantized steering and pedals as the host.
	cmd = read_command(data,9)
	lan.send_bytes(1,data,true)
	r.rear = cmd.look
	if predicted==null:
		return
	# Bound replay cost independently of prediction. Keep driving during packet gaps.
	ticks_without_frame += 1
	# Follow the host without rewinding the HUD, countdown or moving obstacles
	# when a late snapshot replaces a newer extrapolated time.
	var before = race.clock
	var target_time = last_host_clock+(ticks_without_frame-1)*dt
	var error = target_time-(before+dt)
	race.clock = target_time if error>0.5 else before+dt*(1.0+clampf(error*5.0,-0.12,0.12))
	if before<0 and ceili(-before)!=ceili(-race.clock):
		lan.game.sound.fx("go" if race.clock>=0 else "tick")
	if last_host_clock>=0 and r.finished<0:
		pending.append({"seq":tick,"cmd":cmd,"dt":dt})
		if pending.size()>REPLAY_LIMIT:
			pending.pop_front()
		predict(race,cmd,dt)
	correction.x = move_toward(correction.x,0,minf(absf(correction.x)*(1-exp(-dt*12)),dt*maxf(10,absf(predicted.speed)*0.45)))
	correction.y *= exp(-dt*10)
	heading_error *= exp(-dt*17)
	if cmd.reset:
		correction = Vector2.ZERO
		heading_error = 0
	for field in FIELDS:
		r.set(field,predicted.get(field))
	r.distance += correction.x
	r.angle = clampf(r.angle+heading_error,-0.69,0.69)
	r.x = clampf(r.x+correction.y,-r.rail,r.rail)
	r.model.transform = race.track.pose(r.distance,r.x)
	interpolate(race,dt)
	for w in projectiles.values():
		w.age = minf(w.age+dt,0.08)
		var distance = w.s+w.velocity*w.age
		if w.area==race.FLAME:
			race.draw_flame(w.node,distance,w.x,w.size)
			continue
		w.node.transform = race.track.pose(distance,w.x,0.88 if w.velocity or w.area else 0.39)
		if w.area:
			w.node.scale = Vector3.ONE*w.size
		if w.velocity<0:
			w.node.rotate_object_local(Vector3.UP,PI)

func sync_weapons(race,data: PackedByteArray,offset: int):
	var active = {}
	for i in data[25]:
		var pos = offset+i*WEAPON_BYTES
		var uid = data.decode_u16(pos)
		var s = data.decode_float(pos+2)
		if not is_finite(s):
			continue
		var flags = data[pos+8]
		var rocket = bool(flags&1)
		var homing = bool(flags&2)
		if not projectiles.has(uid):
			var speed = (76 if homing else 70) if rocket else 0
			var area = 1+((flags>>2)&1) if flags&8 else 0
			projectiles[uid] = {"node":race.weapon_model(rocket,homing,area),"area":area,
				"velocity":-speed if flags&4 else speed}
		var w = projectiles[uid]
		w.size = (flags>>4)/15.0
		w.s = s
		w.x = data.decode_s16(pos+6)*0.01
		w.age = 0.0
		active[uid] = true
	for uid in projectiles.keys():
		if not active.has(uid):
			projectiles[uid].node.queue_free()
			projectiles.erase(uid)

func interpolate(race,dt):
	# Play remote karts a little behind the host. Slew toward the target
	# buffer depth instead of resetting the clock whenever a packet arrives.
	var target = newest-INTERVAL*1.5-minf(jitter*1.5,5)
	if playhead<0 or absf(target-playhead)>HISTORY:
		playhead = target
	else:
		playhead += clampf(1.0+(target-playhead)*0.04,0.9,1.1)
	playhead = minf(playhead,newest+1)
	while samples.size()>2 and samples[1].tick<=playhead:
		samples.pop_front()
	var a = samples[0]
	var b = samples[mini(1,samples.size()-1)]
	var weight = maxf(0,(playhead-a.tick)/maxi(1,b.tick-a.tick))
	for i in range(1,race.count):
		var r = race.racers[i]
		var from_pose: Vector3 = a.poses[i]
		var to_pose: Vector3 = b.poses[i]
		var pose = from_pose.lerp(to_pose,weight)
		if absf(to_pose.y-from_pose.y)>3:
			pose = to_pose if weight>=1 else from_pose
		# Coast along the track during gaps instead of extending a stale steering angle.
		var travel = r.speed*cos(r.angle)*dt
		if ticks_without_frame>3 and playhead>=newest:
			r.distance += travel*exp(-maxf(0,ticks_without_frame-20)*dt*2.5)
			r.angle = move_toward(r.angle,0,dt*1.4)
		else:
			var advanced = r.distance+travel
			var error = pose.x-advanced
			if absf(error)>50 or race.clock<0:
				r.distance = pose.x
			else:
				r.distance = advanced+clampf(error*(1-exp(-dt*18)),-dt*16,dt*16)
			r.x = clampf(move_toward(r.x,pose.y,dt*24),-r.rail,r.rail)
			r.angle = clampf(pose.z,-0.69,0.69)
		r.model.transform = race.track.pose(r.distance,r.x)
