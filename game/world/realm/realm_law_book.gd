class_name RealmLawBook
extends RefCounted
## The laws in force around a live session (cloud U laws, docs/cloud/u/LAWS.md): RealmLaws read off the session's
## Chronicle, and the one place every other system asks "does this law stand here, and what does it cost".
##
##   READS     the realm that holds the walked town, its ruler's traits, its people -> its four to six laws, once an
##             hour of the game clock (nothing is simulated or drawn again: the same Chronicle reads the same)
##   CHECK     on every step of the clock: a book that reads otherwise than the one last cried (a new ruler, a new
##             crown over the town) is proclaimed: notice board, notice, rumour, by name, what is in and what is out
##   APPLIES   what the laws set in other systems: the inn's rate, the market's prices, the licence to cast
##   PAGES     the realm's laws in plain words (the notice board's card), and the other realms' by name
##   SLIPS     a slot's licence to cast, hunter's leave and last alms (coin through the one purse)
##
## GameSession subsystem "realm_laws" (NOTB, mixed): shared, the book last cried; per slot, the slips. A save from
## before it loads: the laws are read and nothing is cried. MULTIPLAYER_READY: per slot, no player singleton.

const SAY_DAYS := 12                # so long the people talk of a change of the laws
const SUB_NAME := "realm_laws"
const SCHEMA_VERSION := 1
const TICKS_PER_DAY := 1440
const BP := 10000
const BLOOD_CRIMES := ["Assault", "Wound", "Kill"]
## Which law a crime on the watch's sheet offends (ValleyLaw's deed kinds).
const CRIME_LAW := {"IllegalCasting": "magic_license", "Poach": "forest_law"}
## A caster is charged once an hour, and only for a spell worked this near the middle of the town.
const CAST_TOWN_M := 90.0

var session: Object:
	get:
		return _session_ref.get_ref() if _session_ref != null else null
	set(v):
		_session_ref = weakref(v) if v != null else null
var _session_ref: WeakRef = null
## Laws that stand in place of the drawn ones (tests and the photographer only; not saved): realm id, or 0 for the
## walked town's -> [tags].
var pins: Dictionary = {}

var cried: Dictionary = {}          # saved: {realm, town (the one he stood in), ruler, tags, names {tag: name}} the book last cried in the town
var slots: Dictionary = {}          # saved per slot: {cast_until, hunt_until, alms_day, cast_hour, game, curfew: {...}}
var change: Dictionary = {}         # saved: the last change cried, as people tell it: {tick, sid, realm, ruler, new, rows: [[tag, "in"/"out", name]]}
var proclaimed: Array = []          # every change told, newest last (tests)
var last_tick := -1
var _cache: Dictionary = {}         # realm id -> laws, for _cache_key
var _cache_key := ""


# ------------------------------------------------------------------ registry

static func register(p_session: Object) -> RealmLawBook:
	var gs: Variant = p_session.get(&"game_session") if p_session != null else null
	if not (gs is Object) or gs == null or not (gs as Object).has_method(&"register_subsystem"):
		return null
	var cur: Object = (gs as Object).call(&"get_subsystem", SUB_NAME)
	if cur is RealmLawBook:
		(cur as RealmLawBook).session = p_session
		return cur as RealmLawBook
	var b := RealmLawBook.new()
	b.session = p_session
	(gs as Object).call(&"register_subsystem", SUB_NAME, b)
	return b


static func of(p_session: Object) -> RealmLawBook:
	if p_session == null or not is_instance_valid(p_session) or not (&"game_session" in p_session):
		return null
	return register(p_session)


# ------------------------------------------------------------------ reading

func _ch() -> Object:
	var s := session
	return s.get(&"chronicle") as Object if s != null else null


func _now() -> int:
	var ch := _ch()
	return int(ch.call(&"get_tick")) if ch != null else -1


func _seed() -> int:
	var s := session
	return int(s.get(&"world_seed")) if s != null else 1


## The realm that holds the walked town (0: none).
func home_realm() -> int:
	var ch := _ch()
	var sid := int(session.get(&"active_settlement_id")) if session != null else 0
	if ch == null or sid == 0:
		return 0
	for s_v: Variant in ch.call(&"get_settlements"):
		if int((s_v as Dictionary).get("id", 0)) == sid:
			return int((s_v as Dictionary).get("owner", 0))
	return 0


