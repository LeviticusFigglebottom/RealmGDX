class_name ValleyStealth
extends RefCounted
## Cloud X stealth (docs/cloud/x/stealth.md): whether the player is seen in the walked valley, and the eye that says so.
##
## One share of sight: WeWeatherLife.eyes (fog, rain, the dark; undone by a light in his hand or beside him, `stands_lit`)
## times what his own body leaves to be seen (`share`: crouched, creeping). `mark_rows` puts it on every witness row, so
## the witnesses of a deed, the watch after him and the crag's men read the same number. His steps are the same for the
## 4 m from which he is heard. The eye (ValleyHUD.show_eye) is CrimeWitness.eye on those very rows: it cannot say
## anything else than what the deed would. It shows only while he crouches or stands at something to steal.
##
## A ValleyLife provider for its frame only (the eye). Nothing is saved but that the eye was explained once.

const DATA_REL := "world/stealth.json"
const WORDS_REL := "realm/stealth_words.json"
const EYE_S := 0.2

## Tests only: the dark, or the crouch, counts for nothing, as before (planted faults).
static var planted_no_dark := false
static var planted_no_crouch := false

static var _doc: Dictionary = {}
static var _words: Dictionary = {}

var state := -1                 # what the eye shows now (CrimeWitness.UNSEEN ..; -1 put away)
var _t := 0.0


static func doc() -> Dictionary:
	if _doc.is_empty():
		var d: Variant = DataRoot.load_json(DATA_REL)
		_doc = d as Dictionary if d is Dictionary else {}
	return _doc


static func num(table: String, key: String, fallback: float) -> float:
	return float((doc().get(table, {}) as Dictionary).get(key, fallback))


## The number `key` of the table `inner` within `table`.
static func num2(table: String, inner: String, key: String, fallback: float) -> float:
	return float(((doc().get(table, {}) as Dictionary).get(inner, {}) as Dictionary).get(key, fallback))


static func words() -> Dictionary:
	if _words.is_empty():
		var d: Variant = ThemeData.load_json(WORDS_REL)
		_words = d as Dictionary if d is Dictionary else {}
	return _words


static func word(key: String, vars := {}) -> String:
	return String(words().get(key, "")).format(vars)


## Line `i` of a list of words.
static func word_at(key: String, i: int) -> String:
	var l: Array = words().get(key, [])
	return String(l[clampi(i, 0, l.size() - 1)]) if not l.is_empty() else ""


# ------------------------------------------------------------------ what there is of him to see and hear

static func body_of(valley: Object) -> RigActor:
	var a: Variant = valley.get(&"player_actor") if valley != null and is_instance_valid(valley) else null
	return a as RigActor if a is RigActor and is_instance_valid(a) else null


static func crouched(valley: Object) -> bool:
	var a := body_of(valley)
	return a != null and a.crouched and not planted_no_crouch


static func _moving(a: RigActor) -> bool:
	return Vector2(a.velocity.x, a.velocity.z).length() > 0.3


## The share of the usual range from which he is seen for the way he holds himself: 1.0 upright.
static func share(valley: Object) -> float:
	if not crouched(valley):
		return 1.0
	return maxf(num("body", "creep" if _moving(body_of(valley)) else "still", 0.5), 1.0 if band_upright(valley) else 0.0)


## Whether one of his own stands upright beside him (band_m): whoever sees them sees him. They go down when he does
## (ValleyWarBand), so this holds for the moment they take to, or while they fight.
static func band_upright(valley: Object) -> bool:
	var wb := (valley as Node).get_node_or_null(^"ValleyWarBand") as ValleyWarBand if valley is Node else null
	var me := body_of(valley)
	if wb == null or me == null or bool(valley.get(&"_in_dungeon")):
		return false
	for bd: Dictionary in wb.bodies.values():
		var a := bd.get("actor") as RigActor
		if a != null and is_instance_valid(a) and not a.is_down() and not a.dead and not a.crouched \
				and Vector2(a.global_position.x - me.global_position.x, a.global_position.z - me.global_position.z).length() <= num("body", "band_m", 6.0):
			return true
	return false


## The share of the usual range from which he is heard: less crouched, more at a run.
static func noise(valley: Object) -> float:
	if crouched(valley):
		return num("noise", "creep" if _moving(body_of(valley)) else "still", 0.2)
	var a := body_of(valley)
	return num("noise", "run", 2.0) if a != null and a.sprint_blend > 0.5 and _moving(a) else 1.0


## The witness rows (ValleyPeople.observers_*) with what is to be seen and heard of him now. `by_fire`: the deed lights
## itself. `upright`: it is done standing and at once, however he held himself.
static func mark_rows(valley: Object, rows: Array, by_fire := false, upright := false) -> Array:
	var we := WeWeatherLife.on(valley)
	var air := we.eyes(by_fire or planted_no_dark) if we != null else 1.0
	var body := 1.0 if upright else share(valley)
	var heard := 1.0 if upright else noise(valley)
	if air >= 1.0 and body >= 1.0 and heard == 1.0:
		return rows
	for o: Dictionary in rows:
		o["sight"] = air * body
		o["clear"] = body
		o["hear"] = heard
	return rows


## Everybody within `m` of `at` looks round at the noise: the rows with their faces turned to it.
static func turned(rows: Array, at: Vector3, m: float) -> Array:
	for o: Dictionary in rows:
		var d := Vector3(at.x - (o.pos as Vector3).x, 0.0, at.z - (o.pos as Vector3).z)
		if d.length() <= m and d.length() > 0.05:
			o["facing"] = d.normalized()
	return rows


# ------------------------------------------------------------------ the light he stands in

