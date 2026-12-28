extends Node

const Profile = preload("res://profile.gd")
const Kart = preload("res://kart.gd")
const ROW_START = 99
const PITCH = 35
const NAME_CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -.'"
var typing := false
var entry := ""
var game
var drafts = []
var edited = []
var colors = []
var seat := 0
var picker: FileDialog
var picking := false
var previous: String
var previous_row: int
var note := ""
var dragging := false
var saved_path = Profile.STORAGE
var active:
	get: return drafts[seat]

func _ready():
	picker = FileDialog.new()
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.use_native_dialog = false
	picker.exclusive = true
	picker.title = "Choose a face photo"
	picker.filters = PackedStringArray(["*.png,*.jpg,*.jpeg,*.webp ; Face photos"])
	picker.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	picker.file_selected.connect(select_image)
	picker.canceled.connect(func(): picking = false)
	add_child(picker)
	get_window().files_dropped.connect(files_dropped)

func open(player := 0, fresh := false):
	previous = game.state
	previous_row = game.cursor
	drafts = [game.profiles[0].copy(),game.profiles[1].copy()]
	colors = game.paint.duplicate()
	seat = player
	if fresh:
		drafts[seat] = Profile.new()
	edited = [false,false]
	edited[seat] = true
	active.custom = true
	note = ""
	game.state = "creator"
	game.cursor = 2
	game.screens[0].stretch_shrink = 2
	game.screens[0].position.x = 308
	game.showcase()

func close(save: bool):
	if save:
		var pool = game.pool.duplicate()
		for i in 2:
			var draft = drafts[i]
			if not edited[i] or not draft.custom:
				continue
			draft.kart_color = colors[i]
			if draft.pool_index<0:
				draft.pool_index = pool.size()
				pool.append(draft)
			else:
				pool[draft.pool_index] = draft
			if not draft.nickname:
				draft.nickname = "Driver %d"%(draft.pool_index+1)
		if Profile.save_all(drafts,saved_path,pool)!=OK:
			note = "Could not save. Check disk space"
			return
		game.pool = pool
		game.profiles = drafts
		game.paint = colors
		game.save_settings()
	drafts = []
	dragging = false
	game.state = previous
	game.cursor = previous_row
	game.screens[0].stretch_shrink = 3
	game.screens[0].position.x = 0
	if previous=="select" and save:
		game.selector.focus_current()
	game.showcase()

func files_dropped(files):
	if (game.state=="creator" or game.admin.active) and not picking and not files.is_empty():
		select_image(files[0])

func select_image(path: String):
	picking = false
	if game.admin.active:
		game.admin.import_face(game,path)
		return
	if game.state!="creator":
		return
	typing = false
	note = active.import_file(path)
	if note=="":
		game.cursor = 7
		game.showcase()

func rows():
	var on = active.photo!=null
	return [["Player","P%d"%(seat+1)],["Name",(entry+"_" if typing else (active.nickname if active.nickname else "Enter name"))],
		["Change photo" if on else "Choose photo"],["Kart color",Kart.NAMES[colors[seat]]],
		["Hair",Profile.HAIR[active.hair]],["Hair color",Profile.TINTS[active.tint]],
		["Skin tone",str(active.skin+1)],["Zoom","%d%%"%roundi(active.zoom*100) if on else "-"],
		["Face left/right","%d%%"%roundi((0.5-active.center.x)*100) if on else "-"],
		["Face up/down","%d%%"%roundi((0.5-active.center.y)*100) if on else "-"],
		["Rotate","90" if on else "-"],["Remove photo"],["Restore stock driver"],
		["Save as new driver"],["Save and return"]]

func name_input(event):
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_ESCAPE: typing = false
			KEY_ENTER,KEY_KP_ENTER: finish_name()
			KEY_BACKSPACE: entry = entry.left(maxi(0,entry.length()-1))
			_:
				if event.unicode>0 and entry.length()<12:
					var c = String.chr(event.unicode).to_upper()
					if NAME_CHARS.contains(c):
						entry += c
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index==JOY_BUTTON_B:
			typing = false
		elif event.button_index==JOY_BUTTON_A:
			finish_name()
	elif event is InputEventMouseButton and event.pressed:
		finish_name()
		pointer(event)

func finish_name():
	active.nickname = entry.strip_edges()
	if active.nickname:
		active.custom = true
	typing = false
	game.showcase()

func action(cmd):
	var direction = -1 if cmd=="left" else 1
	var confirm = cmd in ["accept","pause"]
	if cmd=="back":
		close(false)
		return
	note = ""
	if cmd in ["up","down"]:
		game.cursor = wrapi(game.cursor+(-1 if cmd=="up" else 1),0,rows().size())
		game.sound.fx("move")
		return
	game.sound.fx("accept" if confirm else "move")
	var field = rows()[game.cursor][0]
	match field:
		"Player":
			seat = 1-seat
			if not edited[seat]:
				active.custom = true
				edited[seat] = true
			game.showcase()
		"Name":
			if confirm:
				typing = true
				entry = active.nickname
		"Choose photo","Change photo":
			if confirm:
				picking = true
				picker.popup_centered_ratio(0.78)
		"Kart color":
			colors[seat] = wrapi(colors[seat]+direction,0,8)
			if colors[seat]==colors[1-seat]:
				colors[1-seat] = wrapi(colors[seat]-direction,0,8)
			game.showcase()
		"Hair","Hair color","Skin tone":
			active.custom = true
			match field:
				"Hair": active.hair = wrapi(active.hair+direction,0,Profile.HAIR.size())
				"Hair color": active.tint = wrapi(active.tint+direction,0,Profile.TINTS.size())
				"Skin tone": active.skin = wrapi(active.skin+direction,0,Profile.SKIN.size())
			game.showcase()
		"Restore stock driver":
			if confirm:
				drafts[seat] = Profile.new()
				game.showcase()
		"Save and return":
			if confirm:
				close(true)
		"Save as new driver":
			if confirm:
				active.pool_index = -1
				active.custom = true
				close(true)
		_:
			if not active.photo:
				note = "Choose a photo first"
				return
			match field:
				"Zoom": active.magnify(direction*0.1)
				"Face left/right","Face up/down":
					active.pan((Vector2.RIGHT if field=="Face left/right" else Vector2.DOWN)*direction*0.035)
					if active.zoom<=1.01:
						note = "Zoom in for more room to move"
				"Rotate": active.rotate(direction)
				"Remove photo":
					if confirm:
						active.clear()
						game.showcase()

func pointer(event):
	if event is InputEventMouseMotion and dragging:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			active.pan(event.relative/Vector2(305,340))
		else:
			dragging = false
		return
	if event is not InputEventMouseButton:
		return
	if not event.pressed:
		dragging = false
		return
	if event.position.x>580 and active.photo:
		match event.button_index:
			MOUSE_BUTTON_LEFT: dragging = true
			MOUSE_BUTTON_WHEEL_UP: active.magnify(0.1)
			MOUSE_BUTTON_WHEEL_DOWN: active.magnify(-0.1)
		return
	if event.button_index==MOUSE_BUTTON_LEFT and Rect2(54,ROW_START,494,PITCH*rows().size()).has_point(event.position):
		game.cursor = int((event.position.y-ROW_START)/PITCH)
		if game.cursor!=1 and rows()[game.cursor].size()>1:
			action("left" if event.position.x<387 else "right")
		else:
			action("accept")
