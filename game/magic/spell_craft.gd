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

static var _rules: Dictionary = {}
static var _rules_lock := Mutex.new()     # a worker may ask first (ItemLedger, GearCatalog: SpellBinding)

var session: Object = null
var _slots: Dictionary = {}      # slot -> {schools: [], forms: [], rot_day, licence_until, warned}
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
		_slots[slot] = {"schools": [], "forms": [], "rot_day": -1, "licence_until": -1, "casts": 0, "warned": false}
	return _slots[slot]


func now_tick() -> int:
	var ch: Object = session.get(&"chronicle") as Object if session != null else null
	return int(ch.call(&"get_tick")) if ch != null and ch.has_method(&"get_tick") else 0


func today() -> int:
	return now_tick() / TICKS_PER_DAY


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
	for kind: String in KINDS:
		for id: String in (rules().get(kind, {}) as Dictionary):
			if String(row(kind, id).get("at", "")) == place:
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


## Whether `slot` may learn `id` at `place` now: {ok, reason, price_cp, minutes, skill, level}. reason: "" | "known" |
## "not_here" | "rot_today" | "level" | "broke".
func check(slot: int, kind: String, id: String, place: String) -> Dictionary:
	var r := row(kind, id)
	var p := practice(slot, kind, id)
	var out := {"ok": false, "reason": "", "price_cp": int(r.get("price_cp", 0)), "minutes": int(r.get("minutes", 0)),
		"skill": String(p["skill"]), "level": int(r.get("level", 0))}
	if knows(slot, kind, id):
		out["reason"] = "known"
	elif r.is_empty() or String(r.get("at", "")) != place:
		out["reason"] = "not_here"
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
func learn(slot: int, kind: String, id: String, place: String) -> Dictionary:
	var c := check(slot, kind, id, place)
	if not bool(c["ok"]):
		return c
	_pay(slot, int(c["price_cp"]))
	(_st(slot)[kind] as Array).append(id)
	return c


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


## Writes a spell at a table: {ok, reason, price_cp, minutes, recipe}.
func write(slot: int, school: String, form: String, mods: Array = []) -> Dictionary:
	var w: Dictionary = rules().get("write", {})
	var out := {"ok": false, "reason": "", "price_cp": int(w.get("price_cp", 0)), "minutes": int(w.get("minutes", 0))}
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
	if now.is_empty() and not _slots.has(slot):
		return {}
	var st := _st(slot)
	var out := {"schema_version": SCHEMA_VERSION, "schools": (st["schools"] as Array).duplicate(), "forms": (st["forms"] as Array).duplicate(),
		"rot_day": int(st["rot_day"]), "licence_until": int(st["licence_until"]), "casts": int(st["casts"]), "warned": bool(st["warned"])}
	if bool(st.get("laid", false)):
		out["laid"] = true
	if not now.is_empty():
		out["now"] = now
	if int(st.get("seals", 0)) > 0:
		out.merge({"seals": int(st["seals"]), "bound": bound(slot).duplicate(true), "blade_day": blade_day(slot)})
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
		"casts": maxi(0, int(dd.get("casts", 0))), "warned": bool(dd.get("warned", false))}
	if bool(dd.get("laid", false)):
		st["laid"] = true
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
