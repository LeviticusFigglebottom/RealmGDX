extends SceneTree
## Cloud CT (INBOX 2026-12-22 19:10 ET, item 2): from New Journey, with the country on, the player spends a day in each of
## three towns of different peoples (two journeys: a country has three places, and in ten seeds never of three peoples) and goes to every house with a trade: it has its keeper (one of the town's own
## people), a purpose (the words on its card) and one thing to do, which he does. What stands dark is listed.
## Player commands only (town_drive.gd says which are). Said plainly: the purse is topped up to pay for a hundred doors.
##
##   EH0  New Journey boots each country of COUNTRIES; together they give three places of three peoples
##   per place (a, b, c):
##   EHx1 no workplace the planner raised is without a business, but for those that are no house of a trade (NO_HOUSE)
##   EHx2 every door names its business on the HUD, and E opens that card: keeper, words, hours
##   EHx3 at every business open in that day the player does one thing: an act, a purchase, or a part's own page
##   EHx4 what was shut all day is shut by its hours or the town's rest day, and its card says when it opens
##   EH5  planted: a business taken out of the plan is found dark
##
## Run: godot --headless --path game --script res://tests/townlife/test_town_every_house.gd [-- only=a]   (long: an hour)

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")
const COUNTRIES := [[3, 2], [7, 1]]        # seed, places to visit there: the biggest of each people not met yet
const RULES := {"culture.count": 8}
## Raised by the planner as work, but nobody's shop: things that stand in the open.
const NO_HOUSE := ["gallows", "gibbet", "execution_scaffold", "aqueduct", "well", "wayside_shrine", "pyre_ground", "sky_burial_tower",
	"mass_grave", "barrow", "mausoleum", "bridge", "dovecote", "corn_kiln", "shepherd_hut"]

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## The workplaces of a settlement record no business stands in.
static func dark(rec: Dictionary, businesses: Array) -> Array:
	var kept: Dictionary = {}
	for b: Dictionary in businesses:
		kept[String(b["building_id"])] = true
	var out: Array = []
	for b: Dictionary in (rec["buildings"] as Array):
		if String(b.get("role", "")) in ["work", "inn", "landmark"] and not kept.has(String(b["id"])) and not (String(b.get("type", "")) in NO_HOUSE):
			out.append(String(b.get("type", "")))
	out.sort()
	return out


## Goes to `b`'s door and opens its card. "" when all is as it should be, else what is wrong.
func _open(b: Dictionary) -> String:
	for i in 3:                                 # somebody may stand at the door: wait a little and ask again
		await D.go_to(b)
		var pr: String = D.prompt()
		await D.press(&"interact")
		if tl.card_open() and String(tl.last_card.get("title", "")) == String(b["name"]):
			if not pr.contains(String(b["name"])):
				return "the HUD said '%s'" % pr
			if String(b["keeper"]) == "" or String(tl.last_card.get("subtitle", "")).find(String(b["keeper"])) < 0:
				return "no keeper on the card"
			return "" if String(tl.last_card.get("body", "")).strip_edges() != "" else "no words on the card"
		if tl.card_open():
			await D.click("leave")
		else:
			await D.press(&"ui_cancel")
		await D.frames(60)
		if i == 2:
			return "no card: '%s'" % pr
	return "no card"


static func _length(b: Dictionary, cid: String) -> int:
	var e := TownModel.act_by_id(b, cid.substr(4)) if cid.begins_with("act:") else {}
	return TownModel.minutes_of(e["act"], 720) if not e.is_empty() else 0


## One thing at the open card: a plain act, else a purchase (no bed), else a part's own page.
func _do_one(b: Dictionary) -> String:
	var ids: Array = Array(D.card_ids())        # the quickest first: work takes its hours, and a day has many doors
	ids.sort_custom(func(x: String, y: String) -> bool: return _length(b, x) < _length(b, y))
	for cid: String in ids:
		var e := TownModel.act_by_id(b, cid.substr(4)) if cid.begins_with("act:") else {}
		if String(e.get("role", "")) == "acts" and String((e["act"] as Dictionary).get("handler", "")) == "" and not str(e["act"]).contains('"sleep"') \
				and await D.click(cid) and bool(tl.last_outcome.get("ok", false)):
			return cid
	if ids.has("buy") and await D.click("buy"):
		for cid2: String in D.card_ids():
			if cid2.begins_with("buy:") and not (TownModel.row_of(b, cid2.substr(4)).get("use", {}) as Dictionary).has("sleep") \
					and await D.click(cid2) and bool(tl.last_outcome.get("ok", false)):
				return cid2
		await D.click("back")
	for cid3: String in D.card_ids():
		if cid3.begins_with("act:") and await D.click(cid3) and bool(tl.last_outcome.get("ok", false)):
			return cid3
	return ""


