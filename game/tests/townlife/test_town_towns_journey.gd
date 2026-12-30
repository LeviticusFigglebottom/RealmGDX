extends SceneTree
## Cloud CT (INBOX 11:05 ET, "every town its own town"): from New Journey, with the country on, the player walks out
## of Belorgard into two generated towns and a village of other cultures and does business in each, by player
## commands (QA's driver: town_drive.gd says what is a player command and what is not).
##
## The country: REALM_REGION=1 (the switch the lead will turn on for every player; set here as the environment the
## CI gives the suite), and two New Journey rules set as the rules panel sets them: world.generator = v2 (the
## Chronicle's towns with walls and districts) and settlement.size_distribution = few_large. Seed 7 then gives
## two hearthfolk towns and a fenfolk village round Belorgard (seed 5, walked before, has no village any more: 25 December, batch 8).
##
##   TT0  Title -> New Journey -> rules -> Begin Journey by the buttons boots the valley with the country
##   TT1  the country has two towns (town or city) and a village, of at least two cultures
##   TT2  every business of a generated town stands in a house the planner laid (one source: its records)
##   TT3  its own people keep it: keepers are the folk the town's cast puts in that house, by their culture's names;
##        nobody from Belorgard stands behind a counter in another town (planted: Belorgard's own keepers are caught)
##   TT4  three towns told apart with the name hidden: different headlines, lacks, neighbours' words, specialty
##   per place (a = first town, b = second, c = the village):
##   TTxR the last minute of the road before the place (the lead, 30 December): what the open road says there does not pile up unseen: at most as many as
##        first_hour.json allows in one window (4), and never more than its paced ones (3) within ten minutes of the game
##   TTxA arriving shows at most two notices (feedback lines, notice cards, the arrival digest)
##   TTxB the market square is not twenty prompts: at most two things answer the key at any spot of it
##   TTxC three pieces of business: ask about the town (its own words), buy from a shelf, the thing only it has
##   TT5  sleep at the village inn: the player wakes in the morning
##   TT6  only what is near lives at full cost: overnight no state was made for a business never visited, and the first
##        town's shelf the player emptied has filled back by the hours (the Chronicle's day, on arrival)
##   TT7  come back the next day: the specialty is offered again (once a day) and done
##   TT8  quick save inside the village, spend, quick load: the town's state and the place are as saved
##   TT9  0 script errors are the runner's to count (the CI greps SCRIPT ERROR)
##
## Run: REALM_REGION=1 godot --headless --path game --script res://tests/townlife/test_town_towns_journey.gd

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")
const SEED := 7
const KNOBS := {"world.generator": "v2", "settlement.size_distribution": "few_large"}

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var checks := 0
var fails := 0
const LAST_MIN := 45                   # a minute of walking, in minutes of the game (80 s are 66)

var _notices: Array = []
var _when: Array = []                  # the game's minute each of them came
var _road: Dictionary = {}             # which of them came while he was in no place, nor at the edge of one
var _last_toast := ""
var _bar_seen := 0
var _last_digest := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


# ------------------------------------------------------------------ notices on screen (as test_z_first_hour counts)

## When a line came: minutes since he came into the place, and how many were counted then.
func _mark(line: String) -> void:
	var fh := v.get_node_or_null(ValleyFirstHour.NODE_NAME) as ValleyFirstHour
	_when.resize(_notices.size())
	_when[-1] = fh.now_min() if fh != null else 0
	if fh != null:
		if fh._in_town == "":
			_road[_notices.size() - 1] = true
		print("  NOTICE %s | now %d, came %d, shown since %d, in '%s'" % [line.left(40), fh.now_min(), fh.arrived_at, fh.shown_since_arrival, fh._in_town])


