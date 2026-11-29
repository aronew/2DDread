class_name RockPatches
extends Node2D
## Black lava rock laid over walkable cells the Phlegethon's paintings show as lava or leave
## unpainted (LayoutPhlegethon.ROCK, from tools/rooms/rock_patches.py), so every path visibly
## connects: the owner's call, 2026-11-29 ("just add black floor to have it connect"). Each
## cell is a slightly ragged slab of cooled basalt with cracks; where it meets lava (a
## neighbour that isn't walkable) a hot seam glows along the edge and, on the camera side, a
## short dark face drops into the lava. Above the paintings (z -13), under decals and actors.

const FACE_M := 0.55
const TOP := Color(0.13, 0.1, 0.11)
const TOP_HI := Color(0.2, 0.15, 0.16)
const INK := Color(0.03, 0.02, 0.03)
const SEAM := Color(2.0, 0.75, 0.15, 0.85)

var cells := {}
var _d: Dungeon


func setup(list: Array, d: Dungeon) -> void:
	_d = d
	for c in list:
		cells[c] = true
	z_index = -13
	queue_redraw()


func _corner(t: Vector2) -> Vector2:
	return Iso.to_screen(Iso.tile_to_ground(t))


func _h(a: float, b: float) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)


func _lava(c: Vector2i) -> bool:
	return not cells.has(c) and (not _d.floor_kind.has(c) or _d.walk_blocked(c))


func _draw() -> void:
	# faces first (camera side, toward lava), then the slabs over them
	for c in cells:
		for e in [[Vector2i(0, 1), Vector2(0, 1), Vector2(1, 1)], [Vector2i(1, 0), Vector2(1, 0), Vector2(1, 1)]]:
			if not _lava(c + e[0]):
				continue
			var a := _corner(Vector2(c) + e[1])
			var b := _corner(Vector2(c) + e[2])
			var h := Iso.h(FACE_M) * (0.8 + 0.4 * _h(c.x, c.y))
			draw_polygon(PackedVector2Array([a, b, b + Vector2(0, h), a + Vector2(0, h)]),
				PackedColorArray([TOP, TOP, Color(1.4, 0.45, 0.1), Color(1.4, 0.45, 0.1)]))
	for c in cells:
		var ctr := _corner(Vector2(c) + Vector2(0.5, 0.5))
		# a ragged slab: the cell's diamond grown a little, corners nudged per cell
		var pts := PackedVector2Array()
		var k := 0
		for t in [Vector2(0, 0), Vector2(0.5, -0.04), Vector2(1, 0), Vector2(1.04, 0.5), Vector2(1, 1), Vector2(0.5, 1.04), Vector2(0, 1), Vector2(-0.04, 0.5)]:
			var j := (_h(c.x * 3.1 + k, c.y * 1.7) - 0.5) * 0.08
			var p := _corner(Vector2(c) + t + Vector2(j, -j))
			pts.append(ctr + (p - ctr) * 1.06)
			k += 1
		draw_colored_polygon(pts, TOP)
		# a few lighter plates and dark cracks, so it reads as broken rock, not a hole
		for n in 3:
			var o := Vector2(_h(c.x + n, c.y) - 0.5, _h(c.x, c.y + n) - 0.5) * 0.55
			var q := _corner(Vector2(c) + Vector2(0.5, 0.5) + o)
			var r := 14.0 + 10.0 * _h(c.x + n * 2, c.y + n)
			draw_colored_polygon(PackedVector2Array([q + Vector2(-r, 0), q + Vector2(0, -r * 0.5), q + Vector2(r, 0), q + Vector2(0, r * 0.5)]), TOP_HI)
		for n in 2:
			var a := _corner(Vector2(c) + Vector2(_h(c.x, c.y + n * 5), _h(c.x + n * 5, c.y)))
			var b := _corner(Vector2(c) + Vector2(_h(c.x + 9, c.y + n), _h(c.x + n, c.y + 9)))
			draw_line(a, a.lerp(b, 0.6), INK, 2.0, true)
	# hot seams wherever a slab meets lava
	for c in cells:
		for e in [[Vector2i(0, 1), Vector2(0, 1), Vector2(1, 1)], [Vector2i(1, 0), Vector2(1, 0), Vector2(1, 1)],
				[Vector2i(0, -1), Vector2(0, 0), Vector2(1, 0)], [Vector2i(-1, 0), Vector2(0, 0), Vector2(0, 1)]]:
			if not _lava(c + e[0]):
				continue
			var a := _corner(Vector2(c) + e[1])
			var b := _corner(Vector2(c) + e[2])
			draw_line(a, b, INK, 5.0, true)
			draw_line(a + Vector2(0, 3), b + Vector2(0, 3), SEAM, 2.0, true)
