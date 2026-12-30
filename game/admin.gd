extends RefCounted

const ITEMS = preload("res://race.gd").ITEMS
const Cast = preload("res://cast.gd")
const Profile = preload("res://profile.gd")
var face_path = "user://stock_faces.cfg"
var faces = {}
var crop
var preview
var framing = {}
const SOURCES = preload("res://portrait_sources.png")
const Vehicles = preload("res://vehicles.gd")
const Circuit = preload("res://circuit.gd")
var tracks = []
var vehicles = []
var drivers = []
var page = ITEMS

func _init():
	for id in Circuit.ACTIVE:
		tracks.append(Circuit.NAMES[id])
	for id in range(1,Vehicles.MODELS.size()):
		vehicles.append(Vehicles.title(id))
	for i in Cast.COUNT:
		drivers.append(Cast.key(i))
const LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 +-!'"
const LIMIT = 16
var path = ProjectSettings.globalize_path("res://powerups.json") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("powerups.json")
var names = {}
var draft = {}
var active = false
const ROWS = 10
var first = 0
var row = 0:
	set(value):
		row = value
		first = clampi(first,maxi(0,mini(row,page.size()-1)-ROWS+1),mini(row,maxi(0,page.size()-ROWS)))
var editing = false
var buffer = ""
var caret = 0
var replace_all = false
var status = ""

func load_names():
	var source = path if FileAccess.file_exists(path) else "res://powerups.json"
	var data = JSON.parse_string(FileAccess.get_file_as_string(source))
	for id in ITEMS+drivers+vehicles+tracks:
		names[id] = id
		if data is Dictionary and data.get(id) is String:
			var value = data[id].strip_edges().to_upper()
			var valid = not value.is_empty() and value.length()<=(12 if id in drivers else (20 if id in vehicles or id in tracks else LIMIT))
			for ch in value:
				if not LETTERS.contains(ch):
					valid = false
			if valid:
				names[id] = id if value==id.to_upper() else value

func track_name(id):
	return display(Circuit.NAMES[id])

func vehicle_name(id):
	return display(Vehicles.title(id))

func display(id):
	return names.get(id,id)

func open():
	active = true
	page = ITEMS
	editing = false
	row = 0
	status = ""
	draft = names.duplicate()

func save():
	var tmp = path+".tmp"
	var file = FileAccess.open(tmp,FileAccess.WRITE)
	status = "SAVE FAILED   CHECK FOLDER PERMISSIONS"
	if not file:
		return
	file.store_string(JSON.stringify(draft,"\t",false)+"\n")
	file.flush()
	var ok = file.get_error()==OK
	file.close()
	if not ok or DirAccess.rename_absolute(tmp,path)!=OK:
		DirAccess.remove_absolute(tmp)
		return
	names = draft.duplicate()
	status = "SAVED TO POWERUPS.JSON"

func finish_edit():
	if buffer.length()>12 and page==drivers:
		status = "DRIVER NAME LIMIT IS 12"
		return false
	if buffer.strip_edges().is_empty():
		status = "ENTER A NAME"
		return false
	draft[page[row]] = buffer.strip_edges()
	editing = false
	return true

func handle(event,action):
	if not editing and event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			row = clampi(row+(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),0,page.size()-1)
			return
	var limit = 20 if page==vehicles or page==tracks else LIMIT
	var key = event is InputEventKey and event.pressed
	var pad = event is InputEventJoypadButton and event.pressed
	if not key and not pad and not action:
		return
	status = ""
	if (key and event.ctrl_pressed and event.keycode==KEY_S) or (pad and event.button_index==JOY_BUTTON_START):
		if not editing or finish_edit():
			save()
		return
	if editing:
		if key:
			var ch = String.chr(event.unicode).to_upper() if event.unicode>0 else ""
			if ch.length()==1 and LETTERS.contains(ch):
				if replace_all:
					buffer = ""
					caret = 0
					replace_all = false
				if buffer.length()<limit:
					buffer = buffer.insert(caret,ch)
					caret += 1
				return
		var erase = (key and event.keycode==KEY_BACKSPACE) or (pad and event.button_index==JOY_BUTTON_X)
		if replace_all and erase:
			replace_all = false
			buffer = ""
			caret = 0
			return
		if action or erase:
			replace_all = false
		if erase:
			if caret>0:
				caret -= 1
				buffer = buffer.erase(caret,1)
			return
		match action:
			"back": editing = false
			"accept": finish_edit()
			"left": caret = maxi(0,caret-1)
			"right": caret = mini(mini(buffer.length(),limit-1),caret+1)
			"up","down":
				if caret==buffer.length():
					if caret==limit:
						caret -= 1
					else:
						buffer += " "
				var i = LETTERS.find(buffer[caret])
				buffer[caret] = LETTERS[wrapi(i+(1 if action=="up" else -1),0,LETTERS.length())]
		return
	match action:
		"left","right":
			var pages = [ITEMS,drivers,vehicles,tracks]
			page = pages[wrapi(pages.find(page)+(1 if action=="right" else -1),0,pages.size())]
			row = 0
		"back": active = false
		"up","down": row = wrapi(row+(1 if action=="down" else -1),0,page.size()+2)
		"accept":
			if row==page.size():
				save()
			elif row==page.size()+1:
				for id in page:
					draft[id] = id
				status = "DEFAULTS RESTORED   SAVE TO KEEP"
			else:
				editing = true
				replace_all = true
				buffer = draft[page[row]].to_upper()
				caret = 0

