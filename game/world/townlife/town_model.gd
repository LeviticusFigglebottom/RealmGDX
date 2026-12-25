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
static func plan_town(seed: int, town: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var top := TownCatalog.top()
	zzt = LoadTrace.zz(zzt, "town_model.gd plan_town:28")
	var tiers: Dictionary = top.get("tiers", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_model.gd plan_town:29")
	var ti := maxi(0, TownCatalog.tier_index(String(town.get("tier", "village"))))
	zzt = LoadTrace.zz(zzt, "town_model.gd plan_town:30")
	var cap := int((tiers.get("kinds_max", [8]) as Array)[mini(ti, (tiers.get("kinds_max", [8]) as Array).size() - 1)])
	zzt = LoadTrace.zz(zzt, "town_model.gd plan_town:31")
	var allowed: Array[String] = []
	# A trade kept only in its own house (`over_cap`: the cooper, the glassworks) takes no place under the cap from one that
	# needs a shop front (the bathhouse, the arena): _keep_the_rest opens every such house after them.
	zzt = LoadTrace.zz(zzt, "town_model.gd plan_town:34")
	var own := bool(town.get("own_people", false))
	zzt = LoadTrace.zz(zzt, "town_model.gd plan_town:35")
	for id: String in TownCatalog.kind_ids():
		if may_have(seed, town, id) and not (own and bool(TownCatalog.kind(id).get("over_cap", false))):
			allowed.append(id)
	zzt = LoadTrace.zz(zzt, "town_model.gd plan_town:38")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_model.gd plan_town:39")
	var used_b: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_model.gd plan_town:40")
	var have: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_model.gd plan_town:41")
	for pl_v: Variant in (town.get("places", []) as Array):
		var pl: Dictionary = pl_v
		var kid := String(pl.get("kind", ""))
		if TownCatalog.kind(kid).is_empty() or have.has(kid):
			continue
		out.append(_make(seed, town, kid, out.size(), String(pl.get("building_id", "place:" + kid)), pl.get("pos", Vector3.ZERO)))
		have[kid] = true
	zzt = LoadTrace.zz(zzt, "town_model.gd plan_town:48")
	var bs: Array = town.get("buildings", []) as Array
	zzt = LoadTrace.zz(zzt, "town_model.gd plan_town:49")
	if allowed.size() > cap - out.size():
		allowed = _by_lot(seed, town, allowed)
	zzt = LoadTrace.zz(zzt, "town_model.gd plan_town:51")
	var must := duties_of(seed, town, have)
	zzt = LoadTrace.zz(zzt, "town_model.gd plan_town:52")
	for kid: String in must:
		allowed.erase(kid)
	# Three passes, so a building goes to the kind it was built for: first each kind at a building of its first-named
	# type (a gaming house's own hall, before a tavern that could also use it), then at any of its types, then at a
	# free frontage (a shop front in its districts).
	# What the town may not be without is housed first.
	zzt = LoadTrace.zz(zzt, "town_model.gd plan_town:58")
	for turn in 6:
		var pass_i := turn % 3
		for kid: String in (must if turn < 3 else allowed):
			if out.size() >= cap and turn > 2:
				break
			if have.has(kid):
				continue
			var types: Array = TownCatalog.kind(kid).get("types", []) as Array
			var roles: Array = TownCatalog.kind(kid).get("roles", []) as Array
			var pick: Dictionary = {}
			if pass_i < 2:
				for b_v: Variant in bs:
					var b: Dictionary = b_v
					if used_b.has(String(b.get("id", ""))):
						continue
					var bt := String(b.get("type", ""))
					var br := String(b.get("role", ""))
					if (pass_i == 0 and not types.is_empty() and bt == String(types[0])) or (pass_i == 1 and (bt in types or (br != "" and br in roles))):
						pick = b
						break
			elif bool(TownCatalog.kind(kid).get("frontage", true)):
				pick = _frontage(bs, used_b, top.get("frontage_types", []) as Array, TownCatalog.kind(kid).get("districts", []) as Array)
				if pick.is_empty():
					pick = _frontage_by_role(bs, used_b, top.get("frontage_roles", []) as Array, TownCatalog.kind(kid).get("districts", []) as Array)
				if pick.is_empty() and kid in must:            # not every people builds shop fronts: its keeper's own home
					for b_v: Variant in bs:
						if String((b_v as Dictionary).get("role", "")) == "home" and not used_b.has(String((b_v as Dictionary).get("id", ""))):
							pick = b_v
							break
			if pick.is_empty():
				continue
			used_b[String(pick.get("id", ""))] = true
			out.append(_make(seed, town, kid, out.size(), String(pick.get("id", "")), pick.get("pos", Vector3.ZERO)))
			have[kid] = true
	zzt = LoadTrace.zz(zzt, "town_model.gd plan_town:92")
	if own:
		_keep_the_rest(seed, town, bs, used_b, have, out)
	zzt = LoadTrace.zz(zzt, "town_model.gd plan_town:94")
	return out


## Whether a building of any of the kind's types stands in `town`: a kind that takes no shop front needs one.
static func _has_house(town: Dictionary, id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var types: Array = TownCatalog.kind(id).get("types", []) as Array
	zzt = LoadTrace.zz(zzt, "town_model.gd _has_house:100")
	for b: Dictionary in (town.get("buildings", []) as Array):
		if String(b.get("type", "")) in types:
			return true
	zzt = LoadTrace.zz(zzt, "town_model.gd _has_house:103")
	return false


## No house of a trade stands dark in a generated town (INBOX 19:10 ET item 2), whatever the tier's cap: each workplace
## still free goes to a kind the town has not yet, else to a second of a kind it has (`second_houses`: kinds with no
## record of their own per town), by its type. What is left has a type no kind names.
static func _keep_the_rest(seed: int, town: Dictionary, bs: Array, used_b: Dictionary, have: Dictionary, out: Array) -> void:
	var zzt := Time.get_ticks_usec()
	var top := TownCatalog.top()
	zzt = LoadTrace.zz(zzt, "town_model.gd _keep_the_rest:111")
	var roles: Array = top.get("work_roles", []) as Array
	zzt = LoadTrace.zz(zzt, "town_model.gd _keep_the_rest:112")
	var seconds: Array = top.get("second_houses", []) as Array
	zzt = LoadTrace.zz(zzt, "town_model.gd _keep_the_rest:113")
	var ti := TownCatalog.tier_index(String(town.get("tier", "village")))
	zzt = LoadTrace.zz(zzt, "town_model.gd _keep_the_rest:114")
	var count: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_model.gd _keep_the_rest:115")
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
		if pick == "":
			continue
		used_b[String(b.get("id", ""))] = true
		count[pick] = int(count.get(pick, 1 if have.has(pick) else 0)) + 1
		have[pick] = true
		out.append(_make(seed, town, pick, out.size(), String(b.get("id", "")), b.get("pos", Vector3.ZERO), int(count[pick]), out))


## The kinds this town may not be without (town_life.json duties, those of the largest tier not above its own), less what it `have`s.
static func duties_of(seed: int, town: Dictionary, have := {}) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "town_model.gd duties_of:142")
	var all: Dictionary = TownCatalog.top().get("duties", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_model.gd duties_of:143")
	var ti := TownCatalog.tier_index(String(town.get("tier", "village")))
	zzt = LoadTrace.zz(zzt, "town_model.gd duties_of:144")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "town_model.gd duties_of:145")
	for t: String in all:
		if all[t] is Array and TownCatalog.tier_index(t) <= ti:
			rows = all[t]
	zzt = LoadTrace.zz(zzt, "town_model.gd duties_of:148")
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
	zzt = LoadTrace.zz(zzt, "town_model.gd duties_of:158")
	return out


## Allowed kinds beyond the cap: the always-kinds first, the rest by their place in kinds_order plus a seeded lot per
## town, so two villages with the same buildings do not keep the same eight kinds (no kind is in every town).
static func _by_lot(seed: int, town: Dictionary, ids: Array[String]) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var always: Array = TownCatalog.top().get("always_kinds", []) as Array
	zzt = LoadTrace.zz(zzt, "town_model.gd _by_lot:165")
	var ent := int(town.get("entity", 0))
	zzt = LoadTrace.zz(zzt, "town_model.gd _by_lot:166")
	var order := TownCatalog.kind_ids()
	zzt = LoadTrace.zz(zzt, "town_model.gd _by_lot:167")
	var head: Array[String] = []
	zzt = LoadTrace.zz(zzt, "town_model.gd _by_lot:168")
	var rest: Array = []
	# A kind whose own house stands in the town (a chapel, a smithy: not a shop front any kind could take) comes before
	# the kinds that would need a shop front, so a town at its cap does not leave its chapel without a priest.
	zzt = LoadTrace.zz(zzt, "town_model.gd _by_lot:171")
	var built: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_model.gd _by_lot:172")
	var fr: Array = TownCatalog.top().get("frontage_types", []) as Array
	zzt = LoadTrace.zz(zzt, "town_model.gd _by_lot:173")
	for b_v: Variant in (town.get("buildings", []) as Array):
		var bt := String((b_v as Dictionary).get("type", ""))
		if not (bt in fr):
			built[bt] = true
	zzt = LoadTrace.zz(zzt, "town_model.gd _by_lot:177")
	for id: String in ids:
		if id in always:
			head.append(id)
		else:
			var i := order.find(id)
			var own_house := false
			for t: Variant in (TownCatalog.kind(id).get("types", []) as Array):
				own_house = own_house or built.has(String(t))
			rest.append([(0.0 if own_house else 1.0) + 0.5 * float(i) / float(maxi(1, order.size())) + RealmRng.draw_f01(seed, _mix(ent, id), RealmRng.STREAM_TWN_LIFE, 0x53, 0), id])
	zzt = LoadTrace.zz(zzt, "town_model.gd _by_lot:186")
	rest.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	zzt = LoadTrace.zz(zzt, "town_model.gd _by_lot:187")
	for r: Array in rest:
		head.append(String(r[1]))
	zzt = LoadTrace.zz(zzt, "town_model.gd _by_lot:189")
	return head


## A free frontage building for a kind with no building of its own type: the first of `fr`'s types (in that order of
## preference) standing in one of the kind's `districts`, else anywhere.
static func _frontage(bs: Array, used_b: Dictionary, fr: Array, districts: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for pass_i in 2:
		for t_v: Variant in fr:
			for b_v: Variant in bs:
				var b: Dictionary = b_v
				if used_b.has(String(b.get("id", ""))) or String(b.get("type", "")) != String(t_v):
					continue
				if pass_i == 0 and not districts.is_empty() and not (String(b.get("district", "")) in districts):
					continue
				return b
	zzt = LoadTrace.zz(zzt, "town_model.gd _frontage:204")
	return {}


## A free building of one of `roles` (a generated town's homes in its culture's own house types), in the kind's
## `districts` first; the planner lays the old core first, so the first free one is the nearest the heart of town.
static func _frontage_by_role(bs: Array, used_b: Dictionary, roles: Array, districts: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if roles.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "town_model.gd _frontage_by_role:212")
	for pass_i in 2:
		for b_v: Variant in bs:
			var b: Dictionary = b_v
			if used_b.has(String(b.get("id", ""))) or not (String(b.get("role", "")) in roles):
				continue
			if pass_i == 0 and not districts.is_empty() and not (String(b.get("district", "")) in districts):
				continue
			return b
	zzt = LoadTrace.zz(zzt, "town_model.gd _frontage_by_role:220")
	return {}


## Whether a generated town (`own_people`) stands with a house raised for kind `id` (a building of the kind's
## first-named type): the planner put the brewery there for the world's reasons, so it has a brewer.
static func built_for(town: Dictionary, id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var types: Array = TownCatalog.kind(id).get("types", []) as Array
	zzt = LoadTrace.zz(zzt, "town_model.gd built_for:227")
	if types.is_empty() or not bool(town.get("own_people", false)):
		return false
	zzt = LoadTrace.zz(zzt, "town_model.gd built_for:229")
	for b: Dictionary in (town.get("buildings", []) as Array):
		if String(b.get("type", "")) == String(types[0]):
			return true
	zzt = LoadTrace.zz(zzt, "town_model.gd built_for:232")
	return false


## Whether `town` may have kind `id`: its tier, then a house raised for it (a reason by itself), else its wealth, its
## trades and its facts (the Chronicle's reasons) and a seeded rarity draw for kinds that are not in every town that
## could have them.
static func may_have(seed: int, town: Dictionary, id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var k := TownCatalog.kind(id)
	zzt = LoadTrace.zz(zzt, "town_model.gd may_have:240")
	if k.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "town_model.gd may_have:242")
	if TownCatalog.tier_index(String(town.get("tier", "village"))) < TownCatalog.tier_index(String(k.get("tier_min", "hamlet"))):
		return false
	zzt = LoadTrace.zz(zzt, "town_model.gd may_have:244")
	if built_for(town, id):
		return true
	zzt = LoadTrace.zz(zzt, "town_model.gd may_have:246")
	if not bool(k.get("frontage", true)) and not _has_house(town, id):
		return false
	zzt = LoadTrace.zz(zzt, "town_model.gd may_have:248")
	var nd: Dictionary = k.get("needs", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_model.gd may_have:249")
	if int(town.get("wealth", 1)) < int(nd.get("wealth_min", 0)):
		return false
	zzt = LoadTrace.zz(zzt, "town_model.gd may_have:251")
	var tr: Array = nd.get("trades_any", []) as Array
	zzt = LoadTrace.zz(zzt, "town_model.gd may_have:252")
	if not tr.is_empty():
		var hit := false
		for t_v: Variant in (town.get("trades", []) as Array):
			if t_v in tr:
				hit = true
		if not hit:
			return false
	zzt = LoadTrace.zz(zzt, "town_model.gd may_have:259")
	var facts: Dictionary = town.get("facts", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_model.gd may_have:260")
	for f: String in (nd.get("facts", []) as Array):
		if not bool(facts.get(f, false)):
			return false
	zzt = LoadTrace.zz(zzt, "town_model.gd may_have:263")
	var tiers: Dictionary = TownCatalog.top().get("tiers", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_model.gd may_have:264")
	var rs: Array = tiers.get("rarity_scale", []) as Array
	zzt = LoadTrace.zz(zzt, "town_model.gd may_have:265")
	var ti := TownCatalog.tier_index(String(town.get("tier", "village")))
	zzt = LoadTrace.zz(zzt, "town_model.gd may_have:266")
	var rare := float(k.get("rarity", 0.0)) * (float(rs[clampi(ti, 0, rs.size() - 1)]) if not rs.is_empty() and ti >= 0 else 1.0)
	zzt = LoadTrace.zz(zzt, "town_model.gd may_have:267")
	if rare > 0.0:
		var ent := int(town.get("entity", 0))
		# Mixed through the string hash: neighbouring settlement ids draw close numbers on the raw entity.
		if RealmRng.draw_f01(seed, _mix(ent, id), RealmRng.STREAM_TWN_LIFE, 0x52, 0) < rare:
			return false
	zzt = LoadTrace.zz(zzt, "town_model.gd may_have:272")
	return true


## The business of kind `kid` in a building. `nth` 2 and up: the town's second house of that trade, with its own id, people
## and a name none of `others` has.
static func _make(seed: int, town: Dictionary, kid: String, index: int, building_id: String, pos: Variant, nth := 1, others: Array = []) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var k := TownCatalog.kind(kid)
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:279")
	var ent := int(town.get("entity", 0))
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:280")
	var place := TownCatalog.kind_ids().find(kid)
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:281")
	if place < 0:           # who comes on market day stands in no list of houses
		place = 500 + (TownVisitors.cfg().get("order", []) as Array).find(kid)
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:283")
	var key := place + 1 + (nth - 1) * 1000
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:284")
	var names := _names_pool()
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:285")
	var fam := String(RealmRng.pick_from(names[1], seed, ent, RealmRng.STREAM_TWN_LIFE, key, 0))
	# A generated town's own people (`own_people`): the folk the settlement's cast puts in this building keep it, by
	# their names; more hands come from the culture's own name rules. Belorgard and synthetic towns keep the pool.
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:288")
	var own := bool(town.get("own_people", false))
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:289")
	var cul := String(town.get("culture", ""))
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:290")
	var locals: Array = ((town.get("people", {}) as Dictionary).get(building_id, []) as Array).duplicate() if own else []
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:291")
	if own:
		for li in locals.size():   # some cultures' names carry a marker before an epithet ("Blignik ~the Loud")
			locals[li] = String(locals[li]).replace("~", "").replace("  ", " ").strip_edges()
		# The shop's name goes by the keeper's given name when the town's own folk keep it ("Dagna's"), since not
		# every culture's names end in a family ("of Toraedor", "the Loud").
		fam = String(locals[0]).get_slice(" ", 0) if not locals.is_empty() \
			else SettlementPeople._name(cul, "family", seed, ent * 131 + 70000 + key)
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:298")
	var staff: Array = []
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:299")
	var si := 0
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:300")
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
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:316")
	var keeper := String((staff[0] as Dictionary)["name"]) if not staff.is_empty() else fam
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:317")
	if own and not staff.is_empty():       # whoever of the town keeps it, by the given name: "Saint van Rietveen's" is no saint
		fam = keeper.get_slice(" ", 0)
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:319")
	var forms: Array = (k.get("words", {}) as Dictionary).get("names", ["{owner}"]) as Array
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:320")
	var form := String(RealmRng.pick_from(forms, seed, ent, RealmRng.STREAM_TWN_LIFE, key, 3))
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:321")
	var nm := fill(form, {"owner": fam, "town": String(town.get("name", ""))})
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:322")
	if nth > 1:
		var first := maxi(0, forms.find(form))
		for i in forms.size():
			nm = fill(String(forms[(first + i) % forms.size()]), {"owner": fam, "town": String(town.get("name", ""))})
			if not others.any(func(o: Dictionary) -> bool: return String(o["name"]) == nm):
				break
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:328")
	var why := fill(String(k.get("why", "")), {"town": String(town.get("name", ""))})
	zzt = LoadTrace.zz(zzt, "town_model.gd _make:329")
	return {"bid": "%s:%s" % [String(town.get("sid", "")), kid] + (":%d" % nth if nth > 1 else ""), "kind": kid, "sid": String(town.get("sid", "")), "index": index,
		"name": nm, "keeper": keeper, "staff": staff, "wealth": clampi(int(town.get("wealth", 1)), 0, 3),
		"culture": String(town.get("culture", "")), "family": String(town.get("family", "")), "building_id": building_id,
		"pos": pos if pos is Vector3 else Vector3.ZERO, "why": why, "town": String(town.get("name", ""))}


static func _names_pool() -> Array:
	var zzt := Time.get_ticks_usec()
	var rn: Dictionary = AiData.load_doc("ambient_barks").get("road_names", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_model.gd _names_pool:337")
	return [rn.get("given", ["Aldous"]) as Array, rn.get("family", ["Ashby"]) as Array]


# ------------------------------------------------------------------ hours

## {open, close} of a business today: the kind's, a crisis's over it (the first crisis in crisis_order that names
## hours), and a rhythm override (`rhythm.hours[kind]`, TownRhythm's market days and curfew) last.
static func hours_of(biz: Dictionary, crises: Array = [], rhythm: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var k := TownCatalog.kind(String(biz.get("kind", "")))
	zzt = LoadTrace.zz(zzt, "town_model.gd hours_of:346")
	var h: Dictionary = (k.get("hours", {"open": 8, "close": 18}) as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "town_model.gd hours_of:347")
	for c: String in _ordered(crises):
		var cr: Dictionary = (k.get("crisis", {}) as Dictionary).get(c, {}) as Dictionary
		if cr.has("hours"):
			h = (cr["hours"] as Dictionary).duplicate()
			break
	zzt = LoadTrace.zz(zzt, "town_model.gd hours_of:352")
	var rh: Variant = (rhythm.get("hours", {}) as Dictionary).get(String(biz.get("kind", "")), null)
	zzt = LoadTrace.zz(zzt, "town_model.gd hours_of:353")
	if rh is Dictionary:
		h = (rh as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "town_model.gd hours_of:355")
	return h


## Open at `hour` (0..24, fractional)? open == close, or 0..24, means always; close < open runs past midnight.
static func is_open(biz: Dictionary, hour: float, crises: Array = [], rhythm: Dictionary = {}) -> bool:
	var zzt := Time.get_ticks_usec()
	var h := hours_of(biz, crises, rhythm)
	zzt = LoadTrace.zz(zzt, "town_model.gd is_open:361")
	var o := float(h.get("open", 0))
	zzt = LoadTrace.zz(zzt, "town_model.gd is_open:362")
	var c := float(h.get("close", 24))
	zzt = LoadTrace.zz(zzt, "town_model.gd is_open:363")
	if bool(h.get("shut", false)):
		return false
	zzt = LoadTrace.zz(zzt, "town_model.gd is_open:365")
	if o == c or (o <= 0.0 and c >= 24.0):
		return true
	zzt = LoadTrace.zz(zzt, "town_model.gd is_open:367")
	var x := fposmod(hour + 0.01, 24.0)   # waking at 06:59.99 for a 07:00 opening is 07:00
	zzt = LoadTrace.zz(zzt, "town_model.gd is_open:368")
	if o < c:
		return x >= o and x < c
	zzt = LoadTrace.zz(zzt, "town_model.gd is_open:370")
	return x >= o or x < c


# ------------------------------------------------------------------ stock and prices

## The rows a business sells today: the kind's stock, its wealth row's add/drop, its culture's (by culture id, then
## style family) add/drop, each crisis's drop. {id: row}, in order.
static func rows_of(biz: Dictionary, crises: Array = []) -> Array:
	var zzt := Time.get_ticks_usec()
	var k := TownCatalog.kind(String(biz.get("kind", "")))
	zzt = LoadTrace.zz(zzt, "town_model.gd rows_of:379")
	var rows: Array = (k.get("stock", []) as Array).duplicate(true)
	zzt = LoadTrace.zz(zzt, "town_model.gd rows_of:380")
	var drops: Array = []
	zzt = LoadTrace.zz(zzt, "town_model.gd rows_of:381")
	var w := _wealth_row(k, int(biz.get("wealth", 1)))
	zzt = LoadTrace.zz(zzt, "town_model.gd rows_of:382")
	rows.append_array((w.get("add", []) as Array).duplicate(true))
	zzt = LoadTrace.zz(zzt, "town_model.gd rows_of:383")
	if bool(biz.get("fair", false)) and k.has("rare"):      # what a trader from away brings to a fair and to no market
		rows.append((k["rare"] as Dictionary).duplicate(true))
	zzt = LoadTrace.zz(zzt, "town_model.gd rows_of:385")
	drops.append_array(w.get("drop", []) as Array)
	zzt = LoadTrace.zz(zzt, "town_model.gd rows_of:386")
	var cu := _culture_row(k, biz)
	zzt = LoadTrace.zz(zzt, "town_model.gd rows_of:387")
	rows.append_array((cu.get("add", []) as Array).duplicate(true))
	zzt = LoadTrace.zz(zzt, "town_model.gd rows_of:388")
	drops.append_array(cu.get("drop", []) as Array)
	zzt = LoadTrace.zz(zzt, "town_model.gd rows_of:389")
	for c: String in crises:
		drops.append_array(((k.get("crisis", {}) as Dictionary).get(c, {}) as Dictionary).get("drop", []) as Array)
	zzt = LoadTrace.zz(zzt, "town_model.gd rows_of:391")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_model.gd rows_of:392")
	for r: Dictionary in rows:
		if not (String(r.get("id", "")) in drops):
			out.append(r)
	zzt = LoadTrace.zz(zzt, "town_model.gd rows_of:395")
	return out


static func row_of(biz: Dictionary, id: String, crises: Array = []) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for r: Dictionary in rows_of(biz, crises):
		if String(r["id"]) == id:
			return r
	zzt = LoadTrace.zz(zzt, "town_model.gd row_of:402")
	return {}


## The mean stock of each row (its seeded qty times the wealth, culture and crisis stock_bp): {id: n}.
static func stock_mean(seed: int, biz: Dictionary, crises: Array = []) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var k := TownCatalog.kind(String(biz.get("kind", "")))
	zzt = LoadTrace.zz(zzt, "town_model.gd stock_mean:408")
	var bp := _bp(k, biz, crises, "stock_bp")
	zzt = LoadTrace.zz(zzt, "town_model.gd stock_mean:409")
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_model.gd stock_mean:410")
	var i := 0
	zzt = LoadTrace.zz(zzt, "town_model.gd stock_mean:411")
	for r: Dictionary in rows_of(biz, crises):
		var q: Array = r.get("qty", [1, 1]) as Array
		var base := RealmRng.draw_int_range(seed, _ent(biz), RealmRng.STREAM_TWN_LIFE, 0x5700 + i, 4, int(q[0]), int(q[1]))
		out[String(r["id"])] = maxi(0 if int(q[1]) == 0 else 1, (base * bp) / BP) if int(q[1]) > 0 else 0
		i += 1
	zzt = LoadTrace.zz(zzt, "town_model.gd stock_mean:416")
	return out


static func till_mean(biz: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var t: Array = TownCatalog.kind(String(biz.get("kind", ""))).get("till", [100, 200, 400, 800]) as Array
	zzt = LoadTrace.zz(zzt, "town_model.gd till_mean:421")
	return int(t[clampi(int(biz.get("wealth", 1)), 0, t.size() - 1)]) if not t.is_empty() else 0


## A fresh state for a business: shelves and till at their mean.
static func fresh_state(seed: int, biz: Dictionary, day: int, crises: Array = []) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"stock": stock_mean(seed, biz, crises), "till": till_mean(biz), "day": day, "friend": 0, "done": {}, "serial": 0, "debt": 0}


## The loop back: each day since st.day moves every shelf and the till `toward_mean_per_day` of the way to the mean
## (at least one unit while it is off the mean). Rows no longer sold (a crisis dropped them) empty the same way.
static func restock(seed: int, biz: Dictionary, st: Dictionary, day: int, crises: Array = []) -> void:
	var zzt := Time.get_ticks_usec()
	var days := day - int(st.get("day", day))
	zzt = LoadTrace.zz(zzt, "town_model.gd restock:433")
	if days <= 0:
		st["day"] = maxi(int(st.get("day", day)), day) if days < 0 else day
		return
	zzt = LoadTrace.zz(zzt, "town_model.gd restock:436")
	var rs := TownCatalog.top().get("restock", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_model.gd restock:437")
	var f := clampf(float(rs.get("toward_mean_per_day", 0.34)), 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "town_model.gd restock:438")
	var ft := clampf(float(rs.get("till_toward_mean_per_day", 0.5)), 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "town_model.gd restock:439")
	var mean := stock_mean(seed, biz, crises)
	zzt = LoadTrace.zz(zzt, "town_model.gd restock:440")
	var stock: Dictionary = st.get("stock", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_model.gd restock:441")
	for id: String in mean.keys():
		if not stock.has(id):
			stock[id] = 0
	zzt = LoadTrace.zz(zzt, "town_model.gd restock:444")
	for _d in mini(days, 30):
		for id: String in stock.keys():
			var m := int(mean.get(id, 0))
			stock[id] = _toward(int(stock[id]), m, f)
		st["till"] = _toward(int(st.get("till", 0)), till_mean(biz), ft)
	zzt = LoadTrace.zz(zzt, "town_model.gd restock:449")
	st["stock"] = stock
	zzt = LoadTrace.zz(zzt, "town_model.gd restock:450")
	st["day"] = day


static func _toward(v: int, m: int, f: float) -> int:
	var zzt := Time.get_ticks_usec()
	if v == m:
		return v
	zzt = LoadTrace.zz(zzt, "town_model.gd _toward:456")
	var step := maxi(1, roundi(absf(float(m - v)) * f))
	zzt = LoadTrace.zz(zzt, "town_model.gd _toward:457")
	return mini(v + step, m) if v < m else maxi(v - step, m)


## What `row` costs this player now: its price times the wealth, culture and crisis price_bp, less the friend's
## discount and the haggle buff (`buffs` holds buff ids), with `extra_bp` added (a town's mark), inside price_band. At least 1.
static func price_of(biz: Dictionary, row: Dictionary, crises: Array = [], friend := 0, buffs: Array = [], extra_bp := 0) -> int:
	var zzt := Time.get_ticks_usec()
	var k := TownCatalog.kind(String(biz.get("kind", "")))
	zzt = LoadTrace.zz(zzt, "town_model.gd price_of:464")
	var p := float(int(row.get("price", 1)))
	zzt = LoadTrace.zz(zzt, "town_model.gd price_of:465")
	var bp := float(_bp(k, biz, crises, "price_bp"))
	zzt = LoadTrace.zz(zzt, "town_model.gd price_of:466")
	var fr := TownCatalog.top().get("friend", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_model.gd price_of:467")
	if friend >= int(fr.get("discount_at", 30)):
		bp -= float(int(fr.get("discount_bp", 1000)))
	zzt = LoadTrace.zz(zzt, "town_model.gd price_of:469")
	bp += float(extra_bp)
	zzt = LoadTrace.zz(zzt, "town_model.gd price_of:470")
	if "haggled" in buffs:
		bp -= 1000.0
	zzt = LoadTrace.zz(zzt, "town_model.gd price_of:472")
	var band: Array = TownCatalog.top().get("price_band", [0.5, 2.5]) as Array
	zzt = LoadTrace.zz(zzt, "town_model.gd price_of:473")
	var m := clampf(bp / float(BP), float(band[0]), float(band[1]))
	zzt = LoadTrace.zz(zzt, "town_model.gd price_of:474")
	return maxi(1, roundi(p * m))


## The product of the wealth, culture and crisis multipliers for `key` (price_bp or stock_bp), in basis points.
static func _bp(k: Dictionary, biz: Dictionary, crises: Array, key: String) -> int:
	var zzt := Time.get_ticks_usec()
	var v := BP
	zzt = LoadTrace.zz(zzt, "town_model.gd _bp:480")
	v = (v * int(_wealth_row(k, int(biz.get("wealth", 1))).get(key, BP))) / BP
	zzt = LoadTrace.zz(zzt, "town_model.gd _bp:481")
	v = (v * int(_culture_row(k, biz).get(key, BP))) / BP
	zzt = LoadTrace.zz(zzt, "town_model.gd _bp:482")
	for c: String in crises:
		v = (v * int(((k.get("crisis", {}) as Dictionary).get(c, {}) as Dictionary).get(key, BP))) / BP
	zzt = LoadTrace.zz(zzt, "town_model.gd _bp:484")
	return v


static func _wealth_row(k: Dictionary, w: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rows: Array = k.get("wealth", []) as Array
	zzt = LoadTrace.zz(zzt, "town_model.gd _wealth_row:489")
	return rows[clampi(w, 0, rows.size() - 1)] as Dictionary if not rows.is_empty() else {}


static func _culture_row(k: Dictionary, biz: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c: Dictionary = k.get("culture", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_model.gd _culture_row:494")
	var by_id: Variant = c.get(String(biz.get("culture", "")), null)
	zzt = LoadTrace.zz(zzt, "town_model.gd _culture_row:495")
	if by_id is Dictionary:
		return by_id
	zzt = LoadTrace.zz(zzt, "town_model.gd _culture_row:497")
	var by_fam: Variant = c.get(String(biz.get("family", "")), null)
	zzt = LoadTrace.zz(zzt, "town_model.gd _culture_row:498")
	return by_fam if by_fam is Dictionary else {}


static func _ordered(crises: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_model.gd _ordered:503")
	for c_v: Variant in (TownCatalog.top().get("crisis_order", []) as Array):
		if crises.has(c_v):
			out.append(String(c_v))
	zzt = LoadTrace.zz(zzt, "town_model.gd _ordered:506")
	return out


## A town's entity and a kind id as one well-spread RNG entity.
static func _mix(ent: int, id: String) -> int:
	var zzt := Time.get_ticks_usec()
	return absi(("%d:%s" % [ent, id]).hash())


static func _ent(biz: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	return absi(String(biz.get("bid", "")).hash())


# ------------------------------------------------------------------ words

## The keeper's greeting today: a crisis line when one is on (the first in crisis_order the kind has words for),
## else a greet line by the culture's words then the kind's, picked by the day.
static func greeting(biz: Dictionary, crises: Array, day: int) -> String:
	var zzt := Time.get_ticks_usec()
	var k := TownCatalog.kind(String(biz.get("kind", "")))
	zzt = LoadTrace.zz(zzt, "town_model.gd greeting:524")
	var w: Dictionary = k.get("words", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_model.gd greeting:525")
	for c: String in _ordered(crises):
		var line := String((w.get("crisis", {}) as Dictionary).get(c, ""))
		if line != "":
			return line
	zzt = LoadTrace.zz(zzt, "town_model.gd greeting:529")
	var cw: Dictionary = _culture_row(k, biz).get("words", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_model.gd greeting:530")
	var lines: Array = cw.get("greet", w.get("greet", [])) as Array
	zzt = LoadTrace.zz(zzt, "town_model.gd greeting:531")
	if lines.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "town_model.gd greeting:533")
	return String(lines[posmod(day + int(biz.get("index", 0)), lines.size())])


static func friend_words(friend: int) -> String:
	var zzt := Time.get_ticks_usec()
	var t := TownCatalog.top().get("words", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_model.gd friend_words:538")
	var ws: Array = t.get("friend_words", []) as Array
	zzt = LoadTrace.zz(zzt, "town_model.gd friend_words:539")
	var cuts: Array = t.get("friend_cuts", []) as Array
	zzt = LoadTrace.zz(zzt, "town_model.gd friend_words:540")
	var i := 0
	zzt = LoadTrace.zz(zzt, "town_model.gd friend_words:541")
	while i < cuts.size() and friend >= int(cuts[i]):
		i += 1
	zzt = LoadTrace.zz(zzt, "town_model.gd friend_words:543")
	return String(ws[mini(i, ws.size() - 1)]) if not ws.is_empty() else ""


static func fill(t: String, v: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var out := t
	zzt = LoadTrace.zz(zzt, "town_model.gd fill:548")
	for k: String in v.keys():
		out = out.replace("{" + k + "}", str(v[k]))
	zzt = LoadTrace.zz(zzt, "town_model.gd fill:550")
	return out


# ------------------------------------------------------------------ acts

## Does this act, effect list or stock row's use put the player to bed for the night?
static func sleeps(v: Variant) -> bool:
	var zzt := Time.get_ticks_usec()
	if v is Array:
		return (v as Array).any(func(x: Variant) -> bool: return sleeps(x))
	zzt = LoadTrace.zz(zzt, "town_model.gd sleeps:559")
	if v is Dictionary:
		return bool((v as Dictionary).get("sleep", false)) or (v as Dictionary).values().any(func(x: Variant) -> bool: return (x is Array or x is Dictionary) and sleeps(x))
	zzt = LoadTrace.zz(zzt, "town_model.gd sleeps:561")
	return false


## Whether an act gives the day's blessing (effect `bless`, TownBlessing): one a day, at whichever shrine.
static func blesses(act: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return (act.get("effects", []) as Array).any(func(e: Variant) -> bool: return e is Dictionary and (e as Dictionary).has("bless"))


## The acts on offer to a player at `biz`: [{act, role}] with role acts | thief | lord | friend. `ctx`: {open (bool),
## friend (int), rank (int), day (int), done {act: day}}. An act already done today (once_per_day) or one that
## needs the door open while it is shut is listed with `enabled` false and a `why`. An act with `crises` [..] is offered
## only while one of those crises is on (ctx.crises: the town's crises today), and not listed otherwise.
static func acts_for(biz: Dictionary, ctx: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var k := TownCatalog.kind(String(biz.get("kind", "")))
	zzt = LoadTrace.zz(zzt, "town_model.gd acts_for:575")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_model.gd acts_for:576")
	var lst: Array = []
	zzt = LoadTrace.zz(zzt, "town_model.gd acts_for:577")
	for a_v: Variant in (k.get("acts", []) as Array):
		lst.append({"act": a_v, "role": "acts"})
	zzt = LoadTrace.zz(zzt, "town_model.gd acts_for:579")
	for a_l: Variant in (biz.get("local_acts", []) as Array):   # the one thing only this town has (TownIdentity)
		lst.append({"act": a_l, "role": "acts"})
	zzt = LoadTrace.zz(zzt, "town_model.gd acts_for:581")
	for role: String in ["thief", "lord", "friend"]:
		if k.get(role, null) is Dictionary:
			lst.append({"act": k[role], "role": role})
	zzt = LoadTrace.zz(zzt, "town_model.gd acts_for:584")
	if not bool(ctx.get("open", true)) and breaks_in(k) and not bool(ctx.get("own", false)):
		lst.append({"act": break_in()["act"], "role": "thief"})
	zzt = LoadTrace.zz(zzt, "town_model.gd acts_for:586")
	var day := int(ctx.get("day", 0))
	zzt = LoadTrace.zz(zzt, "town_model.gd acts_for:587")
	var done: Dictionary = ctx.get("done", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_model.gd acts_for:588")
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
		if bool(a.get("open_only", true)) and not bool(ctx.get("open", true)):
			if role == "thief":
				continue   # a hand in the till wants a till that is minded: behind a barred door there is only the break-in
			why = "shut"
		elif bool(ctx.get("watched", false)) and String(a.get("id", "")) == String((break_in().get("act", {}) as Dictionary).get("id", "-")):
			why = "watched"
		elif bool(ctx.get("blessed", false)) and blesses(a):
			why = "blessed"
		elif bool(a.get("once_per_day", false)) and int(done.get(String(a.get("id", "")), -1)) == day:
			why = "done_today"
		elif int(a.get("cost", 0)) > int(ctx.get("money", 1 << 30)):
			why = "short"
		elif String(ctx.get("no_bed", "")) != "" and sleeps(a):
			why = "bed"
		elif ctx.has("minute") and not in_its_hours(a, int(ctx["minute"])):
			why = "night"
		out.append({"act": a, "role": role, "enabled": why == "", "why": why})
	zzt = LoadTrace.zz(zzt, "town_model.gd acts_for:615")
	return out


## town_life.json `break_in`: what a barred door leaves a thief ({} without it).
static func break_in() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return TownCatalog.top().get("break_in", {}) as Dictionary


## Whether a kind's shut house can be broken into: it has a shelf, and no night's work of its own for a thief.
static func breaks_in(k: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var own: Variant = k.get("thief", null)
	zzt = LoadTrace.zz(zzt, "town_model.gd breaks_in:626")
	return not break_in().is_empty() and own is Dictionary and bool((own as Dictionary).get("open_only", true)) and not (k.get("stock", []) as Array).is_empty() \
		and not (String(k.get("id", "")) in (break_in().get("not_at", []) as Array))


# ---- how long an act takes (town_life.json act_minutes_doc)

## Whether an act with hours of its own (`from_hour` to `until_hour`, over midnight) can be begun at `minute` of the day.
static func in_its_hours(act: Dictionary, minute: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if not act.has("from_hour"):
		return true
	zzt = LoadTrace.zz(zzt, "town_model.gd in_its_hours:636")
	var span := posmod(int(act["until_hour"]) * 60 - int(act["from_hour"]) * 60, 1440)
	zzt = LoadTrace.zz(zzt, "town_model.gd in_its_hours:637")
	return posmod(minute - int(act["from_hour"]) * 60, 1440) < span


## The minutes an act begun at `minute` of the day takes. 0: a night's sleep and a part's page have their own time.
static func minutes_of(act: Dictionary, minute: int) -> int:
	var zzt := Time.get_ticks_usec()
	if sleeps(act) or (String(act.get("handler", "")) != "" and not act.has("minutes")):
		return 0
	zzt = LoadTrace.zz(zzt, "town_model.gd minutes_of:644")
	if act.has("until_hour") and not act.has("minutes"):
		return posmod(int(act["until_hour"]) * 60 - minute, 1440)
	zzt = LoadTrace.zz(zzt, "town_model.gd minutes_of:646")
	return maxi(0, int(act.get("minutes", TownCatalog.top().get("act_minutes", 0))))


## An act's button with its price, once: many labels say it themselves ("(3 copper a throw)", "(stake 10, pays 20)").
static func priced(label: String, cost: int) -> String:
	var zzt := Time.get_ticks_usec()
	var said := label.get_slice("(", 1) if label.contains("(") else ""
	zzt = LoadTrace.zz(zzt, "town_model.gd priced:652")
	if cost <= 0 or (said != "" and Array(said.replace(",", " ").replace(")", " ").split(" ")).has(str(cost))):
		return label
	zzt = LoadTrace.zz(zzt, "town_model.gd priced:654")
	return "%s (%s)" % [label, VoiceWords.money(cost)]


## That length in the town's words ("Takes an hour."); "" for what is soon done.
static func takes_words(act: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if sleeps(act):
		return ""
	zzt = LoadTrace.zz(zzt, "town_model.gd takes_words:661")
	if act.has("until_hour") and not act.has("minutes"):
		return fill(TownCatalog.word("takes_until"), {"until": "%02d:00" % int(act["until_hour"])})
	zzt = LoadTrace.zz(zzt, "town_model.gd takes_words:663")
	var m := int(act.get("minutes", 0))
	zzt = LoadTrace.zz(zzt, "town_model.gd takes_words:664")
	if m < 30:
		return ""
	zzt = LoadTrace.zz(zzt, "town_model.gd takes_words:666")
	if m == 60:
		return TownCatalog.word("takes_hour")
	zzt = LoadTrace.zz(zzt, "town_model.gd takes_words:668")
	if m > 60 and m % 60 == 0:
		return fill(TownCatalog.word("takes_hours"), {"n": m / 60})
	zzt = LoadTrace.zz(zzt, "town_model.gd takes_words:670")
	return fill(TownCatalog.word("takes_minutes"), {"n": m})


static func _any_in(want: Array, have: Array) -> bool:
	var zzt := Time.get_ticks_usec()
	for w: Variant in want:
		if String(w) in have:
			return true
	zzt = LoadTrace.zz(zzt, "town_model.gd _any_in:677")
	return false


static func act_by_id(biz: Dictionary, aid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var k := TownCatalog.kind(String(biz.get("kind", "")))
	zzt = LoadTrace.zz(zzt, "town_model.gd act_by_id:682")
	for a_v: Variant in (k.get("acts", []) as Array) + (biz.get("local_acts", []) as Array):
		if String((a_v as Dictionary).get("id", "")) == aid:
			return {"act": a_v, "role": "acts"}
	zzt = LoadTrace.zz(zzt, "town_model.gd act_by_id:685")
	for role: String in ["thief", "lord", "friend"]:
		var a: Variant = k.get(role, null)
		if a is Dictionary and String((a as Dictionary).get("id", "")) == aid:
			return {"act": a, "role": role}
	zzt = LoadTrace.zz(zzt, "town_model.gd act_by_id:689")
	if breaks_in(k) and String((break_in()["act"] as Dictionary)["id"]) == aid:
		return {"act": break_in()["act"], "role": "thief"}
	zzt = LoadTrace.zz(zzt, "town_model.gd act_by_id:691")
	return {}


## The outcome of doing `act` (pure): {ok, won (bool or null when no chance), effects [..], text}. The chance is
## p + friend * friend_bp / BP + busy * busy_bp / BP, clamped to 0.05..0.95, drawn on STREAM_TWN_ACT for this slot,
## this business and the slot's act serial there, so a reload replays the same roll for the same serial.
## `ctx`: {seed, slot, serial, friend, busy (0..1)}. The cost (act.cost) is an effect {coin: -cost} first.
static func resolve(biz: Dictionary, act: Dictionary, ctx: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var eff: Array = []
	zzt = LoadTrace.zz(zzt, "town_model.gd resolve:700")
	var cost := int(act.get("cost", 0))
	zzt = LoadTrace.zz(zzt, "town_model.gd resolve:701")
	if cost > 0:
		eff.append({"coin": -cost})  # theme-lint: ok (the effect schema key)
	zzt = LoadTrace.zz(zzt, "town_model.gd resolve:703")
	eff.append_array((act.get("effects", []) as Array).duplicate(true))
	zzt = LoadTrace.zz(zzt, "town_model.gd resolve:704")
	var text := String(act.get("text", ""))
	zzt = LoadTrace.zz(zzt, "town_model.gd resolve:705")
	var won: Variant = null
	zzt = LoadTrace.zz(zzt, "town_model.gd resolve:706")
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
	zzt = LoadTrace.zz(zzt, "town_model.gd resolve:717")
	return {"ok": true, "won": won, "effects": eff, "text": text}
