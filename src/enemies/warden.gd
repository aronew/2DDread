class_name Warden
extends Brute
## Ribbound Warden: a hulking rib-caged skeleton behind a coffin shield (frontal armour),
## chopping a crescent axe down on a wide circle. No charge: it walks the islands slowly
## and makes you go round it.


func setup(d: EnemyData, g: Vector2, opts := {}) -> void:
	super.setup(d, g, opts)
	slam_r_m = 3.6
	slam_reach_m = 2.2
	can_charge = false
