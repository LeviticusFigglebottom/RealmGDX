extends "res://tests/saves/test_every_place_stands.gd"
## test_every_place_stands on six more home lands of today and one rolled.
##   godot --headless --path game --script res://tests/saves/test_every_place_stands_b.gd


func _lands() -> Array:
	var out: Array = [2, 3, 99, 512, 7001, 20261223].map(func(n: int) -> Array: return [n, ValleySession.GROUND_REV])
	out.append([randi_range(1000, 2000000000), ValleySession.GROUND_REV])
	return out
