class_name IceBlock
extends Node2D
## A frozen enemy's block of ice (Frost.freeze adds it, Frost.thaw removes it): a jagged
## six-sided prism of translucent ice drawn over the body (which is tinted pale and held
## still underneath), inked like the rest of the art, with a bright rim on the faces toward
## the light. It grows in fast when the enemy freezes; in its last moments it shivers and
## cracks open, so the thaw is readable.

const SIDES := 6
const INK := Color(0.03, 0.06, 0.1, 0.92)

var enemy
var _t := 0.0
var _base := PackedVector2Array()
var _top := PackedVector2Array()
var _cracks: Array = []
var _shiver := 0.0
var _h := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = enemy.get_instance_id()
	var w: float = enemy.radius * 1.4 * maxf(1.0, enemy.data.visual_scale * 0.7)
	var hgt: float = Iso.h(enemy.hit_height * 1.45 + 0.2) * enemy.data.visual_scale
	_h = hgt
	var rot := rng.randf() * TAU / SIDES
	for k in SIDES:
		var a := rot + TAU * k / SIDES
		var r := w * rng.randf_range(0.85, 1.08)
		var p := Vector2(cos(a) * r, sin(a) * r * Iso.K)
		_base.append(p)
		_top.append(p * rng.randf_range(0.7, 0.9) + Vector2(rng.randf_range(-6, 6), -hgt * rng.randf_range(0.82, 1.12)))
	for k in 4:
		var x := rng.randf_range(-w * 0.6, w * 0.6)
		var y := -hgt * rng.randf_range(0.15, 0.85)
		var pts := PackedVector2Array([Vector2(x, y)])
		for s in 3:
			pts.append(pts[pts.size() - 1] + Vector2(rng.randf_range(-14, 14), rng.randf_range(-16, 16)))
		_cracks.append(pts)
	z_index = 1


func _process(dt: float) -> void:
	_t += dt
	var left: float = enemy.frozen_t if enemy else 0.0
	_shiver = (1.0 - clampf(left / 0.45, 0.0, 1.0))
	position = Vector2(randf_range(-2.5, 2.5), 0) * _shiver
	queue_redraw()


func _draw() -> void:
	var grow := clampf(_t / 0.12, 0.0, 1.0)
	var top := PackedVector2Array()
	for k in SIDES:
		top.append(_base[k].lerp(_top[k], 0.35 + 0.65 * grow))
	var w := absf(_base[0].x) + 1.0
	# contact shadow, then a frost puddle round the foot with an inked edge
	var fr := PackedVector2Array()
	var sh := PackedVector2Array()
	for k in 16:
		var a := TAU * k / 16.0
		var r := (1.3 + 0.28 * sin(a * 3.0 + float(enemy.get_instance_id() % 7))) * w * (0.6 + 0.4 * grow)
		fr.append(Vector2(cos(a) * r, sin(a) * r * Iso.K))
		sh.append(Vector2(cos(a) * w * 1.05, sin(a) * w * 1.05 * Iso.K + 3.0))
	for k in 16:
		_tri(Vector2.ZERO, fr[k], fr[(k + 1) % 16], Color(0.7, 0.84, 0.95, 0.5))
	draw_polyline(fr + PackedVector2Array([fr[0]]), Color(0.03, 0.06, 0.1, 0.7), 2.0)
	for k in 16:
		_tri(Vector2(0, 3), sh[k], sh[(k + 1) % 16], Color(0.0, 0.02, 0.05, 0.5))
	# frosted faces: milky and fairly opaque at the foot, clearer toward the top, so the
	# enemy shows through the upper half; lit faces get a white highlight plane
	var faces := []
	for k in SIDES:
		var k2 := (k + 1) % SIDES
		faces.append([(_base[k] + _base[k2]).y * 0.5, k, k2])
	faces.sort_custom(func(a, b): return a[0] < b[0])
	for f in faces:
		var k: int = f[1]
		var k2: int = f[2]
		var near: bool = f[0] > 0.0
		if not near:
			continue   # the far faces stay clear: the body reads through them
		var lit: bool = (_base[k] + _base[k2]).x < 0.0
		var lo := Color(0.78, 0.88, 0.96, 0.82) if lit else Color(0.5, 0.64, 0.8, 0.85)
		var hi := Color(0.62, 0.8, 0.95, 0.3) if lit else Color(0.32, 0.48, 0.68, 0.38)
		_quad_g(_base[k], _base[k2], top[k2], top[k], lo, hi)
		if lit:
			# a white highlight plane on the lit facet
			var a0 := _base[k].lerp(top[k], 0.25).lerp(_base[k2].lerp(top[k2], 0.25), 0.15)
			var a1 := _base[k].lerp(top[k], 0.85).lerp(_base[k2].lerp(top[k2], 0.85), 0.15)
			var b1 := _base[k].lerp(top[k], 0.85).lerp(_base[k2].lerp(top[k2], 0.85), 0.4)
			var b0 := _base[k].lerp(top[k], 0.25).lerp(_base[k2].lerp(top[k2], 0.25), 0.3)
			_quad(a0, a1, b1, b0, Color(0.95, 0.99, 1.0, 0.55))
		draw_line(top[k], _base[k], Color(0.02, 0.05, 0.09, 0.8), 2.0)   # inked facet edges
	for k in range(1, SIDES - 1):
		_tri(top[0], top[k], top[k + 1], Color(0.86, 0.94, 1.0, 0.7))   # the frosted top
	# bold ink outline
	var hull := Geometry2D.convex_hull(_base + top)
	draw_polyline(hull, INK, 4.5)
	# inner cracks, spreading as the thaw nears
	var nc := 2 + int(_shiver * 2.0)
	for i in mini(nc, _cracks.size()):
		draw_polyline(_cracks[i], Color(0.03, 0.08, 0.14, 0.75), 2.0)
		draw_polyline(_cracks[i], Color(0.95, 1.0, 1.0, 0.5 + 0.35 * _shiver), 1.0)


func _quad_g(a: Vector2, b: Vector2, c: Vector2, d: Vector2, lo: Color, hi: Color) -> void:
	draw_primitive(PackedVector2Array([a, b, c]), PackedColorArray([lo, lo, hi]), PackedVector2Array())
	draw_primitive(PackedVector2Array([a, c, d]), PackedColorArray([lo, hi, hi]), PackedVector2Array())


## Triangles are drawn as primitives: no triangulation to fail on a sliver while it grows.
func _tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	draw_primitive(PackedVector2Array([a, b, c]), PackedColorArray([col, col, col]), PackedVector2Array())


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	_tri(a, b, c, col)
	_tri(a, c, d, col)
