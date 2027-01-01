class_name TownModel
extends RefCounted
## Cloud CT: the pure rules of a town's businesses (docs/cloud/ct/TOWN_LIFE.md). No node, no session: a town record
## and a business's saved state in, records and outcomes out, so the model test runs it without a world.
##
## A town record: {sid (stable key), entity (int, the RNG entity), name, tier, wealth 0..3, culture, family (the
## culture's style family), trades [..], facts {coast, river, temple, garrison, ..: bool}, crises [..],
## buildings [{id, type, pos (Vector3), district}], places [{kind, pos (Vector3)}] (fixed, Belorgard's)}.
## A business record: {bid, kind, sid, index, name, keeper, staff [{name, role, shift}], wealth, culture, family,
## building_id, pos, why}.
## A business's state (per player slot, TownLifeLog): {stock {id: n}, till, day, friend, done {act: day}, serial, debt}.
##
## Regulated, disruptable, bounded (VISION 2.1): each business's shelves and till have a mean (its stock rows, its
## wealth, its culture); each day they move `restock.toward_mean_per_day` of the way back to it (the loop); a crisis
## (siege, fire, plague, famine, war, unrest) moves the mean and the hours and prices while it lasts, never the loop;
## prices stay inside `price_band` of the row's price; friendship is clamped to friend.min..max.

const BP := 10000


# ------------------------------------------------------------------ which businesses a town has

## The businesses of `town`, in kinds_order. Fixed places first (Belorgard's), then one per building whose type can
## host a kind the town may have, up to the tier's kinds_max; a kind with no building of its type takes a free
## frontage building when its file says `frontage: true`. Each one says why it is here (its `why` words, filled).
## A house that burnt down since (`fallen`, TownSizes.from_record) moves its own trade and no other: the town is planned as it stood, and only
## what was in a ruin looks for the next free house; with none free it is gone until the house stands again.
static func plan_town(seed: int, town: Dictionary) -> Array:
	var fallen: Array = town.get("fallen", []) as Array
	if fallen.is_empty():
		return _plan(seed, town)
	var bs: Array = town.get("buildings", []) as Array
	var whole: Array = bs.duplicate()
	var down := {}
	for f: Dictionary in fallen:
		down[String(f["id"])] = true
		var at := 0
		for i in whole.size():                            # behind the last house that was laid before it
			if (f["before"] as Array).has(String(whole[i]["id"])) or down.has(String(whole[i]["id"])):
				at = i + 1
		whole.insert(at, f)
	var out: Array = []
	var homeless: Array = []
	var used_b := {}
	for z: Dictionary in _plan(seed, town.merged({"buildings": whole}, true)):
		if down.has(String(z["building_id"])):
			homeless.append([out.size(), z])
		else:
			used_b[String(z["building_id"])] = true
		out.append(z)
	var must := duties_of(seed, town)
	for h: Array in homeless:
		var z: Dictionary = h[1]
		var pick := {}
		for pass_i in 3:
			pick = _house_for(town, String(z["kind"]), bs, used_b, pass_i, String(z["kind"]) in must) if pick.is_empty() else pick
		if pick.is_empty():
			out[h[0]] = {}
			continue
		used_b[String(pick["id"])] = true
		var tail := String(z["bid"]).trim_prefix("%s:%s" % [z["sid"], z["kind"]]).trim_prefix(":")
		out[h[0]] = _make(seed, town, String(z["kind"]), int(z["index"]), String(pick["id"]), pick.get("pos", Vector3.ZERO), int(tail) if tail != "" else 1, out.slice(0, h[0]).filter(func(o: Dictionary) -> bool: return not o.is_empty()))
	return out.filter(func(o: Dictionary) -> bool: return not o.is_empty())


static func _plan(seed: int, town: Dictionary) -> Array:
	var top := TownCatalog.top()
	var tiers: Dictionary = top.get("tiers", {}) as Dictionary
	var ti := maxi(0, TownCatalog.tier_index(String(town.get("tier", "village"))))
	var cap := int((tiers.get("kinds_max", [8]) as Array)[mini(ti, (tiers.get("kinds_max", [8]) as Array).size() - 1)])
	var allowed: Array[String] = []
	# A trade kept only in its own house (`over_cap`: the cooper, the glassworks) takes no place under the cap from one that
	# needs a shop front (the bathhouse, the arena): _keep_the_rest opens every such house after them.
	var own := bool(town.get("own_people", false))
	for id: String in TownCatalog.kind_ids():
		if may_have(seed, town, id) and not (own and bool(TownCatalog.kind(id).get("over_cap", false))):
			allowed.append(id)
	var out: Array = []
	var used_b: Dictionary = {}
	var have: Dictionary = {}
	for pl_v: Variant in (town.get("places", []) as Array):
		var pl: Dictionary = pl_v
		var kid := String(pl.get("kind", ""))
		if TownCatalog.kind(kid).is_empty() or have.has(kid):
			continue
		out.append(_known_house(_make(seed, town, kid, out.size(), String(pl.get("building_id", "place:" + kid)), pl.get("pos", Vector3.ZERO)), pl.get("house", {})))
		have[kid] = true
	var bs: Array = town.get("buildings", []) as Array
	if allowed.size() > cap - out.size():
		allowed = _by_lot(seed, town, allowed)
	var must := duties_of(seed, town, have)
	for kid: String in must:
		allowed.erase(kid)
	if bool(town.get("own_houses", false)):           # who lives in a house of its own or nowhere takes it first: the bank, before the money changer
		allowed.assign(allowed.filter(func(k: String) -> bool: return needs_house(town, k)) + allowed.filter(func(k: String) -> bool: return not needs_house(town, k)))
	# Three passes, so a building goes to the kind it was built for: first each kind at a building of its first-named
	# type (a gaming house's own hall, before a tavern that could also use it), then at any of its types, then at a
	# free frontage (a shop front in its districts).
	# What the town may not be without is housed first.
	for turn in 6:
		var pass_i := turn % 3
		for kid: String in (must if turn < 3 else allowed):
			if out.size() >= cap and turn > 2:
				break
			if have.has(kid):
				continue
			var pick := _house_for(town, kid, bs, used_b, pass_i, kid in must)
			if pick.is_empty():
				continue
			used_b[String(pick.get("id", ""))] = true
			out.append(_make(seed, town, kid, out.size(), String(pick.get("id", "")), pick.get("pos", Vector3.ZERO)))
			have[kid] = true
	if own:
		_keep_the_rest(seed, town, bs, used_b, have, out)
	return out


