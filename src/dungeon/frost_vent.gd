class_name FrostVent
extends Node2D
## A wailing vent (Cocytus): a carved mask set flush in the floor, the open mouth of one of
## the traitors frozen under the ice. On a shared clock (like SoulGeyser, the layout's
## FROST_VENTS with per-vent offsets) it draws breath and wails: for WARN seconds a red ring
## marks the floor around it, frost is sucked into the mouth and the wail rises; then it
## breathes out a freezing burst. Everything in the ring is chilled once per burst: enemies
## take CHILL_ENEMY (a regular freezes solid, see Frost; an elite needs two), the player a
## short slow and a frost tint (Player.apply_chill; never a freeze). The burst also pushes
## outward, so on black ice the frozen go sliding. Lure them in, then shatter them.
## Dormant in paint guides. The bot steps out of and waits outside warning rings (danger_at).

const IDLE := 3.0
const WARN := 1.1
const BURST := 0.55
const RADIUS_M := 2.3
const MASK_M := 0.8              # the carved mask's radius
const DAMAGE := 9.0              # to the player (scaled by depth)
const PLAYER_CHILL := 0.85
const CHILL_ENEMY := 110.0       # a regular freezes, an elite fills ~60%
const ENEMY_DAMAGE := 12.0
const PUSH_M := 3.0
const COLD := Color(0.62, 0.86, 1.0)

var at_g := Vector2.ZERO
var radius := 0.0
var offset := 0.0
var _t := 0.0
var _phase := 0               # 0 idle, 1 warn, 2 burst
var _k := 0.0                 # how far into the phase (0..1)
var _hit := {}
var _wisp := 0.0
var _plume: Plume
var _warn: Warn


static func cycle() -> float:
	return IDLE + WARN + BURST


## def: {"at": [i, j], "offset": cycles}
func setup(def: Dictionary) -> void:
	var a: Array = def["at"]
	at_g = Iso.cell_center(Vector2i(int(a[0]), int(a[1])))
	position = Iso.to_screen(at_g)
	radius = Iso.m(RADIUS_M)
	offset = float(def.get("offset", 0.0)) * cycle()
	add_to_group("frost_vents")
	_plume = Plume.new()
	_plume.material = VFX.add_mat
	_plume.z_as_relative = false
	_plume.z_index = 1                    # a standing plume of breath, over the actors' feet
	add_child(_plume)
	_warn = Warn.new()
	_warn.radius = radius
	_warn.z_as_relative = false
	_warn.z_index = -2                    # over every floor layer (chevrons, decals), under actors
	add_child(_warn)
	queue_redraw()


func _state(t: float) -> Vector2:
	var u := fposmod(t + offset, cycle())
	if u < IDLE:
		return Vector2(0, u / IDLE)
	if u < IDLE + WARN:
		return Vector2(1, (u - IDLE) / WARN)
	return Vector2(2, (u - IDLE - WARN) / BURST)


## A vent warning or bursting over this ground point (the bot steers by it).
static func danger_at(tree: SceneTree, g: Vector2, margin := 0.0) -> FrostVent:
	for n in tree.get_nodes_in_group("frost_vents"):
		var v := n as FrostVent
		if v and v._phase != 0 and g.distance_to(v.at_g) < v.radius + margin:
			return v
	return null


## Within a vent's ring (whatever its phase): the path guide dims its chevrons there.
static func near(tree: SceneTree, g: Vector2, margin := 0.0) -> bool:
	for n in tree.get_nodes_in_group("frost_vents"):
		var v := n as FrostVent
		if v and g.distance_to(v.at_g) < v.radius + margin:
			return true
	return false


## Seconds until the next burst starts (0 while bursting).
func time_to_burst() -> float:
	var u := fposmod(_t + offset, cycle())
	return maxf(0.0, IDLE + WARN - u)


func _process(dt: float) -> void:
	_t += dt
	var st := _state(_t)
	var ph := int(st.x)
	if ph != _phase:
		_enter(ph)
	if ph != 0 or _phase != 0 or st.y > 0.75:
		queue_redraw()   # the mask's glow only changes while it warns and bursts
	_warn.set_k(st.y if ph == 1 else -1.0)
	_phase = ph
	_k = st.y
	match ph:
		0:
			_plume.set_shape(0.0, 0.0)
			if _k > 0.75:
				# the lead-in: the grille starts to glow and frost curls out of it
				_wisp -= dt
				if _wisp <= 0.0:
					_wisp = 0.18
					VFX.emit("puff", Iso.lift(at_g, 0.1), -PI / 2, Color(0.88, 0.95, 1.0, 0.45), 0.15)
		1:
			# drawing breath: frost streams in from the ring's edge toward the mouth
			_wisp -= dt
			if _wisp <= 0.0:
				_wisp = 0.07
				var a := randf() * TAU
				var p := at_g + Vector2.from_angle(a) * radius * randf_range(0.7, 1.0)
				VFX.emit("puff", Iso.lift(p, 0.15), Iso.to_screen(at_g - p).angle(), Color(0.9, 0.96, 1.0, 0.4), 0.12)
			_plume.set_shape(0.35 * _k, 0.5 * _k)
		2:
			var rise := minf(1.0, _k * 4.0)
			var fall := 1.0 - smoothstep(0.55, 1.0, _k)
			_plume.set_shape(2.8 * rise, fall)
			_freeze_all()


