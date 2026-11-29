class_name Frost
extends RefCounted
## Cocytus, the frozen shore: the frost / shatter loop and black-ice impacts.
##   Chill    frost sources (FrostVent bursts, a wall slam on black ice) build `chill` on an
##            enemy (0..100; elites build it at ELITE_CHILL, bosses never freeze). Chill slows
##            it and tints it pale; with no new chill for CHILL_HOLD it thaws off.
##   Frozen   at 100 the enemy freezes solid for FREEZE_T (FREEZE_T_ELITE): any attack is cut
##            off, it is a block of ice (IceBlock), its armour is no use, and it slides almost
##            freely when pushed.
##   Shatter  a hard hit on a frozen enemy (the sword, a blunderbuss or any heavy-knockback
##            shot, an explosion, a wall slam, a skating body) shatters it: a regular dies on
##            the spot and spills health and ammo like an execution; an elite or a boss takes a
##            big punish hit instead (SHATTER_ELITE_MULT, at least SHATTER_ELITE_MIN of its
##            health) and is knocked out of the ice, reeling. Light shots only chip the ice.
##   Slam     a body knocked across black ice keeps sliding (Enemy._integrate); hitting a wall
##            or column at SLAM_MIN_M m/s or faster crunches it: SLAM_HP_* of its health,
##            stagger and SLAM_CHILL. A skating body that runs into another passes on its
##            momentum (bowling), and shatters it if that one is frozen. Skating fast
##            chills it too (SLIDE_CHILL): blast one across the ice and it can freeze mid-slide,
##            then break on the wall it hits.
## Every hit here goes through Combat.hit_enemy(), credited to whoever caused the knockback,
## so Build / Perk hooks fire for slams and shatters like for any other player damage.

const ICE := Color(0.62, 0.86, 1.0)
const ICE_HOT := Color(1.6, 2.1, 2.6)          # additive highlights (HDR)
const ICE_TINT := Color(0.42, 0.6, 0.82)       # a frozen / chilled body's tint: cool, never white
# chill and freeze
const CHILL_MAX := 100.0
const CHILL_HOLD := 1.4
const CHILL_DECAY := 28.0       # per second once the hold runs out
const CHILL_SLOW := 0.45        # a fully chilled enemy moves this much slower
const ELITE_CHILL := 0.55
const BOSS_CHILL := 0.35        # a boss is slowed, never frozen
const BOSS_CHILL_CAP := 60.0
const FREEZE_T := 1.7
const FREEZE_T_ELITE := 1.1
const THAW_IMMUNE := 1.2        # after a thaw chill builds at a quarter rate this long
# shatter
const HARD_KNOCK_M := 1.5       # a hit pushing at least this (m/s) is hard enough
const HARD_FRAC := 0.2          # ...or one dealing this much of the enemy's health
const SHATTER_ELITE_MULT := 2.5
const SHATTER_ELITE_MIN := 0.12
const SHATTER_HEAL := 2         # health orbs (10 hp each)
const SHATTER_AMMO := 0.1
# black ice
const ICE_FRICTION_M := 7.0     # m/s^2: what's left of the floor's grip under a sliding body
const ICE_DRAG := 1.1           # per second: air and scraping, so a hard shove can't skate forever
const FROZEN_SLIDE := 0.6       # a frozen block slides like this much ice wherever it stands
const ENEMY_GRIP := 0.22        # an enemy's own footing on ice (accel and braking)
const SLAM_MIN_M := 4.0
const SLAM_FROZEN_MIN_M := 2.2
const SLAM_HP_BASE := 0.10
const SLAM_HP_PER_M := 0.025
const SLAM_HP_MAX := 0.45
const SLAM_STAGGER := 70.0
const SLAM_CHILL := 55.0
const BOWL_MIN_M := 5.0
const SLIDE_CHILL := 45.0       # per second while a body skates fast across black ice...
const SLIDE_CHILL_MIN_M := 3.0  # ...faster than this: blast one across and it freezes mid-slide

