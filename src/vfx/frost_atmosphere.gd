class_name FrostAtmosphere
extends Node2D
## The air of the frozen shore (Cocytus, World.is_frozen_shore()). Built once per level under
## the level root and kept centred on the camera (one position write a frame):
## * snow in three depths, all GPU particles in world space: a far layer of fine flakes under
##   the actors (z -12, it reads as falling far below the camera), a mid layer among them, and
##   a few big soft out-of-focus flakes drifting past the lens (z 40); plus glints, flakes
##   that catch the light and twinkle;
## * light design (setup_level): each room has 1-2 cracks of glacial light high in its back
##   wall, each throwing a beam down to a pool of cold light on the floor (beams off on Low),
##   and a warm brazier sconce on its side wall as the counterpoint; the even fill is dimmed
##   so rooms read as pools of light and dark; cold mist banks along the base of the walls;
## * breath: a puff of mist from the gunslinger (and now and then a nearby enemy) every couple
##   of seconds;
## * the wailing wind: a quiet looping bed of wind and distant voices.
## The cold fog (GroundFog.set_cold), the frosted vignette (PostFX.set_frost) and the grade
## preset `cocytus` are switched on by World._apply_mood().

const AREA := Vector2(2800, 1800)     # spawn box around the camera, screen px
const WIND := Vector2(0.32, 1.0)      # the snow drifts down and a little to the right
const POOL_COLOR := Color(0.45, 0.85, 1.0)

var _layers: Array[GPUParticles2D] = []
var _wind: AudioStreamPlayer
var _breath_t := 1.2
var _enemy_breath_t := 0.8


func _ready() -> void:
	z_as_relative = false
	# far: fine flakes falling far below, drawn under the actors
	_layers.append(_snow(260, -12, VFX.T.core, Vector2(0.05, 0.09), Vector2(18, 42), Color(0.82, 0.92, 1.0, 0.6), 11.0, false))
	# mid: among the actors
	_layers.append(_snow(150, 7, VFX.T.core, Vector2(0.11, 0.2), Vector2(38, 80), Color(0.92, 0.97, 1.0, 0.85), 9.0, false))
	# near: a few big soft flakes out of focus, right in front of the lens
	_layers.append(_snow(20, 40, VFX.T.glow, Vector2(0.16, 0.34), Vector2(110, 190), Color(0.85, 0.94, 1.0, 0.26), 6.0, false))
	# glints: flakes catching the light (additive, HDR, so they sparkle in the bloom)
	_layers.append(_snow(50, 8, VFX.T.star, Vector2(0.05, 0.11), Vector2(25, 60), Color(1.3, 1.7, 2.2, 0.9), 8.0, true))
	_wind = AudioStreamPlayer.new()
	var path := "res://assets/audio/wind_cocytus.wav"
	if ResourceLoader.exists(path):
		var s: AudioStreamWAV = load(path)
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = s.data.size() / 2
		_wind.stream = s
		_wind.volume_db = -17.0
		add_child(_wind)
		_wind.play()
	Game.graphics_changed.connect(_apply_preset)
	_apply_preset()


func _exit_tree() -> void:
	if Game.graphics_changed.is_connected(_apply_preset):
		Game.graphics_changed.disconnect(_apply_preset)


## Low: half the snow (particle scale), no light shafts (a full-screen layer).
func _apply_preset() -> void:
	var k := clampf(float(Game.gfx.get("particles", 1.0)), 0.2, 1.0)
	for i in _layers.size():
		# the near flakes and the glints are the first to go on weak machines
		_layers[i].amount_ratio = k if i < 2 else k * k
	for b in _beams:
		if is_instance_valid(b):
			b.visible = Game.gfx.get("post", true)


