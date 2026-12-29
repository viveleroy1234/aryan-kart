extends SceneTree

const DT = 1.0/60
var failed := false

func _initialize():
	call_deferred("run")

func check(value: bool, message: String):
	if not value:
		failed = true
		push_error(message)

class Bend:
	var pads = []
	var mall
	var beach
	var curvature = 0.0
	func bend(_s,span):
		return sin(curvature*span)/span

func manual_steering():
	var road = Bend.new()
	var cmd = {"gas":1.0,"brake":0.0,"steer":0.0,"look":false,"drift":false,"reset":false}
	for side in [-1,1]:
		var r = preload("res://racer.gd").new(0,true,null)
		r.distance = 0
		r.speed = 35
		r.x = 0
		road.curvature = side/60.0
		for i in 55:
			r.drive(DT,cmd,road,false,35)
			r.update(DT,road,false)
		print("Manual bend offset after 0.92s: ",r.x)
		check(absf(r.angle+r.distance*road.curvature)<0.001,"neutral input preserves world heading")
		check(r.x*side< -7.95,"throttle alone runs wide onto the shoulder")
		for i in 15:
			r.drive(DT,cmd,road,false,35)
			r.update(DT,road,false)
		check(r.touching_rail,"unsteered kart reaches outside rail")

func steering_response():
	var controls = preload("res://controls.gd")
	check(controls.stick_turn(0.11)==0,"stick drift stays inside dead zone")
	check(controls.stick_turn(0.13)>0 and controls.stick_turn(0.13)<0.02,"fine stick correction")
	check(controls.stick_turn(-0.96)==-1,"full stick lock")
	var road = Bend.new()
	var cmd = {"gas":1.0,"brake":0.0,"steer":1.0,"look":false,"drift":false,"reset":false}
	for side in [-1,1]:
		var r = preload("res://racer.gd").new(0,true,null)
		r.speed = 35
		cmd.steer = side
		r.drive(DT,cmd,road,false,35)
		check(r.steer*side>0.35 and r.steer*side<0.6,"immediate but progressive turn-in")
		for tick in 3:
			r.drive(DT,cmd,road,false,35)
		check(r.steer==side,"full lock within four ticks")
		var before = r.angle
		cmd.steer = -side
		r.drive(DT,cmd,road,false,35)
		check((r.angle-before)*side<0,"countersteer on the very next tick")
		before = r.angle
		cmd.steer = 0
		r.drive(DT,cmd,road,false,35)
		check(r.angle==before and r.steer==0,"no residual yaw after release")

func run():
	steering_response()
	manual_steering()
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.sound.enabled = false
	game.set_physics_process(false)
	for players in [1,2]:
		game.setup(players)
		game.mode = 2 if players==1 else 3
		game.begin(false)
		var race = game.race
		var track = game.track
		var r = race.racers[players-1]
		var cam = game.cameras[players-1]
		for side in [-1,1]:
			var cmd = {"gas":1.0,"brake":0.0,"steer":float(side),"look":false,"drift":false,"reset":false}
			r.distance = 1
			r.x = side*(r.rail-0.03)
			r.angle = side*0.25
			r.steer = side
			r.speed = 22
			var retreat = 0.0
			var hits = 0
			for i in 150:
				var prior = r.flash
				r.drive(DT,cmd,track,true,37)
				r.update(DT,track)
				if r.flash>prior:
					hits += 1
				retreat = maxf(retreat,r.rail-side*r.x)
			print("%dP side %d: %d impacts, %.3f m rebound"%[players,side,hits,retreat])
			check(hits==1 and retreat<0.01,"continuous wall contact should slide")
			cmd.steer = -side
			for i in 30:
				r.drive(DT,cmd,track,true,37)
				r.update(DT,track)
			check(side*r.x<r.rail-0.5,"steering away must release contact")
			# Isolate camera jumps by sampling a fixed lane at constant speed.
			r.x = side*(r.rail-0.22)
			r.angle = 0
			var peak = 0.0
			for i in int(track.length*2):
				r.distance = i*0.5
				var prev = cam.position
				race.view(DT,i==0)
				if i>0:
					peak = maxf(peak,prev.distance_to(cam.position))
			print("Peak camera step for 0.5 m advance: %.3f m"%peak)
			check(peak<1.0,"camera jumped on a bend")
	game.free()
	quit(1 if failed else 0)
