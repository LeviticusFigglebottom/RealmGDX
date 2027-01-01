extends "res://tests/stories/story_play_lib.gd"
## Cloud MQ: the hands of a player who rides out to the hamlets (story_play_lib.gd's keys, and the country's roads). Not a test.
## He follows the roads by held W, asks with E, answers with the number keys, and goes where the journal's goal sends him.

const BRIDGE := Vector2(-66.0, 6.0)   # the stone bridge at home: he keeps to its middle, for beside its walls one drops to the water

var roads: AStar2D = null
var road_n := 0                       # the points before this are roads, those after it village streets
var walked_m := 0.0
var stopped := 0                      # how often somebody or something on the way had to be answered
var heard: Array[String] = []         # every line a resident of a hamlet said to him


## The matters' own count of days (the Chronicle's), not the journey's.
func day() -> int:
	return ValleyHamlets.today(v)


func hamlets() -> ValleyHamlets:
	return ValleyHamlets.of(v)


func runs() -> Dictionary:
	return ValleyHamlets.book(v).runs(v.local_slot)


func recs() -> Array:
	return SettlementServices.design_of(v).settlement_recs


func _lay_roads() -> void:
	roads = AStar2D.new()
	var d: RegionDesign = v.world.region.design
	var ends: Array = []
	var n := 0
	var ways: Array = d.road_splines.values()
	for rec: Dictionary in recs():               # and the streets of the villages
		for st: Dictionary in rec["streets"]:
			ways.append(st["points"])
	road_n = 0
	for poly: PackedVector2Array in d.road_splines.values():
		road_n += poly.size()
	for poly: PackedVector2Array in ways:
		for i in poly.size():
			roads.add_point(n, poly[i])
			if i > 0:
				roads.connect_points(n - 1, n)
			if i == 0 or i == poly.size() - 1:
				ends.append(n)
			n += 1
	for a: int in ends:                       # roads meet at their ends, or run into the side of another
		var pa := roads.get_point_position(a)
		roads.set_point_disabled(a, true)
		for b: int in ends:
			if b != a and roads.get_point_position(b).distance_to(pa) < 14.0:
				roads.connect_points(a, b)
		var c := roads.get_closest_point(pa)
		roads.set_point_disabled(a, false)
		if c >= 0 and roads.get_point_position(c).distance_to(pa) < 25.0:
			roads.connect_points(a, c)


## To `to` by the roads when it is far, across country for the rest. The distance left.
func travel(to: Vector3, stop := 3.0, max_s := 420.0, by_lane := false) -> float:
	if roads == null:
		_lay_roads()
	await down_the_stair()
	var t0 := Time.get_ticks_msec()
	var me := Vector2(pos().x, pos().z)
	var goal2 := Vector2(to.x, to.z)
	var pts: Array[Vector2] = []
	if me.distance_to(goal2) > 60.0 or by_lane:
		var a := roads.get_closest_point(me)
		var b := roads.get_closest_point(goal2)
		var path := roads.get_point_path(a, b)
		if path.is_empty():                   # a lane that meets no road: the roads alone
			for i in range(road_n, roads.get_point_count()):
				roads.set_point_disabled(i, true)
			path = roads.get_point_path(roads.get_closest_point(me), roads.get_closest_point(goal2))
			print("  no way by the lanes from %s to %s, by the roads %d points" % [str(me.round()), str(goal2.round()), path.size()])
		var last := Vector2.INF
		for q: Vector2 in path:
			if last == Vector2.INF or q.distance_to(last) >= (12.0 if q.distance_to(BRIDGE) > 40.0 else 4.0):
				pts.append(q)
				last = q
		while pts.size() > 1 and pts[0].distance_to(me) + pts[0].distance_to(pts[1]) > me.distance_to(pts[1]) * 1.4:
			pts.pop_front()
	var came := me
	for q: Vector2 in pts:
		if await _leg(Vector3(q.x, 0.0, q.y), 4.0 if q.distance_to(BRIDGE) > 40.0 else 1.5, t0, max_s, 3) > 12.0 and Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
			# The way ends in somebody's yard (this map joins a lane's end to the next road through whatever lies between): another one.
			var cut := _cut(came, q)
			print("  no way through from %s to %s, at %s: %s" % [str(came.round()), str(q.round()), str(pos().round()), "round by another" if cut else "on across country"])
			if cut:
				await _leg(Vector3(came.x, 0.0, came.y), 4.0, t0, max_s, 3)
				return await travel(to, stop, max_s - (Time.get_ticks_msec() - t0) / 1000.0, by_lane)
		came = q
	var left := await _leg(to, stop, t0, max_s, 2 if pts.is_empty() and not by_lane else 6)
	if left > stop + 3.0 and pts.is_empty() and not by_lane and Time.get_ticks_msec() - t0 < int(max_s * 1000.0):      # houses stand between: by the lanes
		return await travel(to, stop, max_s - (Time.get_ticks_msec() - t0) / 1000.0, true)
	if left > stop + 20.0:
		print("  the way to %s ended %.0f m short, at %s, after %d s, '%s'" % [str(to.round()), left, str(pos().round()), (Time.get_ticks_msec() - t0) / 1000, prompt()])
	return left


