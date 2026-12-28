extends SceneTree

const Air = preload("res://air.gd")
var failures := 0

class DummyRacer:
	var height := 0.0
	var speed := 30.0
	var spin := 0.0
	var x := 0.0
	var distance := 0.0
	var vril := 0.0
	func gain_vril(amount: float) -> void:
		vril += amount

class DummyTrack:
	var ramps = []
	var pads = []
	func bend(_s,_span):
		return 0.0
	var length := 1000.0
	func gap(a: float, b: float) -> float:
		return wrapf(a-b, -length*0.5, length*0.5)

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	var air = Air.new()
	var racer = DummyRacer.new()
	var track = DummyTrack.new()
	air.step(racer, 1.0/60.0, track, true)
	check(air.airborne and racer.height > 0.0, "jump edge launches a hop")
	for i in 10:
		air.step(racer, 1.0/60.0, track, false)
	air.step(racer, 1.0/60.0, track, true)
	check(air.tricked and racer.vril == 0.0, "midair edge starts trick without paying Vril")
	var clone = Air.new()
	var clone_racer = DummyRacer.new()
	var held := clone.decode(clone_racer, air.encode(racer, true))
	check(held and clone.airborne and clone.tricked, "LAN pack restores air/trick/jump state")
	check(absf(clone_racer.height-racer.height) < 0.02, "LAN pack preserves height")
	for i in 90:
		air.step(racer, 1.0/60.0, track, false)
	check(not air.airborne and racer.height == 0.0 and racer.vril == 35.0, "trick Vril is paid once on landing")
	var ramp_air = Air.new()
	var ramp_racer = DummyRacer.new()
	var ramp_track = DummyTrack.new()
	ramp_track.ramps = [Vector2(4.0, 0.0)]
	ramp_racer.distance = 3.8
	ramp_air.step(ramp_racer, 1.0/60.0, ramp_track, false)
	check(not ramp_air.airborne and ramp_racer.height == 0.0, "no automatic jump")
	var slider = preload("res://racer.gd").new(0,true,null)
	slider.speed = 35
	var steer = {"gas":1.0,"brake":0.0,"look":false,"reset":false,"steer":1.0,"drift":true}
	var peak = 0.0
	for frame in 24:
		slider.drive(1.0/60,steer,track,false,35)
		slider.update(1.0/60,track,false)
		peak = maxf(peak,slider.height)
	check(peak>0.1 and peak<0.22 and not slider.air.airborne and slider.slide!=0,"one small drift hop")
	var driver = preload("res://racer.gd").new(0,true,null)
	driver.speed = 35
	driver.x = 8.4
	var cmd = {"gas":1.0,"brake":0.0,"look":false,"reset":false,"steer":0.0,"drift":false,"jump":true}
	for i in 12:
		driver.drive(1.0/60,cmd,track,false,35)
		driver.update(1.0/60,track,false)
	check(driver.speed==35 and driver.height>0,"hop clears rough ground")
	for i in 55:
		driver.drive(1.0/60,cmd,track,false,35)
		driver.update(1.0/60,track,false)
	check(driver.speed<33 and driver.height==0 and driver.vril==0,"held hop lands without Vril and ground drag resumes")
	print("AIR PASS" if failures == 0 else "AIR FAIL: %d" % failures)
	quit(failures)