## Counts for the bot's combat log (freezes, shatters, wall slams, bowling hits, vent bursts
## that caught something).
static var _last_callout := -9.0
static var stats := {"freeze": 0, "shatter": 0, "slam": 0, "bowl": 0, "vent_hits": 0, "player_chilled": 0}


## Builds chill on an enemy; freezes it when full.
static func add_chill(e, amount: float) -> void:
	if e == null or not e.alive or e.frozen_t > 0.0 or amount <= 0.0:
		return
	var k := 1.0
	if e.data.boss:
		k = BOSS_CHILL
	elif e.is_elite:
		k = ELITE_CHILL
	if e.thaw_immune > 0.0:
		k *= 0.25
	e.chill = minf(CHILL_MAX, e.chill + amount * k)
	e.chill_hold = CHILL_HOLD
	if e.data.boss:
		e.chill = minf(e.chill, BOSS_CHILL_CAP)
	elif e.chill >= CHILL_MAX:
		freeze(e)


static func freeze(e) -> void:
	stats["freeze"] += 1
	e.frozen_t = FREEZE_T_ELITE if e.is_elite else FREEZE_T
	e.chill = CHILL_MAX
	e.stagger_meter = 0.0
	e.clear_telegraph()
	e.set_attack_frame(-1.0)
	e.vel = Vector2.ZERO
	e.enter(Enemy.S.STAGGER)
	e.on_staggered()
	var blk := IceBlock.new()
	blk.enemy = e
	e.add_child(blk)
	e.ice_block = blk
	var g: Vector2 = e.gpos
	VFX.emit("puff", Iso.lift(g, 0.3), -PI / 2, Color(0.8, 0.92, 1.0, 0.7), 0.8)
	VFX.flash_layer(VFX.T.glow, Iso.lift(g, e.hit_height), 0.0, Color(0.9, 1.3, 1.8, 0.7),
		Vector2(0.4, 0.4), Vector2(1.5, 1.4), 0.2)
	VFX.ring(g, e.radius * 2.2, ICE * 1.2, 0.3, 0.3)
	Audio.play("ice_freeze", g)   # (no FROZEN label: the block says it)


static func thaw(e, broke := false) -> void:
	e.frozen_t = 0.0
	e.chill = 0.0
	e.thaw_immune = THAW_IMMUNE
	if is_instance_valid(e.ice_block):
		e.ice_block.queue_free()
	e.ice_block = null
	if e.alive and e.state == Enemy.S.STAGGER and not broke:
		e.enter(Enemy.S.CHASE)
	if not broke:
		shatter_fx(e.gpos, e.hit_height, Vector2.ZERO, 3)
		Audio.play("ice_crack", e.gpos, -8.0, 1.3)


## Frame upkeep for an enemy (Enemy._process): chill thaws off, the thaw clock runs.
static func process(e, dt: float) -> void:
	e.thaw_immune = maxf(0.0, e.thaw_immune - dt)
	if e.chill > 0.0 and e.frozen_t <= 0.0:
		e.chill_hold -= dt
		if e.chill_hold <= 0.0:
			e.chill = maxf(0.0, e.chill - CHILL_DECAY * dt)


## Hard enough to break a frozen enemy?
static func is_hard(e, info: DamageInfo) -> bool:
	if info.is_dot:
		return false
	return info.is_melee or info.is_explosion or info.execute or info.tags.has("slam") \
		or info.knockback >= Iso.m(HARD_KNOCK_M) or info.amount >= e.max_hp * HARD_FRAC


## Combat.hit_enemy calls this for every hit: a hard one on a frozen enemy becomes a shatter.
static func before_hit(e, info: DamageInfo) -> void:
	if e.frozen_t <= 0.0 or info.tags.has("shatter") or not is_hard(e, info):
		return
	info.tags["shatter"] = true
	info.stagger = maxf(info.stagger, 60.0)
	if e.is_elite or e.data.boss:
		info.amount = maxf(info.amount * SHATTER_ELITE_MULT, e.max_hp * SHATTER_ELITE_MIN)
		info.crit = true
	else:
		info.amount = e.hp + e.shield + 999.0


