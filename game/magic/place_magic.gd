class_name PlaceMagic
extends RefCounted
## The places of magic among the 88 (docs/cloud/sk/PLACES_OF_MAGIC.md): what can be done at one that is done nowhere else,
## and the mark it leaves on him. Rows for the place's own card (ValleyPlaces asks `rows`, `at_thing`, `choose`), the hours that
## follow (`tick`, from ValleyMagicLife), and what a mark does where it is felt: a fall (RigActor.spared), a foe's fall (`on_hit`),
## sanctity shut (ValleySpellCaster, SpellCraft.check). Numbers: data/magic/places.json; words: the theme's magic/places.json.
##   debt    the hanging tree by night: cut him down, beat those who hanged him; the next blow that would fell him does not
##   bowl    the altar: a foe's fall gives Will, a sixth of his health is gone, sanctity is shut; washed off at a shrine
## The witch's hut leaves none: she trades one thing learned for another.
## Marks are kept by SpellCraft (per slot); what was done to a place by WildPlacesStore (shared).

const ACT := "pm:"
const FOE := "pm_hang_"
const LASTS: Array[String] = ["cut", "bled", "broken"]      # what stays done at a place: the day, in WildPlacesStore.place(id)

static var _rules: Dictionary = {}
static var _theme: Dictionary = {}
static var _menu: Dictionary = {}          # slot -> {id, give}: the witch's card on its second and third page

var fight: Dictionary = {}                 # the men at the hanging tree: {id, foes, slot}


static func rules() -> Dictionary:
	if _rules.is_empty():
		var d: Variant = DataRoot.load_json("magic/places.json")
		_rules = d if d is Dictionary else {}
	return _rules


static func place_rule(poi: String) -> Dictionary:
	return (rules().get("places", {}) as Dictionary).get(poi, {})


static func mark_rule(id: String) -> Dictionary:
	return (rules().get("marks", {}) as Dictionary).get(id, {})


static func word(section: String, id: String, field := "", fill := {}) -> String:
	if _theme.is_empty():
		var d: Variant = DataPacks.theme_json("magic/places.json")
		_theme = d if d is Dictionary else {}
	var v: Variant = (_theme.get(section, {}) as Dictionary).get(id, "")
	if v is Dictionary:
		v = (v as Dictionary).get(field, "")
	return String(v).format(fill)


static func of(lv: Node) -> PlaceMagic:
	var ml := ValleyMagicLife.of(lv)
	return ml.place_magic if ml != null else null


