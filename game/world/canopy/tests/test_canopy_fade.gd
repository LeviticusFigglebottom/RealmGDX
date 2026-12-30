extends SceneTree
## Lane creatures: the one rule for cutting tree crowns out of the way of a fight (world/canopy/canopy_fade.gd).
##   LINE    a crown's point on the line of sight to the hero or to a foe is cut; one wide of it is whole
##   BEYOND  nothing behind the body it is cut to, and nothing behind the lens
##   TRUNK   no wood within 2 m of the tree's foot, however it stands; a leaf there is cut
##   PACK    the four nearest foes are cut to, nearest first; one far off is not
##   EASE    the cut comes in a quarter of a second and goes when the fight is over; whole crowns cost nothing
##   SOFT    each foe has his own gap, which opens, glides after him and closes: nothing jumps
##   GRAIN   a half-cut point drops about half its dither cells, in InteriorView's grain
##   KNOWS   a foe who has seen him counts whatever his row's state says; one at rest, dead or yielded does not
##   SHADER  the include holds the same numbers and never cuts in the shadow pass
## Run: godot --headless --path game --script res://world/canopy/tests/test_canopy_fade.gd

var _passed := 0
var _failed := 0


func _ok(gate: String, label: String, cond: bool, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s - %s" % [gate, label, detail])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s - %s" % [gate, label, detail])


