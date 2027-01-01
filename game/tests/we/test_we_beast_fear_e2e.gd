extends SceneTree
## Cloud WE: the road's people and a beast of the wild (docs/cloud/we/fear.md), from New Journey with the country on. The beast is raised beside them
## (HARNESS: WildMonsters.raise_at, as a road encounter raises one); all else is the game's own; F5 and F9 by the keys.
##   FE1  by day, ten metres from walkers: startled within a second and a half, then they run, and the beast is no nearer for it; he is told once
##   FE1p planted: when nobody asks (as it was until 1 January) the same people stroll on beside it
##   FE2  F5 and F9 while they run: they run still
##   FE3  the beast is gone: they go on from where they ran to, with no leap
##   FE4  who bears arms stands and looks at it; when it is gone he goes on
##   FE5  60 m off nobody minds it
##   FE6  a house between them: not seen from fifteen metres, heard from near
##   FE7  a door near by, not past the beast, is where they run to
##   FE8  whoever stands on the road for him (the pilgrims) is off as well, and the meeting is over; highwaymen stay. FE8p planted: when nobody asks they stay
##   FE10 Belorgard's own road traffic: walkers run and go on from there, a cart is held or driven on; FE10p planted: nobody asks, they stroll
##   FE11 the travellers of the country's roads the same
##   FE9  what it costs: microseconds a look, with a beast in the country and with none
## godot --headless --fixed-fps 60 --path game --script res://tests/we/test_we_beast_fear_e2e.gd

const QP := preload("res://tests/qa/qa_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")
var checks := 0
var fails := 0
var p: Variant = null
var v: LivingValley = null
var told: Array[String] = []
var _key := 7000


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(700)])


func _rl() -> RoadLife:
	return ValleyLife.of(v).provider("roadlife") as RoadLife


## A beast raised at `at`, up whatever its hour (one asleep in its lair frightens nobody: is_up). Its ground may still be coming in: waited for.
func _beast(at: Vector3, species := "wolf") -> WildBestiary:
	for _try in 120:
		for turn: float in [0.0, 1.5, -1.5, 3.0, -3.0, 4.5, -4.5]:   # where the ground takes none, a step beside it
			_key += 3
			var b := v.world.wild_monsters.raise_at(species, 1, LJ.ground(v, at + Vector3(turn, 0.0, turn)), _key)
			if b != null and not b.occupants.is_empty():
				b.occupants[0].awake = true
				return b
		await process_frame
		OS.delay_msec(20)
	return null


func _gone(b: WildBestiary) -> void:
	if b != null and is_instance_valid(b):
		v.world.wild_monsters.send_away(b)


func _to_hour(h: float) -> void:
	ValleyOrientation.pass_minutes(v, int(fposmod(h - WildEncounters.hour_of(v), 24.0) * 60.0))
	v.set_live_weather("clear")
	await p.frames(30)


## A party on the road (`armed` or not) with 150 m of road to either side and no town near, and him 30 m from it: its record, {} for none.
func _by_a_party(armed: bool, skip: Array = []) -> Dictionary:
	var rl := _rl()
	var away := 60.0 if armed else 150.0                       # (they do not run)
	for r: Dictionary in rl.parties_near(v, Vector3.ZERO, 1500.0):
		var road: Dictionary = rl._roads[String(r["road"])]
		if (BeastFear.answer(String(r["role"])) == BeastFear.STAND) != armed or bool(r["chronicle"]) or bool(r["rides"]) or String(r["state"]) != "moving" or r["sid"] in skip \
				or float(r["s"]) < float(road["s0"]) + away or float(r["s"]) > float(road["s1"]) - away or float(WildEncounters.town_at(v, r["pos"])["town_m"]) < away * 0.6:
			continue
		var at: Vector3 = r["pos"]
		LJ.stand(v, at + Vector3(0.0, 0.0, 30.0), at)              # HARNESS: set down beside the road
		await p.frames(60)
		await p.set_down()
		var q := rl.party(String(r["sid"]))
		if not q.is_empty() and String(q["state"]) == "moving" and BeastFear.near(v, q["pos"], 70.0, true).is_empty():
			return q
	return {}


