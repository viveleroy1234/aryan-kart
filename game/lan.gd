extends Node

# Unconnected games advertise only their public driver tag. The host
# distributes avatar pixels over ENet only after accepting an invitation.
const Profile = preload("res://profile.gd")
const Kart = preload("res://kart.gd")
const PORT = 42864
const FIUME_REVISION = 2
# Keep discovery independent of cosmetic releases. Older games require their exact tag.
const VERSIONS = ["AKLAN10-11","AKLAN9-11","AKLAN8-11","AKLAN7-11","AKLAN6-11","AKLAN5-11"]
const Motion = preload("res://lan_motion.gd")
const MAX_PLAYERS = 10
const EMPTY = {"gas":0.0,"brake":0.0,"steer":0.0,"drift":false,"jump":false,"look":false,"reset":false,"fire":false}
var game
var socket = PacketPeerUDP.new()
var port := 0
var tag = "%08x"%randi()
var peers = {}
var invites = {}
var sent = {}
var net
var web
var browser_id = 0
var browser_name = ""
var advertised = []
var host := false
var joined := false
var waiting_host := false
var playing := false
var join_key = ""
var self_id := 1
var members = {}
var grid = []
var inputs = {}
var loaded = {}
var dropped = {}
var ready_flags = {}
var message = ""
var next_beacon := 0.0
var next_housekeeping := 0.0
var beacon_index := 0
var deadline := 0.0
var saved = []
var motion = Motion.new()
var round_id := 0
var enabled := true
var diagnostics := false
var stats_lines = []
var last_stats := 0
var last_render := 0
var frame_peak := 0
var last_count := 0

func _ready():
	if not enabled:
		return
	if OS.has_feature("web"):
		web = JavaScriptBridge.get_interface("Party")
		if web:
			web.connectServer()
		else:
			message = "Browser lobby service unavailable"
		return
	for p in range(PORT,PORT+4):
		if socket.bind(p,"0.0.0.0")==OK:
			port = p
			socket.set_broadcast_enabled(true)
			break
	if not port:
		message = "LAN port unavailable"

func _exit_tree():
	if net and not web:
		net.close()
	socket.close()

func public_name():
	var nick = browser_name if browser_name else game.seat_name(0)
	return (nick if nick else Kart.NAMES[game.paint[0]])+" "+tag.right(4).to_upper()

func clean(value):
	var out = ""
	for ch in str(value).left(17).to_upper():
		if "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -.'".contains(ch):
			out += ch
	return out if out else "DRIVER"

func send_udp(ip,p,kind,data,protocol):
	socket.set_dest_address(ip,p)
	socket.put_packet(("|".join([protocol,tag,kind,public_name(),str(game.paint[0]),data])).to_utf8_buffer())

func contact(peer,kind,data):
	if web:
		web.command(kind,peer.id,data)
		return
	send_udp(peer.ip,peer.port,kind,data,peer.protocol)

func available():
	return game.state in ["home","lan","setup","select","guide"] and not net

func discover():
	var now = game.t
	if now>=next_beacon:
		# Spread compatibility beacons over time. Even busy games refresh
		# every supported port/version pair before the five-second expiry.
		var p = PORT+beacon_index%4
		var protocol = VERSIONS[beacon_index/4]
		beacon_index = (beacon_index+1)%(4*VERSIONS.size())
		next_beacon = now+(0.125 if playing else 0.055)
		var status = "free" if available() else "busy"
		send_udp("255.255.255.255",p,"hello",status,protocol)
		if p!=port:
			send_udp("127.0.0.1",p,"hello",status,protocol)
	if now>=next_housekeeping:
		next_housekeeping = now+1.25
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
				contact(peers[id],"invite",sent[id].key)
	for _i in mini(64,socket.get_available_packet_count()):
		var raw = socket.get_packet()
		var ip = socket.get_packet_ip()
		var p = socket.get_packet_port()
		if raw.size()>128 or p<PORT or p>=PORT+4:
			continue
		var a = raw.get_string_from_utf8().split("|")
		if a.size()!=6 or a[0] not in VERSIONS or a[1]==tag or a[1].length()!=8:
			continue
		var id = a[1]
		if a[2]=="hello":
			if peers.has(id) and peers[id].ip=="127.0.0.1" and ip!="127.0.0.1":
				continue
			peers[id] = {"protocol":a[0],"ip":ip,"port":p,"name":clean(a[3]),"paint":clampi(int(a[4]),0,7),"free":a[5]=="free","until":now+5}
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
	var portrait = profile.portrait if profile.custom else game.admin.faces.get(game.stock[0])
	return {"name":public_name(),"tag":tag,"paint":game.paint[0],"custom":profile.custom,
		"vehicle":game.vehicles[0],"stock":game.stock[0],"extended":true,"room_delta":1,"capacity":MAX_PLAYERS,"drive_window":1,"courses":game.Circuit.ACTIVE.max()+1,"hyperborea":1,"beach":1,"mall":1,"warsaw":1,"fiume":FIUME_REVISION,
		"hair":profile.hair,"tint":profile.tint,"skin":profile.skin,
		"face":Marshalls.raw_to_base64(portrait.get_image().get_data()) if portrait else ""}

