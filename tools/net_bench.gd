extends SceneTree
# Drive the actual host encoder, guest predictor and Racer without wall-clock
# sleeps. Both paths see the same seeded schedule, indexed by physics tick.
const STEP = 1.0/60
const Racer = preload("res://racer.gd")
const Kart = preload("res://kart.gd")
const TICKS = 900

class Road:
	var pads = []
	var ramps = []
	func bend(_s,_span): return 0.0
	func pose(s,x): return Transform3D(Basis.IDENTITY,Vector3(x,0,-s))

class Fixture:
	var clock = 0.0
	var first_finish = -1.0
	var ended = false
	var track = Road.new()
	var count = 2
	var racers = []
	var pickups = []
	var weapons = []
	var laps = 3
	var limit = 37.0
	var assist = false
	const ITEMS = ["MONSTER"]
	func fx(_r,_key): pass
	func _init(size := 2):
		count = size
		for i in count:
			var r = Racer.new(i,true,Kart.new())
			r.distance = 0
			r.x = 0
			r.speed = 30
			racers.append(r)
	func dispose():
		for r in racers:
			r.model.free()

class Endpoint:
	extends "res://lan.gd"
	var wire = []
	var controls = {}
	func command(slot):
		if slot==0:
			return controls
		return super.command(slot)
	func send_bytes(_id,data,_fast):
		wire.append(data)

func deliver(queue,t,to,id):
	for packet in queue.get(t,[]):
		to.motion.receive(to,id,packet)
	queue.erase(t)

func flush_wire(from,queue,t,delay,drop):
	for packet in from.wire:
		if drop:
			continue
		var due = t+delay
		if not queue.has(due):
			queue[due] = []
		queue[due].append(packet)
	from.wire.clear()

func scenario(label,latency,spread,loss,blackout=false):
	var server = Endpoint.new()
	var guest = Endpoint.new()
	server.host = true
	server.loaded[2] = true
	server.motion.pack_frames = label!="steady"
	server.grid = [1,2]
	guest.grid = [2,1]
	for peer in [server,guest]:
		peer.members = {1:{"drive_window":1},2:{"drive_window":1}}
		peer.game = {"race":Fixture.new(),"t":0.0}
	var race = server.game.race
	var remote = guest.game.race.racers[1]
	var player = guest.game.race.racers[0]
	var up = {}
	var down = {}
	var rng = RandomNumberGenerator.new()
	rng.seed = 923
	var taps = 0
	var was_down = false
	var age = 0.0
	var input_age = []
	var step_errors = []
	var lateral_errors = []
	var previous_v = 0.5
	var worst = 0.0
	var recovered = 0.0
	for t in range(1,TICKS+1):
		server.game.t = t*STEP
		guest.game.t = t*STEP
		var stall = blackout and t>=443 and t<=456
		var drift = t%60==20
		guest.controls = {"gas":1.0,"brake":0.0,"steer":0.10*sin(t*.097),"drift":drift,"look":false,"reset":false,"fire":false}
		deliver(up,t,server,2)
		server.motion.consume_inputs(server)
		var cmd = server.command(1)
		if cmd.drift and not was_down:
			taps += 1
		was_down = cmd.drift
		var auth = race.racers[1]
		auth.drive(STEP,cmd,race.track,false,race.limit)
		auth.update(STEP,race.track,false)
		var lead = race.racers[0]
		lead.distance = t*.5
		lead.x = sin(t*.045)*5
		race.clock = t*STEP
		server.motion.publish(server)
		flush_wire(server,down,t,latency+rng.randi_range(0,spread),rng.randf()<loss or stall)
		deliver(down,t,guest,1)
		var last_s = remote.distance
		var last_x = remote.x
		var last_local = player.distance
		guest.motion.advance(guest,STEP)
		flush_wire(guest,up,t,latency+rng.randi_range(0,spread),rng.randf()<loss or stall)
		var v = remote.distance-last_s
		if t>90:
			input_age.append(t-server.inputs[2].seq)
			age += (lead.distance-remote.distance)/30.0
			step_errors.append(absf(v-.5))
			lateral_errors.append(absf(remote.x-last_x-previous_v))
			worst = maxf(worst,absf(player.distance-last_local-player.speed*cos(player.angle)*STEP))
			if t==510:
				recovered = absf(lead.distance-remote.distance)
		previous_v = remote.x-last_x
	input_age.sort()
	var mean_ticks = float(input_age.reduce(func(a,b):return a+b))/input_age.size()
	print(label," host input age (ticks) mean %.2f p95 %d"%[mean_ticks,input_age[int(input_age.size()*0.95)]])
	var input_budget = {"steady":1.0,"bursty":2.25,"distance":4.8}[label]
	step_errors.sort()
	lateral_errors.sort()
	var k = floori(.99*step_errors.size())
	var age_ms = age*1000/(TICKS-90)
	print("%s taps %d/15  remote age %.1f ms  p99 step error %.4f m  p99 lateral jerk %.4f m/tick  peak local correction %.4f m  gap@510 %.2f m"%[label,taps,age_ms,step_errors[k],lateral_errors[k],worst,recovered])
	for peer in [server,guest]:
		peer.game.race.dispose()
		peer.free()
	var budget = {"steady":22.0,"bursty":65.0,"distance":125.0}[label]
	if mean_ticks>input_budget or age_ms>budget or age_ms<0 or lateral_errors[k]>0.05 or step_errors[k]>0.1 or worst>0.15 or recovered>6:
		push_error("Playback regression in "+label)
		return -1
	return taps

