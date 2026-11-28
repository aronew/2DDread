class_name Hoplite
extends Brute
## Ash Hoplite (the owner's Phlegethon roster): a skeleton spearman. Its round shield
## covers the front like a Legionnaire's tower shield, but it is lighter and quicker, and it
## attacks with a spear thrust down a marked lane, lunging behind it; it can still rush with
## the shield.


func setup(d: EnemyData, g: Vector2, opts := {}) -> void:
	super.setup(d, g, opts)
	thrust = true
	thrust_len_m = 4.2
