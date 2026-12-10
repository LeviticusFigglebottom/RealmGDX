extends SceneTree
## RNG parity with SIM_CONTRACT §4.1 (reference values from a Python port of the C++).
const R := preload("res://people/people_rng.gd")

func _init() -> void:
	var fails := 0
	var cases := [[R.mix64(0), -2152535657050944081], [R.mix64(12345), 2454886589211414944],
		[R.mix64(R.mix64(1)), 6791897765849424158],
		[R.rng(42, (1 << 56) | 7, R.PPL_RUMOUR, 1440, 3), -3599033139664336822]]
	for c in cases:
		if c[0] != c[1]:
			fails += 1
			print("RNG FAIL got %d want %d" % [c[0], c[1]])
	var cur = R.Cursor.new(1, 2, 3, 4)
	var a = cur.next()
	print("cursor ok %d" % a)
	print("TEST test_rng %s" % ("PASS" if fails == 0 else "FAIL"))
	quit(0 if fails == 0 else 1)
