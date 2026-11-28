class_name Amphora
extends Spitter
## Amphora Spitter: a walking funeral urn with a claw arm and fire in its mouth. Slow; it
## spits one big molten glob onto where you are heading (a red circle, then burning ground),
## and when it breaks it bursts into fire that burns everyone near it, enemies too.

var _burst := false


func _fire(p) -> void:
	var mouth := gpos + Vector2(0, -1)
	var at: Vector2 = p.gpos + p.vel * 0.7
	if not Game.dungeon.is_floor(Iso.cell_of(at)):
		at = p.gpos
	var s := SkyStrike.new()
	s.setup(at, 1.7, 0.95, data.damage * dmg_mult, "fire", self, mouth)
	Game.world.add_hazard(s)
	VFX.flash_layer(VFX.T.star6, Iso.lift(gpos, 1.6), randf() * TAU, Color(2.6, 1.2, 0.3, 1.0), Vector2(0.4, 0.4), Vector2(1.4, 1.4), 0.16)
	Audio.play("spitter_spit", gpos, 2.0, 0.6)


func on_death(info: DamageInfo) -> void:
	super.on_death(info)
	if _burst:
		return
	_burst = true
	var blast := TimedBlast.new()
	blast.setup(gpos, Iso.m(2.6), 0.12, data.damage * dmg_mult * 1.6, self, Color(1.0, 0.5, 0.15))
	Game.world.add_hazard(blast)
	var fire := GroundHazard.new()
	fire.setup(gpos, Iso.m(1.8), 3.0, self)
	Game.world.add_hazard(fire)
