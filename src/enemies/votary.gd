class_name Votary
extends Spitter
## Pyre Votary: a robed priest swinging a burning skull on a chain. Keeps its distance
## like a Hex Witch, but instead of shard fans it swings the censer and lobs fire high:
## globs fall on red circles at and around the player and leave burning ground (SkyStrike
## "fire"), so it herds you while the others close in.


func _fire(p) -> void:
	var n := 3 if not is_elite else 5
	var mouth := gpos + facing * Iso.m(0.8)
	for i in n:
		var at: Vector2 = p.gpos + p.vel * 0.9 if i == 0 else p.gpos + Vector2.from_angle(randf() * TAU) * Iso.m(randf_range(1.8, 3.6))
		if not Game.dungeon.is_floor(Iso.cell_of(at)):
			at = p.gpos
		var s := SkyStrike.new()
		s.setup(at, 1.25, 1.0 + i * 0.12, data.damage * dmg_mult, "fire", self, mouth)
		Game.world.add_hazard(s)
	VFX.muzzle(Iso.lift(mouth, 1.3), facing, {"color": Color(1.0, 0.5, 0.15), "scale": 0.8, "light": 1.6, "range": 3.0})
	Audio.play("spitter_spit", gpos, 0.0, 0.8)