## Whether the kind stands in a house of its own type or not at all (town_life.json own_house_kinds: no arena in a home), in a place whose public
## houses follow its people (PlaceWorks).
static func needs_house(town: Dictionary, id: String) -> bool:
	var top := TownCatalog.top()
	return bool(town.get("own_houses", false)) and (id in (top.get("own_house_kinds", []) as Array) or bool(town.get("quarters", false)) and id in (top.get("own_house_kinds_quarters", []) as Array))


## The free house of `bs` that kind `kid` takes in the pass `pass_i`: one of its first-named type, one of any of its types or roles, a shop front.
static func _house_for(town: Dictionary, kid: String, bs: Array, used_b: Dictionary, pass_i: int, needed: bool) -> Dictionary:
	var k := TownCatalog.kind(kid)
	var types: Array = k.get("types", []) as Array
	var roles: Array = k.get("roles", []) as Array
	if pass_i < 2:
		for b: Dictionary in bs:
			if used_b.has(String(b.get("id", ""))):
				continue
			var bt := String(b.get("type", ""))
			var br := String(b.get("role", ""))
			if (pass_i == 0 and not types.is_empty() and bt == String(types[0])) or (pass_i == 1 and (bt in types or (br != "" and br in roles))):
				return b
	elif bool(k.get("frontage", true)) and not needs_house(town, kid):
		var top := TownCatalog.top()
		var pick := _frontage(bs, used_b, top.get("frontage_types", []) as Array, k.get("districts", []) as Array)
		if pick.is_empty():
			pick = _frontage_by_role(bs, used_b, top.get("frontage_roles", []) as Array, k.get("districts", []) as Array)
		if pick.is_empty() and needed:                    # not every people builds shop fronts: its keeper's own home
			for b2: Dictionary in bs:
				if String(b2.get("role", "")) == "home" and not used_b.has(String(b2.get("id", ""))):
					return b2
		return pick
	return {}


## Whether a building of any of the kind's types stands in `town`: a kind that takes no shop front needs one.
static func _has_house(town: Dictionary, id: String) -> bool:
	var types: Array = TownCatalog.kind(id).get("types", []) as Array
	for b: Dictionary in (town.get("buildings", []) as Array):
		if String(b.get("type", "")) in types:
			return true
	return false


## No house of a trade stands dark in a generated town (INBOX 19:10 ET item 2), whatever the tier's cap: each workplace
## still free goes to a kind the town has not yet, else to a second of a kind it has (`second_houses`: kinds with no
## record of their own per town), by its type. What is left has a type no kind names.
static func _keep_the_rest(seed: int, town: Dictionary, bs: Array, used_b: Dictionary, have: Dictionary, out: Array) -> void:
	var top := TownCatalog.top()
	var roles: Array = top.get("work_roles", []) as Array
	var seconds: Array = top.get("second_houses", []) as Array
	var ti := TownCatalog.tier_index(String(town.get("tier", "village")))
	var count: Dictionary = {}
	for b_v: Variant in bs:
		var b: Dictionary = b_v
		if used_b.has(String(b.get("id", ""))) or not (String(b.get("role", "")) in roles):
			continue
		var pick := ""
		# A trade the town has not yet and is big enough for; else a second house of one it has; else any trade of that
		# house: a village with a lock-up has its turnkey.
		for step in 3:
			for kid: String in TownCatalog.kind_ids():
				if pick != "" or have.has(kid) != (step == 1) or (step == 1 and not (kid in seconds)):
					continue
				var types: Array = TownCatalog.kind(kid).get("types", []) as Array
				if step == 0 and ti < TownCatalog.tier_index(String(TownCatalog.kind(kid).get("tier_min", "hamlet"))) and String(b.get("type", "")) != String(types[0]):
					continue
				if String(b.get("type", "")) in types:
					pick = kid
		if pick != "" and bool(town.get("own_houses", false)) and not have.has(pick):      # whose house it is first: a council hall is no academy
			for kid2: String in TownCatalog.kind_ids():
				var types2: Array = TownCatalog.kind(kid2).get("types", []) as Array
				if not have.has(kid2) and String(b["type"]) in types2 and types2.find(String(b["type"])) < (TownCatalog.kind(pick)["types"] as Array).find(String(b["type"])):
					pick = kid2
		if pick == "":
			continue
		used_b[String(b.get("id", ""))] = true
		count[pick] = int(count.get(pick, 1 if have.has(pick) else 0)) + 1
		have[pick] = true
		out.append(_make(seed, town, pick, out.size(), String(b.get("id", "")), b.get("pos", Vector3.ZERO), int(count[pick]), out))


static var planted_dark := false        # tests: a house of its own is no reason

