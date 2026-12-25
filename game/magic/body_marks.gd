class_name BodyMarks
extends RefCounted
## Cloud SK magic, P06/P07 (docs/cloud/sk/reach/magic_marks.md): what a player's deeds leave on his own body. Fire soots
## the hands, cold pales the fingers, rot greys them and darkens the veins, sanctity gives a faint warm light, wounds
## leave scars and won fights a thicker arm. Rules and numbers: data/magic/body_marks.json.
##
## The deeds are M9CasterLawMorph's counters (per player slot, saved in BUBL/MATR). Beside them it keeps, per mark, only
## what has worn off or was over the day's measure (`off`), so there is one count of what was done:
##     what shows = deeds - off, against the mark's `steps`.
## Soot, frost, rot and light are one instance uniform (`body_marks`) on the body's skins and the first-person arms: the
## one shared material, no other body touched, set only when it changes. Which part of a hand a face is, is in the mesh
## (HandMesh.arrays, bare skin only), so a glove hides the marks by itself. Scars and girth are the sculptor's own work:
## they go into the rig description and the body is made again in the background, as a change of clothes is (WornLook).
##
## One per LivingValley, for its own local slot. ValleyMagicLife ticks it in the open and below ground.

const META := &"body_marks"
const PATH := "magic/body_marks.json"
const TICKS_PER_DAY := 1440
const LOOK_EVERY_S := 0.5
const TINTS: Array[String] = ["soot", "frost", "rot", "glow"]      # the uniform's x, y, z, w

static var _rules: Dictionary = {}

var look := Vector4.ZERO                 # what the skins are told now
var steps: Dictionary = {}               # mark -> step showing (0: none); empty when the setting is off
var _t := LOOK_EVERY_S
var _law_id := 0
var _hp := -1.0
var _hp_of := 0
var _was_down := false
var _water_s := 0.0
var _bath_until := INF


static func rules() -> Dictionary:
	if _rules.is_empty():
		var d: Variant = DataRoot.load_json(PATH)
		_rules = d if d is Dictionary else {}
	return _rules


static func of(lv: Node) -> BodyMarks:
	if not lv.has_meta(META):
		lv.set_meta(META, BodyMarks.new())
	return lv.get_meta(META) as BodyMarks


# ------------------------------------------------------------------ the count (no scene)

static func rule(mark: String) -> Dictionary:
	return (rules().get("marks", {}) as Dictionary).get(mark, {})


static func ids() -> Array:
	return (rules().get("marks", {}) as Dictionary).keys()


static func _row(law: M9CasterLawMorph, slot: int, mark: String, tick: int) -> Dictionary:
	var all := law.marks_of(slot)
	if not all.has(mark):
		all[mark] = {"off": 0, "t": tick, "day": -1, "n": 0}
	return all[mark]


## How much of a mark there is now, in deeds.
static func amount(law: M9CasterLawMorph, slot: int, mark: String) -> int:
	if law == null or not law.has_slot(slot):
		return 0
	var done := int(law.get_deeds(slot).get(String(rule(mark).get("deed", "")), 0))
	return maxi(0, done - int((law.marks_of(slot).get(mark, {}) as Dictionary).get("off", 0)))


static func step_of(law: M9CasterLawMorph, slot: int, mark: String) -> int:
	var r := rule(mark)
	if r.has("hidden_by") and step_of(law, slot, String(r["hidden_by"])) > 0:
		return 0
	var have := amount(law, slot, mark)
	var n := 0
	for s: Variant in r.get("steps", []):
		n += 1 if have >= int(s) else 0
	return n


