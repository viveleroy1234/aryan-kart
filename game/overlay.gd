extends Control
const Kart = preload("res://kart.gd")
const Circuit = preload("res://circuit.gd")
const HOME_Y = 345
const HOME_STEP = 44
const INK = Color("10192f")
const NIGHT = Color("0a1226")
const WHITE = Color("fffdf5")
const GOLD = Color("ffe03f")
const CYAN = Color("51e8fa")
const RED = Color("ff4056")
const PALE = Color("b8cce4")
const GLASS = Color("0a142beb")
var game
const Pixel = preload("res://pixel_font.gd")
var font = Pixel.make()
const BLACK = Color("100c19")

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func label(s,x,y,px,col=WHITE,align=0,slant=0.0,thin=false):
	var width = str(s).length()*6.0*px/9.0
	var scale_px = px/18.0
	var pos = Vector2(round(x-width*align),round(y))
	draw_set_transform_matrix(Transform2D(Vector2(scale_px,0),Vector2(-slant*scale_px,scale_px),pos))
	draw_string(font,Vector2.ZERO,str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,18,col)
	if not thin and px>40:
		draw_string(font,Vector2(0.7,0),str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,18,col)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func arcade(s,x,y,px,col=WHITE,align=0,slant=0.0):
	var thick = maxi(2,roundi(px*0.065))
	label(s,x+thick,y+thick*2,px,BLACK,align,slant)
	for offset in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		label(s,x+offset.x*thick,y+offset.y*thick,px,BLACK,align,slant)
	label(s,x,y,px,col,align,slant)

func rect(x,y,w,h,col):
	draw_rect(Rect2(x,y,w,h),col)

func slash(x,y,w,h,c,lean=12):
	draw_colored_polygon(PackedVector2Array([Vector2(x+lean,y),Vector2(x+w+lean,y),Vector2(x+w,y+h),Vector2(x,y+h)]),c)

func checks(x,y,count,side,c):
	for i in count:
		for j in 2:
			if (i+j)%2==0:
				slash(x+i*side-j*side*0.2,y+j*side,side+0.4,side+0.4,c,side*0.2)

func stamp(txt,x,y,c=GOLD):
	slash(x,y,38,25,c,5)
	label(txt,x+20,y+19,15,INK,0.5,0.12)

func _draw():
	if not game or not game.track:
		return
	if game.admin.active:
		admin_menu()
		return
	match game.state:
		"home": home()
		"lan": lobby()
		"setup": setup()
		"select": select_driver()
		"creator": creator()
		"guide","paused_guide": guide()
		"results": results()
		"race","pause":
			for i in game.humans:
				if game.lan.playing and game.humans>1:
					party_hud(i)
				else:
					hud(i)
			if game.state=="race" and game.lan.playing and game.lan.diagnostics:
				var lines = game.lan.stats_lines
				rect(891,78,361,18+lines.size()*23,GLASS)
				for j in lines.size():
					label(lines[j],906,103+j*23,16,CYAN if j==0 else WHITE)
			if game.humans>=2:
				rect(0,358,1280,4,NIGHT)
			if game.humans>2:
				rect(638,360 if game.humans==3 else 0,4,720,NIGHT)
			if game.state=="pause":
				pause_menu()

	if game.lan.available() and not game.lan.invites.is_empty() and game.state!="lan":
		bevel(680,19,558,55,Color("be331e"))
		label("INVITE   OPEN BROWSER PARTY" if game.lan.web else "LAN INVITE    PRESS L TO VIEW",960,56,23,GOLD,0.5)

func panel(w):
	for i in 16:
		for j in 17:
			var alpha = 0.81*clampf((w+50-i*44)/178.0,0,1)
			rect(i*44,j*44,44,44,Color(0.05,0.06,0.19,alpha) if (i+j)%2 else Color(0.13,0.16,0.34,alpha))

func home():
	panel(633)
	for j in 2:
		var word = ["ARYAN","KART"][j]
		var px = [115,126][j]
		var x = [56,119][j]
		for i in word.length():
			var off = i*px*0.68
			var y = 156+j*112+absf(i-2)*6
			var c = [Color("ff3721"),Color("ffdd19"),Color("35ec42"),Color("3695ff"),Color("ff5baf")][i] if j==0 else GOLD
			for k in range(10,0,-3):
				label(word[i],x+off-k,y+k,px,Color("660e13") if j else Color("100d32"),0,0.16)
			arcade(word[i],x+off,y,px,c,0,0.16)
	checks(70,301,23,17,WHITE)
	buttons(83,HOME_Y,396,HOME_STEP,25)
	var online = game.lan.peers.size()
	arcade((("%d ONLINE  /  " if game.lan.web else "%d ON LAN  /  ")%online if online else "")+"%d CIRCUITS  /  %s CUP"%[game.courses.size(),Circuit.CUP.to_upper()],80,648,22,GOLD)
	if game.lan.web:
		footer("BROWSER PARTY   /   INVITE BY PLAYER NAME","")
	else:
		footer("ENTER / A  SELECT     C  CREATOR     Y  ADMIN", "ARROWS / WASD / D-PAD  MOVE")

func stock_icon(i):
	return game.admin.faces.get(i,game.portraits[i])

