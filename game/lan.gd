extends Node

# Unconnected games advertise only their public driver tag. The host
# distributes avatar pixels over ENet only after accepting an invitation.
const Profile = preload("res://profile.gd")
const Kart = preload("res://kart.gd")
const PORT = 42864
const VERSION = "AKLAN2" # Both peers must support the expanded course list.
const MAX_PLAYERS = 8
const EMPTY = {"gas":0.0,"brake":0.0,"steer":0.0,"drift":false,"look":false,"reset":false,"fire":false}
var game
var socket = PacketPeerUDP.new()
var port := 0
var tag = "%08x"%randi()
var peers = {}
var invites = {}
var sent = {}
var net: ENetMultiplayerPeer
var host := false
var joined := false
var playing := false
var join_key = ""
var self_id := 1
var members = {}
var grid = []
var inputs = {}
var loaded = {}
var ready_flags = {}
var message = ""
var next_beacon := 0.0
var deadline := 0.0
var saved = []
var last_frame := 0
var timer := 0
var targets = []
var enabled := true

func _ready():
	if not enabled:
		return
	for p in range(PORT,PORT+4):
		if socket.bind(p,"0.0.0.0")==OK:
			port = p
			socket.set_broadcast_enabled(true)
			break
	if not port:
		message = "LAN port unavailable"

func _exit_tree():
	if net:
		net.close()
	socket.close()

func public_name():
	var nick = game.profiles[0].nickname
	return (nick if nick else Kart.NAMES[game.paint[0]])+" "+tag.right(4).to_upper()

func clean(value):
	var out = ""
	for ch in str(value).left(17).to_upper():
		if "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -.'".contains(ch):
			out += ch
	return out if out else "DRIVER"

func send_udp(ip,p,kind,data):
	socket.set_dest_address(ip,p)
	socket.put_packet(("|".join([VERSION,tag,kind,public_name(),str(game.paint[0]),data])).to_utf8_buffer())

func available():
	return game.state in ["home","lan","setup","select","guide"] and not net

func discover():
	var now = game.t
	if now>=next_beacon:
		next_beacon = now+1.25
		var status = "free" if available() else "busy"
		for p in range(PORT,PORT+4):
			send_udp("255.255.255.255",p,"hello",status)
			if p!=port:
				send_udp("127.0.0.1",p,"hello",status)
		for id in peers.keys():
			if peers[id].until<now:
				peers.erase(id)
				invites.erase(id)
		for id in invites.keys():
			if invites[id].until<now:
				invites.erase(id)
		for id in sent.keys():
			if sent[id].until<now:
				sent.erase(id)
			elif host and not playing and peers.has(id):
				send_udp(peers[id].ip,peers[id].port,"invite",sent[id].key)
	for _i in mini(64,socket.get_available_packet_count()):
		var raw = socket.get_packet()
		var ip = socket.get_packet_ip()
		var p = socket.get_packet_port()
		if raw.size()>128 or p<PORT or p>=PORT+4:
			continue
		var a = raw.get_string_from_utf8().split("|")
		if a.size()!=6 or a[0]!=VERSION or a[1]==tag or a[1].length()!=8:
			continue
		var id = a[1]
		if a[2]=="hello":
			if peers.has(id) and peers[id].ip=="127.0.0.1" and ip!="127.0.0.1":
				continue
			peers[id] = {"ip":ip,"port":p,"name":clean(a[3]),"paint":clampi(int(a[4]),0,7),"free":a[5]=="free","until":now+5}
		elif peers.has(id) and peers[id].ip==ip and peers[id].port==p:
			if a[2]=="invite" and available():
				if not invites.has(id):
					game.sound.fx("item")
					if game.state=="lan":
						game.cursor = 0
				invites[id] = {"key":a[5],"until":now+4}
			elif a[2]=="decline":
				sent.erase(id)
				message = peers[id].name+" declined"

func avatar():
	var profile = game.profiles[0]
	return {"name":public_name(),"tag":tag,"paint":game.paint[0],"custom":profile.custom,
		"hair":profile.hair,"tint":profile.tint,"skin":profile.skin,
		"face":Marshalls.raw_to_base64(profile.portrait.get_image().get_data()) if profile.portrait else ""}

