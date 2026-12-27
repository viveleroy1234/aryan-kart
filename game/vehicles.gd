extends RefCounted

# Append only: these indices identify saved choices, LAN vehicles and records.
const MODELS = [
	null, # Classic
	preload("res://kubelwagen.gd"),
	preload("res://panzer.gd"),
	preload("res://mercedes.gd"),
	preload("res://motorcycle.gd"),
	preload("res://sidecar.gd"),
	preload("res://horse.gd"),
	preload("res://raptor.gd"),
	preload("res://bell.gd"),
	preload("res://gustav.gd"),
	preload("res://chariot.gd"),
]
const LABELS = ["Speed","Accel","Handling","Weight"]

static func valid(id):
	return typeof(id) in [TYPE_INT,TYPE_FLOAT] and id>=0 and id<MODELS.size() and int(id)==id

static func title(id: int):
	return MODELS[id].TITLE if id else "Classic"

static func stats(id: int) -> Vector4i:
	return MODELS[id].STATS if id else Vector4i(3,3,3,3)

static func dimensions(id: int) -> Vector2:
	return MODELS[id].SIZE if id else Vector2(2.28,3.02)
