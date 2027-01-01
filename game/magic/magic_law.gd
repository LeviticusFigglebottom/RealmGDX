class_name MagicLaw
extends RefCounted
## Cloud SK magic, part law (docs/cloud/sk/MAGIC.md, "Law"; docs/MAGIC.md sections 7 and 11; the `resolution` steps of
## data/magic/legality.json): what the town makes of a spell that leaves a player's hand. Numbers: data/magic/walked.json
## "law"; words: data/themes/<theme>/magic/walked.json "law".
##
##   regime   the journey's magic.legality knob unless it is "culture", else the settlement's culture's law for that
##            school (data/cultures/<id>.json law.magic_law), else the data's default;
##   crime    "" | "unlicensed" (a harmful spell where a licence is asked and none is held) | "forbidden" (anything under
##            a ban; a harmful one where magic is feared; a profane one anywhere but where magic is free);
##   counts   inside the town only, and only when somebody sees it (CrimeWitness, no farther than the spell's own witness
##            radius, so a quiet spell is quiet). The training yard excuses the want of a licence, not a forbidden spell:
##            that is warned of there once, and the yard's own teacher never hands his pupil over. The yard reaches to
##            where its straw men are shot at from;
##            A foe on the caster makes any spell a defence;
##   answer   the first unlicensed one seen is warned (words, once; a licence bought wipes it); the next, and a forbidden
##            one at once, is an IllegalCasting deed through ValleyDeeds.record: the witnesses, their gossip, the one wanted
##            record (ValleyLaw) and the watch are the ones every crime has. A fire or a wound stays the deed it was.
##
## The warning and the licence are SpellCraft's (per slot, saved). No state here; static functions; no RNG.

const FOUGHT := &"magic_law_fought"      # on the valley: slot -> seconds since a foe was last on him
const DEED := &"IllegalCasting"
const SUB_UNLICENSED := "casting.unlicensed"
const SUB_FORBIDDEN := "casting.forbidden"
const KNOB := "magic.legality"
const _Knobs := preload("res://core/journey_knobs.gd")

static var planted_eyes: Array = []           # tests: who is about, in place of the town's own people
static var _culture_law: Dictionary = {}      # culture id -> its magic_law block


static func rules() -> Dictionary:
	return SpellCraft.rules().get("law", {})


# ------------------------------------------------------------------ the rules (pure)

## The regime for `school`: `knob` when it names one, else `culture`'s own law, else the data's default.
static func regime_for(knob: String, culture: String, school: String) -> String:
	var k := String(M9CasterLawMorph.LAW_ALIASES.get(knob.strip_edges().to_lower(), ""))
	if k != "":
		return k
	if not _culture_law.has(culture):
		var d: Variant = DataRoot.load_json("cultures/%s.json" % culture) if culture.is_valid_filename() else null
		var law: Variant = (d as Dictionary).get("law", {}) if d is Dictionary else {}
		_culture_law[culture] = (law as Dictionary).get("magic_law", {}) if law is Dictionary else {}
	var ml: Dictionary = _culture_law[culture]
	var dflt := String(ml.get("default", rules().get("default_regime", "licensed")))
	var r := String((ml.get("substances", {}) as Dictionary).get(school, dflt))
	return String(M9CasterLawMorph.LAW_ALIASES.get(r, String(rules().get("default_regime", "licensed"))))


## Whether a recipe is one that can hurt: the composer's own destructive ones, the data's feared schools, and a harmful
## school in any but a mild shape (a kindled hearth or a wall of frost harms nobody).
static func harmful(recipe: Dictionary) -> bool:
	if String(recipe.get("legality_class", "")) in ["destructive", "forbidden"]:
		return true
	var sc := String(recipe.get("substance", ""))
	if sc in (rules().get("feared_schools", []) as Array):
		return true
	return sc in (rules().get("harmful_schools", []) as Array) and not (String(recipe.get("form", "")) in (rules().get("mild_forms", []) as Array))


## "" | "unlicensed" | "forbidden".
static func verdict(reg: String, recipe: Dictionary, has_licence: bool) -> String:
	if reg == "free":
		return ""
	if reg == "banned" or bool(recipe.get("profane", false)) or String(recipe.get("legality_class", "")) == "forbidden":
		return "forbidden"
	if not harmful(recipe):
		return ""
	if reg == "feared":
		return "forbidden"
	return "" if has_licence else "unlicensed"


# ------------------------------------------------------------------ the walked valley