func admin_menu():
	var a = game.admin
	rect(0,0,1280,720,GLASS)
	checks(157,27,10,9,RED)
	arcade("ADMIN MENU",154,95,52,GOLD,0,0.12)
	if a.crop:
		label(a.draft[a.drivers[a.row]],1110,83,24,CYAN,1)
		bevel(202,129,360,402,Color("20356c"))
		draw_texture_rect(a.crop.portrait,Rect2(214,141,336,378),false)
		bevel(680,129,402,402,Color("162456"))
		draw_texture_rect(a.preview.get_texture(),Rect2(690,139,382,382),false)
		label(a.status if a.status else "ZOOM %d%%"%roundi(a.crop.zoom*100),640,576,24,GOLD,0.5)
		label("ARROWS / DRAG  MOVE     +/- OR LB/RB  ZOOM     R / X  ROTATE",640,635,21,WHITE,0.5)
		footer("ENTER / A   SAVE FACE","ESC / B   CANCEL")
		return
	label("< TRACKS >" if a.page==a.tracks else "< DRIVERS >" if a.page==a.drivers else ("< VEHICLES >" if a.page==a.vehicles else "< POWER-UP NAMES >"),1110,83,24,CYAN,1)
	var pitch = 49
	if a.page.size()>a.ROWS:
		var height = pitch*a.ROWS
		rect(1118,106,9,height,NIGHT)
		rect(1118,106+height*a.first/a.page.size(),9,height*a.ROWS/a.page.size(),CYAN)
	for i in range(a.first,mini(a.first+a.ROWS,a.page.size())):
		var id = a.page[i]
		var y = 106+(i-a.first)*pitch
		var focus = i==a.row
		bevel(160,y,950,pitch-2,Color("ba361e") if focus else Color("20356c"))
		if a.page==a.drivers:
			draw_texture_rect(stock_icon(i),Rect2(178,y,pitch-2,pitch-2),false)
		elif a.page==a.vehicles or a.page==a.tracks:
			label("%02d"%(i+1),183,y+31,21,CYAN)
		else:
			draw_set_transform(Vector2(179,y),0,Vector2.ONE*(pitch-3)/52.0)
			item_icon(id,0,0)
			draw_set_transform(Vector2.ZERO)
		label(id,260,y+32,21,PALE)
		if focus and a.on_driver() and not a.editing:
			label("F/RB ADJUST  P/X REPLACE",1096,y+28,14,WHITE,1)
		var typing = focus and a.editing
		label(a.buffer if typing else a.draft[id],625,y+29,24,GOLD if focus else WHITE)
		if typing:
			rect(625+a.caret*16,y+34,a.buffer.length()*16 if a.replace_all else 16,3,CYAN)
	for i in 2:
		var selected = a.row==a.page.size()+i
		bevel(160+i*480,606,470,44,Color("ba361e") if selected else Color("20356c"))
		label("SAVE" if i==0 else "RESET NAMES",395+i*480,637,24,GOLD if selected else WHITE,0.5)
	if a.status:
		footer(a.status,"ESC / B   BACK")
	elif a.editing:
		footer("TYPE OR D-PAD   X DELETE   ENTER / A OK","ESC / B CANCEL")
	elif a.on_driver():
		footer("ENTER NAME   F ADJUST   P REPLACE   DEL RESET FACE","CTRL+S SAVE NAMES   ESC BACK")
	else:
		footer("LEFT/RIGHT PAGE    A EDIT    CTRL+S / START SAVE","ESC / B CLOSE")

func creator():
	rect(0,0,550,720,NIGHT)
	panel(670)
	var editor = game.creator
	checks(58,18,10,9,RED)
	arcade("CHARACTER CREATOR",51,79,43,GOLD,0,0.12)
	buttons(54,editor.ROW_START,494,editor.PITCH,19)
	var profile = editor.active
	for row in [3,5]:
		var color = {3:Kart.PAINT[editor.colors[editor.seat]],5:profile.HAIR_COLORS[profile.tint]}[row]
		bevel(326,editor.ROW_START+row*editor.PITCH+7,20,14,color)
	var msg = "PNG / JPG / WEBP    UP TO 32 MB"
	if editor.note:
		msg = editor.note
	if editor.typing:
		msg = "TYPE NAME / ENTER TO FINISH / 12 MAX"
	label(msg,53,654,19,GOLD if editor.note or editor.typing else WHITE)
	if profile.nickname:
		arcade(profile.nickname,948,507,34,GOLD,0.5,0.09)
	bevel(683,538,534,110,Color("142266"))
	var tips = ["Choose a photo or drop it here","Use a front facing headshot"]
	if profile.photo:
		tips = ["Drag face to align / scroll to zoom","Save keeps a local copy on this PC"]
	label(tips[0],950,582,20,GOLD,0.5)
	label(tips[1],950,621,18,WHITE,0.5)
	footer("UP / DOWN  SELECT   LEFT / RIGHT  EDIT", "ENTER / A  APPLY    ESC / B  CANCEL")

func portrait(i,x,y,h):
	var texture = game.profiles[i].portrait if game.profiles[i].custom else stock_icon(game.stock[i])
	if not texture:
		return
	var w = round(h*8.0/9)
	var mid = Vector2(x+w/2.0,y+h/2.0)
	draw_circle(mid,h/2.0+4,BLACK)
	draw_circle(mid,h/2.0+1,GOLD if i==0 else CYAN)
	draw_texture_rect(texture,Rect2(x,y,w,h),false)

