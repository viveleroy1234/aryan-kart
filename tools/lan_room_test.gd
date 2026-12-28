extends SceneTree

# Full-room loopback test. Use eight independent ENet peers over IPv4 loopback
# without loading eight copies of the scenery or advertising a public lobby.
const Fixture = preload("res://../tools/net_bench.gd").Fixture
const Racer = preload("res://racer.gd")
const Kart = preload("res://kart.gd")
const STEP = 1.0/60
const COUNT = 8

class Peer:
	extends "res://lan.gd"
	var bytes = 0
	var largest = 0
	var frames = 0
	func command(slot):
		if slot==0:
			return {"gas":1.0,"brake":0.0,"steer":0.1*sin(motion.tick*0.04),"drift":false,"jump":motion.tick==47,"look":false,"reset":false,"fire":false}
		return super.command(slot)
	func send_bytes(id,packet,fast):
		bytes += packet.size()
		largest = maxi(largest,packet.size())
		frames += 1
		super.send_bytes(id,packet,fast)

var peers = []
var failed = false

func _initialize():
	call_deferred("run")

func check(ok,msg):
	if not ok:
		failed = true
		push_error(msg)

func finish():
	for p in peers:
		if p.net:
			p.net.close()
		p.game.race.dispose()
		p.free()
	quit(1 if failed else 0)

func run():
	for i in COUNT:
		var p = Peer.new()
		peers.append(p)
		p.net = ENetMultiplayerPeer.new()
		p.host = i==0
		p.playing = true
		p.joined = true
		p.game = {"t":0.0,"state":"race","race":Fixture.new()}
		var race = p.game.race
		race.count = COUNT
		for j in range(2,COUNT):
			race.racers.append(Racer.new(j,true,Kart.new()))
	var server = peers[0]
	var connected = []
	server.net.peer_connected.connect(func(id):connected.append(id))
	server.net.set_bind_ip("127.0.0.1")
	var port = 43780
	while port<43790 and server.net.create_server(port,COUNT-1)!=OK:
		port += 1
	check(port<43790,"Loopback port unavailable")
	if failed:
		finish()
		return
	for p in peers.slice(1):
		check(p.net.create_client("127.0.0.1",port)==OK,"Failed to create guest")
		p.self_id = p.net.get_unique_id()
	for i in 300:
		for p in peers:
			p.net.poll()
		if connected.size()==COUNT-1 and peers.all(func(p):return p.net.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED):
			break
		await process_frame
	check(connected.size()==COUNT-1,"Room did not fill")
	if failed:
		finish()
		return
	for p in peers:
		p.grid = [p.self_id]
		for other in peers:
			if p!=other:
				p.grid.append(other.self_id)
			# One client speaks the original 14-byte input / 30Hz protocol.
			p.members[other.self_id] = {"drive_window":int(other!=peers.back() and p!=peers.back())}
			p.loaded[other.self_id] = true
	var race = server.game.race
	var jump_seen = {}
	var started = Time.get_ticks_msec()
	for t in 240:
		for p in peers:
			p.game.t = t*STEP
			p.poll()
		server.motion.consume_inputs(server)
		for r in race.racers:
			r.drive(STEP,server.command(r.slot),race.track,false,race.limit)
			r.update(STEP,race.track,false)
			if r.air.airborne:
				jump_seen[r.slot] = true
		race.clock += STEP
		server.motion.publish(server)
		server.net.host.flush()
		for p in peers.slice(1):
			p.motion.advance(p,STEP)
			p.net.host.flush()
		while Time.get_ticks_msec()-started < (t+1)*1000.0*STEP:
			await process_frame
	check(jump_seen.size()==COUNT,"Missing jump inputs")
	check(server.frames==240*(COUNT-2)+120,"Snapshot rate negotiation")
	check(server.largest<=1200,"Packet budget")
	for p in peers.slice(1):
		check(p.motion.newest>=230,"Stalled guest")
		check(p.largest==(14 if p==peers.back() else 34),"Input version mismatch")
		for i in COUNT:
			var auth = race.racers[server.grid.find(p.grid[i])]
			var diff = absf(auth.distance-p.game.race.racers[i].distance)
			check(diff<5.0,"Playback diverged by %.2f metres"%diff)
	print("ROOM ", "FAIL" if failed else "PASS"," users=",COUNT," frames=",server.frames," payload KB/s=",server.bytes/4000.0," jumps=",jump_seen.size())
	finish()
