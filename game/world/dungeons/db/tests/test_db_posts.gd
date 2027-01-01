extends SceneTree
## Cloud DB: things to decide in a generated dungeon (docs/cloud/db/POSTS.md): the deal, its rules and its save.
##   PO1 every size owes what it owes, in every kind and over seeds: a price in a hold and larger, a fire in
##       delves, one question in each den; a held room has another door, found without a key (planted: each taken away)
##   PO2 the deal is in the plan, the same twice, and goes through JSON (a save) unchanged; a plan without the mark, as an
##       older save keeps it, has no price, post, fire or question laid over it, on the built level either
##   PO3 the prize is worth its price: a meant thing in every priced room, the site's caps kept (planted: a room without
##       the price's word falls short somewhere)
##   PO4 places: on a built level every thing to use stands on the floor a player walks, apart from the way out and from
##       the others; those who keep a room stand in it (planted: a point moved into the rock is found)
##   PO5 the bus refuses what the place does not have, what is already settled and what cannot be paid
##   PO6 the save: tags round trip, an older save (without them) reads and writes byte-equal, a new master forgets them
##   PO7 every line a player may read is in the theme's words, its tokens known
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_posts.gd

const SEEDS := 6

var fails := 0
var passes := 0


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + ((" -- " + more) if more != "" else ""))
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var plans := _plans()
	_deal(plans)
	_loot(plans)
	_places(plans)
	_save(plans)
	_words()
	print("SUMMARY: %d/%d PASS, %d FAIL (%d ms)" % [passes, passes + fails, fails, Time.get_ticks_msec() - t0])
	quit(0 if fails == 0 else 1)


func _plans() -> Array:
	var cfg := DelveBotRun.config()
	var seeds: Array = range(1, SEEDS + 1)
	var knobs := DungeonRoster.resolve_knobs({})
	var out: Array = []
	for row: Dictionary in DelveBotRun.sample("full", cfg, {seeds = seeds}):
		if String(row.size) == "deep_delve" and int(row.seed) > 1:
			continue
		out.append(DelveBotRun.plan_of(row, knobs))
	return out