## The people a realm's laws are written by: those of its seat, where the valley knows them, else the Chronicle's own.
func people_of(row: Dictionary) -> String:
	var vm: Variant = session.get(&"valley_map") if session != null else null
	if vm is Object and vm != null and (vm as Object).has_method(&"hamlet_by_settlement"):
		var h: Dictionary = (vm as Object).call(&"hamlet_by_settlement", int(row.get("capital", 0)))
		if String(h.get("culture", "")) != "":
			return String(h["culture"])
	return HeraldryGenerator.culture_id_from_index(int(row.get("culture_index", 0)))


## The realm as RealmLaws reads it, {} for none.
func realm_row(rid: int) -> Dictionary:
	_read()
	return ((_cache.get("rows", {}) as Dictionary).get(rid, {}) as Dictionary)


## Every living realm, read once for this hour, this Chronicle and this town.
func _read() -> void:
	var ch := _ch()
	if ch == null:
		_cache = {}
		_cache_key = ""
		return
	var without := _unfelt()
	var key := "%d:%d:%d:%s:%s" % [ch.get_instance_id(), _now() / 60, int(session.get(&"active_settlement_id")), str(pins), str(without + _by_story().values())]
	if key == _cache_key:
		return
	var traits := {}
	if ch.has_method(&"get_notables"):
		for p_v: Variant in ch.call(&"get_notables", 0):
			traits[int((p_v as Dictionary).get("id", 0))] = Array((p_v as Dictionary).get("traits", []))
	var rows := {}
	for r_v: Variant in ch.call(&"get_realms"):
		var r: Dictionary = r_v
		if not bool(r.get("alive", true)):
			continue
		var id := int(r.get("id", 0))
		rows[id] = {"id": id, "name": String(r.get("name", "")), "government": String(r.get("government", "")), "culture": people_of(r),
			"ruler_id": int(r.get("leader", 0)), "ruler": String(r.get("leader_name", "")), "traits": traits.get(int(r.get("leader", 0)), []), "without": without, "casting": _casting(id, people_of(r))}
	_cache = {"rows": rows, "home": home_realm(), "laws": {}}
	_cache_key = key


## Whether a spell that can hurt asks a licence among this people ("licensed" or ""): MagicLaw's own rule (cloud SK), which judges
## every cast in the walked town. The realm's laws only say it aloud, and the notice board sells the same licence as the assize.
func _casting(rid: int, people: String) -> String:
	var knob := String(MagicLaw._Knobs.overrides_of(session).get(MagicLaw.KNOB, "culture"))
	if rid == home_realm() and session.has_method(&"settlement_culture"):
		people = String(session.call(&"settlement_culture"))
	return "licensed" if M9SpellComposer.M9_SCHOOLS.any(func(sc: String) -> bool: return MagicLaw.regime_for(knob, people, sc) == "licensed") else ""


func _craft() -> SpellCraft:
	return SpellCraft.of(session) if session != null and session.get(&"game_session") != null else null


## Laws with nothing to touch in this journey: the well is drawn from only where thirst is played (`player.needs` full), so a
## price on its water would be read at the board and never met.
func _unfelt() -> Array:
	return [] if String(session.get(&"player_needs_mode")) == String(FullNeedsDiseaseSim.MODE_FULL) else ["water_rights"]


## The laws of realm `rid` (RealmLaws.of), [] for no realm.
func laws_of(rid: int) -> Array:
	_read()
	var row := realm_row(rid)
	if row.is_empty():
		return []
	var laws: Dictionary = _cache["laws"]
	if not laws.has(rid):
		var forced: Array = pins.get(rid, pins.get(0, []) if rid == int(_cache["home"]) else [])
		laws[rid] = RealmLaws.of(_seed(), row, forced)
		var st := _by_story()
		if not st.is_empty() and not planted_only_said and rid == int(_cache["home"]) and not (laws[rid] as Array).any(func(l: Dictionary) -> bool: return String(l["tag"]) == String(st["tag"])) \
				and String(row["ruler"]).begins_with(String(st["ruler"])):
			(laws[rid] as Array).append(RealmLaws.tell(row, String(st["tag"]), false).merged({"reason": st["reason"]}, true))
	return laws[rid]


