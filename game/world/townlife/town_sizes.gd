class_name TownSizes
extends RefCounted
## Cloud CT: towns by size (docs/cloud/ct/TOWN_LIFE.md). Pure: a settlement record (SettlementPlanner's: tier,
## wealth, trade, culture, biome, fit, districts, walls, buildings) and the Chronicle's row for it (prosperity, unrest,
## at_war, founding_reason, plan) in, a TownModel town record out, with the facts a kind's `needs.facts` asks about
## (coast, river, temple, garrison, walls, at_war, prosperous...) answered by the world, so `TownModel.may_have`'s
## reasons are the Chronicle's. Every type, district and threshold is the theme's `towns/sizes.json`.
##
## `synth` builds plausible settlement records of a tier for tests (the building types settlements.json gives such a
## place); `why_not` says why a town has no kind of business. RNG: RealmRng STREAM_TWN_LIFE, keys 0x7300.. (this
## file's namespace).

const _ThemeData = preload("res://themes/theme_data.gd")
const DATA_SUB := "towns/sizes.json"
const SALT_SYNTH := 0x7300
const N_SIZES := 0x32

static var _doc: Dictionary = {}
static var _families: Dictionary = {}


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		var v: Variant = _ThemeData.load_json(DATA_SUB)
		_doc = v if v is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "town_sizes.gd doc:26")
	return _doc


## The style family of a culture id (data/cultures/_index.json), "" when unknown.
static func family_of(cid: String) -> String:
	var zzt := Time.get_ticks_usec()
	if _families.is_empty():
		var v: Variant = DataRoot.load_json("cultures/_index.json")
		if v is Dictionary:
			for c_v: Variant in ((v as Dictionary).get("cultures", []) as Array):
				if c_v is Dictionary:
					_families[String((c_v as Dictionary).get("id", ""))] = String((c_v as Dictionary).get("style_family", ""))
		_families["_"] = ""
	zzt = LoadTrace.zz(zzt, "town_sizes.gd family_of:38")
	return String(_families.get(cid, ""))


# ------------------------------------------------------------------ settlement record -> town record

