class_name TownCatalog
extends RefCounted
## Cloud CT: the catalogue of business kinds (docs/cloud/ct/TOWN_LIFE.md). Shared tunables and words come from the
## active theme's `towns/town_life.json`; each kind is its own `towns/kinds/<id>.json` (named in `kinds_order`), so
## parallel work on kinds never touches one file. Core code names no kind and no good: every noun is data.
##
## validate() is the GDScript twin of tools/town_life/town_lint.py (same finding codes), so a broken kind is caught
## by the data CI and by the Godot test alike.

const _ThemeData = preload("res://themes/theme_data.gd")
const TOP_SUB := "towns/town_life.json"
const KIND_SUB := "towns/kinds/%s.json"
const VISITOR_SUB := "towns/visitors/%s.json"

## The effect keys an act, a purchase or a crisis may name (TownModel resolves them; TownLife applies them).
const EFFECT_KEYS: Array[String] = ["coin", "good", "eat", "drink", "sleep", "cure", "buff", "friend", "fame", "standing",  # theme-lint: ok (effect schema keys of the town data, not words)
	"law", "rumour", "toast", "steal", "till_take", "debt", "tire", "keep", "heal", "bless", "handler", "skill"]
const ACT_ROLES: Array[String] = ["acts", "thief", "lord", "friend"]

static var _cache: Dictionary = {}
static var _lock := Mutex.new()


## {top, kinds: {id: doc}} for the active theme (cached). `reload` drops the cache.
static func data(reload := false) -> Dictionary:
	_lock.lock()
	var key := _ThemeData.active_id()
	if reload or not _cache.has(key):
		var top_v: Variant = _ThemeData.load_json(TOP_SUB)
		var top: Dictionary = top_v if top_v is Dictionary else {}
		var kinds: Dictionary = {}
		for id_v: Variant in (top.get("kinds_order", []) as Array):
			var kv: Variant = _ThemeData.load_json(KIND_SUB % String(id_v))
			if kv is Dictionary and not (kv as Dictionary).is_empty():
				kinds[String(id_v)] = kv
		for id_w: Variant in ((top.get("visitors", {}) as Dictionary).get("order", []) as Array):   # who comes on market day (TownVisitors): no house of theirs, so not in kind_ids
			var vv: Variant = _ThemeData.load_json(VISITOR_SUB % String(id_w))
			if vv is Dictionary and not (vv as Dictionary).is_empty():
				kinds[String(id_w)] = vv
		_cache[key] = {"top": top, "kinds": kinds}
	var out: Dictionary = _cache[key]
	_lock.unlock()
	return out


static func top() -> Dictionary:
	return data().get("top", {}) as Dictionary


static func kinds() -> Dictionary:
	return data().get("kinds", {}) as Dictionary


static func kind(id: String) -> Dictionary:
	return kinds().get(id, {}) as Dictionary


## Kind ids in the order a player looks for them (kinds_order), only those with a file.
static func kind_ids() -> Array[String]:
	var out: Array[String] = []
	var ks := kinds()
	for id_v: Variant in (top().get("kinds_order", []) as Array):
		if ks.has(String(id_v)):
			out.append(String(id_v))
	return out


static func word(key: String) -> String:
	return String((top().get("words", {}) as Dictionary).get(key, ""))


static func tier_index(tier: String) -> int:
	return ((top().get("tiers", {}) as Dictionary).get("order", []) as Array).find(tier)


