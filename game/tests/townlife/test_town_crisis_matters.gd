extends "res://tests/townlife/test_town_three_days.gd"
## Cloud CT (INBOX 19:10 ET, item 3): two crisis matters lived from the keeper's telling to their end, by player commands
## (town_drive.gd says what is one), each about a crisis the Chronicle itself has in that town.
##
## New Journey with the realm card "Shattered Provinces", seed 5, and the country's two rules. The country is heavy (three
## towns of 92 to 200 houses; up to 4.5 GB with one of them near), so each part is a journey of its own, one town in each:
##   this file                      the burnt row: fire, in the quiet town. THE TEST LIGHTS IT, with the Chronicle's own
##                                  debug_ignite: no player command burns a town at a given hour. From there on it is the
##                                  Chronicle's fire and the Chronicle's rebuilding.
##   test_town_crisis_unrest.gd     the Chronicle's own: nobody writes it in, it is there on the day the journey begins
##                                  (the name on the roll: war; the torn notice, unrest, on the older worlds). The stranger
##                                  sleeps at Belorgard's and walks out.
##   test_town_crisis_over.gd       the fire's matter again, saved and loaded in the middle, its crisis over before its time
## Time passes by the inn's bed. The Chronicle is advanced directly twice and nowhere else: hour by hour after the fire is
## lit until the town has it (at most six), and in CM8 day by day until the town is built up again.
##
##   CM0  the journey boots; a town has a crisis from the world, another has none and an inn
##   CM1  before: the quiet town tells of something else, which needs no crisis
##   CM2  the crisis is there: that town tells of its matter; the town without it does not
##   CM2p planted: the same town, its crisis taken out of this hour's reading, does not tell of it
##   CM3  day 1: the keeper tells it, a side is taken; the second beat cannot be had the same day
##   CM5  day 2: the second person's choice costs what it says
##   CM6  day 3: the third tells how it came out in the data's words; what the mark says is on the town
##   CM7  the town speaks of it when asked; the matter rests
##   (over) CM4  quick save after the side is taken, the record spoilt, quick load: the side is as it was, the fire burns on
##   (over) CM8  the Chronicle runs on until the row is rebuilt: the second person says it is over, asks nothing, takes
##        nothing, and the matter ends there
##
## Run: godot --headless --path game --script res://tests/townlife/test_town_crisis_matters.gd   (full profile; keep 5 GB free)

## The Shattered Provinces open on a war of his own realm now (cloud PR), so on most seeds every town near him has it. Of seeds 1 to 9
## (probe_crises.gd, days=0) this one has a town at war beside a calm one with an inn; 5, which it was, has war in all three.
const CRISIS_SEED := 6

var part := "fire"        # "fire", "unrest" or "over": the two files that extend this one set it


var burning: Dictionary = {}            # the town whose fire is kept burning while its matter is lived


func _entry_of(sid: String) -> Dictionary:
	for e: Dictionary in tl.towns(v):
		if String((e["town"] as Dictionary)["sid"]) == sid:
			return e
	return {}


## Beds at the inn until it is morning.
func _to_morning(inn: Dictionary) -> bool:
	var t0 := TownLife.now_min(v)
	for _i in 4:
		var n := 0
		while tl.no_bed(v) != "" and n < 400:   # beds are let from dusk: until then the player waits about, no keys
			ValleyOrientation.pass_minutes(v, 30)
			await D.frames(20)
			n += 1
		await _wait_open(inn)
		await _sleep(inn)
		if TownLife.now_min(v) > t0 + 60.0 and TownLife.hour_of(v) >= 5.5 and TownLife.hour_of(v) < 12.0:
			return true
	return false


## Until the door is open, by the hour as "Pass the time" does it: a house may keep its rest day, and to stand a day out frame
## by frame took this suite three quarters of an hour. The fire burns on meanwhile (_burns_on).
func _wait_open(b: Dictionary) -> bool:
	for _h in 40:
		if tl.is_open_now(v, b):
			break
		ValleyOrientation.pass_minutes(v, 60)
		await D.frames(20)
	if not burning.is_empty():
		_burns_on(String(burning["sid"]), burning["e"], burning["need"])
	return tl.is_open_now(v, b)


