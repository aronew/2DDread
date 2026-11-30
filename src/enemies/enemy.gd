class_name Enemy
extends Node2D
## Base enemy: body, steering, damage model (armour arcs, weak points, shields),
## stagger, knockback, status effects, telegraphed attack state machine,
## death dissolve. Subclasses implement think() and the attack itself.

enum S { SPAWN, CHASE, WINDUP, ATTACK, RECOVER, STAGGER, DEAD }

const SHEET_DIR := "res://assets/sprites/enemies/"
const NOISE := preload("res://src/vfx/noise_tex.tres")
## Idle and hit reactions (data.sheet_idle / sheet_hit; frames: the blow lands, recoil,
## reeling, recovering). A flinch never covers a wind-up or an attack, so telegraphs stay
## readable; while staggered the reeling frames rock back and forth.
const FLINCH_T := 0.2
const FLINCH_EVERY := 0.4      # an elite flinches half as often
const IDLE_SPEED_M := 0.35     # slower than this: the idle loop
const IDLE_LOOP := 1.6

var data: EnemyData
var gpos := Vector2.ZERO
var vel := Vector2.ZERO
var knock := Vector2.ZERO
var facing := Vector2.DOWN
var radius := 30.0
var hit_height := 0.5
var alive := true
var is_enemy := true
var no_loot := false
var armor_hp := 0.0          # destructible frontal plating (0 = none / broken)
var hp := 10.0
var max_hp := 10.0
var dmg_mult := 1.0
var speed_mult := 1.0
var cd_mult := 1.0
var is_elite := false
var affixes: Array = []
var shield := 0.0
var shield_max := 0.0
var blood_color := Color.RED
const FLASH_CAP := 0.32   # the most a hit flash covers the body
var impact_style := "flesh"

var state: int = S.SPAWN
var state_t := 0.0
var attack_cd := 0.0
var stagger_meter := 0.0
var status := {}
var telegraph: Telegraph
var room = null

var body: Sprite2D
var glow: Sprite2D
var shadow: Sprite2D
var mat: ShaderMaterial
var overlay: EnemyOverlay
var _sheet_move
var _sheet_attack
var _sheet_idle = null
var _sheet_hit = null
var _flinch_t := -1.0
var _last_flinch := -99.0
var _idle_t := randf()         # each starts at its own point of the loop, so packs don't breathe in step
var dev_hold := false          # dev (--enemy-pose): no AI, stands where it was put
var _anim_phase := 0.0
var _attack_frame := -1.0
var _flash := 0.0
var _show_bar_t := 0.0
var _dissolve := 0.0
var _spawn_dur := 0.55
var _shock_arc_t := 0.0
var _shield_regen_t := 0.0
var _rng_offset := randf() * 100.0
var _flank := 0.0
var _affix_t := 0.0
var yank_to := Vector2.ZERO   # whip drag destination (Lash keeps it next to the player)
var _yank_t := 0.0
var _base_scale := Vector2.ONE   # body scale before hit squash
var _hit_punch := 0.0            # 1 on a hit, decays: squash and stretch
var _death_vel := Vector2.ZERO   # the corpse is flung along the killing blow
var _death_spin := 0.0
var _death_t := 0.0
# Cocytus frost (Frost): chill builds to a freeze; black ice keeps knocked bodies sliding
var chill := 0.0
var chill_hold := 0.0
var frozen_t := 0.0
var thaw_immune := 0.0
var ice_block: Node2D = null
var knock_src: Object = null     # who pushed it last: wall slams are credited to them
var slam_cd := 0.0
var _ice := 0.0                  # how icy the floor under it is (Dungeon.ice_at)


func setup(d: EnemyData, g: Vector2, opts := {}) -> void:
	data = d
	gpos = g
	radius = Iso.m(d.radius_m)
	hit_height = d.hit_height_m
	max_hp = d.max_hp * Game.depth_hp_mult()
	dmg_mult = Game.depth_dmg_mult()
	blood_color = d.blood_color
	impact_style = d.impact_style
	_flank = randf_range(-1.0, 1.0)
	if opts.has("elite"):
		Elite.apply(self, opts["elite"])
	hp = max_hp
	if d.front_armor > 0.0:
		armor_hp = max_hp * 0.45
	if opts.get("from_nest", false):
		_spawn_dur = 0.3
	position = Iso.to_screen(g)


