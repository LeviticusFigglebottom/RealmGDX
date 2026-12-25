extends SceneTree
## A horse ridden into the valley's water comes out again (QA audit 4: at (-58, 20) she never did, in any direction, at any
## gait). The real basin, seed 11, country off. Points where she can stand in water (deeper than she calls dry, no deeper
## than she will enter) are taken all over it; from each she is asked to go one way after another, by her own word on where she may go.
##   HR0  the valley boots, the horse is there, and there is water to stand in
##   HR1  wherever a rider can get in from the land there is a way out again (every metre tried by her own answer to "may I go
##        that way"), and mostly riding straight on finds it, at QA's spot too
##   HR2  she still balks at deep water and at a bank from dry land (she climbs none she could not climb before)
##   HR3  PLANTED: with the old rule (HorseBody.scramble off) she is caught at one point or more, so HR1 would see it
##   godot --headless --path game --script res://mounts/tests/test_horse_river.gd      (about 1 min)

const LJ := preload("res://tests/life/life_journey.gd")
const DT := 1.0 / 30.0
const WAYS := 12
const TRY_S := 20.0
const WINDOW := 22.0

var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "0")
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> bool:
	if not ok:
		fails += 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, detail.left(900)])
	return ok


func _depth(hb: HorseBody, x: float, z: float) -> float:
	var g := hb.terrain.ground_y(x, z)
	var w := hb.terrain.water_y(Vector3(x, g, z))
	return maxf(0.0, w - g) if is_finite(w) else 0.0


## The metres she may come to from `from` by her own answer to "may I go that way" (HorseBody._blocked_along), no farther
## than WINDOW from `mid`. `fresh`: she has not been in water yet (a rider on the land round about).
func _reach(hb: HorseBody, from: Array[Vector2i], mid: Vector2, fresh: bool) -> Dictionary:
	var seen := {}
	for c: Vector2i in from:
		seen[c] = true
	var open := from.duplicate()
	while not open.is_empty():
		var c: Vector2i = open.pop_front()
		hb.global_position = Vector3(c.x, hb.terrain.ground_y(c.x, c.y), c.y)
		if fresh:
			hb._wet_at = Vector2.INF
		for k in 8:
			var n := c + Vector2i(roundi(sin(TAU * k / 8.0)), roundi(cos(TAU * k / 8.0)))
			if seen.has(n) or maxf(absf(n.x - mid.x), absf(n.y - mid.y)) > WINDOW:
				continue
			if hb._blocked_along(Vector3(n.x - c.x, 0.0, n.y - c.y).normalized(), 1.0) == &"":
				seen[n] = true
				open.append(n)
	return seen


## "out": from `p` she comes to the edge of the ground looked over, dry; "closed": she does not, and nobody riding in from
## that edge gets to `p` either; "trap": in, and not out.
func _asked(hb: HorseBody, p: Vector2) -> String:
	var here := Vector2i(roundi(p.x), roundi(p.y))
	var edge: Array[Vector2i] = []
	var w := int(WINDOW)
	for i in range(-w, w + 1):
		for c: Vector2i in [here + Vector2i(i, -w), here + Vector2i(i, w), here + Vector2i(-w, i), here + Vector2i(w, i)]:
			if hb.terrain.inside(c.x, c.y) and _depth(hb, c.x, c.y) < 0.05:
				edge.append(c)
	hb._wet_at = p
	var out := _reach(hb, [here], p, false)
	if edge.any(func(c: Vector2i) -> bool: return out.has(c)):
		return "out"
	return "trap" if _reach(hb, edge, p, true).has(here) else "closed"


## Whether she reaches dry ground from `p` ridden straight on in one of WAYS directions, as a rider in a hurry tries.
## She looks for the gap in a bank herself (HorseBody._fan) and turns to it where she stands: he holds on for BALK_S.
## (Half a turn takes her 1.7 s. A rider who wants out keeps Forward pressed while he sees her turn; 0.3 s, as it was asked before
## she could do this, ended the try before she had moved a foot.)
const BALK_S := 3.0


