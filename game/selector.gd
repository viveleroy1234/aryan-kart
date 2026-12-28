extends RefCounted

const Profile = preload("res://profile.gd")
const Kart = preload("res://kart.gd")
const STOCK = Kart.Cast.COUNT
const PAGE = 12
const COLUMNS = 4
var game
var seat := 0
var previous := "home"
var deleting := false
var error := false

func open(players):
	previous = game.state
	game.humans = players
	game.state = "select"
	seat = 0
	focus_current()
	game.showcase()

func focus_current():
	var profile = game.profiles[seat]
	game.cursor = STOCK+profile.pool_index if profile.custom else game.stock[seat]
	deleting = false
	error = false

func count():
	return STOCK+1+game.pool.size()

func profile_at(index):
	return game.pool[index-STOCK] if index>=STOCK and index<count()-1 else null

func title(index):
	if index<STOCK:
		return game.stock_name(index)
	var profile = profile_at(index)
	if not profile:
		return "New driver"
	return profile.nickname if profile.nickname else "Driver %d"%(index-STOCK+1)

func color_at(index):
	if index<STOCK:
		return index%Kart.PAINT.size()
	var profile = profile_at(index)
	return profile.kart_color if profile else game.paint[seat]

func preview(kart):
	var index = game.cursor
	var profile = profile_at(index)
	if index==count()-1:
		profile = Profile.new()
		profile.custom = true
	if index<STOCK:
		kart.stock = index
		kart.driver = Kart.Cast.model(kart,index,true,game.admin.faces.get(index))
	else:
		kart.build(color_at(index),profile,game.vehicles[seat])

func move_to(index):
	game.cursor = wrapi(index,0,count())
	error = false
	game.sound.fx("move")
	game.showcase()

func pointer(pos):
	if deleting:
		return
	var offset = pos-Vector2(39,155)
	if offset.x<0 or offset.y<0 or offset.x>=600 or offset.y>=432:
		return
	var index = game.cursor/PAGE*PAGE+int(offset.y/144)*COLUMNS+int(offset.x/150)
	if index<count():
		move_to(index)
		action("accept")

func action(cmd):
	var index = game.cursor
	var selected = profile_at(index)
	if deleting:
		deleting = false
		if cmd in ["delete","accept"]:
			remove(index-STOCK)
		return
	match cmd:
		"left": move_to(index-1)
		"right": move_to(index+1)
		"up","down":
			var row = index/COLUMNS
			var rows = ceili(count()/float(COLUMNS))
			row = wrapi(row+(1 if cmd=="down" else -1),0,rows)
			move_to(mini(row*COLUMNS+index%COLUMNS,count()-1))
		"delete": deleting = selected!=null
		"back":
			if seat==1:
				seat = 0
				focus_current()
				game.showcase()
			elif previous=="lan":
				game.lan.open()
			elif previous=="home":
				game.home()
			else:
				game.setup(game.humans)
		"new": game.creator.open(seat,true)
		"accept","pause":
			if index==count()-1:
				game.creator.open(seat,true)
				return
			var other = 1-seat
			var color = color_at(index)
			if seat==1 and ((selected and game.profiles[0].pool_index==selected.pool_index) or (index<STOCK and game.stock[0]==index and not game.profiles[0].custom)):
				return
			var profiles = game.profiles.duplicate()
			if selected and profiles[other].pool_index==selected.pool_index:
				profiles[other] = Profile.new()
			profiles[seat] = selected if selected else Profile.new()
			if Profile.save_all(profiles,game.creator.saved_path,game.pool)!=OK:
				error = true
				return
			if color==game.paint[other]:
				if seat==1 and selected:
					color = game.paint[seat]
				else:
					game.paint[other] = game.paint[seat]
			if not selected:
				game.stock[seat] = index
			game.paint[seat] = color
			game.profiles = profiles
			game.save_settings()
			game.sound.fx("accept")
			if previous=="lan":
				game.lan.update_choice(true)
				game.lan.open()
			elif seat+1<game.humans:
				seat += 1
				focus_current()
				game.showcase()
			else:
				game.setup(game.humans)

func remove(index):
	var pool = game.pool.duplicate()
	pool.remove_at(index)
	var profiles = game.profiles.duplicate()
	for i in 2:
		if profiles[i].pool_index==index:
			profiles[i] = Profile.new()
		elif profiles[i].pool_index>=0:
			profiles[i] = game.pool[profiles[i].pool_index]
	for i in pool.size():
		pool[i].pool_index = i
	if Profile.save_all(profiles,game.creator.saved_path,pool)!=OK:
		for i in game.pool.size():
			game.pool[i].pool_index = i
		error = true
		return
	game.pool = pool
	game.profiles = profiles
	move_to(mini(game.cursor,count()-1))