## Counts `n` of a deed. Past the day's measure, or past the last step, more of it changes nothing on the body.
## `written`: the deed itself is in the counters already.
static func count(law: M9CasterLawMorph, slot: int, deed: String, n: int, tick: int, written := false) -> void:
	if law == null or not law.has_slot(slot) or n <= 0:
		return
	settle(law, slot, tick)
	if not written and not bool(law.record_deed(slot, deed, n).get("ok", false)):
		return
	for mark: String in ids():
		var r := rule(mark)
		if String(r["deed"]) == deed:
			var row := _row(law, slot, mark, tick)
			var today := tick / TICKS_PER_DAY
			if int(row["day"]) != today:
				row["day"] = today
				row["n"] = 0
			var counts := clampi(int(r["per_day"]) - int(row["n"]), 0, n)
			row["n"] = int(row["n"]) + counts
			row["off"] = int(row["off"]) + n - counts
			row["t"] = tick
			_not_past_the_last(law, slot, mark, tick)
	var spoils: Dictionary = (rules().get("spoils", {}) as Dictionary).get(deed, {})
	for mark: String in spoils:
		_take(law, slot, mark, int(spoils[mark]) * n, tick)


static func _take(law: M9CasterLawMorph, slot: int, mark: String, n: int, tick: int) -> void:
	var row := _row(law, slot, mark, tick)
	row["off"] = int(row["off"]) + clampi(n, 0, amount(law, slot, mark))


static func _not_past_the_last(law: M9CasterLawMorph, slot: int, mark: String, tick: int) -> void:
	var last: Array = rule(mark)["steps"]
	_take(law, slot, mark, amount(law, slot, mark) - int(last[-1]), tick)


## What was not kept up wears off with the days.
static func settle(law: M9CasterLawMorph, slot: int, tick: int) -> void:
	if law == null or not law.has_slot(slot):
		return
	for mark: String in ids():
		if amount(law, slot, mark) <= 0:
			continue
		_not_past_the_last(law, slot, mark, tick)
		var fade: Dictionary = rule(mark).get("fade", {})
		if fade.is_empty():
			continue
		var row := _row(law, slot, mark, tick)
		var each := maxi(1, TICKS_PER_DAY / maxi(1, int(fade["per_day"])))
		var idle := tick - int(row["t"]) - int(fade["rest_days"]) * TICKS_PER_DAY
		if idle >= each:
			_take(law, slot, mark, idle / each, tick)
			row["t"] = int(row["t"]) + (idle / each) * each


## Water takes the soot off; a few more fires and it begins again. True when somebody could see the difference.
static func wash(law: M9CasterLawMorph, slot: int, tick: int) -> bool:
	var seen := false
	for mark: String in ids():
		var r := rule(mark)
		if not bool(r.get("washes", false)) or law == null or not law.has_slot(slot):
			continue
		var clean := maxi(0, int((r["steps"] as Array)[0]) - int((rules()["wash"] as Dictionary)["again_after"]))
		seen = seen or step_of(law, slot, mark) > 0
		_take(law, slot, mark, amount(law, slot, mark) - clean, tick)
	return seen


# ------------------------------------------------------------------ the deeds, as the valley sees them (one call each)

static func _law(lv: Node) -> M9CasterLawMorph:
	var s: Object = lv.get(&"session")
	var m9: M9WorldState = s.get(&"m9_world") as M9WorldState if s != null else null
	return m9.caster_law_morph if m9 != null else null


static func _tick_now(lv: Node) -> int:
	var c := SpellCraft.of(lv.get(&"session") as Object)
	return c.now_tick() if c != null else 0


static func deed_done(lv: Node, slot: int, deed: String, n := 1, written := false) -> void:
	var c := SpellCraft.of(lv.get(&"session") as Object)
	if c == null or c.bridge() == null:
		return
	c.bridge().ensure_slot(slot)
	count(_law(lv), slot, deed, n, _tick_now(lv), written)


## A spell has left this player's hand (ValleyMagicLife.left_hand): known or written, on a building or in the open.
## `written`: a written spell on a building's matter, which the bridge has put in the counters itself.
static func on_cast(lv: Node, slot: int, recipe: Dictionary, written := false) -> void:
	deed_done(lv, slot, M9CasterLawMorph.deed_of_spell(String(recipe.get("substance", "")), bool(recipe.get("profane", false))), 1, written)


