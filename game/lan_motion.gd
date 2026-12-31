extends RefCounted

# Per-race transport. All packets start with kind, round and sequence.
const DRIVE = 1
const FRAME = 2
const FINISH = 3
const INPUT_BYTES = 14
const SAMPLE_BYTES = 5
const WINDOW = 5
# Bound consecutive action transitions during a burst. Continuous controls
# use the latest state instead of permanently buffering the slowest packet.
const BACKLOG = 4
var recent = PackedByteArray()
var inbox = {}
var received = {}
var recovered_inputs = 0
var skipped_inputs = 0
const HEADER = 26
const WEAPON_BYTES = 9
const PACKED = 128
const MAX_WEAPONS = 48
var pack_frames := false
var previous_hidden
var slot_by_id = {}
# Include the hidden integrator state needed to replay steering, drift and rail hits.
const FIELDS = [&"distance",&"x",&"angle",&"speed",&"steer",&"slide",&"charge",
	&"boost",&"draft",&"push",&"bump",&"hop",&"flash",&"finished",
	&"super_boost",&"guard",&"spin",&"immune",&"vril"]
# Peer ID, last consumed input, floats, item, then lap/place/pad/flags.
var stride = 13+4*FIELDS.size()
const Playback = preload("res://net_playback.gd")
var playback = Playback.new()
const Racer = preload("res://racer.gd")
var tick := 0
var newest := -1
var frames_used := 0
var merged := 0
var ticks_without_frame := 0
var pending = []
var ack_lag = []
var predicted
var correction := Vector2.ZERO
var heading_error := 0.0
var last_host_clock := 0.0
var jitter := 0.0
var last_arrival := 0
const REPLAY_LIMIT = 48
var fire_count := 0
var held := false
var fired = {}
# Independent prediction/ack history per local kart. Only seat zero owns
# the connection clock, remote interpolation and projectile playback.
var passengers = []

func configure(count):
	for j in range(1,count):
		passengers.append(get_script().new())

func seat(index):
	return self if index==0 else passengers[index-1]

var projectiles = {}

func packet(kind: int,round_id: int,size: int) -> PackedByteArray:
	var data = PackedByteArray()
	data.resize(size)
	data[0] = kind
	data.encode_u32(1,round_id)
	data.encode_u32(5,tick)
	return data

# Keep the routing header readable for packet coalescing. Each body is fully
# independent, so losing a packet never forces a retransmit or a baseline reset.
func compress_frame(data: PackedByteArray) -> PackedByteArray:
	var compressed = data.slice(HEADER).compress(FileAccess.COMPRESSION_FASTLZ)
	if compressed.is_empty() or compressed.size()+HEADER>=data.size():
		return data
	var header = data.slice(0,HEADER)
	header[25] |= PACKED
	header.append_array(compressed)
	return header

func expand_frame(data: PackedByteArray,players: int) -> PackedByteArray:
	var count = data[25]&0x7f
	var expected = players*stride+count*WEAPON_BYTES
	if count>MAX_WEAPONS or data.size()<=HEADER or data.size()>=expected+HEADER:
		return PackedByteArray()
	var body = data.slice(HEADER).decompress(expected,FileAccess.COMPRESSION_FASTLZ)
	if body.size()!=expected:
		return PackedByteArray()
	var header = data.slice(0,HEADER)
	header[25] = count
	header.append_array(body)
	return header