func _run() -> void:
	p = QP.new(self, "we_beast_fear")
	var ok: bool = await p.boot(false, "old_empire", 5, {})
	v = p.v if ok else null
	if v == null or v.world == null or v.world.region == null or v.world.wild_monsters == null:
		_gate("FE0", false, "New Journey boots with the country on")
	else:
		var hook := v.hud.shown_hook
		v.hud.shown_hook = func(t: String) -> void:
			told.append(t)
			if hook.is_valid():
				hook.call(t)
		await _walkers()
		await _armed()
		await _houses()
		await _meetings()
		await _traffic()
		await _travellers()
	print("BEAST FEAR E2E: %d checks, %d failed" % [checks, fails])
	await p.finish()
	quit(1 if fails > 0 else 0)


func _walkers() -> void:
	await _to_hour(10.0)
	var q := await _by_a_party(false)
	if q.is_empty():
		_gate("FE1", false, "somebody on a road")
		return
	var sid := String(q["sid"])
	var rl := _rl()
	# as it was
	BeastFear.off = true
	var at: Vector3 = q["pos"]
	var side := Vector3(cos(float(q["yaw"])), 0.0, -sin(float(q["yaw"]))) * 10.0
	var b := await _beast(at + side)
	await p.frames(300)
	q = rl.party(sid)
	_gate("FE1p", b != null and String(q.get("state")) in ["moving", "halt"] and (q["pos"] as Vector3).distance_to(at) < 12.0, "planted: nobody asks, they stroll on beside it", "%s, %.1f m on, the wolf %.1f m off" % [q.get("state"), (q["pos"] as Vector3).distance_to(at), b.nearest_m(q["pos"])])
	_gone(b)
	BeastFear.off = false
	await p.frames(30)
	# and as it is
	at = rl.party(sid)["pos"]
	b = await _beast(at + side)
	told.clear()
	var startled := INF
	var ran := INF
	for n in 120:
		await physics_frame
		var st := String(rl.party(sid).get("state", ""))
		if st == "startled":
			startled = minf(startled, n / 60.0)
		if st == "flee":
			ran = minf(ran, n / 60.0)
	var d0 := b.nearest_m(at)
	await p.frames(300)
	q = rl.party(sid)
	var d1 := b.nearest_m(q["pos"]) if not q.is_empty() else 0.0
	_gate("FE1", startled < 1.0 and ran < 2.0 and startled < ran and d1 > d0 + 8.0 and (q["pos"] as Vector3).distance_to(at) > 18.0, "startled, then they run from it", "startled after %.1f s, off after %.1f s, %.0f m in 7 s, the wolf %.0f m off" % [startled, ran, (q["pos"] as Vector3).distance_to(at), d1])
	_gate("FE1b", told.filter(func(t: String) -> bool: return t.contains("flee") and t.contains("wolf")).size() <= 1, "he is told of it once at most", told)
	await p.key("F5")
	await p.frames(30)
	var s5 := float(rl.party(sid).get("s", -1.0))
	var rec5: Dictionary = (RoadLifeLog.of(v.session).slot(v.local_slot)["fled"] as Dictionary).get(sid, {})
	await p.frames(120)
	await p.key("F9")
	await p.frames(60)
	for _i in 4000:
		if v._ready_done and not v.world.is_held(v.player_actor):
			break
		await process_frame
	await p.frames(30)
	rl = _rl()
	q = rl.party(sid)
	var rec9: Dictionary = (RoadLifeLog.of(v.session).slot(v.local_slot)["fled"] as Dictionary).get(sid, {})
	_gate("FE2", not rec5.is_empty() and RealmRng.canonical_json(rec5) == RealmRng.canonical_json(rec9) and String(q.get("state")) == "flee", "F5 and F9: they run still", "%.0f m along, then %.0f; %s" % [s5, q.get("s", -1.0), rec9])
	for w: WildBestiary in v.world.wild_monsters.all():
		_gone(w)
	var leap := 0.0
	var last := {}
	var went_on := INF
	for n in 60 * 24:
		await physics_frame
		q = rl.party(sid)
		if q.is_empty():
			break
		if not last.is_empty():
			leap = maxf(leap, absf(float(q["s"]) - float(last["s"])))       # along the road: turning about they also change to its other side, and the bodies walk there
		last = q.duplicate()
		if String(q["state"]) == "moving":
			went_on = minf(went_on, n / 60.0)
			if n / 60.0 > went_on + 3.0:
				break
	_gate("FE3", went_on < 20.0 and leap < 2.0, "the beast is gone: they go on from where they are", "after %.0f s, the longest step along the road between two looks %.2f m" % [went_on, leap])


