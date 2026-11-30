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


## Ice shards for the frozen shore's shatter kills: an atlas of 6 crystal slivers (48 px
## each, side by side), inked like the paintings: a heavy dark outline, faceted like cut
## crystal (a fan of facets from an off-centre apex, each shaded by how it faces the light
## from the upper left, quantised to three cel bands: deep indigo-blue, mid ice, pale lit),
## thin ink lines between facets and a white glint on the edges facing the light.
## Particles pick a frame at random.
static func ice_shards() -> Texture2D:
	var fw := 48
	var shapes := [
		[Vector2(24, 2), Vector2(33, 15), Vector2(28, 45), Vector2(16, 22)],
		[Vector2(4, 13), Vector2(40, 4), Vector2(45, 18), Vector2(13, 33)],
		[Vector2(21, 3), Vector2(39, 26), Vector2(22, 45), Vector2(7, 25)],
		[Vector2(4, 40), Vector2(17, 6), Vector2(32, 9), Vector2(44, 42), Vector2(24, 33)],
		[Vector2(10, 10), Vector2(38, 14), Vector2(30, 30), Vector2(12, 38)],
		[Vector2(22, 4), Vector2(30, 10), Vector2(26, 44), Vector2(19, 30)],
	]
	var n := shapes.size()
	var img := Image.create(fw * n, fw, false, Image.FORMAT_RGBA8)
	var ink := Color(0.03, 0.04, 0.1, 1.0)
	var bands := [Color(0.18, 0.3, 0.58), Color(0.45, 0.72, 0.92), Color(0.82, 0.95, 1.0)]
	var light := Vector2(-0.7, -0.7).normalized()
	for k in n:
		var pts := PackedVector2Array(shapes[k])
		var m := pts.size()
		var c := Vector2.ZERO
		for q in pts:
			c += q
		c /= m
		var apex := c + (pts[0] - c) * 0.25   # the facets meet a little toward the tip
		for y in fw:
			for x in fw:
				var p := Vector2(x + 0.5, y + 0.5)
				var inside := Geometry2D.is_point_in_polygon(p, pts)
				var d := 99.0
				var near_e := 0
				for i in m:
					var e := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[(i + 1) % m])
					var dd := p.distance_to(e)
					if dd < d:
						d = dd
						near_e = i
				if not inside and d > 2.6:
					continue
				var col: Color
				var a := 1.0 if inside else clampf(2.6 - d, 0.0, 1.0)
				if not inside or d < 2.2:
					col = ink
				else:
					# which facet: the fan sector (apex, pts[i], pts[i+1]) holding p
					var f := 0
					var spoke := 99.0
					for i in m:
						if Geometry2D.point_is_inside_triangle(p, apex, pts[i], pts[(i + 1) % m]):
							f = i
						var sp := Geometry2D.get_closest_point_to_segment(p, apex, pts[i])
						spoke = minf(spoke, p.distance_to(sp))
					var ed: Vector2 = pts[(f + 1) % m] - pts[f]
					var nrm := Vector2(ed.y, -ed.x).normalized()
					if nrm.dot((pts[f] + pts[(f + 1) % m]) * 0.5 - c) < 0.0:
						nrm = -nrm   # outward, whatever the winding
					var lit := nrm.dot(light) * 0.5 + 0.5
					col = bands[clampi(int(lit * 3.0), 0, 2)]
					if spoke < 0.9:
						col = col.lerp(ink, 0.55)   # thin ink between facets
					var en: Vector2 = pts[(near_e + 1) % m] - pts[near_e]
					var enrm := Vector2(en.y, -en.x).normalized()
					if enrm.dot((pts[near_e] + pts[(near_e + 1) % m]) * 0.5 - c) < 0.0:
						enrm = -enrm
					if d < 4.0 and enrm.dot(light) > 0.3:
						col = Color(1, 1, 1)        # the glint along an edge facing the light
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