func decode_avatar(a):
	if not a is Dictionary:
		return null
	if a.get("vehicle")==0:
		a.vehicle = 1
	if not a.has("stock"):
		a.stock = 0
	if not Kart.Vehicles.valid(a.get("vehicle")):
		return null
	a.vehicle = int(a.vehicle)
	if not a is Dictionary or not a.get("face") is String or not a.get("name") is String:
		return null
	for key in ["paint","hair","tint","skin","stock"]:
		if typeof(a.get(key)) not in [TYPE_FLOAT,TYPE_INT]:
			return null
	var profile = Profile.new()
	profile.stock = clampi(int(a.stock),0,Kart.Cast.COUNT-1)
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
	game.sound.select_music(false)
	game.cursor = 0
	game.showcase()

func begin_host():
	net = web if web else ENetMultiplayerPeer.new()
	if not web and net.create_server(port+10,MAX_PLAYERS-1)!=OK:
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
	if not web:
		net.peer_connected.connect(configure_link)
		net.peer_disconnected.connect(disconnected)
	return true

func room_limit():
	for member in members.values():
		if member.get("capacity",8)!=MAX_PLAYERS:
			return 8
	return MAX_PLAYERS

func invite(id):
	if members.size()>=room_limit():
		message = "Lobby full"
		return
	if not peers.has(id) or (not host and not begin_host()):
		return
	var peer = peers[id]
	sent[id] = {"key":"%08x%08x"%[randi(),randi()],"until":game.t+25,"protocol":peer.protocol}
	contact(peer,"invite",sent[id].key)
	message = "Invited "+peer.name
	game.cursor = 0

func accept(id):
	if not peers.has(id) or not invites.has(id) or net:
		return
	var peer = peers[id]
	join_key = invites[id].key
	invites.clear()
	if web:
		net = web
		self_id = browser_id
		web.command("accept",peer.id,join_key)
		deadline = game.t+12
		message = "Joining..."
		game.cursor = 0
		return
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

# Large reliable portrait transfers and synchronous track loads temporarily
# inflate ENet's RTT. Do not let their ACKs throttle the next race to zero.
func configure_link(id, racing := false):
	var peer = net.get_peer(id)
	if peer:
		peer.throttle_configure(1500,8,1 if racing else 0)
		peer.ping_interval(250 if racing else 500)

func configure_links(racing: bool):
	if web:
		return
	for id in grid:
		if id!=self_id and (host or id==1):
			configure_link(id,racing)

func connected(id):
	if id==1:
		configure_link(id)
	if id==1 and not host:
		self_id = net.get_unique_id()
		send(1,["join",join_key,avatar()])

func disconnected(id):
	if not host:
		deadline = -1
	elif members.has(id):
		var who = members[id].name
		if playing and members.size()-dropped.size()>2:
			# Never renumber slots or invalidate snapshots mid-race.
			dropped[id] = true
			loaded[id] = true
			inputs.erase(id)
			members[id].profile.nickname = "CPU "+who.left(12)
			broadcast(["cpu",id])
			return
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
		if web:
			web.leave()
		else:
			net.close()
	net = null
	host = false
	joined = false
	waiting_host = false
	deadline = 0
	members.clear()
	dropped.clear()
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

func send(id,packet):
	send_bytes(id,JSON.stringify(packet).to_utf8_buffer(),false)

