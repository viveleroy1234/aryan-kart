extends SubViewport

const GOLD = Color("ffe03f")
const SILVER = Color("c4d5e8")
const BRONZE = Color("e17848")
const DARK = Color("101a39")

func _box(parent: Node, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh = BoxMesh.new()
	mesh.size = size
	var node = MeshInstance3D.new()
	node.mesh = mesh
	var material = StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.roughness = 0.34
	material.metallic = 0.48
	node.material_override = material
	node.position = pos
	parent.add_child(node)
	return node

func present(game) -> void:
	size = Vector2i(640,350)
	own_world_3d = true
	transparent_bg = true
	var ranks = mini(3, game.standings.size())
	var heights = [2.0,1.35,1.05]
	var x_positions = [0.0,-3.85,3.85]
	var metals = [GOLD, SILVER, BRONZE]
	for i in ranks:
		var base = heights[i]
		_box(self, Vector3(3.35, base, 2.7), Vector3(x_positions[i], base*0.5, 0), DARK.lerp(metals[i],0.2))
		_box(self, Vector3(3.38, 0.13, 2.74), Vector3(x_positions[i], base+0.065, 0), metals[i])
		var r = game.standings[i]
		var model = game.Kart.new()
		add_child(model)
		var profile = game.profiles[r.slot] if r.human and r.slot<game.humans else null
		var face = game.admin.faces.get(r.model.stock)
		if game.lan.playing:
			profile = game.lan.members[game.lan.grid[r.slot]].profile
			face = profile.portrait
		model.build(r.model.car_id,profile,r.model.vehicle_id,r.model.stock,face)
		model.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(x_positions[i], base+0.15, 0.2))
		model.scale = Vector3.ONE * (1.0 if i==0 else 0.88)
		_box(self, Vector3(1.0,0.06,0.08), Vector3(x_positions[i],base+0.31,1.37), metals[i])
	var camera = Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 6.7
	camera.position = Vector3(0,5.1,18)
	camera.look_at(Vector3(0,2.7,0))