## What the open road said in the last minute he walks before he is in the place: the most of it that came within `span` minutes of the game.
static func _heap(all: Array, when: Array, from: int, road: Dictionary, came: int, last: int, span: int) -> int:
	var on := range(from, all.size()).filter(func(i: int) -> bool: return road.has(i) and came - int(when[i]) <= last)
	var most := 0
	for i: int in on:
		most = maxi(most, on.filter(func(k: int) -> bool: return int(when[k]) >= int(when[i]) and int(when[k]) - int(when[i]) < span).size())
	return most


static func _in_place(all: Array, from: int, road: Dictionary) -> Array:
	return range(from, all.size()).filter(func(i: int) -> bool: return not road.has(i)).map(func(i: int) -> String: return String(all[i]))


func _observe() -> void:
	if v == null or v.hud == null:
		return
	var lbl: Variant = v.hud.get(&"_status_toast_lbl")
	var txt := (lbl as Label).text if lbl is Label else ""
	if txt != _last_toast:
		var old := _last_toast.split("\n")
		for line: String in txt.split("\n"):
			if line.strip_edges() != "" and not old.has(line):
				_notices.append(line)
				_mark(line)
		_last_toast = txt
	var bar: Variant = v.hud_orchestrator.get(&"notice_toast_bar") if v.hud_orchestrator != null else null
	if bar is Object and is_instance_valid(bar):
		var texts: Variant = (bar as Object).get(&"shown_texts")
		if texts is Array:
			while _bar_seen < (texts as Array).size():
				_notices.append(String((texts as Array)[_bar_seen]))
				_mark(_notices[-1])
				_bar_seen += 1
		if (bar as Object).has_method(&"visible_digest_line_count"):
			var dg := "\n".join(PackedStringArray((bar as Object).get(&"_digest_lines"))) if int((bar as Object).call(&"visible_digest_line_count")) > 0 else ""
			if dg != _last_digest:
				_last_digest = dg
				if dg != "":
					_notices.append(dg.replace("\n", " / "))
					_mark(_notices[-1])


## Runs to `to` like TD.run_to, watching the notices on the way.
func _run_watching(to: Vector3) -> void:
	var from := v.player_actor.global_position
	var flat := Vector2(to.x - from.x, to.z - from.z)
	var n := maxi(1, ceili(flat.length() / (TD.RUN_MPS / float(Engine.physics_ticks_per_second))))
	for i in range(1, n + 1):
		var f := float(i) / n
		LJ.stand(v, Vector3(from.x + flat.x * f, 0.0, from.z + flat.y * f), to)
		await physics_frame
		await D.wait_ground()
		if i % 6 == 0:
			_observe()
	await D.frames(2)
	_observe()