func send_bytes(id,packet: PackedByteArray,fast: bool):
	if dropped.has(id):
		return
	if web and net:
		web.send(id,Marshalls.raw_to_base64(packet),fast)
		return
	if not net or net.get_connection_status()!=MultiplayerPeer.CONNECTION_CONNECTED:
		return
	net.set_target_peer(id)
	net.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED if fast else MultiplayerPeer.TRANSFER_MODE_RELIABLE
	net.transfer_channel = 0
	net.put_packet(packet)

func broadcast(packet):
	for id in members:
		if id!=1:
			send(id,packet)

func refresh_grid():
	grid = [self_id]
	for id in members:
		if id!=self_id:
			grid.append(id)
	for id in grid:
		members[id].profile = decode_avatar(members[id])
	if game.state=="lan":
		game.showcase()

func sync_room(settings_only := false):
	# A ready toggle or a lap change should cost a few bytes, not a full
	# set of 48x54 portraits multiplied by the number of guests.
	if settings_only and members.values().all(func(a):return a.get("room_delta")==1):
		var ready = []
		for id in members:
			if ready_flags.get(id,false):
				ready.append(id)
		broadcast(["settings",game.course,game.laps,ready])
		return
	refresh_grid()
	var rows = []
	for id in members:
		var a = members[id].duplicate()
		a.erase("profile")
		rows.append([id,a,ready_flags.get(id,false)])
	broadcast(["room",rows,game.course,game.laps])

func update_choice(driver: bool):
	if not joined:
		return
	var choice = avatar() if driver else game.vehicles[0]
	if host:
		apply_choice(1,choice)
	else:
		send(1,["choice",choice])

func apply_choice(id,choice):
	if choice is Dictionary:
		if choice.get("tag")!=members[id].tag or not decode_avatar(choice):
			return
		choice.legacy = members[id].get("legacy",false)
		members[id] = choice
		members[id].name = clean(choice.name)
	elif choice==0 or Kart.Vehicles.valid(choice):
		choice = maxi(1,int(choice))
		members[id].vehicle = int(choice)
	else:
		return
	ready_flags[id] = id==1
	if choice is Dictionary:
		sync_room()
	else:
		# Cycling vehicles should never resend portraits or rebuild the track.
		broadcast(["kart",id,int(choice)])

func handle(id,p):
	if not p is Array or p.is_empty():
		return
	if host:
		if not members.has(id):
			if playing or members.size()>=room_limit() or p.size()!=3 or p[0]!="join" or not p[2] is Dictionary:
				return
			var key = p[2].get("tag")
			if web and key!=str(id):
				return
			if not key is String or not sent.has(key) or sent[key].key!=p[1] or sent[key].until<game.t:
				return
			var profile = decode_avatar(p[2])
			if not profile or (members.size()>=8 and p[2].get("capacity",8)!=MAX_PLAYERS):
				return
			if game.course==game.Circuit.BEACH and p[2].get("beach")!=1:
				game.course = game.Circuit.PRISON
			elif game.course==game.Circuit.MALL and p[2].get("mall")!=1:
				game.course = game.Circuit.PRISON
			elif game.course==game.Circuit.WARSAW and p[2].get("warsaw")!=1:
				game.course = game.Circuit.PRISON
			elif game.course==game.Circuit.HYPERBOREA and p[2].get("hyperborea")!=1:
				game.course = game.Circuit.PRISON
			elif sent[key].protocol!="AKLAN10-11" and not p[2].has("courses") and game.course>=17:
				game.course = game.Circuit.PRISON
			p[2].legacy = not p[2].get("extended",false) and sent[key].protocol in ["AKLAN5-11","AKLAN6-11"]
			sent.erase(key)
			members[id] = p[2]
			members[id].name = profile.nickname
			ready_flags[id] = false
			message = profile.nickname+" joined"
			sync_room()
		elif p[0]=="choice" and not playing and p.size()==2:
			apply_choice(id,p[1])
		elif p[0]=="ready" and not playing:
			# New clients send the desired state so repeated inputs before the
			# room update cannot accidentally toggle back to WAIT. Old clients still work.
			if p.size()==2 and p[1] is bool:
				ready_flags[id] = p[1]
			elif p.size()==1:
				ready_flags[id] = not ready_flags[id]
			else:
				return
			sync_room(true)
		elif p[0]=="loaded" and playing and p.size()==2 and p[1]==round_id:
			loaded[id] = true
		return
	if id!=1:
		return
	match p[0]:
		"settings":
			if not playing and joined and p.size()==4 and p[1] is float and p[2] is float and p[3] is Array and game.courses.has(int(p[1])):
				var changed = game.course!=int(p[1]) or game.laps!=int(p[2])
				game.course = int(p[1])
				game.laps = clampi(int(p[2]),1,5)
				for uid in members:
					ready_flags[uid] = p[3].has(float(uid))
				if changed:
					message = "New race settings - ready up again"
					if game.state=="lan":
						game.showcase()
		"cpu":
			if playing and p.size()==2 and p[1] is float and members.has(int(p[1])):
				var member = members[int(p[1])]
				member.profile.nickname = "CPU "+member.name.left(12)
		"pulse":
			if playing and p.size()==4 and p[1]==round_id and typeof(p[2])==TYPE_FLOAT and typeof(p[3])==TYPE_FLOAT and is_finite(p[2]) and absf(p[3])<=10:
				game.race.show_pulse(p[2],p[3])
		"kart":
			if not playing and p.size()==3 and typeof(p[1])==TYPE_FLOAT and members.has(int(p[1])) and (p[2]==0 or Kart.Vehicles.valid(p[2])):
				var who = int(p[1])
				members[who].vehicle = maxi(1,int(p[2]))
				ready_flags[who] = who==1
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
			if not game.courses.has(int(p[2])):
				leave("Track unavailable - check game versions")
				return
			game.course = int(p[2])
			game.laps = clampi(int(p[3]),1,5)
			refresh_grid()
			message = ""
		"start":
			if joined and not playing and p.size()==4 and typeof(p[1])==TYPE_FLOAT and typeof(p[2])==TYPE_FLOAT and typeof(p[3])==TYPE_BOOL:
				if game.course==game.Circuit.FIUME and members[1].get("fiume",0)!=FIUME_REVISION:
					leave("Fiume requires an updated host")
					return
				round_id = int(p[1])
				start_local()
				game.race.limit = clampf(p[2],31,43)
				game.race.assist = p[3]
				send(1,["loaded",round_id])
		"return":
			waiting_host = false
			if playing:
				end_local()
			message = "Choose your kart and ready up"

