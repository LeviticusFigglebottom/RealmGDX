class_name SettlementPeople
extends RefCounted
## The people of an outlying settlement, as pure deterministic data (docs/slice/b1/SETTLEMENTS.md step 4).
##
## `cast(rec, seed, notables)` reads one settlement record (SettlementPlanner header) and returns
##   {residents, households, stalls, services, hash}: one household per home building, workers for every work building,
##   an innkeeper and a bed at the inn, a stall per market piece and per work building, a day's schedule per resident.
## Chronicle notables (dicts: id, name, role, residence, age, office) are placed first: they take the homes and the
## leading jobs and keep their Chronicle id in `person`. Names come from HamletPeople.generate (the culture's name
## rules). Every draw is RealmRng; nothing here touches a node, a singleton or the clock, so a far settlement is just
## this data (`lod` says whether a viewer is near enough to bring it to life). Tunables: data/world/settlement_people.json,
## settlement_talk.json, and "prices" in settlement_rules.json.
##
## Resident: {id, person (Chronicle id or 0), name, culture, role, home, work, age_band, sex, household,
##            schedule [[hour_from, place_kind, place_id], ...]}  place_kind: home | work | centre | inn.
##   `work` is a building id, or "" for those who do not work. Centre place_id is a centre piece type of the record.

const PEOPLE_REL := "world/settlement_people.json"
const TALK_REL := "world/settlement_talk.json"
const S_CAST := RealmRng.STREAM_GEN_BACKGROUND
const S_TALK := RealmRng.STREAM_GEN_QUIRKS

static var _cache := {}
static var _mutex := Mutex.new()