func _close() -> void:
	for id: String in ["back", "leave"]:
		if tl.card_open():
			await D.click(id)


## Beds at `inn` until it is day.
func _bed(inn: Dictionary) -> void:
	for _i in 4:
		if inn.is_empty() or await _open(inn) != "":
			return
		await D.click("beds")
		for cid: String in D.card_ids():
			if cid.begins_with("buy:") and (TownModel.row_of(inn, cid.substr(4)).get("use", {}) as Dictionary).has("sleep") and await D.click(cid):
				break
		await _close()
		if TownLife.hour_of(v) >= 5.5 and TownLife.hour_of(v) < 12.0:
			return


func _run() -> void:
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.get_slice("=", 1)
	var seen: Dictionary = {}
	var names: Array = []
	for c: Array in COUNTRIES:
		var tags: String = "abc".substr(names.size(), int(c[1]))
		if only != "" and not tags.contains(only):
			names.resize(names.size() + int(c[1]))
			continue
		D = TD.new(self, "town_every_house")
		var j: Dictionary = await D.boot("", int(c[0]), (TD.COUNTRY as Dictionary).merged(RULES))
		v = D.v
		var places: Array = []
		if bool(j.get("ok", false)):
			tl = ValleyLife.of(v).provider("townlife") as TownLife
			var orient := ValleyOrientation.of(v)
			if orient != null and orient.has_method(&"choose"):
				orient.choose("skip")   # the guided road's offer, set aside by its button
			var recs: Array = SettlementServices.design_of(v).settlement_recs.duplicate()
			recs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["buildings"] as Array).size() > (b["buildings"] as Array).size())
			for r: Dictionary in recs:
				if not seen.has(String(r["culture"])) and places.size() < int(c[1]):
					seen[String(r["culture"])] = true
					places.append(r)
			v.session.surfaces.credit_coin(v.local_slot, 4000)   # scaffolding: a purse for a hundred doors
		_gate("EH0", bool(j.get("knob:culture.count", false)) and places.size() == int(c[1]), "New Journey (seed %d) boots, with %d places of peoples not met yet" % [int(c[0]), int(c[1])],
			str(places.map(func(r: Dictionary) -> String: return "%s, a %s of the %s" % [r["name"], r.get("tier", ""), r["culture"]])))
		for i in places.size():
			if only == "" or only == tags[i]:
				await _town(tags[i], places[i])
			names.append(String((places[i] as Dictionary)["name"]))
		await D.finish()
		D = null
		await process_frame
	await _end()


## The door to go to now: of the open ones not used yet the one that shuts first (a bank keeps short hours, and a city's round takes
## the day), else one not seen yet; {} when he must wait.
func _next(bs: Array, tried: Dictionary, met: Dictionary) -> Dictionary:
	var best := {}
	var left := INF
	for b: Dictionary in bs:
		var bid := String(b["bid"])
		if tried.has(bid):
			continue
		if tl.is_open_now(v, b):
			var h := TownModel.hours_of(b, tl.crises_at(v, String(b["sid"])), tl.rhythm_at(v, String(b["sid"])))
			var till := fposmod(float(h.get("close", 24)) - TownLife.hour_of(v), 24.0)
			till = 24.0 if till <= 0.0 else till          # open round the clock
			if till < left:
				left = till
				best = b
		elif not met.has(bid) and best.is_empty():
			best = b
	return best