func sample_stats():
	var now = Time.get_ticks_msec()
	if last_render:
		frame_peak = maxi(frame_peak,now-last_render)
	last_render = now
	if now-last_stats<1000:
		return
	var count = motion.tick if host else motion.frames_used+motion.merged
	var rate = roundi(1000.0*(count-last_count)/maxi(1,now-last_stats))
	last_count = count
	last_stats = now
	var rtt = 0
	for id in grid:
		if id!=self_id and (host or id==1):
			var peer = net.get_peer(id)
			if peer:
				rtt = maxi(rtt,roundi(peer.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)))
	stats_lines = ["%s   %d FPS   PEAK %d MS"%["HOST" if host else "GUEST",Engine.get_frames_per_second(),frame_peak],
		"%s RTT %d MS   %s %d/S"%["MAX" if host else "NET",rtt,"TICKS" if host else "UPDATES",rate]]
	frame_peak = 0
	if host:
		stats_lines.append("RECOVERED %d   TRIMMED %d"%[motion.recovered_inputs,motion.skipped_inputs])
	else:
		var ms = 1000.0/Engine.physics_ticks_per_second
		stats_lines.append("MERGED %d"%motion.merged)
		stats_lines.append("BUFFER %d MS   JITTER %d MS"%[motion.playback.delay*ms,motion.jitter*ms])
		stats_lines.append("COAST %d   CORRECTION %.2f M"%[motion.playback.ahead_ticks,motion.correction.length()])

func _process(_dt):
	if not web and playing and diagnostics and net and motion and game.state=="race":
		sample_stats()
	if not port or not game:
		return
	discover()

