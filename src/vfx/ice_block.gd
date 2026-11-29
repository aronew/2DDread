class_name IceBlock
extends Node2D
## A frozen enemy's block of ice (Frost.freeze adds it, Frost.thaw removes it): a jagged
## six-sided prism of translucent ice drawn over the body (which is tinted pale and held
## still underneath), inked like the rest of the art, with a bright rim on the faces toward
## the light. It grows in fast when the enemy freezes; in its last moments it shivers and
## cracks open, so the thaw is readable.

const SIDES := 6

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
	var w: float = enemy.radius * 1.55 * maxf(1.0, enemy.data.visual_scale * 0.8)
	var hgt: float = Iso.h(enemy.hit_height * 1.7 + 0.3) * enemy.data.visual_scale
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
	# back faces first, then the top, then the faces toward the camera (sin > 0 is the near side)
	var faces := []
	for k in SIDES:
		var k2 := (k + 1) % SIDES
		var mid := (_base[k] + _base[k2]) * 0.5
		faces.append([mid.y, k, k2])
	faces.sort_custom(func(a, b): return a[0] < b[0])
	for f in faces:
		var k: int = f[1]
		var k2: int = f[2]
		var near: bool = f[0] > 0.0
		var lit: bool = (_base[k] + _base[k2]).x < 0.0   # the light comes from the upper left
		var col := Color(0.32, 0.5, 0.66, 0.22)
		if near:
			col = Color(0.66, 0.86, 0.98, 0.42) if lit else Color(0.46, 0.68, 0.86, 0.4)
		_quad(_base[k], _base[k2], top[k2], top[k], col)
		if near:
			draw_line(top[k], _base[k], Color(1.3, 1.5, 1.7, 0.55) if lit else Color(0.85, 0.95, 1.0, 0.4), 1.6)
	for k in range(1, SIDES - 1):
		_tri(top[0], top[k], top[k + 1], Color(0.85, 0.95, 1.0, 0.5))
	draw_polyline(top + PackedVector2Array([top[0]]), Color(1.3, 1.5, 1.7, 0.7), 1.6)
	# inked silhouette
	var hull := Geometry2D.convex_hull(_base + top)
	draw_polyline(hull, Color(0.03, 0.07, 0.11, 0.92), 3.0)
	# a glint streak down the lit front, and cracks that spread as the thaw nears
	var w: float = absf(_base[0].x) + 1.0
	draw_line(Vector2(-w * 0.45, -_h * 0.18), Vector2(-w * 0.3, -_h * 0.7 * grow), Color(1.8, 2.0, 2.2, 0.5 * grow), 2.5)
	var nc := 1 + int(_shiver * 3.0)
	for i in mini(nc, _cracks.size()):
		draw_polyline(_cracks[i], Color(0.95, 1.0, 1.0, 0.45 + 0.4 * _shiver), 1.4)


## Triangles are drawn as primitives: no triangulation to fail on a sliver while it grows.
func _tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	draw_primitive(PackedVector2Array([a, b, c]), PackedColorArray([col, col, col]), PackedVector2Array())


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	_tri(a, b, c, col)
	_tri(a, c, d, col)