## Would `recipe` be a crime here that no licence and no yard excuses? (OrientationLine: what a teacher here does not teach.)
static func forbids(session: Object, recipe: Dictionary) -> bool:
	return verdict(regime_in(session, String(recipe.get("substance", ""))), recipe, false) == "forbidden"


static func regime(lv: Node, school: String) -> String:
	return regime_in(lv.get(&"session") as Object, school) if lv != null else "free"


## Every school's law here, for whoever weighs it before he throws one (FoeCaster.of_band): school -> regime.
static func regimes(lv: Node) -> Dictionary:
	var out := {}
	for school: String in (SpellCraft.rules().get("bodies", {}) as Dictionary).get("schools", {}):
		out[school] = regime(lv, school)
	return out


static func regime_in(session: Object, school: String) -> String:
	if session == null:
		return "free"
	var culture := String(session.call(&"settlement_culture")) if session.has_method(&"settlement_culture") else ""
	return regime_for(String(_Knobs.overrides_of(session).get(KNOB, "culture")), culture, school)


## The law of the ground he stands on: a country town's own people's (a town of the wellfolk fears Storm), else Belorgard's.
static func regime_here(lv: Node, school: String) -> String:
	var life := ValleyLawLife.of(lv)
	var towns := life.towns_of(lv) if life != null else null
	var tw: SettlementCrowd.Town = towns.town(int(towns.here().sid)) if towns != null and not planted_one_law else null
	if tw == null:
		return regime(lv, school)
	return regime_for(String(_Knobs.overrides_of(lv.get(&"session")).get(KNOB, "culture")), String(tw.rec.get("culture", "hearthfolk")), school)


static var planted_one_law := false           # tests: every town keeps Belorgard's law, as until 30 December


## What the law here says of this recipe in this slot's hand: {regime, crime}. The bridge's `law_fn` (SpellCraft.law_of).
static func judge(c: SpellCraft, slot: int, recipe: Dictionary, reg := "") -> Dictionary:
	if reg == "":
		reg = regime_in(c.session, String(recipe.get("substance", "")))
	return {"regime": reg, "crime": verdict(reg, recipe, c.licensed(slot))}


## Among people: in Belorgard, or between the houses of any other town of the country.
static func in_town(lv: Node, pos: Vector3) -> bool:
	if bool(lv.get(&"_in_dungeon")):
		return false
	var w := lv.get(&"world") as ValleyWorld
	return Vector2(pos.x, pos.z).length() <= float(rules().get("town_radius_m", 62.0)) or (w != null and w.past_towns(pos) <= 0.0)


## Practice: from within the yard, or from the line before it at what stands in it.
static func practising(lv: Node, from: Vector3, to: Vector3) -> bool:
	return in_yard(lv, from) or (to.is_finite() and in_yard(lv, to) and from.distance_to(to) <= float(rules().get("yard_line_m", 16.0)))


static func in_yard(lv: Node, pos: Vector3) -> bool:
	var world: Variant = lv.get(&"world")
	if world == null or not is_instance_valid(world) or not (world as Object).has_method(&"get_combat_anchors"):
		return false
	var y: Dictionary = ((world as Object).call(&"get_combat_anchors") as Dictionary).get("village_training_yard", {})
	if not (y.get("center") is Vector3):
		return false
	var at: Vector3 = y["center"]
	return Vector2(pos.x - at.x, pos.z - at.z).length() <= float(rules().get("yard_radius_m", 8.0))


## Once a look: who is in a fight now, so that the blow after it is still the fight's (defending). Seconds since, per slot.
static func tick(lv: Node, dt: float) -> void:
	var foes: Variant = lv.call(&"_melee_foes") if lv.has_method(&"_melee_foes") else null
	var slot := int(lv.get(&"local_slot")) if lv.get(&"local_slot") != null else 0
	var on := foes != null and is_instance_valid(foes) and bool((foes as Object).call(&"is_player_in_combat", slot))
	if not on and not lv.has_meta(FOUGHT):
		return
	var since: Dictionary = lv.get_meta(FOUGHT, {})
	since[slot] = 0.0 if on else float(since.get(slot, INF)) + dt
	lv.set_meta(FOUGHT, since)


