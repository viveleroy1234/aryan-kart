extends RefCounted

# Small repeating, five-bit colour tiles. The atlas is shared across the level
# and can be uploaded unchanged for every camera.
static var atlas: Texture2D
const ROAD = 1
const GRASS = 2
const BLOCK = 3
const BRICK = 4
const WOOD = 5
const ICE = 6
const PRISM = 7

static func texture() -> Texture2D:
	if atlas:
		return atlas
	var rng = RandomNumberGenerator.new()
	rng.seed = 1987
	var img = Image.create(256,128,false,Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	for y in 64:
		for x in 64:
			var speck = rng.randf_range(-1,1)
			var weave = (-0.033 if (x+y)%2 else 0.033)
			var mottled = sin(0.39*x+sin(y*0.49))*sin(0.49*y+0.3*x)
			var v = 0.825+speck*0.135+mottled*0.05+weave
			if x in [9,10,26,27,42,43,59,60]:
				v -= 0.041
			if speck>0.97:
				v = 1
			elif speck < -0.95:
				v = 0.58
			paint(img,ROAD,x,y,v)
			v = 0.812+0.073*mottled+0.12*speck+0.07*sin(0.098*x)*cos(y*0.196)
			paint(img,GRASS,x,y,v,Color(1.0,1.0,0.84+0.12*speck))
			var edge = mini(x,63-x)
			v = 0.78+0.18*sin(PI*y/64)+0.026*speck
			if y<7:
				v = 0.46+0.05*y
			if y>57:
				v = 1.0
			if edge<3:
				v *= 0.35+edge*0.19
			if edge==3:
				v = 1
			paint(img,BLOCK,x,y,v)
			var bx = (x+y/16*16)%32
			var by = y%16
			v = 0.76+0.09*speck+0.12*mottled
			if bx<2 or by<2:
				v = 0.35
			elif bx==2 or by==15:
				v = 1
			paint(img,BRICK,x,y,v)
			v = 0.77+speck*0.054+0.093*sin(1.7*y+sin(x*0.19))
			if y%16<2:
				v = 0.32
			if y%16==2:
				v = 0.98
			paint(img,WOOD,x,y,v)
			v = 0.85+0.044*mottled+0.052*speck+0.085*sin((x+y)*0.196)
			if (x+y)%32<2:
				v = 1
			paint(img,ICE,x,y,v)
			v = 0.91+0.07*sin(y*0.39)+weave
			if (x%16==0 or y%16==0):
				v = 0.64
			paint(img,PRISM,x,y,v)
	for i in 200:
		var x = rng.randi_range(0,63)
		var y = rng.randi_range(0,63)
		var bright = rng.randf_range(0.65,1.0)
		for j in rng.randi_range(2,5):
			paint(img,GRASS,(x+j/2)%64,(y+j)%64,bright,Color(1.12,1,0.7))
	atlas = ImageTexture.create_from_image(img)
	return atlas

static func paint(img: Image,tile: int,x: int,y: int,v: float,tint := Color.WHITE):
	var value = roundf(clampf(v,0,1)*31)/31
	img.set_pixel((tile%4)*64+x,(tile/4)*64+y,Color(value*tint.r,value*tint.g,value*tint.b))
