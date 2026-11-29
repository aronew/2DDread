class_name TexGen
extends RefCounted
## Procedural textures for VFX (generated once at startup).


static func radial(size: int, stops: Array, colors: Array) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(stops)
	g.colors = PackedColorArray(colors)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = size
	t.height = size
	return t


static func glow() -> Texture2D:
	return radial(128, [0.0, 0.2, 0.55, 1.0], [Color(1, 1, 1, 1), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.15), Color(1, 1, 1, 0)])


static func core() -> Texture2D:
	return radial(64, [0.0, 0.35, 0.7, 1.0], [Color(1, 1, 1, 1), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.2), Color(1, 1, 1, 0)])


static func ring() -> Texture2D:
	return radial(256, [0.0, 0.72, 0.86, 0.93, 1.0],
		[Color(1, 1, 1, 0), Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])


static func shadow() -> Texture2D:
	return radial(128, [0.0, 0.5, 1.0], [Color(0, 0, 0, 0.75), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0)])


static func spark() -> Texture2D:
	var img := Image.create(12, 48, false, Image.FORMAT_RGBA8)
	for y in 48:
		for x in 12:
			var dx := (x - 5.5) / 5.5
			var fy := float(y) / 47.0
			var a := exp(-dx * dx * 4.0) * pow(maxf(0.0, 1.0 - absf(fy - 0.35) / 0.65), 1.5) * smoothstep(0.0, 0.12, fy) * smoothstep(0.0, 0.12, 1.0 - fy)
			img.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0, 1)))
	return ImageTexture.create_from_image(img)


static func noise_blob(size: int, seed_: int, softness := 0.35, threshold := 0.45, holes := false) -> Texture2D:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = 3.2 / size
	n.fractal_octaves = 4
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := size * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x - c, y - c).length() / c
			var v := n.get_noise_2d(x, y) * 0.5 + 0.5
			var shape := 1.0 - d + (v - 0.5) * 0.9
			var a := smoothstep(threshold - softness * 0.5, threshold + softness * 0.5, shape)
			if holes:
				a *= smoothstep(0.25, 0.55, v + (1.0 - d) * 0.4)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


static func smoke(size: int, seed_: int) -> Texture2D:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = 4.0 / size
	n.fractal_octaves = 3
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := size * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x - c, y - c).length() / c
			var v := n.get_noise_2d(x, y) * 0.5 + 0.5
			var a := clampf((1.0 - d) * 1.6, 0, 1) * (0.45 + v * 0.75)
			a = clampf(a * (1.0 - d * d), 0, 1)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


static func shard() -> Texture2D:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var pts := [Vector2(8, 0), Vector2(15, 6), Vector2(10, 15), Vector2(1, 9)]
	for y in 16:
		for x in 16:
			var p := Vector2(x + 0.5, y + 0.5)
			if Geometry2D.is_point_in_polygon(p, PackedVector2Array(pts)):
				var shade := 0.7 + 0.3 * (1.0 - float(y) / 16.0)
				img.set_pixel(x, y, Color(shade, shade, shade, 1))
	return ImageTexture.create_from_image(img)


## Muzzle flash: bright core with n spikes, pointing along +X.
static func flash(spikes := 5) -> Texture2D:
	var w := 128
	var hgt := 64
	var img := Image.create(w, hgt, false, Image.FORMAT_RGBA8)
	for y in hgt:
		for x in w:
			var p := Vector2(x - 20.0, (y - hgt * 0.5))
			var ang := atan2(p.y, maxf(p.x, 0.001))
			var r := p.length()
			var lobe := pow(maxf(0.0, cos(ang * spikes * 0.5)), 6.0)
			var reach := 14.0 + 30.0 * lobe + (90.0 * exp(-ang * ang * 30.0))
			var a := clampf(1.0 - r / reach, 0, 1)
			a = pow(a, 1.4)
			if p.x < 0:
				a *= clampf(1.0 + p.x / 14.0, 0, 1)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


## Crescent slash arc for melee, opening toward +X.
## A centred star with thin rays (a lens-flare cross): the white-hot heart of a muzzle
## flash or a kill pop.
static func star(spikes := 4) -> Texture2D:
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := size * 0.5
	for y in size:
		for x in size:
			var p := Vector2(x - c + 0.5, y - c + 0.5)
			var r := p.length() / c
			var ang := atan2(p.y, p.x)
			var ray := pow(absf(cos(ang * spikes * 0.5)), 40.0)
			var a := exp(-r * r * 30.0) + ray * clampf(1.0 - r, 0, 1) * 0.9
			img.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0, 1)))
	return ImageTexture.create_from_image(img)


static func slash() -> Texture2D:
	var size := 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size * 0.5, size * 0.5)
	for y in size:
		for x in size:
			var p := Vector2(x, y) - c
			var r := p.length() / (size * 0.5)
			var ang := atan2(p.y, p.x)
			var band := exp(-pow((r - 0.82) / 0.09, 2.0))
			var arc := clampf(1.0 - absf(ang) / 1.35, 0, 1)
			var tip := pow(arc, 0.6)
			var a := band * tip * (0.6 + 0.4 * (1.0 - absf(ang) / 1.35))
			img.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0, 1)))
	return ImageTexture.create_from_image(img)