func _town(tag: String, rec: Dictionary) -> void:
	var bs: Array = []
	var town: Dictionary = {}
	for e: Dictionary in tl.towns(v):
		if String((e["town"] as Dictionary)["sid"]) == "s%d" % int(rec["settlement_id"]):
			bs = e["businesses"]
			town = e["town"]
	var nm := String(rec["name"])
	var left := dark(rec, bs)
	_gate("EH%s1" % tag, left.is_empty() and not bs.is_empty(), "%s, a %s of the %s: %d houses of a trade, none dark" % [nm, rec.get("tier", ""), rec["culture"], bs.size()], str(left))
	if tag == "a":
		var caught := bs.filter(func(x: Dictionary) -> bool: return dark(rec, bs.filter(func(y: Dictionary) -> bool: return y["bid"] != x["bid"])).size() == 1).size()
		_gate("EH5", caught >= bs.size() / 2, "planted: a business taken out of the plan leaves its house dark", "%d of %d; the rest share a house or stand at a market or a lodging" % [caught, bs.size()])
	var inn: Dictionary = {}
	for b: Dictionary in bs:
		if String(b["kind"]) == "inn" or (inn.is_empty() and String(b["kind"]) == "slum_lodging"):
			inn = b
	await _bed(inn)
	var until := TownLife.now_min(v) + 1440.0     # a day round: begun in the afternoon, it ends the next one, with a night in a bed
	var slept := TownLife.hour_of(v) < 12.0
	var met: Dictionary = {}
	var wrong: Array = []
	var did: Dictionary = {}
	var rests: Dictionary = {}                    # met on its rest day: the walk may end on the morning after
	var lap := 0
	while did.size() < bs.size() and lap < 80 and TownLife.now_min(v) < until:
		var tried: Dictionary = did.duplicate()   # once a round
		for _door in bs.size():
			var b := _next(bs, tried, met)
			if b.is_empty():
				break
			var bid := String(b["bid"])
			tried[bid] = true
			var why := await _open(b)
			if bool(TownModel.hours_of(b, tl.crises_at(v, String(b["sid"])), tl.rhythm_at(v, String(b["sid"]))).get("shut", false)):
				rests[bid] = true
			if not met.has(bid):
				met[bid] = true
				if why != "":
					wrong.append("%s (%s): %s" % [b["name"], b["kind"], why])
			if why == "" and tl.is_open_now(v, b):
				var what := await _do_one(b)
				if what != "":
					did[bid] = what
					print("  %5.2f h %s, %s (%s): %s" % [TownLife.hour_of(v), b["name"], b["keeper"], b["kind"], what])
				else:
					wrong.append("%s (%s): open, and nothing to do %s" % [b["name"], b["kind"], str(D.card_ids())])
					did[bid] = ""
			await _close()
		lap += 1
		if did.size() < bs.size() and not slept and ValleyOrientation.may_sleep(v):
			await _bed(inn)
			slept = TownLife.hour_of(v) < 12.0
			print("  %5.2f h after the night" % TownLife.hour_of(v))
		elif did.size() < bs.size():
			await D.frames(600)                 # the player idles about the square while the hour goes on
	_gate("EH%s2" % tag, wrong.is_empty() and met.size() == bs.size(), "%s: every one of %d doors has its keeper and its words" % [nm, met.size()], str(wrong))
	var done := did.values().filter(func(x: String) -> bool: return x != "").size()
	var shut: Array = []
	var unsaid: Array = []
	for b: Dictionary in bs:
		if did.has(String(b["bid"])):
			continue
		var h := TownModel.hours_of(b, tl.crises_at(v, String(b["sid"])), tl.rhythm_at(v, String(b["sid"])))
		shut.append("%s %02d-%02d%s" % [b["kind"], int(h.get("open", 0)), int(h.get("close", 24)), " rest day" if bool(h.get("shut", false)) or rests.has(String(b["bid"])) else ""])
		if rests.has(String(b["bid"])):
			continue
		if tl.is_open_now(v, b) or (int(h.get("open", 0)) < 20 and not bool(h.get("shut", false)) and int(h.get("open", 0)) != int(h.get("close", 0))):
			unsaid.append(String(b["name"]))
	_gate("EH%s3" % tag, done == did.size() and done >= (bs.size() * 3) / 4, "%s: one thing done at each of %d doors open that day" % [nm, done], "of %d" % bs.size())
	_gate("EH%s4" % tag, unsaid.is_empty(), "%s: what was not used was shut all day by its hours or the rest day" % nm, "%s; unexplained %s" % [str(shut), str(unsaid)])


func _end() -> void:
	print("TOWN EVERY HOUSE: %d/%d passed" % [checks - fails, checks])
	if D != null:
		await D.finish()
	quit(1 if fails > 0 else 0)
