class_name PathGuide
extends Node2D
## A trail of soft gold chevrons on the floor from the gunslinger toward where to go next
## (EncounterDirector.next_goal: the next room on the way, skipping side branches marked
## "optional", then the open exit portal), following the walkable path, so a branching
## level like the Phlegethon's islands never leaves you guessing. Hidden during a fight.
## Gold, never red: it must not read as a telegraph.

const SHOW_CELLS := 14     # how far along the path the trail reaches
const STEP := 1            # a chevron every N path cells
const REPATH := 0.4

var _path: PackedVector2Array = PackedVector2Array()   # ground points
var _t := 0.0
var _repath_t := 0.0
var goal_name := ""


func _ready() -> void:
	z_index = -12   # on the floor, under actors
	material = VFX.add_mat


func _process(dt: float) -> void:
	_t += dt
	_repath_t -= dt
	if _repath_t <= 0.0:
		_repath_t = REPATH
		_repath()
	queue_redraw()


func _repath() -> void:
	_path = PackedVector2Array()
	goal_name = ""
	var w = Game.world
	var pl = Game.player
	if w == null or pl == null or not pl.alive or Game.in_hub or w.director == null or w.director.active != null:
		return
	var g: Dictionary = w.director.next_goal()
	if g.is_empty():
		return
	var start := Iso.cell_of(pl.gpos)
	var goal: Vector2i = g["cell"]
	var room = g["room"]
	if room != null and room.rect.has_point(start):
		return   # already there
	goal_name = g["name"]
	# BFS from the goal so the parent chain walks toward it
	var d: Dungeon = Game.dungeon
	var prev := {goal: goal}
	var q: Array = [goal]
	var found := false
	var i := 0
	while i < q.size():
		var c: Vector2i = q[i]
		i += 1
		if c == start:
			found = true
			break
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + o
			if not prev.has(n) and d.is_floor(n) and not d.walk_blocked(n):
				prev[n] = c
				q.append(n)
	if not found:
		return
	var c := start
	for k in SHOW_CELLS:
		if c == goal:
			break
		c = prev[c]
		_path.append(Iso.cell_center(c))


func _draw() -> void:
	if _path.size() < 2:
		return
	for k in range(0, _path.size() - 1, STEP):
		var a := _path[k]
		var dir := (_path[k + 1] - _path[maxi(k - 1, 0)]).normalized()
		# a pulse running along the trail toward the goal
		var wave := 0.5 + 0.5 * sin(_t * 5.0 - k * 0.7)
		var fade := 1.0 - float(k) / _path.size()
		var alpha := (0.55 + 0.45 * wave) * (0.4 + 0.6 * fade)
		if Game.dungeon.ice_at(a) > 0.2 or FrostVent.near(get_tree(), a, Iso.m(0.6)):
			alpha *= 0.3   # dimmed over hazards (black ice, a vent's ring) so they read first
		var s := Iso.m(0.6)
		var side := dir.orthogonal()
		var tip := Iso.to_screen(a + dir * s)
		var l := Iso.to_screen(a - dir * s * 0.4 + side * s)
		var r := Iso.to_screen(a - dir * s * 0.4 - side * s)
		var col := Color(1.8, 1.15, 0.3, alpha)
		draw_texture_rect(VFX.T.glow, Rect2(Iso.to_screen(a) - Vector2(40, 20), Vector2(80, 40)), false, Color(1.6, 1.1, 0.35, alpha * 0.35))
		draw_polyline(PackedVector2Array([l, tip, r]), col, 10.0, true)
		draw_polyline(PackedVector2Array([l, tip, r]), Color(2.6, 1.8, 0.7, alpha), 3.5, true)