static var planted_only_said := false      # tests: as it was, the curfew of "The Iron Hand" was proclaimed and nobody kept it


## The law a great line's end has laid on the home realm (cloud MQ, "The Crown": whoever governs in the ruler's name has the lanes empty after
## dark): {tag, ruler, reason}, {} without one. It goes with the ruler in whose name it was given.
func _by_story() -> Dictionary:
	var e := StoryEngine.of(session) if session != null and session.get(&"game_session") != null else null
	return e.decree() if e != null else {}


func here() -> Array:
	_read()
	return laws_of(int(_cache.get("home", 0)))


## The law `tag` where it stands in realm `rid` (0: the walked town's), else {}.
func law(tag: String, rid: int = 0) -> Dictionary:
	for l: Dictionary in (here() if rid == 0 else laws_of(rid)):
		if String(l.tag) == tag:
			return l
	return {}


func stands(tag: String, rid: int = 0) -> bool:
	return not law(tag, rid).is_empty()


func n_of(tag: String, key: String, rid: int = 0) -> int:
	return int((law(tag, rid).get("n", {}) as Dictionary).get(key, 0))


## A line of the words about law `tag`: {law}, {realm}, {ruler} and the law's own numbers are filled in, then `extra`.
func line(key: String, tag: String = "", extra: Dictionary = {}, rid: int = 0) -> String:
	var vars := extra.duplicate()
	if tag != "":
		var l := law(tag, rid)
		vars.merge({"law": String(l.get("name", "")), "realm": String(l.get("realm", "")), "ruler": String(l.get("ruler", ""))})
		vars.merge(RealmLaws.number_words(l.get("n", {})))
	return _cap(RealmLaws.fill(String((RealmLaws.words_doc().get("lines", {}) as Dictionary).get(key, key)), vars))


## "By the Water Right of Testmark", "" where the law does not stand.
func by(tag: String, rid: int = 0) -> String:
	return line("by", tag, {}, rid) if stands(tag, rid) else ""