func _settle(seconds: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		await process_frame
		_observe()


# ------------------------------------------------------------------ the towns

func _entry(rec: Dictionary) -> Dictionary:
	for e: Dictionary in tl.towns(v):
		if String((e["town"] as Dictionary)["sid"]) == "s%d" % int(rec.get("settlement_id", 0)):
			return e
	return {}


func _v3(p2: Vector2) -> Vector3:
	return LJ.ground(v, Vector3(p2.x, 0.0, p2.y))


## Opens `b`'s card by walking to it and pressing E; true when the card is this business's.
func _open(b: Dictionary) -> bool:
	await D.go_to(b)
	await D.press(&"interact")
	await D.frames(2)
	var ok := tl.card_open() and String(tl.last_card.get("title", "")).contains(String(b["name"]))
	if not ok:
		var pp := v.player_actor.global_position
		print("  [no card at %s: door %s, player %s, prompt '%s', target %s, near %s]" % [b["name"], str(b["pos"]), str(pp), v.interact_prompt(),
			str(v.interact_target()).left(200), str(v.interact_candidates().map(func(c: Dictionary) -> String: return "%s@%s" % [c.get("id", ""), str(c.get("pos", ""))])).left(400)])
	return ok


func _leave() -> void:
	if tl.card_open():
		await D.click("leave")


## Ask about the town at `b`: the about page's words.
func _ask(b: Dictionary) -> Array:
	if not await _open(b):
		return []
	var ok: bool = await D.click("about:town")
	var lines: Array = tl.last_outcome.get("lines", []) if ok else []
	await D.click("back")
	await _leave()
	return lines


## Buys the first thing on the shelf at `b`: true when bought.
func _buy(b: Dictionary) -> Dictionary:
	if not await _open(b):
		return {"ok": false, "why": "no card"}
	if not Array(D.card_ids()).has("buy"):
		await _leave()
		return {"ok": false, "why": "nothing for sale " + str(D.card_ids())}
	await D.click("buy")
	var out := {"ok": false}
	for cid: String in D.card_ids():
		if cid.begins_with("buy:") and (TownModel.row_of(b, cid.substr(4)).get("use", {}) as Dictionary).has("sleep"):
			continue   # a shelf, not a bed: the night is the inn's own step (TT5)
		if cid.begins_with("buy:") and await D.click(cid):
			if bool(tl.last_outcome.get("ok", false)):
				out = {"ok": true, "row": cid.substr(4), "text": String(tl.last_outcome.get("text", ""))}
				break
	await D.click("back")
	await _leave()
	return out


## Does the town's own act at its host: the outcome.
func _local(b: Dictionary, aid: String) -> Dictionary:
	if not await _open(b):
		return {"ok": false, "why": "no card"}
	var ids: PackedStringArray = D.card_ids()
	if not Array(ids).has("act:" + aid):
		await _leave()
		return {"ok": false, "why": "not offered " + str(ids)}
	await D.click("act:" + aid)
	var out: Dictionary = tl.last_outcome.duplicate()
	await _leave()
	return out


## The most things the key could use at any spot of a 24 m square round the centre (2 m steps), and the distinct
## prompts met.
func _square_prompts(c: Vector3) -> Dictionary:
	var most := 0
	var busiest: Array = []
	var words: Dictionary = {}
	for ix in range(-6, 7):
		for iz in range(-6, 7):
			LJ.stand(v, c + Vector3(float(ix) * 2.0, 0.0, float(iz) * 2.0), c + Vector3(float(ix) * 2.0 + 1.0, 0.0, float(iz) * 2.0))
			await physics_frame
			var pos := v.player_actor.global_position
			var n := 0
			var here: Array = []
			for cand: Dictionary in v.interact_candidates():
				var cp: Vector3 = cand.get("pos", Vector3.INF)
				if cp.is_finite() and bool(cand.get("fixed", false)) and Vector2(cp.x - pos.x, cp.z - pos.z).length() <= float(cand.get("reach", 3.2)) \
						and String(cand.get("kind", "")) != "talk" and String(cand.get("kind", "")) != "settlement_talk" \
						and not String(cand.get("id", "")).contains(":evening:who:") and not String(cand.get("id", "")).begins_with("hamlets:person:"):      # people as well: who sits in the inn by the square is met by his look, like whoever stands on it
					n += 1
					here.append("%s at %s" % [cand.get("id", ""), str(cp - c)])
			if n > most:
				busiest = here
			most = maxi(most, n)
			var pr := v.interact_prompt()
			if pr != "":
				words[pr] = true
	return {"most": most, "busiest": busiest, "prompts": words.keys()}


## Names Belorgard's businesses use and the hub's name pool: a keeper of a generated town must use none of them.
func _hub_names() -> Dictionary:
	var out := {"full": {}, "family": {}}
	for b: Dictionary in tl.businesses(v):
		if String(b["sid"]) == TownLife.VALLEY_SID:
			out["full"][String(b["keeper"])] = true
	var rn: Dictionary = AiData.load_doc("ambient_barks").get("road_names", {}) as Dictionary
	for f: Variant in (rn.get("family", []) as Array):
		out["family"][String(f)] = true
	return out


## The family names a people makes of its trades (its own data: names.rules.trade).
func _own_families(culture: String) -> Array:
	return (((ThemeData.table("cultures/%s.json" % culture).get("names", {}) as Dictionary).get("rules", {}) as Dictionary).get("trade", []) as Array).reduce(func(all: Array, x: Variant) -> Array: return all + (x if x is Array else [x]), [])


func _hub_named(name: String, hub: Dictionary) -> bool:
	if (hub["full"] as Dictionary).has(name):
		return true
	for w: String in name.split(" ", false):
		if (hub["family"] as Dictionary).has(w):
			return true
	return false


func _run() -> void:
	D = TD.new(self, "town_towns")
	var j: Dictionary = await D.boot("", SEED, KNOBS)
	v = D.v
	_gate("TT0", bool(j.get("ok", false)) and bool(j.get("knob:world.generator", false)), "Title -> New Journey -> rules -> Begin Journey boots the valley with the country", str(j))
	if not bool(j.get("ok", false)):
		await _end()
		return
	var orient := ValleyOrientation.of(v)
	if orient != null and orient.has_method(&"choose"):
		orient.choose("skip")   # the guided road's offer, set aside by its button (as QA's first-hour driver does)
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	var s := v.session
	var slot := v.local_slot
	var design := SettlementServices.design_of(v)
	var recs: Array = design.settlement_recs if design != null else []
	var p0 := v.player_actor.global_position
	recs = recs.duplicate()
	recs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return Vector2(p0.x, p0.z).distance_to(a["pos"]) < Vector2(p0.x, p0.z).distance_to(b["pos"]))
	var towns: Array = []
	var village: Dictionary = {}
	var cultures: Dictionary = {}
	for r: Dictionary in recs:
		var tier := String(r.get("tier", ""))
		if tier in ["town", "city", "metropolis", "capital"] and towns.size() < 2:
			towns.append(r)
			cultures[String(r["culture"])] = true
		elif tier == "village" and village.is_empty():
			village = r
			cultures[String(r["culture"])] = true
	_gate("TT1", towns.size() == 2 and not village.is_empty() and cultures.size() >= 2,
		"the country has two towns and a village of %d cultures" % cultures.size(), str(recs.map(func(r: Dictionary) -> String: return "%s %s %s" % [r["name"], r.get("tier", ""), r["culture"]])))
	if towns.size() < 2 or village.is_empty():
		await _end()
		return
	var places: Array = [towns[0], towns[1], village]
	# ---- TT2 / TT3: in the planner's houses, kept by their own people
	var hub := _hub_names()
	var off_record: Array = []
	var not_own: Array = []
	var hubbed: Array = []
	var total := 0
	for r: Dictionary in recs:
		var e := _entry(r)
		var ids: Dictionary = {}
		for b: Dictionary in (r["buildings"] as Array):
			ids[String(b["id"])] = true
		var people: Dictionary = (e.get("town", {}) as Dictionary).get("people", {}) as Dictionary
		for b: Dictionary in (e.get("businesses", []) as Array):
			total += 1
			if not ids.has(String(b["building_id"])):
				off_record.append(String(b["bid"]))
			var locals: Array = people.get(String(b["building_id"]), []) as Array
			var mine := locals.is_empty() or locals.map(func(x: String) -> String: return x.replace("~", "").replace("  ", " ").strip_edges()).has(String(b["keeper"]))
			if not mine:
				not_own.append("%s: %s not of %s" % [b["bid"], b["keeper"], str(locals)])
			# a trade the place's own people make family names of (a Tanner of the hearthfolk) is theirs by right: in the country of number 3 the
			# warehouse of Keliawyn, where nobody lives, is Wynric Tanner's. A whole name of Belorgard's never is.
			var theirs: bool = mine and _own_families(String(r["culture"])).has(String(b["keeper"]).get_slice(" ", 1))
			if (hub["full"] as Dictionary).has(String(b["keeper"])) or (_hub_named(String(b["keeper"]), hub) and not theirs):
				hubbed.append("%s: %s" % [b["bid"], b["keeper"]])
	_gate("TT2", total >= 25 and off_record.is_empty(),
		"%d businesses in the country, every one in a house the planner laid" % total, str(off_record))
	var bel_caught := 0
	for b: Dictionary in tl.businesses(v):
		if String(b["sid"]) == TownLife.VALLEY_SID and _hub_named(String(b["keeper"]), hub):
			bel_caught += 1
	_gate("TT3", not_own.is_empty() and hubbed.is_empty() and bel_caught > 0,
		"keepers are the town's own folk by their culture's names; nobody from Belorgard (planted: %d of Belorgard's own keepers caught)" % bel_caught,
		str(not_own.slice(0, 4)) + str(hubbed.slice(0, 4)))
	# ---- TT4: three towns told apart
	var heads: Dictionary = {}
	var specs: Dictionary = {}
	var abouts: Dictionary = {}
	for r2: Dictionary in places:
		var t: Dictionary = _entry(r2)["town"]
		var idn: Dictionary = t.get("identity", {}) as Dictionary
		heads[String(idn.get("headline", ""))] = true
		specs[String(idn.get("specialty", ""))] = true
		var lines := TownIdentity.about(t, tl.towns(v), 0, false)
		abouts["\n".join(PackedStringArray(lines)).replace(String(t["name"]), "#")] = true
	_gate("TT4", heads.size() == 3 and specs.size() == 3 and abouts.size() == 3 and not heads.has("") and not specs.has(""),
		"three places told apart with the names hidden: headlines %s, specialties %s" % [str(heads.keys()), str(specs.keys())])
	# ---- each place: arrive, the square, three pieces of business
	var tags := ["a", "b", "c"]
	var first_bought: Dictionary = {}
	for pi in places.size():
		var r3: Dictionary = places[pi]
		var tag: String = tags[pi]
		var e3 := _entry(r3)
		var t3: Dictionary = e3["town"]
		var bs: Array = e3["businesses"]
		var arrive: Vector2 = r3.get("arrival", r3["pos"])
		var c2: Vector2 = r3["pos"]
		var dir := (arrive - c2).normalized() if (arrive - c2).length() > 1.0 else Vector2(1, 0)
		await D.run_to(_v3(arrive + dir * 90.0))   # the road, out of sight of the town's business
		await _settle(0.5)
		var n0 := _notices.size()
		await _run_watching(_v3(arrive))
		await _run_watching(_v3(c2))
		await _settle(3.0)
		# the walk begins 90 m before the way in, and a village begins later than that: what the open road says there is no part of arriving
		var arrived := _in_place(_notices, n0, _road)
		if tag == "a":
			_gate("planted", _in_place(["road", "x", "y", "z"], 0, {0: true}).size() > 2, "three notices in the place itself would be one too many")
		var fh := v.get_node_or_null(ValleyFirstHour.NODE_NAME) as ValleyFirstHour
		var lim := int(fh._r("notices_per_window", 4))
		var span := int(fh._r("window_min", 10))
		var before := range(n0, _notices.size()).filter(func(i: int) -> bool: return _road.has(i) and fh.arrived_at - int(_when[i]) <= LAST_MIN).map(func(i: int) -> String: return _notices[i])
		var heap := _heap(_notices, _when, n0, _road, fh.arrived_at, LAST_MIN, span)
		_gate("TT%sR" % tag, before.size() <= lim and heap <= int(fh._r("ambient_notices_per_window", 3)), "the last minute of the road before %s: %d notices, %d of them close together" % [t3["name"], before.size(), heap], str(before))
		if tag == "a":
			_gate("planted", _heap(["w", "x", "y", "z"], [90, 92, 94, 96], 0, {0: true, 1: true, 2: true, 3: true}, 100, LAST_MIN, span) == 4, "four at once on the road are seen")
		_gate("TT%sA" % tag, arrived.size() <= 2, "arriving in %s (%s, %s) shows %d notices" % [t3["name"], r3.get("tier", ""), r3["culture"], arrived.size()], str(arrived))
		var sq := await _square_prompts(_v3(c2))
		_gate("TT%sB" % tag, int(sq["most"]) <= 2, "the square of %s: at most %d things answer the key at one spot; %d prompts across it" % [t3["name"], int(sq["most"]), (sq["prompts"] as Array).size()],
			"%s; the busiest spot: %s" % [str((sq["prompts"] as Array).slice(0, 6)), str(sq["busiest"])])
		# three pieces of business
		var idn3: Dictionary = t3.get("identity", {}) as Dictionary
		var host: Dictionary = tl.business(v, String(idn3.get("host", "")))
		var shop: Dictionary = {}
		for b3: Dictionary in bs:
			if String(b3["bid"]) != String(host.get("bid", "")) and not TownModel.rows_of(b3, []).is_empty() and tl.is_open_now(v, b3) and shop.is_empty():
				shop = b3
		var lines3 := await _ask(host if not host.is_empty() else bs[0])
		var bought := await _buy(shop) if not shop.is_empty() else {"ok": false, "why": "no open shop"}
		if pi == 0 and bool(bought.get("ok", false)):
			first_bought = {"b": shop, "row": String(bought["row"]), "left": int((TownLifeLog.of(s).biz(slot, String(shop["bid"]))["stock"] as Dictionary).get(String(bought["row"]), 0))}
		var aid := String(((host.get("local_acts", [{}]) as Array)[0] as Dictionary).get("id", ""))
		var did := await _local(host, aid)
		var head := String(idn3.get("headline", ""))
		_gate("TT%sC" % tag, lines3.size() >= 4 and String(lines3[0]).contains(head) and bool(bought.get("ok", false)) and bool(did.get("ok", false)),
			"three pieces of business in %s: asked (%s), bought at %s, did '%s' at %s" % [t3["name"], String(lines3[0]) if not lines3.is_empty() else "-",
				String(shop.get("name", "-")), String(idn3.get("specialty_label", "")), String(host.get("name", "-"))],
			"%s | %s | %s" % [str(lines3.slice(1)), str(bought), String(did.get("text", did.get("why", "")))])
	# ---- TT5: a night at the village inn
	var e_v := _entry(village)
	var inn: Dictionary = {}
	for b5: Dictionary in (e_v["businesses"] as Array):
		if String(b5["kind"]) == "inn" or (inn.is_empty() and String(b5["kind"]) == "tavern"):
			inn = b5
	await D.to_dusk()
	var t0 := TownLife.now_min(v)
	var slept := false
	if not inn.is_empty() and await _open(inn):
		for id: String in D.card_ids():
			if id.begins_with("act:") and (id.contains("bed") or id.contains("room") or id.contains("sleep")):
				slept = await D.click(id)
				break
		if not slept and Array(D.card_ids()).has("beds"):
			await D.click("beds")
			for id2: String in D.card_ids():
				if id2.begins_with("buy:") and (TownModel.row_of(inn, id2.substr(4)).get("use", {}) as Dictionary).has("sleep"):
					slept = await D.click(id2)
					break
			await D.click("back")
		await _leave()
	await D.frames(4)
	var h2 := TownLife.hour_of(v)
	# The bed keeps the player until first light (07:00): begun at 22:00 that is nine hours, begun at 04:30 two and a half.
	# The clock must have moved by that whole stretch (it asked five hours of any night before, which a late one has not).
	var to_light := fposmod(7.0 * 60.0 - fposmod(t0, 1440.0), 1440.0)
	_gate("TT5", slept and TownLife.now_min(v) >= t0 + maxf(60.0, to_light - 10.0) and h2 >= 5.5 and h2 < 10.0, "a night at %s in %s: the player wakes at %.1f h on day %d" % [String(inn.get("name", "-")), village["name"], h2, TownLife.today(v)],
		"slept %s, from %.1f h: %s" % [str(slept), fmod(t0 / 60.0, 24.0), String(tl.last_outcome.get("text", ""))])
	# ---- TT6: only what is near lives at full cost
	var log := TownLifeLog.of(s)
	var made := 0
	var never := 0
	for b6: Dictionary in tl.businesses(v):
		if String(b6["sid"]) == TownLife.VALLEY_SID:
			continue
		if log.biz(slot, String(b6["bid"])).is_empty():
			never += 1
		else:
			made += 1
	var refill_ok := false
	var refill_w := "no first purchase"
	if not first_bought.is_empty():
		var fb: Dictionary = first_bought["b"]
		var before := int(first_bought["left"])
		var row := String(first_bought["row"])
		await D.run_to(_v3(towns[0]["pos"] as Vector2))   # back to the first town in the morning
		var opened := await _open(fb)
		await _leave()
		var after := int((log.biz(slot, String(fb["bid"]))["stock"] as Dictionary).get(row, 0))
		var mean := int((TownModel.stock_mean(int(s.world_seed), fb, tl.crises_at(v, String(fb["sid"]))) as Dictionary).get(row, 0))
		refill_ok = opened and (after > before or after >= mean)
		refill_w = "%s at %s: %d left after buying, %d on coming back next day (mean %d)" % [row, fb["name"], before, after, mean]
	_gate("TT6", never > made and made <= 12 and refill_ok, "only the visited businesses have state (%d visited, %d untouched); the shelf left far behind has filled by the hours" % [made, never], refill_w)
	# ---- TT7: the next day, the village's own thing again
	var idv: Dictionary = (e_v["town"] as Dictionary).get("identity", {}) as Dictionary
	var hostv: Dictionary = tl.business(v, String(idv.get("host", "")))
	var aidv := String(((hostv.get("local_acts", [{}]) as Array)[0] as Dictionary).get("id", ""))
	await D.run_to(_v3(village["pos"] as Vector2))
	var again := await _local(hostv, aidv)
	_gate("TT7", bool(again.get("ok", false)), "the next day the village's own thing is there to do again", String(again.get("text", again.get("why", ""))))
	# ---- TT8: quick save inside the village, spend, quick load
	var pos_saved := v.player_actor.global_position
	var h_saved := RealmRng.canonical_json(log.to_dict(slot))
	await D.press(&"quick_save")
	await D.frames(6)
	var shopv: Dictionary = {}
	for b8: Dictionary in (e_v["businesses"] as Array):
		if shopv.is_empty() and not TownModel.rows_of(b8, []).is_empty() and tl.is_open_now(v, b8):
			shopv = b8
	var spent := await _buy(shopv) if not shopv.is_empty() else {}
	var h_mid := RealmRng.canonical_json(TownLifeLog.of(v.session).to_dict(slot))
	await D.press(&"quick_load")
	await D.frames(40)
	v = D.launcher.active_world as LivingValley if D.launcher != null and D.launcher.active_world is LivingValley else v
	D.v = v
	var h_back := RealmRng.canonical_json(TownLifeLog.of(v.session).to_dict(slot))
	var pos_back := v.player_actor.global_position
	var in_village := Vector2(pos_back.x, pos_back.z).distance_to(village["pos"]) < float(village.get("radius", 120.0)) + 60.0
	_gate("TT8", bool(spent.get("ok", false)) and h_mid != h_saved and h_back == h_saved and in_village,
		"quick save in %s, a purchase, quick load: the town's state and the place come back as saved" % village["name"],
		"stood %.0f m from the save spot" % Vector2(pos_back.x - pos_saved.x, pos_back.z - pos_saved.z).length())
	await _end()


func _end() -> void:
	print("TOWN TOWNS JOURNEY: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	print("SUMMARY %d/%d" % [checks - fails, checks])
	if D != null:
		D.finish()
		await D.frames(4)
	quit(0 if fails == 0 else 1)
