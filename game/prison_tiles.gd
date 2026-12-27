extends RefCounted

# Same 4 by 2 tile layout as Geometry. Tile zero stays white for solid faces.
const BRICK = 1
const WINDOW = 2
const DOOR = 3
const ROOF = 4
const MESH = 5
const TURF = 6
const BARRIER = 7
static var atlas: Texture2D

static func make() -> Texture2D:
	if atlas:
		return atlas
	var img = Image.create(256,128,false,Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	var rng = RandomNumberGenerator.new()
	rng.seed = 4211
	var brick_colors = [Color("ad5738"),Color("bb6b49"),Color("a7563b"),Color("c3764b"),Color("934a34")]
	for y in 64:
		for x in 64:
			var row = y/4
			var u = (x+row*4)%64
			var col = brick_colors[(row*7+u/8*3+row*(u/8))%5]
			if y%4==0 or u%8==0:
				col = Color("805040")
			elif y%4==1:
				col = col.lightened(0.13)
			col = col.darkened(rng.randf_range(0,0.12))
			img.set_pixel(64+x,y,col)
			img.set_pixel(128+x,y,col)
			img.set_pixel(192+x,y,col)
			var roof = Color("ab543b").darkened(rng.randf_range(0,0.18))
			if y%6==5 or (x+y/6*2)%5==0:
				roof = Color("70392d")
			elif y%6==0:
				roof = Color("c57953")
			img.set_pixel(x,y+64,roof)
			var wire = (x+y)%8==0 or (x-y)%8==0
			img.set_pixel(64+x,64+y,Color("3a3b3e") if wire else Color.TRANSPARENT)
			# Thin diamond mesh below a pair of twisted, barbed strands.
			var steel = Color.TRANSPARENT
			if y>=16:
				if (x+y)%16==0 or (x-y)%16==0:
					steel = Color("373a40")
				if y in [16,17,60,61]:
					steel = Color("51545a")
			else:
				var dy = y%8-4
				var dx = (x+y/8*8)%16-8
				if dy==0 or (abs(dx)<=3 and abs(dx)==abs(dy)):
					steel = Color("26272c")
				elif dy==1 and x%4<2:
					steel = Color("777675")
			img.set_pixel(192+x,64+y,steel)
			var patch = sin(x*TAU/32+sin(y*TAU/64))*cos(y*TAU/32)
			var turf = Color("9fac59").darkened(0.15+0.07*patch+rng.randf_range(-0.09,0.09))
			img.set_pixel(128+x,64+y,turf)
	# Recessed six-pane windows with a bright stone lip.
	img.fill_rect(Rect2i(145,10,30,40),Color("6b3529"))
	img.fill_rect(Rect2i(147,13,26,36),Color("2d2526"))
	for i in 2:
		for j in 3:
			var x = 150+i*11
			var y = 16+j*10
			img.fill_rect(Rect2i(x,y,9,8),Color("568498").darkened(0.16*j))
			img.fill_rect(Rect2i(x,y,9,2),Color("97b3af").darkened(0.19*j))
	img.fill_rect(Rect2i(144,49,32,3),Color("e2be8a"))
	img.fill_rect(Rect2i(144,52,32,2),Color("56332e"))
	img.fill_rect(Rect2i(208,12,32,52),Color("432e29"))
	for i in 6:
		img.fill_rect(Rect2i(211+4*i,15,3,49),Color("6b5947"))
	for y in [19,47]:
		img.fill_rect(Rect2i(210,y,27,3),Color("272936"))
	img.fill_rect(Rect2i(206,9,36,4),Color("d4ae85"))
	img.fill_rect(Rect2i(229,36,4,3),Color("dfbb72"))
	atlas = ImageTexture.create_from_image(img)
	return atlas