## Takes the piece of the map between `a` and `b` out of it. false when there is none.
func _cut(a: Vector2, b: Vector2) -> bool:
	var i := roads.get_closest_point(a)
	var ids := roads.get_id_path(i, roads.get_closest_point(b))
	for k in range(1, ids.size()):
		if roads.get_point_position(ids[k - 1]).distance_to(roads.get_point_position(ids[k])) > 8.0 or ids.size() == 2:
			roads.disconnect_points(ids[k - 1], ids[k])
			return true
	return false


func _leg(to: Vector3, stop: float, t0: int, max_s: float, tries := 6) -> float:
	var left := INF
	for _i in tries:
		if Time.get_ticks_msec() - t0 > int(max_s * 1000.0):
			break
		var was := pos()
		left = await walk_keys(to, stop, 40.0)
		walked_m += pos().distance_to(was)
		if left <= stop + 0.5:
			break
		if v._is_any_modal_open():
			stopped += 1
			if not await LJ.answer_official(tree, v):
				await close_all()
		elif v.world.has_method(&"is_held") and bool(v.world.call(&"is_held", v.player_actor)):
			await idle(1.0)                   # the ground is still coming in
		else:
			left = await seek(to, stop, 30.0)
			if left <= stop + 0.5:
				break
			await _back_out()
	return left


## Held by something (he has walked into a house, or into the corner of a yard): out again the way he came, some twenty metres.
func _back_out() -> void:
	var way: Array[Vector3] = _trail.slice(maxi(0, _trail.size() - 40))
	var at := pos()
	way.reverse()
	for q: Vector3 in way:
		if Vector2(q.x - at.x, q.z - at.z).length() > 22.0 or v._is_any_modal_open():
			return
		await walk_keys(q, 1.0, 3.0)


## The talk window of the country's people, {} when it is shut.
func rows() -> Dictionary:
	var tk := SettlementTalk.of(v)
	var out := {}
	if tk != null and tk.is_open():
		for b: Button in tk.panel.choice_buttons():
			if b.is_visible_in_tree() or true:
				out[String(b.get_meta(&"choice_id", ""))] = b
	return out


## Chooses the row `id` by its number key, or by a click where it has none.
func say(id: String) -> String:
	var rs := rows()
	for to: String in ["menu:questions", "menu:more", "menu:more"]:      # a question stands on the second page (TalkMenu): he turns it, as anybody would
		if rs.has(id) or not rs.has(to):
			continue
		await key((KEY_1 + rs.keys().find(to)) as Key)
		await frames(6)
		rs = rows()
	if not rs.has(id):
		return ""
	var n := rs.keys().find(id)
	if n < 9:
		await key((KEY_1 + n) as Key)
	else:
		keys_used["click"] = int(keys_used.get("click", 0)) + 1
		(rs[id] as Button).pressed.emit()
	await frames(6)
	var tk := SettlementTalk.of(v)
	var said := ""
	for l: Dictionary in tk.last_response.get("lines", []):
		said += String(l["text"]) + " "
	heard.append(said.strip_edges())
	return said.strip_edges()


