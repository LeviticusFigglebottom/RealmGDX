class_name SpellCraft
extends RefCounted
## Cloud SK magic (docs/cloud/sk/MAGIC.md): what a staff-bearer knows of magic in the walked valley, learned for coin,
## time and practice, and what may be written into his book. Rules: data/magic/walked.json. Practice is the skill
## trees' own (SkillBook "elements" / "mysteries"): there is no second skill here.
##
## GameSession subsystem "spell_craft" (PLYR, per player slot). The book itself is ValleyM9SpellBridge's; this decides
## what may enter it (`gate_book`, set as the bridge's book_gate when the session's bridge is bound).

const SUB_NAME := "spell_craft"
const SCHEMA_VERSION := 1
const TICKS_PER_DAY := 1440
const KINDS: Array[String] = ["schools", "forms"]
const _Knobs := preload("res://core/journey_knobs.gd")

static var _rules: Dictionary = {}
static var _rules_lock := Mutex.new()     # a worker may ask first (ItemLedger, GearCatalog: SpellBinding)

var session: Object = null
var _slots: Dictionary = {}      # slot -> {schools: [], forms: [], rot_day, licence_until, casts, warned, owed, favour_day}
var _table_slot := -1            # the slot writing at a table just now (gate_book)
var _words: Dictionary = {}
var live: WeakRef = null              # the valley's SpellField: what a save asks of Will, a mantle, a burn (pack_slot)


static func rules() -> Dictionary:
	_rules_lock.lock()
	var got := _rules_locked()
	_rules_lock.unlock()
	return got


static func _rules_locked() -> Dictionary:
	if _rules.is_empty():
		var d: Variant = DataRoot.load_json("magic/walked.json")
		_rules = d if d is Dictionary else {}
	return _rules


static func register(p_session: Object) -> SpellCraft:
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	if gs == null:
		return null
	var v := gs.get_subsystem(SUB_NAME) as SpellCraft
	if v == null:
		v = SpellCraft.new()
		gs.register_subsystem(SUB_NAME, v)
	v.session = p_session
	var br: Variant = p_session.get(&"m9_spell_bridge")
	if br is ValleyM9SpellBridge:
		(br as ValleyM9SpellBridge).book_gate = v.gate_book
		(br as ValleyM9SpellBridge).law_fn = v.law_of
		(br as ValleyM9SpellBridge).cost_fn = v.price
	return v


static func of(p_session: Object) -> SpellCraft:
	return register(p_session)


## Before a load into a session that has been played: nothing of the journey being left stays where the file says nothing.
static func begin_load(p_session: Object) -> void:
	var c := register(p_session)
	if c != null:
		c._slots.clear()
		c.mended.clear()


## What the last load gave back, per slot, until he has been told (ValleyMagicLife).
var mended: Dictionary = {}


## Whoever has written a spell knew its school and its shape. Builds up to 31 December lost what was learnt when a journey was
## continued, and wrote that down; the written spells they kept, so that much is given back. What it gave.
func mend_from_book(slot: int) -> Array[String]:
	var out: Array[String] = []
	var br := bridge()
	if br == null:
		return out
	for r: Dictionary in br.spellbook_of(slot):
		for w: Array in [["schools", "substance"], ["forms", "form"]]:
			var id := String(r.get(w[1], ""))
			if not row(w[0], id).is_empty() and not knows(slot, w[0], id):
				(_st(slot)[w[0]] as Array).append(id)
				out.append("%s:%s" % [w[0], id])
	if not out.is_empty():
		mended[slot] = out
	return out


## The theme's words for the walked magic (data/themes/<theme>/magic/walked.json).
func words() -> Dictionary:
	if _words.is_empty():
		var d: Variant = DataPacks.theme_json("magic/walked.json")
		_words = d if d is Dictionary else {}
	return _words


func word(section: String, id: String, fill: Dictionary = {}) -> String:
	var v: Variant = words().get(section, "")
	if v is Dictionary:
		v = (v as Dictionary).get(id, "")
	return String(v).format(fill)


func _st(slot: int) -> Dictionary:
	if not _slots.has(slot):
		_slots[slot] = _blank()
	return _slots[slot]


## What a slot holds that never had to do with magic. Asking after it writes such a row (_st), and is no reason to save one (to_dict).
static func _blank() -> Dictionary:
	return {"schools": [], "forms": [], "rot_day": -1, "licence_until": -1, "casts": 0, "warned": false,
		"owed": 0, "favour_day": -1, "pouch": {}}


func now_tick() -> int:
	var ch: Object = session.get(&"chronicle") as Object if session != null else null
	return int(ch.call(&"get_tick")) if ch != null and ch.has_method(&"get_tick") else 0


