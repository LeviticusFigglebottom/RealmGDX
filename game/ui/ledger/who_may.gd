extends RefCounted
## What the Realm Ledger offers this person (data/ui/ledger_who_may.json): which verbs their standing opens, one line on
## who may press the rest and how to get there, which pages they have met, and which page matters now.
## Reads the session only (Chronicle notables, the directive desk, the institutions hub, the panel models); it decides
## what is offered, never what a simulation allows. Stateless; everything is per `slot`.

const DATA_REL := "ui/ledger_who_may.json"
## In the order they are said; the ids are data (roles, ops), the words are en_ui.json ledger.who.<id>.
const STANDINGS: Array[String] = ["crown", "office", "house", "land", "guild", "learned"]    # theme-lint: ok (standing ids of ledger_who_may.json)
const TRAINED_IN_MAGIC: Array[String] = ["staff", "hybrid"]

static var _data: Dictionary = {}
static var _of_op: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_REL)
		_data = raw if raw is Dictionary else {"roles": {}, "ops": {}, "met": {}}
		_of_op.clear()
		for st: String in _data.get("ops", {}):
			for op: Variant in _data["ops"][st]:
				_of_op[String(op)] = st
	return _data


## The standing a verb asks for, "" when anyone may.
static func needs(op: String) -> String:
	data()
	return String(_of_op.get(op, ""))


## {standing: true} for `slot`. Without a journey or a Chronicle (tests, tools) nothing is held back: every standing.
static func standing(session: Object, slot: int) -> Dictionary:
	var out := {}
	var ch: Object = session.get(&"chronicle") as Object if session != null else null
	if ch == null or not (session.get(&"journey") is Dictionary) or (session.get(&"journey") as Dictionary).is_empty():
		for st: String in STANDINGS + ["arms"]:
			out[st] = true
		return out
	var role := role_of(session, slot)
	for st: String in data().get("roles", {}):
		if role in (data()["roles"][st] as Array):
			out[st] = true
	if session.has_method(&"directive_desk"):
		var rs: Dictionary = session.call(&"directive_desk").call(&"realm_state", slot)
		if bool(rs.get("officer", false)) or bool(rs.get("station", false)) or int(rs.get("rank", -1)) >= DirectiveDesk.UNLOCK_RANK_INDEX:
			out["office"] = true
	var hub: Variant = session.get(&"institutions_hub")
	if hub is Object:
		var guild: Dictionary = (hub as Object).call(&"institution_snapshot", "craft_guild", slot, false)      # theme-lint: ok (InstitutionalRealmHub id)
		if int((guild.get("metrics", {}) as Dictionary).get("memberships_count", 0)) > 0:
			out["guild"] = true           # theme-lint: ok (standing id)
		var uni: Dictionary = (hub as Object).call(&"institution_snapshot", "university", slot, false)
		if not String((uni.get("metrics", {}) as Dictionary).get("degree_token", "unenrolled")) in ["", "unenrolled"]:
			out["learned"] = true
	if _owns_land(session, slot):
		out["land"] = true
	return out


## The Chronicle role of the person `slot` lives as ("" for a newcomer).
static func role_of(session: Object, slot: int) -> String:
	var ch: Object = session.get(&"chronicle") as Object
	var pid := 0
	if ch.has_method(&"players"):
		for row_v: Variant in ch.call(&"players"):
			if int((row_v as Dictionary).get("slot", -1)) == slot and bool((row_v as Dictionary).get("active", false)):
				pid = int((row_v as Dictionary).get("person", 0))
	if pid <= 0 or not ch.has_method(&"get_notables"):
		return ""
	for n_v: Variant in ch.call(&"get_notables", 0):
		if n_v is Dictionary and int((n_v as Dictionary).get("id", 0)) == pid:
			return String((n_v as Dictionary).get("role", ""))
	return ""


static func _owns_land(session: Object, slot: int) -> bool:
	var cards: Dictionary = CivicCardsModel.new(session, slot, UiPanelModel.shared_strings()).property_cards()
	return not (cards.get("owned", []) as Array).is_empty()