func bevel(x,y,w,h,body):
	rect(x-3,y-3,w+6,h+6,BLACK)
	rect(x,y,w,h,body.darkened(0.42))
	rect(x,y,w-4,h-4,body.lightened(0.43))
	rect(x+4,y+4,w-8,h-8,body)

func buttons(x,y,w,pitch,px):
	var rows = game.rows()
	for i in rows.size():
		var on = i==game.cursor
		var oy = y+i*pitch
		var base = oy+(pitch-10)*0.5+px*0.38
		var txt = rows[i][0]
		bevel(x,oy,w,pitch-10,Color("d82c16") if on else Color("233aa0"))
		if on:
			arcade(">",x-31+sin(game.t*7)*4,base+1,px+5,GOLD)
		var col = GOLD if on else WHITE
		label(txt,x+18,base+3,px,BLACK)
		label(txt,x+16,base,px,col)
		if rows[i].size()>1:
			var value = rows[i][1]
			var color = GOLD if on else CYAN
			if txt in ["P1 paint","P2 paint"]:
				bevel(x+w-211,oy+8,19,17,Kart.PAINT[game.paint[0 if txt=="P1 paint" else 1]])
			var val = ("< "+value+" >") if on and txt not in ["Name","Cup"] else value
			label(val,x+w-11,base+3,px,BLACK,1)
			label(val,x+w-13,base,px,color,1)

func footer(a,b):
	rect(0,673,1280,47,Color("000022e9"))
	label(a,48,704,18,WHITE)
	label(b,1235,704,18,GOLD,1)

func vehicle_stats(id,x,y):
	var stats = Kart.Vehicles.stats(id)
	label("INWARD DRIFT" if Kart.Vehicles.inward(id) else "OUTWARD DRIFT",x+509,y+83,16,CYAN,1)
	for i in 4:
		var left = x+(i%2)*272
		var top = y+(i/2)*37
		label(Kart.Vehicles.LABELS[i],left,top+15,18,WHITE)
		for j in 5:
			rect(left+113+j*25,top,21,15,(CYAN if i%2 else GOLD) if j<stats[i] else Color("374879"))

func setup():
	panel(630)
	var list = game.rows()
	game.cursor = mini(game.cursor,list.size()-1)
	checks(54,36,8,11,RED)
	label("RACE SETUP",50,112,54,WHITE,0,0.19)
	label("1P" if game.humans==1 else "2P",511,110,41,GOLD,1,0.18)
	var pitch = mini(42,455/list.size())
	buttons(50,139,496,pitch,19)
	var place = 139+list.size()*pitch
	for i in game.humans:
		var name_tag = game.seat_name(i)
		if name_tag:
			label(name_tag,50,place+i*31+19,17,GOLD if i==0 else CYAN)
		else:
			stamp("P%d"%(i+1),47,place+i*31,GOLD if i==0 else CYAN)
		var pad = game.controls.pad(i)
		var keys = "WASD or arrows" if game.humans==1 else ("WASD" if i==0 else "Arrows")
		var line = keys if pad<0 else keys+" + "+game.controls.device_name(i)
		label(line.left(31 if name_tag else 39),202 if name_tag else 101,place+i*31+19,17,WHITE,0,0,true)
	var track = game.track
	bevel(660,500,594,148,Color("15266a"))
	if list[game.cursor][0].ends_with(" kart"):
		var id = game.vehicles[1 if list[game.cursor][0]=="P2 kart" else 0]
		label(game.admin.vehicle_name(id),689,544,30,GOLD,0,0.12)
		vehicle_stats(id,690,569)
		footer("ENTER / A  SELECT    ESC / B  BACK","LEFT / RIGHT  CHANGE KART")
		return

	var series = Circuit.CUP.to_upper()+" CUP"
	label("%02d   /   %s"%[Circuit.ACTIVE.find(game.course)+1,series],714,537,16,GOLD,0,0.1)
	label(game.admin.track_name(game.course),694,581,30,WHITE,0,0.12)
	var info = "%.2f km    /    %d laps"%[track.length/1000.0,game.laps]
	if game.course==Circuit.AGARTHA:
		info = "%.2f km    /    3 stages"%(track.finish_distance/1000.0)
	if game.mode==2:
		var best = game.config.get_value("records",game.record_key(),INF)
		info = "Personal best     "+(time_text(best) if best<INF else "--:--.--")
	if game.mode==1:
		info = "%d races    /    %d laps + staged finale"%[Circuit.ACTIVE.size(),game.laps]
	label(info,708,619,19,PALE,0,0,true)
	map_draw(Vector2(1160,573),107,false)
	footer("ENTER / A  SELECT    ESC / B  BACK","LEFT / RIGHT  CHANGE    C  CREATOR")