func decode_avatar(a):
	if not a is Dictionary or not a.get("face") is String or not a.get("name") is String:
		return null
	for key in ["paint","hair","tint","skin"]:
		if typeof(a.get(key)) not in [TYPE_FLOAT,TYPE_INT]:
			return null
	var profile = Profile.new()
	profile.nickname = clean(a.name)
	profile.custom = a.get("custom")==true
	profile.hair = clampi(int(a.hair),0,4)
	profile.skin = clampi(int(a.skin),0,5)
	profile.tint = clampi(int(a.tint),0,6)
	profile.kart_color = clampi(int(a.paint),0,7)
	if a.face.length()==13824:
		var pixels = Marshalls.base64_to_raw(a.face)
		if pixels.size()==48*54*4:
			profile.portrait = ImageTexture.create_from_image(Image.create_from_data(48,54,false,Image.FORMAT_RGBA8,pixels))
	return profile

func open():
	game.state = "lan"
	game.cursor = 0
	game.showcase()

func begin_host():
	net = ENetMultiplayerPeer.new()
	if net.create_server(port+10,MAX_PLAYERS-1)!=OK:
		net = null
		message = "Cannot open lobby port"
		return false
	host = true
	saved = [game.course,game.laps,game.mode,game.humans]
	invites.clear()
	joined = true
	self_id = 1
	members[1] = avatar()
	ready_flags[1] = true
	refresh_grid()
	net.peer_disconnected.connect(disconnected)
	return true

func invite(id):
	if not peers.has(id) or (not host and not begin_host()):
		return
	var peer = peers[id]
	sent[id] = {"key":"%08x%08x"%[randi(),randi()],"until":game.t+25}
	send_udp(peer.ip,peer.port,"invite",sent[id].key)
	message = "Invited "+peer.name
	game.cursor = 0

func accept(id):
	if not peers.has(id) or not invites.has(id) or net:
		return
	var peer = peers[id]
	join_key = invites[id].key
	invites.clear()
	net = ENetMultiplayerPeer.new()
	if net.create_client(peer.ip,peer.port+10)!=OK:
		net = null
		message = "Connection failed"
		return
	net.peer_connected.connect(connected)
	net.peer_disconnected.connect(disconnected)
	message = "Joining..."
	deadline = game.t+8
	game.cursor = 0

func connected(id):
	if id==1 and not host:
		self_id = net.get_unique_id()
		send(1,["join",join_key,avatar()])

func disconnected(id):
	if not host:
		deadline = -1
	elif members.has(id):
		var who = members[id].name
		members.erase(id)
		ready_flags.erase(id)
		inputs.erase(id)
		loaded.erase(id)
		if playing:
			return_lobby()
		else:
			sync_room()
		message = who+" left"

func leave(reason := ""):
	if net:
		net.close()
	net = null
	host = false
	joined = false
	deadline = 0
	members.clear()
	inputs.clear()
	loaded.clear()
	ready_flags.clear()
	sent.clear()
	invites.clear()
	grid.clear()
	message = reason
	if playing:
		end_local()
	if not saved.is_empty():
		game.course = saved[0]
		game.laps = saved[1]
		saved = []
	game.cursor = 0
	next_beacon = 0
	if game.state=="lan":
		game.showcase()

func send(id,packet,fast := false):
	if not net or net.get_connection_status()!=MultiplayerPeer.CONNECTION_CONNECTED:
		return
	net.set_target_peer(id)
	net.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED if fast else MultiplayerPeer.TRANSFER_MODE_RELIABLE
	net.transfer_channel = 0
	net.put_packet(JSON.stringify(packet).to_utf8_buffer())

func broadcast(packet,fast := false):
	for id in members:
		if id!=1:
			send(id,packet,fast)

func refresh_grid():
	grid = [self_id]
	for id in members:
		if id!=self_id:
			grid.append(id)
	for id in grid:
		members[id].profile = decode_avatar(members[id])
	if game.state=="lan":
		game.showcase()

func sync_room():
	refresh_grid()
	var rows = []
	for id in members:
		var a = members[id].duplicate()
		a.erase("profile")
		rows.append([id,a,ready_flags.get(id,false)])
	broadcast(["room",rows,game.course,game.laps])