func _snow(n: int, z: int, tex: Texture2D, sc: Vector2, v: Vector2, col: Color, life: float, twinkle: bool) -> GPUParticles2D:
	var p := GPUParticles2D.new()
	p.amount = n
	p.lifetime = life
	p.preprocess = life
	p.randomness = 0.5
	p.local_coords = false
	p.texture = tex
	p.material = VFX.add_mat if twinkle else VFX.unshaded_mat
	p.z_as_relative = false
	p.z_index = z
	p.visibility_rect = Rect2(-AREA * 0.6, AREA * 1.2)
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(AREA.x * 0.5, AREA.y * 0.5, 0)
	m.direction = Vector3(WIND.x, WIND.y, 0)
	m.spread = 12.0
	m.initial_velocity_min = v.x
	m.initial_velocity_max = v.y
	m.gravity = Vector3(3.0, 5.0, 0)
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 1.2
	m.turbulence_noise_scale = 4.0
	m.turbulence_noise_speed_random = 0.4
	m.scale_min = sc.x
	m.scale_max = sc.y
	if twinkle:
		m.angle_min = -45.0
		m.angle_max = 45.0
	var g := Gradient.new()
	if twinkle:
		g.offsets = PackedFloat32Array([0.0, 0.1, 0.2, 0.32, 0.5, 0.6, 0.72, 0.85, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.05), Color(1, 1, 1, 1), Color(1, 1, 1, 0.05),
			Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
	else:
		g.offsets = PackedFloat32Array([0.0, 0.12, 0.85, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	p.modulate = col
	p.emitting = true
	add_child(p)
	return p


const BEAM_SHADER := """
shader_type canvas_item;
render_mode blend_add, unshaded;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 tint : source_color = vec4(0.5, 0.82, 1.0, 1.0);
uniform float strength = 0.3;
varying vec2 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	// UV.x across the beam, UV.y from the window (0) to the floor (1)
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	float edge = smoothstep(0.0, 0.55, across);
	// fine streaks of light and dust drifting through the beam
	float streak = texture(noise_tex, vec2(UV.x * 1.7 + TIME * 0.01, UV.y * 0.25 - TIME * 0.02)).r;
	float dust = texture(noise_tex, wp / 260.0 + vec2(TIME * 0.02, -TIME * 0.035)).r;
	float body = edge * (0.55 + 0.6 * smoothstep(0.35, 0.75, streak)) * (0.75 + 0.5 * dust);
	// bright where it enters, softening toward the floor, gone right at the floor line
	float along = smoothstep(0.0, 0.08, UV.y) * mix(1.0, 0.55, UV.y) * smoothstep(1.0, 0.82, UV.y);
	float a = body * along * strength * (0.9 + 0.1 * sin(TIME * 0.7 + wp.x * 0.003));
	COLOR = vec4(tint.rgb * a, 1.0);
}
"""

const WISP_SHADER := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
varying vec2 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	// cold mist banked against the walls, breathing slowly
	vec4 t = texture(TEXTURE, UV);
	float n = texture(noise_tex, vec2(wp.x, wp.y * 2.0) / 700.0 + vec2(TIME * 0.012, TIME * 0.004)).r;
	COLOR = vec4(COLOR.rgb, t.a * COLOR.a * smoothstep(0.3, 0.75, n));
}
"""

var _beams: Array[Node2D] = []
var _sconces: Array = []   # {l: PointLight2D, f: Sprite2D, e: float}
var _flicker_t := 0.0


## Per level, the light design: every room gets 1-2 high windows (cracks of glacial light in
## its back wall) each throwing a beam down onto a pool of cold light on the floor, and a warm
## brazier sconce on its side wall as the counterpoint; the level's other lights go cold and
## its even overhead fill is dimmed, so the rooms read as pools of light in the dark. Cold
## mist banks along the base of the walls. `rooms` is the layout's ROOMS (rects in cells).
func setup_level(dungeon: Dungeon, rooms: Array, decals: Node2D) -> void:
	for t in 3:
		for l in dungeon.lights_by_tier[t]:
			if not is_instance_valid(l):
				continue
			var c: Color = l.color
			# warm lights go pale ice-blue, the green soul-fire goes cyan
			l.color = Color(0.3, 0.85, 1.0) if c.g > c.r * 1.3 else c.lerp(Color(0.68, 0.84, 1.0), 0.75)
			if t == 2:
				l.energy *= 0.45   # less even fill: pools of light and darkness between them
	var root := decals.get_parent()
	var beams := Node2D.new()
	beams.name = "FrostBeams"
	beams.z_as_relative = false
	beams.z_index = 30
	root.add_child(beams)
	var bmat := ShaderMaterial.new()
	bmat.shader = Shader.new()
	bmat.shader.code = BEAM_SHADER
	bmat.set_shader_parameter("noise_tex", preload("res://src/vfx/fog_noise.tres"))
	var wisps := Node2D.new()
	wisps.name = "FrostWisps"
	wisps.z_as_relative = false
	wisps.z_index = -12
	root.add_child(wisps)
	var wmat := ShaderMaterial.new()
	wmat.shader = Shader.new()
	wmat.shader.code = WISP_SHADER
	wmat.set_shader_parameter("noise_tex", preload("res://src/vfx/fog_noise.tres"))
	for r in rooms:
		var rect: Array = r.get("rect", [])
		if rect.size() < 4:
			continue
		var x0: int = rect[0]
		var y0: int = rect[1]
		var x1: int = rect[2]
		var y1: int = rect[3]
		var fracs := [0.42] if x1 - x0 < 10 else [0.3, 0.74]
		for fx in fracs:
			var wx := int(lerpf(x0, x1, fx))
			var c := _first_floor(dungeon, Vector2i(wx, y0 - 3), Vector2i(0, 1), y1 - y0 + 3)
			if c.x < 0 or not dungeon.block.has(c - Vector2i(0, 1)):
				continue   # a window needs a wall behind the floor's first row
			_window_beam(dungeon, c, beams, bmat)
		# the warm counterpoint: a brazier sconce on the room's left wall
		var s := _first_floor(dungeon, Vector2i(x0 - 3, int(lerpf(y0, y1, 0.5))), Vector2i(1, 0), x1 - x0 + 3)
		if s.x >= 0 and dungeon.block.has(s - Vector2i(1, 0)):
			_sconce(dungeon, s, beams)
	# cold mist banked along the base of the walls that face the camera
	var n := 0
	for c in dungeon.block:
		if dungeon.block[c] != Dungeon.Block.WALL or (c.x + c.y) % 2 != 0 or n > 360:
			continue
		for o in [Vector2i(1, 0), Vector2i(0, 1)]:
			if dungeon.is_floor(c + o) and not dungeon.block.has(c + o):
				var w := Sprite2D.new()
				w.texture = VFX.T.smoke
				w.material = wmat
				var g := Iso.tile_to_ground(Vector2(c.x + 0.5, c.y + 0.5) + Vector2(o) * 0.9)
				w.position = Iso.to_screen(g)
				var k := Iso.m(3.4) / 64.0
				w.scale = Vector2(k, k * Iso.K)
				w.modulate = Color(0.5, 0.68, 0.95, 0.32)
				wisps.add_child(w)
				n += 1
				break


## A crack of glacial light high in the back wall behind floor cell c: a glowing slit on the
## wall, a beam slanting down toward the camera, and a cold pool of light where it lands.
func _window_beam(dungeon: Dungeon, c: Vector2i, parent: Node2D, mat: ShaderMaterial) -> void:
	var wall_g := Iso.tile_to_ground(Vector2(c.x + 0.5, c.y + 0.02))
	var top := Iso.lift(wall_g, 4.6)
	var land_g := Iso.tile_to_ground(Vector2(c.x + 1.3, c.y + 2.6))
	var bot := Iso.to_screen(land_g)
	var across := (bot - top).orthogonal().normalized()
	var w0 := 26.0
	var w1 := 120.0
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([top - across * w0, top + across * w0, bot + across * w1, bot - across * w1])
	poly.texture = VFX.T.core   # Polygon2D UVs are in texture pixels: 64 px = 0..1 in the shader
	poly.uv = PackedVector2Array([Vector2(0, 0), Vector2(64, 0), Vector2(64, 64), Vector2(0, 64)])
	poly.material = mat
	parent.add_child(poly)
	_beams.append(poly)
	# the slit itself, and its glow on the wall
	var slit := Sprite2D.new()
	slit.texture = VFX.T.glow
	slit.material = VFX.add_mat
	slit.position = top
	slit.scale = Vector2(0.05, 0.55)
	slit.modulate = Color(0.6, 1.3, 1.9, 0.7)
	parent.add_child(slit)
	var halo := Sprite2D.new()
	halo.texture = VFX.T.glow
	halo.material = VFX.add_mat
	halo.position = top
	halo.scale = Vector2(0.7, 0.9)
	halo.modulate = Color(0.2, 0.5, 0.8, 0.3)
	parent.add_child(halo)
	# high up, so it lights a soft pool on the floor, not a hot spot that reads as a pickup
	dungeon.add_light(bot - Vector2(0, Iso.h(0.8)), POOL_COLOR, 0.75, 3.2, 220.0, 1)


## A warm brazier sconce on the wall behind floor cell c (its -i side): a flame, embers and a
## flickering orange light. Warm against the cold, as the light design's counterpoint.
func _sconce(dungeon: Dungeon, c: Vector2i, holder: Node2D) -> void:
	var g := Iso.tile_to_ground(Vector2(c.x + 0.05, c.y + 0.5))
	var at := Iso.lift(g, 1.9)
	var l := dungeon.add_light(at + Vector2(0, 10), Color(1.0, 0.58, 0.24), 1.0, 4.6, 80.0, 0)
	var bowl := Polygon2D.new()   # a small inked iron bowl the flame sits in
	bowl.polygon = PackedVector2Array([at + Vector2(-16, -2), at + Vector2(16, -2), at + Vector2(9, 9), at + Vector2(-9, 9)])
	bowl.color = Color(0.06, 0.05, 0.06)
	holder.add_child(bowl)
	var flame := Sprite2D.new()
	flame.texture = VFX.T.glow
	flame.material = VFX.add_mat
	flame.position = at + Vector2(0, -16)
	flame.scale = Vector2(0.24, 0.42)
	flame.modulate = Color(2.2, 1.0, 0.35, 0.9)
	holder.add_child(flame)
	var core := Sprite2D.new()
	core.texture = VFX.T.core
	core.material = VFX.add_mat
	core.position = at + Vector2(0, -10)
	core.scale = Vector2(0.28, 0.45)
	core.modulate = Color(2.4, 1.7, 0.8, 0.9)
	holder.add_child(core)
	var em := GPUParticles2D.new()
	em.amount = 6
	em.lifetime = 1.4
	em.texture = VFX.T.core
	em.material = VFX.add_mat
	em.position = at + Vector2(0, -14)
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0, -1, 0)
	m.spread = 25.0
	m.initial_velocity_min = 20.0
	m.initial_velocity_max = 55.0
	m.gravity = Vector3(0, -10, 0)
	m.scale_min = 0.04
	m.scale_max = 0.08
	em.process_material = m
	em.modulate = Color(2.4, 1.2, 0.4, 0.9)
	holder.add_child(em)
	_sconces.append({"l": l, "f": flame, "e": 1.0})


## The first floor cell from `c` stepping along `step` (at most n steps); (-1,-1) if none.
func _first_floor(dungeon: Dungeon, c: Vector2i, step: Vector2i, n: int) -> Vector2i:
	for i in n + 1:
		var q := c + step * i
		if dungeon.is_floor(q) and not dungeon.block.has(q):
			return q
	return Vector2i(-1, -1)


func _process(dt: float) -> void:
	# the sconces flicker (throttled: 15 times a second is plenty for firelight)
	_flicker_t -= dt
	if _flicker_t <= 0.0:
		_flicker_t = 1.0 / 15.0
		for sc in _sconces:
			var k := randf_range(0.82, 1.12)
			if is_instance_valid(sc["l"]):
				sc["l"].energy = sc["e"] * k
			if is_instance_valid(sc["f"]):
				sc["f"].scale = Vector2(0.24, 0.42 * k)
	var cam := get_viewport().get_camera_2d()
	if cam:
		global_position = cam.get_screen_center_position()
	# breath: a puff of mist from the gunslinger every couple of seconds
	var pl = Game.player
	if pl == null or not pl.alive or not pl.visible:
		return
	_breath_t -= dt
	if _breath_t <= 0.0:
		_breath_t = randf_range(1.8, 2.6)
		_breathe(pl.gpos, pl.aim_dir, 1.55)
	_enemy_breath_t -= dt
	if _enemy_breath_t <= 0.0:
		_enemy_breath_t = randf_range(0.7, 1.3)
		if not Game.enemies.is_empty():
			var e = Game.enemies[randi() % Game.enemies.size()]
			if is_instance_valid(e) and e.alive and not e.data.flying and e.gpos.distance_to(pl.gpos) < Iso.m(11.0):
				var to_pl: Vector2 = pl.gpos - e.gpos
				_breathe(e.gpos, to_pl.normalized(), e.hit_height + 0.25)


func _breathe(g: Vector2, dir: Vector2, h_m: float) -> void:
	var d := dir if dir != Vector2.ZERO else Vector2.RIGHT
	var sp := Iso.lift(g + d * Iso.m(0.25), h_m)
	VFX.emit("puff", sp, Iso.to_screen(d).angle() - 0.25, Color(0.86, 0.94, 1.0, 0.22), 0.45)