func guide():
	rect(0,0,1280,720,Color("09132af8"))
	checks(88,56,8,11,RED)
	label("HOW TO PLAY",82,135,56,WHITE,0,0.16)
	label("XBOX BUTTON POSITIONS",1178,119,20,GOLD,1)
	var rows = [["ACTION","XBOX","P1 KEYS","P2 KEYS"],["Steer","Left stick / D-pad","A / D","Left / Right"],
		["Accelerate","B or X","W","Up"],["Brake / Reverse","A","S","Down"],
		["Hop / Trick","RB or RT","Space","J"],["Drift while turning","Hold RB or RT","L Shift","R Shift / K"],
		["Use item","LB or LT","E","Ctrl"],["Look behind","Y","Q","Slash"],
		["Recover","R stick click","R","Backspace"],["Pause","Menu","Esc / P","Esc / P"],
		["Admin menu","View","Y","Y"]]
	for i in rows.size():
		var y = 151+i*34
		rect(86,y,1094,33,Color("223452") if i%2 else Color("192742"))
		for j in 4:
			label(rows[i][j],[107,435,779,991][j],y+24,20,GOLD if i==0 else WHITE,0,0,true)
	label("Release drift on blue, orange or purple sparks for a turbo. Hold rear view to fire back.",88,555,18,CYAN)
	label("Tap hop at a ramp edge or during a big jump to trick for 35 Vril on landing.",88,588,18,WHITE)
	label("Touch: drag left pad to steer. AUTO toggles gas. Tap Item, Brake, Drift or Jump.",88,621,18,WHITE)
	footer("ESC   /   B     Back","F11     Toggle fullscreen")

func pause_menu():
	rect(0,0,1280,720,Color("091328bb"))
	bevel(398,125,484,462,Color("142266"))
	checks(457,163,10,10,RED)
	label("PAUSED",639,250,57,WHITE,0.5,0.19)
	buttons(454,284,368,51,21)

func results():
	rect(0,0,1280,720,Color("070e21"))
	var center = Vector2(890,356)
	for i in 28:
		var angle = TAU*i/28+game.podium.elapsed*0.054
		draw_colored_polygon(PackedVector2Array([center,center+Vector2.from_angle(angle)*1100,center+Vector2.from_angle(angle+0.114)*1100]),Color("101c40"))
	for i in 58:
		var t = game.podium.elapsed
		var x = 533+posmod(i*293,710)+sin(t*2+i)*18
		var y = 72+fposmod(i*163+t*(40+i%5*11),411.0)
		slash(x,y,4,4+absf(sin(i+t*4))*6,[GOLD,RED,CYAN,WHITE][i%4],4*cos(t*3+i))
	draw_texture_rect(game.podium.get_texture(),Rect2(510,0,760,510),false)
	var gp = game.mode==1
	bevel(34,28,520,122,Color("091329e8"))
	label(("CUP FINAL" if game.tour_round==Circuit.ACTIVE.size()-1 else "CUP STANDINGS") if gp else "RACE COMPLETE",58,87,46,WHITE,0,0.17)
	label(game.admin.track_name(game.course).to_upper(),61,126,21,GOLD,0,0.1)
	var winner = game.standings[0]
	var title = "PODIUM FINISH"
	if gp:
		title = "CUP LEADER" if game.tour_round<Circuit.ACTIVE.size()-1 else "CHAMPION"
	if game.mode==2:
		title = "NEW RECORD" if game.record else "TIME TRIAL"
	arcade(title,890,41,29,GOLD,0.5,0.12)
	var info = "Best lap   "+time_text(winner.best_lap) if winner.best_lap<INF else ""
	if gp:
		info = "Race %d of %d   /   %s Cup"%[game.tour_round+1,Circuit.ACTIVE.size(),Circuit.CUP]
	label(info,890,67,16,PALE,0.5,0,true)
	var step = 40 if game.standings.size()>8 else 48
	bevel(34,164,472,game.standings.size()*step+20,Color("091329e8"))
	for i in game.standings.size():
		var r = game.standings[i]
		var y = 174+i*step
		bevel(44,y,452,step-5,Color("bc371b") if i==0 else Color("233aa0"))
		label("%02d"%(i+1),63,y+28,21,GOLD if i==0 else WHITE,0,0.15)
		slash(113,y+7,11,27,Kart.PAINT[r.model.car_id],6)
		label(game.display_name(r),136,y+27,18 if game.lan.playing else 20)
		var result = time_text(r.finished) if r.finished>=0 else ("Stage %d"%stage_number(r) if game.course==Circuit.AGARTHA else "Lap %d"%r.lap)
		if gp:
			result = "%d PTS"%game.points[r.slot]
		label(result,480,y+27,17,WHITE,1,0,true)
	for i in mini(3,game.standings.size()):
		var r = game.standings[i]
		var x = roundi(890+game.podium.X[i]*63.75)
		var metal = game.podium.METAL[i]
		var y = roundi(486-game.podium.HEIGHT[i]*31.7)
		arcade(str(i+1),x,y+13,42 if i==0 else 32,metal,0.5,0.1)
		bevel(x-109,500,218,67,Color("132451"))
		rect(x-106,501,212,4,metal)
		label(game.display_name(r),x,542,minf(21,299.0/maxi(1,game.display_name(r).length())),WHITE,0.5,0.06)
	for i in game.rows().size():
		var left = 44+i*405
		bevel(left,610,389,45,Color("d82c16") if i==game.cursor else Color("233aa0"))
		label(game.rows()[i][0],left+194,641,21,GOLD if game.cursor==i else WHITE,0.5)
	if game.lan.playing:
		footer("ENTER / A  RETURN TO LOBBY","HOST CHOOSES THE NEXT TRACK")
	else:
		footer("ENTER   /   A     Select","ESC   /   B     Main menu")