## The kinds this town may not be without (town_life.json duties, those of the largest tier not above its own), less what it `have`s.
static func duties_of(seed: int, town: Dictionary, have := {}) -> Array[String]:
	var out: Array[String] = []
	var all: Dictionary = TownCatalog.top().get("duties_quarters" if bool(town.get("quarters", false)) else "duties", {}) as Dictionary
	var ti := TownCatalog.tier_index(String(town.get("tier", "village")))
	var rows: Array = []
	for t: String in all:
		if all[t] is Array and TownCatalog.tier_index(t) <= ti:
			rows = all[t]
	for row_v: Variant in rows:
		var row: Array = row_v
		if row.any(func(k: Variant) -> bool: return have.has(String(k)) or String(k) in out):
			continue
		var pick := ""
		for k_v: Variant in row:
			if not TownCatalog.kind(String(k_v)).is_empty() and (pick == "" or may_have(seed, town, String(k_v)) and not may_have(seed, town, pick)):
				pick = String(k_v)
		if pick != "":
			out.append(pick)
	# In a place of quarters the smith, the stable and the watch come with a house of their own or not at all: where that house has come, it
	# is kept, however rare the trade is elsewhere (five villages had a barn and nobody who kept horses in it).
	if bool(town.get("quarters", false)) and not planted_dark:
		for k2: Variant in TownCatalog.top().get("own_house_kinds_quarters", []) as Array:
			var id := String(k2)
			if not have.has(id) and not out.has(id) and ti >= TownCatalog.tier_index(String(TownCatalog.kind(id).get("tier_min", "hamlet"))) and _has_house(town, id):
				out.append(id)
	return out


## Allowed kinds beyond the cap: the always-kinds first, the rest by their place in kinds_order plus a seeded lot per
## town, so two villages with the same buildings do not keep the same eight kinds (no kind is in every town).
static func _by_lot(seed: int, town: Dictionary, ids: Array[String]) -> Array[String]:
	var always: Array = TownCatalog.top().get("always_kinds", []) as Array
	var ent := int(town.get("entity", 0))
	var order := TownCatalog.kind_ids()
	var head: Array[String] = []
	var rest: Array = []
	# A kind whose own house stands in the town (a chapel, a smithy: not a shop front any kind could take) comes before
	# the kinds that would need a shop front, so a town at its cap does not leave its chapel without a priest.
	var built: Dictionary = {}
	var fr: Array = TownCatalog.top().get("frontage_types", []) as Array
	for b_v: Variant in (town.get("buildings", []) as Array):
		var bt := String((b_v as Dictionary).get("type", ""))
		if not (bt in fr):
			built[bt] = true
	for id: String in ids:
		if id in always:
			head.append(id)
		else:
			var i := order.find(id)
			var own_house := false
			for t: Variant in (TownCatalog.kind(id).get("types", []) as Array):
				own_house = own_house or built.has(String(t))
			rest.append([(0.0 if own_house else 1.0) + 0.5 * float(i) / float(maxi(1, order.size())) + RealmRng.draw_f01(seed, _mix(ent, id), RealmRng.STREAM_TWN_LIFE, 0x53, 0), id])
	rest.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for r: Array in rest:
		head.append(String(r[1]))
	return head


## A free frontage building for a kind with no building of its own type: the first of `fr`'s types (in that order of
## preference) standing in one of the kind's `districts`, else anywhere.
static func _frontage(bs: Array, used_b: Dictionary, fr: Array, districts: Array) -> Dictionary:
	for pass_i in 2:
		for t_v: Variant in fr:
			for b_v: Variant in bs:
				var b: Dictionary = b_v
				if used_b.has(String(b.get("id", ""))) or String(b.get("type", "")) != String(t_v):
					continue
				if pass_i == 0 and not districts.is_empty() and not (String(b.get("district", "")) in districts):
					continue
				return b
	return {}


## A free building of one of `roles` (a generated town's homes in its culture's own house types), in the kind's
## `districts` first; the planner lays the old core first, so the first free one is the nearest the heart of town.
static func _frontage_by_role(bs: Array, used_b: Dictionary, roles: Array, districts: Array) -> Dictionary:
	if roles.is_empty():
		return {}
	for pass_i in 2:
		for b_v: Variant in bs:
			var b: Dictionary = b_v
			if used_b.has(String(b.get("id", ""))) or not (String(b.get("role", "")) in roles):
				continue
			if pass_i == 0 and not districts.is_empty() and not (String(b.get("district", "")) in districts):
				continue
			return b
	return {}


## Whether a generated town (`own_people`) stands with a house raised for kind `id` (a building of the kind's
## first-named type): the planner put the brewery there for the world's reasons, so it has a brewer.
static func built_for(town: Dictionary, id: String) -> bool:
	var types: Array = TownCatalog.kind(id).get("types", []) as Array
	if types.is_empty() or not bool(town.get("own_people", false)):
		return false
	for b: Dictionary in (town.get("buildings", []) as Array):
		if String(b.get("type", "")) == String(types[0]):
			return true
	return false