static func on_vigil(lv: Node, slot: int) -> void:
	var v: Dictionary = rules().get("vigil", {})
	deed_done(lv, slot, String(v.get("deed", "")), int(v.get("count", 1)))


## A blow of the local player's (LivingValley._on_combat_hit, the valley's foes and those below ground): a foe struck
## down hand to hand.
static func on_blow(lv: Node, hit: Dictionary) -> void:
	if bool(hit.get("defeated", false)) and String(hit.get("source", "melee")) == "melee" and String(hit.get("target_kind", "")) != "dummy":
		deed_done(lv, int(lv.get(&"local_slot")), "heavy_kills")


# ------------------------------------------------------------------ the body

## "off" | "tint": the journey's own rule, read as it stands now ("full" is not offered; it shows what tint shows).
static func shown(lv: Node) -> bool:
	return String(preload("res://core/journey_knobs.gd").overrides_of(lv.get(&"session") as Object).get("player.morphology", "tint")) != "off"


func tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var a := lv.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "body_marks.gd tick:201")
	if a == null or not is_instance_valid(a) or a.vitals == null:
		return
	zzt = LoadTrace.zz(zzt, "body_marks.gd tick:203")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "body_marks.gd tick:204")
	_wounds(lv, slot, a)
	zzt = LoadTrace.zz(zzt, "body_marks.gd tick:205")
	_water(lv, slot, a, dt)
	zzt = LoadTrace.zz(zzt, "body_marks.gd tick:206")
	_t += dt
	zzt = LoadTrace.zz(zzt, "body_marks.gd tick:207")
	if _t >= LOOK_EVERY_S:
		_t = 0.0
		_look_again(lv, slot)
	zzt = LoadTrace.zz(zzt, "body_marks.gd tick:210")
	_show(lv, a)


func _wounds(lv: Node, slot: int, a: RigActor) -> void:
	var hp := a.vitals.hp
	var down := a.is_down()
	if a.get_instance_id() == _hp_of:                   # (another body: a load, a new world; nothing struck him between)
		if down and not _was_down:
			deed_done(lv, slot, "scars_taken")
		elif not down and _hp - hp >= a.vitals.max_hp * float((rules()["wound"] as Dictionary)["blow_share"]):
			deed_done(lv, slot, "scars_taken")
	_hp_of = a.get_instance_id()
	_hp = hp
	_was_down = down


func _water(lv: Node, slot: int, a: RigActor, dt: float) -> void:
	var w: Dictionary = rules()["wash"]
	_water_s = _water_s + dt if a.in_water else 0.0
	var clean := _water_s >= float(w["water_s"]) and _water_s - dt < float(w["water_s"])
	if _t + dt >= LOOK_EVERY_S:                          # a bath at an inn or a bath-house (TownLife's buff)
		var until := -1.0
		var buffs: Dictionary = TownLifeLog.of(lv.get(&"session")).slot(slot)["buffs"]
		for b: Variant in w["bath_buffs"]:
			until = maxf(until, float((buffs.get(b, {}) as Dictionary).get("until", -1.0)))
		clean = clean or until > _bath_until
		_bath_until = until
	if clean and wash(_law(lv), slot, _tick_now(lv)):
		_t = LOOK_EVERY_S
		var c := SpellCraft.of(lv.get(&"session") as Object)
		var hud: Variant = lv.get(&"hud")
		if shown(lv) and hud != null and is_instance_valid(hud) and c.word("marks", "washed") != "":
			(hud as Object).call(&"show_toast", c.word("marks", "washed"))


func _look_again(lv: Node, slot: int) -> void:
	var law := _law(lv)
	if law == null:
		return
	if law.get_instance_id() != _law_id:                 # a journey begun or loaded: its own baths, its own blows
		_law_id = law.get_instance_id()
		_hp_of = 0
		_bath_until = INF
	settle(law, slot, _tick_now(lv))
	steps = {}
	if shown(lv):
		for mark: String in ids():
			steps[mark] = step_of(law, slot, mark)
	look = Vector4.ZERO
	for i in TINTS.size():
		look[i] = strength(TINTS[i])
	_tell(lv, slot)