func time_text(seconds):
	var cs = int(maxf(seconds,0)*100)
	return "%02d:%02d.%02d"%[cs/6000,cs/100%60,cs%100]

func map_draw(mid,extent,live=true):
	var poly = PackedVector2Array()
	for p in game.track.minimap:
		poly.append(mid+p*extent)
	draw_polyline(poly,INK,9,true)
	draw_polyline(poly,WHITE,4,true)
	if live:
		for i in range(game.race.count-1,-1,-1):
			var r = game.race.racers[i]
			var p = mid+game.track.map_at(r.distance)*extent
			draw_circle(p,8 if r.human else 4.5,INK)
			draw_circle(p,6 if r.human else 3.0,[GOLD,CYAN,Color("fc95ff"),Color("98ff74")][i] if r.human else RED)
	else:
		draw_circle(poly[0],6,RED)

func stage_number(r):
	return clampi(1+floori(r.distance*3/game.track.finish_distance),1,3)

func party_hud(i):
	var r = game.race.racers[i]
	var frame = game.screens[i]
	var x = frame.position.x
	var y = frame.position.y
	var right = x+frame.size.x
	var color = [GOLD,CYAN,RED,Color("98ff74")][i]
	arcade("P%d  %s"%[i+1,game.display_name(r)],x+14,y+29,20,color)
	arcade("STAGE %d/3"%stage_number(r) if game.course==Circuit.AGARTHA else "LAP %d/%d"%[r.lap,game.laps],x+14,y+56,18)
	arcade("#%d"%r.place,x+14,y+335,42,color)
	arcade("%d KM/H"%roundi(abs(r.speed)*3.6),right-16,y+335,20,WHITE,1)
	map_draw(Vector2(right-69,y+235),87)
	if r.item:
		bevel(right-80,y+8,68,61,INK)
		draw_texture_rect(game.race.inventory[i].get_texture(),Rect2(right-77,y+9,60,60),false)
	var mid = (x+right)/2
	rect(mid-88,y+322,176,12,GLASS)
	rect(mid-88,y+322,176*r.vril/100.0,12,CYAN)
	if r.slide!=0 or r.boost>0:
		rect(mid-88,y+306,176*minf(1.0,r.charge/r.TIERS[2] if r.slide else r.boost),9,r.drift_color() if r.slide else GOLD)
	var clock = game.race.clock
	if r.finished>=0:
		arcade("FINISH #%d"%r.place,mid,y+120,38,GOLD,0.5)
	elif clock<0.7:
		arcade(str(ceili(-clock)) if clock<0 else "GO!",mid,y+120,42,GOLD,0.5)
	elif r.incoming:
		arcade("!",mid,y+100,42,RED,0.5)

