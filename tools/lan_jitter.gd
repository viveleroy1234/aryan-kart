extends SceneTree
# Deterministic guest playback with late, lost, duplicated and reordered frames.
const Motion = preload("res://lan_motion.gd")
const STEP = 1.0/60
var game
var grid = [2,1]
var host = false
var round_id = 1
var motion = Motion.new()

func _initialize():
	call_deferred("run")

func command(_slot):
	return {"steer":0.0,"gas":1.0,"brake":0.0,"fire":false,"drift":false,"reset":false,"look":false}

func send_bytes(_id,_data,_fast):
	pass

func snapshot(seq):
	var data = motion.packet(Motion.FRAME,round_id,Motion.HEADER+2*motion.stride)
	data.encode_u32(5,seq)
	data.encode_float(9,seq*STEP)
	data.encode_float(13,-1)
	for i in 2:
		var offset = Motion.HEADER+i*motion.stride
		data.encode_u32(offset,grid[i])
		data.encode_u32(offset+4,maxi(0,seq-2))
		data.encode_float(offset+8,seq*0.5)
		data.encode_float(offset+12,2.0 if i else -2.0)
		data.encode_float(offset+16,0.2 if seq>=120 and seq<164 else 0.0)
		data.encode_float(offset+20,30)
		data.encode_float(offset+8+4*motion.FIELDS.find(&"finished"),-1)
	return data

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.setup(2)
	game.mode = 3
	game.course = game.Circuit.HYPERBOREA
	game.begin(false)
	var race = game.race
	var queue = {}
	var backwards = 0
	var max_turn = 0.0
	var max_step = 0.0
	for t in range(1,361):
		if t%2==0 and t%26!=0 and (t<190 or t>206):
			var due = t+[1,3,1,6,2,1,2][(t/2)%7]
			if not queue.has(due):
				queue[due] = []
			queue[due].append(snapshot(t))
		var before = race.clock
		var angle = race.racers[0].angle
		var distance = race.racers[1].distance
		for data in queue.get(t,[]):
			motion.receive(self,1,data)
			motion.receive(self,1,data)
		motion.advance(self,STEP)
		if t>15:
			if race.clock<before:
				backwards += 1
			max_turn = maxf(max_turn,absf(race.racers[0].angle-angle))
			max_step = maxf(max_step,absf(race.racers[1].distance-distance))
	print("Clock reversals %d, largest guest turn %.4f rad, largest remote step %.3f m"%[backwards,max_turn,max_step])
	var ok = backwards==0 and max_turn<0.09 and max_step<0.85 and absf(race.clock-6)<0.15 and absf(race.racers[1].distance-180)<6
	game.free()
	quit(0 if ok else 1)
