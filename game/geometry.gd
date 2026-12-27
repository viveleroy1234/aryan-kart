extends RefCounted

# Batch atlas geometry into one draw call per chunk. Lighting is
# baked per face so the second viewport needs no extra lighting passes.
var vertices := PackedVector3Array()
var colors := PackedColorArray()
var uv := PackedVector2Array()
const Tiles = preload("res://tiles.gd")
const FLAT = Vector2(0.125,0.25)
var frame := Transform3D.IDENTITY
const SUN = Vector3(-0.49,0.82,0.28)

func tri(a: Vector3,b: Vector3,c: Vector3,col: Color):
	vertices.append(frame*a)
	vertices.append(frame*b)
	vertices.append(frame*c)
	colors.append(col)
	colors.append(col)
	colors.append(col)
	uv.append(FLAT)
	uv.append(FLAT)
	uv.append(FLAT)

func tile(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color,id: int,start: float,end: float,rotate := false):
	quad(a,b,c,d,col)
	var base = Vector2((id%4)*64+0.5,(id/4)*64+0.5)
	var pts = [Vector2(0,start),Vector2(1,start),Vector2(1,end),Vector2(0,end)]
	var k = uv.size()-6
	for index in [0,1,2,0,2,3]:
		var p = pts[index]
		uv[k] = (base+(Vector2(p.y,p.x) if rotate else p)*63)/Vector2(256,128)
		k += 1

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color):
	tri(a,b,c,col)
	tri(a,c,d,col)

func box(p: Vector3, size: Vector3, col: Color, rot := Basis.IDENTITY):
	var x = rot.x * size.x * 0.5
	var y = rot.y * size.y * 0.5
	var z = rot.z * size.z * 0.5
	quad(p-x+y-z,p+x+y-z,p+x+y+z,p-x+y+z,col.lightened(0.09))
	quad(p-x-y-z,p+x-y-z,p+x-y+z,p-x-y+z,col.darkened(0.48))
	for s in [-1,1]:
		var q = p+x*s
		quad(q-y-z,q+y-z,q+y+z,q-y+z,col.darkened(0.24+s*0.12))
		q = p+z*s
		quad(q-y-x,q+y-x,q+y+x,q-y+x,col.darkened(0.14-s*0.06))

func tube(p: Vector3, r: float, top: float, height: float, col: Color, sides := 10, rot := Basis.IDENTITY):
	var a = p-rot.y*height*0.5
	var b = p+rot.y*height*0.5
	var u = rot.x
	for i in sides:
		var t = TAU*(i+1)/sides
		var v = rot.x*cos(t)+rot.z*sin(t)
		var shade = ((u+v).normalized()*height + rot.y*(r-top)).normalized()
		var tint = col.darkened(0.28-0.27*shade.dot(SUN))
		quad(a+u*r,b+u*top,b+v*top,a+v*r,tint)
		if top > 0:
			tri(b,b+u*top,b+v*top,col.lightened(0.05))
		tri(a,a+u*r,a+v*r,col.darkened(0.43))
		u = v

func ball(p: Vector3, r: Vector3, col: Color, sides := 10, rings := 6):
	for j in rings:
		var h = PI*(float(j)/rings-0.5)
		var k = h+PI/rings
		var u = Vector3.RIGHT
		for i in sides:
			var t = TAU*(i+1)/sides
			var v = Vector3(cos(t),0,sin(t))
			var a = u*cos(h)+Vector3.UP*sin(h)
			var b = u*cos(k)+Vector3.UP*sin(k)
			var c = v*cos(k)+Vector3.UP*sin(k)
			var d = v*cos(h)+Vector3.UP*sin(h)
			quad(p+a*r,p+b*r,p+c*r,p+d*r,col)
			var idx = colors.size()-6
			for n in [a,b,c,a,c,d]:
				var f = n.dot(SUN)
				var shine = maxf(0,n.dot(Vector3(-0.43,0.68,-0.594)))
				colors[idx] = col.darkened(0.31-0.31*f).lightened(pow(shine,14)*0.55)
				idx += 1
			u = v

func finish(parent: Node, limit := 0.0) -> MeshInstance3D:
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_texture = Tiles.texture()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var result = MeshInstance3D.new()
	result.mesh = ArrayMesh.new()
	result.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	result.material_override = mat
	result.visibility_range_end = limit
	parent.add_child(result)
	vertices.clear()
	colors.clear()
	uv.clear()
	return result