## Walks up to the resident `aid` and presses E until the talk that opens is theirs.
func talk_with(aid: String, tries := 14) -> bool:
	var why := ""
	var whys: Array[String] = []                   # each new reason once, with its hour: where the time went
	for _try in tries:
		if why != "" and (whys.is_empty() or not whys[-1].ends_with(why.left(60))):
			whys.append("%04.1f %s" % [WildEncounters.hour_of(v), why.left(60)])
		var a := ValleyHamlets.agent(v, aid)
		if a == null or a.phase == SettlementCrowd.PH_INDOORS or not a.drawn:
			why = "nobody of that name, he is at %s, in '%s'" % [str(pos().round()), hamlets()._in] if a == null else "%s, %s, drawn %s, %.0f m off, called %s" % [a.phase, a.place_kind, a.drawn, a.pos.distance_to(pos()), str(a.town.called.get(aid))]
			if a != null and a.phase != SettlementCrowd.PH_INDOORS:      # on their way, out of his sight: he goes to meet them
				await _leg(Vector3(a.pos2.x, 0.0, a.pos2.y), 6.0, Time.get_ticks_msec(), 15.0)
			else:
				await idle(1.0)
			continue
		if await _leg(a.pos, 1.4, Time.get_ticks_msec(), 10.0, 1) > 2.2:      # a stall or a cart stands between: he looks for the way round it
			var from := pos()
			var left := await _by_the_streets(a.pos, 1.4)
			print("  something between him at %s and %s at %s: %s" % [from.round(), a.speaker, a.pos.round(), "round it" if left <= 2.2 else "no way round, %.1f m left" % left])
		look_at(a.pos)
		await frames(20)
		await key(KEY_E)
		await frames(8)
		var tk := SettlementTalk.of(v)
		if tk.is_open():
			for l: Dictionary in tk.last_response.get("lines", []):      # whoever it is, he hears them out
				heard.append(String(l["text"]))
			if tk.talking_key == aid:
				return true
			tk.close()
			await frames(6)
			var off := pos() - a.pos            # somebody else stands nearer: round to the other side
			await walk_keys(a.pos - off.normalized() * 1.5, 0.5, 4.0)
		else:
			why = "the key did nothing: '%s', %.1f m off (%.1f up), foes '%s', window %s, health %d, target %s" % [prompt(), a.pos.distance_to(pos()), a.pos.y - pos().y, ValleyKeyGate.fight_on(v), v._is_any_modal_open(), roundi(v.player_actor.hp), str(v.interact_target()).left(120)]
			await close_all()
	print("  no talk with %s at %s: %s; before: %s" % [aid, clock_str(), why, whys])
	return false


## One wait by the wait key: `ids` in the order he would like them. What the clock did, "" when he cannot wait.
func wait_for(ids: Array) -> String:
	await close_all()
	var was := chron()
	var h0 := roundi(v.player_actor.hp)
	await key(KEY_N)
	await frames(8)
	var chose := await _press_rest(ids)
	var woken: bool = await LJ.through_night(tree, v)
	await idle(2.0)
	if chose == "" or chron() == was:
		print("  no wait at %s, (%d, %d): %s; card '%s', refusal '%s', health %d -> %d" % [clock_str(), roundi(pos().x), roundi(pos().z), str(ids), chose, ValleyRest.of(v).wait_refusal(), h0, roundi(v.player_actor.hp)])
		await close_all()
		await idle(2.0)
	elif woken or absf(v.player_actor.hp - h0) > 5.0:
		print("  a wait of %d min to %s was broken: health %d -> %d" % [chron() - was, clock_str(), h0, roundi(v.player_actor.hp)])
	return chose


## Waits by the wait key until it is day enough to meet people: of the waits offered the longest that lands in the span, else on to
## the morning, else an hour.
func to_daytime(from := 8.5, until := 16.5) -> void:
	for _i in 20:
		var h := WildEncounters.hour_of(v)
		if h >= from and h < until:
			return
		var now := chron()
		var best := "wait_hour"
		var most := 0
		for o: Dictionary in ValleyRest.wait_options(now):
			var there := float(posmod(now + int(o["minutes"]), 1440)) / 60.0
			if (there >= from and there < until and int(o["minutes"]) > most) or (h >= until and String(o["id"]) == "wait_dawn"):
				best = String(o["id"])
				most = int(o["minutes"]) if best != "wait_dawn" else 9999
		await wait_for([best, "wait_hour", "wait_dawn"])


## Days go by where he stands.
func until_day(want: int) -> void:
	for _i in 60:
		if day() >= want:
			return
		await wait_for(["wait_dawn", "wait_dusk", "wait_midday", "wait_hour"])