static func _cap(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


# ------------------------------------------------------------------ a decree's motive (V155)

## The Chronicle's decree kinds that are a ruler's housekeeping (DirectiveKind; a war and its terms speak for themselves).
const DECREES := {1: "raise_taxes", 2: "lower_taxes", 3: "make_peace", 4: "muster", 5: "build_wall"}


## `body` (the news of Chronicle event `ev`) with the motive of whoever gave the decree, in plain words from their own
## traits; `body` itself for any other event.
static func with_motive(p_session: Object, ev: Dictionary, body: String) -> String:
	var act := String(DECREES.get(int(ev.get("subkind", 0)), ""))
	if act == "" or body == "" or DirectiveDesk._event_kind_name(int(ev.get("kind", 0))) != &"PolicyEnacted":
		return body
	var actors: Array = ev.get("actors", [])
	var ch: Object = p_session.get(&"chronicle") as Object if p_session != null else null
	if actors.is_empty() or ch == null or not ch.has_method(&"get_notables"):
		return body
	var who := int((actors[0] as Dictionary).get("id", 0))
	for p_v: Variant in ch.call(&"get_notables", 0):
		var p: Dictionary = p_v
		if int(p.get("id", 0)) == who:
			return body.trim_suffix(".") + ". " + RealmLaws.motive(act, Array(p.get("traits", [])), String(p.get("name", "")))
	return body


# ------------------------------------------------------------------ the clock: what is applied, what is cried

## On every step of the clock (RealmCollectors.step): sets what the laws set, cries what changed. {changed, text}.
func check(now: int) -> Dictionary:
	if last_tick >= 0 and now < last_tick - TICKS_PER_DAY:
		change = {}
		cried = {}                                  # an older world was loaded under this object: start again
	last_tick = now
	apply()
	var rid := int(_cache.get("home", 0))
	var row := realm_row(rid)
	if row.is_empty():
		return {"changed": false}
	var tags: Array = here().map(func(l: Dictionary) -> String: return String(l.tag))
	var names := {}
	for l: Dictionary in here():
		names[String(l.tag)] = String(l.name)
	var before := cried
	var town := int(session.get(&"active_settlement_id")) if session != null else 0
	if before.is_empty() or (int(before.get("realm", 0)) != rid and int(before.get("town", -1)) != town):      # walked over a border, or a save that kept no town: nobody took anything
		cried = {"realm": rid, "town": town, "ruler": int(row.ruler_id), "tags": tags, "names": names}
		return {"changed": false, "first": true}
	var ch := RealmLaws.change(before.get("tags", []), tags)
	var same_realm := int(before.get("realm", 0)) == rid
	if same_realm and (ch["in"] as Array).is_empty() and (ch["out"] as Array).is_empty():
		before["ruler"] = int(row.ruler_id)
		before["town"] = town
		return {"changed": false}
	cried = {"realm": rid, "town": town, "ruler": int(row.ruler_id), "tags": tags, "names": names}
	var parts: Array = []
	if not same_realm:
		parts.append(line("change_new_realm", String(tags[0]) if not tags.is_empty() else ""))
	elif int(before.get("ruler", 0)) != int(row.ruler_id):
		parts.append(line("change_new_ruler", String(tags[0]) if not tags.is_empty() else ""))
	for t: String in ch["in"]:
		parts.append(line("change_in", t, {"plain": String(law(t).plain), "reason": String(law(t).reason)}))
	for t: String in ch["out"]:
		parts.append(line("change_out", "", {"law": String((before.get("names", {}) as Dictionary).get(t, t))}))
	var text := " ".join(PackedStringArray(parts))
	var rows: Array = []
	for t: String in ch["in"]:
		rows.append([t, "in", String(names.get(t, t))])
	for t: String in ch["out"]:
		rows.append([t, "out", String((before.get("names", {}) as Dictionary).get(t, t))])
	change = {"tick": now, "sid": town, "realm": String(row.name), "ruler": String(row.ruler),
		"new": "realm" if not same_realm else ("ruler" if int(before.get("ruler", 0)) != int(row.ruler_id) else ""), "rows": rows}
	# What pops up on his screen is the first of it: the whole list hangs on the board and stands in the journal.
	_cry(text, now, String(row.name), text if parts.size() < 2 else String(parts[0]) + " " + line("change_rest"))
	proclaimed.append({"tick": now, "realm": rid, "in": ch["in"], "out": ch["out"], "text": text})
	return {"changed": true, "text": text, "in": ch["in"], "out": ch["out"]}


## The town crier's three surfaces: the notice board, a notice and a rumour for each slot in the town.
func _cry(text: String, now: int, realm_name: String, notice: String) -> void:
	var s := session
	var rc := RealmCollectors.of(s)
	if rc == null:
		return
	rc._post_board("laws|%d" % now, RealmLaws.fill(line("change_title"), {"realm": realm_name}), text, now)
	for slot: int in rc._slots_here():
		rc._notify(slot, "event.PolicyEnacted", notice, now, 0.8)
		rc._journal(slot, "laws_%d" % now, line("rumour_change", "", {"text": text}), now)
	rc._poll(now)


## What one of the people of `sid` says of the last change, as it touches them: {id, text}, one law a person and never the list
## (QA AUDIT_10 row 5: seven edicts read out by whoever was greeted). {} once it is old, or was cried in another town.
func folk_say(sid: int, key: String) -> Dictionary:
	if change.is_empty() or int(change["sid"]) != sid or _now() - int(change["tick"]) > SAY_DAYS * TICKS_PER_DAY or _now() < int(change["tick"]):
		return {}
	var says: Dictionary = RealmLaws.words_doc().get("folk_says", {})
	var all: Array = (change["rows"] as Array).duplicate()
	if String(change["new"]) != "":
		all.append(["new", String(change["new"]), ""])
	if all.is_empty():
		return {}
	var r: Array = all[posmod(hash("%s:%d" % [key, int(change["tick"])]), all.size())]
	var t := String((says.get(String(r[0]), {}) as Dictionary).get(String(r[1]), ""))
	return {} if t == "" else {"id": "law:%d:%s" % [int(change["tick"]), String(r[0])],
		"text": _cap(RealmLaws.fill(t, {"law": String(r[2]), "realm": String(change["realm"]), "ruler": String(change["ruler"])}))}


## What the laws set in the other systems. Idempotent; called on every step, after a load and after a slip is bought.
func apply() -> void:
	_read()
	var s := session
	if s == null or _cache.is_empty():
		return
	var surf: Variant = s.get(&"surfaces")
	if surf is ValleySurfaces:
		(surf as ValleySurfaces).inn_rate_bp = n_of("guest_right", "bed_bp") if stands("guest_right") else BP


## The market's prices and stock under the realm's trade law (ValleySession._sync_market_prices_from_chronicle, on a
## board just written from the Chronicle).
func apply_market(market: Dictionary) -> void:
	var tag := market_law()
	if tag == "":
		return
	var pb := n_of(tag, "price_bp")
	var sb := n_of(tag, "stock_bp")
	var mult: Dictionary = market.get("price_mult_bp", {})
	var stock: Dictionary = market.get("stock", {})
	for g: Variant in mult.keys():
		mult[g] = clampi(int(mult[g]) * (BP + pb) / BP, ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)
		if stock.has(g):
			stock[g] = maxi(1, int(stock[g]) * (BP + sb) / BP)


func market_law(rid: int = 0) -> String:
	for t: String in ["open_market", RealmLaws.CHARTER]:
		if stands(t, rid):
			return t
	return ""


## The trade law as a card's fact ({} when none stands).
func market_fact() -> Dictionary:
	var t := market_law()
	return {"k": line("stall_fact", t), "v": line("stall_open" if t == "open_market" else "stall_closed", t)} if t != "" else {}


# ------------------------------------------------------------------ the watch's sheet

## The words for a crime that offends a realm's law, "" for any other.
func crime_line(kind: String) -> String:
	var t := String(CRIME_LAW.get(kind, "blood_price" if kind in BLOOD_CRIMES else ""))
	return line("crime_" + t, t) if t != "" and stands(t) else ""


## The watch's fine for a crime under the realm's laws; `usual` where none speaks of it.
func fine(kind: String, usual: int) -> int:
	var t := String(CRIME_LAW.get(kind, ""))
	if t != "" and t != RealmLaws.CASTING and stands(t):         # a spell's fine is MagicLaw's: a forbidden one costs more
		return n_of(t, "fine_cp")
	if kind in BLOOD_CRIMES and stands("blood_price"):
		return maxi(1, usual * n_of("blood_price", "fine_bp") / BP)
	return usual


# ------------------------------------------------------------------ a slot's slips

func slot_state(slot: int) -> Dictionary:
	if not slots.has(slot):
		slots[slot] = {"cast_until": -1, "hunt_until": -1, "alms_day": -1, "cast_hour": -1, "game": 0, "curfew": {}}
	return slots[slot]


func days_left(slot: int, key: String) -> int:
	if key == "cast_until" and _craft() != null:                 # the one licence (SpellCraft keeps and saves it)
		return maxi(0, ceili(float(_craft().licence_until(slot) - _now()) / float(TICKS_PER_DAY)))
	return maxi(0, int((slots.get(slot, {}) as Dictionary).get(key, -1)) - _now() / TICKS_PER_DAY)


func have(slot: int) -> int:
	var mn := ValleyManor.of(session)
	return maxi(0, mn.purse_of(slot)) if mn != null else 0


func pay(slot: int, cp: int) -> bool:
	var mn := ValleyManor.of(session)
	return mn != null and have(slot) + cp >= 0 and mn.purse_move(slot, cp)


## What the notice board's clerk does: "licence", "leave" (the hunter's), "alms". {ok, line}.
func ask(slot: int, what: String) -> Dictionary:
	var day := _now() / TICKS_PER_DAY
	var st := slot_state(slot)
	match what:
		"licence", "hunt":
			var tag := "magic_license" if what == "licence" else "forest_law"
			var key := "cast_until" if what == "licence" else "hunt_until"
			if not stands(tag) or days_left(slot, key) > 0:
				return {"ok": false, "line": ""}
			if what == "licence" and _craft() != null and MagicLaw._charged(_craft(), slot):
				return {"ok": false, "line": MagicLaw._word(_craft(), "refuse_charge")}
			var cost := n_of(tag, "cost_cp")
			if not pay(slot, -cost):
				return {"ok": false, "line": line("short", tag, {"have": have(slot)})}
			if what == "licence" and _craft() != null:
				_craft().grant_licence(slot, n_of(tag, "days"))
			else:
				st[key] = day + n_of(tag, "days")
			apply()
			return {"ok": true, "paid": cost, "line": line("licence_done" if what == "licence" else "leave_done", tag)}
		"alms":
			if not stands("alms"):
				return {"ok": false, "line": ""}
			var again := int(st.alms_day) + n_of("alms", "every_days") - day if int(st.alms_day) >= 0 else 0
			if again > 0:
				return {"ok": false, "line": line("alms_later", "alms", {"days": again})}
			if have(slot) >= n_of("alms", "under_cp"):
				return {"ok": false, "line": line("alms_rich", "alms")}
			if not pay(slot, n_of("alms", "give_cp")):
				return {"ok": false, "line": ""}
			st["alms_day"] = day
			return {"ok": true, "paid": -n_of("alms", "give_cp"), "line": line("alms_done", "alms")}
	return {"ok": false, "line": ""}


# ------------------------------------------------------------------ the pages

## The notice board's choice that opens the page ({} in a town no realm holds).
func board_choice() -> Dictionary:
	var ls := here()
	if ls.is_empty():
		return {}
	return {"id": "laws", "text": line("page_choice", String(ls[0].tag)), "enabled": true, "hint": line("page_hint")}


## The realm's laws in plain words, with what the clerk sells (InteractionCard spec).
func page(slot: int, notice := "") -> Dictionary:
	var ls := here()
	if ls.is_empty():
		return {}
	var first := String(ls[0].tag)
	var own := ls.filter(func(l: Dictionary) -> bool: return bool(l.own)).size()
	var own_line := line("page_own_none" if own == 0 else ("page_own_one" if own == 1 else "page_own_many"), first, {"own_n": own})
	own_line = own_line.left(1).to_lower() + own_line.substr(1) if own == 1 or own == 0 else own_line
	var facts: Array = []
	for l: Dictionary in ls:
		facts.append({"k": String(l.name), "v": line("row", String(l.tag), {"plain": String(l.plain), "reason": String(l.reason),
			"pleases": String(l.pleases), "galls": String(l.galls)})})
	var choices: Array = []
	if stands("magic_license"):
		choices.append(_slip(slot, "licence", "cast_until", "magic_license"))
	if stands("forest_law"):
		choices.append(_slip(slot, "hunt", "hunt_until", "forest_law"))
	if stands("alms"):
		choices.append({"id": "alms", "text": line("alms_ask"), "enabled": true, "hint": line("alms_hint", "alms")})
	choices.append({"id": "abroad", "text": line("abroad"), "enabled": true, "hint": line("abroad_hint")})
	choices.append({"id": "leave", "text": line("leave"), "enabled": true})
	var spec := {"title": line("page_title", first), "subtitle": line("page_sub", first), "body": line("page_body", first,
		{"n": ls.size(), "old": ls.size() - own, "own": own_line}), "facts": facts, "choices": choices, "show_hints": true, "realm_material": RealmLaws.material("page")}
	if notice != "":
		spec["notice"] = {"title": "", "text": notice}
	return spec


func _slip(slot: int, id: String, key: String, tag: String) -> Dictionary:
	var pre := "licence" if id == "licence" else "leave"
	var left := days_left(slot, key)
	if left > 0:
		return {"id": id, "text": line(pre + "_have", tag, {"days": left}), "enabled": false, "hint": ""}
	var cost := n_of(tag, "cost_cp")
	var can := have(slot) >= cost
	return {"id": id, "text": line(pre + "_buy", tag), "enabled": can, "hint": line(pre + "_hint", tag) if can else line("short", tag, {"have": have(slot)})}


## The other realms' laws by name, the nearest thing to a traveller's copy.
func abroad_page() -> Dictionary:
	_read()
	var facts: Array = []
	var home := int(_cache.get("home", 0))
	var ids: Array = (_cache.get("rows", {}) as Dictionary).keys()
	ids.sort()
	for id: int in ids:
		if id == home or facts.size() >= 6:
			continue
		var ns: Array = laws_of(id).map(func(l: Dictionary) -> String: return String(l.name))
		if not ns.is_empty():
			facts.append({"k": String(realm_row(id).name), "v": ", ".join(PackedStringArray(ns))})
	return {"title": line("abroad_title"), "subtitle": "", "body": line("abroad_body") if not facts.is_empty() else line("abroad_none"), "facts": facts,
		"choices": [{"id": "back", "text": line("back"), "enabled": true}, {"id": "leave", "text": line("leave"), "enabled": true}],
		"show_hints": true, "realm_material": RealmLaws.material("page")}


# ------------------------------------------------------------------ save (NOTB, mixed)

func save_chunk_tag() -> String:
	return "NOTB"


func save_chunk_scope() -> String:
	return "mixed"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(slot: int) -> void:
	slots.erase(slot)


func save_shared_dict() -> Dictionary:
	return {"schema_version": SCHEMA_VERSION, "cried": {} if cried.is_empty() else {"realm": str(int(cried.realm)), "town": str(int(cried.get("town", -1))), "ruler": str(int(cried.ruler)),
		"tags": (cried.tags as Array).duplicate(), "names": (cried.names as Dictionary).duplicate()},
		"change": {} if change.is_empty() else {"tick": str(int(change.tick)), "sid": str(int(change.sid)), "realm": change.realm, "ruler": change.ruler, "new": change.new, "rows": (change.rows as Array).duplicate(true)}}


func load_shared_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary) or int((d as Dictionary).get("schema_version", -1)) != SCHEMA_VERSION:
		return {"ok": false, "error": "realm_laws: unsupported shared section"}
	cried = {}
	change = {}
	slots.clear()                                   # each slot's own section follows this one
	_cache_key = ""
	last_tick = -1
	var c: Variant = (d as Dictionary).get("cried", {})
	if c is Dictionary and not (c as Dictionary).is_empty():
		var tags: Array = []
		for t: Variant in ((c as Dictionary).get("tags", []) as Array):
			tags.append(String(t))
		var names := {}
		for t: String in tags:
			names[t] = String(((c as Dictionary).get("names", {}) as Dictionary).get(t, ""))
		cried = {"realm": String((c as Dictionary).get("realm", "0")).to_int(), "town": String((c as Dictionary).get("town", "-1")).to_int(), "ruler": String((c as Dictionary).get("ruler", "0")).to_int(), "tags": tags, "names": names}
	var g: Variant = (d as Dictionary).get("change", {})
	if g is Dictionary and (g as Dictionary).get("rows") is Array:
		var rows: Array = ((g as Dictionary)["rows"] as Array).filter(func(r: Variant) -> bool: return r is Array and (r as Array).size() == 3)
		change = {"tick": String((g as Dictionary).get("tick", "0")).to_int(), "sid": String((g as Dictionary).get("sid", "0")).to_int(), "realm": String((g as Dictionary).get("realm", "")),
			"ruler": String((g as Dictionary).get("ruler", "")), "new": String((g as Dictionary).get("new", "")), "rows": rows}
	return {"ok": true, "error": ""}


func to_dict(slot: int = -1) -> Dictionary:
	if slot < 0 or not slots.has(slot):
		return {}
	return {"schema_version": SCHEMA_VERSION, "slot": (slots[slot] as Dictionary).duplicate(true)}


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	if not (slot is int):
		return {"ok": false, "error": "NOTB.realm_laws needs a slot"}
	slots.erase(int(slot))
	if not (d is Dictionary) or (d as Dictionary).is_empty():
		return {"ok": true, "error": ""}
	if int((d as Dictionary).get("schema_version", -1)) != SCHEMA_VERSION or not ((d as Dictionary).get("slot", null) is Dictionary):
		return {"ok": false, "error": "NOTB[%d].realm_laws: bad section" % int(slot)}
	var src: Dictionary = (d as Dictionary)["slot"]
	var st := slot_state(int(slot))
	for k: String in ["cast_until", "hunt_until", "alms_day", "cast_hour", "game"]:
		st[k] = int(src.get(k, st[k]))
	var cf: Variant = src.get("curfew", {})
	if cf is Dictionary:
		for k: Variant in (cf as Dictionary).keys():
			st["curfew"][String(k)] = int((cf as Dictionary)[k])
	return {"ok": true, "error": ""}