func _walk_to(e: Dictionary) -> void:
	var c: Vector2 = (e["town"] as Dictionary)["centre"]
	await D.run_to(LJ.ground(v, Vector3(c.x, 0.0, c.y)))


func _people(sid: String) -> Dictionary:
	var on := tm.state(tl, v, sid)
	var out := {"id": String(on.get("id", ""))}
	for r: String in ["teller", "stepper", "ender"]:
		out[r] = tl.business(v, String(on.get(r, "")))
	return out


## The keeper tells it and the first side is taken: {told, went, side, refused}.
func _tell(sid: String, who: Dictionary) -> Dictionary:
	var out := {"told": "", "went": "", "ok": false}
	await _wait_open(who["teller"])
	if await _open(who["teller"]) and await D.click(_row("matter:tell:%s" % sid)):
		out["told"] = String(tl.last_outcome.get("text", ""))
		out["ok"] = await D.click(_row("matter:tell:%s:" % sid))
		out["went"] = String(tl.last_outcome.get("text", ""))
	await _leave()
	out["ok"] = bool(out["ok"]) and String(tm.record(tl, v, sid).get("stage", "")) == "taken" and tm.beats_at(tl, v, who["stepper"]).is_empty()
	return out


## The second person's choice `want`: {ok, asked, paid, cost}.
func _step(sid: String, who: Dictionary, want: String) -> Dictionary:
	var out := {"ok": false, "asked": "", "paid": -1, "cost": 0}
	for c: Dictionary in ((TownMatter.matter(String(who["id"]))["step"] as Dictionary)["choices"] as Array):
		if String(c["id"]) == want:
			out["cost"] = int(c.get("cost", 0))
	await _wait_open(who["stepper"])
	if await _open(who["stepper"]) and await D.click(_row("matter:step:%s" % sid)):
		out["asked"] = String(tl.last_outcome.get("text", ""))
		var before := TownLife.money_of(v.session, v.local_slot)
		if await D.click("matter:step:%s:%s" % [sid, want]):
			out["paid"] = before - TownLife.money_of(v.session, v.local_slot)
			out["ok"] = bool(tl.last_outcome.get("ok", false))
	await _leave()
	out["ok"] = bool(out["ok"]) and int(out["paid"]) == int(out["cost"]) and String(tm.record(tl, v, sid).get("stage", "")) == "stepped"
	return out


## How it came out, held against the data: the words, the mark's prices and friendships on the town's businesses.
func _finish(e: Dictionary, who: Dictionary, choice: String) -> Dictionary:
	var sid := String((e["town"] as Dictionary)["sid"])
	var out := {"ok": false, "text": "", "why": "", "about": ""}
	await _wait_open(who["ender"])
	var friends := {}
	for b: Dictionary in (e["businesses"] as Array):
		friends[String(b["bid"])] = int(tl.state_of(v, b)["friend"])
	if await _open(who["ender"]):
		var rows := str(D.card_ids()).left(300)
		if await D.click(_row("matter:end:%s" % sid)):
			out["text"] = String(tl.last_outcome.get("text", ""))
		if String(out["text"]) == "":
			print("  [no end at %s, %.1f h: rows %s, record %s, crises %s, outcome %s]" % [who["ender"]["name"], TownLife.hour_of(v), rows, str(tm.record(tl, v, sid)), str(tl.crises_at(v, sid)), str(tl.last_outcome).left(200)])
	var won: Variant = tl.last_outcome.get("won", null)
	await _leave()
	if not (won is bool):
		out["why"] = "no outcome"
		return out
	var row: Dictionary = (((TownMatter.matter(String(who["id"]))["end"] as Dictionary)["outcomes"] as Dictionary)[choice] as Dictionary)["win" if won else "lose"]
	var why: Array = []
	var tail := String(row["text"]).get_slice("}", String(row["text"]).get_slice_count("}") - 1)   # after its last {name}
	if not String(out["text"]).ends_with(tail) or String(out["text"]).contains("{"):
		why.append("words")
	var mark: Dictionary = row["mark"]
	var felt := 0
	for b: Dictionary in (e["businesses"] as Array):
		var k := String(b["kind"])
		var want_bp := int((mark.get("prices", {}) as Dictionary).get(k, (mark.get("prices", {}) as Dictionary).get("*", 0)))
		if tm.price_bp(tl, v, b) != want_bp:
			why.append("%s prices %d, not %d" % [k, tm.price_bp(tl, v, b), want_bp])
		var want_fr := int((mark.get("friends", {}) as Dictionary).get(k, 0))
		if String(b["bid"]) != String((who["ender"] as Dictionary)["bid"]) and int(tl.state_of(v, b)["friend"]) - int(friends[String(b["bid"])]) != want_fr:
			why.append("%s friendship moved %d, not %d" % [k, int(tl.state_of(v, b)["friend"]) - int(friends[String(b["bid"])]), want_fr])
		felt += int(want_bp != 0 or want_fr != 0)
	out["about"] = TownModel.fill(String(mark["about"]), {"town": String((e["town"] as Dictionary)["name"])})
	out["why"] = ", ".join(PackedStringArray(why)) if not why.is_empty() else "%s; %d keepers feel it" % ["well" if won else "badly", felt]
	out["ok"] = why.is_empty()
	return out