## Whether `town` may have kind `id`: its tier, then a house raised for it (a reason by itself), else its wealth, its
## trades and its facts (the Chronicle's reasons) and a seeded rarity draw for kinds that are not in every town that
## could have them.
static func may_have(seed: int, town: Dictionary, id: String) -> bool:
	var k := TownCatalog.kind(id)
	if k.is_empty():
		return false
	if TownCatalog.tier_index(String(town.get("tier", "village"))) < TownCatalog.tier_index(String(k.get("tier_min", "hamlet"))):
		return false
	if built_for(town, id):
		return true
	if (needs_house(town, id) or not bool(k.get("frontage", true))) and not _has_house(town, id):
		return false
	var nd: Dictionary = k.get("needs", {}) as Dictionary
	if int(town.get("wealth", 1)) < int(nd.get("wealth_min", 0)):
		return false
	var tr: Array = nd.get("trades_any", []) as Array
	if not tr.is_empty():
		var hit := false
		for t_v: Variant in (town.get("trades", []) as Array):
			if t_v in tr:
				hit = true
		if not hit:
			return false
	var facts: Dictionary = town.get("facts", {}) as Dictionary
	for f: String in (nd.get("facts", []) as Array):
		if not bool(facts.get(f, false)):
			return false
	var tiers: Dictionary = TownCatalog.top().get("tiers", {}) as Dictionary
	var rs: Array = tiers.get("rarity_scale", []) as Array
	var ti := TownCatalog.tier_index(String(town.get("tier", "village")))
	var rare := float(k.get("rarity", 0.0)) * (float(rs[clampi(ti, 0, rs.size() - 1)]) if not rs.is_empty() and ti >= 0 else 1.0)
	if rare > 0.0:
		var ent := int(town.get("entity", 0))
		# Mixed through the string hash: neighbouring settlement ids draw close numbers on the raw entity.
		if RealmRng.draw_f01(seed, _mix(ent, id), RealmRng.STREAM_TWN_LIFE, 0x52, 0) < rare:
			return false
	return true


## The business of kind `kid` in a building. `nth` 2 and up: the town's second house of that trade, with its own id, people
## and a name none of `others` has.
static func _make(seed: int, town: Dictionary, kid: String, index: int, building_id: String, pos: Variant, nth := 1, others: Array = []) -> Dictionary:
	var k := TownCatalog.kind(kid)
	var ent := int(town.get("entity", 0))
	var place := TownCatalog.kind_ids().find(kid)
	if place < 0:           # who comes on market day stands in no list of houses
		place = 500 + (TownVisitors.cfg().get("order", []) as Array).find(kid)
	var key := place + 1 + (nth - 1) * 1000
	var names := _names_pool()
	var fam := String(RealmRng.pick_from(names[1], seed, ent, RealmRng.STREAM_TWN_LIFE, key, 0))
	# A generated town's own people (`own_people`): the folk the settlement's cast puts in this building keep it, by
	# their names; more hands come from the culture's own name rules. Belorgard and synthetic towns keep the pool.
	var own := bool(town.get("own_people", false))
	var cul := String(town.get("culture", ""))
	var locals: Array = ((town.get("people", {}) as Dictionary).get(building_id, []) as Array).duplicate() if own else []
	if own:
		for li in locals.size():   # some cultures' names carry a marker before an epithet ("Blignik ~the Loud")
			locals[li] = String(locals[li]).replace("~", "").replace("  ", " ").strip_edges()
		# The shop's name goes by the keeper's given name when the town's own folk keep it ("Dagna's"), since not
		# every culture's names end in a family ("of Toraedor", "the Loud").
		fam = String(locals[0]).get_slice(" ", 0) if not locals.is_empty() \
			else SettlementPeople._name(cul, "family", seed, ent * 131 + 70000 + key)
	var staff: Array = []
	var si := 0
	for st_v: Variant in (k.get("staff", []) as Array):
		var st: Dictionary = st_v
		var n_v: Variant = st.get("n", 1)
		var n := int(n_v) if not (n_v is Array) else RealmRng.draw_int_range(seed, ent, RealmRng.STREAM_TWN_LIFE, key * 16 + si, 1, int(n_v[0]), int(n_v[1]))
		for i in n:
			var nm0 := ""
			if own and not locals.is_empty():
				nm0 = String(locals.pop_front())
			elif own:
				var given0 := SettlementPeople._name(cul, "given_f" if (si + i) % 2 == 1 else "given_m", seed, ent * 131 + 71000 + key * 64 + si * 8 + i)
				nm0 = "%s %s" % [given0, fam] if staff.is_empty() else given0
			else:
				var given := String(RealmRng.pick_from(names[0], seed, ent, RealmRng.STREAM_TWN_LIFE, key * 64 + si * 8 + i, 2))
				nm0 = "%s %s" % [given, fam] if staff.is_empty() else given
			staff.append({"name": nm0, "role": String(st.get("role", "")), "shift": String(st.get("shift", "day"))})
		si += 1
	var keeper := String((staff[0] as Dictionary)["name"]) if not staff.is_empty() else fam
	if own and not staff.is_empty():       # whoever of the town keeps it, by the given name: "Saint van Rietveen's" is no saint
		fam = keeper.get_slice(" ", 0)
	var forms: Array = (k.get("words", {}) as Dictionary).get("names", ["{owner}"]) as Array
	if bool(town.get("own_houses", false)):             # a people's own name for its own house: the chief's hall is no moot hall
		forms = ((TownCatalog.top().get("names_by_people", {}) as Dictionary).get(kid, {}) as Dictionary).get(cul, forms)
	var form := String(RealmRng.pick_from(forms, seed, ent, RealmRng.STREAM_TWN_LIFE, key, 3))
	var nm := fill(form, {"owner": fam, "town": String(town.get("name", ""))})
	if nth > 1:
		var first := maxi(0, forms.find(form))
		for i in forms.size():
			nm = fill(String(forms[(first + i) % forms.size()]), {"owner": fam, "town": String(town.get("name", ""))})
			if not others.any(func(o: Dictionary) -> bool: return String(o["name"]) == nm):
				break
	var why := fill(String(k.get("why", "")), {"town": String(town.get("name", ""))})
	return {"bid": "%s:%s" % [String(town.get("sid", "")), kid] + (":%d" % nth if nth > 1 else ""), "kind": kid, "sid": String(town.get("sid", "")), "index": index,
		"name": nm, "keeper": keeper, "staff": staff, "wealth": clampi(int(town.get("wealth", 1)), 0, 3),
		"culture": String(town.get("culture", "")), "family": String(town.get("family", "")), "building_id": building_id,
		"pos": pos if pos is Vector3 else Vector3.ZERO, "why": why, "town": String(town.get("name", ""))}