func publish(lan):
	tick += 1
	var race = lan.game.race
	var half_tick = tick%2!=0 and not race.ended
	var count = mini(MAX_WEAPONS,race.weapons.size())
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
		# Casino uses the spare high bits. Preserve the existing packet length.
		data[offset+stride-5] = (race.ITEMS.find(r.item)+1) | (ceili(15*r.reveal/0.86)<<4)
		data[offset+stride-4] = r.lap
		data[offset+stride-3] = r.place
		data[offset+stride-2] = (r.last_pad+1) | (r.swap_epoch<<6)
		data[offset+stride-1] = int(r.touching_rail) | (int(r.was_reset)<<1) | (int(r.incoming)<<2) | (int(r.glow_time>0)<<3)
		# Pack the Vril popup's remaining time into the unused upper nibble.
		data[offset+stride-1] |= roundi(15*r.rage_time/Racer.RAGE_DURATION)<<4
	if pack_frames and not race.ended:
		data = compress_frame(data)
	# All browser guests negotiate the current format. Cross the JS bridge
	# once per snapshot rather than serializing nine identical buffers.
	if lan.get("web") and not race.ended:
		lan.web.fanout(Marshalls.raw_to_base64(data),half_tick)
		return
	# Legacy native guests still negotiate packet layout and cadence.
	var old_frame = PackedByteArray()
	for id in lan.grid:
		if id!=1 and id<lan.VIRTUAL:
			if half_tick and lan.members[id].get("drive_window",0)!=1:
				continue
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
		"jump":bool(data[offset+3]&8),"reset":bool(data[offset+3]&2),"look":bool(data[offset+3]&4),"fire":false,
		"press":data[offset+4]}

func same_actions(a,b):
	return a.jump==b.jump and a.drift==b.drift and a.reset==b.reset and a.press==b.press and a.look==b.look and (a.brake>0)==(b.brake>0)

func buffer_inputs(lan,id,seq,data):
	if not lan.loaded.has(id) or seq<=received.get(id,0):
		return
	var slots = 1
	if data.size()!=INPUT_BYTES:
		if data.size()!=9+WINDOW*SAMPLE_BYTES or lan.members[id].get("drive_window",0)!=1:
			return
		slots = WINDOW
	var last = received.get(id,0)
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
			if same_actions(sample,prev):
				drop = j
				break
			prev = sample
		queue.remove_at(drop)
		skipped_inputs += 1

func consume_inputs(lan):
	for id in inbox:
		var queue = inbox[id]
		# A lost packet should not add a tick of steering latency to every
		# subsequent input. Preserve distinct action edges in their original order.
		while queue.size()>1:
			if not same_actions(queue[0],queue[1]) and (not lan.inputs.has(id) or not same_actions(queue[0],lan.inputs[id])):
				break
			queue.pop_front()
			skipped_inputs += 1
		if not queue.is_empty():
			# publish() acknowledges this exact sample, never the latest arrival.
			lan.inputs[id] = queue.pop_front()

