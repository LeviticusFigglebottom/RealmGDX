extends SceneTree
## Cloud CT: the town-life model without a world (docs/cloud/ct/TOWN_LIFE.md). The catalogue validates; a town's
## businesses are planned with names, keepers and staff; hours, crises, stock, the restock loop, prices inside the
## band, friendship, acts and their seeded outcomes; the per-slot save round-trips. Planted faults: a kind with an
## unknown effect, a corrupt saved section, an act already done today.
##
## Run: godot --headless --path game --script res://world/townlife/tests/test_town_model.gd

var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("test_town_model: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _village(wealth := 1, culture := "", family := "") -> Dictionary:
	return {"sid": "t1", "entity": 41, "name": "Testford", "tier": "village", "wealth": wealth, "culture": culture, "family": family,
		"trades": ["grain"], "facts": {}, "buildings": [{"id": "b1", "type": "shop_house", "pos": Vector3(10, 0, 0)}],
		"places": [{"kind": "general_shop", "pos": Vector3(1, 0, 2)}]}


func _run() -> void:
	var found := TownCatalog.validate()
	_gate("TM1", found.is_empty() and TownCatalog.kind_ids().size() >= 1, "the theme's catalogue validates clean", "%d kinds; %s" % [TownCatalog.kind_ids().size(), str(found)])
	# ---- planted fault: an unknown effect key
	var bad := (TownCatalog.kind("general_shop") as Dictionary).duplicate(true)
	(bad["acts"] as Array).append({"id": "fly", "label": "Fly", "effects": [{"teleport": 1}]})
	var f2 := TownCatalog.validate(TownCatalog.top(), {"general_shop": bad})
	_gate("TM2", f2.size() == 1 and f2[0].begins_with("C04"), "a planted unknown effect is caught (C04)", str(f2))
	# ---- a town's businesses
	var seed := 11
	var bs := TownModel.plan_town(seed, _village())
	var b: Dictionary = bs[0] if not bs.is_empty() else {}
	_gate("TM3", bs.size() >= 1 and String(b.get("kind", "")) == "general_shop" and String(b.get("name", "")) != "" and String(b.get("keeper", "")) != ""
		and not (b.get("staff", []) as Array).is_empty() and (b["pos"] as Vector3).is_equal_approx(Vector3(1, 0, 2)),
		"a village's general shop has a name, a keeper and staff at its place", "%s kept by %s, staff %d" % [String(b.get("name", "")), String(b.get("keeper", "")), (b.get("staff", []) as Array).size()])
	var bs2 := TownModel.plan_town(seed, _village())
	var other := _village()
	other["sid"] = "t2"
	other["entity"] = 977
	var bs3 := TownModel.plan_town(seed, other)
	_gate("TM4", str(bs) == str(bs2) and (String((bs3[0] as Dictionary)["keeper"]) != String(b["keeper"]) or String((bs3[0] as Dictionary)["name"]) != String(b["name"])),
		"the plan is stable for a seed and differs between towns", "%s / %s" % [String(b["keeper"]), String((bs3[0] as Dictionary)["keeper"])])
	# ---- hours and crises
	_gate("TM5", TownModel.is_open(b, 10.0) and not TownModel.is_open(b, 20.0) and not TownModel.is_open(b, 6.5) and TownModel.is_open(b, 7.0),
		"open 07:00-18:00, shut at night")
	_gate("TM6", not TownModel.is_open(b, 9.0, ["plague"]) and TownModel.is_open(b, 11.0, ["plague"]), "a plague cuts the hours to the middle of the day")
	var night := {"kind": "general_shop", "bid": "x"}
	var over := TownModel.is_open(night, 23.0, [], {"hours": {"general_shop": {"open": 20, "close": 4}}}) and TownModel.is_open(night, 2.0, [], {"hours": {"general_shop": {"open": 20, "close": 4}}}) \
		and not TownModel.is_open(night, 12.0, [], {"hours": {"general_shop": {"open": 20, "close": 4}}})
	_gate("TM7", over, "hours past midnight (a rhythm override 20:00-04:00)")
	# ---- stock, the loop back, crises
	var mean := TownModel.stock_mean(seed, b)
	var st := TownModel.fresh_state(seed, b, 5)
	_gate("TM8", not mean.is_empty() and str(st["stock"]) == str(mean) and str(TownModel.stock_mean(seed, b)) == str(mean), "shelves start at a stable mean", str(mean))
	var sk: Dictionary = st["stock"]
	var first := String(mean.keys()[0])
	sk[first] = 0
	TownModel.restock(seed, b, st, 6)
	var one := int(sk[first])
	TownModel.restock(seed, b, st, 12)
	_gate("TM9", one > 0 and one < int(mean[first]) and int(sk[first]) == int(mean[first]), "a bought-out shelf refills toward its mean day by day (%d after a day, %d after a week of %d)" % [one, int(sk[first]), int(mean[first])])
	var siege_mean := TownModel.stock_mean(seed, b, ["siege"])
	var tot := 0
	var tot_s := 0
	for k: String in mean.keys():
		tot += int(mean[k])
		tot_s += int(siege_mean.get(k, 0))
	_gate("TM10", tot_s < tot, "a siege lowers the shelves' mean (%d -> %d)" % [tot, tot_s])
	var famine_rows := TownModel.rows_of(b, ["famine"]).map(func(r: Dictionary) -> String: return String(r["id"]))
	_gate("TM11", famine_rows.size() < TownModel.rows_of(b).size(), "a famine takes rows off the shelf", str(famine_rows))
	# ---- prices
	var row: Dictionary = TownModel.rows_of(b)[0]
	for r_v: Variant in TownModel.rows_of(b):
		if int((r_v as Dictionary)["price"]) > int(row["price"]):
			row = r_v
	var p0 := TownModel.price_of(b, row)
	var rich := b.duplicate()
	rich["wealth"] = 3
	var poor := b.duplicate()
	poor["wealth"] = 0
	var p_siege := TownModel.price_of(b, row, ["siege"])
	var p_friend := TownModel.price_of(b, row, [], 40)
	var p_hag := TownModel.price_of(b, row, [], 0, ["haggled"])
	var band: Array = TownCatalog.top()["price_band"]
	var p_all := TownModel.price_of(b, row, ["siege", "famine", "war", "plague"])
	_gate("TM12", p_siege > p0 and p_friend < p0 and p_hag < p0 and TownModel.price_of(rich, row) > p0 and TownModel.price_of(poor, row) > p0
		and p_all <= roundi(float(int(row["price"])) * float(band[1])),
		"prices: siege dearer, friends and a haggle cheaper, rich and poor towns dearer, never past the band", "%d siege %d friend %d haggle %d all-crises %d" % [p0, p_siege, p_friend, p_hag, p_all])
	var cu := b.duplicate()
	cu["family"] = "norse"
	var cu_rows := TownModel.rows_of(cu).map(func(r: Dictionary) -> String: return String(r["id"]))
	_gate("TM13", cu_rows.size() > TownModel.rows_of(b).size() and TownModel.greeting(cu, [], 0) != TownModel.greeting(b, [], 0),
		"a norse town's shop stocks and talks differently", str(cu_rows))
	_gate("TM14", TownModel.greeting(b, ["siege"], 0) != TownModel.greeting(b, [], 0) and TownModel.greeting(b, ["siege"], 0) != "", "a siege changes the keeper's words")
	# ---- acts
	var ctx := {"open": true, "friend": 0, "rank": 0, "day": 5, "done": {}, "money": 100}
	var acts := TownModel.acts_for(b, ctx).map(func(e: Dictionary) -> String: return String((e["act"] as Dictionary)["id"]))
	var ctx2 := ctx.duplicate()
	ctx2["friend"] = 60
	ctx2["rank"] = 3
	var acts2 := TownModel.acts_for(b, ctx2).map(func(e: Dictionary) -> String: return String((e["act"] as Dictionary)["id"]))
	_gate("TM15", acts.has("haggle") and acts.has("lift") and not acts.has("levy") and not acts.has("credit") and acts2.has("levy") and acts2.has("credit"),
		"acts: the fun ones and the thief's for anyone; the lord's at rank 3, the friend's at friendship 50", "%s / %s" % [str(acts), str(acts2)])
	var ctx3 := ctx.duplicate()
	ctx3["done"] = {"haggle": 5}
	var h_en := true
	for e: Dictionary in TownModel.acts_for(b, ctx3):
		if String((e["act"] as Dictionary)["id"]) == "haggle":
			h_en = bool(e["enabled"])
	_gate("TM16", not h_en, "planted: an act already done today is not offered again")
	# an act with `crises` is offered only while one of them is on (the first kind in the catalogue that has one)
	var cb: Dictionary = {}
	var cid := ""
	var cwant := ""
	for kid: String in TownCatalog.kind_ids():
		for a_v: Variant in (TownCatalog.kind(kid).get("acts", []) as Array):
			if cid == "" and (a_v as Dictionary).get("crises", null) is Array:
				cb = {"bid": "t:" + kid, "kind": kid, "sid": "t", "index": 0, "wealth": 1}
				cid = String((a_v as Dictionary)["id"])
				cwant = String(((a_v as Dictionary)["crises"] as Array)[0])
	var ids_of := func(c: Dictionary) -> Array: return TownModel.acts_for(cb, c).map(func(e: Dictionary) -> String: return String((e["act"] as Dictionary)["id"]))
	var c_on := ctx.duplicate()
	c_on["crises"] = [cwant]
	var c_other := ctx.duplicate()
	c_other["crises"] = ["dragons"]
	_gate("TM16b", cid != "" and (ids_of.call(c_on) as Array).has(cid) and not (ids_of.call(ctx) as Array).has(cid) and not (ids_of.call(c_other) as Array).has(cid),
		"a crisis act (%s) is offered while its crisis (%s) is on, and not otherwise" % [cid, cwant])
	var haggle: Dictionary = TownModel.act_by_id(b, "haggle")["act"]
	var wins := 0
	var same := true
	for i in 60:
		var r := TownModel.resolve(b, haggle, {"seed": seed, "slot": 0, "serial": i, "friend": 0})
		var r2 := TownModel.resolve(b, haggle, {"seed": seed, "slot": 0, "serial": i, "friend": 0})
		if str(r) != str(r2):
			same = false
		if r["won"] == true:
			wins += 1
	var fwins := 0
	for i in 60:
		if TownModel.resolve(b, haggle, {"seed": seed, "slot": 0, "serial": i, "friend": 60})["won"] == true:
			fwins += 1
	_gate("TM17", same and wins > 10 and wins < 50 and fwins > wins, "a haggle is won sometimes, the same for a serial, and more often by friends (%d / %d of 60)" % [wins, fwins])
	# ---- save
	var log := TownLifeLog.new()
	log.set_biz(0, String(b["bid"]), st)
	log.add_buff(0, "haggled", "A bargain", 900.0)
	log.add_fame(0, "t1", 4)
	log.add_bag(0, "rope", 1)
	log.part(0, "arena")["champion"] = "x"
	var d: Variant = JSON.parse_string(JSON.stringify(log.to_dict(0)))
	var log2 := TownLifeLog.new()
	var res: Dictionary = log2.from_dict(0, d)
	_gate("TM18", bool(res.get("ok", false)) and RealmRng.canonical_json(log2.to_dict(0)) == RealmRng.canonical_json(log.to_dict(0)) and log2.buffs_at(0, 100.0) == ["haggled"] and log2.buffs_at(0, 1000.0).is_empty(),
		"the per-slot save round-trips through JSON; buffs end on time", String(res.get("error", "")))
	var corrupt := (d as Dictionary).duplicate(true)
	corrupt["biz"] = []
	_gate("TM19", not bool(log2.from_dict(0, corrupt).get("ok", true)), "planted: a corrupt saved section is refused")
	# ---- a house raised for a trade is kept by it (generated towns), whatever the draw or the trade says
	var bt := {"sid": "bt", "entity": 1, "name": "Brewton", "tier": "town", "wealth": 1, "culture": "", "family": "", "trades": ["fish"], "facts": {},
		"own_people": true, "buildings": [{"id": "x", "type": "brewery", "pos": Vector3.ZERO, "district": "", "role": "work"}]}
	var bt_no := bt.duplicate(true)
	bt_no["buildings"] = []
	var held := 0
	var bare := 0
	for e2 in 40:
		bt["entity"] = e2
		bt_no["entity"] = e2
		held += int(TownModel.may_have(seed, bt, "brewery"))
		bare += int(TownModel.may_have(seed, bt_no, "brewery"))
	_gate("TM20", held == 40 and bare == 0, "a brewery the planner raised always has its brewer; planted: the same towns without the house do not (%d, %d of 40)" % [held, bare])
	# ---- how long an act takes: its own minutes, a night's work until its hour, a bed and a part's page nothing of their own
	var watch_w := {"id": "w", "from_hour": 18, "until_hour": 6}
	_gate("TM30", TownModel.minutes_of({"id": "j", "minutes": 60}, 600) == 60 and TownModel.minutes_of(watch_w, 22 * 60) == 480 and TownModel.minutes_of(watch_w, 120) == 240
		and TownModel.minutes_of({"id": "b", "minutes": 30, "effects": [{"sleep": true}]}, 0) == 0 and TownModel.minutes_of({"id": "p", "handler": "arena"}, 0) == 0
		and TownModel.minutes_of({"id": "q"}, 0) == int(TownCatalog.top()["act_minutes"]) and int(TownCatalog.top()["act_minutes"]) > 0, "an act takes the time it names; one that names none, the short default")
	_gate("TM31", TownModel.in_its_hours(watch_w, 18 * 60) and TownModel.in_its_hours(watch_w, 5 * 60 + 59) and not TownModel.in_its_hours(watch_w, 6 * 60) and not TownModel.in_its_hours(watch_w, 12 * 60)
		and TownModel.in_its_hours({"id": "j"}, 720), "a night's work begins from dusk to dawn only")
	var gt := {"kind": "guard_tower", "bid": "x", "sid": "x"}
	var by_day := TownModel.acts_for(gt, {"open": true, "day": 1, "done": {}, "money": 99, "minute": 720}).filter(func(e: Dictionary) -> bool: return String(e["act"]["id"]) == "night_watch")
	var by_night := TownModel.acts_for(gt, {"open": true, "day": 1, "done": {}, "money": 99, "minute": 1200}).filter(func(e: Dictionary) -> bool: return String(e["act"]["id"]) == "night_watch")
	_gate("TM32", String(by_day[0]["why"]) == "night" and bool(by_night[0]["enabled"]), "the night watch is not on offer at noon, and is at eight in the evening")
	_gate("TM33", TownModel.takes_words({"minutes": 60}) == "Takes an hour." and TownModel.takes_words({"minutes": 180}) == "Takes 3 hours." and TownModel.takes_words(watch_w) == "Lasts until 06:00."
		and TownModel.takes_words({"minutes": 10}) == "", "its button says how long", TownModel.takes_words({"minutes": 45}))
	var twice: Array = []
	for kid_l: String in TownCatalog.kind_ids():
		for a_l: Dictionary in (TownCatalog.kind(kid_l).get("acts", []) as Array):
			var btn := TownModel.priced(String(a_l["label"]), int(a_l.get("cost", 0)))
			if int(a_l.get("cost", 0)) > 0 and (not btn.contains(str(int(a_l["cost"]))) or btn.count(" coppers)") > 1):
				twice.append(btn)
	_gate("TM34", twice.is_empty() and TownModel.priced("Throw", 3) == "Throw (3 coppers)" and TownModel.priced("Throw (3 copper a go)", 3) == "Throw (3 copper a go)"
		and TownModel.priced("Throw (13 at a time)", 3) == "Throw (13 at a time) (3 coppers)", "every button says its price, once", str(twice))
	# ---- a barred door leaves a thief the shutter, by night, once; never the theft of its open hours (QA AUDIT_6)
	var hands: Array = []
	var shutters := 0
	for kid_t: String in TownCatalog.kind_ids():
		var bz := {"kind": kid_t, "bid": "x", "sid": "x"}
		var at := func(ctx: Dictionary) -> Array:
			return TownModel.acts_for(bz, {"day": 1, "done": {}, "money": 99, "minute": 1380}.merged(ctx, true)).filter(func(e: Dictionary) -> bool: return String(e["role"]) == "thief")
		var shut_k: Array = at.call({"open": false})
		for e_t: Dictionary in shut_k:
			if bool((e_t["act"] as Dictionary).get("open_only", true)):
				hands.append(kid_t)
		var breaks := shut_k.any(func(e: Dictionary) -> bool: return String(e["act"]["id"]) == "break_in" and bool(e["enabled"]))
		shutters += int(breaks)
		var never: bool = (at.call({"open": true}) as Array).any(func(e: Dictionary) -> bool: return String(e["act"]["id"]) == "break_in")
		for how: Dictionary in [{"minute": 720}, {"watched": true}, {"own": true}]:
			never = never or (at.call({"open": false}.merged(how)) as Array).any(func(e: Dictionary) -> bool: return String(e["act"]["id"]) == "break_in" and bool(e["enabled"]))
		if never:
			hands.append(kid_t + " (break-in)")
	_gate("TM35", hands.is_empty() and shutters >= 30, "a barred shop offers no hand in the till; %d kinds have a shutter to force by night, not at noon, not twice, not one's own" % shutters, str(hands))
	# ---- no workplace of a generated town stands dark, past the tier's cap too; a second house of a trade is a second business
	var dk := {"sid": "dk", "entity": 3, "name": "Darkwell", "tier": "village", "wealth": 1, "culture": "", "family": "", "trades": ["grain"], "facts": {},
		"own_people": true, "buildings": []}
	var i_b := 0
	for ty: String in ["inn", "smithy", "bakery", "temple", "temple", "temple", "watermill", "sawmill", "pottery", "tannery", "churchyard", "cooperage", "warehouse", "posting_house", "tavern", "lockup"]:
		(dk["buildings"] as Array).append({"id": "h%d" % i_b, "type": ty, "pos": Vector3(float(i_b) * 10.0, 0, 0), "district": "", "role": "work"})
		i_b += 1
	(dk["buildings"] as Array).append({"id": "g", "type": "gibbet", "pos": Vector3(500, 0, 0), "district": "", "role": "work"})
	var dkb := TownModel.plan_town(seed, dk)
	var cap_v := int(((TownCatalog.top()["tiers"] as Dictionary)["kinds_max"] as Array)[TownCatalog.tier_index("village")])     # 8, and 11 since batch 9's duties
	var at: Dictionary = {}
	var names_d: Dictionary = {}
	var bids_d: Dictionary = {}
	for b_d: Dictionary in dkb:
		at[String(b_d["building_id"])] = String(b_d["kind"])
		names_d[String(b_d["name"])] = true
		bids_d[String(b_d["bid"])] = true
	var dark: Array = (dk["buildings"] as Array).filter(func(b_x: Dictionary) -> bool: return not at.has(String(b_x["id"]))).map(func(b_x: Dictionary) -> String: return String(b_x["type"]))
	var temples := dkb.filter(func(b_x: Dictionary) -> bool: return String(b_x["kind"]) == "temple").size()
	_gate("TM21", dark == ["gibbet"] and temples == 3 and names_d.size() == dkb.size() and bids_d.size() == dkb.size() and dkb.size() > cap_v,
		"a village of 16 workhouses keeps them all (its cap is %d), three temples as three; only the gibbet has no keeper" % cap_v, "dark %s, temples %d, %d businesses, %d names" % [str(dark), temples, dkb.size(), names_d.size()])
	dk["own_people"] = false
	_gate("TM21p", TownModel.plan_town(seed, dk).size() <= cap_v, "planted: without the rule the same village stops at its cap", "%d" % TownModel.plan_town(seed, dk).size())
	# ---- a trade that lives only in its own house takes no place from one that needs a shop front (the bathhouse, the arena)
	var fc := {"sid": "fc", "entity": 5, "name": "Fullcity", "tier": "city", "wealth": 2, "culture": "", "family": "", "trades": ["grain", "timber"], "facts": {},
		"own_people": true, "buildings": []}
	for i_f in 60:
		(fc["buildings"] as Array).append({"id": "s%d" % i_f, "type": "townhouse", "pos": Vector3(float(i_f) * 10.0, 0, 0), "district": "", "role": "home"})
	var before := TownModel.plan_town(seed, fc).map(func(b_x: Dictionary) -> String: return String(b_x["kind"]))
	for ty: String in ["cooperage", "goldsmith", "glassworks", "sawmill", "charcoal_camp", "pottery"]:
		(fc["buildings"] as Array).append({"id": "w_" + ty, "type": ty, "pos": Vector3(0, 0, 500), "district": "", "role": "work"})
	var after := TownModel.plan_town(seed, fc).map(func(b_x: Dictionary) -> String: return String(b_x["kind"]))
	var gone := before.filter(func(k_x: String) -> bool: return not after.has(k_x))
	_gate("TM22", gone.is_empty() and after.size() == before.size() + 6 and before.size() >= 20,
		"six house trades more in a full city push nobody out (%d kinds, then %d)" % [before.size(), after.size()], str(gone))