# Drain ENet before the simulation samples input, even on a slow render frame.
func poll():
	if web:
		poll_browser()
		return
	if not net:
		return
	net.poll()
	if not host and (deadline<0 or (not joined and game.t>deadline) or net.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED):
		leave("Host disconnected")
		return
	# After a render stall ENet may deliver several complete snapshots together.
	# Only replay unacknowledged steering once, against the newest host state.
	var latest = PackedByteArray()
	for j in mini(96,net.get_available_packet_count()):
		var id = net.get_packet_peer()
		var packet = net.get_packet()
		if packet.is_empty():
			continue
		if packet[0]!=91: # Lobby messages are JSON arrays beginning with '['.
			if playing and game.state=="race":
				if not host and id==1 and packet[0]==Motion.FRAME and packet.size()>=Motion.HEADER and packet.decode_u32(1)==round_id:
					if not latest.is_empty():
						motion.merged += 1
					if latest.is_empty() or packet.decode_u32(5)>latest.decode_u32(5):
						latest = packet
				else:
					motion.receive(self,id,packet)
		elif packet.size()<=160000:
			handle(id,JSON.parse_string(packet.get_string_from_utf8()))
			if not net:
				break
	if not latest.is_empty() and playing and game.state=="race":
		motion.receive(self,1,latest)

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
	elif waiting_host:
		list.append(["Waiting for host","","wait"])
	elif joined:
		list.append(["Cancel ready" if ready_flags.get(self_id,false) else "Ready","","ready"])
	if not net or (host and grid.size()<room_limit()):
		for id in peers:
			if peers[id].free and not invites.has(id):
				list.append([("Resend " if sent.has(id) else "Invite ")+peers[id].name,id,"invite"])
	if not net or (joined and not waiting_host):
		list.append(["Pick driver","","pick"])
		list.append(["Kart",game.admin.vehicle_name(game.vehicles[0]),"kart"])
	list.append(["Sound","On" if game.sound.enabled else "Off","sound"])
	if game.course==game.Circuit.FIUME:
		list.append(["Fiume audio","Futurismo" if game.sound.futurismo else "English","mix"])
	list.append(["Leave lobby" if net else "Back","","exit"])
	return list

func pointer(pos: Vector2):
	var list = rows()
	var start = maxi(0,game.cursor-7)
	for i in range(start,mini(start+8,list.size())):
		if Rect2(65,172+(i-start)*53,540,42).has_point(pos):
			game.cursor = i
			if list[i][2] in ["track","laps","kart","mix"]:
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
	if row[2] in ["kart","pick"] and joined and not host and ready_flags.get(self_id,false):
		message = "Cancel ready to edit your driver or kart"
		return
	if row[2]=="sound":
		game.sound.enabled = not game.sound.enabled
		game.save_settings()
		return
	if row[2]=="mix":
		game.sound.futurismo = not game.sound.futurismo
		game.save_settings()
		return
	if row[2]=="kart":
		game.choose_vehicle(0,-1 if cmd=="left" else 1)
		update_choice(false)
		return
	if row[2] in ["track","laps"]:
		var delta = -1 if cmd=="left" else 1
		if row[2]=="track":
			var tracks = game.Circuit.ACTIVE.duplicate()
			for member in members.values():
				if member.get("hyperborea")!=1:
					tracks.erase(game.Circuit.HYPERBOREA)
				if member.get("beach")!=1:
					tracks.erase(game.Circuit.BEACH)
				if member.get("mall")!=1:
					tracks.erase(game.Circuit.MALL)
				if member.get("warsaw")!=1:
					tracks.erase(game.Circuit.WARSAW)
			game.course = tracks[wrapi(tracks.find(game.course)+delta,0,tracks.size())]
		else:
			game.laps = wrapi(game.laps+delta,1,6)
		for id in members:
			ready_flags[id] = id==1
		message = "Track or laps changed - ready up again"
		game.showcase()
		sync_room(true)
		return
	if cmd not in ["accept","pause"]:
		return
	match row[2]:
		"pick": game.selector.open(1)
		"invite": invite(row[1])
		"join": accept(row[1])
		"decline":
			var peer = peers[row[1]]
			contact(peer,"decline","")
			invites.erase(row[1])
		"ready":
			message = ""
			send(1,["ready",not ready_flags.get(self_id,false)])
		"start":
			if game.course==game.Circuit.FIUME:
				for player in members.values():
					if player.get("fiume",0)!=FIUME_REVISION or player.get("courses",0)<=game.Circuit.FIUME:
						message = "Fiume: update "+str(player.get("name","player")).left(20)
						return
			if grid.size()<2 or ready_flags.values().has(false):
				message = "Waiting for ready players"
			else:
				sent.clear()
				if web:
					web.command("lock",0,"")
				round_id += 1
				broadcast(["start",round_id,game.Race.SPEED[game.speed_class],game.assist])
				if not web:
					net.host.flush()
				start_local()

