class_name TalosRemnant
extends Brute
## Talos Remnant: a bronze giant with a molten core. Its hammer slam sends a ring of fire
## racing out across the island (a SoulRing: dash through it or outrun it). The core
## burns through its back plates: hit it from behind (back_mult). No charge.


func setup(d: EnemyData, g: Vector2, opts := {}) -> void:
	super.setup(d, g, opts)
	slam_r_m = 3.0
	slam_reach_m = 1.8
	can_charge = false


func after_slam(at: Vector2) -> void:
	var ring := SoulRing.new()
	ring.fire = true
	ring.setup(at, Iso.m(8.0), 1.1, data.damage * dmg_mult * 0.55, self)
	Game.world.add_hazard(ring)
	if VFX.post:
		VFX.post.shockwave(Iso.to_screen(at), Iso.m(4.0), 0.4, 0.6)