## A place that is a house the town knows already (town_life.json valley.places `house`): its own name and keeper stand in place of the
## drawn ones (QA H6: the Flagon's bar opened "The Crossed Keys", another keeper's). What was drawn beside them, and the id, stay.
static func _known_house(b: Dictionary, house: Dictionary) -> Dictionary:
	if house.is_empty():
		return b
	b["house"] = String(house["of"])
	b["name"] = String(house["name"])
	b["keeper"] = String(house["keeper"])
	b["keeper_key"] = String(house["keeper_key"])
	if not (b["staff"] as Array).is_empty():
		(b["staff"] as Array)[0]["name"] = b["keeper"]
	return b


static func _names_pool() -> Array:
	var rn: Dictionary = AiData.load_doc("ambient_barks").get("road_names", {}) as Dictionary
	return [rn.get("given", ["Aldous"]) as Array, rn.get("family", ["Ashby"]) as Array]


# ------------------------------------------------------------------ hours

## {open, close} of a business today: the kind's, a crisis's over it (the first crisis in crisis_order that names
## hours), and a rhythm override (`rhythm.hours[kind]`, TownRhythm's market days and curfew) last.
static func hours_of(biz: Dictionary, crises: Array = [], rhythm: Dictionary = {}) -> Dictionary:
	var k := TownCatalog.kind(String(biz.get("kind", "")))
	var h: Dictionary = (k.get("hours", {"open": 8, "close": 18}) as Dictionary).duplicate()
	for c: String in _ordered(crises):
		var cr: Dictionary = (k.get("crisis", {}) as Dictionary).get(c, {}) as Dictionary
		if cr.has("hours"):
			h = (cr["hours"] as Dictionary).duplicate()
			break
	var rh: Variant = (rhythm.get("hours", {}) as Dictionary).get(String(biz.get("kind", "")), null)
	if rh is Dictionary:
		h = (rh as Dictionary).duplicate()
	return h


## Open at `hour` (0..24, fractional)? open == close, or 0..24, means always; close < open runs past midnight.
static func is_open(biz: Dictionary, hour: float, crises: Array = [], rhythm: Dictionary = {}) -> bool:
	var h := hours_of(biz, crises, rhythm)
	var o := float(h.get("open", 0))
	var c := float(h.get("close", 24))
	if bool(h.get("shut", false)):
		return false
	if o == c or (o <= 0.0 and c >= 24.0):
		return true
	var x := fposmod(hour + 0.01, 24.0)   # waking at 06:59.99 for a 07:00 opening is 07:00
	if o < c:
		return x >= o and x < c
	return x >= o or x < c


# ------------------------------------------------------------------ stock and prices

## The rows a business sells today: the kind's stock, its wealth row's add/drop, its culture's (by culture id, then
## style family) add/drop, each crisis's drop. {id: row}, in order.
static func rows_of(biz: Dictionary, crises: Array = []) -> Array:
	var k := TownCatalog.kind(String(biz.get("kind", "")))
	var rows: Array = (k.get("stock", []) as Array).duplicate(true)
	var drops: Array = []
	var w := _wealth_row(k, int(biz.get("wealth", 1)))
	rows.append_array((w.get("add", []) as Array).duplicate(true))
	if bool(biz.get("fair", false)) and k.has("rare"):      # what a trader from away brings to a fair and to no market
		rows.append((k["rare"] as Dictionary).duplicate(true))
	drops.append_array(w.get("drop", []) as Array)
	var cu := _culture_row(k, biz)
	rows.append_array((cu.get("add", []) as Array).duplicate(true))
	drops.append_array(cu.get("drop", []) as Array)
	for c: String in crises:
		drops.append_array(((k.get("crisis", {}) as Dictionary).get(c, {}) as Dictionary).get("drop", []) as Array)
	var out: Array = []
	for r: Dictionary in rows:
		if not (String(r.get("id", "")) in drops):
			out.append(r)
	return out


static func row_of(biz: Dictionary, id: String, crises: Array = []) -> Dictionary:
	for r: Dictionary in rows_of(biz, crises):
		if String(r["id"]) == id:
			return r
	return {}


## The mean stock of each row (its seeded qty times the wealth, culture and crisis stock_bp): {id: n}.
static func stock_mean(seed: int, biz: Dictionary, crises: Array = []) -> Dictionary:
	var k := TownCatalog.kind(String(biz.get("kind", "")))
	var bp := _bp(k, biz, crises, "stock_bp")
	var out: Dictionary = {}
	var i := 0
	for r: Dictionary in rows_of(biz, crises):
		var q: Array = r.get("qty", [1, 1]) as Array
		var base := RealmRng.draw_int_range(seed, _ent(biz), RealmRng.STREAM_TWN_LIFE, 0x5700 + i, 4, int(q[0]), int(q[1]))
		out[String(r["id"])] = maxi(0 if int(q[1]) == 0 else 1, (base * bp) / BP) if int(q[1]) > 0 else 0
		i += 1
	return out