## Whether a fire, a hung lamp or a watchman's lantern shines on him now: near enough, with nothing between.
static func stands_lit(valley: Object) -> bool:
	var a := body_of(valley)
	if a == null or not a.is_inside_tree():
		return false
	var chest := a.global_position + Vector3(0.0, 0.9, 0.0)
	var space := a.get_world_3d().direct_space_state if a.get_world_3d() != null else null
	for l: Array in lights(valley, chest):
		if space == null or _shines(space, l[0] as Vector3, chest, a.get_rid()):
			return true
	return false


## The lights burning within their reach of `at`: [[Vector3, reach]].
static func lights(valley: Object, at: Vector3) -> Array:
	var out: Array = []
	var fire_m := num("light_m", "fire", 5.5)
	var w: Variant = valley.get(&"world")
	if w is Object and is_instance_valid(w):
		var spots: Array = []
		for k: StringName in [&"campfires", &"fire_sources"]:
			var v: Variant = (w as Object).get(k)
			if v is Array:
				spots.append_array(v as Array)
		var ow: Variant = (w as Object).get(&"overworld")
		if ow is Object and is_instance_valid(ow):
			for f: Variant in ((ow as Object).get(&"fires") as Array):
				spots.append((f as Array)[0])
		for p: Variant in spots:
			if p is Vector3 and at.distance_to(p as Vector3) <= fire_m:
				out.append([p, fire_m])
	var d: Variant = valley.get(&"ai_director")
	var r: ValleyResidents = (d as AiDirector).residents if d is AiDirector and is_instance_valid(d) else null
	if r == null or r.clock == null or not (r.clock.is_night() or r.gloomy):
		return out
	var lamp_m := num("light_m", "lamp", 5.0)
	var e := FlagonDoor.of(valley as Node).entry()
	if e.has("door"):
		var lamp: Vector3 = (e["door"] as Vector3) + (e["out_dir"] as Vector3) * FlagonDoor.LAMP_OUT_M + Vector3.UP * FlagonDoor.LAMP_UP_M
		if Vector2(at.x - lamp.x, at.z - lamp.z).length() <= lamp_m:
			out.append([lamp, lamp_m])
	var lan_m := num("light_m", "lantern", 4.5)
	for a: ValleyResidents.Agent in r.agents:
		if bool(a.act.get("patrol", false)) and (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK) and at.distance_to(a.pos + Vector3.UP) <= lan_m:
			out.append([a.pos + Vector3(0.0, 1.0, 0.0), lan_m])
	return out


## Nothing solid between the flame and him (what holds the flame, within 0.9 m of it, does not count).
static func _shines(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, own: RID) -> bool:
	var q := PhysicsRayQueryParameters3D.create(to, from, 1, [own])
	var hit := space.intersect_ray(q)
	return hit.is_empty() or (hit.position as Vector3).distance_to(from) < 0.9


# ------------------------------------------------------------------ the eye

## What the eye says of him now: the witnesses' own answer, and the crag's men (their notice, or their chase).
static func look(valley: Node) -> int:
	var s: Object = valley.get(&"session")
	var dl: ValleyDeeds = s.get(&"deeds") as ValleyDeeds if s != null else null
	var a := body_of(valley)
	if dl == null or a == null:
		return CrimeWitness.UNSEEN
	var pr: ValleyDeedsPresenter = valley.call(&"_deeds_presenter")
	var seen := CrimeWitness.eye(dl.ensure(), dl.person_of(int(valley.get(&"local_slot"))), a.global_position, pr.observers(), pr._los)
	return maxi(seen, _foes(valley, a.global_position)) if seen < CrimeWitness.SEEN else seen


static func _foes(valley: Node, at: Vector3) -> int:
	var ce: Variant = valley.get(&"combat_encounters")
	if not (ce is ValleyCombatEncounters) or not is_instance_valid(ce):
		return CrimeWitness.UNSEEN
	var we := WeWeatherLife.on(valley)
	var reach := ValleyCombatEncounters.BANDIT_AGGRO_RADIUS_M * (we.eyes() if we != null else 1.0) * share(valley)
	var best: int = CrimeWitness.UNSEEN
	for f: Dictionary in ((ce as ValleyCombatEncounters)._fighters as Array):
		if String(f.get("kind", "")) != "bandit" or not bool(f.get("alive", false)):
			continue
		var d := Vector2((f["pos"] as Vector3).x - at.x, (f["pos"] as Vector3).z - at.z).length()
		if d <= (float(doc().get("foe_seen_m", 40.0)) if bool(f.get("aggro", false)) else reach):
			return CrimeWitness.SEEN
		if d <= reach * CrimeWitness.NEARLY:
			best = CrimeWitness.HALF_SEEN
	return best


## ValleyLife provider: the eye is asked five times a second while it matters.
func on_valley_tick(lv: Node, dt: float) -> void:
	_t += dt
	if _t < EYE_S:
		return
	_t = 0.0
	var a := body_of(lv)
	var on := a != null and not a.is_down() and not a.is_riding() and not a.is_swimming and not bool(lv.get(&"_in_dungeon")) \
		and (a.crouched or ValleyThiefLife.at_box(lv))
	state = look(lv) if on else -1
	var hud: Variant = lv.get(&"hud")
	if not (hud is ValleyHUD) or not is_instance_valid(hud):
		return
	(hud as ValleyHUD).show_eye(state)
	if state >= 0 and (hud as ValleyHUD).eye_shown() >= 0:
		var law := ValleyLaw.of(lv.get(&"session"))
		var th: Dictionary = law.thief(int(lv.get(&"local_slot"))) if law != null else {"eye_told": true}
		if not bool(th.get("eye_told", false)):
			th["eye_told"] = true
			(hud as ValleyHUD).show_toast(word("eye_first"), 7.0)