func _deal(plans: Array) -> void:
	var bad: Array = []
	var n := {}
	var kinds := {}
	var dens := {}
	for p: Dictionary in plans:
		var d := String(p.digest)
		var posts := SitePosts.of(p)
		for v: String in SitePosts.violations(p, posts):
			bad.append("%s: %s" % [p.site_id, v])
		n[String(p.size)] = int(n.get(String(p.size), 0)) + 1
		for x: Dictionary in posts.price:
			kinds[x.kind] = int(kinds.get(x.kind, 0)) + 1
		if not (posts.den as Dictionary).is_empty():
			dens[posts.den.kind] = int(dens.get(posts.den.kind, 0)) + 1
		if SiteDungeonPlanner.digest(p) != d or int(p.posts.get("rev", 0)) != SitePosts.REV:
			bad.append("%s: the deal is not in the plan its digest names" % p.site_id)
	print("     dealt over %s: prices %s, dens %s" % [str(n), str(kinds), str(dens)])
	_ok(bad.is_empty(), "PO1 every size has what it owes, over %d plans" % plans.size(), str(bad.slice(0, 8)) + " %d" % bad.size())
	_ok(kinds.size() == 3 and dens.size() == 3, "PO1 all three prices and all three questions are met")
	var hold: Dictionary = plans.filter(func(p: Dictionary) -> bool: return String(p.size) == "hold")[0]
	var delve: Dictionary = plans.filter(func(p: Dictionary) -> bool: return String(p.size) == "delve")[0]
	var den: Dictionary = plans.filter(func(p: Dictionary) -> bool: return String(p.size) == "den")[0]
	var cut := func(p: Dictionary, k: String, to: Variant) -> Array:
		var o := SitePosts.of(p).duplicate(true)
		o[k] = to
		return SitePosts.violations(p, o)
	_ok(cut.call(hold, "price", []).has("NO_PRICE") and cut.call(delve, "rests", []).has("NO_REST")
		and cut.call(den, "den", {}).has("DEN_ASKS_NOTHING"), "PO1 planted: a price, a fire and a den's question taken away are each missed")
	var kept: Array = plans.filter(func(p: Dictionary) -> bool: return not (SitePosts.of(p).held as Array).is_empty())
	var by := {}
	for p: Dictionary in kept:
		by[String(p.size)] = int(by.get(String(p.size), 0)) + 1
	print("     a post is held in %s (of the plans above; the rest have no level with another way round)" % str(by))
	_ok(not kept.is_empty(), "PO1 rooms with another door are kept")
	if not kept.is_empty():
		var locked: Dictionary = (kept[0] as Dictionary).duplicate(true)
		var h: Dictionary = SitePosts.of(kept[0]).held[0]
		for e: Dictionary in (locked.levels[int(h.level)] as Dictionary).edges:
			if (e.a == h.room or e.b == h.room) and not (e.a == h.from or e.b == h.from):
				e.lock = "lock9"
		_ok(SitePosts.violations(locked, SitePosts.of(kept[0])).any(func(v: String) -> bool: return v.begins_with("NO_WAY_ROUND")),
			"PO1 planted: with the other doors locked it is no way round")
	var again := delve.duplicate(true)
	again.erase("posts")
	SitePosts.apply(again)
	_ok(JSON.stringify(again.posts, "", true) == JSON.stringify(delve.posts, "", true), "PO2 dealt twice it is the same")
	var kept_plan := hold.duplicate(true)
	kept_plan.posts = JSON.parse_string(JSON.stringify(hold.posts))
	var p1 := _built(hold, 0)
	var p2 := _built(kept_plan, 0)
	_ok(str(p1.posts.points) == str(p2.posts.points) and not (p1.posts.points as Dictionary).is_empty(), "PO2 a deal that went through a save stands in the same places")
	var old := hold.duplicate(true)
	old.erase("posts")
	var p3 := _built(old, 0)
	var none := SitePosts.of(old)
	_ok((none.price as Array).is_empty() and (none.held as Array).is_empty() and (none.rests as Array).is_empty() and (none.den as Dictionary).is_empty()
		and (p3.posts.points as Dictionary).is_empty() and (p3.posts.sleepers as Array).is_empty() and (p3.posts.held as Array).is_empty()
		and not SitePosts.rewards(old).any(func(r: Dictionary) -> bool: return bool(r.get("priced", false))), "PO2 an older plan, without the mark, gets nothing laid over it")
	_ok(not (p1.posts.points as Dictionary).is_empty(), "PO2 planted: the same plan with its mark does")


func _loot(plans: Array) -> void:
	var cat := SiteLootCatalog.get_default()
	var bare: Array = []
	var over: Array = []
	var n := 0
	var plain := 0
	for p: Dictionary in plans:
		var m := SiteLootRoller.manifest(p, 7, cat)
		over.append_array(SiteLootRoller.violations(m, cat))
		var priced := {}
		for x: Dictionary in SitePosts.of(p).price:
			priced[x.room] = true
			n += 1
			if ((SiteLootRoller.slice_for(m, x.room) as Dictionary).get("finds", []) as Array).is_empty():
				bare.append("%s %s" % [p.site_id, x.room])
		for r: String in m.rooms:
			if not priced.has(r) and ((m.rooms[r] as Dictionary).finds as Array).is_empty():
				plain += 1
	_ok(bare.is_empty() and n > 0, "PO3 every one of %d priced rooms holds a meant thing" % n, str(bare.slice(0, 5)))
	_ok(over.is_empty(), "PO3 no site passes the caps of loot", str(over.slice(0, 5)))
	_ok(plain > 0, "PO3 planted: rooms without a price are drawn as before, and %d of them hold none" % plain)


func _built(p: Dictionary, level: int) -> Dictionary:
	return ValleySiteDungeons.prepare(p, level, [], false)