## The moment a shatter lands (Enemy.take_damage, before the damage is applied).
static func shattered(e, info: DamageInfo) -> void:
	stats["shatter"] += 1
	var g: Vector2 = e.gpos
	var regular: bool = not (e.is_elite or e.data.boss)
	var core := Iso.lift(g, e.hit_height)
	var dir := info.direction if info.direction != Vector2.ZERO else Vector2.from_angle(randf() * TAU)
	var sdir := Iso.to_screen(dir).normalized()
	thaw(e, true)
	if regular:
		e.blood_color = ICE   # (Enemy.die skips its own burst for an iced death)
		e.body.visible = false   # the body is the shards now: no corpse dissolving into static
		e.glow.visible = false
	# the burst: a few big inked shards of the block tumble out and fall, frost dust, a
	# brief cold light on the floor and a frost stain. Additive light is kept small and dim so
	# even four shatters at once never white out the player or an enemy.
	shatter_fx(g, e.hit_height, dir, 7 if regular else 5, true)
	if VFX.post:
		VFX.post.shockwave(Iso.lift(g, e.hit_height * 0.5), 170.0, 0.3, 0.7)
	Audio.play("ice_shatter", g)
	VFX.shake(0.3)
	Game.hit_stop(0.06, 0.05, true)
	# one callout per burst: shatters landing together share it
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_callout > 0.35:
		_last_callout = now
		VFX.popup(g, e.hit_height + 1.5, "SHATTERED" if regular else "SHATTER", Color(0.7, 0.92, 1.0), 32 if regular else 26)
	if regular:
		for i in SHATTER_HEAL:
			Pickup.spawn(&"health", g, {"value": 10.0})
		Pickup.spawn(&"ammo", g, {"value": SHATTER_AMMO})
		VFX.souls(g, e.hit_height, 0.6)
	# (an elite stays in the stagger the freeze held it in: knocked out of the ice, reeling)


## THE single entry point for breaking-ice visuals (shatters, a thaw, slams, bowling): `n`
## shards; `full` adds the frost dust, the brief floor light and the frost stain of a
## shatter. Route any other ice-burst effect through here.
static func shatter_fx(g: Vector2, h_m: float, dir: Vector2, n: int, full := false) -> void:
	IceShards.burst(g, h_m, dir, n)
	if not full:
		return
	VFX.flash_layer(VFX.T.glow, Iso.to_screen(g), 0.0, Color(0.35, 0.6, 0.9, 0.35), Vector2(0.6, 0.3), Vector2(1.6, 0.8), 0.18)
	VFX.emit("puff", Iso.lift(g, 0.3), -PI / 2, Color(0.78, 0.88, 0.98, 0.55), 0.8)
	VFX.light_flash(Iso.lift(g, 0.2), Color(0.55, 0.8, 1.0), 1.1, 3.0, 0.2)
	VFX.burst_sprite(VFX.T.blobs[randi() % VFX.T.blobs.size()], Iso.to_screen(g), Color(0.78, 0.9, 1.0, 0.4),
		Vector2(Iso.m(1.8) / 128.0, Iso.m(1.8) * Iso.K / 128.0), Vector2(Iso.m(2.2) / 128.0, Iso.m(2.2) * Iso.K / 128.0),
		2.2, false, 0.0, VFX.decals)