func handle(id,p):
	if not p is Array or p.is_empty():
		return
	if host:
		if not members.has(id):
			if playing or p.size()!=3 or p[0]!="join" or not p[2] is Dictionary:
				return
			var key = p[2].get("tag")
			if not key is String or not sent.has(key) or sent[key].key!=p[1] or sent[key].until<game.t:
				return
			var profile = decode_avatar(p[2])
			if not profile:
				return
			sent.erase(key)
			members[id] = p[2]
			members[id].name = profile.nickname
			ready_flags[id] = false
			message = profile.nickname+" joined"
			sync_room()
		elif p[0]=="ready" and not playing:
			ready_flags[id] = not ready_flags[id]
			sync_room()
		elif p[0]=="loaded" and playing:
			loaded[id] = true
		elif p[0]=="drive" and playing and p.size()==2 and p[1] is Array and p[1].size()==6:
			var a = p[1]
			for v in a:
				if typeof(v) not in [TYPE_INT,TYPE_FLOAT]:
					return
			inputs[id] = {"gas":clampf(a[0],0,1),"brake":clampf(a[1],0,1),"steer":clampf(a[2],-1,1),
				"drift":a[3]==1,"reset":a[4]==1,"look":a[5]==1,"fire":false,"time":game.t}
		return
	if id!=1:
		return
	match p[0]:
		"room":
			if p.size()!=4 or not p[1] is Array or p[1].size()>MAX_PLAYERS or typeof(p[2])!=TYPE_FLOAT or typeof(p[3])!=TYPE_FLOAT:
				return
			var roster = {}
			var flags = {}
			for row in p[1]:
				if not row is Array or row.size()!=3 or typeof(row[0])!=TYPE_FLOAT or not decode_avatar(row[1]):
					return
				roster[int(row[0])] = row[1]
				flags[int(row[0])] = row[2]==true
			if not roster.has(self_id) or not roster.has(1):
				return
			ready_flags = flags
			if not joined:
				saved = [game.course,game.laps,game.mode,game.humans]
			members = roster
			joined = true
			if int(p[2])<0 or int(p[2])>=game.courses.size():
				leave("Track unavailable - check game versions")
				return
			game.course = int(p[2])
			game.laps = clampi(int(p[3]),1,5)
			refresh_grid()
			message = ""
		"start":
			if joined and not playing:
				start_local()
				send(1,["loaded"])
		"frame","finish":
			if playing and game.state=="race" and p.size()==5:
				apply_frame(p)
		"return":
			if playing:
				end_local()

func _process(_dt):
	if not port or not game:
		return
	discover()
	if not net:
		return
	net.poll()
	if not host and (deadline<0 or (not joined and game.t>deadline) or net.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED):
		leave("Host disconnected")
		return
	for j in mini(96,net.get_available_packet_count()):
		var id = net.get_packet_peer()
		var packet = net.get_packet()
		if packet.size()<=130000:
			handle(id,JSON.parse_string(packet.get_string_from_utf8()))
			if not net:
				break

func rows():
	var list = []
	if not net:
		for id in invites:
			if peers.has(id):
				list.append(["Join "+peers[id].name,id,"join"])
				list.append(["Decline "+peers[id].name,id,"decline"])
	if host:
		list.append(["Start race","","start"])
		list.append(["Track",game.Circuit.NAMES[game.course],"track"])
		list.append(["Laps",str(game.laps),"laps"])
	elif joined:
		list.append(["Cancel ready" if ready_flags.get(self_id,false) else "Ready","","ready"])
	if not net or host:
		for id in peers:
			if peers[id].free and not invites.has(id):
				list.append([("Resend " if sent.has(id) else "Invite ")+peers[id].name,id,"invite"])
	if not net:
		list.append(["Pick driver","","pick"])
	list.append(["Leave lobby" if net else "Back","","exit"])
	return list

func pointer(pos: Vector2):
	var list = rows()
	var start = maxi(0,game.cursor-7)
	for i in range(start,mini(start+8,list.size())):
		if Rect2(65,172+(i-start)*53,540,42).has_point(pos):
			game.cursor = i
			if list[i][2] in ["track","laps"]:
				var value_width = (list[i][1].length()+4)*6.0*19/9
				action("left" if pos.x<584-value_width*0.5 else "right")
			else:
				action("accept")
			return