func hud(i):
	var r = game.race.racers[i]
	var split = game.humans==2
	var h = 360 if split else 720
	var y = i*h
	var bottom = y+h
	var accent = GOLD if i==0 else CYAN
	var race = game.race
	if game.course==Circuit.AGARTHA:
		arcade("STAGE %d/3"%stage_number(r),34,y+53,31,accent)
	else:
		arcade("LAP",34,y+53,33,accent)
		arcade("%d/%d"%[r.lap,race.laps],119,y+54,37,WHITE)
	var mobile = game.controls.mobile
	arcade(game.display_name(r) if game.lan.playing else game.seat_name(i),34,y+89,21,accent)
	if game.lan.playing:
		for slot in range(1,race.count):
			var other = race.racers[slot]
			var profile = game.lan.members[game.lan.grid[slot]].profile
			if mobile and abs(other.place-r.place)>1:
				continue
			var top = (130 if other.place<r.place else 176) if mobile else 170+slot*43
			rect(25,top,267,42,GLASS)
			if profile.portrait:
				draw_texture_rect(profile.portrait,Rect2(31,top+2,34,38),false)
			else:
				draw_circle(Vector2(49,top+21),13,Kart.PAINT[profile.kart_color])
			label(profile.nickname,75,top+27,15,WHITE)
			label(str(other.place),278,top+28,20,GOLD,1)
	if not mobile:
		arcade("TIME",982,y+50,26,GOLD)
	arcade(time_text(r.finished if r.finished>=0 else race.clock),819 if mobile else 1242,y+52,30,WHITE,1)
	if game.mode!=2:
		var suffix = ["ST","ND","RD"][r.place-1] if r.place<=3 else "TH"
		var color = [GOLD,Color("d4eaff"),Color("ff993b")][r.place-1] if r.place<=3 else WHITE
		arcade(str(r.place),34,bottom-34,80 if split else 111,color,0,0.14)
		arcade(suffix,182 if r.place==10 else (95 if split else 116),bottom-35,36 if split else 44,color,0,0.1)
		if r.item:
			var key = "LB/LT" if game.controls.pad(i)>=0 else ("E" if i==0 else "CTRL")
			var icon = r.item
			if race.track.id==Circuit.MONTANA:
				icon = Circuit.Montana.ITEMS.get(icon,icon)
			bevel(253,y+18,66,59,Color("79bdd6") if icon=="SQUIRREL" else Color("1c2474"))
			draw_texture_rect(race.inventory[i].get_texture(),Rect2(256,y+18,60,60),false)
			if r.reveal>0.34:
				icon = "MYSTERY BOX"
			arcade(game.admin.display(icon),333,y+45,21,GOLD)
			if r.reveal>0:
				rect(333,y+56,129*r.reveal/race.REVEAL_TIME,6,CYAN)
			elif not mobile:
				arcade(key,333,y+71,19,WHITE)
	else:
		arcade("BEST LAP",37,bottom-66,23,GOLD)
		arcade(time_text(r.best_lap) if r.best_lap<INF else "--:--.--",37,bottom-29,30,WHITE)
	var size_map = 109 if split else 162
	map_draw(Vector2(1164,235) if mobile else Vector2(1157,bottom-(149 if split else 191)),116 if mobile else size_map)
	arcade(str(roundi(absf(r.speed)*3.6)),1156,337 if mobile else bottom-30,44,accent if r.boost>0 else WHITE,1,0.10)
	arcade("KM/H",1170,336 if mobile else bottom-31,22,GOLD)
	if r.flash>0:
		draw_rect(Rect2(4,y+4,1272,h-8),Color(1,0.24,0.13,r.flash*3),false,8)
	slash(238,bottom-43,263,30,GLASS,7)
	label("VRIL",251,bottom-21,16,GOLD)
	for segment in 20:
		slash(304+segment*9,bottom-37,7,18,CYAN if r.vril>segment*5 else Color("354166"),3)
	if r.slide!=0 or r.boost>0 or r.guard>0 or r.draft>0.35:
		var value = r.charge/r.TIERS[2]
		var title = "MAX DRIFT" if r.drift_tier()==3 else "DRIFT"
		var meter_color = r.drift_color() if r.slide!=0 else CYAN
		if r.boost>0 and r.slide==0:
			title = "SUPER BOOST" if r.super_boost>0 else "BOOST"
			value = r.boost/(4.0 if r.super_boost>0 else 1.35)
			meter_color = RED if value<0.42 else CYAN
		elif r.slide==0:
			title = game.admin.display("SHIELD") if r.guard>0 else "SLIPSTREAM"
			value = r.guard/6.0 if r.guard>0 else r.draft
			meter_color = RED if value<0.42 else CYAN
		slash(527,bottom-43,221,30,GLASS,7)
		slash(534,bottom-38,208*minf(1,value),20,meter_color,5)
		label(title,640,bottom-21,16,WHITE if value<0.42 else INK,0.5,0.08)
	var text = ""
	if game.lan.playing and race.clock<=-3.4:
		text = "SYNCING"
	elif race.clock<0.82:
		text = str(ceili(-race.clock)) if race.clock<0 else "GO!"
		if race.clock < -3:
			text = "READY"
	elif r.finished>=0:
		text = "FINISH   #%d"%r.place
	if text:
		var px = 54 if split else 81
		var cy = y+h*0.35
		if race.clock<0 and race.track.id==Circuit.PRISON:
			cy = y+h*0.18
		arcade(text,640,cy,px,accent,0.5,0.10)
	if r.rage_time>0 and r.finished<0:
		var age = r.RAGE_DURATION-r.rage_time
		var baseline = bottom-55-8*smoothstep(0.0,0.22,age)
		var alpha = smoothstep(0.0,0.32,r.rage_time)
		var word = "CHUD RAGE"
		for j in word.length():
			var color = Color.from_hsv(fposmod(j*0.105-age*0.72,1.0),0.78,1.0,alpha)
			var x = 369+(j-4)*16
			var line = baseline+2*sin(j*0.85-age*10)
			label(word[j],x+2,line+2,24,Color(0,0,0,alpha),0.5,0.1)
			label(word[j],x,line,24,color,0.5,0.1)
	if r.incoming:
		var camera = race.cameras[i]
		var point = camera.unproject_position(r.model.global_position+Vector3.UP*(3.03+r.height))
		point *= Vector2(1280,h)/Vector2(camera.get_viewport().size)
		var pulse = sin(race.clock*21)>0
		var center = Vector2(clampf(point.x,40,1240),y+clampf(point.y-(34 if split else 45),65,h-75))
		var radius = 23 if split else 31
		draw_circle(center,radius+4,BLACK)
		draw_circle(center,radius,GOLD if pulse else RED)
		label("!",center.x,center.y+radius*0.57,radius*1.52,BLACK,0.5)
	if race.first_finish>=0 and r.finished<0:
		label("%ds to finish"%ceili(35-race.clock+race.first_finish),640,y+85,19,WHITE,0.5,0.1)


# Palette sprites drawn at four times their native size.
const ITEM_TEXTURES = {
	"GAS": preload("res://gas_can.png"),
	"CHOCOLATE": preload("res://chocolate_tin.png"),
	"COIN": preload("res://coin.png")
}

