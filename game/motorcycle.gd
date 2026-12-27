extends "res://bike_body.gd"

const TITLE = "Motorcycle"
const STATS = Vector4i(5,4,4,1)
const SIZE = Vector2(1.05,3.03)

func body():
	lean = 0.22
	seat = Vector3(0,0.17,0.25)
	build_bike(0.0)