## The kind ids that a structure type can host (a building of type `t` may be a `general_shop`).
static func kinds_for_type(t: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in kind_ids():
		if t in (kind(id).get("types", []) as Array):
			out.append(id)
	return out


# ------------------------------------------------------------------ validation

## Findings ["C01 <kind>: <what>", ...] for a top document and its kinds (defaults: the active theme's).
## C01 a kind file's id differs from its name, or a kinds_order id has no file; C02 a required key is missing;
## C03 a stock row is malformed (id, words, price > 0, qty [lo, hi] lo <= hi); C04 an effect key is unknown;
## C05 an act is malformed (id, label, chance p in 0..1, win and lose lists); C06 hours out of 0..24;
## C07 a duplicate stock or act id in one kind; C08 a wealth table is not four rows; C09 a crisis id (a kind's or an
## act's `crises`) is not in crisis_order; C10 fewer than two fun acts; C13 a law deed that is not a deed kind (PeopleEnums.DEED_KINDS), or a
## standing deed that is neither a deed kind nor a FactionLedger.DEED_ALIASES key.
static func validate(top_doc: Dictionary = {}, kind_docs: Dictionary = {}) -> Array[String]:
	if top_doc.is_empty():
		top_doc = top()
		kind_docs = kinds()
	var out: Array[String] = []
	for k: String in ["kinds_order", "tiers", "words", "friend", "restock", "crisis_order"]:
		if not top_doc.has(k):
			out.append("C02 top: missing %s" % k)
	var crises: Array = top_doc.get("crisis_order", []) as Array
	for id_v: Variant in (top_doc.get("kinds_order", []) as Array):
		var id := String(id_v)
		if not kind_docs.has(id):
			continue   # a kind not yet written is not an error; TownPlan only offers kinds with a file
		var k: Dictionary = kind_docs[id]
		if String(k.get("id", "")) != id:
			out.append("C01 %s: id is %s" % [id, String(k.get("id", ""))])
		for req: String in ["types", "tier_min", "words", "staff", "hours", "stock", "acts", "wealth", "crisis"]:
			if not k.has(req):
				out.append("C02 %s: missing %s" % [id, req])
		var seen: Dictionary = {}
		var rows: Array = (k.get("stock", []) as Array).duplicate()
		for w_v: Variant in (k.get("wealth", []) as Array):
			rows.append_array(((w_v as Dictionary).get("add", []) as Array) if w_v is Dictionary else [])
		for c_v: Variant in (k.get("culture", {}) as Dictionary).values():
			rows.append_array(((c_v as Dictionary).get("add", []) as Array) if c_v is Dictionary else [])
		for r_v: Variant in rows:
			out.append_array(_check_stock(id, r_v))
		for r_v: Variant in (k.get("stock", []) as Array):
			var sid := String((r_v as Dictionary).get("id", "")) if r_v is Dictionary else ""
			if seen.has("s:" + sid):
				out.append("C07 %s: stock %s twice" % [id, sid])
			seen["s:" + sid] = true
		var acts: Array = k.get("acts", []) as Array
		if acts.size() < 2:
			out.append("C10 %s: %d fun acts (at least 2)" % [id, acts.size()])
		var all_acts: Array = acts.duplicate()
		for role: String in ["thief", "lord", "friend"]:
			if k.get(role, null) is Dictionary:
				all_acts.append(k[role])
		for a_v: Variant in all_acts:
			out.append_array(_check_act(id, a_v))
			for c_v: Variant in (((a_v as Dictionary).get("crises", []) as Array) if a_v is Dictionary and (a_v as Dictionary).get("crises", null) is Array else []):
				if not (String(c_v) in crises):
					out.append("C09 %s: act %s crisis %s not in crisis_order" % [id, String((a_v as Dictionary).get("id", "")), String(c_v)])
			var aid := String((a_v as Dictionary).get("id", "")) if a_v is Dictionary else ""
			if seen.has("a:" + aid):
				out.append("C07 %s: act %s twice" % [id, aid])
			seen["a:" + aid] = true
		out.append_array(_check_hours(id, k.get("hours", {})))
		if (k.get("wealth", []) as Array).size() != 4:
			out.append("C08 %s: wealth has %d rows (4)" % [id, (k.get("wealth", []) as Array).size()])
		for cid: String in (k.get("crisis", {}) as Dictionary).keys():
			if not (cid in crises):
				out.append("C09 %s: crisis %s not in crisis_order" % [id, cid])
			var cr: Variant = (k["crisis"] as Dictionary)[cid]
			if cr is Dictionary and (cr as Dictionary).has("hours"):
				out.append_array(_check_hours(id, (cr as Dictionary)["hours"]))
	return out


static func _check_stock(id: String, r_v: Variant) -> Array[String]:
	var out: Array[String] = []
	if not (r_v is Dictionary):
		return ["C03 %s: a stock row is not an object" % id]
	var r: Dictionary = r_v
	var q: Variant = r.get("qty", null)
	if String(r.get("id", "")) == "" or String(r.get("words", "")) == "" or int(r.get("price", 0)) <= 0 \
			or not (q is Array) or (q as Array).size() != 2 or int(q[0]) > int(q[1]) or int(q[0]) < 0:
		out.append("C03 %s: stock %s malformed" % [id, String(r.get("id", "?"))])
	var use: Variant = r.get("use", {})
	if use is Dictionary:
		for ek: String in (use as Dictionary).keys():
			if not (ek in EFFECT_KEYS):
				out.append("C04 %s: stock %s uses unknown effect %s" % [id, String(r.get("id", "?")), ek])
	return out


static func _check_effects(id: String, aid: String, list_v: Variant) -> Array[String]:
	var out: Array[String] = []
	if not (list_v is Array):
		return ["C05 %s: act %s effects are not a list" % [id, aid]]
	for e_v: Variant in (list_v as Array):
		if not (e_v is Dictionary) or (e_v as Dictionary).size() != 1:
			out.append("C04 %s: act %s has an effect that is not one key" % [id, aid])
			continue
		var ek := String((e_v as Dictionary).keys()[0])
		if not (ek in EFFECT_KEYS):
			out.append("C04 %s: act %s uses unknown effect %s" % [id, aid, ek])
		var ev := String((e_v as Dictionary)[ek]) if ek in ["law", "standing"] else ""
		if ek == "law" and not PeopleEnums.DEED_KINDS.has(StringName(ev)):
			out.append("C13 %s: act %s law deed %s is not a deed kind" % [id, aid, ev])
		if ek == "standing" and not PeopleEnums.DEED_KINDS.has(StringName(ev)) and not FactionLedger.DEED_ALIASES.has(ev):
			out.append("C13 %s: act %s standing deed %s is not a deed kind or alias" % [id, aid, ev])
	return out


static func _check_act(id: String, a_v: Variant) -> Array[String]:
	if not (a_v is Dictionary):
		return ["C05 %s: an act is not an object" % id]
	var a: Dictionary = a_v
	var aid := String(a.get("id", ""))
	var out: Array[String] = []
	if aid == "" or String(a.get("label", "")) == "":
		out.append("C05 %s: act %s has no id or label" % [id, aid])
	if a.has("effects"):
		out.append_array(_check_effects(id, aid, a["effects"]))
	if a.has("chance"):
		var c: Variant = a["chance"]
		if not (c is Dictionary) or not (c as Dictionary).has("win") or not (c as Dictionary).has("lose") \
				or float((c as Dictionary).get("p", -1.0)) < 0.0 or float((c as Dictionary).get("p", -1.0)) > 1.0:
			out.append("C05 %s: act %s chance malformed" % [id, aid])
		else:
			out.append_array(_check_effects(id, aid, (c as Dictionary)["win"]))
			out.append_array(_check_effects(id, aid, (c as Dictionary)["lose"]))
	if not a.has("effects") and not a.has("chance") and not a.has("handler"):
		out.append("C05 %s: act %s does nothing (effects, chance or handler)" % [id, aid])
	return out


static func _check_hours(id: String, h_v: Variant) -> Array[String]:
	if not (h_v is Dictionary):
		return ["C06 %s: hours not an object" % id]
	var h: Dictionary = h_v
	var o := int(h.get("open", -1))
	var c := int(h.get("close", -1))
	if o < 0 or o > 24 or c < 0 or c > 24:
		return ["C06 %s: hours %d..%d out of 0..24" % [id, o, c]]
	return []