func _said_of(b: Dictionary) -> Array:
	var lines: Array = []
	await _wait_open(b)
	if await _open(b) and await D.click("about:town"):
		lines = tl.last_outcome.get("lines", [])
		await D.click("back")
	await _leave()
	return lines


func _run() -> void:
	D = TD.new(self, "town_crisis_matters")
	var j: Dictionary = await D.boot("", CRISIS_SEED, {"preset": "shattered_provinces"}.merged(TD.COUNTRY))
	v = D.v
	var quiet: Dictionary = {}
	var hard: Dictionary = {}
	if bool(j.get("ok", false)):
		var orient := ValleyOrientation.of(v)
		if orient != null and orient.has_method(&"choose"):
			orient.choose("skip")
		tl = ValleyLife.of(v).provider("townlife") as TownLife
		tm = tl.handlers["matter"] as TownMatter
		for e: Dictionary in tl.towns(v):
			var t: Dictionary = e["town"]
			if not bool(t.get("own_people", false)):
				continue
			var cr := tl.crises_at(v, String(t["sid"]))
			var need: Array = (TownMatter.matter(String(tm.state(tl, v, String(t["sid"])).get("id", ""))).get("needs", {}) as Dictionary).get("crises_any", []) as Array
			print("  %s: crises %s, tells of %s" % [t["name"], str(cr), tm.state(tl, v, String(t["sid"])).get("id", "-")])
			if cr.is_empty() and D.kinds_of(e).has("inn") and quiet.is_empty():
				quiet = e
			elif hard.is_empty() and cr.any(func(c: String) -> bool: return c in need):
				hard = e
	_gate("CM0", bool(j.get("preset_button", false)) and not quiet.is_empty() and not hard.is_empty(),
		"in the Shattered Provinces a town has its own crisis on the first day, and another is quiet", str(j))
	if quiet.is_empty() or hard.is_empty():
		await _end_run()
		return
	v.session.surfaces.credit_coin(v.local_slot, 250)   # scaffolding: beds and the matter's cost (the purse is not what is tested)
	if part == "unrest":
		await _live(hard, D.kinds_of(tl.towns(v)[0]).get("inn", {}), quiet)
	else:
		await _fire(quiet, hard)
	await _end_run()


