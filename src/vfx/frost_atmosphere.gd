class_name FrostAtmosphere
extends Node2D
## The air of the frozen shore (Cocytus, World.is_frozen_shore()). Built once per level under
## the level root and kept centred on the camera (one position write a frame):
## * snow in three depths, all GPU particles in world space: a far layer of fine flakes under
##   the actors (z -12, it reads as falling far below the camera), a mid layer among them, and
##   a few big soft out-of-focus flakes drifting past the lens (z 40); plus glints, flakes
##   that catch the light and twinkle;
## * aurora light shafts: faint cyan-to-violet curtains slanting down from the upper left,
##   one shader quad, fixed in the world so they stay put as the camera moves (off on Low);
## * cold soul-light pools along each room's back wall (a tier-1 light and a faint glow on the
##   floor) and the level's own lights pulled toward ice-blue and cyan;
## * breath: a puff of mist from the gunslinger (and now and then a nearby enemy) every couple
##   of seconds;
## * the wailing wind: a quiet looping bed of wind and distant voices.
## The cold fog (GroundFog.set_cold), the frosted vignette (PostFX.set_frost) and the grade
## preset `cocytus` are switched on by World._apply_mood().

const AREA := Vector2(2800, 1800)     # spawn box around the camera, screen px
const WIND := Vector2(0.32, 1.0)      # the snow drifts down and a little to the right
const POOL_COLOR := Color(0.45, 0.85, 1.0)

var _layers: Array[GPUParticles2D] = []
var _shafts: Node2D
var _shaft_mat: ShaderMaterial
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
	_shafts = _make_shafts()
	add_child(_shafts)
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
	_shafts.visible = Game.gfx.get("post", true)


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


func _make_shafts() -> Node2D:
	var n := ShaftQuad.new()
	n.z_as_relative = false
	n.z_index = 36
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
render_mode blend_add, unshaded;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float strength = 0.28;
varying vec2 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	// slanted world-space coordinates: u across the shafts, v along them (down-right)
	vec2 dir = normalize(vec2(0.42, 1.0));
	float u = dot(wp, vec2(dir.y, -dir.x));
	float v = dot(wp, dir);
	float sway = sin(TIME * 0.11 + u * 0.0011) * 0.012;
	float n1 = texture(noise_tex, vec2(u / 1500.0 + TIME * 0.0025 + sway, 0.31)).r;
	float n2 = texture(noise_tex, vec2(u / 420.0 - TIME * 0.004, 0.77)).r;
	// a bright core inside a soft halo, the core streaked finer
	float core = smoothstep(0.6, 0.7, n1) * (0.5 + 0.5 * smoothstep(0.4, 0.7, n2));
	float halo = smoothstep(0.48, 0.7, n1);
	float shaft = core * 0.7 + halo * 0.35;
	// curtains fade along their length, so they hang and shimmer rather than run forever
	float len = texture(noise_tex, vec2(u / 3200.0, v / 2600.0 - TIME * 0.006)).r;
	shaft *= smoothstep(0.3, 0.7, len);
	// cyan in the middle, drifting toward violet at the edges, like an aurora
	float hue = texture(noise_tex, vec2(u / 4000.0 + 0.5, v / 5000.0 + TIME * 0.003)).r;
	vec3 col = mix(vec3(0.25, 0.85, 1.0), vec3(0.55, 0.45, 1.0), smoothstep(0.4, 0.75, hue));
	// strongest at the top of the screen, where the light falls in from
	float top = mix(1.0, 0.35, SCREEN_UV.y);
	COLOR = vec4(col * shaft * strength * top, 1.0);
}
"""
	_shaft_mat = ShaderMaterial.new()
	_shaft_mat.shader = sh
	_shaft_mat.set_shader_parameter("noise_tex", preload("res://src/vfx/fog_noise.tres"))
	n.material = _shaft_mat
	return n


## One full-view quad (drawn once; the shader does the work).
class ShaftQuad extends Node2D:
	func _draw() -> void:
		var sz := Vector2(3800, 2600)
		draw_rect(Rect2(-sz * 0.5, sz), Color.WHITE)


## Per level: the cold light pools along the rooms' back walls, and the level's lights
## pulled toward ice. `rooms` is the layout's ROOMS (rects in cells).
func setup_level(dungeon: Dungeon, rooms: Array, decals: Node2D) -> void:
	for t in 3:
		for l in dungeon.lights_by_tier[t]:
			if not is_instance_valid(l):
				continue
			var c: Color = l.color
			# warm lights go pale ice-blue, the green soul-fire goes cyan
			if c.g > c.r * 1.3:
				l.color = Color(0.3, 0.85, 1.0)
			else:
				l.color = c.lerp(Color(0.68, 0.84, 1.0), 0.75)
	var pool_tex: Texture2D = VFX.T.glow
	for r in rooms:
		var rect: Array = r.get("rect", [])
		if rect.size() < 4:
			continue
		var x0: int = rect[0]
		var y0: int = rect[1]
		var x1: int = rect[2]
		var y1: int = rect[3]
		var spots: Array[Vector2i] = []
		# along the back (top-row) wall at a third and two thirds, and the left wall's middle
		for fx in [0.3, 0.72]:
			spots.append(_first_floor(dungeon, Vector2i(int(lerpf(x0, x1, fx)), y0), Vector2i(0, 1), y1 - y0))
		if y1 - y0 >= 8:
			spots.append(_first_floor(dungeon, Vector2i(x0, int(lerpf(y0, y1, 0.55))), Vector2i(1, 0), x1 - x0))
		for c in spots:
			if c.x < 0:
				continue
			var g := Iso.cell_center(c)
			dungeon.add_light(Iso.to_screen(g) - Vector2(0, Iso.h(1.2)), POOL_COLOR, 0.75, 4.2, 80.0, 1)
			var s := Sprite2D.new()
			s.texture = pool_tex
			s.material = VFX.add_mat
			s.position = Iso.to_screen(g)
			var k := Iso.m(3.2) / 128.0
			s.scale = Vector2(k, k * Iso.K)
			s.modulate = Color(0.2, 0.55, 0.75, 0.32)
			decals.add_child(s)


## The first floor cell from `c` stepping along `step` (at most n steps); (-1,-1) if none.
func _first_floor(dungeon: Dungeon, c: Vector2i, step: Vector2i, n: int) -> Vector2i:
	for i in n + 1:
		var q := c + step * i
		if dungeon.is_floor(q) and not dungeon.block.has(q):
			return q
	return Vector2i(-1, -1)


func _process(dt: float) -> void:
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