func item_icon(name,x,y):
	if name=="MYSTERY BOX":
		draw_texture_rect(preload("res://power_box.png"),Rect2(x+4,y+4,44,44),false)
		return
	if name in ["BOMB","CASINO CHIP"]:
		label({"BOMB":"B","CASINO CHIP":"CHIP"}[name],x+26,y+32,20,GOLD,0.5)
		return
	if name=="SQUIRREL":
		var fill = PackedVector2Array()
		for p in preload("res://inventory.gd").squirrel_card():
			fill.append(Vector2(x+8+36*(0.5+p.x/1.59),y+52*(0.5-p.y/2.32)))
		draw_colored_polygon(fill,Color.WHITE)
		draw_texture_rect(preload("res://squirrel.png"),Rect2(x+8,y,36,52),false)
		return
	if name=="MONSTER":
		draw_texture_rect(preload("res://boost_can.png"),Rect2(x+14,y+2,24,48),false)
		return
	if ITEM_TEXTURES.has(name):
		draw_texture_rect(ITEM_TEXTURES[name],Rect2(x+3,y+3,46,46),false)
		return
	var icon = name
	var rows = {
		"PACKAGE BOMB":["....aaaaa....","...aatttaa...","..aattwttaa..",".ayyyyyyyyya.",".ttttaytttth.",".twwwaytrrth.",".twhwaytrrth.",".twwwaytttth.",".ttttaytttth.",".ttttaytttth.",".hhhhhhhhhhh."],
		"EVIL EYE":["....bbbbb....","..bbdddddbb..",".bddwwwwwddb.",".bdwwcccwwdb.","bdwwcckccwwdb","bdwccwkkccwdb","bdwcckkkccwdb","bdwwcckccwwdb",".bdwwcccwwdb.",".bddwwwwwddb.","..bbdddddbb..","....bbbbb...."],
		"PANZERFAUST":[".........aa..","........ayyaa",".......ayyaaa","......kaaaaah","......akaaah.","......aakah..",".....akhaa...","....ahh......","...ahh.......","..ahh........",".ahh.........",".hh.........."],
		"FLAMETHROWER":[".......r.....","......ro.....","...r..roy..r.","...orroyy.ro.","..royoyyooyo.",".royyyyyyyor.",".oyyywyyyyor.",".oyywwywyyo.",".roywwwwyo..","..roywwyo...","...royyo....","....rrr....."],
		"MINE":["......y......",".....oyo.....","....rrrrr....","...rrppprr...","..rrwrrrwrr..",".rrrwwrwwrrr.","rrpprrrrrpprr","rooooooooooor","rrrrrrrrrrrrr",".ppppppppppp."],
		"SHIELD":[".....ww......","...wwccww....",".wwccccccww..","wwcccwwcccww.","wcccwwwccccw.","wcccwwccbbbw.","wwccwcbbbbww.",".wwccbbbbww..","..wwbbbbww...","...wwbbww....","....wwww.....",".....ww......"],
		"PULSE":[".....p.p.....","..p...w...p..","...p..w..p...","....pwwwp....","..ppwwwwwpp..","pwwwwwwwwwwwp","..ppwwwwwpp..","....pwwwp....","...p..w..p...","..p...w...p..",".....p.p....."]}[icon]
	var colors = {"w":WHITE,"r":RED,"b":Color("2789ef"),"o":Color("f67512"),"y":GOLD,"c":CYAN,"p":Color("fd6fe4")}
	colors.merge({"k":Color("181417"),"s":Color("acbccc"),"h":Color("633324"),"t":Color("c58254"),
		"d":Color("10268e"),"a":Color("b29b60"),"g":Color("76bc39"),"l":Color("d4fa74")})
	for j in rows.size():
		for k in rows[j].length():
			var c = rows[j][k]
			if c!=".":
				rect(x+4*k,y+4*j+2,4,4,colors[c])

func select_driver():
	var sel = game.selector
	var accent = GOLD if sel.seat==0 else CYAN
	var page = game.cursor/sel.PAGE
	rect(0,0,656,674,NIGHT)
	checks(42,27,10,10,RED)
	arcade("CHOOSE DRIVER",39,109,53,WHITE,0,0.12)
	arcade("P%d"%(sel.seat+1),615,107,48,accent,1,0.1)
	for index in range(page*sel.PAGE,mini(sel.count(),(page+1)*sel.PAGE)):
		var x = 39+index%4*150
		var y = 155+(index%sel.PAGE)/4*144
		var selected = index==game.cursor
		if selected:
			rect(x-7,y-7,150,144,accent)
		bevel(x,y,136,130,Color("be331e") if selected else Color("26378c"))
		rect(x+6,y+6,124,91,Color("0d1841"))
		var profile = sel.profile_at(index)
		var mid = Vector2(x+68,y+51)
		if index==sel.count()-1:
			arcade("+",x+68,y+77,64,GOLD,0.5)
		elif profile:
			if profile.portrait:
				draw_texture_rect(profile.portrait,Rect2(x+32,y+10,72,81),false)
			else:
				draw_circle(mid,35,profile.SKIN[profile.skin])
				if profile.hair!=4:
					draw_arc(mid,30,PI+0.25,TAU-0.25,16,profile.HAIR_COLORS[profile.tint],15)
				for side in [-1,1]:
					draw_circle(mid+Vector2(side*13,1),4,INK)
				draw_arc(mid,16,0.8,2.34,8,INK,4)
		else:
			draw_texture_rect(stock_icon(index),Rect2(x+23,y+6,91,91),false)
		var title = sel.title(index)
		label(title,x+68,y+120,15 if title.length()>10 else 18,accent if selected else WHITE,0.5)
	label("PAGE %d / %d"%[page+1,ceili(sel.count()/12.0)],40,628,20,PALE)
	if sel.profile_at(game.cursor):
		label("DEL  REMOVE",621,628,18,PALE,1)
	var title = sel.title(game.cursor)
	if sel.deleting:
		title = "REMOVE "+title+"?"
	elif sel.error:
		title = "SAVE FAILED"
	arcade(title,958,609,34 if title.length()>14 else 43,accent,0.5,0.09)
	var hint = "C  NEW DRIVER    ESC / B  BACK"
	if sel.deleting:
		hint = "ENTER  REMOVE    ESC  CANCEL"
	elif sel.seat==1:
		var first = game.profiles[0]
		var first_index = sel.STOCK+first.pool_index if first.custom else game.stock[0]
		arcade("P1  "+sel.title(first_index),957,61,24,GOLD,0.5)
		if first_index==game.cursor:
			hint = "P1 CHOSE THIS DRIVER"
	footer("ARROWS / D-PAD  MOVE    ENTER / A  PICK",hint)