func today() -> int:
	return now_tick() / TICKS_PER_DAY


# ------------------------------------------------------------------ the journey's own rules (New Journey, "magic.*")

static func knob(p_session: Object, key: String, fallback: Variant) -> Variant:
	return _Knobs.overrides_of(p_session).get(key, fallback) if p_session != null else fallback


## A journey begun without magic (systems.magic off, or magic.prevalence none): no spell answers (ValleySpellCaster.magic_silent),
## so nothing teaches one, no tome lies about and no place of it is offered.
static func silent(p_session: Object) -> bool:
	return not bool(knob(p_session, "systems.magic", true)) or String(knob(p_session, "magic.prevalence", "common")) == "none"


## magic.lore_density: how much teaching there is in the world (tomes, teachers, shrines). 0 = none but one's own practice.
static func lore_of(p_session: Object) -> float:
	if silent(p_session):
		return 0.0
	return clampf(float(knob(p_session, "magic.lore_density", 1.0)), 0.0, 3.0)


## magic.learning_speed as the skill trees want it: the skills of magic -> times their rate; {} at the usual pace.
static func practice_mult(p_session: Object) -> Dictionary:
	var sp := speed_of(p_session)
	var out := {}
	if not is_equal_approx(sp, 1.0):
		for sk: Variant in (rules().get("skill_of", {}) as Dictionary).values():
			out[String(sk)] = sp
	return out


static func speed_of(p_session: Object) -> float:
	return clampf(float(knob(p_session, "magic.learning_speed", 1.0)), 0.25, 4.0)


## Whether anybody at `place` teaches in this journey: no shrine, no person and no table without lore, nor where there is
## no magic at all (lore_of).
func teaches(_place: String) -> bool:
	return lore_of(session) > 0.0


## What a lesson costs in this journey, times its price: dear where few work magic, and where little is written of it.
func price_mult() -> float:
	var j: Dictionary = rules().get("journey", {})
	var by_folk := float((j.get("price", {}) as Dictionary).get(String(knob(session, "magic.prevalence", "common")), 1.0))
	var lim: Array = j.get("lore_price", [1.0, 1.0])
	return by_folk * clampf(1.0 / maxf(lore_of(session), 0.01), float(lim[0]), float(lim[1]))


## A lesson's, a vigil's or a tome's minutes at this journey's learning speed, never under a quarter of an hour.
func minutes_of(r: Dictionary) -> int:
	return maxi(mini(15, int(r.get("minutes", 0))), roundi(float(r.get("minutes", 0)) / speed_of(session)))


## Whether this journey's rules know the school at all (magic.schools, only when the journey names them).
func school_on(id: String) -> bool:
	var s: Variant = knob(session, "magic.schools", null)
	return not (s is Array) or id in (s as Array)


## magic.spellmaking "tutor_only": spells are written beside a teacher, not alone at the table.
func by_tutor_only() -> bool:
	return String(knob(session, "magic.spellmaking", "free")) == "tutor_only"


# ------------------------------------------------------------------ what is known

func knows(slot: int, kind: String, id: String) -> bool:
	return id in ((rules().get("start", {}) as Dictionary).get(kind, []) as Array) or id in (_st(slot).get(kind, []) as Array)


func known(slot: int, kind: String) -> Array[String]:
	var out: Array[String] = []
	var all: Array[String] = M9SpellComposer.M9_SCHOOLS if kind == "schools" else M9SpellComposer.M9_FORMS
	for id: String in all:
		if knows(slot, kind, id):
			out.append(id)
	return out


## The practice that answers for a school (a form asks the better of the two skills): {skill, level}.
func practice(slot: int, kind: String, id: String) -> Dictionary:
	var b := LoreSk.book(session)
	var el := b.level(slot, "elements") if b != null and b.has_slot(slot) else 0
	var my := b.level(slot, "mysteries") if b != null and b.has_slot(slot) else 0
	if kind == "schools":
		var sk := String((rules().get("skill_of", {}) as Dictionary).get(id, "elements"))
		return {"skill": sk, "level": el if sk == "elements" else my}
	return {"skill": "elements" if el >= my else "mysteries", "level": maxi(el, my)}


func row(kind: String, id: String) -> Dictionary:
	return (rules().get(kind, {}) as Dictionary).get(id, {})