func load_faces():
	faces.clear()
	framing.clear()
	var cfg = ConfigFile.new()
	if cfg.load(face_path)!=OK:
		return
	for i in Cast.COUNT:
		var frame = cfg.get_value("framing",drivers[i],{})
		if frame is Dictionary and frame.get("png") is String and frame.get("zoom") is float and frame.get("center") is Vector2:
			framing[i] = frame
		var pixels = cfg.get_value("faces",drivers[i],PackedByteArray())
		if pixels is PackedByteArray and pixels.size()==48*54*4:
			faces[i] = ImageTexture.create_from_image(Image.create_from_data(48,54,false,Image.FORMAT_RGBA8,pixels))

func on_driver():
	return active and not editing and page==drivers and row<drivers.size()

func adjust_face(game):
	var candidate = Profile.new()
	if framing.has(row):
		var frame = framing[row]
		candidate.photo = Image.new()
		if candidate.photo.load_png_from_buffer(Marshalls.base64_to_raw(frame.png))!=OK:
			status = "IMAGE UNREADABLE   P TO REPLACE"
			return
		candidate.zoom = frame.zoom
		candidate.center = frame.center
	elif faces.has(row):
		candidate.photo = faces[row].get_image()
	else:
		var sheet = SOURCES.get_image()
		if not sheet:
			status = "IMAGE UNAVAILABLE"
			return
		candidate.photo = sheet.get_region(Rect2i(row%4*144,row/4*162,144,162))
		candidate.zoom = {0:1.34,12:1.33,13:1.32,14:1.27,15:1.19}.get(row,1.5)
		candidate.center = Vector2(0.5,{0:0.49,12:0.485,13:0.565,15:0.505}.get(row,0.5))
	candidate.render()
	begin_crop(game,candidate)

func begin_crop(game,candidate):
	status = ""
	crop = candidate
	if preview:
		preview.queue_free()
	preview = Cast.portrait_view(game,row,crop.portrait)

func end_crop():
	preview.queue_free()
	preview = null
	crop = null

func import_face(game,file):
	if not on_driver():
		return
	var candidate = Profile.new()
	status = candidate.import_file(file)
	if status.is_empty():
		begin_crop(game,candidate)

func save_face(game):
	# Capture the final pixels without reading back a pending GPU texture update.
	var texture = ImageTexture.create_from_image(crop.render()) if crop else null
	var updated = faces.duplicate()
	var frames = framing.duplicate()
	if texture:
		updated[row] = texture
		frames[row] = {"png":Marshalls.raw_to_base64(crop.photo.save_png_to_buffer()),"zoom":crop.zoom,"center":crop.center}
	else:
		updated.erase(row)
		frames.erase(row)
	var cfg = ConfigFile.new()
	for i in updated:
		if frames.has(i):
			cfg.set_value("framing",drivers[i],frames[i])
		cfg.set_value("faces",drivers[i],updated[i].get_image().get_data())
	var temp = face_path+".tmp"
	if cfg.save(temp)!=OK or DirAccess.rename_absolute(temp,face_path)!=OK:
		status = "FACE SAVE FAILED"
		return
	if crop:
		end_crop()
	framing = frames
	faces = updated
	status = "FACE SAVED" if texture else "ORIGINAL FACE RESTORED"
	if is_instance_valid(game.display_kart):
		game.showcase()
	if game.lan.playing:
		if game.stock[0]==row and not game.profiles[0].custom:
			game.lan.portrait_changed = true
		status += "   APPLIES NEXT RACE"
	elif game.lan.joined and game.stock[0]==row and not game.profiles[0].custom:
		game.lan.update_choice(true)
	elif is_instance_valid(game.race):
		for racer in game.race.racers:
			var kart = racer.model
			if kart.stock!=row or (racer.slot<game.humans and game.profiles[racer.slot].custom):
				continue
			var old = kart.driver
			kart.driver = Cast.model(kart.shell,row,false,texture)
			kart.driver.transform = old.transform
			old.queue_free()

func face_input(game,event,action):
	if not on_driver():
		return false
	var key = event.keycode if event is InputEventKey and event.pressed else KEY_NONE
	var pad = event.button_index if event is InputEventJoypadButton and event.pressed else -1
	if not crop:
		if key==KEY_F or pad==JOY_BUTTON_RIGHT_SHOULDER:
			adjust_face(game)
		elif key==KEY_P or pad==JOY_BUTTON_X:
			game.creator.picking = true
			game.creator.picker.popup_centered_ratio(0.78)
		elif key==KEY_DELETE or pad==JOY_BUTTON_BACK:
			save_face(game)
		else:
			return false
		return true
	var wheel = event.button_index if event is InputEventMouseButton and event.pressed else 0
	if key in [KEY_EQUAL,KEY_PLUS,KEY_KP_ADD] or pad==JOY_BUTTON_RIGHT_SHOULDER or wheel==MOUSE_BUTTON_WHEEL_UP:
		crop.magnify(0.1)
	elif key in [KEY_MINUS,KEY_KP_SUBTRACT] or pad==JOY_BUTTON_LEFT_SHOULDER or wheel==MOUSE_BUTTON_WHEEL_DOWN:
		crop.magnify(-0.1)
	elif key==KEY_R or pad==JOY_BUTTON_X:
		crop.rotate(1)
	elif event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
		crop.pan(event.relative/Vector2(336,378))
	else:
		match action:
			"left": crop.pan(Vector2.LEFT*0.04)
			"right": crop.pan(Vector2.RIGHT*0.04)
			"up": crop.pan(Vector2.UP*0.04)
			"down": crop.pan(Vector2.DOWN*0.04)
			"back": end_crop()
			"accept": save_face(game)
	return true