func _ready() -> void:
	_sheet_move = SheetDB.get_sheet(SHEET_DIR + data.sheet_move)
	_sheet_attack = SheetDB.get_sheet(SHEET_DIR + data.sheet_attack)
	if data.sheet_idle != "" and FileAccess.file_exists(SHEET_DIR + data.sheet_idle + ".json"):
		_sheet_idle = SheetDB.get_sheet(SHEET_DIR + data.sheet_idle)
	if data.sheet_hit != "" and FileAccess.file_exists(SHEET_DIR + data.sheet_hit + ".json"):
		_sheet_hit = SheetDB.get_sheet(SHEET_DIR + data.sheet_hit)
	var vs: float = data.visual_scale * (1.22 if is_elite else 1.0)
	shadow = VFX.make_shadow(radius * 1.25)
	add_child(shadow)
	mat = ShaderMaterial.new()
	mat.shader = preload("res://src/vfx/shaders/entity.gdshader")
	mat.set_shader_parameter("noise_tex", NOISE)
	mat.set_shader_parameter("noise_scale", Vector2(_sheet_move.cols, _sheet_move.rows) * 2.5)
	mat.set_shader_parameter("dissolve_color", blood_color)
	if VFX.frost:
		mat.set_shader_parameter("flash_color", FrostFX.ICE_FLASH)   # hits flash cold on the frozen shore
	body = Sprite2D.new()
	body.texture = _sheet_move.tex
	body.region_enabled = true
	body.offset = _sheet_move.offset()
	body.material = mat
	body.self_modulate = data.body_tint
	body.scale = Vector2(vs, vs)
	_base_scale = body.scale
	add_child(body)
	glow = Sprite2D.new()
	glow.region_enabled = true
	glow.scale = body.scale
	add_child(glow)
	overlay = EnemyOverlay.new()
	overlay.enemy = self
	add_child(overlay)
	_set_sheet(_sheet_move)
	if is_elite:
		Elite.decorate(self)
	_spawn_fx()
	Game.register_enemy(self)
	Events.enemy_spawned.emit(self)
	_update_visual(0.0)


func _set_sheet(sh) -> void:
	if body.texture == sh.tex:
		return
	body.texture = sh.tex
	body.offset = sh.offset()
	glow.texture = GlowMat.glow_texture(sh)
	glow.offset = sh.offset()
	glow.material = GlowMat.get_mat(sh, rim_color())
	mat.set_shader_parameter("noise_scale", Vector2(sh.cols, sh.rows) * 2.5)


func rim_color() -> Color:
	return Color(1.0, 0.72, 0.25, 0.9) if is_elite else Color(1.0, 0.22, 0.15, 0.62)


func _spawn_fx() -> void:
	state = S.SPAWN
	state_t = 0.0
	# portal-violet so spawns never read as attack telegraphs (those are red)
	var pc := Color(0.35, 1.0, 0.6) if not is_elite else Color(1.0, 0.7, 0.2)
	VFX.ring(gpos, radius * 1.6, pc * 0.7, 0.45, 0.2)
	VFX.emit("embers", Iso.lift(gpos, 0.2), -PI / 2, pc * 1.6, 0.25)
	Audio.play("spawn", gpos)


# ------------------------------------------------------------------ frame

