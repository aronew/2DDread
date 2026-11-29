class_name GradeLut
extends RefCounted
## A colour grade, computed (no .cube files): a 33³ lookup table the post shader runs the
## finished frame through. Ported from Claude of Duty's procedural grade
## (github.com/mshumer/claude-of-duty, src/render/lut.js, MIT), a colourist's chain in
## display space:
##   ASC-CDL slope/offset/power per channel -> split tone (shadow and highlight tints) ->
##   saturation about luminance -> highlight desaturation (film shoulder) -> a contrast S-curve
##   pivoted on mid grey with a slight toe lift and a normalised soft shoulder.
## One preset per shore (World.SHORES), so each place has its own mood; the owner asked
## for this after seeing that project (2026-11-29). Built once per preset and cached.

const SIZE := 33
const LUM := Vector3(0.2126, 0.7152, 0.0722)

const PRESETS := {
	# neutral: the grade off (identity), for comparison
	"none": {"identity": true},
	# the temple: cool green-teal shadows, warm gold candle highlights, a touch of contrast
	"temple": {
		"slope": Vector3(0.98, 1.0, 0.99), "offset": Vector3(-0.006, 0.0, 0.0), "power": Vector3(1.02, 1.0, 1.0),
		"shadow_tint": Vector3(-0.01, 0.018, 0.02), "highlight_tint": Vector3(0.03, 0.016, -0.012),
		"saturation": 1.12, "contrast": 1.18, "pivot": 0.42, "highlight_desat": 0.08,
		"toe": 0.006, "shoulder": 0.7, "shoulder_soft": 1.0,
	},
	# the Phlegethon: ember-hot highlights, deep plum shadows, rich and contrasty
	"phlegethon": {
		"slope": Vector3(1.02, 0.98, 0.96), "offset": Vector3(0.0, -0.006, 0.0), "power": Vector3(1.0, 1.03, 1.0),
		"shadow_tint": Vector3(0.012, -0.004, 0.03), "highlight_tint": Vector3(0.035, 0.012, -0.02),
		"saturation": 1.15, "contrast": 1.22, "pivot": 0.42, "highlight_desat": 0.1,
		"toe": 0.008, "shoulder": 0.72, "shoulder_soft": 1.0,
	},
	# the forge: smoky bronze, hot orange highlights, deep brown-violet shadows
	"forge": {
		"slope": Vector3(1.03, 0.99, 0.94), "offset": Vector3(0.0, -0.004, -0.006), "power": Vector3(1.0, 1.02, 1.04),
		"shadow_tint": Vector3(0.016, 0.0, 0.02), "highlight_tint": Vector3(0.04, 0.018, -0.024),
		"saturation": 1.12, "contrast": 1.2, "pivot": 0.42, "highlight_desat": 0.12,
		"toe": 0.008, "shoulder": 0.72, "shoulder_soft": 1.0,
	},
	# Cocytus, the frozen shore: icy cyan highlights, deep indigo shadows, whites that go
	# pale blue rather than warm, a crisp contrast
	"cocytus": {
		"slope": Vector3(0.94, 1.0, 1.07), "offset": Vector3(-0.006, 0.0, 0.01), "power": Vector3(1.04, 1.0, 0.97),
		"shadow_tint": Vector3(0.006, 0.004, 0.04), "highlight_tint": Vector3(-0.02, 0.012, 0.03),
		"saturation": 1.06, "contrast": 1.2, "pivot": 0.42, "highlight_desat": 0.16,
		"toe": 0.01, "shoulder": 0.72, "shoulder_soft": 1.0,
	},
	# the hub: violet dusk, soft, a little lifted, warm lamp highlights
	"hub": {
		"slope": Vector3(0.99, 0.98, 1.02), "offset": Vector3(0.0, 0.0, 0.004), "power": Vector3(1.0, 1.0, 0.98),
		"shadow_tint": Vector3(0.012, 0.0, 0.03), "highlight_tint": Vector3(0.03, 0.018, -0.006),
		"saturation": 1.08, "contrast": 1.1, "pivot": 0.45, "highlight_desat": 0.08,
		"toe": 0.012, "shoulder": 0.72, "shoulder_soft": 1.0,
	},
}

