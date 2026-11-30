class_name IceShards
extends Node2D
## Big angular shards of ice thrown out when a frozen block breaks (Frost): a handful of
## inked, two-tone shards that fly along the blow, tumble, hit the floor, skid and fade. No
## additive light at all: they read as solid ice in the inked style, never as a white flash.

const GRAVITY_M := 16.0
const LIGHT := Color(0.8, 0.91, 1.0)
const DARK := Color(0.36, 0.53, 0.74)
const INK := Color(0.03, 0.06, 0.1, 0.95)

var _shards: Array = []
var _t := 0.0


## n shards from a body at ground point g, h_m up, thrown along gdir (ground; zero = all
## round) in a cone away from the blow: 2-3 big, several medium, the rest tiny. The big
## ones come to rest and linger on the floor for a while.
static func burst(g: Vector2, h_m: float, gdir: Vector2, n: int) -> void:
	if VFX.fx == null or not is_instance_valid(VFX.fx):
		return
	var node := IceShards.new()
	var base_a := gdir.angle() if gdir != Vector2.ZERO else 0.0
	var spread := 0.75 if gdir != Vector2.ZERO else PI
	var total := n + n   # the tiny chips come on top
	for k in total:
		var tier := 0 if k < maxi(1, n / 3) else (1 if k < n else 2)   # big, medium, tiny
		var d := Vector2.from_angle(base_a + randf_range(-spread, spread) * (1.0 if tier < 2 else 1.3))
		var pts := PackedVector2Array()
		var sides := randi_range(3, 5)
		var r: float = [randf_range(22.0, 32.0), randf_range(11.0, 17.0), randf_range(3.5, 6.5)][tier]
		var stretch := randf_range(1.2, 2.0)
		for i in sides:
			var aa := TAU * i / sides + randf_range(-0.35, 0.35)
			pts.append(Vector2.from_angle(aa) * r * randf_range(0.55, 1.0) * Vector2(1.0, stretch))
		var speed: float = [randf_range(2.0, 4.0), randf_range(3.5, 6.5), randf_range(5.0, 9.0)][tier]
		node._shards.append({"g": g + d * Iso.m(0.15), "z": h_m * randf_range(0.5, 1.1),
			"v": d * Iso.m(speed), "vz": randf_range(1.5, 4.5), "rot": randf() * TAU,
			"spin": randf_range(-12.0, 12.0) / (1.0 + float(2 - tier)), "pts": pts, "tier": tier,
			"life": [randf_range(1.6, 2.0), randf_range(0.9, 1.3), randf_range(0.5, 0.8)][tier],
			"bounced": false, "prev": Iso.lift(g, h_m)})
	VFX.fx.add_child(node)


func _process(dt: float) -> void:
	_t += dt
	var alive := false
	for s in _shards:
		if _t > s["life"]:
			continue
		alive = true
		s["g"] += s["v"] * dt
		s["vz"] -= GRAVITY_M * dt
		s["z"] += s["vz"] * dt
		s["rot"] += s["spin"] * dt
		if s["z"] <= 0.0:
			s["z"] = 0.0
			if not s["bounced"]:
				s["bounced"] = true
				s["vz"] = absf(s["vz"]) * 0.28
				s["v"] *= 0.45
				s["spin"] *= 0.4
			else:
				s["vz"] = 0.0
				s["v"] = s["v"].move_toward(Vector2.ZERO, Iso.m(9.0) * dt)
				s["spin"] *= 0.9
	if not alive:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	for s in _shards:
		if _t > s["life"]:
			continue
		var a: float = clampf((s["life"] - _t) / 0.3, 0.0, 1.0)
		var base: Vector2 = Iso.to_screen(s["g"])
		var at: Vector2 = Iso.lift(s["g"], s["z"])
		var pts: PackedVector2Array = s["pts"]
		if _t < 0.18 and s["z"] > 0.05:
			# a short motion streak behind it in its first moments
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var back: Vector2 = at - Iso.to_screen(s["v"]).normalized() * minf(60.0, s["v"].length() * 0.08)
			draw_line(back, at, Color(0.85, 0.95, 1.0, 0.5 * (1.0 - _t / 0.18)), 2.0 if s["tier"] < 2 else 1.0)
		# a small shadow on the floor under it
		if s["tier"] < 2:
			draw_set_transform(base, 0.0, Vector2(1.0, 0.45))
			draw_circle(Vector2.ZERO, 6.0 + 6.0 * float(2 - s["tier"]), Color(0, 0, 0, 0.25 * a))
		draw_set_transform(at, s["rot"], Vector2.ONE)
		var n := pts.size()
		# ink first (the shard a bit larger), then the lit half and the shaded half
		for i in n:
			_tri(Vector2.ZERO, pts[i] * 1.22, pts[(i + 1) % n] * 1.22, Color(INK, INK.a * a))
		for i in n:
			var c := LIGHT if i < (n + 1) / 2 else DARK
			_tri(Vector2.ZERO, pts[i], pts[(i + 1) % n], Color(c, 0.92 * a))
		draw_line(pts[0] * 0.9, pts[1] * 0.9, Color(0.95, 1.0, 1.0, 0.8 * a), 1.5)   # a glint on the lit edge
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	draw_primitive(PackedVector2Array([a, b, c]), PackedColorArray([col, col, col]), PackedVector2Array())
