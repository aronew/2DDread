class_name BlackIce
extends Node2D
## Black ice (Cocytus, the frozen shore): the layout's BLACK_ICE rectangles of floor cells are
## frozen slick. Gameplay lives in Dungeon.ice / Dungeon.ice_at() (a smooth 0..1 field, so
## grip blends over half a cell instead of snapping at a cell edge) and in the actors' own
## physics: Player._update_move (less grip, a drift on dash exits), Enemy._integrate (knocked
## bodies skate and slam into walls: Frost.wall_impact). This node only draws the sheet: one
## quad over the ice's bounding box with black_ice.gdshader, between the paintings (z -14)
## and the decals and telegraphs (z -12), so red rings stay on top of it.

const SHADER := preload("res://src/vfx/shaders/black_ice.gdshader")
const NOISE := preload("res://src/vfx/noise_tex.tres")

var _mat: ShaderMaterial
var _poly := PackedVector2Array()
var _uv := PackedVector2Array()
var _t := 0.0


## rects: [[i0, j0, i1, j1], ...] inclusive, in map cells. Only floor cells freeze.
func setup(rects: Array, dungeon: Dungeon) -> void:
	for r in rects:
		for j in range(int(r[1]), int(r[3]) + 1):
			for i in range(int(r[0]), int(r[2]) + 1):
				var c := Vector2i(i, j)
				if dungeon.is_floor(c) and not dungeon.is_bridge(c):
					dungeon.ice[c] = true
	if dungeon.ice.is_empty():
		return
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := Vector2i(-(1 << 20), -(1 << 20))
	for c in dungeon.ice:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	lo -= Vector2i(1, 1)
	hi += Vector2i(2, 2)
	var sz := hi - lo
	var img := Image.create(sz.x, sz.y, false, Image.FORMAT_L8)
	img.fill(Color.BLACK)
	for c in dungeon.ice:
		img.set_pixel(c.x - lo.x, c.y - lo.y, Color.WHITE)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("mask", ImageTexture.create_from_image(img))
	_mat.set_shader_parameter("noise_tex", NOISE)
	_mat.set_shader_parameter("size", Vector2(sz))
	material = _mat
	z_as_relative = false
	z_index = -13
	for k in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var t: Vector2 = Vector2(lo) + k * Vector2(sz)
		_poly.append(Iso.to_screen(Iso.tile_to_ground(t)))
		_uv.append(k)
	queue_redraw()


func _draw() -> void:
	if _poly.size() == 4:
		draw_polygon(_poly, PackedColorArray([Color.WHITE]), _uv)


func _process(dt: float) -> void:
	if _mat == null:
		return
	_t += dt
	_mat.set_shader_parameter("time_s", _t)
	if Game.camera:
		_mat.set_shader_parameter("cam", Game.camera.global_position)