## What stands wrong among the points a level was laid.
func _wrong(prep: Dictionary, posts: Dictionary) -> Array:
	var out: Array = []
	var o: Vector3i = prep.built.get("origin", Vector3i.ZERO)
	var mouth := Vector3(prep.built.entrance_pos as Vector3i)
	var pts: Dictionary = prep.posts.points
	for id: String in pts:
		var c: Vector3i = pts[id].cell
		if not bool(pts[id].get("chest", false)) and not (prep.reach as Dictionary).has(c - o):
			out.append("%s stands on no floor" % id)
		if not bool(pts[id].get("chest", false)) and Vector3(c).distance_to(mouth) * SitePostsLive.S < ValleySiteDungeons.MOUTH_REACH_M:
			out.append("%s is in the way out" % id)
	for h: Dictionary in posts.held:
		if int(h.level) != int(prep.level):
			continue
		var held: Array = (prep.posts.held as Array).filter(func(x: Dictionary) -> bool: return x.room == h.room)
		if held.is_empty():
			out.append("nobody keeps %s" % h.room)
			continue
		for r: Dictionary in prep.occupants:
			if (held[0].ids as Array).has("site_" + String(r.id)):
				if not PostHold.inside({lo = held[0].lo, hi = held[0].hi}, Vector3(r.cell as Vector3i)):
					out.append("%s stands outside the room it keeps" % r.id)
	return out


func _places(plans: Array) -> void:
	var bad: Array = []
	var levels := 0
	var one: Dictionary = {}
	for p: Dictionary in plans:
		if not String(p.site_id).ends_with("_s1") or String(p.size) == "deep_delve":
			continue
		var posts := SitePosts.of(p)
		if String(p.size) == "delve" and levels % 5 != 0:
			levels += 1
			continue
		var lv := 1 if String(p.size) == "delve" else 0
		if String(p.size) == "den":
			lv = int(posts.den.level)
		var prep := _built(p, lv)
		levels += 1
		for w: String in _wrong(prep, posts):
			bad.append("%s L%d: %s" % [p.site_id, lv, w])
		var pts: Dictionary = prep.posts.points
		if String(p.size) == "den" and pts.is_empty():
			bad.append("%s: the den asks nothing" % p.site_id)
		if String(p.size) == "den" and String(posts.den.kind) == "riddle" and not (pts.has("answer:0") and pts.has("answer:1") and pts.has("answer:2")):
			bad.append("%s: an answer is missing" % p.site_id)
		if String(p.size) == "delve" and not pts.has("rest") and (posts.rests as Array).any(func(r: Dictionary) -> bool: return int(r.level) == lv):
			bad.append("%s: no fire" % p.site_id)
		for x: Dictionary in posts.price:
			if not SitePostsLive.asks_price(p, x):           # a riddle holds this one: no price, no second lid
				if int(x.level) == lv and pts.values().any(func(q: Dictionary) -> bool: return q.kind == "prize" and q.room == x.room):
					bad.append("%s: %s has a riddle and a price" % [p.site_id, x.room])
				continue
			if int(x.level) == lv and not pts.values().any(func(q: Dictionary) -> bool: return q.kind == "prize" and q.room == x.room):
				bad.append("%s: no prize in %s" % [p.site_id, x.room])
			if int(x.level) == lv and x.kind != "sleeper" and not pts.has("%s:%s" % [x.kind, x.room]):
				bad.append("%s: nothing to pay %s with in %s" % [p.site_id, x.kind, x.room])
		if one.is_empty() and String(p.size) == "hold":
			one = {prep = prep, posts = posts}
	var held := [0, 0]
	for p2: Dictionary in plans:
		for x2: Dictionary in SitePosts.of(p2).price:
			held[0] += 1
			held[1] += int(not SitePostsLive.asks_price(p2, x2))
	print("    side rooms with a price: %d, of which %d have a riddle instead" % held)
	_ok(bad.is_empty(), "PO4 on %d built levels everything stands where it can be used" % levels, "%d %s" % [bad.size(), str(bad.slice(0, 12))])
	var id: String = (one.prep.posts.points as Dictionary).keys().filter(func(k: String) -> bool: return not k.begins_with("reward:"))[0]
	(one.prep.posts.points[id] as Dictionary).cell = Vector3i(1, 1, 1)
	_ok(_wrong(one.prep, one.posts).any(func(w: String) -> bool: return w.begins_with(id)), "PO4 planted: a point in the rock is found")


