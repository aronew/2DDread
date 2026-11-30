class_name FrostFX
extends RefCounted
## Combat VFX of the frozen shore (Cocytus; VFX.frost): kills shatter into tumbling inked ice
## shards with glints that catch the light, a puff of frost dust and hoarfrost left on the
## floor; bullet impacts throw frost crystals instead of sparks and blood. Everything goes
## through VFX's pools (made only on that shore), so nothing allocates per shot.

const ICE := Color(0.62, 0.9, 1.0)          # the cold cyan of the shore's soul-light
const ICE_HOT := Color(0.7, 1.8, 2.7)       # HDR, but cyan: blooms blue, never white
const ICE_FLASH := Color(0.7, 0.93, 1.0)    # enemies' hit flash on this shore


static func make_pools(v) -> void:
	# inked ice slivers tumbling out of a kill (lit layer, normal blend, so the ink reads)
	v._make_pool("ice_shards", 10, {"amount": 26, "life": 0.85, "tex": v.T.ice_shards, "frames": 6, "spread": 75.0,
		"v": [260, 820], "grav": 1500.0, "damp": [40, 110], "scale": [0.35, 1.45], "additive": false,
		"angle": true, "spin": true, "rand_life": 0.35, "radius": 14.0})
	# glints: the shards catching the light as they turn
	v._make_pool("ice_glints", 8, {"amount": 14, "life": 0.75, "tex": v.T.star, "spread": 85.0, "v": [200, 640],
		"grav": 1200.0, "damp": [50, 120], "scale": [0.07, 0.17], "twinkle": true, "rand_life": 0.4, "radius": 12.0})
	# frost dust: a pale breath of powdered ice where the body was
	v._make_pool("frost_dust", 8, {"amount": 10, "life": 0.8, "tex": v.T.smoke, "spread": 180.0, "v": [50, 230],
		"grav": -25.0, "damp": [120, 220], "scale": [0.7, 1.7], "additive": false, "angle": true, "rand_life": 0.3,
		"fade_in": true, "radius": 16.0})
	# impact crystals: six-pointed ice sparks, slower and floatier than hot sparks
	v._make_pool("ice_sparks", 12, {"amount": 12, "life": 0.38, "tex": v.T.star6, "spread": 60.0, "v": [220, 640],
		"grav": 500.0, "damp": [300, 520], "scale": [0.07, 0.16], "spin": true, "rand_life": 0.3})


## Warm-up: fire each frost pool once off-screen (first kill must not hitch).
static func warm_up() -> void:
	for k in ["ice_shards", "ice_glints", "frost_dust", "ice_sparks"]:
		VFX.emit(k, Vector2(-100000, -100000), 0.0, Color(1, 1, 1, 0), 0.05)


## An enemy frozen and shattered: g ground point, h_m its hit height, size its death size,
## dir the killing blow (shards fly along it), big for heavies and elites.
static func shatter(g: Vector2, h_m: float, size: float, dir: Vector2, big: bool, delay := 0.0) -> void:
	if delay > 0.0:
		# sequenced after another hero shape (an execution's crescent): burst a beat later
		var tree := Engine.get_main_loop() as SceneTree
		tree.create_timer(delay).timeout.connect(func(): _burst(g, h_m, size, dir, big, true))
		return
	_burst(g, h_m, size, dir, big, false)