func _process(dt: float) -> void:
	if state == S.DEAD:
		# the corpse flies off along the killing blow, hops and spins while it burns away
		_death_t += dt
		if _death_vel != Vector2.ZERO:
			gpos = Game.dungeon.move_circle(gpos, _death_vel * dt, radius * 0.5, true)
			_death_vel *= exp(-5.0 * dt)
			position = Iso.to_screen(gpos)
		body.rotation += _death_spin * dt
		_death_spin *= exp(-3.0 * dt)
		var hop := sin(minf(1.0, _death_t / 0.32) * PI) * 0.35 * clampf(_death_vel.length() / Iso.m(8.0), 0.3, 1.0)
		body.position.y = -Iso.h(hop)
		glow.position = body.position
		glow.rotation = body.rotation
		# on the frozen shore the body shatters: it goes in a blink, the shards carry the death
		_dissolve = minf(1.0, _dissolve + dt / (0.2 if VFX.frost else 0.6))
		mat.set_shader_parameter("dissolve", _dissolve)
		glow.modulate.a = maxf(0.0, 1.0 - _dissolve * 3.0)
		shadow.modulate.a = 0.75 * (1.0 - _dissolve)
		if _dissolve >= 1.0:
			Game.unregister_enemy(self)
			queue_free()
		return
	state_t += dt
	attack_cd -= dt
	_process_status(dt)
	if not alive:
		return
	Frost.process(self, dt)
	slam_cd -= dt
	if frozen_t > 0.0:
		# frozen solid: no thinking, no attacking; it only slides where it is pushed
		frozen_t -= dt
		state = S.STAGGER
		state_t = 0.0
		vel = Vector2.ZERO
		if frozen_t <= 0.0:
			Frost.thaw(self)
		_integrate(dt)
		_update_visual(dt)
		return
	stagger_meter = maxf(0.0, stagger_meter - data.stagger_threshold * 0.25 * dt)
	if is_elite:
		Elite.process(self, dt)
	match state:
		S.SPAWN:
			var k := clampf(state_t / _spawn_dur, 0.0, 1.0)
			mat.set_shader_parameter("dissolve", 1.0 - k)
			if k >= 1.0:
				mat.set_shader_parameter("dissolve", 0.0)
				state = S.CHASE
				state_t = 0.0
		S.STAGGER:
			if _yank_t > 0.0:
				# dragged by the whip: arrive exactly when the drag ends, then stop dead
				_yank_t -= dt
				var to := yank_to - gpos
				vel = (to / maxf(_yank_t, dt)).limit_length(Iso.m(45.0)) if _yank_t > 0.0 else Vector2.ZERO
			else:
				vel = vel.move_toward(Vector2.ZERO, Iso.m(30.0) * dt)
			if state_t >= data.stagger_time:
				state = S.CHASE
				state_t = 0.0
		_:
			if dev_hold:
				vel = Vector2.ZERO
			else:
				think(dt)
	_integrate(dt)
	_update_visual(dt)


## Override: decide movement + attacks. Called in CHASE/WINDUP/ATTACK/RECOVER.
func think(_dt: float) -> void:
	pass


func player():
	var p = Game.player
	return p if p and p.alive else null


func dist_to_player() -> float:
	var p = player()
	return gpos.distance_to(p.gpos) if p else INF


func move_speed() -> float:
	var s := Iso.m(data.speed_m) * speed_mult * (1.0 - Frost.CHILL_SLOW * chill / Frost.CHILL_MAX)
	if status.has(&"shock"):
		s *= 0.72
	return s


## Steer toward a ground point: straight when there is a clear walk line,
## flow field around obstacles otherwise.
func steer_to(target: Vector2, speed: float, dt: float) -> void:
	var dir := Vector2.ZERO
	var to := target - gpos
	if to.length() < 4.0:
		dir = Vector2.ZERO
	elif data.flying or _clear_walk(target):
		dir = to.normalized()
	else:
		dir = Game.dungeon.flow_dir(gpos)
		if dir == Vector2.ZERO:
			dir = to.normalized()
	desire(dir * speed, dt)


## A straight walk to `target` only if a corridor as wide as the body is clear: a thin ray
## slips past a column's corner that the body then grinds against forever.
func _clear_walk(target: Vector2) -> bool:
	var side := (target - gpos).orthogonal().normalized() * radius * 0.9
	var d := Game.dungeon
	return not d.raycast(gpos, target, "walk").hit and not d.raycast(gpos + side, target + side, "walk").hit \
		and not d.raycast(gpos - side, target - side, "walk").hit


func desire(v: Vector2, dt: float) -> void:
	# on black ice its feet barely grip: it overshoots turns and slides past
	vel = vel.move_toward(v, Iso.m(data.accel_m) * dt * lerpf(1.0, Frost.ENEMY_GRIP, _ice))


func turn_toward(dir: Vector2, dt: float, rate := -1.0) -> void:
	if dir.length() < 0.01:
		return
	var r := data.turn_rate if rate < 0.0 else rate
	var a := facing.angle_to(dir.normalized())
	facing = facing.rotated(clampf(a, -r * dt, r * dt)).normalized()