static func _data(rel: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _data_q127(rel)
	ValleyLife.QE("settlement_people._data", _qt)
	return _qr


static func _data_q127(rel: String) -> Dictionary:
	_mutex.lock()
	var key := DataRoot.path(rel)
	var hit: Variant = _cache.get(key)
	_mutex.unlock()
	if hit is Dictionary:
		return hit
	var v: Variant = DataRoot.load_json(rel)
	var d: Dictionary = v if v is Dictionary else {}
	_mutex.lock()
	_cache[key] = d
	_mutex.unlock()
	return d


static func clear_cache() -> void:
	var _qt := ValleyLife.QB()
	clear_cache_q127()
	ValleyLife.QE("settlement_people.clear_cache", _qt)


static func clear_cache_q127() -> void:
	_mutex.lock()
	_cache.clear()
	_mutex.unlock()


static func _ent(rec: Dictionary) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _ent_q127(rec)
	ValleyLife.QE("settlement_people._ent", _qt)
	return _qr


static func _ent_q127(rec: Dictionary) -> int:
	return int(_data(PEOPLE_REL).get("entity_base", 4700)) + RealmRng.hash_string(String(rec["id"])) % 100000


static func _band(age: int, cfg: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _band_q127(age, cfg)
	ValleyLife.QE("settlement_people._band", _qt)
	return _qr


static func _band_q127(age: int, cfg: Dictionary) -> String:
	if age < int(cfg.get("child_below", 14)):
		return "child"
	if age < int(cfg.get("youth_below", 24)):
		return "youth"
	if age >= int(cfg.get("elder_from", 60)):
		return "elder"
	return "adult"


# ------------------------------------------------------------------ cast

## Planted fault for the tests: "by_role" (a burnt house is no house: everybody behind it in the list moves up).
static var planted := ""


static func cast(rec: Dictionary, seed: int, notables: Array = []) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = cast_q127(rec, seed, notables)
	ValleyLife.QE("settlement_people.cast", _qt)
	return _qr


static func cast_q127(rec: Dictionary, seed: int, notables: Array = []) -> Dictionary:
	var cfg := _data(PEOPLE_REL)
	var hh_cfg: Dictionary = cfg.get("household", {})
	var sch: Dictionary = cfg.get("schedule", {})
	var ages: Dictionary = cfg.get("age_bands", {})
	var jobs: Dictionary = cfg.get("jobs", {})
	var ent := _ent(rec)
	var sid := String(rec["id"])
	var culture := String(rec.get("culture", "hearthfolk"))
	var wealth := clampi(int(rec.get("wealth", 1)), 0, 3)
	var homes: Array = []
	var works: Array = []
	var inns: Array = []
	var empty := vacant_homes(rec)
	for b: Dictionary in rec.get("buildings", []):
		# Lane N: by what the house was laid as. A home that burnt once dropped out of this list after a load, and everybody after it moved
		# one house on, with another name and other kin (test_n_city_e2e CE6). Its people are cast as ever and go to live next door (_homeless).
		match String((b if planted == "by_role" else b.get("laid", b) as Dictionary).get("role", "")):
			"home":
				if not empty.has(String(b["id"])):
					homes.append(b)
			"work": works.append(b)
			"inn": inns.append(b)
	var pieces: Array = []
	for p: Dictionary in rec.get("centre_pieces", []):
		pieces.append(String(p["type"]))

	# Notables first, in id order.
	var nots: Array = []
	for n: Variant in notables:
		if n is Dictionary:
			nots.append(n)
	nots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("id", 0)) < int(b.get("id", 0)))

	var residents: Array = []
	var households: Array = []
	var hh_of := {}      # building id -> household dict
	var counter := [0]

	var mk := func(hh: Dictionary, role: String, age_band: String, sex: String, age: int, note: Variant) -> Dictionary:
		var idx: int = counter[0]
		counter[0] = idx + 1
		var r := {"id": "%s_p%d" % [sid, idx], "person": 0, "name": "", "culture": culture, "role": role,
			"home": String(hh["building"]), "work": "", "age_band": age_band, "sex": sex, "age": age,
			"household": String(hh["id"]), "schedule": []}
		if note is Dictionary:
			var nd: Dictionary = note
			r["person"] = int(nd.get("id", 0))
			r["name"] = String(nd.get("name", ""))
			if nd.has("office"):
				r["office"] = nd["office"]
		if String(r["name"]) == "":
			var first := _name(culture, "given_f" if sex == "f" else "given_m", seed, ent * 131 + idx)
			r["name"] = "%s %s" % [first, hh["family"]]
		residents.append(r)
		(hh["members"] as Array).append(r["id"])
		return r

	var mk_hh := func(b: Dictionary, kind: String) -> Dictionary:
		var hi := households.size()
		var hh := {"id": "%s_h%d" % [sid, hi], "building": String(b["id"]), "kind": kind,
			"family": _name(culture, "family", seed, ent * 131 + 90000 + hi), "members": []}
		households.append(hh)
		hh_of[String(b["id"])] = hh
		return hh

	# Households of the homes.
	var sizes: Array = hh_cfg.get("size_by_wealth", [[2, 3], [2, 4], [3, 5], [4, 6]])
	var sz: Array = sizes[wealth]
	var elders_p := float(hh_cfg.get("elder_p", 0.2))
	var youth_p := float(hh_cfg.get("youth_p", 0.4))
	var male_p := float(hh_cfg.get("male_p", 0.5))
	var home_role := String(cfg.get("home_role", "commoner"))
	var child_role := String(cfg.get("child_role", "child"))
	var notable_homed := {}
	for hi in homes.size():
		var hb: Dictionary = homes[hi]
		var hh: Dictionary = mk_hh.call(hb, "home")
		var size := RealmRng.draw_int_range(seed, ent, S_CAST, 1000 + hi, 0, int(sz[0]), int(sz[1]))
		var head_sex := "m" if RealmRng.draw_f01(seed, ent, S_CAST, 2000 + hi, 0) < male_p else "f"
		for mi in size:
			var key := hi * 16 + mi
			var note: Variant = null
			var band := "adult"
			var sex := head_sex
			var age := 0
			if mi == 0:
				if hi < nots.size():
					note = nots[hi]
					notable_homed[hi] = true
					age = int(nots[hi].get("age", 38))
					band = _band(age, ages)
				elif RealmRng.draw_f01(seed, ent, S_CAST, 3000 + key, 0) < elders_p:
					band = "elder"
			elif mi == 1:
				sex = "f" if head_sex == "m" else "m"
				band = "elder" if (mi == 1 and (hh_of_head_elder(residents, hh))) else "adult"
			else:
				sex = "m" if RealmRng.draw_f01(seed, ent, S_CAST, 4000 + key, 0) < male_p else "f"
				if mi == size - 1 and size >= 5 and RealmRng.draw_f01(seed, ent, S_CAST, 5000 + key, 0) < elders_p * 2.0:
					band = "elder"
				else:
					band = "youth" if RealmRng.draw_f01(seed, ent, S_CAST, 6000 + key, 0) < youth_p else "child"
			if age == 0:
				age = _age_for(band, seed, ent, key, ages)
			var role := home_role if band != "child" else child_role
			var r: Dictionary = mk.call(hh, role, band, sex, age, note)
			if note is Dictionary and String((note as Dictionary).get("role", "")) != "":
				r["role"] = String((note as Dictionary)["role"])
	# Notables beyond the homes lodge with the households in turn.
	for ni in range(homes.size(), nots.size()):
		if homes.is_empty():
			break
		var hh2: Dictionary = hh_of[String(homes[ni % homes.size()]["id"])]
		var n2: Dictionary = nots[ni]
		var a2 := int(n2.get("age", 38))
		var r2: Dictionary = mk.call(hh2, String(n2.get("role", home_role)), _band(a2, ages), "m" if RealmRng.draw_f01(seed, ent, S_CAST, 7000 + ni, 0) < male_p else "f", a2, n2)
		r2["lodger"] = true

	# The inn: an innkeeper household living there, and a bed for travellers.
	var services: Array = []
	var inn_keeper: Dictionary = {}
	for ii in inns.size():
		var ib: Dictionary = inns[ii]
		var ihh: Dictionary = mk_hh.call(ib, "inn")
		var isex := "m" if RealmRng.draw_f01(seed, ent, S_CAST, 8000 + ii, 0) < male_p else "f"
		var keeper: Dictionary = mk.call(ihh, "innkeep", "adult", isex, _age_for("adult", seed, ent, 8100 + ii, ages), null)
		keeper["work"] = String(ib["id"])
		mk.call(ihh, "innkeep", "adult", "f" if isex == "m" else "m", _age_for("adult", seed, ent, 8200 + ii, ages), null)
		if ii == 0:
			inn_keeper = keeper
		var price: Array = (cfg.get("bed", {}) as Dictionary).get("price_by_wealth", [3, 5, 8, 14])
		services.append({"kind": "bed", "building": String(ib["id"]), "price_hint": int(price[wealth]),
			"keeper": keeper["id"]})

	# Workers: notables with a job role take the leading jobs, the rest come from the households (round robin).
	var job_roles: Array = cfg.get("notable_job_roles", [])
	var pool: Array = []     # resident dicts able to work
	for r: Dictionary in residents:
		if r["age_band"] in ["adult", "youth"] and String(r["work"]) == "" and not bool(r.get("lodger", false)) and String(r["role"]) != "innkeep":
			pool.append(r)
	var pool_order: Array = []
	for r: Dictionary in pool:
		if int(r["person"]) != 0 and (String(r["role"]) in job_roles or r.has("office")):
			pool_order.append(r)
	for r: Dictionary in pool:
		if not (r in pool_order):
			pool_order.append(r)
	var next := 0
	var extra_w := wealth >= int(cfg.get("workers", {}).get("extra_wealth", 2))
	var base_w := int(cfg.get("workers", {}).get("base", 1))
	for wi in works.size():
		var wb: Dictionary = works[wi]
		var job := String(jobs.get(String(wb["type"]), "worker"))
		var want := base_w + (int(cfg.get("workers", {}).get("extra", 1)) if (extra_w and wi % 2 == 0) else 0)
		for k in want:
			var w: Dictionary = {}
			if next < pool_order.size():
				w = pool_order[next]
				next += 1
			else:
				# Nobody left in the households: a lodger takes the post, living with the first home.
				var lb: Dictionary = homes[wi % homes.size()] if not homes.is_empty() else wb
				var lhh: Dictionary = hh_of.get(String(lb["id"]), {})
				if lhh.is_empty():
					lhh = mk_hh.call(lb, "home")
				w = mk.call(lhh, job, "adult", "m" if RealmRng.draw_f01(seed, ent, S_CAST, 9000 + wi * 4 + k, 0) < male_p else "f", _age_for("adult", seed, ent, 9500 + wi * 4 + k, ages), null)
				w["lodger"] = true
			w["work"] = String(wb["id"])
			if int(w["person"]) == 0 or String(w["role"]) in ["", home_role]:
				w["role"] = job

	_homeless(homes, works, residents, households)
	works = works.filter(_stands)
	inns = inns.filter(_stands)
	services = services.filter(func(sv: Dictionary) -> bool: return inns.any(func(ib2: Dictionary) -> bool: return String(ib2["id"]) == String(sv["building"])))

	# Stalls: one per market piece, one per work building (their trade goods).
	var goods: Array = rec.get("goods", [])
	var stalls: Array = []
	var sellers: Array = []
	for r: Dictionary in residents:
		if String(r["work"]) != "" and String(r["role"]) != "innkeep":
			sellers.append(r)
	var market_piece := String((cfg.get("stall", {}) as Dictionary).get("market_piece", "market_stall"))
	# Lane N: a stall to a keeper. Where there are more stalls than people of a trade, one of those without a trade keeps it.
	var n_stalls := (rec.get("centre_pieces", []) as Array).filter(func(pc0: Dictionary) -> bool: return String(pc0["type"]) == market_piece).size()
	for r1: Dictionary in residents:
		if sellers.size() < n_stalls + 1 and String(r1["work"]) == "" and String(r1["age_band"]) == "adult" and int(r1["person"]) == 0 and String(r1["role"]) != "innkeep":
			sellers.append(r1)
	var mi2 := 0
	for pi in (rec.get("centre_pieces", []) as Array).size():
		var pc: Dictionary = rec["centre_pieces"][pi]
		if String(pc["type"]) != market_piece:
			continue
		var seller_id := ""
		if mi2 < sellers.size():
			seller_id = String(sellers[(mi2 + 1) % sellers.size()]["id"])
		var gl: Array = []
		if not goods.is_empty():
			gl = [goods[mi2 % goods.size()]]
			if goods.size() > 1 and mi2 % 2 == 1:
				gl = goods.duplicate()
		stalls.append({"id": "%s_s%d" % [sid, stalls.size()], "piece": String(pc["type"]), "piece_index": pi,
			"goods": gl, "seller": seller_id, "price_source": int(rec.get("settlement_id", 0))})
		mi2 += 1
	for b: Dictionary in works:
		var wk := ""
		for r: Dictionary in residents:
			if String(r["work"]) == String(b["id"]):
				wk = String(r["id"])
				break
		stalls.append({"id": "%s_s%d" % [sid, stalls.size()], "building": String(b["id"]), "goods": goods.duplicate(),
			"seller": wk, "price_source": int(rec.get("settlement_id", 0))})

	# Schedules.
	var inn_id := String(inns[0]["id"]) if not inns.is_empty() else ""
	var stall_seller := {}
	for s: Dictionary in stalls:
		if s.has("piece") and String(s["seller"]) != "":
			stall_seller[String(s["seller"])] = String(s["piece"])
	var midday := int(sch.get("midday", 12))
	var tday: Dictionary = sch.get("town", {}) if not ["", "farmstead", "hamlet"].has(String(rec.get("tier", ""))) else {}
	var skeep: Dictionary = sch.get("town", {})        # a stall is kept the same hours everywhere
	for ri in residents.size():
		var r: Dictionary = residents[ri]
		var plan: Array = [[0, "home", String(r["home"])]]
		var rkey := ri * 8
		var pc_pick := ""
		if not pieces.is_empty():
			pc_pick = pieces[RealmRng.draw_int_range(seed, ent, S_CAST, 10000 + ri, 0, 0, pieces.size() - 1)]
		var is_keeper := String(r["role"]) == "innkeep" and inn_id != "" and String(r["work"]) != ""
		if is_keeper:
			plan.append([int(sch.get("wake", 6)), "inn", String(r["work"])])
			plan.append([int(sch.get("home", 21)) + 2, "home", String(r["home"])])
		elif not skeep.is_empty() and stall_seller.has(String(r["id"])):
			var has_shop := String(r["work"]) != ""         # he sets out an hour before: in a city it is a long way with a barrow
			plan.append([int(skeep["stall_from"]) - 1, "centre", String(stall_seller[String(r["id"])])])
			plan.append([int(skeep["stall_to"]), "work", String(r["work"])] if has_shop else [int(skeep["stall_to"]), "home", String(r["home"])])
			_evening(plan, r, inn_id, pc_pick if pc_pick != market_piece else "", sch, seed, ent, rkey)
		elif not tday.is_empty() and String(r["work"]) == "":
			for turn in 2:
				var span: Array = tday["morning" if turn == 0 else "afternoon"]
				if RealmRng.draw_f01(seed, ent, S_CAST, 15000 + rkey, turn) >= float(tday["out_p"]):
					continue
				var from_h := RealmRng.draw_int_range(seed, ent, S_CAST, 15001 + rkey, turn, 0, int(span[1]) - int(span[0])) + int(span[0])
				if not works.is_empty() and (pc_pick == "" or RealmRng.draw_f01(seed, ent, S_CAST, 15002 + rkey, turn) < float(tday["shop_p"])):
					plan.append([from_h, "work", String((works[RealmRng.draw_int_range(seed, ent, S_CAST, 15003 + rkey, turn, 0, works.size() - 1)] as Dictionary)["id"])])
				elif pc_pick != "":
					plan.append([from_h, "centre", pc_pick])
				else:
					continue
				plan.append([from_h + int(tday["stay_h"]), "home", String(r["home"])])
			if r["age_band"] != "child":
				_evening(plan, r, inn_id, pc_pick, sch, seed, ent, rkey)
		elif String(r["work"]) != "":
			plan.append([int(sch.get("work_from", 7)), "work", String(r["work"])])
			if pc_pick != "" and RealmRng.draw_f01(seed, ent, S_CAST, 11000 + rkey, 0) < float(sch.get("centre_p", 0.6)):
				plan.append([midday, "centre", pc_pick])
			plan.append([int(sch.get("back_to_work", 13)), "work", String(r["work"])])
			_evening(plan, r, inn_id, pc_pick, sch, seed, ent, rkey)
		else:
			if pc_pick != "" and RealmRng.draw_f01(seed, ent, S_CAST, 15000 + rkey, 0) < float(sch.get("idle_centre_p", 1.0)):
				plan.append([int(sch.get("idle_centre", 10)), "centre", pc_pick])
				plan.append([midday + 1, "home", String(r["home"])])
			if r["age_band"] != "child":
				_evening(plan, r, inn_id, pc_pick, sch, seed, ent, rkey)
		plan.append([int(sch.get("home", 21)), "home", String(r["home"])])
		r["schedule"] = plan

	# Who they are to look at (SettlementCrowd, the people lane's garb): a household's standing, and a calling's dress.
	var st_cfg: Dictionary = cfg.get("standing", {})
	var steps: Dictionary = ((SettlementPlanner.rules().get("tiers", {}) as Dictionary).get("common", {}) as Dictionary).get("district_wealth", {})
	var home_of := {}
	var type_of := {}
	for bb: Dictionary in rec["buildings"]:
		home_of[String(bb["id"])] = String(bb.get("district", ""))
		type_of[String(bb["id"])] = String(bb["type"])
	var callings: Dictionary = st_cfg.get("callings", {})
	for r2: Dictionary in residents:
		var hk := RealmRng.hash_string(String(r2.get("home", ""))) % 100000
		var dice := RealmRng.draw_f01(seed, ent, S_CAST, 200000 + hk, 0)
		var step := 1 if dice < float(st_cfg.get("up_p", 0.0)) else -1 if dice > 1.0 - float(st_cfg.get("down_p", 0.0)) else 0
		r2["standing"] = clampi(wealth + int(steps.get(home_of.get(String(r2.get("home", "")), ""), 0)) + step, 0, 3)
		var call := String(callings.get(type_of.get(String(r2["work"]), ""), ""))
		if call == "" and stall_seller.has(String(r2["id"])):
			call = String(st_cfg.get("stall", ""))
		if call != "" and String(r2["age_band"]) != "child":
			r2["calling"] = call

	var out := {"residents": residents, "households": households, "stalls": stalls, "services": services, "vacant": empty}
	out["hash"] = _hash(out)
	return out