func _armed() -> void:
	var q := await _by_a_party(true)
	for h: float in [12.0, 14.0, 16.0, 9.0, 11.0, 13.0]:
		if q.is_empty():
			await _to_hour(h)
			q = await _by_a_party(true)
	if q.is_empty():
		_gate("FE4", false, "a patrol or a hunter on a road")
		return
	var rl := _rl()
	var sid := String(q["sid"])
	var at: Vector3 = q["pos"]
	var far := await _beast(at + Vector3(60.0, 0.0, 0.0))
	await p.frames(90)
	_gate("FE5", far != null and String(rl.party(sid).get("state")) == "moving", "sixty metres off nobody minds it")
	_gone(far)
	at = rl.party(sid)["pos"]
	var b := await _beast(at + Vector3(0.0, 0.0, -11.0))
	await p.frames(200)
	q = rl.party(sid)
	var to := b.cell_to_world(b.occupants[0].cell) - (q["pos"] as Vector3)
	_gate("FE4", String(q["state"]) == "stand" and (q["pos"] as Vector3).distance_to(at) < 3.0 and absf(angle_difference(float(q["yaw"]), atan2(to.x, to.z))) < 0.3, "who bears arms stands and looks at it", "%s: %s, %.1f m from there" % [q["kind"], q["state"], (q["pos"] as Vector3).distance_to(at)])
	_gone(b)
	await p.frames(60 * 15)
	_gate("FE4b", String(rl.party(sid).get("state", "")) == "moving", "and goes on when it is gone", rl.party(sid).get("state"))


func _houses() -> void:
	# a village house of the country with a door, and the far side of it
	var wm := v.world.wild_monsters
	var found := false
	for rec: Dictionary in v.world.region.design.settlement_recs:
		for h: Dictionary in rec.get("buildings", []):
			if String(h.get("role", "")) != "home" or found:
				continue
			var mid: Vector2 = h["pos"]
			var out := ((h["door"] as Vector2) - mid).normalized()
			var me := LJ.ground(v, Vector3((h["door"] as Vector2).x + out.x * 5.0, 0.0, (h["door"] as Vector2).y + out.y * 5.0))
			LJ.stand(v, me + Vector3(out.x, 0.0, out.y) * 3.0, me)
			await p.frames(90)
			await p.set_down()
			me = LJ.ground(v, me)
			var behind := mid - out * 11.0
			var b := await _beast(Vector3(behind.x, 0.0, behind.y))
			if b == null:
				continue
			await p.frames(20)
			b.occupants[0].awake = true                        # HARNESS: up, whatever its hour
			var there := b.cell_to_world(b.occupants[0].cell)
			var walled := not BeastFear._seen(v, me, there)
			if walled and there.distance_to(me) > BeastFear.num("heard_m") + 1.0 and there.distance_to(me) < 24.0:
				found = true
				var blind := BeastFear.near(v, me).is_empty()
				var near_wall := there + (me - there).normalized() * 5.0
				_gate("FE6", blind and not BeastFear.near(v, near_wall).is_empty(), "a house between them: not seen at %.0f m, heard at 5" % there.distance_to(me))
				var door := BeastFear.refuge(v, me, me + Vector3(out.x, 0.0, out.y) * 9.0)
				_gate("FE7", not door.is_empty() and (door["pos"] as Vector3).distance_to(me) < BeastFear.num("refuge_m") and (door["pos"] as Vector3).distance_to(me + Vector3(out.x, 0.0, out.y) * 9.0) > 9.0, "the beast in the street: a door that is not past it", door)
				var from := me - Vector3(out.x, 0.0, out.y) * 2.0
				var wrong := BeastFear.refuge(v, me, from)
				_gate("FE7b", wrong.is_empty() or String(wrong["id"]) != String(h["id"]), "the beast before the door: not that one", wrong)
			_gone(b)
			if found:
				break
	if not found:
		_gate("FE6", false, "a house with a beast behind it")
	var us: Array = []
	for with_one: bool in [false, true]:
		var b2 := await _beast(v.player_actor.global_position + Vector3(20.0, 0.0, 0.0)) if with_one else null
		await p.frames(5)
		var t0 := Time.get_ticks_usec()
		for i in 2000:
			BeastFear.near(v, v.player_actor.global_position + Vector3(float(i % 20), 0.0, 0.0))
		us.append((Time.get_ticks_usec() - t0) / 2000.0)
		_gone(b2)
	_gate("FE9", float(us[1]) < 120.0, "what one look costs", "%.1f us with none about, %.1f us with one" % us)