func action(cmd):
	var list = rows()
	game.cursor = clampi(game.cursor,0,list.size()-1)
	var row = list[game.cursor]
	if cmd in ["up","down"]:
		game.cursor = wrapi(game.cursor+(1 if cmd=="down" else -1),0,list.size())
		return
	if cmd=="back" or (cmd=="accept" and row[2]=="exit"):
		if net:
			leave()
		else:
			game.home()
		return
	if cmd not in ["accept","left","right","pause"]:
		return
	if row[2] in ["track","laps"]:
		var delta = -1 if cmd=="left" else 1
		if row[2]=="track":
			game.course = wrapi(game.course+delta,0,game.courses.size())
		else:
			game.laps = wrapi(game.laps+delta,1,6)
		sync_room()
		return
	if cmd not in ["accept","pause"]:
		return
	match row[2]:
		"pick": game.selector.open(1)
		"invite": invite(row[1])
		"join": accept(row[1])
		"decline":
			var peer = peers[row[1]]
			send_udp(peer.ip,peer.port,"decline","")
			invites.erase(row[1])
		"ready": send(1,["ready"])
		"start":
			if grid.size()<2 or ready_flags.values().has(false):
				message = "Waiting for ready players"
			else:
				sent.clear()
				broadcast(["start"])
				start_local()

func start_local():
	playing = true
	loaded.clear()
	inputs.clear()
	timer = 0
	last_frame = -1
	targets.clear()
	game.humans = 1
	game.mode = 3
	game.controls.single_to_p2 = false
	game.begin(false)
	deadline = game.t+12

func end_local():
	playing = false
	game.sound.silence()
	if game.race:
		game.race.free()
		game.race = null
	game.mode = saved[2]
	game.humans = saved[3]
	open()

func return_lobby():
	broadcast(["return"])
	# A departing guest may have been the lobby's preview driver.
	refresh_grid()
	end_local()
	for id in members:
		ready_flags[id] = id==1
	sync_room()

func command(slot):
	if slot==0:
		return game.controls.sample(0)
	var cmd = inputs.get(grid[slot],EMPTY)
	return cmd if game.t-cmd.get("time",-1.0)<0.6 else EMPTY

func physics(dt):
	if host:
		if loaded.size()<grid.size()-1:
			if game.t>deadline:
				return_lobby()
				message = "Loading timed out"
			return
		var race = game.race
		race.tick(dt)
		timer += 1
		if timer%2==0 or race.ended:
			var frames = []
			for r in race.racers:
				frames.append([grid[r.slot],snappedf(r.distance,0.01),snappedf(r.x,0.01),snappedf(r.speed,0.1),
					snappedf(r.angle,0.01),r.slide,snappedf(r.charge,0.01),snappedf(r.boost,0.01),r.lap,r.place,snappedf(r.finished,0.001)])
			broadcast(["finish" if race.ended else "frame",timer,race.clock,race.first_finish,frames],not race.ended)
		if race.ended:
			game.results()
	else:
		var c = command(0)
		game.race.racers[0].rear = c.look
		for i in targets.size():
			var r = game.race.racers[i]
			r.distance = lerpf(r.distance,targets[i].x,0.55)
			r.x = lerpf(r.x,targets[i].y,0.55)
			r.model.transform = game.track.pose(r.distance,r.x)
		send(1,["drive",[c.gas,c.brake,c.steer,int(c.drift),int(c.reset),int(c.look)]])

func apply_frame(p):
	if typeof(p[1])!=TYPE_FLOAT or p[1]<=last_frame or typeof(p[2])!=TYPE_FLOAT or typeof(p[3])!=TYPE_FLOAT or not p[4] is Array or p[4].size()!=grid.size():
		return
	var race = game.race
	last_frame = int(p[1])
	if race.clock<0 and ceili(-race.clock)!=ceili(-p[2]):
		game.sound.fx("go" if p[2]>=0 else "tick")
	race.clock = p[2]
	race.first_finish = p[3]
	var next_positions = []
	next_positions.resize(grid.size())
	next_positions.fill(Vector2.ZERO)
	for a in p[4]:
		if not a is Array or a.size()!=11:
			return
		for v in a:
			if typeof(v)!=TYPE_FLOAT:
				return
		var i = grid.find(int(a[0]))
		if i<0:
			return
		var r = race.racers[i]
		next_positions[i] = Vector2(a[1],a[2])
		if targets.is_empty() or p[0]=="finish":
			r.distance = a[1]
			r.x = a[2]
		r.speed = a[3]
		r.angle = a[4]
		r.slide = a[5]
		r.charge = a[6]
		r.boost = a[7]
		r.lap = int(a[8])
		r.place = clampi(int(a[9]),1,grid.size())
		r.finished = a[10]
		r.model.transform = game.track.pose(r.distance,r.x)
	targets = next_positions
	if p[0]=="finish":
		race.order.sort_custom(func(a,b):return a.place<b.place)
		game.results()