func start_local():
	playing = true
	last_stats = Time.get_ticks_msec()
	last_render = 0
	last_count = 0
	frame_peak = 0
	stats_lines.clear()
	loaded.clear()
	inputs.clear()
	motion = Motion.new()
	game.humans = 1
	game.mode = 3
	game.controls.single_to_p2 = false
	game.begin(false)
	deadline = game.t+30

var portrait_changed = false

func end_local():
	if net and joined:
		configure_links(false)
	playing = false
	motion = null
	game.sound.silence()
	if game.race:
		game.race.free()
		game.race = null
	game.mode = saved[2]
	game.humans = saved[3]
	open()
	if portrait_changed:
		portrait_changed = false
		update_choice(true)

func return_lobby():
	if not host:
		# The reliable finish has already arrived. Stay connected while the
		# host is viewing results, without accidentally leaving the room.
		end_local()
		ready_flags[self_id] = false
		message = "Waiting for host to choose the next race"
		waiting_host = true
		return
	broadcast(["return"])
	for uid in dropped:
		members.erase(uid)
		ready_flags.erase(uid)
	dropped.clear()
	# A departing guest may have been the lobby's preview driver.
	refresh_grid()
	end_local()
	for id in members:
		ready_flags[id] = id==1
	message = "Choose next track and laps"
	sync_room()

func command(slot):
	if slot==0:
		return game.controls.sample(0)
	var id = grid[slot]
	if not inputs.has(id) or game.t-inputs[id].time>0.85:
		return EMPTY
	var cmd = inputs[id]
	if game.t-cmd.time>0.18:
		# Preserve momentum on packet loss without holding a turn into a wall.
		var coast = EMPTY.duplicate()
		coast.gas = cmd.gas
		coast.drift = cmd.drift
		coast.jump = cmd.jump
		return coast
	# Consume a press once even when several steering packets arrive together.
	cmd.fire = cmd.press!=motion.fired.get(id,0)
	motion.fired[id] = cmd.press
	return cmd

func physics(dt):
	if host:
		if loaded.size()<grid.size()-1:
			if game.t>deadline:
				return_lobby()
				message = "Loading timed out"
			return
		motion.consume_inputs(self)
		game.race.tick(dt)
		motion.publish(self)
		if game.race.ended:
			game.results()
	else:
		motion.advance(self,dt)
	# Re-enable congestion response once loading acknowledgements have drained.
	if motion.tick==90:
		configure_links(true)
	# Submit this tick now instead of waiting for the next poll.
	if not web:
		net.host.flush()

# Browser peer IDs are assigned by the relay. The race protocol always
# numbers its host 1, regardless of which browser created the room.
func poll_browser():
	var raw = web.drain()
	if raw:
		for event in JSON.parse_string(raw):
			var id = int(event[1]) if event.size()>1 and event[1] is float else 0
			var key = str(id)
			match event[0]:
				"id":
					browser_id = id
					tag = key
					advertised = []
					message = ""
				"offline":
					browser_id = 0
					peers.clear()
					leave("Reconnecting to lobby...")
				"peers":
					peers.clear()
					for row in event[1]:
						var uid = int(row[0])
						if uid!=browser_id:
							peers[str(uid)] = {"id":uid,"name":clean(row[1]),"paint":int(row[2]),"free":row[3],"protocol":VERSIONS[0]}
				"invite":
					if available():
						invites[key] = {"key":event[2],"until":game.t+25}
						game.sound.fx("item")
						if game.state=="lan":
							game.cursor = 0
				"decline":
					sent.erase(key)
					message = "Invite declined"
				"joined":
					if net and not host:
						send(1,["join",join_key,avatar()])
				"rejected":
					leave("Lobby full or invitation expired")
				"left":
					if net:
						disconnected(id)
				"data":
					if not net:
						continue
					var bytes = Marshalls.base64_to_raw(event[2])
					if bytes.is_empty():
						continue
					if bytes[0]==91:
						handle(id,JSON.parse_string(bytes.get_string_from_utf8()))
					elif playing and game.state=="race":
						motion.receive(self,id,bytes)
	if net and not host and (deadline<0 or (not joined and game.t>deadline)):
		leave("Host disconnected")
	if browser_id==0:
		return
	var current = [public_name(),game.paint[0],not available()]
	if current!=advertised:
		web.hello(current[0],current[1],current[2])
		advertised = current
	for pending in [invites,sent]:
		for id in pending.keys():
			if pending[id].until<game.t or (not peers.has(id) and not joined):
				pending.erase(id)
