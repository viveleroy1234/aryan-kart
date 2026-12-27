extends RefCounted

const ITEMS = preload("res://race.gd").ITEMS
const LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -!'"
const LIMIT = 16
var path = ProjectSettings.globalize_path("res://powerups.json") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("powerups.json")
var names = {}
var draft = {}
var active = false
var row = 0
var editing = false
var buffer = ""
var caret = 0
var replace_all = false
var status = ""

func load_names():
	var source = path if FileAccess.file_exists(path) else "res://powerups.json"
	var data = JSON.parse_string(FileAccess.get_file_as_string(source))
	for id in ITEMS:
		names[id] = id
		if data is Dictionary and data.get(id) is String:
			var value = data[id].strip_edges().to_upper()
			var valid = not value.is_empty() and value.length()<=LIMIT
			for ch in value:
				if not LETTERS.contains(ch):
					valid = false
			if valid:
				names[id] = value

func display(id):
	return names.get(id,id)

func open():
	active = true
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
	if buffer.strip_edges().is_empty():
		status = "ENTER A NAME"
		return false
	draft[ITEMS[row]] = buffer.strip_edges()
	editing = false
	return true

func handle(event,action):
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
				if buffer.length()<LIMIT:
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
			"right": caret = mini(mini(buffer.length(),LIMIT-1),caret+1)
			"up","down":
				if caret==buffer.length():
					if caret==LIMIT:
						caret -= 1
					else:
						buffer += " "
				var i = LETTERS.find(buffer[caret])
				buffer[caret] = LETTERS[wrapi(i+(1 if action=="up" else -1),0,LETTERS.length())]
		return
	match action:
		"back": active = false
		"up","down": row = wrapi(row+(1 if action=="down" else -1),0,ITEMS.size()+2)
		"accept":
			if row==ITEMS.size():
				save()
			elif row==ITEMS.size()+1:
				for id in ITEMS:
					draft[id] = id
				status = "DEFAULTS RESTORED   SAVE TO KEEP"
			else:
				editing = true
				replace_all = true
				buffer = draft[ITEMS[row]]
				caret = 0
