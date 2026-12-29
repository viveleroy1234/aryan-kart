extends Node
"""Keyboard and gamepad input for local and shared-party seats."""

## When exactly one gamepad is connected, assign it to player two instead of one.
@export var single_to_p2: bool = false:
	set(value):
		single_to_p2 = value
		_refresh_pads()
var solo := true

const STICK_DEADZONE := 0.12
const TRIGGER_DEADZONE := 0.08
const MENU_ENTER := 0.55
const MENU_EXIT := 0.35

var _assigned_pads: Array[int] = [-1, -1]
var _menu_axis_state: Dictionary = {}
var pads_ready := false
const HOP := 1
const FIRE := 2
var taps := {}
var triggers := {}

# A Bluetooth report burst can contain both press and release between ticks.
# Keep the edge for one sample, but always read continuous steering live.
func capture_pad(event: InputEvent) -> void:
	var bit := 0
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index==JOY_BUTTON_RIGHT_SHOULDER:
			bit = HOP
		elif event.button_index==JOY_BUTTON_LEFT_SHOULDER:
			bit = FIRE
	elif event is InputEventJoypadMotion and event.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
		bit = FIRE if event.axis==JOY_AXIS_TRIGGER_LEFT else HOP
		var held := int(triggers.get(event.device,0))
		if event.axis_value<=0.42:
			triggers[event.device] = held & ~bit
			return
		if held & bit:
			return
		triggers[event.device] = held | bit
	if bit:
		taps[event.device] = int(taps.get(event.device,0)) | bit

# This child runs after the main simulation, including on paused/menu ticks.
func _physics_process(_dt):
	taps.clear()

var left_drift := false
var right_drift := false

func _input(event):
	if event is InputEventKey and event.keycode==KEY_SHIFT:
		if event.location==KEY_LOCATION_LEFT:
			left_drift = event.pressed
		else:
			right_drift = event.pressed

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		left_drift = false
		right_drift = false
		taps.clear()
		triggers.clear()


func _ready() -> void:
	_refresh_pads()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	taps.erase(device)
	triggers.erase(device)
	_refresh_pads()
	if connected and not party_pads.is_empty() and not party_pads.has(device):
		var live = _connected()
		for i in party_pads.size():
			if party_pads[i]>=0 and not live.has(party_pads[i]):
				party_pads[i] = device
				break


func _connected() -> Array[int]:
	return Input.get_connected_joypads()

func _refresh_pads() -> void:
	pads_ready = true
	var connected: Array[int] = _connected()
	connected.sort()
	if connected.size() == 1:
		_assigned_pads[0] = -1 if single_to_p2 else connected[0]
		_assigned_pads[1] = connected[0] if single_to_p2 else -1
		return
	# Keep assignments that survived a reconnect, then fill open seats in device order.
	for i in range(2):
		if _assigned_pads[i] != -1 and not connected.has(_assigned_pads[i]):
			_assigned_pads[i] = -1
	for device in connected:
		if _assigned_pads.has(device):
			continue
		var seat := -1
		if connected.size() == 1 and single_to_p2:
			if _assigned_pads[1] == -1:
				seat = 1
		else:
			if _assigned_pads[0] == -1:
				seat = 0
			elif _assigned_pads[1] == -1:
				seat = 1
		if seat >= 0:
			_assigned_pads[seat] = device


func pad(i: int) -> int:
	if not party_pads.is_empty():
		return party_pads[i] if i>=0 and i<party_pads.size() else -1
	if i < 0 or i > 1:
		return -1
	if not pads_ready:
		_refresh_pads()
	return _assigned_pads[i]


func device_name(i: int) -> String:
	var device := pad(i)
	if device < 0:
		return "Keyboard"
	var name := Input.get_joy_name(device).strip_edges()
	return name if not name.is_empty() else "Gamepad %d" % (device + 1)


# Pin controllers for a shared-PC race. A missing pad must not silently
# transfer its seat to another player halfway through the race.
var party_pads = []

func assign_party(seats,devices):
	party_pads.clear()
	if seats<2:
		return
	party_pads.resize(seats)
	party_pads.fill(-1)
	var start = clampi(seats-devices.size(),0,2)
	for j in mini(devices.size(),seats-start):
		party_pads[start+j] = devices[j]

var blocked = false
var touch = []
var mobile = false