## ONE tongue of burning gas for a muzzle flash, root at the left edge, tip to the right:
## swells past the crown, tapers to a torn tip, leans and wanders, one flank smooth and
## one shredded, turbulent inside. Deliberately one-sided: VFX.muzzle stamps a few at
## uneven angles, so there is never a radial starburst. A port of Claude of Duty's
## FLASH_LOBE painter (github.com/mshumer/claude-of-duty, src/fx/atlas.js, MIT). Heat is
## baked as brightness (white root, dimmer sooty tip); the gun's colour is the modulate.
static func flash_lobe(seed_: int, size := 96) -> Texture2D:
	var nz := FastNoiseLite.new()
	nz.seed = seed_
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nz.fractal_type = FastNoiseLite.FRACTAL_FBM
	nz.fractal_octaves = 4
	nz.frequency = 0.35
	var fbm := func(a: float, b: float) -> float: return clampf(0.5 + 0.75 * nz.get_noise_2d(a, b), 0.0, 1.0)
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for py in size:
		for px in size:
			var x := (px + 0.5) / size * 2.0 - 1.0
			var y := ((py + 0.5) / size * 2.0 - 1.0) * 1.7   # a slimmer tongue than the square tile
			var u := clampf((x + 1.0) * 0.5, 0.0, 1.0)
			var swell := pow(u + 0.02, 0.5) * pow(1.0 - u, 0.7)
			var lean: float = 0.26 * u * u - 0.07 * u + 0.2 * (float(fbm.call(u * 2.4 + 4.1, 8.3)) - 0.5) * u
			var w := 0.04 + 1.5 * swell
			var shear: float = fbm.call(u * 4.6 - 3.3, y * 2.2 + 1.9)
			var flank := smoothstep(0.0, 0.5, (y - lean) / maxf(w, 0.001))
			w *= 1.0 - flank * (1.0 - shear) * 0.5
			var q: float = (y - lean) / maxf(w, 0.001)
			var a := exp(-q * q * 2.0)
			var frag: float = fbm.call(u * 6.8 + 12.7, y * 4.4 - 6.4)
			a *= 1.0 - smoothstep(0.46, 1.0, u) * (1.0 - frag) * 1.5
			a *= 0.72 + 0.46 * fbm.call(u * 7.9 - 8.1, y * 3.6 + 15.2)
			a *= smoothstep(-1.0, -0.86, x) * smoothstep(1.0, 0.86, u)
			a += exp(-((x + 0.8) * (x + 0.8) * 13.0 + y * y * 30.0)) * 0.85
			var edge := clampf(absf(q) * 0.72, 0.0, 1.0)
			var heat := 1.0 - clampf(smoothstep(0.02, 0.72, u) * 0.6 + edge * 0.3, 0.0, 1.0)
			var soot := smoothstep(0.62, 1.0, u) * 0.34
			var v := clampf((0.45 + 0.55 * heat) * (1.0 - soot), 0.0, 1.0)
			# never touch the tile's border (a clipped edge glows as a hard rectangle)
			a *= smoothstep(1.7, 1.36, absf(y)) * smoothstep(-1.0, -0.9, x) * smoothstep(1.0, 0.9, x)
			img.set_pixel(px, py, Color(v, v, v, clampf(a, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


## The choked, boiling gas ball at the muzzle crown: a lumpy (never round) silhouette with a
## churning interior, hottest in the middle.
static func flash_core(seed_: int, size := 64) -> Texture2D:
	var nz := FastNoiseLite.new()
	nz.seed = seed_
	nz.fractal_octaves = 3
	nz.frequency = 0.35
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for py in size:
		for px in size:
			var x := (px + 0.5) / size * 2.0 - 1.0
			var y := (py + 0.5) / size * 2.0 - 1.0
			var r := sqrt(x * x + y * y)
			var ang := atan2(y, x)
			var lump := clampf(0.5 + 0.75 * nz.get_noise_2d(cos(ang) * 1.7 + 30.0, sin(ang) * 1.7 + 9.0), 0.0, 1.0)
			var rad := 0.55 + 0.35 * lump
			var a := clampf(1.0 - r / rad, 0.0, 1.0)
			a = pow(a, 0.8) * (0.8 + 0.4 * (0.5 + 0.5 * nz.get_noise_2d(x * 3.0, y * 3.0)))
			var v := clampf(1.0 - r * 0.6, 0.0, 1.0)
			a *= smoothstep(1.0, 0.85, r)
			img.set_pixel(px, py, Color(v, v, v, clampf(a, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


## Ice shards for the frozen shore's shatter kills: an atlas of 4 slivers (32 px each, side
## by side), inked like the paintings: a dark outline, two flat facets (a pale lit face and
## a deeper blue one) and a white glint along the lit edge. Particles pick a frame at random.
static func ice_shards() -> Texture2D:
	var fw := 32
	var n := 4
	var img := Image.create(fw * n, fw, false, Image.FORMAT_RGBA8)
	var shapes := [
		[Vector2(16, 1), Vector2(22, 10), Vector2(18, 30), Vector2(11, 14)],
		[Vector2(4, 8), Vector2(27, 3), Vector2(30, 12), Vector2(9, 22)],
		[Vector2(14, 2), Vector2(26, 18), Vector2(15, 30), Vector2(5, 17)],
		[Vector2(3, 26), Vector2(12, 4), Vector2(21, 6), Vector2(29, 28), Vector2(16, 22)],
	]
	var ink := Color(0.04, 0.06, 0.12, 1.0)
	var lit := Color(0.86, 0.97, 1.0, 1.0)
	var deep := Color(0.36, 0.62, 0.86, 1.0)
	for k in n:
		var pts := PackedVector2Array(shapes[k])
		var c := Vector2.ZERO
		for q in pts:
			c += q
		c /= pts.size()
		# the facet split: a line through the centre, the side toward the upper left is lit
		var a0: Vector2 = pts[0]
		var a2: Vector2 = pts[2]
		var split := (a2 - a0).normalized()
		for y in fw:
			for x in fw:
				var p := Vector2(x + 0.5, y + 0.5)
				var inside := Geometry2D.is_point_in_polygon(p, pts)
				var d := 99.0
				for i in pts.size():
					var e := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[(i + 1) % pts.size()])
					d = minf(d, p.distance_to(e))
				if not inside and d > 1.6:
					continue
				var col: Color
				if not inside or d < 1.5:
					col = ink
				else:
					var side := split.cross(p - c)
					col = lit if side < 0.0 else deep
					# a soft gradient across each facet so they read as glassy, not flat paper
					col = col.lerp(Color.WHITE, clampf(1.0 - (p - pts[0]).length() / 30.0, 0.0, 1.0) * 0.35)
					if d < 3.0 and side < 0.0:
						col = Color(1, 1, 1, 1)   # the glint along the lit edge
				var a := 1.0 if inside else clampf(1.6 - d, 0.0, 1.0)
				img.set_pixel(k * fw + x, y, Color(col.r, col.g, col.b, a))
	return ImageTexture.create_from_image(img)


## Hoarfrost left on the floor where something froze and shattered: a pale patch with
## crystal needles branching out of it (white; the caller tints it).
static func frost_decal(size: int, seed_: int) -> Texture2D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size, size) * 0.5
	var nz := FastNoiseLite.new()
	nz.seed = seed_
	nz.frequency = 5.0 / size
	var segs: Array = []   # [a, b, width]
	var arms := 11
	for i in arms:
		var ang := TAU * i / arms + rng.randf_range(-0.2, 0.2)
		var dir := Vector2.from_angle(ang)
		var arm_l := size * rng.randf_range(0.28, 0.48)
		var a := c + dir * size * 0.08
		var b := c + dir * arm_l
		segs.append([a, b, 1.6])
		# side needles, shorter toward the tip
		var nb := rng.randi_range(2, 4)
		for j in nb:
			var t := rng.randf_range(0.3, 0.85)
			var p := a.lerp(b, t)
			for sgn in [-1.0, 1.0]:
				var bd := dir.rotated(sgn * rng.randf_range(0.6, 0.95))
				segs.append([p, p + bd * arm_l * (1.0 - t) * rng.randf_range(0.35, 0.6), 1.0])
	# needles stamped along each segment (cheap: no per-pixel distance to every segment)
	var nd := PackedFloat32Array()
	nd.resize(size * size)
	for s in segs:
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var w: float = s[2]
		var steps := int(a.distance_to(b) * 2.0) + 1
		for k in steps + 1:
			var p: Vector2 = a.lerp(b, float(k) / steps)
			for oy in range(-2, 3):
				for ox in range(-2, 3):
					var x := int(p.x) + ox
					var y := int(p.y) + oy
					if x < 0 or y < 0 or x >= size or y >= size:
						continue
					var d := Vector2(x + 0.5, y + 0.5).distance_to(p)
					var v := clampf(w - d + 0.5, 0.0, 1.0)
					if v > nd[y * size + x]:
						nd[y * size + x] = v
	for y in size:
		for x in size:
			var p := Vector2(x + 0.5, y + 0.5)
			var r := (p - c).length() / (size * 0.5)
			var v := nz.get_noise_2d(x, y) * 0.5 + 0.5
			# the frosted patch: dense in the middle, broken up by noise
			var patch := clampf((0.42 - r + (v - 0.5) * 0.35) * 4.0, 0.0, 1.0) * 0.55
			var a := clampf(maxf(patch, nd[y * size + x] * 0.85) * clampf((1.0 - r) * 3.0, 0.0, 1.0), 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)