static func till_mean(biz: Dictionary) -> int:
	var t: Array = TownCatalog.kind(String(biz.get("kind", ""))).get("till", [100, 200, 400, 800]) as Array
	return int(t[clampi(int(biz.get("wealth", 1)), 0, t.size() - 1)]) if not t.is_empty() else 0


## A fresh state for a business: shelves and till at their mean.
static func fresh_state(seed: int, biz: Dictionary, day: int, crises: Array = []) -> Dictionary:
	return {"stock": stock_mean(seed, biz, crises), "till": till_mean(biz), "day": day, "friend": 0, "done": {}, "serial": 0, "debt": 0}


## The loop back: each day since st.day moves every shelf and the till `toward_mean_per_day` of the way to the mean
## (at least one unit while it is off the mean). Rows no longer sold (a crisis dropped them) empty the same way.
static func restock(seed: int, biz: Dictionary, st: Dictionary, day: int, crises: Array = []) -> void:
	var days := day - int(st.get("day", day))
	if days <= 0:
		st["day"] = maxi(int(st.get("day", day)), day) if days < 0 else day
		return
	var rs := TownCatalog.top().get("restock", {}) as Dictionary
	var f := clampf(float(rs.get("toward_mean_per_day", 0.34)), 0.0, 1.0)
	var ft := clampf(float(rs.get("till_toward_mean_per_day", 0.5)), 0.0, 1.0)
	var mean := stock_mean(seed, biz, crises)
	var stock: Dictionary = st.get("stock", {}) as Dictionary
	for id: String in mean.keys():
		if not stock.has(id):
			stock[id] = 0
	for _d in mini(days, 30):
		for id: String in stock.keys():
			var m := int(mean.get(id, 0))
			stock[id] = _toward(int(stock[id]), m, f)
		st["till"] = _toward(int(st.get("till", 0)), till_mean(biz), ft)
	st["stock"] = stock
	st["day"] = day


static func _toward(v: int, m: int, f: float) -> int:
	if v == m:
		return v
	var step := maxi(1, roundi(absf(float(m - v)) * f))
	return mini(v + step, m) if v < m else maxi(v - step, m)


## What `row` costs this player now: its price times the wealth, culture and crisis price_bp, less the friend's
## discount and the haggle buff (`buffs` holds buff ids), with `extra_bp` added (a town's mark), inside price_band. At least 1.
static func price_of(biz: Dictionary, row: Dictionary, crises: Array = [], friend := 0, buffs: Array = [], extra_bp := 0) -> int:
	var k := TownCatalog.kind(String(biz.get("kind", "")))
	var p := float(int(row.get("price", 1)))
	var bp := float(_bp(k, biz, crises, "price_bp"))
	var fr := TownCatalog.top().get("friend", {}) as Dictionary
	if friend >= int(fr.get("discount_at", 30)):
		bp -= float(int(fr.get("discount_bp", 1000)))
	bp += float(extra_bp)
	if "haggled" in buffs:
		bp -= 1000.0
	var band: Array = TownCatalog.top().get("price_band", [0.5, 2.5]) as Array
	var m := clampf(bp / float(BP), float(band[0]), float(band[1]))
	return maxi(1, roundi(p * m))


## The product of the wealth, culture and crisis multipliers for `key` (price_bp or stock_bp), in basis points.
static func _bp(k: Dictionary, biz: Dictionary, crises: Array, key: String) -> int:
	var v := BP
	v = (v * int(_wealth_row(k, int(biz.get("wealth", 1))).get(key, BP))) / BP
	v = (v * int(_culture_row(k, biz).get(key, BP))) / BP
	for c: String in crises:
		v = (v * int(((k.get("crisis", {}) as Dictionary).get(c, {}) as Dictionary).get(key, BP))) / BP
	return v


static func _wealth_row(k: Dictionary, w: int) -> Dictionary:
	var rows: Array = k.get("wealth", []) as Array
	return rows[clampi(w, 0, rows.size() - 1)] as Dictionary if not rows.is_empty() else {}


static func _culture_row(k: Dictionary, biz: Dictionary) -> Dictionary:
	var c: Dictionary = k.get("culture", {}) as Dictionary
	var by_id: Variant = c.get(String(biz.get("culture", "")), null)
	if by_id is Dictionary:
		return by_id
	var by_fam: Variant = c.get(String(biz.get("family", "")), null)
	return by_fam if by_fam is Dictionary else {}


static func _ordered(crises: Array) -> Array:
	var out: Array = []
	for c_v: Variant in (TownCatalog.top().get("crisis_order", []) as Array):
		if crises.has(c_v):
			out.append(String(c_v))
	return out


## A town's entity and a kind id as one well-spread RNG entity.
static func _mix(ent: int, id: String) -> int:
	return absi(("%d:%s" % [ent, id]).hash())


static func _ent(biz: Dictionary) -> int:
	return absi(String(biz.get("bid", "")).hash())


# ------------------------------------------------------------------ words

## The keeper's greeting today: a crisis line when one is on (the first in crisis_order the kind has words for),
## else a greet line by the culture's words then the kind's, picked by the day.
## `known`: he is no stranger to the house any more (friend_cuts): nobody asks a second time for his name.
static func greeting(biz: Dictionary, crises: Array, day: int, known := false) -> String:
	var k := TownCatalog.kind(String(biz.get("kind", "")))
	var w: Dictionary = k.get("words", {}) as Dictionary
	for c: String in _ordered(crises):
		var line := String((w.get("crisis", {}) as Dictionary).get(c, ""))
		if line != "":
			return line
	var cw: Dictionary = _culture_row(k, biz).get("words", {}) as Dictionary
	var lines: Array = cw.get("greet", w.get("greet", [])) as Array
	if known and not (w.get("known", []) as Array).is_empty():
		lines = w["known"]
	if lines.is_empty():
		return ""
	return String(lines[posmod(day + int(biz.get("index", 0)), lines.size())])


