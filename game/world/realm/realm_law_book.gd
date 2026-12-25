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

var cried: Dictionary = {}          # saved: {realm, ruler, tags, names {tag: name}} the book last cried in the town
var slots: Dictionary = {}          # saved per slot: {cast_until, hunt_until, alms_day, cast_hour, game, curfew: {...}}
var proclaimed: Array = []          # every change told, newest last (tests)
var last_tick := -1
var _cache: Dictionary = {}         # realm id -> laws, for _cache_key
var _cache_key := ""


# ------------------------------------------------------------------ registry

static func register(p_session: Object) -> RealmLawBook:
	var zzt := Time.get_ticks_usec()
	var gs: Variant = p_session.get(&"game_session") if p_session != null else null
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd register:49")
	if not (gs is Object) or gs == null or not (gs as Object).has_method(&"register_subsystem"):
		return null
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd register:51")
	var cur: Object = (gs as Object).call(&"get_subsystem", SUB_NAME)
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd register:52")
	if cur is RealmLawBook:
		(cur as RealmLawBook).session = p_session
		return cur as RealmLawBook
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd register:55")
	var b := RealmLawBook.new()
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd register:56")
	b.session = p_session
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd register:57")
	(gs as Object).call(&"register_subsystem", SUB_NAME, b)
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd register:58")
	return b


static func of(p_session: Object) -> RealmLawBook:
	var zzt := Time.get_ticks_usec()
	if p_session == null or not is_instance_valid(p_session) or not (&"game_session" in p_session):
		return null
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd of:64")
	return register(p_session)


# ------------------------------------------------------------------ reading

func _ch() -> Object:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _ch:71")
	return s.get(&"chronicle") as Object if s != null else null


func _now() -> int:
	var zzt := Time.get_ticks_usec()
	var ch := _ch()
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _now:76")
	return int(ch.call(&"get_tick")) if ch != null else -1


func _seed() -> int:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _seed:81")
	return int(s.get(&"world_seed")) if s != null else 1


## The realm that holds the walked town (0: none).
func home_realm() -> int:
	var zzt := Time.get_ticks_usec()
	var ch := _ch()
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd home_realm:87")
	var sid := int(session.get(&"active_settlement_id")) if session != null else 0
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd home_realm:88")
	if ch == null or sid == 0:
		return 0
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd home_realm:90")
	for s_v: Variant in ch.call(&"get_settlements"):
		if int((s_v as Dictionary).get("id", 0)) == sid:
			return int((s_v as Dictionary).get("owner", 0))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd home_realm:93")
	return 0


