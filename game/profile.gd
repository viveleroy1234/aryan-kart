extends RefCounted

var stock := 0
var pool_index := -1
var kart_color := 0
const HAIR = ["Crop","Quiff","Spikes","Buns","Bald"]
const TINTS = ["Black","Brown","Blond","Auburn","Silver","Pink","Blue"]
const HAIR_COLORS = [Color("27202a"),Color("743e25"),Color("f2bb51"),Color("b74323"),Color("dddfe9"),Color("ff73b7"),Color("334fde")]
const SKIN = [Color("ffdfc3"),Color("ffc299"),Color("d8945d"),Color("b86b40"),Color("844632"),Color("542d24")]
const SIZE = Vector2i(48,54)
const STORAGE = "user://drivers.cfg"
var nickname := ""
var custom := false
var hair := 0
var tint := 1
var skin := 1
var photo: Image
var portrait: ImageTexture
var zoom := 1.0
var center := Vector2(0.5,0.5)

func copy():
	var draft = get_script().new()
	draft.pool_index = pool_index
	draft.kart_color = kart_color
	draft.nickname = nickname
	draft.custom = custom
	draft.hair = hair
	draft.tint = tint
	draft.skin = skin
	if photo:
		draft.photo = photo.duplicate()
		draft.center = center
		draft.zoom = zoom
		draft.render()
	return draft

func clear():
	photo = null
	portrait = null
	zoom = 1.0
	center = Vector2(0.5,0.5)

func import_file(path: String) -> String:
	var file = FileAccess.open(path,FileAccess.READ)
	if not file:
		return "Cannot open that file"
	if file.get_length()>32*1024*1024:
		return "Choose an image under 32 MB"
	var bytes = file.get_buffer(file.get_length())
	var image = Image.new()
	var result = ERR_FILE_UNRECOGNIZED
	match path.get_extension().to_lower():
		"png": result = image.load_png_from_buffer(bytes)
		"jpg","jpeg": result = image.load_jpg_from_buffer(bytes)
		"webp": result = image.load_webp_from_buffer(bytes)
		_: return "Choose PNG / JPG / WEBP"
	if result!=OK or image.is_empty() or mini(image.get_width(),image.get_height())<2:
		return "Image unreadable. Try another file"
	image.convert(Image.FORMAT_RGBA8)
	var dims = image.get_size()
	if maxi(dims.x,dims.y)>1024:
		var factor = 1024.0/maxi(dims.x,dims.y)
		image.resize(maxi(2,roundi(dims.x*factor)),maxi(2,roundi(dims.y*factor)),Image.INTERPOLATE_LANCZOS)
	clear()
	photo = image
	custom = true
	render()
	return ""

func crop_size() -> Vector2:
	var dims = Vector2(photo.get_size())
	var fit = minf(dims.x/SIZE.x,dims.y/SIZE.y)
	return Vector2(SIZE)*fit/zoom

func pan(movement: Vector2):
	if photo:
		center -= movement*crop_size()/Vector2(photo.get_size())
		render()

func magnify(delta: float):
	if photo:
		zoom = clampf(zoom+delta,1.0,12.0)
		render()

func rotate(direction: int):
	if photo:
		photo.rotate_90(CLOCKWISE if direction>0 else COUNTERCLOCKWISE)
		center = Vector2(0.5,0.5)
		render()

func render():
	var dims = Vector2(photo.get_size())
	var size = crop_size()
	var margin = size*0.5/dims
	center = center.clamp(margin,Vector2.ONE-margin)
	var from = Vector2i((center*dims-size*0.5).round())
	var extent = Vector2i(size.round()).max(Vector2i.ONE)
	from = from.clamp(Vector2i.ZERO,photo.get_size()-extent)
	var face = photo.get_region(Rect2i(from,extent))
	face.resize(SIZE.x,SIZE.y,Image.INTERPOLATE_LANCZOS)
	for y in SIZE.y:
		for x in SIZE.x:
			var p = (Vector2(x,y)+Vector2(0.5,0.5))/Vector2(SIZE)-Vector2(0.5,0.5)
			if p.length_squared()>0.25:
				face.set_pixel(x,y,Color.TRANSPARENT)
			else:
				var c = face.get_pixel(x,y)
				face.set_pixel(x,y,Color(roundf(c.r*31)/31,roundf(c.g*31)/31,roundf(c.b*31)/31,c.a))
	if portrait:
		portrait.update(face)
	else:
		portrait = ImageTexture.create_from_image(face)
	return face

static func load_all(path := STORAGE, pool := []) -> Array:
	var cfg = ConfigFile.new()
	cfg.load(path)
	pool.clear()
	var legacy = not cfg.has_section("roster")
	var seats = [-1,-1] if legacy else cfg.get_value("roster","active",[-1,-1])
	for i in (2 if legacy else cfg.get_value("roster","count",0)):
		var profile = new()
		var key = "P%d"%(i+1) if legacy else "Driver%d"%i
		profile.kart_color = clampi(cfg.get_value(key,"kart_color",i%8),0,7)
		profile.nickname = str(cfg.get_value(key,"nickname","")).left(12)
		profile.custom = cfg.get_value(key,"custom",false)
		profile.hair = clampi(cfg.get_value(key,"hair",0),0,HAIR.size()-1)
		profile.tint = clampi(cfg.get_value(key,"tint",1),0,TINTS.size()-1)
		profile.skin = clampi(cfg.get_value(key,"skin",1),0,SKIN.size()-1)
		var data = cfg.get_value(key,"image","")
		if not data.is_empty():
			var image = Image.new()
			if image.load_png_from_buffer(Marshalls.base64_to_raw(data))==OK:
				profile.photo = image
				profile.center = cfg.get_value(key,"center",Vector2(0.5,0.5))
				profile.zoom = clampf(cfg.get_value(key,"zoom",1.0),1.0,12.0)
				profile.render()
		if profile.custom:
			profile.pool_index = pool.size()
			if legacy:
				seats[i] = pool.size()
			pool.append(profile)
	var profiles = []
	for index in seats:
		profiles.append(pool[index] if index>=0 and index<pool.size() else new())
	return profiles

static func save_all(profiles: Array,path: String,pool: Array) -> Error:
	var cfg = ConfigFile.new()
	cfg.set_value("roster","count",pool.size())
	cfg.set_value("roster","active",[profiles[0].pool_index,profiles[1].pool_index])
	for i in pool.size():
		var profile = pool[i]
		var key = "Driver%d"%i
		for prop in ["kart_color","nickname","custom","hair","tint","skin"]:
			cfg.set_value(key,prop,profile.get(prop))
		if profile.photo:
			cfg.set_value(key,"center",profile.center)
			cfg.set_value(key,"zoom",profile.zoom)
			cfg.set_value(key,"image",Marshalls.raw_to_base64(profile.photo.save_png_to_buffer()))
	var err = cfg.save(path+".tmp")
	if err!=OK:
		return err
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))