static var _cache := {}


static func texture(preset: String) -> ImageTexture3D:
	if not PRESETS.has(preset):
		preset = "none"
	if _cache.has(preset):
		return _cache[preset]
	var g: Dictionary = PRESETS[preset]
	var ident: bool = g.get("identity", false)
	var sh := {}
	if not ident:
		sh = _shoulder(g)
	var images: Array[Image] = []
	for z in SIZE:
		var data := PackedByteArray()
		data.resize(SIZE * SIZE * 3)
		var p := 0
		for y in SIZE:
			for x in SIZE:
				var c := Vector3(x, y, z) / float(SIZE - 1)
				var o := c if ident else _apply(c, g, sh)
				data[p] = int(roundf(clampf(o.x, 0.0, 1.0) * 255.0))
				data[p + 1] = int(roundf(clampf(o.y, 0.0, 1.0) * 255.0))
				data[p + 2] = int(roundf(clampf(o.z, 0.0, 1.0) * 255.0))
				p += 3
		images.append(Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGB8, data))
	var tex := ImageTexture3D.new()
	tex.create(Image.FORMAT_RGB8, SIZE, SIZE, SIZE, false, images)
	_cache[preset] = tex
	return tex


static func _shoulder(g: Dictionary) -> Dictionary:
	var k := clampf(g["shoulder"], 0.05, 0.98)
	var s := maxf(0.001, g["shoulder_soft"])
	var c_max: float = g["pivot"] * pow(1.0 / g["pivot"], g["contrast"])
	var norm := 1.0 - exp(-maxf(c_max - k, 0.001) / s)
	return {"k": k, "s": s, "norm": norm}


static func _apply(c: Vector3, g: Dictionary, sh: Dictionary) -> Vector3:
	var slope: Vector3 = g["slope"]
	var off: Vector3 = g["offset"]
	var pw: Vector3 = g["power"]
	# ASC CDL
	var r := pow(maxf(0.0, c.x * slope.x + off.x), pw.x)
	var gg := pow(maxf(0.0, c.y * slope.y + off.y), pw.y)
	var b := pow(maxf(0.0, c.z * slope.z + off.z), pw.z)
	# split toning by luminance
	var l := Vector3(r, gg, b).dot(LUM)
	var sw := pow(1.0 - minf(1.0, l), 2.2)
	var hw := pow(minf(1.0, l), 2.0)
	var st: Vector3 = g["shadow_tint"]
	var ht: Vector3 = g["highlight_tint"]
	var v := Vector3(r, gg, b) + st * sw + ht * hw
	# saturation about luminance
	var l2 := v.dot(LUM)
	v = Vector3(l2, l2, l2) + (v - Vector3(l2, l2, l2)) * float(g["saturation"])
	# highlights lose saturation the way film does
	var hd: float = g["highlight_desat"] * pow(clampf(l2, 0.0, 1.0), 3.0)
	v += (Vector3(l2, l2, l2) - v) * hd
	return Vector3(_scurve(v.x, g, sh), _scurve(v.y, g, sh), _scurve(v.z, g, sh))


static func _scurve(x: float, g: Dictionary, sh: Dictionary) -> float:
	var t := maxf(0.0, x)
	var pivot: float = g["pivot"]
	var c := 0.0 if t <= 0.0 else pivot * pow(t / pivot, g["contrast"])
	if c > sh["k"]:
		c = sh["k"] + (1.0 - sh["k"]) * ((1.0 - exp(-(c - sh["k"]) / sh["s"])) / sh["norm"])
	return g["toe"] + (1.0 - g["toe"]) * clampf(c, 0.0, 1.0)