func _save(plans: Array) -> void:
	var pick := func(size: String, test: Callable) -> Dictionary:
		for p: Dictionary in plans:
			if String(p.size) == size and test.call(SitePosts.of(p)):
				return p
		return {}
	var light: Dictionary = pick.call("hold", func(o: Dictionary) -> bool: return o.price[0].kind == "light")
	var sleeper: Dictionary = pick.call("hold", func(o: Dictionary) -> bool: return o.price[0].kind == "sleeper")
	var delve: Dictionary = pick.call("delve", func(_o: Dictionary) -> bool: return true)
	var riddle: Dictionary = pick.call("den", func(o: Dictionary) -> bool: return o.den.kind == "riddle")
	var trap: Dictionary = pick.call("den", func(o: Dictionary) -> bool: return o.den.kind == "trap")
	var s := SiteDungeonSave.new()
	s.take_key(0, "old", "lock0")
	var was := s.state_hash()
	var put := func(p: Dictionary, tag: String) -> bool: return bool(SitePostsSave.apply(null, s, 0, String(p.site_id), tag, p).ok)
	_ok(not put.call(light, "paid:nowhere") and not put.call(sleeper, "paid:" + String(SitePosts.of(sleeper).price[0].room)) and not put.call(light, "rest:L01:1")
		and not put.call(trap, "den:riddle:right") and not put.call(riddle, "den:riddle:maybe") and not put.call(light, "dark:L00") and not put.call(delve, "rest:L01:2"),
		"PO5 what the place does not have is refused")
	_ok(s.state_hash() == was, "PO6 a refusal writes nothing: the older save is byte-equal")
	var room := String(SitePosts.of(light).price[0].room)
	_ok(put.call(light, "paid:" + room) and SitePostsSave.has(s, light.site_id, "dark:L%02d" % int(SitePosts.of(light).price[0].level)) and not put.call(light, "pried:" + room),
		"PO5 a light given darkens its level, and a prize lies open once")
	_ok(put.call(delve, "rest:L01:1") and put.call(delve, "rest:L01:2") and not put.call(delve, "rest:L01:3"), "PO5 a fire burns twice and no more")
	_ok(put.call(riddle, "den:riddle:right") and s.boss_settled(riddle.site_id) and not put.call(riddle, "den:riddle:wrong"), "PO5 the riddle answered settles the boss, once")
	var t := SiteDungeonSave.new()
	t.load_shared_dict(JSON.parse_string(JSON.stringify(s.save_shared_dict())))
	t.from_dict(0, JSON.parse_string(JSON.stringify(s.to_dict(0))))
	_ok(t.state_hash() == s.state_hash() and SitePostsSave.rests(t, delve.site_id, 1) == 2, "PO6 the tags go through a save")
	SitePostsSave.forget(t._site(delve.site_id))
	_ok(SitePostsSave.rests(t, delve.site_id, 1) == 0 and t.state_hash() != s.state_hash(), "PO6 a new master of the place has his own fires")


func _words() -> void:
	var known := ["who", "thing", "until", "now", "hours", "answer", "n", "items"]
	var bad: Array = []
	var n := [0]
	var walk := func(self_: Callable, v: Variant, path: String) -> void:
		if v is Dictionary:
			for k: Variant in v:
				if not String(k) in ["doc", "stand_ins", "format"]:
					self_.call(self_, v[k], path + "/" + String(k))
		elif v is String:
			n[0] += 1
			if String(v).strip_edges() == "":
				bad.append(path)
			for t: String in String(v).split("{").slice(1):
				if not known.has(t.get_slice("}", 0)):
					bad.append(path + " {" + t.get_slice("}", 0))
	walk.call(walk, SitePosts.text(), "")
	for r: Dictionary in SitePosts.text().riddles:
		if (r.a as Array).size() != 3 or String(r.q) == "":
			bad.append("riddle: " + str(r))
	var asked := ["price/sleeper/low", "price/sleeper/tall", "price/plate/pay", "price/plate/prize", "price/light/pay", "price/light/prize", "held/met", "held/met_bow",
		"rest/prompt", "rest/last", "den/round/in", "den/trap/far", "den/trap/under", "den/riddle/ask", "den/riddle/press"]
	for a: String in asked:
		if SitePosts.line(a) == "":
			bad.append("no words: " + a)
	_ok(bad.is_empty(), "PO7 %d lines, every one with words" % n[0], str(bad))
	_ok(SitePosts.line("price/no_such") == "", "PO7 planted: a line nobody wrote is empty, and would be listed")
