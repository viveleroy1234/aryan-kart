extends RefCounted

# Append only: these indices identify saved choices, LAN vehicles and records.
const MODELS = [
	null, # Retired ID. Keep saved vehicles and time records stable.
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
	preload("res://tiger.gd"),
	preload("res://bicycle.gd"),
]
const LABELS = ["Speed","Accel","Handling","Weight"]

static func valid(id):
	return typeof(id) in [TYPE_INT,TYPE_FLOAT] and id>=1 and id<MODELS.size() and int(id)==id

static func inward(id: int) -> bool:
	return id in [4,6,7,12]

static func title(id: int):
	return MODELS[id].TITLE

static func stats(id: int) -> Vector4i:
	return MODELS[id].STATS

static func dimensions(id: int) -> Vector2:
	return MODELS[id].SIZE