func _rides_out(hb: HorseBody, p: Vector2) -> bool:
	for k in WAYS:
		var a := TAU * float(k) / WAYS
		hb.global_position = Vector3(p.x, hb.terrain.ground_y(p.x, p.y), p.y)
		hb.heading = a
		hb.speed = 0.0
		hb.yaw_rate = 0.0
		hb.stamina = 100.0
		hb._wet_at = p
		var d := Vector3(sin(a), 0.0, cos(a))
		var t := 0.0
		var stood := 0.0
		while t < TRY_S:
			hb._step(d, false, false, DT, true, true)
			t += DT
			if hb.water_depth < 0.1 and Vector2(hb.global_position.x, hb.global_position.z).distance_to(p) > 10.0:
				return true
			stood = stood + DT if hb.speed == 0.0 and hb.refusal != &"" else 0.0
			if stood > BALK_S:
				break                  # she balks here: another way
	return false


func _run() -> void:
	var j := await LJ.begin(self, "horse_river")
	var v := j.get("v") as LivingValley
	if not _gate("HR0", bool(j.get("ok", false)), "the valley boots", String(j.get("error", ""))):
		quit(1)
		return
	for _i in 30:
		await physics_frame
	var mo := ValleyMounts.of(v)
	mo.grant_horse(0, "bramble", "earned")
	var hb := mo.body(0)
	hb.set_physics_process(false)
	hb.mode = &"stabled"
	var lo := MountData.rf("wade_m", 0.35)
	var hi := MountData.rf("deep_m", 1.1)
	var pts: Array[Vector2] = [Vector2(-58.0, 20.0), Vector2(-76.0, 12.0)]
	var wet := 0
	for xi in range(-60, 61):
		for zi in range(-60, 61):
			var x := float(xi) * 4.0
			var z := float(zi) * 4.0
			if not hb.terrain.inside(x, z):
				continue
			var d := _depth(hb, x, z)
			if d > lo and d <= hi:
				wet += 1
				pts.append(Vector2(x, z))
	_gate("HR0", pts.size() >= 20, "there is water to stand in", "%d spots on a 4 m grid, %d asked" % [wet, pts.size()])
	var caught: Array[String] = []
	var pool: Array[Vector2] = []
	var held: Array[Vector2] = []
	for p: Vector2 in pts:
		var word := _asked(hb, p)
		if word == "closed":
			pool.append(p)
			continue
		if word == "trap":
			caught.append(str(p))
		if not _rides_out(hb, p):
			held.append(p)
	# Straight on for 10 m: QA's river spot and most others. Under a terraced bank, or in the old pit by the pond with its one
	# stair of ledges, the rider has to look about him (14 of 77 on this ground).
	var qa := [Vector2(-58.0, 20.0)]
	_gate("HR1", caught.is_empty() and held.size() * 4 < pts.size() and not held.any(func(p: Vector2) -> bool: return qa.has(p)),
		"wherever she can get in there is a way out, and mostly riding straight on finds it",
		"of %d: no way out %s; not straight on %s; pits nobody rides into %s" % [pts.size(), str(caught), str(held), str(pool)])
	# From dry land nothing changed: the same answer with and without the new rule.
	var differs := 0
	var asked := 0
	for i in 400:
		var x := RealmRng.draw_f01(11, i, RealmRng.STREAM_CNT_TEXT, 0, 1) * 300.0 - 150.0
		var z := RealmRng.draw_f01(11, i, RealmRng.STREAM_CNT_TEXT, 0, 2) * 300.0 - 150.0
		if _depth(hb, x, z) > 0.0 or not hb.terrain.inside(x, z):
			continue
		hb.global_position = Vector3(x, hb.terrain.ground_y(x, z), z)
		hb._wet_at = Vector2.INF
		for k in 8:
			var d := Vector3(sin(TAU * k / 8.0), 0.0, cos(TAU * k / 8.0))
			HorseBody.scramble = true
			var now := hb._blocked_along(d, 1.0)
			HorseBody.scramble = false
			asked += 1
			differs += int(now != hb._blocked_along(d, 1.0))
	HorseBody.scramble = true
	_gate("HR2", asked > 500 and differs == 0, "from dry land she balks where she balked before", "%d ways asked, %d differ" % [asked, differs])
	HorseBody.scramble = false
	var old: Array[Vector2] = []
	for p: Vector2 in pts:
		if not pool.has(p) and not _rides_out(hb, p):
			old.append(p)
	HorseBody.scramble = true
	_gate("HR3", not old.is_empty(), "planted: with the old rule she is caught", "%d of %d: %s" % [old.size(), pts.size(), str(old.slice(0, 8))])
	await LJ.finish(self, j)
	print("HORSE RIVER: %s" % ("PASS" if fails == 0 else "FAIL"))
	quit(1 if fails > 0 else 0)