## Before the fire, the fire, and then its matter (or, for `over`, its end).
func _fire(quiet: Dictionary, hard: Dictionary) -> void:
	var qs := String((quiet["town"] as Dictionary)["sid"])
	var qn := String((quiet["town"] as Dictionary)["name"])
	var inn: Dictionary = D.kinds_of(quiet)["inn"]
	await _walk_to(quiet)
	var slept := await _to_morning(inn)
	var q0 := String(tm.state(tl, v, qs).get("id", ""))
	_gate("CM1", slept and q0 != "" and not (TownMatter.matter(q0).get("needs", {}) as Dictionary).has("crises_any") and tl.crises_at(v, qs).is_empty(),
		"%s is at peace and tells of '%s', which needs no crisis" % [qn, q0])
	var ch: Object = v.session.chronicle
	var lit := bool(ch.call(&"debug_ignite", int((quiet["town"] as Dictionary)["settlement_id"]), 60, 0))
	var hours := 0
	while hours < 6 and not tl.crises_at(v, qs).has("fire"):
		ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 60)
		hours += 1
	print("  lit: %s; %d hours later the town has %s" % [str(lit), hours, str(tl.crises_at(v, qs))])
	await _live(quiet, inn, hard)


## HARNESS: a small fire may be built up again before its matter has run its days (test_town_crisis_over lives that); here it
## burns on, so that the matter is lived to its end: lit anew where the morning finds the town without it.
func _burns_on(sid: String, e: Dictionary, need: Array) -> void:
	if not ("fire" in need) or need.any(func(c: String) -> bool: return c in tl.crises_at(v, sid)):
		return
	var ch: Object = v.session.get(&"chronicle") as Object
	ch.call(&"debug_ignite", int((e["town"] as Dictionary)["settlement_id"]), 60, 0)
	for _h in 6:
		if tl.crises_at(v, sid).has("fire"):
			break
		ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 60)
	print("  HARNESS the fire was out by the morning; lit again: %s" % str(tl.crises_at(v, sid)))


## The matter of town `e`'s crisis, over its days, with a bed at `inn`; `other` is a town without that crisis.
func _live(e: Dictionary, inn: Dictionary, other: Dictionary) -> void:
	var sid := String((e["town"] as Dictionary)["sid"])
	var tn := String((e["town"] as Dictionary)["name"])
	var on_id := String(tm.state(tl, v, sid).get("id", ""))
	var need: Array = (TownMatter.matter(on_id).get("needs", {}) as Dictionary).get("crises_any", []) as Array
	var o_id := String(tm.state(tl, v, String((other["town"] as Dictionary)["sid"])).get("id", ""))
	var cr := tl.crises_at(v, sid)
	_gate("CM2", need.any(func(c: String) -> bool: return c in cr) and o_id != on_id,
		"%s has %s and tells of '%s'; %s, which has %s, of '%s'" % [tn, str(cr), on_id, (other["town"] as Dictionary)["name"], str(tl.crises_at(v, String((other["town"] as Dictionary)["sid"]))), o_id])
	var keep: Array = (tl._crises[sid] as Array).duplicate()
	tl._crises[sid] = []
	var without := String(tm.state(tl, v, sid).get("id", ""))
	tl._crises[sid] = keep
	_gate("CM2p", without != on_id, "planted: with its crisis taken out of this hour's reading %s tells of '%s' instead" % [tn, without])
	if part == "unrest":      # a night's rest first, then out to the town
		await _to_morning(inn)
	var who := _people(sid)
	print("  %s, %s, %s" % [who["teller"].get("name", "-"), who["stepper"].get("name", "-"), who["ender"].get("name", "-")])
	await _walk_to(e)
	# ---- day 1
	var t1 := await _tell(sid, who)
	_gate("CM3", bool(t1["ok"]) and not String(t1["told"]).contains("{") and String(t1["went"]).contains(String(who["stepper"].get("name", "?"))),
		"day %d: %s tells of '%s' and a side is taken; its next beat is refused today" % [TownLife.today(v), who["teller"].get("name", "-"), on_id], String(t1["told"]).left(150))
	if part == "over":
		await _save_and_load(sid)
		await _crisis_over(_entry_of(sid), who, on_id)
		return
	burning = {"sid": sid, "e": e, "need": need}
	var ok2 := await _to_morning(inn)
	# ---- day 2: the choice that costs coin
	var want := ""
	for c: Dictionary in ((TownMatter.matter(on_id)["step"] as Dictionary)["choices"] as Array):
		if int(c.get("cost", 0)) > 0:
			want = String(c["id"])
	await _walk_to(e)
	var c1 := await _step(sid, who, want)
	_gate("CM5", ok2 and bool(c1["ok"]) and int(c1["cost"]) > 0, "day %d: %s asks something, and it costs the %d it says" % [TownLife.today(v), who["stepper"]["name"], c1["cost"]],
		"paid %d; %s" % [c1["paid"], String(c1["asked"]).left(120)])
	var ok3 := await _to_morning(inn)
	# ---- day 3
	await _walk_to(e)
	var f1 := await _finish(e, who, want)
	_gate("CM6", ok3 and bool(f1["ok"]), "day %d: %s tells how it came out; the mark is on %s" % [TownLife.today(v), who["ender"]["name"], tn], "%s | %s" % [f1["why"], String(f1["text"]).left(170)])
	var said := await _said_of(who["ender"])
	_gate("CM7", said.has(f1["about"]) and String(tm.state(tl, v, sid)["stage"]) == "", "%s speaks of it when asked, and the matter rests" % tn, String(f1["about"]))