## A foe is on the caster: the live fight's own word (is_player_in_combat), or it was so within the last defence_after_s
## (he turns for home, still in arm's reach), and one of them within defence_m.
static func defending(lv: Node, slot: int, pos: Vector3) -> bool:
	var foes: Variant = lv.call(&"_melee_foes") if lv.has_method(&"_melee_foes") else null
	if foes == null or not is_instance_valid(foes):
		return false
	var since := float((lv.get_meta(FOUGHT, {}) as Dictionary).get(slot, INF))
	if not bool((foes as Object).call(&"is_player_in_combat", slot)) and since > float(rules().get("defence_after_s", 0.0)):
		return false
	var reach := float(rules().get("defence_m", 18.0))
	for r: Dictionary in (foes as Object).call(&"get_lock_on_candidates", slot):
		if bool(r.get("valid", false)) and bool(r.get("hostile", true)) and not bool(r.get("friendly", false)) \
				and (r["pos"] as Vector3).distance_to(pos) <= reach:
			return true
	return false


## How far off a spell can be seen for what it is (the recipe's own; a staff spell's from its shape).
static func witness_radius(c: SpellCraft, recipe: Dictionary) -> float:
	if recipe.has("witness_radius_m"):
		return float(recipe["witness_radius_m"])
	var br := c.bridge()
	var row: Dictionary = br.composer.forms.get(String(recipe.get("form", "")), {}) if br != null else {}
	return float(row.get("witness_radius_m", 15.0))


## The town's observers for a spell at `pos`: whoever stands beyond its witness radius cannot tell what they saw (they
## stay in the list, so the hue and cry still finds a guard farther off).
static func eyes(rows: Array, pos: Vector3, radius: float) -> Array:
	return rows.map(func(o: Dictionary) -> Dictionary:
		if (o["pos"] as Vector3).distance_to(pos) <= radius:
			return o
		var far := o.duplicate()
		far["awake"] = false
		return far)


## Called once for every spell that leaves a player's hand (ValleyMagicLife.left_hand). `pos`: where it left it; `to`: its mark.
## Returns {what, form, crime, regime, witnesses, rec}; what: "lawful" | "outside" | "practice" | "defence" | "unseen" |
## "warned" | "charged" | "on_site" (the bridge already made it a deed) | "harm" (it strikes somebody of the town, `harms`: the
## wound is the deed, as after a blade, and TownFighters has it written down).
static func on_cast(lv: Node, slot: int, recipe: Dictionary, pos: Vector3, res: Dictionary, to := Vector3.INF, harms := false) -> Dictionary:
	var out := {"what": "lawful", "form": String(recipe.get("form", "")), "crime": "", "regime": "free", "witnesses": [], "rec": {}}
	var c := ValleyMagicLife.craft(lv)
	if c == null:
		return out
	var j := judge(c, slot, recipe, regime_here(lv, String(recipe.get("substance", ""))))
	out.merge(j, true)
	var crime := String(j["crime"])
	if harms:
		out["what"] = "harm"
		return out
	if crime == "":
		return out
	if bool((res.get("exec", {}) as Dictionary).get("law_deed", false)):
		out["what"] = "on_site"
	elif not in_town(lv, pos):
		out["what"] = "outside"
	elif crime == "unlicensed" and practising(lv, pos, to):
		out["what"] = "practice"
	elif defending(lv, slot, pos):
		out["what"] = "defence"
	else:
		_seen(lv, c, slot, recipe, pos, out, practising(lv, pos, to))
	return out