func _meetings() -> void:
	await _to_hour(11.0)
	var wild := ValleyLife.of(v).provider("wild") as WildEncounters
	var q := await _by_a_party(false)
	if q.is_empty():
		_gate("FE8", false, "a road to stand on")
		return
	for row: Array in [["pilgrims", true, true], ["pilgrims", false, false], ["highwaymen", true, false]]:
		BeastFear.off = not bool(row[1])
		wild._clear(v, v.local_slot)
		var me := v.player_actor.global_position
		var at := LJ.ground(v, me + Vector3(0.0, 0.0, -14.0))
		var place := wild.place_info(v, at)
		wild._live[v.local_slot] = wild._make(v, row[0], wild.read_world(v, place), place, {}, 900 + _key, WildEncounters.now_min(v), at)      # HARNESS: set down here
		await p.frames(30)
		var b: WildBestiary = null                              # on a side of them from which nothing hides it (a tree may stand anywhere)
		for k in 16:
			var d := LJ.ground(v, at + Vector3(0.0, 0.0, -9.0).rotated(Vector3.UP, TAU * float(k) / 16.0))
			if b == null and BeastFear._seen(v, at, d):
				_key += 3
				b = v.world.wild_monsters.raise_at("wolf", 1, d, _key)
		if b == null:
			b = await _beast(at + Vector3(0.0, 0.0, -9.0))
		await p.frames(5)
		if b == null:
			_gate("FE8", false, "a beast beside them")
			continue
		b.occupants[0].awake = true
		told.clear()
		await p.frames(60 * 11)
		var stands := not wild.live_of(v.local_slot).is_empty()
		_gate("FE8" if row[1] else "FE8p", stands != bool(row[2]), "%s%s: %s" % [row[0], "" if row[1] else ", planted: nobody asks", "off, and the meeting is over" if row[2] else "they stay"], told)
		_gone(b)
	BeastFear.off = false
	wild._clear(v, v.local_slot)


## Somebody of Belorgard's own traffic outside the town, and him near them.
func _group(cart: bool) -> RoadTraffic.Group:
	var tr := v.ai_director.traffic
	for g: RoadTraffic.Group in tr.groups:
		var r: Dictionary = tr.roads[g.road]
		if not g.moving or g.is_cart != cart or g.type == "hunter" or g.mules > 0 and not cart or Vector2(g.pos.x, g.pos.z).length() < 75.0 or g.s < float(r["s0"]) + 45.0 or g.s > float(r["s1"]) - 45.0:
			continue
		LJ.stand(v, g.pos + Vector3(0.0, 0.0, 16.0), g.pos)
		await p.frames(60)
		await p.set_down()
		if BeastFear.near(v, g.pos, 60.0, true).is_empty() and g.moving:
			return g
	return null