## CM4: the save in the middle of a matter.
func _save_and_load(qs: String) -> void:
	var saved := RealmRng.canonical_json(tm.record(tl, v, qs))
	await D.press(&"quick_save")
	await D.frames(6)
	tm.record(tl, v, qs)["side"] = "spoilt"
	var spoilt := RealmRng.canonical_json(tm.record(tl, v, qs)) != saved
	await _reload()
	_gate("CM4", spoilt and RealmRng.canonical_json(tm.record(tl, v, qs)) == saved and tl.crises_at(v, qs).has("fire"),
		"quick save, something else, quick load: the side is as it was taken, and the town still has its fire")


## CM8: the Chronicle runs on, day by day, until it has built the row up again; then the second person is asked.
func _crisis_over(quiet: Dictionary, qw: Dictionary, q1: String) -> void:
	var qs := String((quiet["town"] as Dictionary)["sid"])
	var days := 0
	while days < TownMatter.setting("wait_days", 7) and tl.crises_at(v, qs).has("fire"):
		v.session.chronicle.call(&"advance_days", 1)
		days += 1
	var ended := not tl.crises_at(v, qs).has("fire")
	await _wait_open(qw["stepper"])
	var text := ""
	var m0 := TownLife.money_of(v.session, v.local_slot)
	var rows := 0
	if await _open(qw["stepper"]) and await D.click(_row("matter:step:%s" % qs)):
		text = String(tl.last_outcome.get("text", ""))
		rows = Array(D.card_ids()).filter(func(id: String) -> bool: return id.begins_with("matter:")).size()
	await _leave()
	var od: Dictionary = TownMatter.matter(q1).get("over", {}) as Dictionary
	_gate("CM8", ended and text.ends_with(String(od.get("text", "?")).get_slice("}", String(od.get("text", "?")).get_slice_count("}") - 1)) and not text.contains("{") and rows == 0
			and TownLife.money_of(v.session, v.local_slot) == m0 and String(tm.record(tl, v, qs)["stage"]) == "" and String(tm.record(tl, v, qs)["last"]) == q1,
		"%d days on the row is built up: %s says so, asks nothing, and the matter ends there" % [days, qw["stepper"]["name"]], "fire over: %s; %s" % [str(ended), text.left(200)])


func _reload() -> void:
	await D.press(&"quick_load")
	await D.frames(40)
	v = D.launcher.active_world as LivingValley if D.launcher.active_world is LivingValley else v
	D.v = v
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	tm = tl.handlers["matter"] as TownMatter


func _end_run() -> void:
	print("TOWN CRISIS MATTERS: %d/%d passed" % [checks - fails, checks])
	if D != null:
		D.finish()
		await D.frames(4)
	quit(0 if fails == 0 else 1)
