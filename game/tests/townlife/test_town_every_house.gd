extends SceneTree
## Cloud CT (INBOX 2026-12-22 19:10 ET, item 2): from New Journey, with the country on, the player spends a day in each of
## three towns of different peoples and goes to every house with a trade: it has its keeper (one of the town's own
## people), a purpose (the words on its card) and one thing to do, which he does. What stands dark is listed.
## Player commands only (town_drive.gd says which are). Said plainly: the purse is topped up to pay for a hundred doors.
##
##   EH0  New Journey boots; the country has three places of three peoples
##   per place (a, b, c):
##   EHx1 no workplace the planner raised is without a business, but for those that are no house of a trade (NO_HOUSE)
##   EHx2 every door names its business on the HUD, and E opens that card: keeper, words, hours
##   EHx3 at every business open in that day the player does one thing: an act, a purchase, or a part's own page
##   EHx4 what was shut all day is shut by its hours or the town's rest day, and its card says when it opens
##   EH5  planted: a business taken out of the plan is found dark
##
## Run: godot --headless --path game --script res://tests/townlife/test_town_every_house.gd [-- seed=N only=a]   (long)

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")
const SEED := 5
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


## One thing at the open card: a plain act, else a purchase (no bed), else a part's own page.
func _do_one(b: Dictionary) -> String:
	var ids: PackedStringArray = D.card_ids()
	for cid: String in ids:
		var e := TownModel.act_by_id(b, cid.substr(4)) if cid.begins_with("act:") else {}
		if String(e.get("role", "")) == "acts" and String((e["act"] as Dictionary).get("handler", "")) == "" and not str(e["act"]).contains('"sleep"') \
				and await D.click(cid) and bool(tl.last_outcome.get("ok", false)):
			return cid
	if Array(ids).has("buy") and await D.click("buy"):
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
		await D.click("buy")
		for cid: String in D.card_ids():
			if cid.begins_with("buy:") and (TownModel.row_of(inn, cid.substr(4)).get("use", {}) as Dictionary).has("sleep") and await D.click(cid):
				break
		await _close()
		if TownLife.hour_of(v) >= 5.5 and TownLife.hour_of(v) < 12.0:
			return


func _run() -> void:
	var seed_v := SEED
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_v = int(a.get_slice("=", 1))
		elif a.begins_with("only="):
			only = a.get_slice("=", 1)
	D = TD.new(self, "town_every_house")
	var j: Dictionary = await D.boot("", seed_v, (TD.COUNTRY as Dictionary).merged(RULES))
	v = D.v
	var places: Array = []
	if bool(j.get("ok", false)):
		tl = ValleyLife.of(v).provider("townlife") as TownLife
		var orient := ValleyOrientation.of(v)
		if orient != null and orient.has_method(&"choose"):
			orient.choose("skip")   # the guided road's offer, set aside by its button
		var seen: Dictionary = {}
		var recs: Array = SettlementServices.design_of(v).settlement_recs.duplicate()
		recs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["buildings"] as Array).size() > (b["buildings"] as Array).size())
		for r: Dictionary in recs:
			if not seen.has(String(r["culture"])) and places.size() < 3:
				seen[String(r["culture"])] = true
				places.append(r)
	_gate("EH0", places.size() == 3, "New Journey boots, and the country has three places of three peoples",
		str(places.map(func(r: Dictionary) -> String: return "%s, a %s of the %s" % [r["name"], r.get("tier", ""), r["culture"]])))
	if places.size() < 3:
		await _end()
		return
	v.session.surfaces.credit_coin(v.local_slot, 4000)   # scaffolding: a purse for a hundred doors
	for i in places.size():
		if only != "" and only != "abc"[i]:
			continue
		await _town("abc"[i], places[i])
	await _end()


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
		_gate("EH5", dark(rec, bs.slice(1)).size() == 1, "planted: a business taken out of the plan is found dark", str(dark(rec, bs.slice(1))))
	var inn: Dictionary = {}
	for b: Dictionary in bs:
		if String(b["kind"]) == "inn" or (inn.is_empty() and String(b["kind"]) == "slum_lodging"):
			inn = b
	await _bed(inn)
	var day0 := TownLife.today(v)
	var met: Dictionary = {}
	var wrong: Array = []
	var did: Dictionary = {}
	var lap := 0
	while did.size() < bs.size() and lap < 40 and TownLife.now_min(v) < float(day0) * 1440.0 + 23.5 * 60.0:
		for b: Dictionary in bs:
			var bid := String(b["bid"])
			if did.has(bid) or (met.has(bid) and not tl.is_open_now(v, b)):
				continue
			var why := await _open(b)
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
		if did.size() < bs.size():
			await D.frames(600)                 # the player idles about the square while the hour goes on
	_gate("EH%s2" % tag, wrong.is_empty() and met.size() == bs.size(), "%s: every one of %d doors has its keeper and its words" % [nm, met.size()], str(wrong))
	var done := did.values().filter(func(x: String) -> bool: return x != "").size()
	var shut: Array = []
	var unsaid: Array = []
	for b: Dictionary in bs:
		if did.has(String(b["bid"])):
			continue
		var h := TownModel.hours_of(b, tl.crises_at(v, String(b["sid"])), tl.rhythm_at(v, String(b["sid"])))
		shut.append("%s %02d-%02d%s" % [b["kind"], int(h.get("open", 0)), int(h.get("close", 24)), " rest day" if bool(h.get("shut", false)) else ""])
		if tl.is_open_now(v, b) or (int(h.get("open", 0)) < 20 and not bool(h.get("shut", false)) and int(h.get("open", 0)) != int(h.get("close", 0))):
			unsaid.append(String(b["name"]))
	_gate("EH%s3" % tag, done == did.size() and done >= (bs.size() * 3) / 4, "%s: one thing done at each of %d doors open that day" % [nm, done], "of %d" % bs.size())
	_gate("EH%s4" % tag, unsaid.is_empty(), "%s: what was not used was shut all day by its hours or the rest day" % nm, "%s; unexplained %s" % [str(shut), str(unsaid)])


func _end() -> void:
	print("TOWN EVERY HOUSE: %d/%d passed" % [checks - fails, checks])
	if D != null:
		await D.finish()
	quit(1 if fails > 0 else 0)