func _traffic() -> void:
	var g: RoadTraffic.Group = null
	for h: float in [11.0, 12.0, 13.0, 14.0, 15.0, 16.0]:
		if g == null:
			await _to_hour(h)
			g = await _group(false)
	if g == null:
		_gate("FE10", false, "walkers on Belorgard's roads")
		return
	for as_was: bool in [true, false]:
		BeastFear.off = as_was
		var at := g.pos
		var fwd := Vector3(sin(g.yaw), 0.0, cos(g.yaw))
		var b := await _beast(at + fwd * 11.0)
		if b == null:
			_gate("FE10", false, "a beast before them")
			continue
		var phases := {}
		for n in 60 * 6:
			await physics_frame
			phases[String(g.fright.get("phase", ""))] = true
		var off_m := b.nearest_m(g.pos)
		if as_was:
			_gate("FE10p", phases.keys() == [""] and g.pos.distance_to(at) < 12.0, "planted: nobody asks, they stroll toward it", "%.0f m off" % off_m)
			_gone(b)
			continue
		_gate("FE10", phases.has("startled") and phases.has("run") and off_m > 22.0, "Belorgard's walkers are startled and run", "%s; the wolf was 11 m before them and is %.0f m off, road %s" % [phases.keys(), off_m, g.road])
		_gone(b)
		var s_was := g.s
		var leap := 0.0
		for n in 60 * 20:
			await physics_frame
			leap = maxf(leap, absf(g.s - s_was))
			s_was = g.s
			if g.fright.is_empty():
				break
		var from := g.s
		await p.frames(180)
		_gate("FE10b", g.fright.is_empty() and leap < 0.3 and absf(absf(g.s - from) - g.speed * 3.0) < 1.5, "and go on from where they are, at their own pace", "longest step %.2f m; %.1f m in the next 3 s at %.1f m/s" % [leap, absf(g.s - from), g.speed])
	BeastFear.off = false
	var c := await _group(true)
	if c == null:
		print("  no cart on the road outside the town now")
		return
	var was_s := c.s
	var bc := await _beast(c.pos + Vector3(sin(c.yaw), 0.0, cos(c.yaw)) * 11.0)
	await p.frames(240)
	_gate("FE10c", bc != null and String(c.fright.get("phase", "")) == "stand" and absf(c.s - was_s) < 4.0, "a cart with the beast before it is held", "%s, %.1f m on" % [c.fright.get("phase", ""), absf(c.s - was_s)])
	_gone(bc)


func _travellers() -> void:
	var rv := v.ai_director.roadside_travellers
	if rv == null or rv.tv == null:
		_gate("FE11", false, "travellers of the country")
		return
	for i in rv.tv.roster.size():
		var ag: Dictionary = rv.tv.roster[i]
		var gid := String(ag["id"])
		var ms: Array = rv.tv.members(i, rv.last_t - float(rv._stood.get(gid, 0.0)))
		if ms.is_empty() or String(ag["kind"]) == "patrol":
			continue
		var q: Vector2 = ms[0]["pos"]
		if float(WildEncounters.town_at(v, Vector3(q.x, 0.0, q.y))["town_m"]) < 120.0:
			continue
		LJ.stand(v, Vector3(q.x, 0.0, q.y + 18.0), Vector3(q.x, 0.0, q.y))
		await p.frames(60)
		await p.set_down()
		var where := func() -> Vector2:
			var now: Array = rv.tv.members(i, rv.last_t - float(rv._stood.get(gid, 0.0)))
			return now[0]["pos"] if not now.is_empty() else Vector2.INF
		q = where.call()
		if not q.is_finite():
			continue
		var fwd: Vector2 = rv.tv.members(i, rv.last_t - float(rv._stood.get(gid, 0.0)))[0]["fwd"]
		var b := await _beast(Vector3(q.x + fwd.x * 11.0, 0.0, q.y + fwd.y * 11.0))
		if b == null:
			continue
		var phases := {}
		for n in 60 * 6:
			await physics_frame
			phases[String((rv.afraid.get(gid, {}) as Dictionary).get("phase", ""))] = true
		var r: Vector2 = where.call()
		var off_m := b.nearest_m(Vector3(r.x, v.world.ground_y_at(r.x, r.y), r.y)) if r.is_finite() else 0.0
		_gate("FE11", phases.has("startled") and phases.has("run") and off_m > 22.0, "the country's travellers are startled and run", "%s: %s; the wolf was 11 m before them and is %.0f m off" % [ag["kind"], phases.keys(), off_m])
		_gone(b)
		return
	_gate("FE11", false, "a traveller out in the country")