const REGULAR := 10                    # from here on a house knows him (town_life.json friend_cuts, "as a regular")


static func friend_words(friend: int) -> String:
	var t := TownCatalog.top().get("words", {}) as Dictionary
	var ws: Array = t.get("friend_words", []) as Array
	var cuts: Array = t.get("friend_cuts", []) as Array
	var i := 0
	while i < cuts.size() and friend >= int(cuts[i]):
		i += 1
	return String(ws[mini(i, ws.size() - 1)]) if not ws.is_empty() else ""


static func fill(t: String, v: Dictionary) -> String:
	var out := t
	for k: String in v.keys():
		out = out.replace("{" + k + "}", str(v[k]))
	return out


# ------------------------------------------------------------------ acts

## Does this act, effect list or stock row's use put the player to bed for the night?
static func sleeps(v: Variant) -> bool:
	if v is Array:
		return (v as Array).any(func(x: Variant) -> bool: return sleeps(x))
	if v is Dictionary:
		return bool((v as Dictionary).get("sleep", false)) or (v as Dictionary).values().any(func(x: Variant) -> bool: return (x is Array or x is Dictionary) and sleeps(x))
	return false


## Whether a lord's act takes something out of the house for him (cloud W): coin from the till, or goods.
static func takes_dues(act: Dictionary) -> bool:
	return (act.get("effects", []) as Array).any(func(e: Variant) -> bool: return e is Dictionary and ((e as Dictionary).has("till_take") or (e as Dictionary).has("good")))


## Whether an act gives the day's blessing (effect `bless`, TownBlessing): one a day, at whichever shrine.
static func blesses(act: Dictionary) -> bool:
	return (act.get("effects", []) as Array).any(func(e: Variant) -> bool: return e is Dictionary and (e as Dictionary).has("bless"))


## The acts on offer to a player at `biz`: [{act, role}] with role acts | thief | lord | friend. `ctx`: {open (bool),
## friend (int), rank (int), day (int), done {act: day}}. An act already done today (once_per_day) or one that
## needs the door open while it is shut is listed with `enabled` false and a `why`. An act with `crises` [..] is offered
## only while one of those crises is on (ctx.crises: the town's crises today), and not listed otherwise.
static func acts_for(biz: Dictionary, ctx: Dictionary) -> Array:
	var k := TownCatalog.kind(String(biz.get("kind", "")))
	var out: Array = []
	var lst: Array = []
	for a_v: Variant in (k.get("acts", []) as Array):
		lst.append({"act": a_v, "role": "acts"})
	for a_l: Variant in (biz.get("local_acts", []) as Array):   # the one thing only this town has (TownIdentity)
		lst.append({"act": a_l, "role": "acts"})
	for role: String in ["thief", "lord", "friend"]:
		if k.get(role, null) is Dictionary:
			lst.append({"act": k[role], "role": role})
	if not bool(ctx.get("open", true)) and breaks_in(k) and not bool(ctx.get("own", false)):
		lst.append({"act": break_in()["act"], "role": "thief"})
	var day := int(ctx.get("day", 0))
	var done: Dictionary = ctx.get("done", {}) as Dictionary
	for e: Dictionary in lst:
		var a: Dictionary = e["act"]
		var role := String(e["role"])
		if role == "lord" and int(ctx.get("rank", 0)) < int(a.get("rank_min", 3)):
			continue
		if role == "friend" and int(ctx.get("friend", 0)) < int(a.get("min_friend", int((TownCatalog.top().get("friend", {}) as Dictionary).get("favour_at", 50)))):
			continue
		if a.get("crises", null) is Array and not _any_in(a["crises"] as Array, ctx.get("crises", []) as Array):
			continue
		var why := ""
		# QA AUDIT_11 row 2: do not offer rifling a sleeping guest's pack from behind a barred outer door.
		if role == "thief" and String(a.get("id", "")) == "lift_purse" and not bool(ctx.get("open", true)) and not bool(ctx.get("inside", false)):  # theme-lint: ok (catalog action id)
			continue
		if bool(a.get("open_only", true)) and not bool(ctx.get("open", true)):
			if role == "thief":
				continue   # a hand in the till wants a till that is minded: behind a barred door there is only the break-in
			why = "shut"
		elif bool(ctx.get("watched", false)) and String(a.get("id", "")) == String((break_in().get("act", {}) as Dictionary).get("id", "-")):
			why = "watched"
		elif bool(ctx.get("blessed", false)) and blesses(a):
			why = "blessed"
		elif bool(a.get("once_per_day", false)) and ([a.get("id", "")] + (a.get("or", []) as Array)).any(func(x: Variant) -> bool: return int(done.get(String(x), -1)) == day):
			why = "done_today"
		elif role == "lord" and bool(ctx.get("dues_spent", false)) and takes_dues(a):
			why = "dues"
		elif int(a.get("cost", 0)) > int(ctx.get("money", 1 << 30)):
			why = "short"
		elif String(ctx.get("no_bed", "")) != "" and sleeps(a):
			why = "bed"
		elif ctx.has("minute") and not in_its_hours(a, int(ctx["minute"])):
			why = "night"
		out.append({"act": a, "role": role, "enabled": why == "", "why": why})
	return out