static func _seen(lv: Node, c: SpellCraft, slot: int, recipe: Dictionary, pos: Vector3, out: Dictionary, practice := false) -> void:
	out["what"] = "unseen"
	var dl: ValleyDeeds = (c.session as Object).get(&"deeds") as ValleyDeeds
	var pr: ValleyDeedsPresenter = lv.call(&"_deeds_presenter") as ValleyDeedsPresenter if lv.has_method(&"_deeds_presenter") else null
	if dl == null or pr == null:
		return
	dl.ensure()
	dl.sync()                                    # the same minute `record` will ask its own witnesses at
	var crime := String(out["crime"])
	var obs := eyes(pr.observers() if planted_eyes.is_empty() else planted_eyes, pos, witness_radius(c, recipe))
	var los := Callable(pr, &"_los")
	var wit := CrimeWitness.witnesses(dl.store, dl.join_slot(slot), 0, pos, obs, los)
	if wit.is_empty():
		return
	wit = ValleyDeeds.enter_guests(obs, wit, true)      # a country town's own people get their name in the store as they look
	out["witnesses"] = wit
	var near := _nearest(obs, wit, pos)
	var who := String(dl.store.call(&"first_name", int(near[0]["id"])))
	var teacher := _teacher(obs)
	if practice and not c.yard_warned(slot):
		c.warn_yard(slot)
		out["what"] = "warned"
		_say(lv, _word(c, "warned_yard", {"name": String(dl.store.call(&"first_name", teacher))}) if wit.has(teacher) else _word(c, "warned_yard_other", {"name": who}))
		return
	if practice:                                 # his own teacher hands nobody over; anybody else who saw it may
		wit = wit.filter(func(id: Variant) -> bool: return int(id) != teacher)
		if wit.is_empty():
			out["what"] = "warned"
			_say(lv, _word(c, "warned_yard_again", {"name": String(dl.store.call(&"first_name", teacher))}))
			return
		obs = obs.map(func(o: Dictionary) -> Dictionary:
			return o if int(o["id"]) != teacher else o.merged({"awake": false}, true))
		near = _nearest(obs, wit, pos)
		who = String(dl.store.call(&"first_name", int(near[0]["id"])))
	if crime == "unlicensed" and not c.warned(slot):
		c.warn(slot)
		out["what"] = "warned"
		_say(lv, _word(c, "warned", {"name": who}))
		return
	var rec := dl.record(slot, DEED, {"pos": pos, "observers": obs, "los": los, "place_key": "market",
		"magnitude": float((rules().get("magnitude", {}) as Dictionary).get(crime, 1.0)),
		"subkind": SUB_FORBIDDEN if crime == "forbidden" else SUB_UNLICENSED})
	out["what"] = "charged"
	out["rec"] = rec
	if not bool(rec.get("identified", true)):
		_say(lv, _word(c, "unknown_face", {"name": who}))
		return
	if crime == "unlicensed":
		_say(lv, _word(c, "charged", {"name": who}))
		return
	var cries: Array = (c.words().get("law", {}) as Dictionary).get("cries", [])
	if cries.is_empty():
		return
	var k := int(rec.get("seq", 0))
	var nm := {"school": ValleyMagicLife.school_name(String(recipe.get("substance", "")))}
	_say(lv, _word(c, "cried", {"name": who, "cry": String(cries[k % cries.size()]).format(nm)}))
	if near.size() > 1:
		_bark(lv, near[1], String(cries[(k + 1) % cries.size()]).format(nm))


## The yard's teacher among those near (rules "yard_teacher", a resident's key): his person's id, 0 when he is not there.
static func _teacher(obs: Array) -> int:
	for o: Dictionary in obs:
		if String(o.get("key", "")) == String(rules().get("yard_teacher", "")):
			return int(o["id"])
	return 0


## The witnesses' observer rows, the nearest first.
static func _nearest(obs: Array, wit: Array, pos: Vector3) -> Array:
	var rows := obs.filter(func(o: Dictionary) -> bool: return wit.has(int(o["id"])))
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da := (a["pos"] as Vector3).distance_squared_to(pos)
		var db := (b["pos"] as Vector3).distance_squared_to(pos)
		return da < db if not is_equal_approx(da, db) else int(a["id"]) < int(b["id"]))
	return rows


## A second frightened voice, over its own head (the town's bark gate, which keeps its own quiet).
static func _bark(lv: Node, o: Dictionary, line: String) -> void:
	var res: Variant = ValleyLawLife._residents(lv)
	if res == null or res.get(&"gate") == null:
		return
	var a: ValleyResidents.Agent = (res as Object).call(&"agent", String(o["key"]))
	var body: Variant = lv.get(&"player_actor")
	if a == null or not (body is Node3D):
		return
	(res.get(&"gate") as AmbientBarkGate).say(a.speaker, line, {"speaker_pos": a.pos, "listener_pos": (body as Node3D).global_position,
		"priority": AmbientBarkGate.PRIORITY_BARK, "head_node": a.rig if a.drawn and a.rig != null else null,
		"head_height": a.rig.height if a.rig != null else 1.7})


static func _say(lv: Node, line: String) -> void:
	var ml := ValleyMagicLife.of(lv)
	if ml != null:
		ml._say(lv, line)


static func _word(c: SpellCraft, id: String, fill: Dictionary = {}) -> String:
	var v: Variant = (c.words().get("law", {}) as Dictionary).get(id, "")
	return String(v).format(fill)


# ------------------------------------------------------------------ what the sheet, the table and the clerk say

