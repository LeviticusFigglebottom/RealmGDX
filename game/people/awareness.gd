class_name Awareness
extends RefCounted
## Who notices a player now, and how sure they are, in the numbers crime and foes already use: a person's chance to see a
## deed (CrimeWitness.notice_pm), a foe's own distance of noticing (`awareness_rows` of the encounters and of a lair).
## Nothing is modelled here; it is a reading for the HUD's eye (AwarenessEye). Deterministic, no RNG, no state.
##
## A reading: {level, pm, line}. level 0 nobody, 1 might, 2 likely, 3 sees, 4 has noticed (or saw the deed).

const Witness := preload("res://people/crime_witness.gd")
const Words := preload("res://ui/kit/screen_words.gd")

const LIKELY_PM := 600
const SURE_PM := 850
const FOE_FAR := 0.4                   # a foe is on the eye from this share of closeness (1 = he is noticed)


static func level_of(pm: int) -> int:
	var zzt := Time.get_ticks_usec()
	return 0 if pm <= 0 else 1 if pm < LIKELY_PM else 2 if pm < SURE_PM else 3


## The people who would see an act of `agent` (against `victim`, who is no witness of it) at `pos`: {pm: the chance that
## at least one does, who: [ids, the likeliest first]}.
static func people(store: Object, agent: int, victim: int, pos: Vector3, observers: Array, los: Callable) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var mode := String(store.call(&"knob", "player.crime_witnesses", "realistic"))
	zzt = LoadTrace.zz(zzt, "awareness.gd people:25")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "awareness.gd people:26")
	var miss := 1.0
	zzt = LoadTrace.zz(zzt, "awareness.gd people:27")
	for o: Dictionary in observers:
		var id := int(o.id)
		if id == agent or id == victim:
			continue
		var pm := Witness.notice_pm(o, pos, los, mode)
		if pm > 0:
			rows.append([pm, id])
			miss *= 1.0 - pm / 1000.0
	zzt = LoadTrace.zz(zzt, "awareness.gd people:35")
	rows.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) < int(b[1]) if int(a[0]) == int(b[0]) else int(a[0]) > int(b[0]))
	zzt = LoadTrace.zz(zzt, "awareness.gd people:36")
	return {"pm": roundi((1.0 - miss) * 1000.0), "who": rows.map(func(r: Array) -> int: return int(r[1]))}


## The people's reading in words. `named`: whether any of them could put a name to the player.
static func people_reading(store: Object, seen: Dictionary, named: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lv := level_of(int(seen.pm))
	zzt = LoadTrace.zz(zzt, "awareness.gd people_reading:42")
	if lv == 0:
		return {"level": 0, "pm": 0, "line": Words.w("hud.aware.none")}
	zzt = LoadTrace.zz(zzt, "awareness.gd people_reading:44")
	var n := (seen.who as Array).size()
	zzt = LoadTrace.zz(zzt, "awareness.gd people_reading:45")
	var key := "hud.aware.may" if lv == 1 else "hud.aware.likely" if lv == 2 else "hud.aware.sees" if n == 1 else "hud.aware.see"
	zzt = LoadTrace.zz(zzt, "awareness.gd people_reading:46")
	return {"level": lv, "pm": int(seen.pm), "line": _face(Words.w(key, {"who": names(store, seen.who)}), named)}


## A deed just done: who saw it (`witnesses`, the deed's own list).
static func deed_reading(store: Object, witnesses: Array, named: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if witnesses.is_empty():
		return {"level": 0, "pm": 0, "line": Words.w("hud.aware.unseen")}
	zzt = LoadTrace.zz(zzt, "awareness.gd deed_reading:53")
	return {"level": 4, "pm": 1000, "line": _face(Words.w("hud.aware.saw", {"who": names(store, witnesses)}), named)}


## The nearest thing to noticing among `rows` ({name, dist, notice_m, knows}); {} when none is near enough to matter.
static func foes_reading(rows: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var best := {}
	zzt = LoadTrace.zz(zzt, "awareness.gd foes_reading:59")
	var best_pm := 0
	zzt = LoadTrace.zz(zzt, "awareness.gd foes_reading:60")
	for r: Dictionary in rows:
		var near := 1.0 if bool(r.knows) else float(r.notice_m) / maxf(float(r.dist), 0.01)
		var pm := 1001 if bool(r.knows) else clampi(roundi((near - FOE_FAR) / (1.0 - FOE_FAR) * 1000.0), 0, 1000)
		if pm > best_pm:
			best = r
			best_pm = pm
	zzt = LoadTrace.zz(zzt, "awareness.gd foes_reading:66")
	if best.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "awareness.gd foes_reading:68")
	var lv := 4 if bool(best.knows) else level_of(best_pm)
	zzt = LoadTrace.zz(zzt, "awareness.gd foes_reading:69")
	var key := "hud.aware.foe_knows" if lv == 4 else "hud.aware.foe_near" if lv >= 2 else "hud.aware.foe_far"
	zzt = LoadTrace.zz(zzt, "awareness.gd foes_reading:70")
	return {"level": lv, "pm": mini(best_pm, 1000), "line": Words.w(key, {"who": String(best.name)})}


## "Maelis", "Maelis and 2 more".
static func names(store: Object, ids: Array) -> String:
	var zzt := Time.get_ticks_usec()
	var first := String(store.call(&"first_name", int(ids[0])))
	zzt = LoadTrace.zz(zzt, "awareness.gd names:76")
	return first if ids.size() == 1 else Words.w("hud.aware.and_more", {"who": first, "n": ids.size() - 1})


static func _face(line: String, named: bool) -> String:
	var zzt := Time.get_ticks_usec()
	return line if named else Words.w("hud.aware.faceless", {"line": line})