## What a place teaches, in the data's order: [{kind, id}].
func taught_at(place: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not teaches(place):
		return out
	for kind: String in KINDS:
		for id: String in (rules().get(kind, {}) as Dictionary):
			if String(row(kind, id).get("at", "")) == place and (kind == "forms" or school_on(id)):
				out.append({"kind": kind, "id": id})
	return out


func coin(slot: int) -> int:
	var s: Object = session.get(&"surfaces") as Object if session != null else null
	return int(s.call(&"coin_of", slot)) if s != null else 0


func _pay(slot: int, cp: int) -> void:
	var s: Object = session.get(&"surfaces") as Object
	s.call(&"credit_coin", slot, -cp)
	var purse: Object = session.get(&"purse") as Object
	if purse != null and purse.has_method(&"reconcile"):
		purse.call(&"reconcile", slot)


## Whether `slot` may learn `id` at `place` now: {ok, reason, price_cp, minutes, skill, level, owed}. reason: "" | "known" |
## "not_here" | "rot_today" | "level" | "broke" | what a tutor will not have ("dislike" | "wanted" | "regard").
## `terms`: how a tutor stands to him (tutor_terms); a tutor teaches nobody he has not been asked by.
func check(slot: int, kind: String, id: String, place: String, terms: Dictionary = {}) -> Dictionary:
	var r := row(kind, id)
	var p := practice(slot, kind, id)
	var out := {"ok": false, "reason": "", "price_cp": ceili(float(r.get("price_cp", 0)) * price_mult()), "minutes": minutes_of(r),
		"skill": String(p["skill"]), "level": int(r.get("level", 0)), "owed": false}
	if place == "tutor":
		out["owed"] = owed(slot) > 0
		out["price_cp"] = 0 if bool(out["owed"]) else ceili(float(out["price_cp"]) * float(terms.get("pace", 1.0)))
	var mine: bool = place == "master" and id in (terms.get("schools", []) as Array)      # a master of the country's towns teaches what his school does (ValleySchools)
	if mine:
		out["price_cp"] = ceili(float(out["price_cp"]) * float(terms.get("pace", 1.0)))
	if knows(slot, kind, id):
		out["reason"] = "known"
	elif r.is_empty() or (String(r.get("at", "")) != place and not mine) or (place == "tutor" and terms.is_empty()) or not teaches(place) or (kind == "schools" and not school_on(id)):
		out["reason"] = "not_here"
	elif String(terms.get("refuses", "")) != "":
		out["reason"] = String(terms["refuses"])
	elif int(terms.get("regard", 0)) < int(r.get("regard", -1000)) and place == "tutor":
		out["reason"] = "regard"
	elif id == "sanctity" and has_mark(slot, "bowl"):
		out["reason"] = "bowl"
	elif id == "sanctity" and rot_today(slot):
		out["reason"] = "rot_today"
	elif int(p["level"]) < int(out["level"]):
		out["reason"] = "level"
	elif coin(slot) < int(out["price_cp"]):
		out["reason"] = "broke"
	else:
		out["ok"] = true
	return out


## Pays and learns. The caller lets the clock run `minutes`. Nothing changes on a refusal.
func learn(slot: int, kind: String, id: String, place: String, terms: Dictionary = {}) -> Dictionary:
	var c := check(slot, kind, id, place, terms)
	if not bool(c["ok"]):
		return c
	if bool(c["owed"]):
		_st(slot)["owed"] = owed(slot) - 1
	elif int(c["price_cp"]) > 0:
		_pay(slot, int(c["price_cp"]))
	(_st(slot)[kind] as Array).append(id)
	return c


## A school or a shape he is given by an old rite (OldRites): no coin and no practice asked, the rite had its own price. False when he
## has it, or when nothing teaches in this journey.
func gift(slot: int, kind: String, id: String) -> bool:
	if knows(slot, kind, id) or not teaches("rite") or row(kind, id).is_empty() or (kind == "schools" and not school_on(id)):
		return false
	(_st(slot)[kind] as Array).append(id)
	return true


# ------------------------------------------------------------------ a person who teaches

static func tutor_rules() -> Dictionary:
	return rules().get("tutor", {})


## How a tutor stands to a learner of this `regard` (his opinion, -1000..1000): {regard, band, pace, refuses}. band: which
## row of "pace" holds (what a lesson costs, how he speaks); refuses: "" | "wanted" | "dislike" | "rot_today".
func tutor_terms(slot: int, regard: int, wanted := false) -> Dictionary:
	var t := tutor_rules()
	var band := 0
	var rows: Array = t.get("pace", [])
	for i in rows.size():
		if regard >= int(rows[i][0]):
			band = i
	var out := {"regard": regard, "band": band, "pace": float(rows[band][1]) if not rows.is_empty() else 1.0, "refuses": ""}
	if wanted:
		out["refuses"] = "wanted"
	elif regard < int(t.get("refuse_below", -1000)):
		out["refuses"] = "dislike"
	elif rot_today(slot):
		out["refuses"] = "rot_today"
	return out


## Lessons a tutor owes this slot for a favour.
func owed(slot: int) -> int:
	return int(_st(slot)["owed"])


## Whether the tutor would take a favour now (one in favour.days): the goods themselves are the caller's to count.
func favour_open(slot: int) -> bool:
	var last := int(_st(slot)["favour_day"])
	return last < 0 or today() < last or today() - last >= int((tutor_rules().get("favour", {}) as Dictionary).get("days", 0))


func note_favour(slot: int) -> void:
	_st(slot)["favour_day"] = today()
	_st(slot)["owed"] = clampi(owed(slot) + int((tutor_rules().get("favour", {}) as Dictionary).get("gives", 1)), 0, 9)


# ------------------------------------------------------------------ a book that teaches

static func tome(tome_id: String) -> Dictionary:
	var r: Variant = (rules().get("tomes", {}) as Dictionary).get(tome_id, {})
	return r if r is Dictionary else {}


## Whether `slot` could learn from this tome now: {ok, reason, kind, id, minutes, skill, level}; reason "" | "known" |
## "level" | "not_here" (no such book).
func check_tome(slot: int, tome_id: String) -> Dictionary:
	var r := tome(tome_id)
	var kind := String(r.get("kind", "schools"))
	var id := String(r.get("id", ""))
	var p := practice(slot, kind, id)
	var out := {"ok": false, "reason": "", "kind": kind, "id": id, "minutes": minutes_of(r), "skill": String(p["skill"]), "level": int(r.get("level", 0))}
	if r.is_empty():
		out["reason"] = "not_here"
	elif kind == "schools" and not school_on(id):
		out["reason"] = "school_off"
	elif knows(slot, kind, id):
		out["reason"] = "known"
	elif int(p["level"]) < int(out["level"]):
		out["reason"] = "level"
	else:
		out["ok"] = true
	return out


## Reads a tome through: learned, and the book is as it was. The caller lets the clock run `minutes`.
func read_tome(slot: int, tome_id: String) -> Dictionary:
	var c := check_tome(slot, tome_id)
	if bool(c["ok"]):
		(_st(slot)[String(c["kind"])] as Array).append(String(c["id"]))
	return c


## A tome put into `slot`'s pack from outside the shops and hoards (what a story pays with). The item's id, 0 when none.
func give_thing(slot: int, tome_id: String, place := "") -> int:
	var gear := PlayerGear.of(session, slot)
	if gear == null or tome(tome_id).is_empty():
		return 0
	var ctx := GearMaker.context(session, int(gear.ledger.slot_state(slot).get("person_id", 0)), "middling", gear.ledger.revision)
	if place != "":
		ctx["place"] = place
	var it := GearMaker.make(gear.ledger.data, tome_id, ctx)
	return int(gear.take_new(it).get("item_id", 0)) if it != null else 0


# ------------------------------------------------------------------ the marks the places of magic leave (PlaceMagic)

const MARKS: Array[String] = ["debt", "bowl", "witch"]

func has_mark(slot: int, id: String) -> bool:
	return _slots.has(slot) and ((_slots[slot] as Dictionary).get("marks", {}) as Dictionary).has(id)


## The mark itself ({} when he bears none): {day, at (the place) or jar (what she keeps)}.
func mark(slot: int, id: String) -> Dictionary:
	return ((_slots[slot] as Dictionary).get("marks", {}) as Dictionary).get(id, {}) if _slots.has(slot) else {}


func set_mark(slot: int, id: String, row_: Dictionary) -> void:
	var st := _st(slot)
	if not st.has("marks"):
		st["marks"] = {}
	(st["marks"] as Dictionary)[id] = row_


func drop_mark(slot: int, id: String) -> void:
	((_st(slot)).get("marks", {}) as Dictionary).erase(id)


static func _marks_kept(src: Dictionary) -> Dictionary:
	var out := {}
	for id: String in MARKS:
		if not (src.get(id) is Dictionary):
			continue
		var r: Dictionary = src[id]
		var o := {"day": int(r.get("day", -1))}
		for k: String in ["at", "jar"]:
			if r.get(k) is String:
				o[k] = String(r[k])
		out[id] = o
	return out


## What he was taught, as "schools:<id>" and "forms:<id>" (not what every hand knows from the start).
func learned(slot: int) -> Array[String]:
	var out: Array[String] = []
	for kind: String in KINDS:
		for id: String in (_st(slot)[kind] as Array):
			out.append("%s:%s" % [kind, id])
	return out


## One thing learned for another, at no level and no coin (the witch): the given is forgotten, and so is every written
## spell that needs it.
func swap(slot: int, give: String, take: String) -> void:
	var kind := give.get_slice(":", 0)
	var id := give.get_slice(":", 1)
	(_st(slot)[kind] as Array).erase(id)
	(_st(slot)[take.get_slice(":", 0)] as Array).append(take.get_slice(":", 1))
	var br := bridge()
	if br == null:
		return
	var book := br.spellbook_of(slot)
	for i in range(book.size() - 1, -1, -1):
		if String(book[i].get("substance" if kind == "schools" else "form", "")) == id:
			br.forget_composed(slot, i)


# ------------------------------------------------------------------ what a spell costs

## The Will a spell of this school and shape asks in the walked valley (walked.json "will"): the shape's price times the
## school's, times its flourishes' own (data/magic/modifiers.json cost_mult). Below 0 when the data names no price for
## it: then the composer's cost by matter stands.
static func will_cost(school: String, form: String, mods_mult := 1.0) -> float:
	var w: Dictionary = rules().get("will", {})
	var f := float((w.get("forms", {}) as Dictionary).get(form, -1.0))
	return f if f < 0.0 else maxf(1.0, roundf(f * float((w.get("schools", {}) as Dictionary).get(school, 1.0)) * mods_mult))


## A number of the known bolts (Flame, Tide, Storm off the staff: walked.json bodies.known_bolt), or `fallback`.
static func known_bolt(key: String, fallback: Variant) -> Variant:
	return ((rules().get("bodies", {}) as Dictionary).get("known_bolt", {}) as Dictionary).get(key, fallback)


## The bridge's cost_fn: the recipe at the walked valley's price (a book saved under other prices too).
func price(recipe: Dictionary) -> Dictionary:
	var br := bridge()
	var mult := 1.0
	for m: Variant in recipe.get("modifiers", []):
		mult *= float((br.composer.modifiers.get(String(m), {}) as Dictionary).get("cost_mult", 1.0)) if br != null else 1.0
	var c := will_cost(String(recipe.get("substance", "")), String(recipe.get("form", "")), mult)
	if c >= 0.0 and recipe.has("will_cost"):
		recipe["will_cost"] = int(c)
	return recipe


# ------------------------------------------------------------------ the book

func bridge() -> ValleyM9SpellBridge:
	return session.get(&"m9_spell_bridge") as ValleyM9SpellBridge if session != null else null


func book_max() -> int:
	return int(rules().get("book_max", 6))


## The bridge's book_gate: "" when this recipe may enter the slot's book, else an error id (error.spell.<id>).
func gate_book(slot: int, school: String, form: String, _mods: Array) -> String:
	if not knows(slot, "schools", school):
		return "unknown_school"
	if not knows(slot, "forms", form):
		return "unknown_form"
	if _table_slot != slot:
		return "needs_table"
	return ""


## The rank a shape is written at: the plain ones 1, the wide ones 2, one more for a flourish (its cell cap and floor).
static func rank_of(form: String, mods: Array) -> int:
	return (1 if form in ["touch", "bolt"] else 2) + (1 if not mods.is_empty() else 0)


## The flourishes that make a spell of this school and shape: ids, in the data's order; none below flourish_level.
func flourishes(slot: int, school: String, form: String) -> Array[String]:
	var out: Array[String] = []
	var br := bridge()
	if br == null or int(practice(slot, "schools", school)["level"]) < int(rules().get("flourish_level", 20)):
		return out
	for m: String in rules().get("flourishes", []):
		if bool(br.compose_for_slot(slot, school, form, [m], {"rank": rank_of(form, [m]), "with_tutor": true}, false).get("ok", false)):
			out.append(m)
	return out


## Writes a spell at a table: {ok, reason, price_cp, minutes, recipe}. `given`: another hand writes it into his book, and it costs him nothing.
func write(slot: int, school: String, form: String, mods: Array = [], given := false) -> Dictionary:
	var w: Dictionary = rules().get("write", {})
	var out := {"ok": false, "reason": "", "price_cp": 0 if given else int(w.get("price_cp", 0)), "minutes": int(w.get("minutes", 0))}
	var br := bridge()
	if br == null:
		out["reason"] = "not_here"
		return out
	if br.spellbook_of(slot).size() >= book_max():
		out["reason"] = "book_full"
	elif coin(slot) < int(out["price_cp"]):
		out["reason"] = "broke"
	elif not mods.is_empty() and not (String(mods[0]) in flourishes(slot, school, form)):
		out["reason"] = "flourish"
	if String(out["reason"]) != "":
		return out
	_table_slot = slot
	var rec := br.compose_for_slot(slot, school, form, mods, {"rank": rank_of(form, mods), "with_tutor": true}, true)
	_table_slot = -1
	if not bool(rec.get("ok", false)):
		out["reason"] = String(rec.get("error", "not_here"))
		return out
	_pay(slot, int(out["price_cp"]))
	out["ok"] = true
	out["recipe"] = rec
	return out


# ------------------------------------------------------------------ the reagent pouch

static func pouch_rules() -> Dictionary:
	return rules().get("pouch", {})


## How many written spells of `school` the slot's pouch still feeds.
func pouch(slot: int, school: String) -> int:
	return int((_st(slot)["pouch"] as Dictionary).get(school, 0))


## Measures of a school's stuff the slot carries in his pack.
func pouch_stuff(slot: int, school: String) -> int:
	var f: Dictionary = (pouch_rules().get("from", {}) as Dictionary).get(school, {})
	if f.has("goods"):
		return int((session.get(&"surfaces") as Object).call(&"goods_of", slot, StringName(String(f["goods"]))))
	return StationCraft.flora_count(session, slot, String(f["flora"])) if f.has("flora") else 0


## Whether a measure of a school's stuff may go into the pouch now: {ok, reason ("" | "level" | "full" | "lacks" | "not_here"),
## have, now, skill, level}.
func check_pouch(slot: int, school: String) -> Dictionary:
	var r := pouch_rules()
	var p := practice(slot, "schools", school)
	var out := {"ok": false, "reason": "", "have": pouch_stuff(slot, school), "now": pouch(slot, school), "skill": String(p["skill"]), "level": int(r.get("level", 0))}
	if not (r.get("from", {}) as Dictionary).has(school) or not knows(slot, "schools", school):
		out["reason"] = "not_here"
	elif int(p["level"]) < int(out["level"]):
		out["reason"] = "level"
	elif int(out["now"]) + int(r.get("casts", 0)) > int(r.get("most", 0)):
		out["reason"] = "full"
	elif int(out["have"]) < 1:
		out["reason"] = "lacks"
	else:
		out["ok"] = true
	return out


## The pouch filled to the brim with a school's stuff, found and not bought (OldRites).
func gift_pouch(slot: int, school: String) -> void:
	(_st(slot)["pouch"] as Dictionary)[school] = maxi(pouch(slot, school), int(pouch_rules().get("most", 0)))


func fill_pouch(slot: int, school: String) -> Dictionary:
	var c := check_pouch(slot, school)
	if not bool(c["ok"]):
		return c
	var f: Dictionary = pouch_rules()["from"][school]
	if f.has("goods"):
		(session.get(&"surfaces") as Object).call(&"credit_goods", slot, StringName(String(f["goods"])), -1)
	else:
		StationCraft.take_flora(session, slot, String(f["flora"]), 1)
	(_st(slot)["pouch"] as Dictionary)[school] = int(c["now"]) + int(pouch_rules()["casts"])
	c["now"] = pouch(slot, school)
	return c


## The written recipe as it leaves this hand now: fed from the pouch (a copy, stronger and longer lasting, "fed": true), or
## itself when the pouch holds nothing for it. The book's own page is never changed. spend_pouch counts it once it is cast.
func fed(slot: int, recipe: Dictionary) -> Dictionary:
	if pouch(slot, String(recipe.get("substance", ""))) <= 0:
		return recipe
	var out := recipe.duplicate(true)
	out["intensity_mult"] = float(recipe.get("intensity_mult", 1.0)) * float(pouch_rules().get("strength", 1.0))
	out["lifetime_mult"] = float(recipe.get("lifetime_mult", 1.0)) * float(pouch_rules().get("lasts", 1.0))
	out["fed"] = true
	return out


## A fed spell has left the hand: true when it took the last of its stuff.
func spend_pouch(slot: int, recipe: Dictionary) -> bool:
	if not bool(recipe.get("fed", false)):
		return false
	var pch: Dictionary = _st(slot)["pouch"]
	var sc := String(recipe.get("substance", ""))
	pch[sc] = maxi(0, int(pch.get(sc, 0)) - 1)
	if int(pch[sc]) > 0:
		return false
	pch.erase(sc)
	return true


# ------------------------------------------------------------------ a staff

## The first staff in a hand lays the known spells on the free ones of the quick keys (QA: 6 and 7 were empty and nobody said
## why). Once: a key the player clears afterwards stays clear. True when it laid something.
func lay_spells(slot: int, gear: PlayerGear) -> bool:
	if gear == null or bool(_st(slot).get("laid", false)) or gear.spells().is_empty():
		return false
	_st(slot)["laid"] = true
	var put := false
	for sp: String in gear.spells():
		var had := range(1, ItemLedger.QUICK_CELLS + 1).any(func(c: int) -> bool: return String(gear.quick(c).get("name", "")) == sp)
		put = (not had and gear.quick_spell(sp) != 0) or put
	return put


func staff_price() -> int:
	return int((rules().get("staff", {}) as Dictionary).get("price_cp", 0))


## A plain staff that answers to spells, bought into `gear` (its first free quick cell). {ok, reason, price_cp}.
func buy_staff(slot: int, gear: PlayerGear) -> Dictionary:
	var r: Dictionary = rules().get("staff", {})
	var out := {"ok": false, "reason": "", "price_cp": staff_price()}
	if coin(slot) < staff_price():
		out["reason"] = "broke"
		return out
	var ctx := GearMaker.context(session, int(gear.ledger.slot_state(slot).get("person_id", 0)), "common", gear.ledger.revision)
	var it := GearMaker.make(gear.ledger.data, String(r.get("base_id", "")), ctx, {"tier": String(r.get("tier", "iron")), "focus": true})
	var got: Dictionary = gear.ledger.add_item(slot, it) if it != null else {}
	if int(got.get("item_id", 0)) == 0:
		out["reason"] = "no_room"
		return out
	_pay(slot, staff_price())
	gear.quick_add(int(got["item_id"]))
	gear.changed.emit(slot)
	out["ok"] = true
	return out


# ------------------------------------------------------------------ rot's stain, the licence

## Counts a spell cast; true once, on the cast after which a hand that learned nothing yet is told where to learn.
func note_cast(slot: int) -> bool:
	var st := _st(slot)
	st["casts"] = mini(int(st["casts"]) + 1, 1000000)
	return int(st["casts"]) == int(rules().get("hint_after_casts", 5)) and (st["schools"] as Array).is_empty() and (st["forms"] as Array).is_empty()


## A hand that used rot today is not heard by sanctity until tomorrow (MAGIC.md: the two shut each other out).
func note_rot(slot: int) -> void:
	_st(slot)["rot_day"] = today()


func rot_today(slot: int) -> bool:
	return int(_st(slot)["rot_day"]) == today()


func licensed(slot: int) -> bool:
	return now_tick() < int(_st(slot)["licence_until"])


func grant_licence(slot: int, days: int) -> void:
	_st(slot)["licence_until"] = now_tick() + days * TICKS_PER_DAY
	_st(slot)["warned"] = false      # a clean hand again: when it runs out the town says so once more (MagicLaw)


func licence_until(slot: int) -> int:
	return int(_st(slot)["licence_until"])


## The town has told this hand once that it wants a licence (MagicLaw): the next one seen is charged.
func warn(slot: int) -> void:
	_st(slot)["warned"] = true


func warned(slot: int) -> bool:
	return bool(_st(slot)["warned"])


# ------------------------------------------------------------------ the spells bound to his blades (SpellBinding)

## The seals he holds: [{seal, school}], the oldest first. Each keeps some of his Will.
func bound(slot: int) -> Array:
	return (_slots[slot] as Dictionary).get("bound", []) if _slots.has(slot) else []


func holds(slot: int, seal: String) -> bool:
	return seal != "" and bound(slot).any(func(r: Dictionary) -> bool: return String(r["seal"]) == seal)


## A seal no other binding of anyone here has ever had.
func new_seal(slot: int, school: String) -> String:
	var st := _st(slot)
	st["seals"] = int(st.get("seals", 0)) + 1
	var seal := "%d.%d" % [slot, int(st["seals"])]
	st["bound"] = bound(slot) + [{"seal": seal, "school": school}]
	return seal


func let_go(slot: int, seal: String) -> bool:
	if not holds(slot, seal):
		return false
	_st(slot)["bound"] = bound(slot).filter(func(r: Dictionary) -> bool: return String(r["seal"]) != seal)
	return true


## The day the town last answered for a spell on his drawn blade.
func blade_day(slot: int) -> int:
	return int((_slots.get(slot, {}) as Dictionary).get("blade_day", -1))


func note_blade(slot: int) -> void:
	_st(slot)["blade_day"] = today()


func _load_bound(st: Dictionary, dd: Dictionary) -> void:
	if int(dd.get("seals", 0)) <= 0:
		return
	st["seals"] = int(dd["seals"])
	st["blade_day"] = int(dd.get("blade_day", -1))
	var out: Array = []
	for r: Variant in (dd.get("bound", []) if dd.get("bound") is Array else []):
		if r is Dictionary and String(r.get("seal", "")) != "" and out.size() < int((rules().get("binding", {}) as Dictionary).get("max_held", 0)):
			out.append({"seal": String(r["seal"]), "school": String(r.get("school", ""))})
	st["bound"] = out


## Told once in the training yard that this is forbidden here (MagicLaw; kept in the save once it was said).
func warn_yard(slot: int) -> void:
	_st(slot)["yard_warned"] = true


func yard_warned(slot: int) -> bool:
	return bool(_st(slot).get("yard_warned", false))


## The bridge's law_fn: what the law here says of a recipe in this slot's hand ({regime, crime}).
func law_of(slot: int, recipe: Dictionary) -> Dictionary:
	return MagicLaw.judge(self, slot, recipe)


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(slot: int) -> void:
	_slots.erase(slot)


## What the load brought of each player's Will and what lay on him, once (SpellField._journey): slot -> SpellField.pack_slot.
func take_now() -> Dictionary:
	var out := {}
	for s: int in _slots:
		var st: Dictionary = _slots[s]
		if not (st.get("now", {}) as Dictionary).is_empty():
			out[s] = st["now"]
		st.erase("now")
	return out


func to_dict(slot: int = -1) -> Dictionary:
	if slot < 0:
		return {}
	var f: Object = live.get_ref() if live != null else null
	var now: Dictionary = {}
	if _slots.has(slot) and _slots[slot].has("now"):
		now = (_slots[slot]["now"] as Dictionary).duplicate(true)      # loaded and not taken up yet
	elif f != null:
		now = f.call(&"pack_slot", slot)
	if now.is_empty() and (not _slots.has(slot) or _slots[slot] == _blank()):
		return {}
	var st := _st(slot)
	var out := {"schema_version": SCHEMA_VERSION, "schools": (st["schools"] as Array).duplicate(), "forms": (st["forms"] as Array).duplicate(),
		"rot_day": int(st["rot_day"]), "licence_until": int(st["licence_until"]), "casts": int(st["casts"]), "warned": bool(st["warned"])}
	if bool(st.get("laid", false)):
		out["laid"] = true
	if int(st["owed"]) > 0 or int(st["favour_day"]) >= 0:      # only once a favour was done: older saves keep their bytes
		out["owed"] = int(st["owed"])
		out["favour_day"] = int(st["favour_day"])
	if not (st.get("marks", {}) as Dictionary).is_empty():
		out["marks"] = _marks_kept(st["marks"])
	if not (st["pouch"] as Dictionary).is_empty():
		out["pouch"] = (st["pouch"] as Dictionary).duplicate()
	if not now.is_empty():
		out["now"] = now
	if int(st.get("seals", 0)) > 0:
		out.merge({"seals": int(st["seals"]), "bound": bound(slot).duplicate(true), "blade_day": blade_day(slot)})
	if yard_warned(slot):
		out["yard_warned"] = true
	return out


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	if not (slot is int):
		return {"ok": false, "error": "PLYR.spell_craft needs a slot"}
	var s := int(slot)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].spell_craft is not a Dictionary" % s}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(s)
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "PLYR[%d].spell_craft: bad schema" % s}
	var st := {"schools": [], "forms": [], "rot_day": int(dd.get("rot_day", -1)), "licence_until": int(dd.get("licence_until", -1)),
		"casts": maxi(0, int(dd.get("casts", 0))), "warned": bool(dd.get("warned", false)),
		"owed": clampi(int(dd.get("owed", 0)), 0, 9), "favour_day": int(dd.get("favour_day", -1)), "pouch": {}}
	if bool(dd.get("laid", false)):
		st["laid"] = true
	if dd.get("marks") is Dictionary:
		st["marks"] = _marks_kept(dd["marks"])
	if dd.get("pouch") is Dictionary:
		for sc: Variant in dd["pouch"]:
			if (pouch_rules().get("from", {}) as Dictionary).has(String(sc)) and int(dd["pouch"][sc]) > 0:
				(st["pouch"] as Dictionary)[String(sc)] = mini(int(dd["pouch"][sc]), int(pouch_rules().get("most", 0)))
	if bool(dd.get("yard_warned", false)):
		st["yard_warned"] = true
	if dd.get("now") is Dictionary:
		st["now"] = (dd["now"] as Dictionary).duplicate(true)
	_load_bound(st, dd)
	for kind: String in KINDS:
		var src: Variant = dd.get(kind, [])
		if not (src is Array):
			return {"ok": false, "error": "PLYR[%d].spell_craft.%s is not an Array" % [s, kind]}
		for id: Variant in src:
			if not row(kind, String(id)).is_empty() and not (String(id) in (st[kind] as Array)):
				(st[kind] as Array).append(String(id))
	_slots[s] = st
	return {"ok": true, "error": ""}