## A body knocked into a wall or column (Enemy._integrate). `ice` is the floor's iciness.
static func wall_impact(e, knock: Vector2, ice: float) -> void:
	if e.data.flying or e.data.boss or not e.alive:
		return
	var frozen: bool = e.frozen_t > 0.0
	if not frozen and ice < 0.3:
		return
	var v := knock.length() / Iso.PX_PER_M
	if v < (SLAM_FROZEN_MIN_M if frozen else SLAM_MIN_M) or e.slam_cd > 0.0:
		return
	if frozen and (e.knock_src == null or not is_instance_valid(e.knock_src) or e.knock_src != Game.player):
		return   # only the gunslinger's blows break the ice this way (not a vent's own shove)
	_slam(e, -knock.normalized(), v, Iso.lift(e.gpos + knock.normalized() * e.radius, e.hit_height * 0.7))


static func _slam(e, dir: Vector2, v: float, at: Vector2) -> void:
	stats["slam"] += 1
	e.slam_cd = 0.35
	var src = e.knock_src if is_instance_valid(e.knock_src) else null
	var frac := clampf(SLAM_HP_BASE + SLAM_HP_PER_M * v, 0.0, SLAM_HP_MAX) * (0.5 if e.is_elite else 1.0)
	var d := DamageInfo.make(e.max_hp * frac, DamageInfo.Type.PHYSICAL, src)
	d.tags["slam"] = true
	d.direction = dir
	d.knockback = Iso.m(minf(v * 0.25, 3.0))   # a small bounce off the wall
	d.stagger = SLAM_STAGGER
	d.hit_pos = e.gpos
	# the crunch: ice chips and stone grit off the wall, a cold flash, a short heavy stop
	var sd := Iso.to_screen(dir).normalized()
	VFX.flash_layer(VFX.T.star, at, sd.angle(), Color(1.2, 1.5, 1.8, 0.6), Vector2(0.3, 0.2), Vector2(1.1, 0.7), 0.08)
	shatter_fx(e.gpos, e.hit_height * 0.7, dir, 3)
	VFX.emit("debris", at, sd.angle(), Color(0.5, 0.52, 0.56), 0.4)
	VFX.emit("puff", at, sd.angle(), Color(0.85, 0.94, 1.0, 0.55), 0.6)
	Audio.play("ice_crack", e.gpos)
	Audio.play("brute_slam", e.gpos, -9.0, 1.35)
	VFX.shake(clampf(0.12 + v * 0.015, 0.12, 0.3))
	Game.hit_stop(0.04, 0.08)
	if e.frozen_t <= 0.0:
		VFX.popup(e.gpos, e.hit_height + 1.1, "SLAM", Color(0.7, 0.9, 1.0), 20)
	Combat.hit_enemy(e, d)   # frozen: Frost.before_hit turns it into a shatter
	if e.alive:
		add_chill(e, SLAM_CHILL)


## Bowling: a body skating fast on ice (or a frozen block) runs into another enemy. Called
## from Enemy._integrate's separation pass, a is the moving one.
static func collide(a, b) -> void:
	var v: float = a.knock.length() / Iso.PX_PER_M
	if v < BOWL_MIN_M or b.data.flying or b.data.boss or not b.alive or b.slam_cd > 0.0:
		return
	stats["bowl"] += 1
	var dir: Vector2 = a.knock.normalized()
	var share: float = clampf(a.data.mass / (a.data.mass + b.data.mass), 0.25, 0.75)
	b.knock += a.knock * share
	b.knock_src = a.knock_src
	a.knock *= 1.0 - share
	if b.frozen_t > 0.0 or a.frozen_t > 0.0:
		# a frozen block hit (or thrown) at speed: whichever is frozen breaks
		if b.frozen_t > 0.0:
			_slam(b, dir, v, Iso.lift(b.gpos, b.hit_height * 0.7))
		if a.frozen_t > 0.0 and a.alive:
			_slam(a, -dir, v, Iso.lift(a.gpos, a.hit_height * 0.7))
	else:
		b.slam_cd = 0.2
		Audio.play("impact_armor", b.gpos, -6.0, 1.3)
		shatter_fx(b.gpos, b.hit_height * 0.6, dir, 2)