func _integrate(dt: float) -> void:
	# separation from other enemies (soft, keeps swarms from stacking)
	var sep := Vector2.ZERO
	for o in Game.grid.query(gpos, radius * 1.6):
		if o == self:
			continue
		var d: Vector2 = gpos - o.gpos
		var l := d.length()
		var rr: float = (radius + o.radius) * 0.9
		if l < rr:
			if _ice > 0.3 or frozen_t > 0.0:
				Frost.collide(self, o)   # skating into it: bowling
			var push := (rr - l) / rr
			sep += (d / maxf(l, 0.01) if l > 0.01 else Vector2.from_angle(_rng_offset)) * push * (o.data.mass / (o.data.mass + data.mass))
	var motion := (vel + knock) * dt + sep * Iso.m(5.0) * dt
	var before := gpos
	gpos = Game.dungeon.move_circle(gpos, motion, radius, data.flying)
	gpos = Game.dungeon.unstick(gpos, data.flying)
	if knock.length() > 1.0 and (gpos - before).length() < (knock * dt).length() * 0.3:
		Frost.wall_impact(self, knock, _ice)
		on_wall_impact(knock)
		knock *= 0.2
	# friction: the floor's grip stops a knocked body fast; on black ice (or frozen into a
	# block) little is left of it and the body skates, slowed mostly by drag
	_ice = 0.0 if data.flying else Game.dungeon.ice_at(gpos)
	var slide := maxf(_ice, Frost.FROZEN_SLIDE if frozen_t > 0.0 else 0.0)
	var heavy := maxf(1.0, data.mass * 0.6)
	var grip := Iso.m(55.0) * heavy
	if slide > 0.0:
		var kv := knock.length()
		var on_ice := (Iso.m(Frost.ICE_FRICTION_M) + Frost.ICE_DRAG * kv) * sqrt(heavy)
		grip = lerpf(grip, on_ice, slide)
	knock = knock.move_toward(Vector2.ZERO, grip * dt)
	if _ice > 0.5 and frozen_t <= 0.0 and knock.length() > Iso.m(Frost.SLIDE_CHILL_MIN_M):
		Frost.add_chill(self, Frost.SLIDE_CHILL * dt)
	position = Iso.to_screen(gpos)


func on_wall_impact(_k: Vector2) -> void:
	pass


# ------------------------------------------------------------------ visuals

var _params := {}


func _set_param(n: String, v) -> void:
	if _params.get(n) != v:
		_params[n] = v
		mat.set_shader_parameter(n, v)


