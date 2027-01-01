extends SceneTree
## First look, round ten (lead's ruling): the market stall's card opens only at a manned stall. A trader browsing the
## square, drinking at the Flagon or asleep keeps no stall; a stall nobody keeps says so, by the hour.
##   SM1  the schedule's observer rows say what each person is doing (activity, phase)
##   SM2  at 09:00 a trader stands at her stall front: the card's keeper is found there
##   SM3  at 19:00 and at 23:00 no trader keeps a stall: nobody found at any stall front, nor next to any trader
##   SM4  a trader walking to her stall, or browsing beside it, keeps no stall; a hand-made row (no activity) still does
##   SM5  the closed stall's line by the hour: asleep at night, not yet open at dawn, at the Flagon in the evening
##   SM6  no stall theft at night (nobody keeps a stall to lift from)
##   godot --headless --path game --script res://scenes/valley/tests/test_stall_manned.gd

const U := preload("res://people/tests/t_util.gd")
const People := preload("res://people/valley_people.gd")
const Presenter := preload("res://scenes/valley/valley_deeds_presenter.gd")


func _initialize() -> void:
	var u = U.new("stall_manned")
	var s := ValleySession.new()
	var r := s.boot({"seed": 1, "player_slots": [0]})
	u.check(bool(r.get("ok", false)), "the valley session boots")
	if not bool(r.get("ok", false)):
		quit(u.finish())
		return
	var dl: ValleyDeeds = s.deeds
	dl.join_slot(0, "Aaron Wayfarer", "a red hood")
	var store: Object = dl.ensure()
	var table := ResidentScheduleTable.new(1, true)
	var places := BelorgardPlaces.new()
	places.setup(null)
	var fronts: Array = []
	for i in places.anchor_count("market", "stall_front"):
		var f: Vector2 = places.anchor("market", "stall_front", i)
		fronts.append(Vector3(f.x, 1.0, f.y))
	var traders := func(obs: Array) -> Array:
		return obs.filter(func(o: Dictionary) -> bool:
			return String((store.extra.get(int(o.id), {}) as Dictionary).get("job", "")) in ["merchant", "weaver", "broker", "caravaner"])
	var kept_at := func(obs: Array) -> Array:
		var out: Array = []
		for f: Vector3 in fronts:
			var k: int = People.stall_keeper_near(store, obs, f, Presenter.STALL_REACH_M)
			if k != 0:
				out.append(store.first_name(k))
		return out

	var morning := People.observers_from_schedule(store, table, places, 9 * 60, false)
	var t9: Array = traders.call(morning)
	u.check(not t9.is_empty() and t9.all(func(o: Dictionary) -> bool: return o.has("activity") and o.has("phase")),
		"SM1 the schedule's rows say what each trader is doing", t9.map(func(o: Dictionary) -> String: return "%s %s" % [o.key, o.get("activity", "?")]))
	var k9: Array = kept_at.call(morning)
	u.check(not k9.is_empty(), "SM2 at 09:00 a trader keeps her stall (the card's keeper is found at a stall front)", k9)

	for hm: int in [19 * 60, 23 * 60]:
		var obs := People.observers_from_schedule(store, table, places, hm, false)
		var tr: Array = traders.call(obs)
		var by_trader: Array = []
		for o: Dictionary in tr:
			if People.stall_keeper_near(store, obs, o.pos as Vector3, Presenter.STALL_REACH_M) != 0:
				by_trader.append(String(o.key))
		var at_fronts: Array = kept_at.call(obs)
		u.check(at_fronts.is_empty() and by_trader.is_empty(), "SM3 at %02d:00 no trader keeps a stall, at the stalls or beside the traders" % (hm / 60),
			"traders out %s; kept at fronts %s; beside %s" % [tr.map(func(o: Dictionary) -> String: return "%s %s" % [o.key, o.activity]), at_fronts, by_trader])

	var row: Dictionary = (t9.filter(func(o: Dictionary) -> bool: return People.is_manning(o)) + [{}])[0]
	if not row.is_empty():
		var at := (row.pos as Vector3) + (row.facing as Vector3) * 1.0
		var walking := row.duplicate()
		walking["phase"] = "walk"
		var browsing := row.duplicate()
		browsing["activity"] = "browsing"
		var legacy := row.duplicate()
		legacy.erase("activity")
		legacy.erase("phase")
		var got := [People.stall_keeper_near(store, [walking], at, 2.6), People.stall_keeper_near(store, [browsing], at, 2.6),
			People.stall_keeper_near(store, [legacy], at, 2.6), People.stall_keeper_near(store, [row], at, 2.6)]
		u.check(got[0] == 0 and got[1] == 0 and got[2] == int(row.id) and got[3] == int(row.id),
			"SM4 walking to the stall or browsing beside it keeps no stall; standing at it (or a row without an activity) does", got)
	else:
		u.check(false, "SM4 a manned row at 09:00 to vary", "")

	var lines := {}
	for h: int in [2, 7, 12, 19, 23]:
		lines[h] = Presenter.stall_line_at(h * 60)
	u.check(lines[2].contains("sleep") and lines[23].contains("sleep") and lines[7].contains("from about eight")
		and lines[19].contains("Flagon") and lines[12].contains("about the square"), "SM5 a shut stall says why, by the hour", lines)

	var night := People.observers_from_schedule(store, table, places, 23 * 60, false)
	var th: Dictionary = dl.steal_from_stall(0, fronts[0] if not fronts.is_empty() else Vector3.ZERO, night)
	u.check(not bool(th.get("ok", false)), "SM6 no stall theft at 23:00 (nobody keeps a stall)", th)
	quit(u.finish())