func _enter(ph: int) -> void:
	if ph == 1:
		Audio.play("vent_wail", at_g)   # (the red ring is Warn, filling up over WARN)
	elif ph == 2:
		_hit.clear()
		var mouth := Iso.lift(at_g, 0.1)
		VFX.light_flash(Iso.lift(at_g, 1.2), COLD, 2.4, 5.5, BURST + 0.25, 110.0)
		VFX.flash_layer(VFX.T.glow, mouth, 0.0, Color(0.5, 0.8, 1.2, 0.5), Vector2(0.6, 0.3), Vector2(2.6, 1.3), 0.3)
		VFX.ring(at_g, radius, COLD * 0.9, 0.35, 0.15)
		VFX.ring(at_g, radius * 0.6, Color(0.7, 0.9, 1.1), 0.25, 0.1)
		VFX.emit("puff", Iso.lift(at_g, 0.3), -PI / 2, Color(0.9, 0.96, 1.0, 0.6), 0.8)
		VFX.spikes(Iso.lift(at_g, 0.3), -PI / 2, 0.8, 7, 120.0, Color(1.4, 1.9, 2.4, 0.85), 0.12)
		for k in 8:
			# the breath rolls out along the floor to the ring's edge
			var a := TAU * k / 8.0 + randf() * 0.4
			var p := at_g + Vector2.from_angle(a) * radius * 0.65
			VFX.emit("puff", Iso.lift(p, 0.1), Iso.to_screen(Vector2.from_angle(a)).angle(), Color(0.9, 0.96, 1.0, 0.5), 0.35)
		VFX.shake(0.1)
		Audio.play("frost_burst", at_g)


## Everyone in the ring is chilled once per burst (flyers too: it is a breath, not a floor).
func _freeze_all() -> void:
	if _k > 0.6:
		return   # the breath has spent itself; what's left is the plume fading
	var pl = Game.player
	if pl and pl.alive and not _hit.has(pl.get_instance_id()):
		if pl.gpos.distance_to(at_g) < radius + pl.radius:
			_hit[pl.get_instance_id()] = true
			if not pl.invulnerable():
				Frost.stats["player_chilled"] += 1
				pl.apply_chill(PLAYER_CHILL)
				var d := DamageInfo.make(DAMAGE * Game.depth_dmg_mult(), DamageInfo.Type.FROST, self)
				d.direction = (pl.gpos - at_g).normalized()
				d.knockback = Iso.m(2.0)
				pl.take_damage(d)
	for e in Game.grid.query(at_g, radius):
		if _hit.has(e.get_instance_id()):
			continue
		_hit[e.get_instance_id()] = true
		Frost.stats["vent_hits"] += 1
		Frost.add_chill(e, CHILL_ENEMY)
		var d := DamageInfo.make(ENEMY_DAMAGE, DamageInfo.Type.FROST, self)
		d.direction = (e.gpos - at_g).normalized() if e.gpos.distance_to(at_g) > 1.0 else Vector2.from_angle(randf() * TAU)
		d.knockback = Iso.m(PUSH_M) * maxf(0.3, e.data.mass)   # the same shove for any weight
		d.stagger = 25.0
		e.take_damage(d)


