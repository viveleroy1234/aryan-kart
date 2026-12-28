extends Node3D

const GOLD = Color("ffe03f")
const SILVER = Color("c4d5e8")
const BRONZE = Color("e17848")
const DARK = Color("101a39")

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh = BoxMesh.new()
	mesh.size = size
	var node = MeshInstance3D.new()
	node.mesh = mesh
	var material = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.34
	material.metallic = 0.48
	node.material_override = material
	node.position = pos
	parent.add_child(node)
	return node

func present(game) -> void:
	var ranks = mini(3, game.standings.size())
	var heights = [1.35, 2.0, 1.05]
	var x_positions = [-4.25, 0.0, 4.25]
	var metals = [SILVER, GOLD, BRONZE]
	for i in ranks:
		var base = heights[i]
		_box(self, Vector3(3.35, base, 2.7), Vector3(x_positions[i], base*0.5, 0), DARK.lerp(metals[i],0.2))
		_box(self, Vector3(3.38, 0.13, 2.74), Vector3(x_positions[i], base+0.065, 0), metals[i])
		var r = game.standings[i]
		var model = r.model
		model.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(x_positions[i], base+0.15, 0.2))
		model.scale = Vector3.ONE * (0.82 if i==1 else 0.72)
		_box(self, Vector3(1.0,0.06,0.08), Vector3(x_positions[i],base+0.31,1.37), metals[i])
	var world_env = WorldEnvironment.new()
	var environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("899bbd")
	environment.ambient_light_energy = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment = environment
	add_child(world_env)
	var key = OmniLight3D.new()
	key.position = Vector3(-3.5,8,5)
	key.light_color = Color("d9e8ff")
	key.light_energy = 1500
	key.omni_range = 24
	add_child(key)
	var rim = OmniLight3D.new()
	rim.position = Vector3(4.5,5,-4)
	rim.light_color = GOLD
	rim.light_energy = 950
	rim.omni_range = 20
	add_child(rim)
	var camera = game.cameras[0]
	camera.current = true
	camera.cull_mask = 0xfffff
	camera.transform = Transform3D(Basis.looking_at(Vector3(0,1.65,0)-Vector3(0,7.3,15), Vector3.UP), Vector3(0,7.3,15))
	camera.fov = 48
	camera.h_offset = 0
	camera.v_offset = 0