## town_life.json `break_in`: what a barred door leaves a thief ({} without it).
static func break_in() -> Dictionary:
	return TownCatalog.top().get("break_in", {}) as Dictionary


## Whether a kind's shut house can be broken into: it has a shelf, and no night's work of its own for a thief.
static func breaks_in(k: Dictionary) -> bool:
	var own: Variant = k.get("thief", null)
	return not break_in().is_empty() and own is Dictionary and bool((own as Dictionary).get("open_only", true)) and not (k.get("stock", []) as Array).is_empty() \
		and not (String(k.get("id", "")) in (break_in().get("not_at", []) as Array))


# ---- how long an act takes (town_life.json act_minutes_doc)

## Whether an act with hours of its own (`from_hour` to `until_hour`, over midnight) can be begun at `minute` of the day.
static func in_its_hours(act: Dictionary, minute: int) -> bool:
	if not act.has("from_hour"):
		return true
	var span := posmod(int(act["until_hour"]) * 60 - int(act["from_hour"]) * 60, 1440)
	return posmod(minute - int(act["from_hour"]) * 60, 1440) < span


## The minutes an act begun at `minute` of the day takes. 0: a night's sleep and a part's page have their own time.
static func minutes_of(act: Dictionary, minute: int) -> int:
	if sleeps(act) or (String(act.get("handler", "")) != "" and not act.has("minutes")):
		return 0
	if act.has("until_hour") and not act.has("minutes"):
		return posmod(int(act["until_hour"]) * 60 - minute, 1440)
	return maxi(0, int(act.get("minutes", TownCatalog.top().get("act_minutes", 0))))


## An act's button with its price, once: many labels say it themselves ("(3 copper a throw)", "(stake 10, pays 20)").
static func priced(label: String, cost: int) -> String:
	var said := label.get_slice("(", 1) if label.contains("(") else ""
	if cost <= 0 or (said != "" and Array(said.replace(",", " ").replace(")", " ").split(" ")).has(str(cost))):
		return label
	return "%s (%s)" % [label, VoiceWords.money(cost)]


## That length in the town's words ("Takes an hour."); "" for what is soon done.
static func takes_words(act: Dictionary) -> String:
	if sleeps(act):
		return ""
	if act.has("until_hour") and not act.has("minutes"):
		return fill(TownCatalog.word("takes_until"), {"until": "%02d:00" % int(act["until_hour"])})
	var m := int(act.get("minutes", 0))
	if m < 30:
		return ""
	if m == 60:
		return TownCatalog.word("takes_hour")
	if m > 60 and m % 60 == 0:
		return fill(TownCatalog.word("takes_hours"), {"n": m / 60})
	return fill(TownCatalog.word("takes_minutes"), {"n": m})


static func _any_in(want: Array, have: Array) -> bool:
	for w: Variant in want:
		if String(w) in have:
			return true
	return false


static func act_by_id(biz: Dictionary, aid: String) -> Dictionary:
	var k := TownCatalog.kind(String(biz.get("kind", "")))
	for a_v: Variant in (k.get("acts", []) as Array) + (biz.get("local_acts", []) as Array):
		if String((a_v as Dictionary).get("id", "")) == aid:
			return {"act": a_v, "role": "acts"}
	for role: String in ["thief", "lord", "friend"]:
		var a: Variant = k.get(role, null)
		if a is Dictionary and String((a as Dictionary).get("id", "")) == aid:
			return {"act": a, "role": role}
	if breaks_in(k) and String((break_in()["act"] as Dictionary)["id"]) == aid:
		return {"act": break_in()["act"], "role": "thief"}
	return {}


## The outcome of doing `act` (pure): {ok, won (bool or null when no chance), effects [..], text}. The chance is
## p + friend * friend_bp / BP + busy * busy_bp / BP, clamped to 0.05..0.95, drawn on STREAM_TWN_ACT for this slot,
## this business and the slot's act serial there, so a reload replays the same roll for the same serial.
## `ctx`: {seed, slot, serial, friend, busy (0..1)}. The cost (act.cost) is an effect {coin: -cost} first.
static func resolve(biz: Dictionary, act: Dictionary, ctx: Dictionary) -> Dictionary:
	var eff: Array = []
	var cost := int(act.get("cost", 0))
	if cost > 0:
		eff.append({"coin": -cost})  # theme-lint: ok (the effect schema key)
	eff.append_array((act.get("effects", []) as Array).duplicate(true))
	var text := String(act.get("text", ""))
	var won: Variant = null
	if act.get("chance", null) is Dictionary:
		var c: Dictionary = act["chance"]
		var p := float(c.get("p", 0.5)) + float(int(ctx.get("friend", 0)) * int(c.get("friend_bp", 0))) / float(BP) \
			+ float(ctx.get("busy", 0.0)) * float(int(c.get("busy_bp", 0))) / float(BP) + float(ctx.get("bonus", 0.0))
		p = clampf(p, 0.05, 0.95)
		var ent := absi(("%d:%s" % [int(ctx.get("slot", 0)), String(biz.get("bid", ""))]).hash())
		var roll := RealmRng.draw_f01(int(ctx.get("seed", 1)), ent, RealmRng.STREAM_TWN_ACT, int(ctx.get("serial", 0)), String(act.get("id", "")).hash() & 0xFFFF)
		won = roll < p
		eff.append_array(((c["win"] if won else c["lose"]) as Array).duplicate(true))
		var t2 := String(c.get("win_text" if won else "lose_text", ""))
		text = (text + " " + t2).strip_edges() if text != "" else t2
	return {"ok": true, "won": won, "effects": eff, "text": text}