func _update_visual(dt: float) -> void:
	var d := Iso.dir_index(facing, _sheet_move.dirs)   # 16, or 8 for the huge boss
	if _flinch_t >= 0.0:
		_flinch_t += dt
		if _flinch_t >= FLINCH_T or _attack_frame >= 0.0:
			_flinch_t = -1.0
	var spd := vel.length() / Iso.PX_PER_M
	if frozen_t > 0.0:
		pass   # frozen mid-stride: the frame it froze on holds
	elif _attack_frame >= 0.0:
		_set_sheet(_sheet_attack)
		var f: int = clampi(int(_attack_frame * _sheet_attack.cols), 0, _sheet_attack.cols - 1)
		body.region_rect = _sheet_attack.region(d, f)
	elif state == S.STAGGER and _sheet_hit != null:
		# reeling: the blow, the recoil, then dazed, rocking between the two reeling frames
		_set_sheet(_sheet_hit)
		var f := 0 if state_t < 0.07 else (1 if state_t < 0.16 else 2 - int(state_t / 0.2) % 2)
		body.region_rect = _sheet_hit.region(d, f)
	elif _flinch_t >= 0.0 and _sheet_hit != null:
		_set_sheet(_sheet_hit)
		var f := 0 if _flinch_t < 0.06 else (1 if _flinch_t < 0.13 else 3)
		body.region_rect = _sheet_hit.region(d, f)
	elif spd < IDLE_SPEED_M and _sheet_idle != null:
		_set_sheet(_sheet_idle)
		_idle_t = fposmod(_idle_t + dt / IDLE_LOOP, 1.0)
		body.region_rect = _sheet_idle.region(d, int(_idle_t * _sheet_idle.cols) % _sheet_idle.cols)
	else:
		_set_sheet(_sheet_move)
		_anim_phase = fposmod(_anim_phase + spd * dt / data.stride_m, 1.0)
		var f: int = int(_anim_phase * _sheet_move.cols) % _sheet_move.cols
		body.region_rect = _sheet_move.region(d, f)
	glow.region_rect = body.region_rect
	_flash = maxf(0.0, _flash - dt * 9.0)
	if frozen_t > 0.0:
		_flash = minf(_flash, 0.2)   # in the ice: hits only glint, the body stays readable
	if _hit_punch > 0.0:
		# squash on the hit, spring back: hits land with weight
		_hit_punch = maxf(0.0, _hit_punch - dt * 7.0)
		var q := sin(_hit_punch * PI * 1.5) * _hit_punch
		body.scale = _base_scale * Vector2(1.0 + 0.16 * q, 1.0 - 0.12 * q)
		glow.scale = body.scale
	var fl := _flash
	if state == S.STAGGER and frozen_t <= 0.0:
		fl = maxf(fl, 0.25 + 0.2 * sin(state_t * 30.0))
	# capped: a hit tints the body, it never whites it out (the ink and the rim stay readable)
	_set_param("flash", snappedf(minf(fl, FLASH_CAP), 0.02))
	var tint_a := 0.0
	var tint_c := Color.WHITE
	if status.has(&"shock"):
		tint_a = 0.28   # shocked: a blue cast, not a white-out (the body must stay readable)
		tint_c = Color(0.45, 0.65, 1.0)
	elif status.has(&"burn"):
		tint_a = 0.4
		tint_c = Color(1.0, 0.5, 0.2)
	if frozen_t > 0.0:
		tint_a = 0.6
		tint_c = Frost.ICE_TINT
	elif chill > 0.0 and chill / Frost.CHILL_MAX * 0.5 > tint_a:
		tint_a = chill / Frost.CHILL_MAX * 0.5   # chilled: cooling toward ice
		tint_c = Frost.ICE_TINT
	if state == S.WINDUP:
		# (a boss is huge and its wind-ups are long: a lighter pulse, the red ground marker
		# carries the warning)
		var wk := 0.15 if data.boss else 1.0
		tint_a = maxf(tint_a, (0.35 + 0.3 * sin(state_t * 40.0)) * wk)
		tint_c = Color(1.0, 0.25, 0.2)
	if data.boss:
		tint_a *= 0.45   # a boss stays in its own colours; its telegraphs carry the warnings
	_set_param("tint_amount", snappedf(tint_a, 0.02))
	_set_param("tint", tint_c)
	_show_bar_t -= dt
	var show_ov := is_elite or _show_bar_t > 0.0
	if show_ov or overlay.visible:
		overlay.visible = show_ov
		overlay.queue_redraw()


## Animate the attack sheet: k in [0,1], or -1 to return to locomotion.
func set_attack_frame(k: float) -> void:
	_attack_frame = k


# ------------------------------------------------------------------ attacks

func begin_windup(dur: float) -> void:
	state = S.WINDUP
	state_t = 0.0
	_attack_frame = 0.0


func enter(s: int) -> void:
	state = s
	state_t = 0.0


func clear_telegraph() -> void:
	if telegraph and is_instance_valid(telegraph):
		telegraph.cancel()
	telegraph = null


func hurt_player(amount: float, dir: Vector2, knock_m: float, type := DamageInfo.Type.PHYSICAL) -> void:
	var p = player()
	if p == null:
		return
	var d := DamageInfo.make(amount * dmg_mult, type, self)
	d.direction = dir
	d.knockback = Iso.m(knock_m)
	p.take_damage(d)


# ------------------------------------------------------------------ damage

func staggered() -> bool:
	return state == S.STAGGER