static func _stands(b: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _stands_q127(b)
	ValleyLife.QE("settlement_people._stands", _qt)
	return _qr


static func _stands_q127(b: Dictionary) -> bool:
	return String(b.get("role", "")) != "ruin"


## Whose house lies in ruins lives in the next home that stands, and whose place of work does has none.
static func _homeless(homes: Array, works: Array, residents: Array, households: Array) -> void:
	var _qt := ValleyLife.QB()
	_homeless_q127(homes, works, residents, households)
	ValleyLife.QE("settlement_people._homeless", _qt)


static func _homeless_q127(homes: Array, works: Array, residents: Array, households: Array) -> void:
	var standing := homes.filter(_stands)
	var to := {}
	for i in homes.size():
		if not _stands(homes[i]) and not standing.is_empty():
			for k in range(1, homes.size()):
				if _stands(homes[(i + k) % homes.size()]):
					to[String(homes[i]["id"])] = String(homes[(i + k) % homes.size()]["id"])
					break
	var idle := {}
	for w: Dictionary in works:
		if not _stands(w):
			idle[String(w["id"])] = true
	if to.is_empty() and idle.is_empty():
		return
	for r: Dictionary in residents:
		if to.has(String(r["home"])):
			r["home"] = to[String(r["home"])]
			r["lodger"] = true                   # a guest there: the house's own people keep its shop (CityDay.context, TownSizes.people_of)
		if idle.has(String(r["work"])):
			r["work"] = ""
	for hh: Dictionary in households:
		hh["building"] = to.get(String(hh["building"]), hh["building"])


## The homes of `rec` nobody lives in, by building id: for sale (ValleyHomesCountry). Some by the place's tier, the last of its
## homes; none where too few would be left. From the record alone, so every reader has the same.
## In a journey of the first country (`first`) none: he may know who lives there.
static func vacant_homes(rec: Dictionary) -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = vacant_homes_q127(rec)
	ValleyLife.QE("settlement_people.vacant_homes", _qt)
	return _qr


static func vacant_homes_q127(rec: Dictionary) -> Array[String]:
	if bool(rec.get("first", false)):
		return []
	var c: Dictionary = _data(PEOPLE_REL).get("vacant", {})
	var ids: Array[String] = []
	for b: Dictionary in rec.get("buildings", []):
		if String((b.get("laid", b) as Dictionary).get("role", "")) == "home":      # (by what it was laid as: a fire empties no other house)
			ids.append(String(b["id"]))
	var n := clampi(int((c.get("by_tier", {}) as Dictionary).get(String(rec.get("tier", "hamlet")), 0)), 0, maxi(0, ids.size() - int(c.get("min_left", 3))))
	return ids.slice(ids.size() - n)


## A name from the culture's name rules (HamletPeople.generate). Some cultures write a rule as one plain template
## string ("<family_f>") instead of weighted options, which generate cannot read: follow those aliases here.
static func _name(culture: String, rule: String, seed: int, entity: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _name_q127(culture, rule, seed, entity)
	ValleyLife.QE("settlement_people._name", _qt)
	return _qr


static func _name_q127(culture: String, rule: String, seed: int, entity: int) -> String:
	var rules: Dictionary = HamletPeople._rules(culture).get("rules", {})
	for _i in 4:
		var r: Variant = rules.get(rule)
		if not (r is String):
			break
		var t := String(r)
		if t.begins_with("<") and t.ends_with(">") and t.count("<") == 1:
			rule = t.substr(1, t.length() - 2)
		else:
			return HamletPeople.plain_name(t.substr(0, 1).to_upper() + t.substr(1))
	var nm := HamletPeople.generate(culture, rule, seed, entity)
	return nm if nm != "" else ("Ashby" if rule.begins_with("family") else "Tobin")


static func hh_of_head_elder(residents: Array, hh: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = hh_of_head_elder_q127(residents, hh)
	ValleyLife.QE("settlement_people.hh_of_head_elder", _qt)
	return _qr


static func hh_of_head_elder_q127(residents: Array, hh: Dictionary) -> bool:
	var members: Array = hh["members"]
	if members.is_empty():
		return false
	var head_id: String = members[0]
	for i in range(residents.size() - 1, -1, -1):
		if String(residents[i]["id"]) == head_id:
			return String(residents[i]["age_band"]) == "elder"
	return false


static func _age_for(band: String, seed: int, ent: int, key: int, ages: Dictionary) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _age_for_q127(band, seed, ent, key, ages)
	ValleyLife.QE("settlement_people._age_for", _qt)
	return _qr


static func _age_for_q127(band: String, seed: int, ent: int, key: int, ages: Dictionary) -> int:
	var cb := int(ages.get("child_below", 14))
	var yb := int(ages.get("youth_below", 24))
	var ef := int(ages.get("elder_from", 60))
	match band:
		"child": return RealmRng.draw_int_range(seed, ent, S_CAST, 12000 + key, 0, 3, cb - 1)
		"youth": return RealmRng.draw_int_range(seed, ent, S_CAST, 12000 + key, 0, cb, yb - 1)
		"elder": return RealmRng.draw_int_range(seed, ent, S_CAST, 12000 + key, 0, ef, ef + 25)
	return RealmRng.draw_int_range(seed, ent, S_CAST, 12000 + key, 0, yb, ef - 1)


static func _evening(plan: Array, r: Dictionary, inn_id: String, pc_pick: String, sch: Dictionary, seed: int, ent: int, rkey: int) -> void:
	var _qt := ValleyLife.QB()
	_evening_q127(plan, r, inn_id, pc_pick, sch, seed, ent, rkey)
	ValleyLife.QE("settlement_people._evening", _qt)


static func _evening_q127(plan: Array, r: Dictionary, inn_id: String, pc_pick: String, sch: Dictionary, seed: int, ent: int, rkey: int) -> void:
	var ev := int(sch.get("evening", 18))
	if inn_id != "" and r["age_band"] != "child" and RealmRng.draw_f01(seed, ent, S_CAST, 13000 + rkey, 0) < float(sch.get("inn_p", 0.4)):
		plan.append([ev, "inn", inn_id])
	elif pc_pick != "" and RealmRng.draw_f01(seed, ent, S_CAST, 14000 + rkey, 0) < float(sch.get("centre_p", 0.6)) * 0.5:
		plan.append([ev, "centre", pc_pick])


static func _hash(c: Dictionary) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _hash_q127(c)
	ValleyLife.QE("settlement_people._hash", _qt)
	return _qr


static func _hash_q127(c: Dictionary) -> int:
	var h := RealmRng.FNV_OFFSET
	for r: Dictionary in c["residents"]:
		h = RealmRng.hash_string("%s|%s|%s|%s|%s|%s|%d|%s" % [r["id"], r["name"], r["role"], r["home"], r["work"], r["age_band"], int(r["person"]), str(r["schedule"])], h)
	for s: Dictionary in c["stalls"]:
		h = RealmRng.hash_string("%s|%s|%s|%s" % [s["id"], str(s["goods"]), s["seller"], s.get("building", s.get("piece", ""))], h)
	for s: Dictionary in c["services"]:
		h = RealmRng.hash_string("%s|%s|%d" % [s["kind"], s["building"], int(s["price_hint"])], h)
	for hh: Dictionary in c["households"]:
		h = RealmRng.hash_string("%s|%s|%s" % [hh["id"], hh["building"], str(hh["members"])], h)
	return h


# ------------------------------------------------------------------ prices

## Per-good price multipliers of a settlement: {good id: multiplier}. From the Chronicle when it has prices for the
## settlement (goods with core_token, price, base or index_ratio), else from the trade and wealth (rules "prices").
static func prices_for(rec: Dictionary, chronicle: Object = null) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = prices_for_q127(rec, chronicle)
	ValleyLife.QE("settlement_people.prices_for", _qt)
	return _qr


static func prices_for_q127(rec: Dictionary, chronicle: Object = null) -> Dictionary:
	var pr: Dictionary = SettlementPlanner.rules().get("prices", {})
	var lo := float(pr.get("min", 0.5))
	var hi := float(pr.get("max", 2.0))
	var out := {}
	if chronicle != null and chronicle.has_method(&"get_settlement_prices"):
		var pb: Variant = chronicle.call(&"get_settlement_prices", int(rec.get("settlement_id", 0)))
		if pb is Dictionary and (pb as Dictionary).get("goods") is Array:
			for gv: Variant in (pb as Dictionary)["goods"]:
				if not (gv is Dictionary):
					continue
				var gd: Dictionary = gv
				var tok := String(gd.get("core_token", gd.get("theme_id", ""))).to_lower()
				var base := float(gd.get("base", 0.0))
				var ratio := float(gd.get("index_ratio", (float(gd.get("price", 0.0)) / base) if base > 0.0 else 0.0))
				if tok != "" and is_finite(ratio) and ratio > 0.0:
					out[tok] = clampf(ratio, lo, hi)
		if not out.is_empty():
			return out
	var adj_a: Array = pr.get("wealth_adj", [1.0, 1.0, 1.0, 1.0])
	var adj := float(adj_a[clampi(int(rec.get("wealth", 1)), 0, 3)])
	var own: Array = rec.get("goods", [])
	var universe := {}
	for t: Dictionary in SettlementPlanner.rules().get("trades", []):
		for g: Variant in t.get("goods", []):
			universe[String(g)] = true
	for g: Variant in own:
		universe[String(g)] = true
	var keys: Array = universe.keys()
	keys.sort()
	for g: String in keys:
		var m := float(pr.get("own_goods", 0.8)) if g in own else float(pr.get("other_goods", 1.1))
		out[g] = clampf(snappedf(m * adj, 0.01), lo, hi)
	return out


# ------------------------------------------------------------------ talk

static func _dir8(d: Vector2) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _dir8_q127(d)
	ValleyLife.QE("settlement_people._dir8", _qt)
	return _qr


static func _dir8_q127(d: Vector2) -> String:
	# North is -y (Godot's forward). Octant by ratio, no trig.
	var ax := absf(d.x)
	var ay := absf(d.y)
	var ns := "n" if d.y < 0.0 else "s"
	var ew := "e" if d.x >= 0.0 else "w"
	if ay > ax * 2.0:
		return ns
	if ax > ay * 2.0:
		return ew
	return ns + ew


static func _trade_name(rec: Dictionary, key: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _trade_name_q127(rec, key)
	ValleyLife.QE("settlement_people._trade_name", _qt)
	return _qr


static func _trade_name_q127(rec: Dictionary, key: String) -> String:
	var names: Dictionary = SettlementPlanner.rules().get("names", {})
	return String((names.get(key, {}) as Dictionary).get(String(rec.get(key, "")), String(rec.get(key, ""))))


static func _goods_name(rec: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _goods_name_q127(rec)
	ValleyLife.QE("settlement_people._goods_name", _qt)
	return _qr


static func _goods_name_q127(rec: Dictionary) -> String:
	var g: Array = rec.get("goods", [])
	if g.is_empty():
		return _trade_name(rec, "trade")
	var gn: Dictionary = _data(TALK_REL).get("goods_names", {})
	return String(gn.get(String(g[0]), String(g[0]).replace("_", " ")))


## How a settlement calls another: by name, or by its people and direction when it has none.
static func neighbour_label(rec: Dictionary, other: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = neighbour_label_q127(rec, other)
	ValleyLife.QE("settlement_people.neighbour_label", _qt)
	return _qr


static func neighbour_label_q127(rec: Dictionary, other: Dictionary) -> String:
	var tk := _data(TALK_REL)
	var nm := String(other.get("name", ""))
	if nm != "":
		return nm
	var folk := String((tk.get("folk", {}) as Dictionary).get(String(other.get("trade", "")), "folk"))
	var dir := String((tk.get("directions", {}) as Dictionary).get(_dir8(Vector2(other["pos"]) - Vector2(rec["pos"])), ""))
	return "the %s to the %s" % [folk, dir]


static func nearest(rec: Dictionary, all_recs: Array, count := 2) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = nearest_q127(rec, all_recs, count)
	ValleyLife.QE("settlement_people.nearest", _qt)
	return _qr


static func nearest_q127(rec: Dictionary, all_recs: Array, count := 2) -> Array:
	var cand: Array = []
	for o: Dictionary in all_recs:
		if String(o["id"]) != String(rec["id"]):
			cand.append([Vector2(o["pos"]).distance_squared_to(rec["pos"]), String(o["id"]), o])
	cand.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out: Array = []
	for i in mini(count, cand.size()):
		out.append(cand[i][2])
	return out


static func _fill(t: String, tok: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _fill_q127(t, tok)
	ValleyLife.QE("settlement_people._fill", _qt)
	return _qr


static func _fill_q127(t: String, tok: Dictionary) -> String:
	for k: String in tok:
		t = t.replace("#%s#" % k, String(tok[k]))
	return t


static func talk(rec: Dictionary, all_recs: Array, seed: int) -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = talk_q127(rec, all_recs, seed)
	ValleyLife.QE("settlement_people.talk", _qt)
	return _qr


static func talk_q127(rec: Dictionary, all_recs: Array, seed: int) -> Array[String]:
	var tk := _data(TALK_REL)
	var ent := _ent(rec)
	var cr: Array = tk.get("count", [4, 8])
	var want := RealmRng.draw_int_range(seed, ent, S_TALK, 1, 0, int(cr[0]), int(cr[1]))
	var nb := nearest(rec, all_recs, 2)
	var tok := {"place": String(rec.get("name", "")) if String(rec.get("name", "")) != "" else String(tk.get("unnamed_place", "this place")),
		"trade": _trade_name(rec, "trade"), "centre": _trade_name(rec, "centre"), "goods": _goods_name(rec),
		"folk": String((tk.get("folk", {}) as Dictionary).get(String(rec.get("trade", "")), "folk"))}
	var pool: Array = []     # [sort key, text]
	var n := 0
	for t: Variant in tk.get("place", []):
		pool.append([RealmRng.draw_f01(seed, ent, S_TALK, 10, n), _fill(String(t), tok), 0])
		n += 1
	var wl: Array = (tk.get("wealth", []) as Array)[clampi(int(rec.get("wealth", 1)), 0, 3)]
	for t: Variant in wl:
		pool.append([RealmRng.draw_f01(seed, ent, S_TALK, 11, n), _fill(String(t), tok), 0])
		n += 1
	for t: Variant in tk.get("rumour", []):
		pool.append([RealmRng.draw_f01(seed, ent, S_TALK, 12, n), _fill(String(t), tok), 0])
		n += 1
	# Neighbour lines come first in the draw: at least one per neighbour.
	var nlines: Array = []
	for ni in nb.size():
		var o: Dictionary = nb[ni]
		var t2 := tok.duplicate()
		t2["neighbour"] = neighbour_label(rec, o)
		t2["neighbour_trade"] = String((tk.get("folk", {}) as Dictionary).get(String(o.get("trade", "")), "folk"))
		t2["neighbour_goods"] = _goods_name(o)
		t2["direction"] = String((tk.get("directions", {}) as Dictionary).get(_dir8(Vector2(o["pos"]) - Vector2(rec["pos"])), ""))
		var src: Array = (tk.get("neighbour", []) as Array).duplicate()
		if String(o.get("name", "")) != "":
			src.append_array(tk.get("neighbour_dir", []))
		for ti in src.size():
			nlines.append([RealmRng.draw_f01(seed, ent, S_TALK, 20 + ni, ti), _fill(String(src[ti]), t2), ni])
	nlines.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	pool.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var out: Array[String] = []
	var used_nb := {}
	for l: Array in nlines:
		if not used_nb.has(l[2]) and out.size() < want:
			used_nb[l[2]] = true
			out.append(l[1])
	for l: Array in pool:
		if out.size() >= want:
			break
		out.append(l[1])
	# Spread the neighbour talk through the list rather than leading with it.
	var order: Array = []
	for i in out.size():
		order.append([RealmRng.draw_f01(seed, ent, S_TALK, 30, i), out[i]])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	out.clear()
	for o2: Array in order:
		out.append(o2[1])
	return out


# ------------------------------------------------------------------ level of detail

## "live" when any viewer position (Vector2 or Vector3, world metres, x/z plane) is within near_m of the settlement.
static func lod(rec: Dictionary, viewer_positions: Array, near_m := 300.0) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = lod_q127(rec, viewer_positions, near_m)
	ValleyLife.QE("settlement_people.lod", _qt)
	return _qr


static func lod_q127(rec: Dictionary, viewer_positions: Array, near_m := 300.0) -> String:
	var c: Vector2 = rec["pos"]
	for v: Variant in viewer_positions:
		var p := Vector2.ZERO
		if v is Vector3:
			p = Vector2((v as Vector3).x, (v as Vector3).z)
		elif v is Vector2:
			p = v
		else:
			continue
		if p.distance_squared_to(c) <= near_m * near_m:
			return "live"
	return "far"