## The people a realm's laws are written by: those of its seat, where the valley knows them, else the Chronicle's own.
func people_of(row: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var vm: Variant = session.get(&"valley_map") if session != null else null
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd people_of:99")
	if vm is Object and vm != null and (vm as Object).has_method(&"hamlet_by_settlement"):
		var h: Dictionary = (vm as Object).call(&"hamlet_by_settlement", int(row.get("capital", 0)))
		if String(h.get("culture", "")) != "":
			return String(h["culture"])
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd people_of:103")
	return HeraldryGenerator.culture_id_from_index(int(row.get("culture_index", 0)))


## The realm as RealmLaws reads it, {} for none.
func realm_row(rid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_read()
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd realm_row:109")
	return ((_cache.get("rows", {}) as Dictionary).get(rid, {}) as Dictionary)


## Every living realm, read once for this hour, this Chronicle and this town.
func _read() -> void:
	var zzt := Time.get_ticks_usec()
	var ch := _ch()
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _read:115")
	if ch == null:
		_cache = {}
		_cache_key = ""
		return
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _read:119")
	var without := _unfelt()
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _read:120")
	var key := "%d:%d:%d:%s:%s" % [ch.get_instance_id(), _now() / 60, int(session.get(&"active_settlement_id")), str(pins), str(without)]
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _read:121")
	if key == _cache_key:
		return
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _read:123")
	var traits := {}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _read:124")
	if ch.has_method(&"get_notables"):
		for p_v: Variant in ch.call(&"get_notables", 0):
			traits[int((p_v as Dictionary).get("id", 0))] = Array((p_v as Dictionary).get("traits", []))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _read:127")
	var rows := {}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _read:128")
	for r_v: Variant in ch.call(&"get_realms"):
		var r: Dictionary = r_v
		if not bool(r.get("alive", true)):
			continue
		var id := int(r.get("id", 0))
		rows[id] = {"id": id, "name": String(r.get("name", "")), "government": String(r.get("government", "")), "culture": people_of(r),
			"ruler_id": int(r.get("leader", 0)), "ruler": String(r.get("leader_name", "")), "traits": traits.get(int(r.get("leader", 0)), []), "without": without, "casting": _casting(id, people_of(r))}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _read:135")
	_cache = {"rows": rows, "home": home_realm(), "laws": {}}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _read:136")
	_cache_key = key


## Whether a spell that can hurt asks a licence among this people ("licensed" or ""): MagicLaw's own rule (cloud SK), which judges
## every cast in the walked town. The realm's laws only say it aloud, and the notice board sells the same licence as the assize.
func _casting(rid: int, people: String) -> String:
	var zzt := Time.get_ticks_usec()
	var knob := String(MagicLaw._Knobs.overrides_of(session).get(MagicLaw.KNOB, "culture"))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _casting:143")
	if rid == home_realm() and session.has_method(&"settlement_culture"):
		people = String(session.call(&"settlement_culture"))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _casting:145")
	return "licensed" if M9SpellComposer.M9_SCHOOLS.any(func(sc: String) -> bool: return MagicLaw.regime_for(knob, people, sc) == "licensed") else ""


func _craft() -> SpellCraft:
	var zzt := Time.get_ticks_usec()
	return SpellCraft.of(session) if session != null and session.get(&"game_session") != null else null


## Laws with nothing to touch in this journey: the well is drawn from only where thirst is played (`player.needs` full), so a
## price on its water would be read at the board and never met.
func _unfelt() -> Array:
	var zzt := Time.get_ticks_usec()
	return [] if String(session.get(&"player_needs_mode")) == String(FullNeedsDiseaseSim.MODE_FULL) else ["water_rights"]


## The laws of realm `rid` (RealmLaws.of), [] for no realm.
func laws_of(rid: int) -> Array:
	var zzt := Time.get_ticks_usec()
	_read()
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd laws_of:161")
	var row := realm_row(rid)
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd laws_of:162")
	if row.is_empty():
		return []
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd laws_of:164")
	var laws: Dictionary = _cache["laws"]
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd laws_of:165")
	if not laws.has(rid):
		var forced: Array = pins.get(rid, pins.get(0, []) if rid == int(_cache["home"]) else [])
		laws[rid] = RealmLaws.of(_seed(), row, forced)
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd laws_of:168")
	return laws[rid]


func here() -> Array:
	var zzt := Time.get_ticks_usec()
	_read()
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd here:173")
	return laws_of(int(_cache.get("home", 0)))


## The law `tag` where it stands in realm `rid` (0: the walked town's), else {}.
func law(tag: String, rid: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for l: Dictionary in (here() if rid == 0 else laws_of(rid)):
		if String(l.tag) == tag:
			return l
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd law:181")
	return {}


func stands(tag: String, rid: int = 0) -> bool:
	var zzt := Time.get_ticks_usec()
	return not law(tag, rid).is_empty()


func n_of(tag: String, key: String, rid: int = 0) -> int:
	var zzt := Time.get_ticks_usec()
	return int((law(tag, rid).get("n", {}) as Dictionary).get(key, 0))


## A line of the words about law `tag`: {law}, {realm}, {ruler} and the law's own numbers are filled in, then `extra`.
func line(key: String, tag: String = "", extra: Dictionary = {}, rid: int = 0) -> String:
	var zzt := Time.get_ticks_usec()
	var vars := extra.duplicate()
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd line:195")
	if tag != "":
		var l := law(tag, rid)
		vars.merge({"law": String(l.get("name", "")), "realm": String(l.get("realm", "")), "ruler": String(l.get("ruler", ""))})
		vars.merge(RealmLaws.number_words(l.get("n", {})))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd line:199")
	return _cap(RealmLaws.fill(String((RealmLaws.words_doc().get("lines", {}) as Dictionary).get(key, key)), vars))


## "By the Water Right of Testmark", "" where the law does not stand.
func by(tag: String, rid: int = 0) -> String:
	var zzt := Time.get_ticks_usec()
	return line("by", tag, {}, rid) if stands(tag, rid) else ""


static func _cap(t: String) -> String:
	var zzt := Time.get_ticks_usec()
	return t.left(1).to_upper() + t.substr(1)


# ------------------------------------------------------------------ a decree's motive (V155)

## The Chronicle's decree kinds that are a ruler's housekeeping (DirectiveKind; a war and its terms speak for themselves).
const DECREES := {1: "raise_taxes", 2: "lower_taxes", 3: "make_peace", 4: "muster", 5: "build_wall"}


## `body` (the news of Chronicle event `ev`) with the motive of whoever gave the decree, in plain words from their own
## traits; `body` itself for any other event.
static func with_motive(p_session: Object, ev: Dictionary, body: String) -> String:
	var zzt := Time.get_ticks_usec()
	var act := String(DECREES.get(int(ev.get("subkind", 0)), ""))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd with_motive:221")
	if act == "" or body == "" or DirectiveDesk._event_kind_name(int(ev.get("kind", 0))) != &"PolicyEnacted":
		return body
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd with_motive:223")
	var actors: Array = ev.get("actors", [])
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd with_motive:224")
	var ch: Object = p_session.get(&"chronicle") as Object if p_session != null else null
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd with_motive:225")
	if actors.is_empty() or ch == null or not ch.has_method(&"get_notables"):
		return body
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd with_motive:227")
	var who := int((actors[0] as Dictionary).get("id", 0))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd with_motive:228")
	for p_v: Variant in ch.call(&"get_notables", 0):
		var p: Dictionary = p_v
		if int(p.get("id", 0)) == who:
			return body.trim_suffix(".") + ". " + RealmLaws.motive(act, Array(p.get("traits", [])), String(p.get("name", "")))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd with_motive:232")
	return body


# ------------------------------------------------------------------ the clock: what is applied, what is cried

## On every step of the clock (RealmCollectors.step): sets what the laws set, cries what changed. {changed, text}.
func check(now: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if last_tick >= 0 and now < last_tick - TICKS_PER_DAY:
		cried = {}                                  # an older world was loaded under this object: start again
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:241")
	last_tick = now
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:242")
	apply()
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:243")
	var rid := int(_cache.get("home", 0))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:244")
	var row := realm_row(rid)
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:245")
	if row.is_empty():
		return {"changed": false}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:247")
	var tags: Array = here().map(func(l: Dictionary) -> String: return String(l.tag))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:248")
	var names := {}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:249")
	for l: Dictionary in here():
		names[String(l.tag)] = String(l.name)
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:251")
	var before := cried
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:252")
	if before.is_empty():
		cried = {"realm": rid, "ruler": int(row.ruler_id), "tags": tags, "names": names}
		return {"changed": false, "first": true}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:255")
	var ch := RealmLaws.change(before.get("tags", []), tags)
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:256")
	var same_realm := int(before.get("realm", 0)) == rid
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:257")
	if same_realm and (ch["in"] as Array).is_empty() and (ch["out"] as Array).is_empty():
		before["ruler"] = int(row.ruler_id)
		return {"changed": false}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:260")
	cried = {"realm": rid, "ruler": int(row.ruler_id), "tags": tags, "names": names}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:261")
	var parts: Array = []
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:262")
	if not same_realm:
		parts.append(line("change_new_realm", String(tags[0]) if not tags.is_empty() else ""))
	elif int(before.get("ruler", 0)) != int(row.ruler_id):
		parts.append(line("change_new_ruler", String(tags[0]) if not tags.is_empty() else ""))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:266")
	for t: String in ch["in"]:
		parts.append(line("change_in", t, {"plain": String(law(t).plain), "reason": String(law(t).reason)}))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:268")
	for t: String in ch["out"]:
		parts.append(line("change_out", "", {"law": String((before.get("names", {}) as Dictionary).get(t, t))}))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:270")
	var text := " ".join(PackedStringArray(parts))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:271")
	_cry(text, now, String(row.name))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:272")
	proclaimed.append({"tick": now, "realm": rid, "in": ch["in"], "out": ch["out"], "text": text})
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd check:273")
	return {"changed": true, "text": text, "in": ch["in"], "out": ch["out"]}


## The town crier's three surfaces: the notice board, a notice and a rumour for each slot in the town.
func _cry(text: String, now: int, realm_name: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s := session
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _cry:279")
	var rc := RealmCollectors.of(s)
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _cry:280")
	if rc == null:
		return
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _cry:282")
	rc._post_board("laws|%d" % now, RealmLaws.fill(line("change_title"), {"realm": realm_name}), text, now)
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _cry:283")
	for slot: int in rc._slots_here():
		rc._notify(slot, "event.PolicyEnacted", text, now, 0.8)
		rc._journal(slot, "laws_%d" % now, line("rumour_change", "", {"text": text}), now)
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _cry:286")
	rc._poll(now)


## What the laws set in the other systems. Idempotent; called on every step, after a load and after a slip is bought.
func apply() -> void:
	var zzt := Time.get_ticks_usec()
	_read()
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd apply:292")
	var s := session
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd apply:293")
	if s == null or _cache.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd apply:295")
	var surf: Variant = s.get(&"surfaces")
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd apply:296")
	if surf is ValleySurfaces:
		(surf as ValleySurfaces).inn_rate_bp = n_of("guest_right", "bed_bp") if stands("guest_right") else BP


## The market's prices and stock under the realm's trade law (ValleySession._sync_market_prices_from_chronicle, on a
## board just written from the Chronicle).
func apply_market(market: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var tag := market_law()
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd apply_market:304")
	if tag == "":
		return
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd apply_market:306")
	var pb := n_of(tag, "price_bp")
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd apply_market:307")
	var sb := n_of(tag, "stock_bp")
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd apply_market:308")
	var mult: Dictionary = market.get("price_mult_bp", {})
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd apply_market:309")
	var stock: Dictionary = market.get("stock", {})
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd apply_market:310")
	for g: Variant in mult.keys():
		mult[g] = clampi(int(mult[g]) * (BP + pb) / BP, ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)
		if stock.has(g):
			stock[g] = maxi(1, int(stock[g]) * (BP + sb) / BP)


func market_law() -> String:
	var zzt := Time.get_ticks_usec()
	for t: String in ["open_market", RealmLaws.CHARTER]:
		if stands(t):
			return t
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd market_law:320")
	return ""


## The trade law as a card's fact ({} when none stands).
func market_fact() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := market_law()
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd market_fact:326")
	return {"k": line("stall_fact", t), "v": line("stall_open" if t == "open_market" else "stall_closed", t)} if t != "" else {}


# ------------------------------------------------------------------ the watch's sheet

## The words for a crime that offends a realm's law, "" for any other.
func crime_line(kind: String) -> String:
	var zzt := Time.get_ticks_usec()
	var t := String(CRIME_LAW.get(kind, "blood_price" if kind in BLOOD_CRIMES else ""))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd crime_line:334")
	return line("crime_" + t, t) if t != "" and stands(t) else ""


## The watch's fine for a crime under the realm's laws; `usual` where none speaks of it.
func fine(kind: String, usual: int) -> int:
	var zzt := Time.get_ticks_usec()
	var t := String(CRIME_LAW.get(kind, ""))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd fine:340")
	if t != "" and t != RealmLaws.CASTING and stands(t):         # a spell's fine is MagicLaw's: a forbidden one costs more
		return n_of(t, "fine_cp")
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd fine:342")
	if kind in BLOOD_CRIMES and stands("blood_price"):
		return maxi(1, usual * n_of("blood_price", "fine_bp") / BP)
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd fine:344")
	return usual


# ------------------------------------------------------------------ a slot's slips

func slot_state(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not slots.has(slot):
		slots[slot] = {"cast_until": -1, "hunt_until": -1, "alms_day": -1, "cast_hour": -1, "game": 0, "curfew": {}}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd slot_state:352")
	return slots[slot]


func days_left(slot: int, key: String) -> int:
	var zzt := Time.get_ticks_usec()
	if key == "cast_until" and _craft() != null:                 # the one licence (SpellCraft keeps and saves it)
		return maxi(0, ceili(float(_craft().licence_until(slot) - _now()) / float(TICKS_PER_DAY)))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd days_left:358")
	return maxi(0, int((slots.get(slot, {}) as Dictionary).get(key, -1)) - _now() / TICKS_PER_DAY)


func have(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var mn := ValleyManor.of(session)
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd have:363")
	return maxi(0, mn.purse_of(slot)) if mn != null else 0


func pay(slot: int, cp: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var mn := ValleyManor.of(session)
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd pay:368")
	return mn != null and have(slot) + cp >= 0 and mn.purse_move(slot, cp)


## What the notice board's clerk does: "licence", "leave" (the hunter's), "alms". {ok, line}.
func ask(slot: int, what: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var day := _now() / TICKS_PER_DAY
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd ask:374")
	var st := slot_state(slot)
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd ask:375")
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
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd ask:404")
	return {"ok": false, "line": ""}


# ------------------------------------------------------------------ the pages

## The notice board's choice that opens the page ({} in a town no realm holds).
func board_choice() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ls := here()
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd board_choice:412")
	if ls.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd board_choice:414")
	return {"id": "laws", "text": line("page_choice", String(ls[0].tag)), "enabled": true, "hint": line("page_hint")}


## The realm's laws in plain words, with what the clerk sells (InteractionCard spec).
func page(slot: int, notice := "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ls := here()
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd page:420")
	if ls.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd page:422")
	var first := String(ls[0].tag)
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd page:423")
	var own := ls.filter(func(l: Dictionary) -> bool: return bool(l.own)).size()
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd page:424")
	var own_line := line("page_own_none" if own == 0 else ("page_own_one" if own == 1 else "page_own_many"), first, {"own_n": own})
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd page:425")
	own_line = own_line.left(1).to_lower() + own_line.substr(1) if own == 1 or own == 0 else own_line
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd page:426")
	var facts: Array = []
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd page:427")
	for l: Dictionary in ls:
		facts.append({"k": String(l.name), "v": line("row", String(l.tag), {"plain": String(l.plain), "reason": String(l.reason),
			"pleases": String(l.pleases), "galls": String(l.galls)})})
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd page:430")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd page:431")
	if stands("magic_license"):
		choices.append(_slip(slot, "licence", "cast_until", "magic_license"))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd page:433")
	if stands("forest_law"):
		choices.append(_slip(slot, "hunt", "hunt_until", "forest_law"))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd page:435")
	if stands("alms"):
		choices.append({"id": "alms", "text": line("alms_ask"), "enabled": true, "hint": line("alms_hint", "alms")})
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd page:437")
	choices.append({"id": "abroad", "text": line("abroad"), "enabled": true, "hint": line("abroad_hint")})
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd page:438")
	choices.append({"id": "leave", "text": line("leave"), "enabled": true})
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd page:439")
	var spec := {"title": line("page_title", first), "subtitle": line("page_sub", first), "body": line("page_body", first,
		{"n": ls.size(), "old": ls.size() - own, "own": own_line}), "facts": facts, "choices": choices, "show_hints": true, "realm_material": RealmLaws.material("page")}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd page:441")
	if notice != "":
		spec["notice"] = {"title": "", "text": notice}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd page:443")
	return spec


func _slip(slot: int, id: String, key: String, tag: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var pre := "licence" if id == "licence" else "leave"
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _slip:448")
	var left := days_left(slot, key)
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _slip:449")
	if left > 0:
		return {"id": id, "text": line(pre + "_have", tag, {"days": left}), "enabled": false, "hint": ""}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _slip:451")
	var cost := n_of(tag, "cost_cp")
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _slip:452")
	var can := have(slot) >= cost
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd _slip:453")
	return {"id": id, "text": line(pre + "_buy", tag), "enabled": can, "hint": line(pre + "_hint", tag) if can else line("short", tag, {"have": have(slot)})}


## The other realms' laws by name, the nearest thing to a traveller's copy.
func abroad_page() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_read()
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd abroad_page:459")
	var facts: Array = []
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd abroad_page:460")
	var home := int(_cache.get("home", 0))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd abroad_page:461")
	var ids: Array = (_cache.get("rows", {}) as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd abroad_page:462")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd abroad_page:463")
	for id: int in ids:
		if id == home or facts.size() >= 6:
			continue
		var ns: Array = laws_of(id).map(func(l: Dictionary) -> String: return String(l.name))
		if not ns.is_empty():
			facts.append({"k": String(realm_row(id).name), "v": ", ".join(PackedStringArray(ns))})
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd abroad_page:469")
	return {"title": line("abroad_title"), "subtitle": "", "body": line("abroad_body") if not facts.is_empty() else line("abroad_none"), "facts": facts,
		"choices": [{"id": "back", "text": line("back"), "enabled": true}, {"id": "leave", "text": line("leave"), "enabled": true}],
		"show_hints": true, "realm_material": RealmLaws.material("page")}


# ------------------------------------------------------------------ save (NOTB, mixed)

func save_chunk_tag() -> String:
	var zzt := Time.get_ticks_usec()
	return "NOTB"


func save_chunk_scope() -> String:
	var zzt := Time.get_ticks_usec()
	return "mixed"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func on_leave_slot(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	slots.erase(slot)


func save_shared_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"schema_version": SCHEMA_VERSION, "cried": {} if cried.is_empty() else {"realm": str(int(cried.realm)), "ruler": str(int(cried.ruler)),
		"tags": (cried.tags as Array).duplicate(), "names": (cried.names as Dictionary).duplicate()}}


func load_shared_dict(d: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (d is Dictionary) or int((d as Dictionary).get("schema_version", -1)) != SCHEMA_VERSION:
		return {"ok": false, "error": "realm_laws: unsupported shared section"}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd load_shared_dict:500")
	cried = {}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd load_shared_dict:501")
	slots.clear()                                   # each slot's own section follows this one
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd load_shared_dict:502")
	_cache_key = ""
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd load_shared_dict:503")
	last_tick = -1
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd load_shared_dict:504")
	var c: Variant = (d as Dictionary).get("cried", {})
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd load_shared_dict:505")
	if c is Dictionary and not (c as Dictionary).is_empty():
		var tags: Array = []
		for t: Variant in ((c as Dictionary).get("tags", []) as Array):
			tags.append(String(t))
		var names := {}
		for t: String in tags:
			names[t] = String(((c as Dictionary).get("names", {}) as Dictionary).get(t, ""))
		cried = {"realm": String((c as Dictionary).get("realm", "0")).to_int(), "ruler": String((c as Dictionary).get("ruler", "0")).to_int(), "tags": tags, "names": names}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd load_shared_dict:513")
	return {"ok": true, "error": ""}


func to_dict(slot: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if slot < 0 or not slots.has(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd to_dict:519")
	return {"schema_version": SCHEMA_VERSION, "slot": (slots[slot] as Dictionary).duplicate(true)}


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (slot is int):
		return {"ok": false, "error": "NOTB.realm_laws needs a slot"}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd from_dict:525")
	slots.erase(int(slot))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd from_dict:526")
	if not (d is Dictionary) or (d as Dictionary).is_empty():
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd from_dict:528")
	if int((d as Dictionary).get("schema_version", -1)) != SCHEMA_VERSION or not ((d as Dictionary).get("slot", null) is Dictionary):
		return {"ok": false, "error": "NOTB[%d].realm_laws: bad section" % int(slot)}
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd from_dict:530")
	var src: Dictionary = (d as Dictionary)["slot"]
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd from_dict:531")
	var st := slot_state(int(slot))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd from_dict:532")
	for k: String in ["cast_until", "hunt_until", "alms_day", "cast_hour", "game"]:
		st[k] = int(src.get(k, st[k]))
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd from_dict:534")
	var cf: Variant = src.get("curfew", {})
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd from_dict:535")
	if cf is Dictionary:
		for k: Variant in (cf as Dictionary).keys():
			st["curfew"][String(k)] = int((cf as Dictionary)[k])
	zzt = LoadTrace.zz(zzt, "realm_law_book.gd from_dict:538")
	return {"ok": true, "error": ""}