func take_damage(info: DamageInfo) -> float:
	if not alive:
		return 0.0
	var amt := info.amount
	var weak := false
	var deflect := false
	if data.front_armor > 0.0 and not info.is_dot and not info.is_explosion and info.direction != Vector2.ZERO:
		var face_dot := facing.dot(-info.direction)
		if face_dot > 0.45 and state != S.STAGGER and frozen_t <= 0.0 and armor_hp > 0.0:
			armor_hp -= amt * data.front_armor
			amt *= 1.0 - data.front_armor
			deflect = true
			if armor_hp <= 0.0:
				_armor_shattered()
		elif face_dot < -0.3:
			amt *= data.back_mult
			weak = true
	if status.has(&"shock"):
		amt *= 1.2
		_shock_arc(info, amt)
	if info.tags.has("shatter"):
		Frost.shattered(self, info)
	if shield > 0.0:
		var absorbed := minf(shield, amt)
		shield -= absorbed
		amt -= absorbed
		_shield_regen_t = 4.0
		if shield <= 0.0:
			Elite.shield_broken(self)
	hp -= amt
	if data.boss:
		# a boss takes a stream of hits: a full white flash on each would keep it white
		# the whole fight and hide its design, so it only blinks faintly, and barely squashes
		_flash = maxf(_flash, 0.22 if not info.is_dot else 0.1)
		if not info.is_dot:
			_hit_punch = maxf(_hit_punch, 0.12)
	else:
		_flash = 1.0 if not info.is_dot else maxf(_flash, 0.35)
		if not info.is_dot:
			_hit_punch = minf(1.0, 0.55 + amt / maxf(1.0, max_hp) * 2.5)
	_show_bar_t = 3.0
	if not info.is_dot and not data.boss and _sheet_hit != null and (state == S.CHASE or state == S.RECOVER):
		# flinch (not over a wind-up or an attack: those must stay readable)
		var now := Time.get_ticks_msec() / 1000.0
		if now - _last_flinch >= FLINCH_EVERY * (2.0 if is_elite else 1.0):
			_last_flinch = now
			_flinch_t = 0.0
	if info.knockback > 0.0 and info.direction != Vector2.ZERO:
		if info.source:
			knock_src = info.source
		var kb := info.knockback / maxf(0.3, data.mass)
		if state == S.STAGGER:
			kb *= 1.3
		knock += info.direction * kb
	if not info.is_dot:
		stagger_meter += info.stagger * (1.5 if weak else 1.0)
		if stagger_meter >= data.stagger_threshold * (2.0 if is_elite else 1.0) and state != S.STAGGER:
			_stagger()
	for s in info.status:
		if randf() < info.status[s]:
			apply_status(s, info)
	var col := info.color()
	if deflect:
		col = Color(0.6, 0.6, 0.65)
		VFX.impact(info.hit_pos if info.hit_pos != Vector2.ZERO else gpos, hit_height, -info.direction, "armor")
		Audio.play("impact_armor", gpos)
	elif weak:
		col = Color(1.0, 0.85, 0.3)
	if (amt >= 0.5 or info.crit) and not info.execute and not (info.tags.has("shatter") and hp - amt <= 0.0):   # executes say EXECUTED instead, shatters SHATTERED
		VFX.damage_number(gpos, hit_height + 0.5 * data.visual_scale + (0.3 if is_elite else 0.0), amt, info.crit or weak, col, self)
	if not info.is_dot and not deflect:
		Audio.play("impact_flesh", gpos)
	Events.enemy_damaged.emit(self, info, amt)
	if hp <= 0.0:
		die(info)
	return amt


func _armor_shattered() -> void:
	armor_hp = 0.0
	VFX.popup(gpos, hit_height + 1.4, "ARMOR SHATTERED", Color(1.0, 0.8, 0.4), 30)
	VFX.debris(gpos + facing * radius, 2.0, 24)
	VFX.emit("sparks", Iso.lift(gpos + facing * radius, hit_height), Iso.to_screen(facing).angle(), Color(3.0, 2.4, 1.6), 1.0)
	Audio.play("wall_break", gpos, -4.0, 1.3)
	VFX.shake(0.35)
	Game.hit_stop(0.06, 0.08, true)
	mat.set_shader_parameter("dissolve_color", Color(1.0, 0.5, 0.2))
	_stagger()