static func _burst(g: Vector2, h_m: float, size: float, dir: Vector2, big: bool, seq: bool) -> void:
	var core := Iso.lift(g, h_m * 0.7)
	var ang := Iso.to_screen(dir).angle() if dir != Vector2.ZERO else -PI / 2
	var sz := clampf(size, 0.5, 3.0)
	# the body bursting: shards along the blow and a spray upward, glints with them
	VFX.emit("ice_shards", core, ang, Color(1, 1, 1), clampf(0.45 * sz, 0.3, 1.0))
	VFX.emit("ice_shards", core, -PI / 2 + (ang + PI / 2) * 0.3, Color(0.92, 0.97, 1.0), clampf(0.3 * sz, 0.2, 1.0))
	VFX.emit("ice_glints", core, ang, ICE_HOT, clampf(0.5 * sz, 0.3, 1.0))
	VFX.emit("frost_dust", Iso.lift(g, h_m * 0.45), -PI / 2, Color(0.8, 0.92, 1.0, 0.55), clampf(0.45 * sz, 0.3, 1.0))
	# a cold white-blue pop, a ring of frost and a short burst of cyan light
	if not seq:
		VFX.flash_layer(VFX.T.star6, core, randf() * TAU, Color(0.8, 1.9, 2.8, 0.9), Vector2(0.2, 0.2) * sz, Vector2(0.6, 0.6) * sz, 0.07)
	VFX.flash_layer(VFX.T.glow, core, 0.0, Color(0.2, 0.6, 1.1, 0.55), Vector2(0.3, 0.3) * sz, Vector2(0.9, 0.8) * sz, 0.16)
	VFX.spikes(core, ang, 1.6, 5 if big else 3, 42.0 * sz, Color(0.8, 1.9, 2.8, 0.85), 0.06)
	if not seq:
		VFX.ring(g, Iso.m(0.5) * sz, Color(0.35, 0.7, 1.0, 0.5), 0.22, 0.25)
	VFX.light_flash(core, ICE, 1.0 if not big else 1.6, 1.6 + sz * 0.7, 0.22)
	# hoarfrost where it died: a full frost bloom under heavies, a faint dusting under the rest
	if big:
		VFX.decal(g, VFX.T.frost, Color(0.62, 0.86, 1.0, 0.42), Iso.m(2.2) * sz)
	else:
		VFX.decal(g, VFX.T.frost, Color(0.62, 0.86, 1.0, 0.24), Iso.m(1.2) * sz)
	Audio.play("ice_shatter_big" if big else "ice_shatter", g)


## A bullet hit on the frozen shore: frost crystals and a cold glint instead of hot sparks
## (enemy hits also chip a shard or two off).
static func impact(sp: Vector2, ang: float, rot: float, style: String, color := Color.WHITE) -> void:
	match style:
		"flesh":
			VFX.spikes(sp, ang, 1.1, 3, 44.0, Color(0.8, 1.9, 2.8, 0.9), 0.05)
			VFX.emit("ice_sparks", sp, ang, ICE_HOT, 0.45)
			VFX.emit("ice_shards", sp, ang, Color(1, 1, 1), 0.06)
			VFX.flash_layer(VFX.T.glow, sp, 0.0, Color(0.6, 1.2, 1.7, 0.8), Vector2(0.2, 0.2), Vector2(0.6, 0.55), 0.08)
			VFX.flash_layer(VFX.T.star, sp, rot, Color(0.8, 1.9, 2.8, 1.0), Vector2(0.2, 0.2), Vector2(0.5, 0.5), 0.05)
		"armor":
			VFX.spikes(sp, ang, 1.4, 5, 58.0, Color(0.9, 2.0, 2.8, 1.0), 0.06)
			VFX.emit("ice_sparks", sp, ang, ICE_HOT, 0.9)
			VFX.flash_layer(VFX.T.star6, sp, rot, Color(0.9, 2.0, 2.8, 1.0), Vector2(0.25, 0.25), Vector2(0.65, 0.65), 0.06)
			VFX.flash_layer(VFX.T.glow, sp, 0.0, Color(0.9, 1.5, 2.0, 0.8), Vector2(0.3, 0.3), Vector2(1.0, 1.0), 0.1)
			VFX.light_flash(sp, ICE, 1.0, 2.0, 0.08)
		_:
			VFX.spikes(sp, ang, 1.3, 4, 50.0, Color(0.8, 1.9, 2.8, 0.95), 0.05)
			# a wall hit keeps a little of the bullet's own colour (each gun keeps its hue)
			VFX.emit("ice_sparks", sp, ang, ICE_HOT.lerp(color * 3.0, 0.35), 0.6)
			VFX.flash_layer(VFX.T.star6, sp, rot, Color(0.8, 1.9, 2.8, 1.0), Vector2(0.2, 0.2), Vector2(0.5, 0.5), 0.05)
			VFX.flash_layer(VFX.T.glow, sp, 0.0, Color(0.8, 1.3, 1.8, 0.75), Vector2(0.2, 0.2), Vector2(0.8, 0.75), 0.09)
			VFX.emit("frost_dust", sp, ang, Color(0.78, 0.9, 1.0, 0.3), 0.15)
