extends SceneTree
## Cloud SK part presence: every presence effect key read at its consumer, without the valley (the consumers too slow
## to reach live in one test; the walked proof is test_sk_presence.gd). Per key: a book with one perk carrying the key
## moves the consumer's number; the same book with the other side of that tier (the planted fault) and a book with no
## perk leave it at the default.
##   PRES20 every key the three skill files register is used by a perk and has a measure here
##   PRES21 charm (DialogueService.sk_fx/attitude strikes, ValleyFamily.court_perk_bonus)
##   PRES22 leadership (WarBand.cap_for, wage_for_kind, hire_cost, morale_shock, a routed band's rally by any order)
##   PRES23 trade (ValleySurfaces.buy_price_for/sell_price_for, StationCraft.sales_cap_for/glut_seen)
##   PRES24 the one purse holds: with every trade perk stacked, no good sells for as much as the same slot buys it
##   PRES25 bounds: every key stays inside its registry [min, max] with every presence perk chosen
##   PRES26 a buy through the stall's command bus charges the slot's perk price out of the one purse
##
## Run: godot --headless --path game --script res://tests/sk/test_sk_presence_keys.gd

const SKILLS: Array[String] = ["charm", "leadership", "trade"]
const SLOT := 0

var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("SK presence keys: %d/%d checks passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## A book whose slot has every presence skill at 250 (all tiers open) and only `perk_id` chosen ("" for none).
func _book(perk_id: String) -> SkillBook:
	var b := SkillBook.new()
	b.load_data()
	b.register_slot(SLOT)
	b.seed_slot(SLOT, {"levels": {"charm": 250, "leadership": 250, "trade": 250}})
	if perk_id != "":
		var p: Dictionary = b.perks[perk_id]
		b.choose(SLOT, String(p["skill"]), int(p["tier"]), perk_id)
	return b


func _other(b: SkillBook, perk_id: String) -> String:
	var p: Dictionary = b.perks[perk_id]
	var pr := b.pair(String(p["skill"]), int(p["tier"]))
	return String(pr[1]) if String(pr[0]) == perk_id else String(pr[0])


## The first perk carrying `key` (and the scope it carries it at).
func _carrier(b: SkillBook, key: String) -> Dictionary:
	for s: String in SKILLS:
		for t in range(1, b.tier_count() + 1):
			for pid: String in b.pair(s, t):
				for e: Dictionary in (b.perks[pid] as Dictionary).get("effects", []):
					if String(e["key"]) == key:
						return {"perk": pid, "scope": String(e.get("scope", "self")), "value": float(e["value"])}
	return {}


func _fake_store() -> Object:
	var gs := GDScript.new()
	gs.source_code = "extends RefCounted\nfunc slot_of(_p: int) -> int:\n\treturn 0\nfunc knob(_k: String, d: Variant = null) -> Variant:\n\treturn d\n"
	gs.reload()
	return gs.new()


## The consumer's live number for `key` with book `b` (each measure calls the function in the consumer file).
func _measure(key: String, b: SkillBook) -> float:
	match key:
		"charm.persuade_add", "charm.threaten_add", "charm.patience_add", "charm.opinion_mult":
			var svc := DialogueService.new(_fake_store())
			svc.skill_book = b
			var ident := 1.0 if key == "charm.opinion_mult" else 0.0
			return svc.sk_fx(42, key, ident)
		"charm.court_add":
			return float(ValleyFamily.court_perk_bonus(b, SLOT))
		"leadership.band_cap_add":
			var wb := _band(b)
			return float(wb.cap_for(SLOT))
		"leadership.wage_mult":
			return float(_band(b).wage_for_kind(WarBandData.retainer_kind("yard_sword"), SLOT))
		"leadership.hire_mult":
			return float(_band(b).hire_cost(SLOT, WarBandData.retainer_kind("yard_sword")))
		"leadership.shock_mult":
			var wb2 := _band(b)
			var m0 := wb2.morale_milli(SLOT)
			wb2.morale_shock(SLOT, "ally_downed")
			return float(m0 - wb2.morale_milli(SLOT))
		"leadership.rally_any":
			var wb3 := _band(b)
			wb3.submit(SLOT, &"warband_hire", {"kind": "yard_sword"})
			wb3._set_morale(SLOT, 0)
			var rec := wb3.submit(SLOT, &"warband_order", {"order": "hold", "at": Vector3.ZERO, "yaw": 0.0, "now": 100.0})
			return 1.0 if bool(rec.get("rallied", false)) else 0.0
		"trade.buy_mult":
			var sf := ValleySurfaces.new()
			sf.skill_book = b
			return float(sf.buy_price_for(SLOT, &"tools_weapons"))
		"trade.sell_mult":
			var sf2 := ValleySurfaces.new()
			sf2.skill_book = b
			return float(sf2.sell_price_for(SLOT, &"tools_weapons"))
		"trade.station_sales_add":
			return float(StationCraft.sales_cap_for(b, SLOT))
		"trade.glut_mult":
			return StationCraft.glut_factor(StationCraft.glut_seen(b, SLOT, 4))
	return NAN


func _band(b: SkillBook) -> WarBand:
	var wb := WarBand.new(7)
	wb.skill_book = b
	wb.slot_cap_fn = func(_s: int) -> int: return 6
	wb.purse_coin_fn = func(_s: int) -> int: return 100000
	wb.purse_debit_fn = func(_s: int, _cp: int) -> bool: return true
	wb.ensure_slot(SLOT)
	return wb


func _run() -> void:
	var b0 := _book("")
	var keys: Array[String] = []
	for k: Variant in b0.effect_keys:
		# (the acts, `.act_` keys, move no number: proven by what they do in test_sk_acts_rules.gd)
		if String(k).get_slice(".", 0) in SKILLS and not String(k).contains(".act_"):
			keys.append(String(k))
	keys.sort()
	var missing: Array = []
	for k: String in keys:
		if _carrier(b0, k).is_empty() or is_nan(_measure(k, b0)):
			missing.append(k)
	_gate("PRES20", keys.size() >= 12 and missing.is_empty(), "every presence key is carried by a perk and measured at its consumer",
		"%d keys, missing %s" % [keys.size(), str(missing)])

	var by_skill := {"charm": "PRES21", "leadership": "PRES22", "trade": "PRES23"}
	for s: String in SKILLS:
		var ok := true
		var detail: Array = []
		for k: String in keys:
			if k.get_slice(".", 0) != s:
				continue
			var c := _carrier(b0, k)
			var pid := String(c["perk"])
			var none := _measure(k, _book(""))
			var with := _measure(k, _book(pid))
			var other := _measure(k, _book(_other(b0, pid)))
			var good := not is_equal_approx(with, none) and is_equal_approx(other, none)
			ok = ok and good
			detail.append("%s %s: none %.3f, %s %.3f, other %.3f%s" % [k, pid, none, pid, with, other, "" if good else " <-- FAIL"])
		_gate(String(by_skill[s]), ok, "%s: each key's perk moves its consumer; the other side and no perk do not" % s, "; ".join(PackedStringArray(detail)))

	# PRES23 also: a real buy and sell through the bus charge and pay the slot's perk price (the one purse moves by it).
	var sf := ValleySurfaces.new()
	sf.join_player(SLOT, 1001, 1000)
	var bk := _book("trade_1a")
	sf.skill_book = bk
	var have := sf.has_player(SLOT)
	var paid := -1
	var want := sf.buy_price_for(SLOT, &"tools_weapons")
	if have:
		var c0 := sf.coin_of(SLOT)
		var why := sf.submit(SLOT, &"buy", {"good": &"tools_weapons", "qty": 1})
		var n := sf.flush()
		if why != "" or n == 0:
			print("  buy: submit '%s', flushed %d, log %s" % [why, n, str(sf.command_log.slice(-1))])
		paid = c0 - sf.coin_of(SLOT)
	_gate("PRES26", have and paid == want and want < sf.buy_price(&"tools_weapons") and sf.last_trade_cp == want,
		"a buy through the bus charges the slot's perk price (one purse)", "have %s paid %d want %d board %d last %d" % [have, paid, want, sf.buy_price(&"tools_weapons"), sf.last_trade_cp])

	# PRES24 / PRES25: every presence perk at once.
	var all := _book("")
	for s: String in SKILLS:
		for t in range(1, all.tier_count() + 1):
			var pr := all.pair(s, t)
			# both sides cannot be held; take side b where it carries sell, else a: the worst case for the purse is
			# the strongest buy and the strongest sell, so stack them across tiers.
			var pick := String(pr[0])
			for e: Dictionary in (all.perks[String(pr[1])] as Dictionary).get("effects", []):
				if String(e["key"]) == "trade.sell_mult":
					pick = String(pr[1])
			all.choose(SLOT, s, t, pick)
	var sf3 := ValleySurfaces.new()
	sf3.skill_book = all
	var loops: Array = []
	for g: StringName in ValleySurfaces.BASE_PRICES:
		for mbp: int in [ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.BP, ValleySurfaces.MAX_PRICE_MULT_BP]:
			sf3.market.price_mult_bp[g] = mbp
			if sf3.sell_price_for(SLOT, g) >= sf3.buy_price_for(SLOT, g) and sf3.buy_price_for(SLOT, g) > 1:
				loops.append("%s@%d" % [g, mbp])
	_gate("PRES24", loops.is_empty() and all.fx(SLOT, "trade.sell_mult") > 1.0 and all.fx(SLOT, "trade.buy_mult") < 1.0,
		"the one purse holds: stacked buy and sell perks never let a good sell for what the slot pays", "loops %s buy %.2f sell %.2f" % [str(loops), all.fx(SLOT, "trade.buy_mult"), all.fx(SLOT, "trade.sell_mult")])
	var out_of: Array = []
	for k: String in keys:
		var reg: Dictionary = all.effect_keys[k]
		for sc: String in ["self", "party", "band", "town"]:
			var v := all.fx(SLOT, k, sc)
			if v < float(reg["min"]) - 1e-9 or v > float(reg["max"]) + 1e-9:
				out_of.append("%s@%s=%.3f" % [k, sc, v])
	_gate("PRES25", out_of.is_empty(), "every presence key stays inside its bounds with every perk stacked", str(out_of))