func lobby():
	var lan = game.lan
	rect(0,0,632,674,Color("08102af7"))
	rect(632,0,648,52,GLASS)
	rect(632,468,648,206,Color("08102af7"))
	checks(58,38,10,12,RED)
	arcade("BROWSER PARTY" if lan.web else "LAN PARTY",53,129,47 if lan.web else 57,GOLD,0,0.13)
	label(lan.public_name(),655,34,21,CYAN)
	label(game.admin.vehicle_name(game.vehicles[0]),1252,34,21,GOLD,1)
	var list = lan.rows()
	game.cursor = clampi(game.cursor,0,list.size()-1)
	var start = maxi(0,game.cursor-7)
	for i in range(start,mini(start+8,list.size())):
		var row = list[i]
		var y = 172+(i-start)*53
		var hot = i==game.cursor
		bevel(65,y,540,42,Color("be331e") if hot else Color("203b97"))
		label(row[0],83,y+30,22,GOLD if hot else WHITE)
		if row[2] in ["track","laps","kart","sound","mix","seats","driver","vehicle"]:
			label("< "+row[1]+" >",584,y+30,19,CYAN,1)
		if hot:
			arcade(">",32,y+31,24,GOLD)
	if list[game.cursor][2]=="kart":
		label("YOUR KART",674,516,21,GOLD)
		vehicle_stats(game.vehicles[0],674,546)
		label("Left / right to change",674,644,16,PALE)
	else:
		var ids = lan.grid if lan.net else lan.peers.keys()
		label("LOBBY  %d/%d"%[ids.size(),lan.room_limit()] if lan.net else "PLAYERS  %d"%ids.size(),654,499,20,GOLD)
		if lan.net:
			label(game.admin.track_name(game.course)+" / 3 STAGES" if game.course==Circuit.AGARTHA else "%s / %d LAPS"%[game.admin.track_name(game.course),game.laps],1252,499,17,WHITE,1)
		for n in mini(ids.size(),10):
			var id = ids[n]
			var x = 650+(n/5)*310
			var y = 507+(n%5)*33
			var member = lan.members[id] if lan.net else lan.peers[id]
			rect(x,y,301,32,Color("24335d"))
			var status = ""
			if lan.net:
				var profile = member.profile
				if profile.portrait:
					draw_texture_rect(profile.portrait,Rect2(x+3,y+2,28,32),false)
				elif not profile.custom:
					draw_texture_rect(game.portraits[profile.stock],Rect2(x+3,y+2,30,30),false)
				else:
					draw_circle(Vector2(x+17,y+18),11,Kart.PAINT[profile.kart_color])
				status = "LOCAL" if id in lan.grid.slice(1,lan.local_count) else "HOST" if id==1 else ("READY" if lan.ready_flags.get(id,false) else "WAIT")
				label(game.admin.vehicle_name(member.vehicle),x+38,y+29,13,PALE)
			else:
				status = "FREE" if member.free else "BUSY"
				draw_circle(Vector2(x+17,y+18),11,Kart.PAINT[member.paint])
			label(member.name,x+38,y+(15 if lan.net else 23),15,WHITE)
			label(status,x+289,y+22,14,CYAN,1)
		if ids.is_empty():
			label("Looking for drivers...",657,554,22,CYAN)
			label("Open this game URL on another device." if lan.web else "Use the same network and game version.",657,596,18,PALE)
			label("Invite a driver here to host a race.",657,630,18,PALE)
	if list[game.cursor][2]=="seats":
		var devices = Input.get_connected_joypads()
		var assigned = []
		var start_pad = clampi(lan.seat_count-devices.size(),0,2)
		for index in lan.seat_count:
			if index<start_pad:
				assigned.append("WASD" if index==0 else "ARROWS")
			else:
				assigned.append("PAD %d"%(index-start_pad+1) if index-start_pad<devices.size() else "NO PAD")
		label(" / ".join(assigned),63,641,18,RED if assigned.has("NO PAD") else CYAN)
	else:
		label(lan.message.left(43),63,641,18,CYAN)
	if lan.web:
		footer(("CHOOSE TRACK AND LAPS" if lan.host else "READY UP TO RACE") if lan.joined else "INVITE A DRIVER TO HOST","")
	else:
		footer("ENTER / A  SELECT     ESC / B  LEAVE","LAN SPRINT   /   E OR LB  USE ITEM")