## A house card with only the verbs `holds` opens, and a line for each standing it lacks. `closed` when none is left.
static func offer(m: UiPanelModel, card: Dictionary, holds: Dictionary) -> Dictionary:
	var c := card.duplicate()
	var open: Array = []
	var shut := {}
	for d_v: Variant in card.get("action_details", []):
		var d: Dictionary = d_v
		var st := needs(String(d.get("op", "")))
		if st == "" or holds.has(st):
			open.append(d)
		else:
			var said: PackedStringArray = shut.get(st, PackedStringArray())
			said.append(String(d.get("label", "")))
			shut[st] = said
	c["action_details"] = open
	var lines: Array = (card.get("lines", []) as Array).duplicate()
	for st: String in STANDINGS:
		if shut.has(st):
			lines.append(m.t("ledger.who.%s" % st, {"verbs": ", ".join(shut[st])}))
	c["lines"] = lines
	c["closed"] = open.is_empty() and not shut.is_empty()
	return c


# ------------------------------------------------------------------ which pages

## True when `page_id` belongs in this person's index: every journey starts with a few, a standing opens some from the
## first day, and the rest come in once their own matter is met. `model_of`: Callable(page_id) -> the page's model.
static func met(page_id: StringName, holds: Dictionary, model_of: Callable) -> bool:
	var rules: Dictionary = data().get("met", {})
	if String(page_id) in (rules.get("always", []) as Array):
		return true
	for st: Variant in (rules.get("by_standing", {}) as Dictionary).get(String(page_id), []):
		if holds.has(String(st)):
			return true
	var m: Object = model_of.call(page_id)
	if m == null:
		return false
	match page_id:
		&"workshop": return not (m.call(&"known_pattern_cards") as Array).is_empty()
		&"homestead":
			var h: Dictionary = m.call(&"summary_card")
			return bool(h.get("has_estate", false)) or bool(h.get("married", false)) or ["children_count", "pets_count", "plots_count", "creel_count",
				"homestead_count", "business_count", "rowboat_count"].any(func(k: String) -> bool: return int(h.get(k, 0)) > 0)
		&"depth": return not (m.call(&"mount_cards") as Array).is_empty() or not (m.call(&"naval_cards") as Array).is_empty() or not (m.call(&"lordship_cards") as Array).is_empty()
		&"spells": return not (m.call(&"book") as Array).is_empty() or _trained_in_magic(m)      # theme-lint: ok (SpellComposerModel.book)
		&"war_band": return not (m.call(&"member_cards") as Array).is_empty()
		&"law", &"heist": return _charged(model_of.call(&"law"))
		&"war_sea": return not (m.call(&"vessel_cards") as Array).is_empty()
		&"institutions", &"enterprise", &"civic_martial", &"artisans", &"agrarian", &"court_spectacle":
			return int((m.call(&"summary_card") as Dictionary).get("active_engagements", 0)) > 0
	return false


static func _trained_in_magic(m: Object) -> bool:
	var s: Object = m.get(&"session") as Object
	var j: Variant = s.get(&"journey") if s != null else null
	var c: Variant = (j as Dictionary).get("creator", {}) if j is Dictionary else {}
	return c is Dictionary and String((c as Dictionary).get("discipline", "")) in TRAINED_IN_MAGIC


static func _charged(law: Object) -> bool:
	return law != null and (int((law.call(&"standing_card") as Dictionary).get("bounty_cp", 0)) > 0 or not (law.call(&"charge_cards") as Array).is_empty())


## True when `page_id` holds something that will not wait: hunger or an illness, a charge to answer, a debt of quests.
static func pressing(page_id: StringName, model_of: Callable) -> bool:
	var m: Object = model_of.call(page_id) if page_id in [&"needs", &"law", &"journal"] else null
	if m == null:
		return false
	match page_id:
		&"needs":
			for b_v: Variant in (m.call(&"needs_hud") as Dictionary).get("bars", []):
				if String(((b_v as Dictionary).get("status", {}) as Dictionary).get("tone", "")) in ["danger", "caution"]:
					return true
			return not (m.call(&"illness_cards") as Array).is_empty()
		&"law": return _charged(m)
		&"journal": return not (m.call(&"orientation_card") as Dictionary).is_empty() or not (m.call(&"active_quest_cards") as Array).is_empty()
	return false