## The crime in words for the charge sheet, the arrest card and the assize (ValleyLaw._crime_word).
static func crime_word(subtype: String) -> String:
	var d: Variant = DataPacks.theme_json("magic/walked.json")
	var w: Dictionary = (d as Dictionary).get("law", {}) if d is Dictionary else {}
	return String((w.get("crime", {}) as Dictionary).get("forbidden" if subtype == SUB_FORBIDDEN else "unlicensed", "unlawful casting"))


## A charge's kind as the Crime screen lists it: the sheet's own ids, but a cast in words.
static func sheet_kind(crime: Dictionary) -> String:
	var kind := String(crime.get("deed_kind", "Offense"))
	if kind != String(DEED):
		return kind
	var w := crime_word(String(crime.get("subtype", "")))
	return w.left(1).to_upper() + w.substr(1)


## The writing table's page: each school's name and how the town holds it, in the composer's order: [{k, v}].
static func table_facts(c: SpellCraft) -> Array:
	var held: Dictionary = (c.words().get("law", {}) as Dictionary).get("held", {})
	var out: Array = []
	for sc: String in M9SpellComposer.M9_SCHOOLS:
		out.append({"k": ValleyMagicLife.school_name(sc), "v": String(held.get(regime_in(c.session, sc), ""))})
	return out


## The same in one line for the table's own card: only what is not free.
static func summary(c: SpellCraft) -> String:
	var by := {}
	for sc: String in M9SpellComposer.M9_SCHOOLS:
		var r := regime_in(c.session, sc)
		by[r] = (by.get(r, []) as Array) + [ValleyMagicLife.school_name(sc)]
	var short: Dictionary = (c.words().get("law", {}) as Dictionary).get("short", {})
	var parts := PackedStringArray()
	for r: String in ["licensed", "feared", "banned"]:
		if by.has(r):
			parts.append(String(short.get(r, "")).format({"names": ", ".join(PackedStringArray(by[r]))}))
	return " ".join(parts) if not parts.is_empty() else String(short.get("free", ""))


static func price() -> int:
	return int((rules().get("licence", {}) as Dictionary).get("price_cp", 50))


## The licence in words: how long it still runs, or that he has none.
static func licence_line(c: SpellCraft, slot: int) -> String:
	if not c.licensed(slot):
		return _word(c, "none")
	var days := ceili(float(c.licence_until(slot) - c.now_tick()) / float(SpellCraft.TICKS_PER_DAY))
	return _word(c, "runs_last") if days <= 1 else _word(c, "runs", {"days": days})


## Whether a licence means anything here: some school is held by licence.
static func sold(c: SpellCraft) -> bool:
	return M9SpellComposer.M9_SCHOOLS.any(func(sc: String) -> bool: return regime_in(c.session, sc) == "licensed")


static func _charged(c: SpellCraft, slot: int) -> bool:
	var law := ValleyLaw.of(c.session)
	return law != null and bool(law.record(slot)["wanted"])


## The assize's card (ValleyLawLife.open_court): adds the licence's line and, while he holds none, the choice to buy.
static func on_court_card(lv: Node, slot: int, facts: Array, choices: Array) -> void:
	var c := ValleyMagicLife.craft(lv)
	if c == null or not sold(c):
		return
	facts.append({"k": _word(c, "licence"), "v": licence_line(c, slot)})
	if c.licensed(slot):
		return
	var why := _word(c, "refuse_charge") if _charged(c, slot) else (_word(c, "refuse_broke", {"price": price(), "coin": c.word("coin", "")}) if c.coin(slot) < price() else "")
	choices.append({"id": "buy_licence", "enabled": why == "", "hint": why if why != "" else _word(c, "buy_hint", {"days": _days()}),
		"text": _word(c, "buy", {"price": price(), "coin": c.word("coin", "")})})


static func _days() -> int:
	return int((rules().get("licence", {}) as Dictionary).get("days", 90))


## Buys the licence at the assize: {ok, line}. Refused while a charge stands, without the coin, or while one runs.
static func buy_licence(lv: Node, slot: int) -> Dictionary:
	var c := ValleyMagicLife.craft(lv)
	if c == null or not sold(c) or c.licensed(slot):
		return {"ok": false, "line": licence_line(c, slot) if c != null else ""}
	if _charged(c, slot):
		return {"ok": false, "line": _word(c, "refuse_charge")}
	if c.coin(slot) < price():
		return {"ok": false, "line": _word(c, "refuse_broke", {"price": price(), "coin": c.word("coin", "")})}
	ValleyLaw.of(c.session).pay(slot, -price())
	c.grant_licence(slot, _days())
	return {"ok": true, "line": _word(c, "bought", {"days": _days()})}