func receive(lan,id,data: PackedByteArray):
	if data.size()<9 or data.decode_u32(1)!=lan.round_id:
		return
	var seq = data.decode_u32(5)
	if lan.host:
		if data[0]==DRIVE and lan.loaded.has(id):
			var unit = 9+WINDOW*SAMPLE_BYTES
			if data.size()<=unit:
				buffer_inputs(lan,id,seq,data)
			elif data.size()<=unit*4:
				# The host chooses the seat IDs, never the sender.
				var ids = lan.owned(id)
				if data.size()==unit*ids.size():
					for j in ids.size():
						buffer_inputs(lan,ids[j],seq,data.slice(j*unit,(j+1)*unit))
		return
	if id!=1 or seq<=newest or data[0] not in [FRAME,FINISH] or data.size()<HEADER:
		return
	var weapon_start = HEADER+stride*lan.grid.size()
	if data[25]&PACKED:
		if data[0]!=FRAME:
			return
		data = expand_frame(data,lan.grid.size())
		if data.is_empty():
			return
	var legacy = data.size()==weapon_start-4*lan.grid.size()+WEAPON_BYTES*data[25]
	if legacy:
		data = convert_frame(data,lan.grid.size(),false)
	if data[25]>MAX_WEAPONS or data.size()!=weapon_start+WEAPON_BYTES*data[25]:
		return
	var clock = data.decode_float(9)
	var first = data.decode_float(13)
	if not is_finite(clock) or not is_finite(first):
		return
	if slot_by_id.is_empty():
		for i in lan.grid.size():
			slot_by_id[lan.grid[i]] = i
	var offsets = []
	offsets.resize(lan.grid.size())
	for j in offsets.size():
		var offset = HEADER+j*stride
		var slot = slot_by_id.get(data.decode_u32(offset),-1)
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
		var local = i<=passengers.size() and not done
		var driver = seat(i) if local else null
		if local and driver.predicted==null:
			driver.predicted = Racer.new(i,true,r.model)
		var dest = driver.predicted if local else r
		for j in FIELDS.size():
			if not local and j<3 and newest>=0 and not done:
				continue
			dest.set(FIELDS[j],data.decode_float(offset+8+j*4))
		dest.touching_rail = bool(data[offset+stride-1]&1)
		dest.was_reset = bool(data[offset+stride-1]&2)
		var epoch = data[offset+stride-2]>>6
		var swapped = epoch!=r.swap_epoch
		r.swap_epoch = epoch
		var sample = playback.sample_pose(dest,pose)
		if swapped:
			sample.reset = true
		poses.append(sample)
		r.incoming = bool(data[offset+stride-1]&4)
		r.glow_time = dest.boost if data[offset+stride-1]&8 else 0.0
		r.rage_time = (data[offset+stride-1]>>4)*Racer.RAGE_DURATION/15.0
		dest.last_pad = (data[offset+stride-2]&63)-1
		r.lap = clampi(data[offset+stride-4],1,race.laps)
		r.place = clampi(data[offset+stride-3],1,race.count)
		var item = (data[offset+stride-5]&15)-1
		r.reveal = (data[offset+stride-5]>>4)*0.86/15.0
		var next_item = race.ITEMS[item] if item>=0 and item<race.ITEMS.size() else ""
		if local and next_item!=r.item:
			race.fx(r,"item" if next_item else "fire")
		r.item = next_item
		r.finished = dest.finished
		if local:
			driver.last_host_clock = clock
			driver.newest = newest
			driver.reconcile(race,r,data.decode_u32(offset+4),seq)
			if swapped:
				driver.correction = Vector2.ZERO
				driver.heading_error = 0
		elif done or newest<0:
			r.model.transform = race.track.pose(r.distance,r.x)
	var hidden = data.decode_s64(17)
	var changed = -1 if previous_hidden==null else hidden^previous_hidden
	previous_hidden = hidden
	for i in range(race.pickups.size() if changed else 0):
		if not (changed & (1<<i)):
			continue
		if legacy and race.pickups[i].has("phase"):
			race.pickups[i].node.hide()
		else:
			race.set_pickup_visible(race.pickups[i],(hidden & (1<<i))==0)
	var weapons = read_weapons(data,weapon_start)
	if newest>=0:
		var variance = absf((tick-last_arrival)-(seq-newest))
		jitter = lerpf(jitter,minf(variance,8),0.18 if variance>jitter else 0.035)
	frames_used += 1
	last_arrival = tick
	newest = seq
	ticks_without_frame = 0
	if done:
		race.order.sort_custom(func(a,b):return a.place<b.place)
		lan.game.results()
		return
	playback.push({"tick":seq,"poses":poses,"weapons":weapons})

func predict(race,cmd,dt):
	predicted.drive(dt,cmd,race.track,race.assist,race.limit)
	predicted.update(dt,race.track,false)

func reconcile(race,r,ack,host_tick):
	# A host still simulates held input while uplink packets are missing.
	# Its ack can stall even as the authoritative pose moves. Replaying all
	# of that elapsed time again would launch the guest ahead after a blackout.
	var through = ack
	if ack>0:
		ack_lag.append(host_tick-ack)
		if ack_lag.size()>90:
			ack_lag.pop_front()
		if ack_lag.size()>=12:
			var sorted = ack_lag.duplicate()
			sorted.sort()
			through = maxi(ack,host_tick-sorted[floori(sorted.size()*0.8)]-1)
	while not pending.is_empty() and pending[0].seq<=through:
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

func encode_input(lan,cmd):
	var windowed = lan.get("members")!=null and lan.members.get(1,{}).get("drive_window",0)==1
	var data = packet(DRIVE,lan.round_id,9+WINDOW*SAMPLE_BYTES if windowed else INPUT_BYTES)
	data[9] = roundi(cmd.gas*255)
	data[10] = roundi(cmd.brake*255)
	data.encode_s8(11,roundi(cmd.steer*127))
	data[12] = int(cmd.drift) | (int(cmd.reset)<<1) | (int(cmd.look)<<2) | (int(cmd.get("jump",false))<<3)
	if cmd.fire and not held:
		fire_count = (fire_count+1)%256
	held = cmd.fire
	data[13] = fire_count
	if windowed:
		for i in recent.size():
			data[INPUT_BYTES+i] = recent[i]
		recent = data.slice(9,9+(WINDOW-1)*SAMPLE_BYTES)
	return data