func _initialize() -> void:
	var lens := Vector3(0.0, 6.0, 10.0)
	var hero := Vector3(0.0, 1.0, 0.0)
	var wolf := Vector3(5.0, 1.0, -2.0)
	var foes: Array[Vector3] = [wolf]
	var mid := lens.lerp(hero, 0.5)                     # a crown half way down the line, 3.5 m up
	var on_line := CanopyFade.amount(mid, 0.0, lens, hero, foes, 1.0)
	var wide := CanopyFade.amount(mid + Vector3(2.4, 0.0, 0.0), 0.0, lens, hero, [] as Array[Vector3], 1.0)
	var to_wolf := CanopyFade.amount(lens.lerp(wolf, 0.5), 0.0, lens, hero, foes, 1.0)
	var no_wolf := CanopyFade.amount(lens.lerp(wolf, 0.5), 0.0, lens, hero, [] as Array[Vector3], 1.0)
	_ok("LINE", "a point of the crown on the line to the hero is cut, one 2.4 m wide of it is whole", on_line == 1.0 and wide == 0.0, "%.2f, %.2f" % [on_line, wide])
	_ok("LINE", "and so is one on the line to a foe, only while that foe is cut to", to_wolf == 1.0 and no_wolf < 0.05, "%.2f with the wolf, %.2f without" % [to_wolf, no_wolf])
	var edge := CanopyFade.amount(mid + Vector3(1.9, 0.0, 0.0), 0.0, lens, hero, [] as Array[Vector3], 1.0)
	_ok("LINE", "between 1.6 and 2.2 m from the line it thins out", edge > 0.2 and edge < 0.8, "%.2f at 1.9 m" % edge)

	var past := hero + (hero - lens).normalized() * 3.0 + Vector3(0.0, 4.0, 0.0)
	var behind := lens - (hero - lens).normalized() * 2.0
	_ok("BEYOND", "nothing past the hero, nothing behind the lens", CanopyFade.amount(past, -10.0, lens, hero, [] as Array[Vector3], 1.0) == 0.0 and CanopyFade.amount(behind, -10.0, lens, hero, [] as Array[Vector3], 1.0) == 0.0)

	var low := lens.lerp(hero, 0.8)                     # 2.0 m up on flat ground: at the trunk line
	var trunk := CanopyFade.amount(Vector3(low.x, 1.9, low.z), 0.0, lens, hero, foes, 1.0)
	var hill := CanopyFade.amount(mid, mid.y - 1.5, lens, hero, foes, 1.0)
	_ok("TRUNK", "a trunk is never cut: 1.9 m over the foot, and a tree whose foot is high on a bank", trunk == 0.0 and hill == 0.0, "%.2f, %.2f" % [trunk, hill])
	var leaf := CanopyFade.amount(Vector3(low.x, 1.9, low.z), 0.0, lens, hero, foes, 1.0, true)
	_ok("TRUNK", "a leaf hanging 1.9 m over the foot is cut", leaf == 1.0, "%.2f" % leaf)

	var pack: Array = [Vector3(9, 0, 0), Vector3(3, 0, 0), Vector3(40, 0, 0), Vector3(0, 0, -5), Vector3(6, 0, 0), Vector3(-7, 0, 0), Vector3(2, 0, 2)]
	var picked := CanopyFade.pick(Vector3.ZERO, pack)
	var again := CanopyFade.pick(Vector3.ZERO, [pack[6], pack[5], pack[4], pack[3], pack[2], pack[1], pack[0]])
	_ok("PACK", "the four nearest within 14 m, nearest first, whatever order they come in", picked.size() == 4 and picked[0] == Vector3(2, 1, 2) and picked[1] == Vector3(3, 1, 0) and picked[3] == Vector3(6, 1, 0) and picked == again, str(picked))
	var giant := CanopyFade.pick(Vector3.ZERO, [Vector4(4, 0, 0, 3.6), Vector3(3, 0, 0)])
	_ok("PACK", "a giant is cut to at the height of his own chest", giant == ([Vector3(3, 1, 0), Vector3(4, 3.6, 0)] as Array[Vector3]), str(giant))

	var f := CanopyFade.new()
	_ok("EASE", "no fight: whole crowns", f.cut == 0.0)
	var mat := ShaderMaterial.new()
	var steps := 0
	while f.cut < 1.0 and steps < 600:
		f.follow([mat], Vector3.ZERO, pack, true, 1.0 / 60.0)
		steps += 1
	_ok("EASE", "the cut comes in about a quarter of a second, not in one frame", steps >= 12 and steps <= 18, "%d frames at 60" % steps)
	f.follow([mat], Vector3.ZERO, [], true, 1.0 / 60.0)
	var going := f.cut
	var over := f.foes.size()
	for _i in 30:
		f.follow([mat], Vector3.ZERO, pack, false, 1.0 / 60.0)
	_ok("EASE", "it goes when nobody is left to cut to, and when the fight is over", going < 1.0 and f.cut == 0.0, "%.2f, %.2f" % [going, f.cut])
	_ok("EASE", "while they close, they close over the last foes, and then nobody is kept", over == 4 and f.foes.is_empty(), "%d, then %d" % [over, f.foes.size()])
	_ok("EASE", "with the cut at 0 nothing is dropped anywhere", not CanopyFade.dropped(mid, 0.0, lens, hero, foes, 0.0, Vector2(3, 3)))

	# A foe steps into reach of a fight that is on, walks 8 m across it, and out again: no point of the crown may jump.
	var g := CanopyFade.new()
	var one := Vector3(4, 0, 0)
	for _i in 60:
		g.follow([], Vector3.ZERO, [one], true, 1.0 / 60.0)
	var jump := 0.0
	var most := 0.0
	var eye := Vector3(0, 3, 6)
	var spots: Array[Vector3] = [eye.lerp(Vector3(-5, 1, -4), 0.5), eye.lerp(Vector3(-1, 1, -4), 0.5), eye.lerp(Vector3(3, 1, -4), 0.5)]
	var had := [0.0, 0.0, 0.0]
	var old_jump := 0.0                                  # the planted fault: the nearest foes cut to as they come, as it was
	var old_had := [0.0, 0.0, 0.0]
	for k in 150:
		var at := Vector3(-5.0 + 8.0 * clampf(float(int((k - 30) / 3.0) * 3) / 60.0, 0.0, 1.0), 0, -4)        # twenty looks a second, 8 m/s
		g.follow([], Vector3.ZERO, [one, at] if k < 110 else [one], true, 1.0 / 60.0)
		for q in 3:
			var a := CanopyFade.amount(spots[q], -10.0, eye, Vector3(0, 1, 0), g.foes, g.cut, true, g.open)
			jump = maxf(jump, absf(a - float(had[q]))) if k > 0 else jump
			most = maxf(most, a)
			had[q] = a
			var b := CanopyFade.amount(spots[q], -10.0, eye, Vector3(0, 1, 0), CanopyFade.pick(Vector3.ZERO, [one, at] if k < 110 else [one]), g.cut, true)
			old_jump = maxf(old_jump, absf(b - float(old_had[q]))) if k > 0 else old_jump
			old_had[q] = b
	_ok("SOFT", "a foe who comes into reach, runs through it and leaves opens and closes his gap over many frames", jump < 0.35 and old_jump > 0.35 and most > 0.95 and g.foes.size() == 1, "the largest step in one frame %.2f (%.2f without gaps of their own), fully open %.2f, %d foe left" % [jump, old_jump, most, g.foes.size()])

	var awake := {"id": "a", "valid": true, "hostile": true, "aggro": true, "state": "idle"}      # behind a crown, waiting his turn
	_ok("KNOWS", "a foe who has seen him counts while his row says idle or patrol", CombatReadiness.knows_of_him(awake) and CombatReadiness.knows_of_him(awake.merged({"state": "patrol"}, true)))
	_ok("KNOWS", "one who has not, at rest, does not; nor one who is down or gave up", not CombatReadiness.knows_of_him(awake.merged({"aggro": false}, true)) and not CombatReadiness.knows_of_him(awake.merged({"state": "yielded"}, true)) and not CombatReadiness.knows_of_him(awake.merged({"state": "defeated"}, true)))
	_ok("KNOWS", "a townsman near him (a bystander's row, without a state) puts nobody on guard; one who has turned on him does",
		not CombatReadiness.knows_of_him({"id": "resident:1", "valid": true, "bystander": true, "hostile": false, "aggro": false})
		and CombatReadiness.knows_of_him({"id": "inn_npc:1", "valid": true, "bystander": false, "hostile": true, "aggro": true}))

	var n := 0
	var total := 0
	for x in 64:
		for y in 64:
			total += 1
			n += 1 if CanopyFade.dropped(mid, 0.0, lens, hero, foes, 0.5, Vector2(x, y)) else 0
	var share := float(n) / total
	_ok("GRAIN", "at half strength about half the dither cells of a point are dropped", share > 0.42 and share < 0.58, "%.2f" % share)
	_ok("GRAIN", "the grain is InteriorView's", is_equal_approx(CanopyFade.grain(Vector2(17, 5)), fposmod(52.9829189 * fposmod(17.0 * 0.06711056 + 5.0 * 0.00583715, 1.0), 1.0)))

	var inc := FileAccess.get_file_as_string("res://shaders/canopy_cut.gdshaderinc")
	var cutter := FileAccess.get_file_as_string("res://world/interior_cut.gdshader")
	_ok("SHADER", "the include has the helper's radius and trunk height", inc.contains("vec2(%.1f, %.1f)" % [CanopyFade.RADIUS.x, CanopyFade.RADIUS.y]) and inc.contains("canopy_trunk_m = %.1f" % CanopyFade.TRUNK_M) and inc.contains("canopy_foes[%d]" % CanopyFade.MAX_FOES))
	_ok("SHADER", "it leaves the shadow pass alone and uses the same grain and fall-off as the walls", inc.contains("return !shadow_pass && canopy_amount(p, lens, false)") and inc.contains("(!leaf && p.y - canopy_foot_y < canopy_trunk_m)") and inc.contains("52.9829189") and cutter.contains("52.9829189") and inc.contains("smoothstep(len - 0.5, len - 0.3, t)") and cutter.contains("smoothstep(len - 0.5, len - 0.3, t)"))
	var tree := FileAccess.get_file_as_string("res://shaders/nature_tree.gdshader")
	_ok("SHADER", "a fine tree gives only its leaves to a fight, its bole stands whole", tree.contains("if (!IN_SHADOW_PASS && leafy > 0.5)") and tree.contains("cleared = max(cleared, canopy_amount(wp, CAMERA_POSITION_WORLD, true))") and not tree.contains("discard;"))
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)
