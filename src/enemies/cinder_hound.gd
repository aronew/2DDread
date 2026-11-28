class_name CinderHound
extends Mite
## Cinder Hound: a two-headed hound of ash and bone. Hunts like a hellhound (flanking arcs,
## a telegraphed pounce), but its pounce leaves a short trail of burning ground behind it.

var _trail := 0


func think(dt: float) -> void:
	super.think(dt)
	if state != S.ATTACK:
		_trail = 0
	elif _trail < 2 and state_t > LUNGE_TIME * (0.3 + 0.4 * _trail):
		_trail += 1
		var fire := GroundHazard.new()
		fire.setup(gpos, Iso.m(0.9), 2.2, self)
		fire.hurts_enemies = false
		fire.dps = 12.0
		Game.world.add_hazard(fire)
