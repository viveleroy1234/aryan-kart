extends RefCounted

const W := 48
const H := 64

static func tree(theme: String, leaf: Color) -> QuadMesh:
	var image := Image.create(W, H, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var kind := theme.to_lower()
	var palette := _palette(leaf)
	for y in H:
		for x in W:
			var color := Color(0, 0, 0, 0)
			if kind.contains("palm") or kind.contains("jungle"):
				color = _palm_pixel(x, y, palette)
			elif kind.contains("pine") or kind.contains("snow"):
				color = _pine_pixel(x, y, palette)
			else:
				color = _oak_pixel(x, y, palette)
			if color.a > 0.0:
				image.set_pixel(x, y, color)
	var texture := ImageTexture.create_from_image(image)
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = 0.45
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	var mesh := QuadMesh.new()
	mesh.size = Vector2(7.0, 9.0)
	mesh.center_offset = Vector3(0, 4.5, 0)
	mesh.material = material
	return mesh

static func _palette(base: Color) -> Array[Color]:
	var dark := Color(base.r * 0.42, base.g * 0.48, base.b * 0.52, 1.0)
	var shade := Color(base.r * 0.70, base.g * 0.74, base.b * 0.76, 1.0)
	var bright := Color(minf(base.r * 1.2 + 0.05, 1.0), minf(base.g * 1.16 + 0.04, 1.0), minf(base.b * 1.12 + 0.03, 1.0), 1.0)
	var sun := Color(minf(base.r * 1.42 + 0.12, 1.0), minf(base.g * 1.32 + 0.12, 1.0), minf(base.b * 1.24 + 0.08, 1.0), 1.0)
	return [dark, shade, base, bright, sun]

static func _oak_pixel(x: int, y: int, colors: Array[Color]) -> Color:
	if y >= 45 and y < 63 and x >= 20 and x <= 27:
		if x == 20 or x == 27 or y > 60:
			return colors[0]
		if x <= 22:
			return colors[3]
		if (x + y) % 4 == 0:
			return colors[1]
		return Color(0.39, 0.20, 0.10)
	var inside := false
	var shadow := false
	var lobes := [Vector3(24, 17, 15), Vector3(13, 23, 10), Vector3(35, 23, 10), Vector3(17, 34, 11), Vector3(31, 34, 12), Vector3(24, 29, 15)]
	for lobe in lobes:
		if _ellipse(x, y, lobe.x, lobe.y, lobe.z, lobe.z * 0.78):
			inside = true
			if _ellipse(x - 2, y - 2, lobe.x, lobe.y, lobe.z + 1, lobe.z * 0.8):
				shadow = true
	if not inside:
		if shadow and y > 37 and y < 47 and x > 9 and x < 39:
			return colors[0]
		return Color(0, 0, 0, 0)
	if not _oak_inside(x - 1, y, lobes) or not _oak_inside(x + 1, y, lobes) or not _oak_inside(x, y - 1, lobes) or not _oak_inside(x, y + 1, lobes):
		return colors[0]
	if (x + y * 3) % 11 == 0:
		return colors[0]
	if y < 25 and x < 30 and (x * 3 + y * 5) % 7 < 3:
		return colors[4]
	if (x * 7 + y * 3) % 13 < 4:
		return colors[3]
	if (x + y * 2) % 9 < 2:
		return colors[1]
	return colors[2]

static func _oak_inside(x: int, y: int, lobes: Array) -> bool:
	for lobe in lobes:
		if _ellipse(x, y, lobe.x, lobe.y, lobe.z, lobe.z * 0.78):
			return true
	return false

static func _pine_pixel(x: int, y: int, colors: Array[Color]) -> Color:
	if y >= 34 and y < 63 and x >= 21 and x <= 26:
		if x == 21 or x == 26:
			return colors[0]
		return Color(0.38, 0.22, 0.12)
	if y < 5 or y > 47:
		return Color(0, 0, 0, 0)
	var width := 5.0 + float(y - 5) * 0.76
	var cx := 24.0 + float(((y / 7) % 2) * 2 - 1)
	var edge := absf(float(x) - cx) <= width
	var notch := false
	for tier in 5:
		var ty = 9 + tier * 8
		if y >= ty and y <= ty + 4:
			var tw := minf(22.0, 7.0 + float(tier) * 4.2)
			if absf(float(x) - 24.0) > tw - float((y - ty) * 2):
				notch = true
	if not edge or notch:
		return Color(0, 0, 0, 0)
	if absf(float(x) - cx) > width - 2.0:
		return colors[0]
	if (x + y * 2) % 12 < 3:
		return colors[4]
	if (x * 5 + y) % 9 < 3:
		return colors[3]
	if (y + x) % 7 < 2:
		return colors[1]
	return colors[2]

static func _palm_pixel(x: int, y: int, colors: Array[Color]) -> Color:
	if y >= 15 and y < 63 and absf(float(x) - (24.0 + float(y - 15) * 0.11)) < 3.0:
		if x == 22 or x == 26:
			return colors[0]
		if x < 24:
			return Color(0.70, 0.39, 0.16)
		return Color(0.42, 0.22, 0.11)
	if y > 39 or y < 4:
		return Color(0, 0, 0, 0)
	var cx := 24.0 + float(y - 15) * 0.08
	var dy := float(y - 16)
	var best := 999.0
	var arm := -1
	var dirs := [Vector2(-1.0, -0.65), Vector2(-0.75, -1.0), Vector2(-0.35, -1.0), Vector2(0.3, -1.0), Vector2(0.72, -0.85), Vector2(1.0, -0.55), Vector2(0.9, -0.2)]
	for i in dirs.size():
		var direction: Vector2 = dirs[i]
		var along := (Vector2(float(x) - cx, dy)).dot(direction.normalized())
		var span := direction.length() * 18.0
		if along < -1.0 or along > span:
			continue
		var nearest := Vector2(cx, 16.0) + direction.normalized() * along
		var distance := Vector2(float(x), float(y)).distance_to(nearest)
		var thickness := 2.2 - along / span
		if distance <= thickness and distance < best:
			best = distance
			arm = i
	if arm < 0:
		return Color(0, 0, 0, 0)
	if best > 1.35:
		return colors[0]
	if (x * 3 + y * 2 + arm) % 8 < 3:
		return colors[4]
	if (x + y + arm) % 6 == 0:
		return colors[1]
	return colors[2]

static func _ellipse(x: int, y: int, cx: float, cy: float, rx: float, ry: float) -> bool:
	var dx := (float(x) - cx) / rx
	var dy := (float(y) - cy) / ry
	return dx * dx + dy * dy <= 1.0