func strength(mark: String) -> float:
	var s := int(steps.get(mark, 0))
	return float((rule(mark)["strength"] as Array)[s - 1]) if s > 0 else 0.0


## Every body this player has in the scene: the drawn one and the arms of his own view. Cheap when nothing changed.
func _show(lv: Node, a: RigActor) -> void:
	if a.rig == null:
		return
	a.rig.set_marks(look)
	var pc := lv.get(&"player_ctrl") as PlayerController
	if pc != null and is_instance_valid(pc) and pc.vm != null and is_instance_valid(pc.vm):
		pc.vm.set_marks(look)
	if _t == 0.0 and String(a.rig.desc.get("body_marks_sig", "0|0")) != _sig():
		var gear := lv.get(&"valley_gear") as ValleyGear
		if gear != null and is_instance_valid(gear) and gear.gear != null and gear.gear.active():
			a.rig.desc = into(a.rig.desc.duplicate())
			gear.body_changed()


func _sig() -> String:
	return "%d|%d" % [int(steps.get("scars", 0)), int(steps.get("bulk", 0))]


## The description of a body about to be spawned for the local player, with what his deeds have carved in it.
static func spawn_desc(lv: Node, desc: Dictionary) -> Dictionary:
	var bm := of(lv)
	bm._look_again(lv, int(lv.get(&"local_slot")))
	return bm.into(desc) if bm._sig() != "0|0" else desc


## Scars and girth, into a rig description (FigureSpec reads `body_marks`, FigureOps `physique`).
func into(desc: Dictionary) -> Dictionary:
	desc["body_marks_sig"] = _sig()
	var sc: Dictionary = rules()["scars"]
	var n := int(steps.get("scars", 0))
	var born: Array = []
	var nl := desc.get("look") as NpcLook
	if nl != null and nl.feature(&"marks", []) is Array:
		born = nl.feature(&"marks", [])
	var face: Array = (sc["face"] as Array).filter(func(id: Variant) -> bool: return not (id in born)).slice(0, n)
	desc["body_marks"] = {"face": face, "chest": n >= int(sc["chest_from"])}
	if desc.has("physique"):
		if not desc.has("physique_own"):
			desc["physique_own"] = desc["physique"]
		var ph: Dictionary = (desc["physique_own"] as Dictionary).duplicate()
		ph["arm"] = float(ph.get("arm", RigPhysique.ARM)) * (1.0 + strength("bulk"))
		desc["physique"] = ph
	return desc


# ------------------------------------------------------------------ what people see

## Belorgard's people read a player's looks from their store (DialogueContext.player_look): the marks on his hands only
## while no glove covers them.
func _tell(lv: Node, slot: int) -> void:
	var s := lv.get(&"session") as ValleySession
	var dl := s.deeds if s != null else null
	if dl == null or dl.store == null:
		return
	var pid := int(dl.person_of(slot))
	if pid == 0 and steps.values().max() != null and int(steps.values().max()) > 0:
		pid = ValleyTalk.of(lv)._player_person()          # nobody has met him since the load: his first greeting knows his hands too
	if pid == 0 or not (dl.store.extra.get(pid) is Dictionary):
		return
	var gear := lv.get(&"valley_gear") as ValleyGear
	var gloved := gear != null and is_instance_valid(gear) and gear.gear != null and String(WornLook.kit_of(gear.gear).get("glove", "")) != ""
	var ex: Dictionary = dl.store.extra[pid]
	if not ex.has("player_look"):
		ex["player_look"] = {}
	ex["player_look"]["morph"] = {"soot": int(steps.get("soot", 0)) > 0 and not gloved, "rot": int(steps.get("rot", 0)) > 0 and not gloved,
		"glow": int(steps.get("glow", 0)) > 0, "scars": int(steps.get("scars", 0))}
