extends PlaceMoment
## Gallows hill: the reprieve. Every night a rider comes up the road with a paper, and every night his horse goes down short of the hill, and
## the drop falls. Whoever hears it from the last-words place can run, take the paper out of the grass and be back in time, for once. Then
## all of it stands still, and he sees what is written there, and it is not what one would wish.
## Kept: `nights` (how often he came too late). The run itself is never kept: after a load the hoofs come again.

enum {QUIET, COMES, RUNS, HOLDS}

var mode := QUIET
var fell := Vector3.INF                   # where the horse goes down
var has_paper := false
var left_s := 0.0
var _rider := {}
var _hoof := 0.0
var _beat := 0.0
var _floor := INF


func ready() -> void:
	if fell == Vector3.INF or _floor != floor_y:      # (its ground has come)
		_floor = floor_y
		fell = way_out(stand(), doc["fell_m"], [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9])
	_still()
	if ended() != 0:
		thing("sheet", foot(stand() + _over() * 1.3), yaw, Vector2(0.6, 0.4), 1.9, func(c: PoiCanvas) -> void:
			box(c, "timber", Vector3(-0.06, 0.0, -0.06), Vector3(0.06, 1.5, 0.06))
			box(c, "canvas", Vector3(-0.3, 0.95, 0.08), Vector3(0.3, 1.45, 0.12))
			for q in 3:
				box(c, "dark", Vector3(-0.2, 1.05 + 0.13 * float(q), 0.14), Vector3(0.2 - 0.12 * float(q % 2), 1.08 + 0.13 * float(q), 0.16)), true)


func stand() -> Vector3:                  # where the last words are said
	return hook_at("stand:listen", 0.0, 6.2)


func beam() -> Vector3:                   # under the beam
	var h := hook("ghost:night")
	return h["pos"] if not h.is_empty() else at(0.0, -1.0)


func _over() -> Vector3:                  # across the way he looks
	var q := PoiBody.turn(Vector2(1.0, 0.0), yaw)
	return Vector3(q.x, 0.0, q.y)


## Seconds from the horse's fall to the drop's: there and back at a run, with a little over.
func time_for() -> float:
	return flat(stand(), fell) * 2.0 / rule("run_mps") + rule("more_s")


func _still() -> void:
	mode = QUIET
	has_paper = false
	no_host("shape")
	no_host("rider")
	gone("paper")
	gone("pale")


func spots() -> Array:
	if ended() != 0:
		return []
	match mode:
		QUIET:
			return [{"key": "listen", "at": stand(), "reach": 1.6, "text": word("listen")}]
		RUNS:
			if not has_paper:
				return [{"key": "paper", "at": fell, "reach": 2.2, "text": word("paper")}]
			return [{"key": "read", "at": stand(), "reach": 2.2, "text": word("read")}]
		HOLDS:
			return [{"key": "read", "at": stand(), "reach": 2.2, "text": word("read")}]
	return []


func use(key: String) -> void:
	match key:
		"listen":
			if not in_hours():
				sound("crow_caw_1", beam(), 0.0)
				say("by_day")
				return
			mode = COMES
			var from := fell + (fell - stand()).normalized() * rule("from_m")
			_rider = {"pos": Vector3(from.x, PlaceMoments.ground(lv, from), from.z), "yaw": StandIns.yaw_to(from, stand()), "clip": "gallop", "tint": Color(0.75, 0.8, 0.85)}      # theme-lint: ok (pale by night)
			host_of("rider", "horse", [_rider], 160.0)
			host_of("shape", "restless_ghost", [{"pos": beam(), "yaw": StandIns.yaw_to(beam(), stand()), "clip": "stand"}])
			lamp("pale", beam() + Vector3(0.0, 1.6, 0.5), "bone", 0.9, 6.0)
			say("begins" if num("nights") == 0 else "begins_again", {"dir": pm.pl._dir_word(stand(), fell)})
		"paper":
			has_paper = true
			gone("paper")
			sound("pl_page_1", fell)
			say("got")
		"read":
			mode = HOLDS
			ask(word("paper_title"), word("paper_text"), [{"id": "truth", "text": word("truth")}, {"id": "kind", "text": word("kind")}])


func chose(id_c: String) -> void:
	if mode == HOLDS and id_c in ["truth", "kind"]:
		_still()
		end(id_c)


func near(dt: float, p: Vector3) -> void:
	match mode:
		COMES:
			_gallops(dt)
		RUNS:
			left_s -= dt
			_beat -= dt
			if _beat <= 0.0:               # the drum: the less time, the quicker
				_beat = lerpf(0.35, 1.3, clampf(left_s / time_for(), 0.0, 1.0))
				sound(String(doc["drum"]), beam(), 0.0, 0.8, 120.0)
			if left_s <= 0.0:
				_falls()
			elif flat(p, stand()) > flat(fell, stand()) + rule("gone_m"):
				_falls()


func _gallops(dt: float) -> void:
	var at_: Vector3 = _rider["pos"]
	var left := flat(at_, fell)
	var step := minf(rule("horse_mps") * dt, left)
	var q := at_ + Vector3(fell.x - at_.x, 0.0, fell.z - at_.z).normalized() * step
	_rider["pos"] = Vector3(q.x, PlaceMoments.ground(lv, q), q.z)
	_hoof += step
	if _hoof > 2.6:
		_hoof = 0.0
		sound(String(doc["hoof"]), q, 6.0, 0.9, 200.0)
	if left - step < 0.2:
		mode = RUNS
		left_s = time_for()
		_beat = 0.0
		no_host("rider")
		sound("horse_neigh_1", fell, 4.0, 0.9, 160.0)
		thing("paper", fell, 0.4, Vector2(0.4, 0.4), 0.4, func(c: PoiCanvas) -> void:
			box(c, "hide", Vector3(-0.25, 0.0, -0.18), Vector3(0.25, 0.14, 0.18))
			box(c, "canvas", Vector3(-0.1, 0.14, -0.2), Vector3(0.2, 0.18, 0.1)))
		say("down")


## Too late, as on every night.
func _falls() -> void:
	_still()
	put("nights", mini(num("nights") + 1, 99))
	sound("pe_break_wood_2", beam(), 6.0, 0.6, 120.0)
	say("late")
