extends RefCounted

const Geo = preload("res://geometry.gd")
const AXLE = Basis(Vector3.FORWARD,PI/2)
const PIPE = Basis(Vector3.RIGHT,PI/2)
const DARK = Color("222333")
const RUBBER = Color("191923")
const STEEL = Color("a6b6c4")
const CREAM = Color("fff1cb")
const GOLD = Color("f5b64b")
const RED = Color("f54532")
var g = Geo.new()
var paint: Color
var kart
var right_hand
var seat := Vector3.ZERO
var lean := 0.045

func build(owner,colour):
	kart = owner
	paint = colour
	body()
	if g.vertices.size():
		g.finish(kart.shell)

# White edging follows the arms only. Leave the corner paint exposed.
func plus_mark(center,normal,width):
	var right = Vector3.UP.cross(normal)*width
	var up = Vector3.UP*width
	for layer in 2:
		var p = center+normal*layer*0.004
		var tint = Color.WHITE if layer==0 else Color.BLACK
		var half = 0.217 if layer==0 else 0.142
		for axis in [right,up]:
			var a = axis*0.5
			var b = (up if axis==right else right)*half
			g.quad(p-a-b,p+a-b,p+a+b,p-a+b,tint)

func pickup_mark(center,orientation,width):
	var badge = MeshInstance3D.new()
	badge.mesh = QuadMesh.new()
	badge.mesh.size = Vector2.ONE*width
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = preload("res://power_box.png")
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	badge.material_override = mat
	badge.transform = Transform3D(orientation,center)
	kart.shell.add_child(badge)

func body():
	pass

func animate(_dt,_r,_clock):
	pass

func box(x,y,z,w,h,d,col,tilt := 0.0):
	g.box(Vector3(x,y,z),Vector3(w,h,d),col,Basis(Vector3.RIGHT,tilt))

func oval(x,y,z,w,h,d,col):
	g.ball(Vector3(x,y,z),Vector3(w,h,d),col,10,6)

func rod(a: Vector3,b: Vector3,r: float,col,tip := -1.0):
	var axis = (b-a).normalized()
	var cross_axis = Vector3.RIGHT if absf(axis.y)>0.99 else Vector3.UP
	var basis = Basis.looking_at(-axis,cross_axis)*PIPE
	g.tube((a+b)*0.5,r,r if tip<0 else tip,a.distance_to(b),col,8,basis)

func wheel(x,z,r,width,steers := false,hub := STEEL):
	var mesh = Geo.new()
	mesh.tube(Vector3.ZERO,r,r,width,RUBBER,14,AXLE)
	for s in [-1,1]:
		var edge = s*width*0.5
		mesh.tube(Vector3(edge,0,0),r*0.69,r*0.69,0.024,hub,12,AXLE)
		mesh.tube(Vector3(edge+s*0.02,0,0),r*0.48,r*0.48,0.026,DARK,10,AXLE)
		mesh.tube(Vector3(edge+s*0.04,0,0),r*0.22,r*0.22,0.035,hub,6,AXLE)
		for j in 5:
			var rot = Basis(Vector3.RIGHT,TAU*j/5)
			mesh.box(rot*Vector3(edge+s*0.04,r*0.34,0),Vector3(0.018,r*0.34,r*0.095),hub,rot)
	var node = mesh.finish(kart.shell)
	node.position = Vector3(x,r,z)
	node.set_meta("steers",steers)
	kart.wheels.append(node)

func hands(x,y,z):
	if kart is Dictionary and kart.get("bare",false):
		return
	for side in [-1,1]:
		var body_mesh = g
		if side==1 and not kart is Dictionary:
			g = Geo.new()
		var hand = Vector3(x+0.36*side,y,z)
		rod(seat+Vector3(0.33*side,1.02,0),hand,0.126,paint)
		g.ball(hand,Vector3.ONE*0.144,CREAM,8,5)
		if g!=body_mesh:
			right_hand = g.finish(kart.shell)
			g = body_mesh