func _stagger() -> void:
	stagger_meter = 0.0
	clear_telegraph()
	_attack_frame = -1.0
	enter(S.STAGGER)
	if is_elite or data.stagger_threshold >= 60.0:
		VFX.popup(gpos, hit_height + 1.0, "STAGGERED", Color(1.0, 0.75, 0.3), 22)
	on_staggered()


func on_staggered() -> void:
	pass


## Whip drag: pulled to `to` over `dur` seconds, any attack interrupted, then
## dazed for `daze` seconds (counts as staggered, like any other stun).
func yank(to: Vector2, dur: float, daze: float) -> void:
	if not alive:
		return
	yank_to = to
	_yank_t = dur
	knock = Vector2.ZERO
	stagger_meter = 0.0
	clear_telegraph()
	_attack_frame = -1.0
	enter(S.STAGGER)
	state_t = data.stagger_time - (dur + daze)


## Whip yank on a heavy's front: tears the tower shield aside. Costs plating and
## exposes the body for `expose` seconds (no frontal armour while staggered).
func wrench_shield(frac: float, expose: float) -> void:
	if not alive or armor_hp <= 0.0:
		return
	armor_hp -= max_hp * 0.45 * frac
	if armor_hp <= 0.0:
		_armor_shattered()
		return
	VFX.popup(gpos, hit_height + 1.4, "SHIELD WRENCHED", Color(1.0, 0.8, 0.4), 26)
	VFX.emit("sparks", Iso.lift(gpos + facing * radius, hit_height), Iso.to_screen(facing).angle(), Color(3.0, 2.4, 1.6), 0.7)
	Audio.play("impact_armor", gpos)
	_flash = 1.0
	_show_bar_t = 3.0
	stagger_meter = 0.0
	clear_telegraph()
	_attack_frame = -1.0
	enter(S.STAGGER)
	state_t = data.stagger_time - expose


func apply_status(s: StringName, info: DamageInfo) -> void:
	match s:
		&"burn":
			if is_elite and &"molten" in affixes:
				return
			status[&"burn"] = {"t": 3.0, "tick": 0.0, "dps": maxf(6.0, info.amount * 0.35) * (1.0 if info.source != Game.player else Game.player.build.mult("ability_power_pct")), "src": info.source}
		&"shock":
			if not status.has(&"shock"):
				Audio.play("shock_zap", gpos)
			status[&"shock"] = {"t": 3.0}
	Events.status_applied.emit(self, s)


func _process_status(dt: float) -> void:
	if status.has(&"burn"):
		var b: Dictionary = status[&"burn"]
		b["t"] -= dt
		b["tick"] -= dt
		if b["tick"] <= 0.0:
			b["tick"] = 0.5
			var d := DamageInfo.make(b["dps"] * 0.5, DamageInfo.Type.FIRE, b["src"])
			d.is_dot = true
			d.hit_pos = gpos
			if b["src"] == Game.player:
				Combat.hit_enemy(self, d)
			else:
				take_damage(d)
			if not alive:
				return
			VFX.emit("embers", Iso.lift(gpos, hit_height), -PI / 2, Color(3.0, 1.4, 0.4), 0.12)
		if b["t"] <= 0.0:
			status.erase(&"burn")
	if status.has(&"shock"):
		status[&"shock"]["t"] -= dt
		_shock_arc_t -= dt
		if _shock_arc_t <= 0.0:
			_shock_arc_t = randf_range(0.25, 0.6)
			var a := Iso.lift(gpos, hit_height) + Vector2(randf_range(-20, 20), randf_range(-30, 10))
			VFX.lightning(a, a + Vector2(randf_range(-40, 40), randf_range(-40, 20)), Color(1.2, 1.6, 4.0), 2.0, 0.08, 1.5)
		if status[&"shock"]["t"] <= 0.0:
			status.erase(&"shock")


## Shocked enemies leak a share of incoming damage to a nearby shocked ally.
func _shock_arc(info: DamageInfo, amt: float) -> void:
	if info.proc_depth > 1 or info.is_dot or randf() > 0.3:
		return
	for o in Game.grid.query(gpos, Iso.m(3.5)):
		if o != self and o.status.has(&"shock"):
			var d := info.copy()
			d.amount = amt * 0.35
			d.type = DamageInfo.Type.SHOCK
			d.proc_depth += 1
			d.knockback = 0.0
			d.status = {}
			VFX.lightning(Iso.lift(gpos, hit_height), Iso.lift(o.gpos, o.hit_height), Color(1.2, 1.6, 4.0), 2.5, 0.1)
			o.take_damage(d)
			return