## The mask in the floor: a dark carved stone face set flush in the paving, inked, low
## contrast while it sleeps; a grate of slots for a mouth. The eyes and mouth glow cold only
## while it draws breath and breathes out.
func _draw() -> void:
	var r := Iso.m(MASK_M)
	var glow := 0.0
	if _phase == 0 and _k > 0.75:
		glow = (_k - 0.75) * 1.2   # the lead-in
	elif _phase == 1:
		glow = _k
	elif _phase == 2:
		glow = 1.0 - 0.7 * _k
	# cel-banded carved stone: a heavy ink ring, the rim lit on its far side and shadowed
	# on the near one, then the face sunk below it (its upper lip in shadow)
	_ellipse(r * 1.12, Color(0.01, 0.015, 0.02, 0.97))                  # ink
	_ellipse(r, Color(0.13, 0.145, 0.165))                              # rim, shadow band
	_ellipse(r * 0.96, Color(0.27, 0.3, 0.33), Vector2(0, -3))          # rim, lit band
	_ellipse(r * 0.86, Color(0.02, 0.025, 0.03), Vector2(0, 1))         # inked inner edge
	_ellipse(r * 0.82, Color(0.08, 0.09, 0.1), Vector2(0, 2))           # the sunken face, shadow
	_ellipse(r * 0.76, Color(0.14, 0.155, 0.17), Vector2(0, 5))         # the face, lit
	# rim: lit on the upper left, a crack or two
	for k in 9:
		var a := PI * 0.85 + k * 0.12
		draw_line(Vector2(cos(a), sin(a) * Iso.K) * r * 0.93, Vector2(cos(a + 0.12), sin(a + 0.12) * Iso.K) * r * 0.93,
			Color(0.42, 0.46, 0.5, 0.8), 2.0)
	draw_line(Vector2(r * 0.55, -r * Iso.K * 0.6), Vector2(r * 0.7, -r * Iso.K * 0.2), Color(0.04, 0.05, 0.06), 1.5)
	# the face: heavy brows, hollow eyes, an open mouth barred like a grate
	var dark := Color(0.03, 0.035, 0.04)
	var gc := Color(0.3, 0.75, 1.0).lerp(Color(0.75, 0.95, 1.0), glow * 0.5)
	for sx in [-1.0, 1.0]:
		var e := Vector2(sx * r * 0.33, -r * Iso.K * 0.3)
		draw_line(e + Vector2(-sx * 16, -10), e + Vector2(sx * 14, -4), Color(0.3, 0.33, 0.37), 3.0)   # brow
		_ellipse(r * 0.13, dark, e, 0.9)
		if glow > 0.01:
			_ellipse(r * 0.08, Color(gc, glow), e, 0.9)
	var mouth := Vector2(0, r * Iso.K * 0.3)
	_ellipse(r * 0.34, dark, mouth, 1.6)
	if glow > 0.01:
		_ellipse(r * 0.26, Color(gc, 0.85 * glow), mouth, 1.6)
	for k in 5:
		var x := (k - 2) * r * 0.12
		draw_line(mouth + Vector2(x, -r * Iso.K * 0.45), mouth + Vector2(x, r * Iso.K * 0.45), Color(0.16, 0.17, 0.19), 3.0)
	if glow > 0.3:
		var g: Texture2D = VFX.T.glow
		var sz := Vector2(r * 1.4, r * 0.9) * (0.6 + glow * 0.5)
		draw_texture_rect(g, Rect2(mouth - sz * 0.5, sz), false, Color(0.35, 0.7, 1.0, 0.35 * glow))


func _ellipse(r: float, c: Color, at := Vector2.ZERO, ky := 1.0) -> void:
	if c.a <= 0.0:
		return
	var pts := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		pts.append(at + Vector2(cos(a) * r, sin(a) * r * Iso.K * ky))
	draw_colored_polygon(pts, c)


## The warning: a red disc that fills from the centre out over WARN, under a pulsing edge,
## so how long is left reads at a glance. Red like every telegraph.
class Warn extends Node2D:
	var radius := 0.0
	var k := -1.0

	func set_k(v: float) -> void:
		if v < 0.0 and k < 0.0:
			return
		k = v
		queue_redraw()

	func _draw() -> void:
		if k < 0.0:
			return
		# the fill grows toward the burst and pulses faster as it nears
		var pulse := 0.5 + 0.5 * sin(k * k * 40.0)
		_disc(radius, Color(0.9, 0.08, 0.05, 0.1 + 0.06 * pulse))
		_disc(radius * k, Color(1.0, 0.14, 0.08, 0.24 + 0.14 * k * pulse))
		_ring(radius * k, Color(1.2, 0.3, 0.18, 0.6), 2.0)
		_ring(radius, Color(0.04, 0.0, 0.0, 0.95), 9.0)                      # bold ink rim
		_ring(radius * 0.985, Color(1.4, 0.22, 0.12, 0.8 + 0.2 * pulse), 3.5)  # bright inner rim

	func _pts(r: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in 40:
			var a := TAU * i / 40.0
			pts.append(Vector2(cos(a) * r, sin(a) * r * Iso.K))
		return pts

	func _disc(r: float, c: Color) -> void:
		if r > 2.0:
			draw_colored_polygon(_pts(r), c)

	func _ring(r: float, c: Color, w: float) -> void:
		if r > 2.0:
			var p := _pts(r)
			p.append(p[0])
			draw_polyline(p, c, w, true)


## The breath: a soft pillar of cold light and mist over the mask while it bursts.
class Plume extends Node2D:
	var height := 0.0
	var alpha := 0.0

	func set_shape(h_m: float, a: float) -> void:
		if absf(h_m - height) < 0.01 and absf(a - alpha) < 0.01:
			return
		height = h_m
		alpha = a
		queue_redraw()

	func _draw() -> void:
		if height <= 0.01 or alpha <= 0.01:
			return
		var w := Iso.m(1.5)
		var h := height * Iso.HPX_PER_M
		var g: Texture2D = VFX.T.glow
		var c := FrostVent.COLD
		draw_texture_rect(g, Rect2(-w * 1.4, -w * 0.5, w * 2.8, w), false, c * Color(1.3, 1.4, 1.6, 0.7 * alpha))
		draw_texture_rect(g, Rect2(-w * 0.7, -h * 1.05, w * 1.4, h * 1.15), false, c * Color(1.2, 1.35, 1.6, 0.55 * alpha))
		draw_texture_rect(g, Rect2(-w * 0.28, -h * 0.95, w * 0.56, h * 0.95), false, Color(1.5, 1.8, 2.1, 0.55 * alpha))