func advance(lan,dt):
	tick += 1
	var race = lan.game.race
	var batch = PackedByteArray()
	for i in passengers.size()+1:
		var driver = seat(i)
		driver.tick = tick
		var data = driver.encode_input(lan,lan.command(i))
		batch.append_array(data)
		var cmd = read_command(data,9)
		var r = race.racers[i]
		r.rear = cmd.look
		if driver.predicted!=null:
			driver.advance_local(race,r,cmd,dt)
	lan.send_bytes(1,batch,true)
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
	var pair = playback.advance(tick)
	playback.present(race,pair,dt,passengers.size()+1)
	draw_weapons(race,pair,dt)

func advance_local(race,r,cmd,dt):
	if last_host_clock>=0 and r.finished<0:
		pending.append({"seq":tick,"cmd":cmd,"dt":dt})
		if pending.size()>REPLAY_LIMIT:
			pending.pop_front()
		predict(race,cmd,dt)
	# Ease small residuals quickly but cap speed changes during burst recovery.
	# Very large errors converge proportionally instead of trailing for seconds.
	var rate = maxf(4.0,maxf(absf(predicted.speed)*0.18,absf(correction.x)*3.0))
	var decay = 1-exp(-dt*12)
	correction.x = move_toward(correction.x,0,minf(absf(correction.x)*decay,dt*rate))
	correction.y = move_toward(correction.y,0,minf(absf(correction.y)*decay,dt*maxf(5,absf(correction.y)*4)))
	heading_error *= exp(-dt*17)
	if cmd.reset:
		correction = Vector2.ZERO
		heading_error = 0
	for field in FIELDS:
		r.set(field,predicted.get(field))
	r.distance += correction.x
	r.angle = clampf(r.angle+heading_error,-0.69,0.69)
	r.x = clampf(r.x+correction.y,-r.boundary(race.track,r.distance,-1),r.boundary(race.track,r.distance,1))
	r.model.transform = race.track.pose(r.distance,r.x)

func draw_weapons(race,pair,dt):
	var old = pair[0].weapons
	var current = pair[1].weapons
	var active = current if pair[2]>=1.0 else old
	for uid in active:
		var state = active[uid]
		var flags = state.flags
		if not projectiles.has(uid):
			var area = 1+((flags>>2)&1) if flags&8 else 0
			var rocket = bool(flags&1)
			var homing = bool(flags&2)
			var speed = (76 if homing else 70) if rocket else 0
			projectiles[uid] = {"node":race.weapon_model(rocket,homing,area),"area":area,
				"velocity":-speed if flags&4 else speed}
		var w = projectiles[uid]
		var p = old.get(uid,state)
		var q = current.get(uid,state)
		var distance = lerpf(p.s,q.s,pair[2])+w.velocity*minf(0.1,pair[3]*dt)
		w.x = lerpf(p.x,q.x,pair[2])
		w.size = (flags>>4)/15.0
		if w.area==race.FLAME:
			race.draw_flame(w.node,distance,w.x,w.size)
			continue
		w.node.transform = race.track.pose(distance,w.x,0.88 if w.velocity or w.area else 0.39)
		if w.area:
			w.node.scale = Vector3.ONE*w.size
		if w.velocity<0:
			w.node.rotate_object_local(Vector3.UP,PI)
	for uid in projectiles.keys():
		if not active.has(uid):
			projectiles[uid].node.queue_free()
			projectiles.erase(uid)

func read_weapons(data: PackedByteArray,offset: int):
	var weapons = {}
	for i in data[25]:
		var pos = offset+i*WEAPON_BYTES
		var s = data.decode_float(pos+2)
		if is_finite(s):
			weapons[data.decode_u16(pos)] = {"s":s,"x":data.decode_s16(pos+6)*0.01,"flags":data[pos+8]}
	return weapons