static func _slot(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


static func _places(lv: Node) -> ValleyPlaces:
	var vl := ValleyLife.of(lv)
	return vl.provider("places") as ValleyPlaces if vl != null else null


static func _row(id: String, on := true, hint := "", fill := {}) -> Dictionary:
	var kind := id.get_slice(":", 0)
	return {"id": ACT + id, "text": word("rows", kind, "text", fill), "hint": hint if hint != "" else word("rows", kind, "hint", fill), "enabled": on}


# ------------------------------------------------------------------ the card

## A card was opened by the key: her first page.
static func fresh(lv: Node) -> void:
	_menu.erase(_slot(lv))


## The card's rows with this place's own act before the last ("go on your way").
static func rows(lv: Node, id: String, poi: String, choices: Array) -> Array:
	var own := own_rows(lv, id, poi)
	if own.is_empty():
		return choices
	if _menu.has(_slot(lv)) and poi == "witch_hut":
		return own
	return choices.slice(0, choices.size() - 1) + own + choices.slice(choices.size() - 1)


static func own_rows(lv: Node, id: String, poi: String) -> Array:
	var c := ValleyMagicLife.craft(lv)
	var pl := _places(lv)
	var r := place_rule(poi)
	if c == null or pl == null or r.is_empty() or not ValleyMagicLife._magic_on(lv):
		return []
	var slot := _slot(lv)
	var st: Dictionary = pl.store(lv).place(id)
	var open := String(r.get("hours", "")) == "" or pl.wp.in_hours(String(r["hours"]), ValleyPlaces.hour(lv))
	match String(r["act"]):
		"cut":
			if int(st.get("cut", -1)) >= 0 or (of(lv) != null and not of(lv).fight.is_empty()):
				return []
			return [_row("cut", open, "" if open else word("rows", "cut", "shut"))]
		"bowl":
			if int(st.get("broken", -1)) >= 0:
				var due := int(st["broken"]) + int(r["gift_after_days"]) <= ValleyPlaces.today(lv) and int(st.get("thanked", -1)) < 0
				return [_row("thanks")] if due else []
			return ([] if c.has_mark(slot, "bowl") else [_row("bleed")]) + [_row("break")]
		"trade":
			return _trade_rows(lv, c, slot, r)
	return []


static func _name(kind: String, id: String) -> String:
	return ValleyMagicLife.school_name(id) if kind == "schools" else ValleyMagicLife.form_name(id)


static func _trade_rows(_lv: Node, c: SpellCraft, slot: int, r: Dictionary) -> Array:
	var had := c.learned(slot)
	var m := c.mark(slot, "witch")
	var left := int(m.get("day", -1000)) + int(r["days_between"]) - c.today()
	if not _menu.has(slot):
		if left > 0:
			return [_row("trade", false, word("rows", "trade", "soon", {"days": left}))]
		if had.is_empty():
			return [_row("trade", false, word("rows", "trade", "none"))]
		var jar := String(m.get("jar", ""))
		var hint := word("rows", "trade", "hint")
		if jar != "":
			hint += " " + word("rows", "trade", "jar", {"name": _name(jar.get_slice(":", 0), jar.get_slice(":", 1))})
		return [_row("trade", true, hint)]
	var out: Array = []
	var give := String((_menu[slot] as Dictionary)["give"])
	if give == "":
		for k: String in had:
			out.append(_row("give:" + k, true, "", {"name": _name(k.get_slice(":", 0), k.get_slice(":", 1))}))
	else:
		for kind: String in SpellCraft.KINDS:
			for id: String in (SpellCraft.rules().get(kind, {}) as Dictionary):
				if not c.knows(slot, kind, id) and (kind != "schools" or c.school_on(id)):
					out.append(_row("take:%s:%s" % [kind, id], true, "", {"name": _name(kind, id), "given": _name(give.get_slice(":", 0), give.get_slice(":", 1))}))
	out.append(_row("back"))
	return out


## The act of this place that the thing of its card's `choice` does now: its row, or {} (then the card's own holds).
static func at_thing(lv: Node, id: String, poi: String, choice: String) -> Dictionary:
	if String(place_rule(poi).get("at", "")) != choice:
		return {}
	for r: Dictionary in own_rows(lv, id, poi):
		if bool(r["enabled"]):
			return r
	return {}


## Takes one of its rows. {ok, title, text} as ValleyPlaces' own outcomes are; `close`: the card goes away.
static func choose(lv: Node, id: String, poi: String, choice: String) -> Dictionary:
	var own: Array = own_rows(lv, id, poi).filter(func(q: Dictionary) -> bool: return String(q["id"]) == choice and bool(q["enabled"]))
	if own.is_empty():
		return {"ok": false, "text": ""}
	var act := choice.trim_prefix(ACT)
	var pl := _places(lv)
	var c := ValleyMagicLife.craft(lv)
	var slot := _slot(lv)
	var r := place_rule(poi)
	var st: Dictionary = pl.store(lv).place(id)
	var day := ValleyPlaces.today(lv)
	var out := {"ok": true, "text": word("said", act.get_slice(":", 0))}
	match act.get_slice(":", 0):
		"cut":
			of(lv)._call_hangmen(lv, slot, id, r)
			out["close"] = true
			_say(lv, String(out["text"]))
		"bleed":
			c.set_mark(slot, "bowl", {"day": day, "at": id})
			pl._heal(lv, -float(r["bleed"]))
			st["bled"] = day
		"break":
			ValleyLawLife.pass_minutes(lv, int(r["minutes"]))
			st["broken"] = ValleyPlaces.today(lv)
			if String(c.mark(slot, "bowl").get("at", "")) == id:
				c.drop_mark(slot, "bowl")
				out["text"] = word("said", "break_free")
		"thanks":
			st["thanked"] = day
			pl._pay(lv, int(r["gift_cp"]))
			out["text"] = word("said", "thanks", "", {"coin": int(r["gift_cp"])})
		"trade":
			_menu[slot] = {"give": ""}
			out["text"] = ""
		"give":
			_menu[slot] = {"give": act.trim_prefix("give:")}
			out["text"] = ""
		"back":
			_menu.erase(slot)
			out["text"] = ""
		"take":
			var give := String((_menu[slot] as Dictionary)["give"])
			var get_it := act.trim_prefix("take:")
			_menu.erase(slot)
			c.swap(slot, give, get_it)
			ValleyMagicLife.of(lv)._reselect(lv)
			c.set_mark(slot, "witch", {"day": day, "jar": give})
			ValleyLawLife.pass_minutes(lv, int(r["minutes"]))
			out["text"] = word("said", "trade", "", {"given": _name(give.get_slice(":", 0), give.get_slice(":", 1)), "name": _name(get_it.get_slice(":", 0), get_it.get_slice(":", 1))})
	return out


# ------------------------------------------------------------------ the shrine washes the bowl off (ValleyMagicLife.shrine_choices)

static func wash_row(lv: Node) -> Array:
	var c := ValleyMagicLife.craft(lv)
	return [_row("wash")] if c != null and c.has_mark(_slot(lv), "bowl") else []


static func wash(lv: Node) -> Dictionary:
	ValleyMagicLife.craft(lv).drop_mark(_slot(lv), "bowl")
	ValleyLawLife.pass_minutes(lv, int(mark_rule("bowl")["wash_minutes"]))
	return {"ok": true, "text": word("said", "wash")}


# ------------------------------------------------------------------ the hanging tree's men, the marks

static func _body(lv: Node) -> RigActor:
	return lv.get(&"player_actor") as RigActor


static func _will(lv: Node, slot: int) -> Dictionary:
	var a := _body(lv)
	var sp: Variant = lv.call(&"_valley_spells") if lv.has_method(&"_valley_spells") else null
	return (sp as ValleySpellCaster).will_of(a.actor_id) if sp is ValleySpellCaster and a != null and slot == _slot(lv) else {}


static func _say(lv: Node, line: String) -> void:
	var ml := ValleyMagicLife.of(lv)
	if ml != null:
		ml._say(lv, line)


func _call_hangmen(lv: Node, slot: int, id: String, r: Dictionary) -> void:
	var ce := lv.get(&"combat_encounters") as ValleyCombatEncounters
	var a := _body(lv)
	var w: Object = lv.get(&"world")
	var b := LoreSk.book(ValleyMagicLife.craft(lv).session)
	var n := int(r["foes_more"]) if b != null and b.has_slot(slot) and b.char_level(slot) >= int(r["more_from_level"]) else int(r["foes"])
	var kits: Dictionary = WildEncounterDirector.doc().get("fighter_kits", {})
	var ids: Array[String] = []
	var back := a.face_yaw + PI
	for k in n:
		var u := back + (float(k) - float(n - 1) * 0.5) * 0.55
		var p := a.global_position + Vector3(-sin(u), 0.0, -cos(u)) * float(r["foe_ring_m"])
		p.y = float(w.call(&"ground_y_at", p.x, p.z))
		var spec: Dictionary = (kits["bandit_cleaver" if k == 1 else "bandit_skirmisher"] as Dictionary).duplicate()
		var fid := "%s%d_%d_%d" % [FOE, slot, ValleyPlaces.today(lv), k]
		spec.merge({"id": fid, "display_name": "", "kind": "bandit", "faction": "wild_highwaymen", "role": &"bandit", "gear_kit": &"outlaw", "hostile": true,
			"pos": p, "patrol_points": [p], "person_seed": hash(id) % 100000 + k * 17, "sex": &"m", "loot_index": k % 3, "with_trail": false,
			"side": "b", "friendly": false, "brain_id": "bandit_cleaver" if k == 1 else "bandit_skirmisher"}, true)
		var f := ce.spawn_battle_fighter(spec)
		if f.is_empty():
			continue
		f["aggro"] = true
		f["state"] = "chase"
		ids.append(fid)
	fight = {"id": id, "slot": slot, "foes": ids, "body": a.get_instance_id()}


func tick(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var c := ValleyMagicLife.craft(lv)
	zzt = LoadTrace.zz(zzt, "place_magic.gd tick:263")
	var a := _body(lv)
	zzt = LoadTrace.zz(zzt, "place_magic.gd tick:264")
	if c == null or a == null:
		return
	zzt = LoadTrace.zz(zzt, "place_magic.gd tick:266")
	if not fight.is_empty():
		_tick_fight(lv, c, a)
	zzt = LoadTrace.zz(zzt, "place_magic.gd tick:268")
	if c.has_mark(_slot(lv), "bowl") and a.vitals != null:
		a.vitals.hp = minf(a.vitals.hp, a.vitals.max_hp * float(mark_rule("bowl")["health_max"]))


func _tick_fight(lv: Node, c: SpellCraft, a: RigActor) -> void:
	var ce := lv.get(&"combat_encounters") as ValleyCombatEncounters
	var pl := _places(lv)
	var id := String(fight["id"])
	var up := 0
	var gone := ce == null or a.get_instance_id() != int(fight["body"]) or pl == null
	if not gone:
		for f_id: String in fight["foes"]:
			var f: Dictionary = (ce.get(&"_targets_by_id") as Dictionary).get(f_id, {})
			if not f.is_empty() and bool(f.get("alive", false)) and not (String(f.get("state", "")) in ["yielded", "flee", "parted"]):
				up += 1
	if gone:                                   # a load, another country: as it was before the knife
		fight = {}
		return
	if a.is_down() or a.global_position.distance_to(pl.pos_of(lv, id)) > float(place_rule("hanging_tree")["leave_m"]):
		for f_id: String in fight["foes"]:
			ce.remove_battle_fighter(f_id)
		fight = {}
		_say(lv, word("said", "cut_lost"))
	elif up == 0:
		var day := ValleyPlaces.today(lv)
		var st: Dictionary = pl.store(lv).place(id)
		st["cut"] = day
		st["laid_until"] = day + int(place_rule("hanging_tree")["quiet_days"])
		c.set_mark(int(fight["slot"]), "debt", {"day": day, "at": id})
		fight = {}
		_say(lv, word("said", "cut_won"))


# ------------------------------------------------------------------ what a mark does where it is felt

## A death owed (RigActor.spared): the blow that would have felled him does not, and the debt is paid.
static func spare(_info: Dictionary, lv_ref: WeakRef) -> bool:
	var lv: Node = lv_ref.get_ref() as Node
	var c := ValleyMagicLife.craft(lv) if lv != null else null
	if c == null or not c.has_mark(_slot(lv), "debt"):
		return false
	c.drop_mark(_slot(lv), "debt")
	var v := _body(lv).vitals
	v.hp = v.max_hp * float(mark_rule("debt")["hp_left"])
	_say(lv, word("said", "debt_pays"))
	return true


## The bowl's thirst: a foe who fell to his blow or his spell.
static func on_hit(lv: Node, hit: Dictionary) -> void:
	if not bool(hit.get("defeated", false)) or String(hit.get("target_kind", "")) in ["dummy", "spar"]:
		return
	var c := ValleyMagicLife.craft(lv)
	if c == null or not c.has_mark(_slot(lv), "bowl"):
		return
	var w := _will(lv, _slot(lv))
	if not w.is_empty():
		w["cur"] = minf(float(w["max"]), float(w["cur"]) + float(mark_rule("bowl")["will_per_foe"]))

