extends SceneTree
# Bake with godot --headless --path game --script ../tools/mall_paint.gd
# The RGB channels are paint weights. The wall shader chooses the spray cans.
const TEXT = [
	["#WOJNAINCELI"],
	["ODKLEJKA SAMIC","NIE ZNA GRANIC","#WOJNAINCELI"],
	["NIE SIMPIARSKA","NIE CWELOWSKA","WIELKA POLSKA INCELOWKSA","#WOJNAINCELI"],
	["FOIDS GET OUT"],
]
# Single-line marker lettering on a 32 x 48 grid.
const PEN = {
	"#":"M10 0L6 48 M27 0L22 48 M0 15H34 M-2 34H32",
	"A":"M-2 48L12 1L21 -1L35 48 M6 30L27 27",
	"C":"M32 6Q4 -9 1 21T33 43",
	"D":"M1 48L2 1Q33 -3 32 21Q33 44 1 48",
	"E":"M32 0L2 3L1 48L33 45 M3 25L24 21",
	"F":"M1 49L2 3L34 0 M2 25L26 21",
	"G":"M31 4Q2 -9 1 23T32 44L33 24L20 26",
	"I":"M5 0L4 48",
	"J":"M10 2L32 0L30 33Q26 57 0 42",
	"K":"M2 0L1 49 M32 -1L3 27L34 48",
	"L":"M2 -1L1 48L33 44",
	"M":"M0 49L2 0L18 26L34 0L36 48",
	"N":"M0 49L1 0L31 48L32 -2",
	"O":"M17 0Q35 -1 32 24T15 48T1 23Q2 1 17 0Z",
	"P":"M1 49L2 2Q33 -5 32 13Q31 27 3 30",
	"R":"M1 49L2 2Q33 -5 32 13Q31 25 8 26L35 48",
	"S":"M32 4Q11 -5 2 10Q-4 20 18 23T30 40Q21 54 0 43",
	"T":"M-2 3L35 0 M17 2L15 49",
	"U":"M1 0L2 36Q5 55 30 44L32 -1",
	"W":"M-1 0L4 47L20 26L33 48L40 0",
	"Z":"M-1 3L33 0L0 48L35 45"
}
var rng = RandomNumberGenerator.new()

func line_art(text,cy,h):
	var letters = ""
	var x = 0
	for ch in text:
		if ch!=" ":
			letters += '<path transform="translate(%d %d) rotate(%d 16 24)" d="%s"/>' % [
				x,rng.randi_range(-2,2),rng.randi_range(-6,6),PEN[ch]]
		x += {"I":24," ":30,"W":56,"M":52}.get(ch,48)
	var sx = minf(883.0/(x-16),h/41.0)
	var sy = h/73.0
	var art = '<g transform="translate(512 %f) scale(%f %f) skewX(-11) translate(%d -24)" fill="none" stroke-linejoin="round" stroke-linecap="round">' % [cy,sx,sy,-(x-16)/2]
	# Keyline, chunky offset shadow, dark edging and a two-tone face.
	for layer in [["#0000ff",30,3,4],["#100d1a",24,3,4],["#100d1a",21,0,0],
			["#00ff00",14,0,0],["#ff0000",10,0,-1],["#ffffa0",2,-2,-4]]:
		art += '<g stroke="%s" stroke-width="%d" transform="translate(%d %d)">%s</g>' % [layer[0],layer[1],layer[2],layer[3],letters]
	return art+"</g>"

func tile(lines):
	var art = ""
	for j in 94:
		var x = rng.randf_range(42,982)
		var y = rng.randf_range(49,199)
		var radius = rng.randf_range(1,6) if j%3 else rng.randf_range(16,39)
		art += '<circle cx="%d" cy="%d" r="%d" fill="#0000ff"/>' % [x,y,radius]
		if j%5==0:
			art += '<path d="M%d %d v%d" stroke="#0000ff" stroke-width="%d" stroke-linecap="round"/>' % [x,y,rng.randi_range(22,246-y),rng.randi_range(2,7)]
	# A long, tapered underline with an arrow point.
	art += '<path d="M38 232 Q353 197 900 215 L867 200 L987 216 L887 245 L911 231 Q388 214 38 240Z" fill="#00ff00" stroke="#100d1a" stroke-width="6"/>'
	var height = 192.0/lines.size()
	for i in lines.size():
		art += line_art(lines[i],19+height*(i+0.5),height)
	for p in [[58,81],[954,144],[820,41],[169,192]]:
		art += '<path transform="translate(%d %d)" d="M0 -22L4 -4L17 0L4 4L0 22L-4 4L-17 0L-4 -4Z" fill="white" stroke="#100d1a" stroke-width="2"/>' % p
	return art

func _initialize():
	rng.seed = 1989
	var svg = '<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024">'
	for i in TEXT.size():
		svg += '<g transform="translate(0 %d)">%s</g>' % [i*256,tile(TEXT[i])]
	var atlas = Image.new()
	if atlas.load_svg_from_string(svg+"</svg>")!=OK:
		quit(1)
		return
	quit(atlas.save_png("res://mall_paint.png"))