func die(info: DamageInfo) -> void:
	if not alive:
		return
	alive = false
	hp = 0.0
	if frozen_t > 0.0:
		# killed in the ice by something that couldn't shatter it: the block still breaks
		Frost.thaw(self, true)
		blood_color = Frost.ICE
		Frost.shatter_fx(gpos, hit_height, info.direction, 4)
		body.visible = false
		glow.visible = false
		Audio.play("ice_shatter", gpos, -6.0, 1.15)
	state = S.DEAD
	clear_telegraph()
	_attack_frame = -1.0
	var big := data.death_size >= 2.0 or is_elite
	var size := data.death_size * (1.4 if info.crit or info.is_explosion or info.execute else 1.0) * (1.3 if is_elite else 1.0)
	# fling the corpse along the blow (harder for crits and blasts, less for heavies)
	var dir := info.direction if info.direction != Vector2.ZERO else Vector2.from_angle(randf() * TAU)
	var force := Iso.m(9.0) * (1.6 if info.crit or info.is_explosion or info.execute else 1.0) / sqrt(maxf(0.5, data.mass))
	_death_vel = dir * force
	_death_spin = randf_range(2.5, 5.0) * (1.0 if randf() < 0.5 else -1.0) / sqrt(maxf(0.5, data.mass))
	_hit_punch = 1.0
	var core := Iso.lift(gpos, hit_height)
	var iced := info.tags.has("shatter") or blood_color == Frost.ICE
	if iced:
		# broken out of the ice: Frost.shatter_fx drew the burst (inked shards, no white flash)
		VFX.soul_streaks(core, 2)
		Audio.play("enemy_death_big" if big else "enemy_death", gpos)
	elif VFX.frost:
		# the frozen shore: the body freezes white-blue and bursts into ice (FrostFX)
		VFX.soul_streaks(core, clampi(int(2 + size * 2.0), 2, 8))
		FrostFX.shatter(gpos, hit_height, size, info.direction, big, 0.07 if info.execute else 0.0)
		mat.set_shader_parameter("dissolve_color", FrostFX.ICE)
		mat.set_shader_parameter("flash", 0.35)   # frosted over for the blink before it bursts
		_death_vel *= 0.3
	else:
		VFX.flash_layer(VFX.T.star6, core, randf() * TAU, Color(3.2, 3.0, 2.6, 1.0), Vector2(0.4, 0.4) * size, Vector2(1.6, 1.6) * size, 0.14)
		VFX.flash_layer(VFX.T.glow, core, 0.0, blood_color * Color(2.4, 2.4, 2.4, 0.9), Vector2(0.5, 0.5) * size, Vector2(2.2, 2.0) * size, 0.22)
		VFX.ring(gpos, Iso.m(1.3) * size, blood_color.lerp(Color.WHITE, 0.35) * 1.1, 0.28, 0.15)
		VFX.soul_streaks(core, clampi(int(2 + size * 2.0), 2, 8))
		VFX.gore(gpos, blood_color, size, info.direction)
		VFX.light_flash(Iso.lift(gpos, hit_height), blood_color, 1.6 if not big else 3.0, 2.0 + size, 0.3)
		Audio.play("enemy_death_big" if big else "enemy_death", gpos)
	VFX.souls(gpos, hit_height, clampf(0.25 * size, 0.2, 1.0))
	if big and VFX.post:
		VFX.post.shockwave(Iso.lift(gpos, hit_height * 0.5), 170.0 * size, 0.4, 0.9)
	if big:
		VFX.shake(0.4)
		Game.hit_stop(0.09 if is_elite else 0.06, 0.05, is_elite)
	elif info.crit:
		Game.hit_stop(0.03, 0.15)
	if not no_loot:
		Loot.drop_from_enemy(self)
	Events.enemy_killed.emit(self, info)
	if is_elite:
		Elite.on_death(self)
	on_death(info)


func on_death(_info: DamageInfo) -> void:
	pass