# Measure identical authoritative state sent to nine peers, including a busy
# projectile field. A receiver must recover arbitrary frames in isolation.
func full_room():
	var server = Endpoint.new()
	server.host = true
	var race = Fixture.new(10)
	server.game = {"race":race,"t":0.0}
	var motion = server.motion
	for i in 10:
		server.grid.append(i+1)
		server.members[i+1] = {"drive_window":1}
		var r = race.racers[i]
		r.distance = i*13.4
		r.x = sin(i)*7
		r.speed = 27.1+sin(i)*10
		r.place = i+1
	for i in 48:
		race.weapons.append({"uid":i,"s":i*2.67,"x":sin(i)*5,"rocket":true,"homing":false,"direction":1})
	var raw_bytes = 0
	var sent_bytes = 0
	var peak = 0
	for tick in 240:
		race.clock = tick*STEP
		if tick%5==0:
			race.weapons.pop_back()
		for r in race.racers:
			r.distance += r.speed*STEP
			r.steer = sin(tick*0.037+r.slot)
			r.angle = r.steer*0.14
			r.charge = maxf(r.steer,0.0)
			server.inputs[r.slot+1] = {"seq":tick}
		motion.pack_frames = false
		motion.publish(server)
		var raw = server.wire[0]
		server.wire.clear()
		motion.tick -= 1
		motion.pack_frames = true
		motion.publish(server)
		var sent = server.wire[0]
		if server.wire.size()!=9 or motion.expand_frame(sent,10)!=raw:
			push_error("Snapshot round-trip failed")
			return false
		server.wire.clear()
		raw_bytes += raw.size()
		sent_bytes += sent.size()
		peak = maxi(peak,sent.size())
	print("10 seats, 9 guests, 60 Hz. Payload B/s ",raw_bytes*9/4," -> ",sent_bytes*9/4," peak packet ",peak)
	race.dispose()
	server.free()
	return sent_bytes<raw_bytes and peak<=1200

func _initialize():
	var good = full_room() and scenario("steady",1,0,0.0)==15
	good = scenario("bursty",1,2,.08)==15 and good
	good = scenario("distance",3,3,.1,true)==15 and good
	quit(0 if good else 1)