## The facts of a settlement {fact: bool}: each fact of sizes.json `facts` is true when any of its tests is. `chron`
## is the Chronicle's row ({prosperity, unrest, at_war, founding_reason, plan {kind_id}, facts {..}}; facts given
## there win).
static func facts_of(rec: Dictionary, chron: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var types: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_sizes.gd facts_of:48")
	var dists: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_sizes.gd facts_of:49")
	for b_v: Variant in (rec.get("buildings", []) as Array):
		if b_v is Dictionary:
			types[String((b_v as Dictionary).get("type", ""))] = true
			var dd := String((b_v as Dictionary).get("district", ""))
			if dd != "":
				dists[dd] = true
	zzt = LoadTrace.zz(zzt, "town_sizes.gd facts_of:55")
	for d_v: Variant in (rec.get("districts", []) as Array):
		if d_v is Dictionary:
			dists[String((d_v as Dictionary).get("id", (d_v as Dictionary).get("kind", "")))] = true
		else:
			dists[String(d_v)] = true
	zzt = LoadTrace.zz(zzt, "town_sizes.gd facts_of:60")
	var plan_v: Variant = chron.get("plan", rec.get("plan", {}))
	zzt = LoadTrace.zz(zzt, "town_sizes.gd facts_of:61")
	var plan: Dictionary = plan_v if plan_v is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "town_sizes.gd facts_of:62")
	var plan_kind := String(plan.get("kind_id", plan.get("kind", "")))
	zzt = LoadTrace.zz(zzt, "town_sizes.gd facts_of:63")
	var founding := String(chron.get("founding_reason", rec.get("founding_reason", "")))
	zzt = LoadTrace.zz(zzt, "town_sizes.gd facts_of:64")
	var biome := String(rec.get("biome", ""))
	zzt = LoadTrace.zz(zzt, "town_sizes.gd facts_of:65")
	var fit: Dictionary = rec.get("fit", {}) as Dictionary if rec.get("fit", null) is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "town_sizes.gd facts_of:66")
	var walls_v: Variant = rec.get("walls", [])
	zzt = LoadTrace.zz(zzt, "town_sizes.gd facts_of:67")
	var has_walls := (walls_v is Array and not (walls_v as Array).is_empty()) or (walls_v is Dictionary and not (walls_v as Dictionary).is_empty()) \
		or (plan.get("walls", null) is Dictionary and not (plan["walls"] as Dictionary).is_empty())
	zzt = LoadTrace.zz(zzt, "town_sizes.gd facts_of:69")
	var fx: Dictionary = doc().get("facts", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_sizes.gd facts_of:70")
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_sizes.gd facts_of:71")
	var later: Array = []
	zzt = LoadTrace.zz(zzt, "town_sizes.gd facts_of:72")
	for f: String in fx.keys():
		var t: Dictionary = fx[f]
		if t.has("any_of"):
			later.append(f)
			continue
		var yes := false
		for ty: Variant in (t.get("types", []) as Array):
			yes = yes or types.has(String(ty))
		for di: Variant in (t.get("districts", []) as Array):
			yes = yes or dists.has(String(di))
		yes = yes or (plan_kind != "" and plan_kind in (t.get("plan_kinds", []) as Array))
		yes = yes or (founding != "" and founding in (t.get("founding", []) as Array))
		for w: Variant in (t.get("biome_words", []) as Array):
			yes = yes or (biome != "" and String(w) in biome.split("_"))
		if t.has("fit_min") and fit.has("river"):
			yes = yes or float(fit["river"]) >= float(t["fit_min"])
		if bool(t.get("record_walls", false)):
			yes = yes or has_walls
		if t.has("chronicle"):
			yes = yes or bool(chron.get(String(t["chronicle"]), false))
		for k: String in (t.get("chronicle_min", {}) as Dictionary).keys():
			yes = yes or (chron.has(k) and float(chron[k]) >= float((t["chronicle_min"] as Dictionary)[k]))
		for k2: String in (t.get("chronicle_max", {}) as Dictionary).keys():
			yes = yes or (chron.has(k2) and float(chron[k2]) <= float((t["chronicle_max"] as Dictionary)[k2]))
		out[f] = yes
	zzt = LoadTrace.zz(zzt, "town_sizes.gd facts_of:97")
	for f2: String in later:
		var any := false
		for o: Variant in ((fx[f2] as Dictionary).get("any_of", []) as Array):
			any = any or bool(out.get(String(o), false))
		out[f2] = any
	zzt = LoadTrace.zz(zzt, "town_sizes.gd facts_of:102")
	var given: Variant = chron.get("facts", null)
	zzt = LoadTrace.zz(zzt, "town_sizes.gd facts_of:103")
	if given is Dictionary:
		for k3: Variant in (given as Dictionary).keys():
			out[String(k3)] = bool((given as Dictionary)[k3])
	zzt = LoadTrace.zz(zzt, "town_sizes.gd facts_of:106")
	return out


## The 0..3 wealth of a settlement: its record's (an int or a wealth name), else from the Chronicle's prosperity.
static func wealth_of(rec: Dictionary, chron: Dictionary = {}) -> int:
	var zzt := Time.get_ticks_usec()
	var w: Variant = rec.get("wealth", null)
	zzt = LoadTrace.zz(zzt, "town_sizes.gd wealth_of:112")
	if w is int or w is float:
		return clampi(int(w), 0, 3)
	zzt = LoadTrace.zz(zzt, "town_sizes.gd wealth_of:114")
	if w is String and String(w) != "":
		var i := (TownCatalog.top().get("wealth_names", []) as Array).find(String(w))
		if i >= 0:
			return i
	zzt = LoadTrace.zz(zzt, "town_sizes.gd wealth_of:118")
	if chron.has("prosperity"):
		var p := float(chron["prosperity"])
		var n := 0
		for c: Variant in (doc().get("wealth_cuts", []) as Array):
			if p >= float(c):
				n += 1
		return clampi(n, 0, 3)
	zzt = LoadTrace.zz(zzt, "town_sizes.gd wealth_of:125")
	return 1


## The people of a settlement by building, from its cast (SettlementPeople.cast: the folk the crowd walks): {building id:
## [names]}, those who work there first, then the grown members of the household that lives there without work of their own, and where all
## have some, the first of them. A business in that
## building is kept by them (TownModel._make with `own_people`).
static func people_of(cast: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_sizes.gd people_of:134")
	for r_v: Variant in (cast.get("residents", []) as Array):
		var r: Dictionary = r_v
		if String(r.get("work", "")) != "":
			(out.get_or_add(String(r["work"]), []) as Array).append(String(r.get("name", "")))
	zzt = LoadTrace.zz(zzt, "town_sizes.gd people_of:138")
	for r_v2: Variant in (cast.get("residents", []) as Array):
		var r2: Dictionary = r_v2
		if String(r2.get("work", "")) == "" and String(r2.get("age_band", "")) in ["adult", "elder"] and not bool(r2.get("lodger", false)) and not r2.has("watch"):
			(out.get_or_add(String(r2.get("home", "")), []) as Array).append(String(r2.get("name", "")))
	# A shop in a house whose grown people all have work elsewhere (lane N): the first of them, somebody who lives there, and not a
	# name nobody of the place bears.
	zzt = LoadTrace.zz(zzt, "town_sizes.gd people_of:144")
	for r_v3: Variant in (cast.get("residents", []) as Array):
		var r3: Dictionary = r_v3
		if String(r3.get("home", "")) != "" and not out.has(String(r3["home"])) and String(r3.get("age_band", "")) in ["adult", "elder"] and not bool(r3.get("lodger", false)) and not r3.has("watch"):
			out[String(r3["home"])] = [String(r3.get("name", ""))]
	zzt = LoadTrace.zz(zzt, "town_sizes.gd people_of:148")
	return out


## A TownModel town record for a settlement record and the Chronicle's row: sid and entity as TownLife.region_towns
## keys them, the tier, wealth, culture and family, trades (the record's trade and the Chronicle's), the facts, the
## crises the facts imply (war, unrest) with the Chronicle's own, and the buildings by type and district.
static func from_record(rec: Dictionary, chron: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid_n := int(rec.get("settlement_id", rec.get("id", 0))) if not (rec.get("id", 0) is String) else int(rec.get("settlement_id", 0))
	zzt = LoadTrace.zz(zzt, "town_sizes.gd from_record:156")
	var facts := facts_of(rec, chron)
	zzt = LoadTrace.zz(zzt, "town_sizes.gd from_record:157")
	var crises: Array = []
	zzt = LoadTrace.zz(zzt, "town_sizes.gd from_record:158")
	var cm: Dictionary = doc().get("crises", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_sizes.gd from_record:159")
	for f: String in cm.keys():
		if bool(facts.get(f, false)) and not (String(cm[f]) in crises):
			crises.append(String(cm[f]))
	zzt = LoadTrace.zz(zzt, "town_sizes.gd from_record:162")
	for c: Variant in (chron.get("crises", []) as Array):
		if not (String(c) in crises):
			crises.append(String(c))
	zzt = LoadTrace.zz(zzt, "town_sizes.gd from_record:165")
	var trades: Array = []
	zzt = LoadTrace.zz(zzt, "town_sizes.gd from_record:166")
	if String(rec.get("trade", "")) != "":
		trades.append(String(rec["trade"]))
	zzt = LoadTrace.zz(zzt, "town_sizes.gd from_record:168")
	for t: Variant in (chron.get("trades", []) as Array):
		if not (String(t) in trades):
			trades.append(String(t))
	zzt = LoadTrace.zz(zzt, "town_sizes.gd from_record:171")
	var bs: Array = []
	zzt = LoadTrace.zz(zzt, "town_sizes.gd from_record:172")
	for b_v: Variant in (rec.get("buildings", []) as Array):
		if not (b_v is Dictionary):
			continue
		var b: Dictionary = b_v
		if String(b.get("role", "")) == "ruin":      # burnt out (lane N): no card there; its trade takes the next free house, and is the same business
			continue
		var pos: Variant = b.get("door", b.get("pos", Vector3.ZERO))
		if pos is Vector2:
			pos = Vector3((pos as Vector2).x, float(b.get("y", rec.get("ground_y", 0.0))), (pos as Vector2).y)
		bs.append({"id": String(b.get("id", "")), "type": String(b.get("type", "")), "pos": pos if pos is Vector3 else Vector3.ZERO,
			"district": String(b.get("district", "")), "role": String(b.get("role", ""))})
	zzt = LoadTrace.zz(zzt, "town_sizes.gd from_record:183")
	var cid := String(chron.get("culture", rec.get("culture", "")))
	zzt = LoadTrace.zz(zzt, "town_sizes.gd from_record:184")
	return {"sid": "s%d" % sid_n, "settlement_id": sid_n, "entity": sid_n + 7, "name": String(rec.get("name", "")), "tier": String(rec.get("tier", "hamlet")),
		"wealth": wealth_of(rec, chron), "culture": cid, "family": family_of(cid), "trades": trades, "facts": facts,
		"crises": crises, "buildings": bs, "places": [], "centre": rec.get("pos", Vector2.ZERO) if rec.get("pos", null) is Vector2 else Vector2.ZERO}


## Why `town` has no `kid` ("" when it may have one): "tier", "house" (it needs its own, and none stands), "wealth", "trade", "fact:<f>", "rare", "unknown". The
## same order as TownModel.may_have, for the report and for tests.
static func why_not(seed: int, town: Dictionary, kid: String) -> String:
	var zzt := Time.get_ticks_usec()
	var k := TownCatalog.kind(kid)
	zzt = LoadTrace.zz(zzt, "town_sizes.gd why_not:193")
	if k.is_empty():
		return "unknown"
	zzt = LoadTrace.zz(zzt, "town_sizes.gd why_not:195")
	if TownCatalog.tier_index(String(town.get("tier", "village"))) < TownCatalog.tier_index(String(k.get("tier_min", "hamlet"))):
		return "tier"
	zzt = LoadTrace.zz(zzt, "town_sizes.gd why_not:197")
	if TownModel.built_for(town, kid):
		return ""
	zzt = LoadTrace.zz(zzt, "town_sizes.gd why_not:199")
	if not bool(k.get("frontage", true)) and not TownModel._has_house(town, kid):
		return "house"
	zzt = LoadTrace.zz(zzt, "town_sizes.gd why_not:201")
	var nd: Dictionary = k.get("needs", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_sizes.gd why_not:202")
	if int(town.get("wealth", 1)) < int(nd.get("wealth_min", 0)):
		return "wealth"
	zzt = LoadTrace.zz(zzt, "town_sizes.gd why_not:204")
	var tr: Array = nd.get("trades_any", []) as Array
	zzt = LoadTrace.zz(zzt, "town_sizes.gd why_not:205")
	if not tr.is_empty():
		var hit := false
		for t_v: Variant in (town.get("trades", []) as Array):
			hit = hit or t_v in tr
		if not hit:
			return "trade"
	zzt = LoadTrace.zz(zzt, "town_sizes.gd why_not:211")
	for f: String in (nd.get("facts", []) as Array):
		if not bool((town.get("facts", {}) as Dictionary).get(f, false)):
			return "fact:" + f
	zzt = LoadTrace.zz(zzt, "town_sizes.gd why_not:214")
	if not TownModel.may_have(seed, town, kid):
		return "rare"
	zzt = LoadTrace.zz(zzt, "town_sizes.gd why_not:216")
	return ""


# ------------------------------------------------------------------ plausible settlements (tests)

## A plausible settlement record of `tier` (index `i` among its kind): sizes.json synth's required types, its typical
## ones each by its share, its frontage types in their counts, a wealth, a trade and a culture, and with `opts.coast`
## the waterfront (types and the docks district). `opts`: {coast, culture, wealth, trade} to pin them. The Chronicle's
## row to go with it: `synth_chronicle`.
static func synth(seed: int, tier: String, i: int, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sy: Dictionary = doc().get("synth", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_sizes.gd synth:227")
	var td: Dictionary = (sy.get("tiers", {}) as Dictionary).get(tier, {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_sizes.gd synth:228")
	var ent := 1000 + TownCatalog.tier_index(tier) * 1000 + i
	zzt = LoadTrace.zz(zzt, "town_sizes.gd synth:229")
	var key := SALT_SYNTH
	zzt = LoadTrace.zz(zzt, "town_sizes.gd synth:230")
	var bs: Array = []
	zzt = LoadTrace.zz(zzt, "town_sizes.gd synth:231")
	var dists: Array = (td.get("districts", []) as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "town_sizes.gd synth:232")
	var add := func(t: String, dist: String) -> void:
		bs.append({"id": "b%d" % bs.size(), "type": t, "district": dist, "pos": Vector3(float(bs.size()) * 9.0, 0.0, float(i) * 3.0)})
	zzt = LoadTrace.zz(zzt, "town_sizes.gd synth:234")
	for t: Variant in (td.get("required", []) as Array):
		add.call(String(t), _district_for(String(t), dists))
	zzt = LoadTrace.zz(zzt, "town_sizes.gd synth:236")
	var n := 0
	zzt = LoadTrace.zz(zzt, "town_sizes.gd synth:237")
	for e_v: Variant in (td.get("typical", []) as Array):
		var e: Array = e_v
		n += 1
		if RealmRng.draw_f01(seed, ent, RealmRng.STREAM_TWN_LIFE, key + 1, N_SIZES + n) < float(e[1]):
			add.call(String(e[0]), _district_for(String(e[0]), dists))
	zzt = LoadTrace.zz(zzt, "town_sizes.gd synth:242")
	for f_v: Variant in (td.get("frontage", []) as Array):
		var f: Array = f_v
		n += 1
		var cnt := RealmRng.draw_int_range(seed, ent, RealmRng.STREAM_TWN_LIFE, key + 2, N_SIZES + n, int(f[1]), int(f[2]))
		for j in cnt:
			add.call(String(f[0]), String(dists[j % dists.size()]) if not dists.is_empty() else "")
	zzt = LoadTrace.zz(zzt, "town_sizes.gd synth:248")
	var coast := bool(opts.get("coast", false))
	zzt = LoadTrace.zz(zzt, "town_sizes.gd synth:249")
	var cs: Dictionary = sy.get("coast", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_sizes.gd synth:250")
	if coast and TownCatalog.tier_index(tier) >= TownCatalog.tier_index(String(cs.get("tier_min", "village"))):
		var dk := String(cs.get("district", ""))
		if dk != "" and not dists.is_empty():
			dists.append(dk)
		for t2: Variant in (cs.get("types", []) as Array):
			add.call(String(t2), dk if not dists.is_empty() else "")
	zzt = LoadTrace.zz(zzt, "town_sizes.gd synth:256")
	var wr: Array = td.get("wealth", [0, 3]) as Array
	zzt = LoadTrace.zz(zzt, "town_sizes.gd synth:257")
	var cultures: Array = sy.get("cultures", [""]) as Array
	zzt = LoadTrace.zz(zzt, "town_sizes.gd synth:258")
	var trades: Array = sy.get("trades", [""]) as Array
	zzt = LoadTrace.zz(zzt, "town_sizes.gd synth:259")
	return {"id": "synth_%s_%d" % [tier, i], "settlement_id": ent, "name": "%s %d" % [tier.capitalize(), i], "tier": tier,
		"wealth": int(opts.get("wealth", RealmRng.draw_int_range(seed, ent, RealmRng.STREAM_TWN_LIFE, key + 3, N_SIZES, int(wr[0]), int(wr[1])))),
		"culture": String(opts.get("culture", RealmRng.pick_from(cultures, seed, ent, RealmRng.STREAM_TWN_LIFE, key + 4, N_SIZES))),
		"trade": String(opts.get("trade", RealmRng.pick_from(trades, seed, ent, RealmRng.STREAM_TWN_LIFE, key + 5, N_SIZES))),
		"biome": String((sy.get("biome_by_shore", {}) as Dictionary).get("coast" if coast else "inland", "")), "fit": {"river": RealmRng.draw_f01(seed, ent, RealmRng.STREAM_TWN_LIFE, key + 6, N_SIZES)},
		"districts": dists, "walls": [], "buildings": bs}


## The Chronicle's row to go with a synthesised settlement: prosperity from its wealth, a little unrest, at peace.
static func synth_chronicle(seed: int, rec: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ent := int(rec.get("settlement_id", 0))
	zzt = LoadTrace.zz(zzt, "town_sizes.gd synth_chronicle:270")
	var p := clampf(0.15 + 0.25 * float(int(rec.get("wealth", 1))) + 0.1 * RealmRng.draw_f01(seed, ent, RealmRng.STREAM_TWN_LIFE, SALT_SYNTH + 7, N_SIZES), 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "town_sizes.gd synth_chronicle:271")
	return {"prosperity": float(opts.get("prosperity", p)), "unrest": float(opts.get("unrest", 0.1)), "at_war": bool(opts.get("at_war", false))}


## The district a building of type `t` stands in: the first of `dists` whose sizes.json fact lists the type (a
## temple in the temple district, a barracks in the garrison), else the first district (the market), else "".
static func _district_for(t: String, dists: Array) -> String:
	var zzt := Time.get_ticks_usec()
	if dists.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "town_sizes.gd _district_for:279")
	var fx: Dictionary = doc().get("facts", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_sizes.gd _district_for:280")
	for f: String in fx.keys():
		var e: Dictionary = fx[f]
		if t in (e.get("types", []) as Array):
			for d: Variant in (e.get("districts", []) as Array):
				if d in dists:
					return String(d)
	zzt = LoadTrace.zz(zzt, "town_sizes.gd _district_for:286")
	return String(dists[0])


# ------------------------------------------------------------------ the Chronicle's crises, live

## The Chronicle's crises at settlement `id` now, or null when it has no such settlement: the same reasons Belorgard's
## people feel (TownPressure.from_settlement over the get_settlements row and the realm's wars), as crisis ids.
static func live_crises(ch: Object, id: int) -> Variant:
	var zzt := Time.get_ticks_usec()
	if ch == null or not ch.has_method(&"get_settlements"):
		return null
	zzt = LoadTrace.zz(zzt, "town_sizes.gd live_crises:296")
	for st: Variant in (ch.call(&"get_settlements") as Array):
		if not (st is Dictionary) or int((st as Dictionary).get("id", 0)) != id:
			continue
		var row: Dictionary = st
		var owner := int(row.get("owner", 0))
		var at_war := false
		if owner != 0 and ch.has_method(&"get_realm_policy"):
			at_war = int((ch.call(&"get_realm_policy", owner) as Dictionary).get("wars", 0)) > 0
		var out := crises_of_reasons(TownPressure.from_settlement(row, at_war)["reasons"] as Array)
		if bool(row.get("plague", false)) and not ("plague" in out):   # (a theme whose sizes.json does not name it)
			out.append("plague")
		return out
	zzt = LoadTrace.zz(zzt, "town_sizes.gd live_crises:308")
	return null


## TownPressure's reason tokens as crisis ids (sizes.json `crisis_of_reason`), each once, in the reasons' order.
static func crises_of_reasons(reasons: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var m: Dictionary = doc().get("crisis_of_reason", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_sizes.gd crises_of_reasons:314")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_sizes.gd crises_of_reasons:315")
	for r: Variant in reasons:
		var c := String(m.get(String(r), ""))
		if c != "" and not (c in out):
			out.append(c)
	zzt = LoadTrace.zz(zzt, "town_sizes.gd crises_of_reasons:319")
	return out
