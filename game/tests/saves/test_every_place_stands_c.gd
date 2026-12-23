extends "res://tests/saves/test_every_place_stands.gd"
## test_every_place_stands on six more home lands of today and one of the old ground.
##   godot --headless --path game --script res://tests/saves/test_every_place_stands_c.gd


func _lands() -> Array:
	var out: Array = [31337, 4242424, 88888888, 123456789, 987654321, 2000000011].map(func(n: int) -> Array: return [n, ValleySession.GROUND_REV])
	out.append([1, 1])       # the ground from before the natural slopes
	return out