func sample(i: int) -> Dictionary:
	var result := {
		"steer": 0.0,
		"gas": 0.0,
		"brake": 0.0,
		"drift": false,
		"jump": false,
		"fire": false,
		"reset": false,
		"look": false,
	}
	if blocked or i < 0 or i >= maxi(2,party_pads.size()):
		return result

	var steer := 0.0
	var gas := 0.0
	var brake := 0.0
	if i == 0:
		steer = float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
		gas = float(Input.is_key_pressed(KEY_W))
		brake = float(Input.is_key_pressed(KEY_S))
		result.jump = Input.is_key_pressed(KEY_SPACE)
		result.drift = left_drift
		result["fire"] = Input.is_key_pressed(KEY_E)
		result["reset"] = Input.is_key_pressed(KEY_R)
		result["look"] = Input.is_key_pressed(KEY_Q)
		if solo:
			steer += float(Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_LEFT))
			gas = maxf(gas,float(Input.is_key_pressed(KEY_UP)))
			brake = maxf(brake,float(Input.is_key_pressed(KEY_DOWN)))
			result.drift = result.drift or Input.is_key_pressed(KEY_SHIFT)
			result.fire = result.fire or Input.is_key_pressed(KEY_CTRL)
			result.reset = result.reset or Input.is_key_pressed(KEY_BACKSPACE)
			result.look = result.look or Input.is_key_pressed(KEY_SLASH)
	elif i==1:
		# Arrows steer and accelerate/brake; right modifiers handle drift and fire.
		steer = float(Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_LEFT))
		gas = float(Input.is_key_pressed(KEY_UP))
		brake = float(Input.is_key_pressed(KEY_DOWN))
		result["drift"] = right_drift or Input.is_key_pressed(KEY_K)
		result["fire"] = Input.is_key_pressed(KEY_CTRL)
		result["reset"] = Input.is_key_pressed(KEY_BACKSPACE)
		result["look"] = Input.is_key_pressed(KEY_SLASH)
		result.jump = Input.is_key_pressed(KEY_J)

	var device := pad(i)
	if device >= 0:
		var stick := Input.get_joy_axis(device, JOY_AXIS_LEFT_X)
		if absf(stick) > STICK_DEADZONE:
			steer = stick_turn(stick)
		if Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_LEFT):
			steer = minf(steer, -1.0)
		if Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_RIGHT):
			steer = maxf(steer, 1.0)
		# Match the physical positions on a Switch controller, using Xbox labels.
		if Input.is_joy_button_pressed(device,JOY_BUTTON_B) or Input.is_joy_button_pressed(device,JOY_BUTTON_X):
			gas = 1.0
		if Input.is_joy_button_pressed(device,JOY_BUTTON_A):
			brake = 1.0
		var edges := int(taps.get(device,0))
		taps.erase(device)
		var hop = bool(edges & HOP) or Input.is_joy_button_pressed(device,JOY_BUTTON_RIGHT_SHOULDER) or Input.get_joy_axis(device,JOY_AXIS_TRIGGER_RIGHT)>0.42
		result.drift = result.drift or hop
		result.jump = result.jump or hop
		result.fire = result.fire or bool(edges & FIRE) or Input.is_joy_button_pressed(device,JOY_BUTTON_LEFT_SHOULDER) or Input.get_joy_axis(device,JOY_AXIS_TRIGGER_LEFT)>0.42
		result.reset = result.reset or Input.is_joy_button_pressed(device,JOY_BUTTON_RIGHT_STICK)
		result.look = result.look or Input.is_joy_button_pressed(device,JOY_BUTTON_Y)

	if i==0 and not touch.is_empty():
		if touch[2]!=0:
			steer = touch[2]
		if touch[3] and brake==0:
			gas = 1.0
		if touch[4]:
			brake = 1.0
			gas = 0.0
		var buttons = ["drift","fire","jump","look","reset"]
		for j in buttons.size():
			if touch[j+5]:
				result[buttons[j]] = true
	result["steer"] = clampf(steer, -1.0, 1.0)
	result["gas"] = clampf(gas, 0.0, 1.0)
	result["brake"] = clampf(brake, 0.0, 1.0)
	return result


# Continuous through the dead zone. Reserve a little travel at full lock
# for sticks that never report the exact endpoint.
static func stick_turn(value: float) -> float:
	var travel := clampf((absf(value)-STICK_DEADZONE)/(0.96-STICK_DEADZONE),0,1)
	return signf(value)*travel*lerpf(0.82,1.0,travel)


func _trigger_value(value: float) -> float:
	return clampf(value, 0.0, 1.0) if value > TRIGGER_DEADZONE else 0.0


func menu_event(event: InputEvent) -> String:
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return ""
		match key.keycode:
			KEY_LEFT, KEY_A: return "left"
			KEY_RIGHT, KEY_D: return "right"
			KEY_UP, KEY_W: return "up"
			KEY_DOWN, KEY_S: return "down"
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: return "accept"
			KEY_ESCAPE, KEY_BACKSPACE: return "back"
			KEY_P: return "pause"
		return ""
	if event is InputEventJoypadButton:
		var button_event := event as InputEventJoypadButton
		if not button_event.pressed:
			return ""
		match button_event.button_index:
			JOY_BUTTON_DPAD_LEFT: return "left"
			JOY_BUTTON_DPAD_RIGHT: return "right"
			JOY_BUTTON_DPAD_UP: return "up"
			JOY_BUTTON_DPAD_DOWN: return "down"
			JOY_BUTTON_A: return "accept"
			JOY_BUTTON_B: return "back"
			JOY_BUTTON_START: return "pause"
		return ""
	if event is InputEventJoypadMotion:
		return _menu_axis_event(event as InputEventJoypadMotion)
	return ""


func _menu_axis_event(motion: InputEventJoypadMotion) -> String:
	var axis := motion.axis
	if axis != JOY_AXIS_LEFT_X and axis != JOY_AXIS_LEFT_Y:
		return ""
	var key := "%d:%d" % [motion.device, axis]
	var previous := String(_menu_axis_state.get(key, ""))
	var value := motion.axis_value
	var next := ""
	if axis == JOY_AXIS_LEFT_X:
		if value <= -MENU_ENTER or (previous == "left" and value <= -MENU_EXIT):
			next = "left"
		elif value >= MENU_ENTER or (previous == "right" and value >= MENU_EXIT):
			next = "right"
	else:
		if value <= -MENU_ENTER or (previous == "up" and value <= -MENU_EXIT):
			next = "up"
		elif value >= MENU_ENTER or (previous == "down" and value >= MENU_EXIT):
			next = "down"
	_menu_axis_state[key] = next
	return next if next != previous else ""
