class_name ValleyStealth
extends RefCounted
## Cloud X stealth (docs/cloud/x/stealth.md): whether the player is seen in the walked valley, and the eye that says so.
##
## One share of sight: WeWeatherLife.eyes (fog, rain, the dark; undone by a light in his hand or beside him, `stands_lit`)
## times what his own body leaves to be seen (`share`: crouched, creeping). `mark_rows` puts it on every witness row, so
## the witnesses of a deed, the watch after him and the crag's men read the same number. His steps are the same for the
## 4 m from which he is heard. The HUD's eye (ValleyAwareness, cloud T) reads those very rows by the witnesses' own rule.
##
## A ValleyLife provider for its frame only (the eye's first showing is explained). Nothing else is saved.

const DATA_REL := "world/stealth.json"
const WORDS_REL := "realm/stealth_words.json"
const EYE_S := 0.2
enum {UNSEEN, HALF_SEEN, SEEN}

## Tests only: the dark, or the crouch, counts for nothing, as before (planted faults).
static var planted_no_dark := false
static var planted_no_crouch := false

static var _doc: Dictionary = {}
static var _words: Dictionary = {}

var _t := 0.0


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		var d: Variant = DataRoot.load_json(DATA_REL)
		_doc = d as Dictionary if d is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd doc:31")
	return _doc


static func num(table: String, key: String, fallback: float) -> float:
	var zzt := Time.get_ticks_usec()
	return float((doc().get(table, {}) as Dictionary).get(key, fallback))


## The number `key` of the table `inner` within `table`.
static func num2(table: String, inner: String, key: String, fallback: float) -> float:
	var zzt := Time.get_ticks_usec()
	return float(((doc().get(table, {}) as Dictionary).get(inner, {}) as Dictionary).get(key, fallback))


static func words() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _words.is_empty():
		var d: Variant = ThemeData.load_json(WORDS_REL)
		_words = d as Dictionary if d is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd words:47")
	return _words


static func word(key: String, vars := {}) -> String:
	var zzt := Time.get_ticks_usec()
	return String(words().get(key, "")).format(vars)


## Line `i` of a list of words.
static func word_at(key: String, i: int) -> String:
	var zzt := Time.get_ticks_usec()
	var l: Array = words().get(key, [])
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd word_at:57")
	return String(l[clampi(i, 0, l.size() - 1)]) if not l.is_empty() else ""


# ------------------------------------------------------------------ what there is of him to see and hear

static func body_of(valley: Object) -> RigActor:
	var zzt := Time.get_ticks_usec()
	var a: Variant = valley.get(&"player_actor") if valley != null and is_instance_valid(valley) else null
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd body_of:64")
	return a as RigActor if a is RigActor and is_instance_valid(a) else null


static func crouched(valley: Object) -> bool:
	var zzt := Time.get_ticks_usec()
	var a := body_of(valley)
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd crouched:69")
	return a != null and a.crouched and not planted_no_crouch


static func _moving(a: RigActor) -> bool:
	var zzt := Time.get_ticks_usec()
	return Vector2(a.velocity.x, a.velocity.z).length() > 0.3


## The share of the usual range from which he is seen for the way he holds himself: 1.0 upright.
static func share(valley: Object) -> float:
	var zzt := Time.get_ticks_usec()
	if not crouched(valley):
		return 1.0
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd share:80")
	return maxf(num("body", "creep" if _moving(body_of(valley)) else "still", 0.5), 1.0 if band_upright(valley) else 0.0)


## Whether one of his own stands upright beside him (band_m): whoever sees them sees him. They go down when he does
## (ValleyWarBand), so this holds for the moment they take to, or while they fight.
static func band_upright(valley: Object) -> bool:
	var zzt := Time.get_ticks_usec()
	var wb := (valley as Node).get_node_or_null(^"ValleyWarBand") as ValleyWarBand if valley is Node else null
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd band_upright:87")
	var me := body_of(valley)
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd band_upright:88")
	if wb == null or me == null or bool(valley.get(&"_in_dungeon")):
		return false
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd band_upright:90")
	for bd: Dictionary in wb.bodies.values():
		var a := bd.get("actor") as RigActor
		if a != null and is_instance_valid(a) and not a.is_down() and not a.dead and not a.crouched \
				and Vector2(a.global_position.x - me.global_position.x, a.global_position.z - me.global_position.z).length() <= num("body", "band_m", 6.0):
			return true
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd band_upright:95")
	return false


## The share of the usual range from which he is heard: less crouched, more at a run.
static func noise(valley: Object) -> float:
	var zzt := Time.get_ticks_usec()
	if crouched(valley):
		return num("noise", "creep" if _moving(body_of(valley)) else "still", 0.2)
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd noise:102")
	var a := body_of(valley)
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd noise:103")
	return num("noise", "run", 2.0) if a != null and a.sprint_blend > 0.5 and _moving(a) else 1.0


## The witness rows (ValleyPeople.observers_*) with what is to be seen and heard of him now. `by_fire`: the deed lights
## itself. `upright`: it is done standing and at once, however he held himself.
static func mark_rows(valley: Object, rows: Array, by_fire := false, upright := false) -> Array:
	var zzt := Time.get_ticks_usec()
	var we := WeWeatherLife.on(valley)
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd mark_rows:110")
	var air := we.eyes(by_fire or planted_no_dark) if we != null else 1.0
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd mark_rows:111")
	var body := 1.0 if upright else share(valley)
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd mark_rows:112")
	var heard := 1.0 if upright else noise(valley)
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd mark_rows:113")
	if air >= 1.0 and body >= 1.0 and heard == 1.0:
		return rows
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd mark_rows:115")
	for o: Dictionary in rows:
		o["sight"] = air * body
		o["clear"] = body
		o["hear"] = heard
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd mark_rows:119")
	return rows


## Everybody within `m` of `at` looks round at the noise: the rows with their faces turned to it.
static func turned(rows: Array, at: Vector3, m: float) -> Array:
	var zzt := Time.get_ticks_usec()
	for o: Dictionary in rows:
		var d := Vector3(at.x - (o.pos as Vector3).x, 0.0, at.z - (o.pos as Vector3).z)
		if d.length() <= m and d.length() > 0.05:
			o["facing"] = d.normalized()
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd turned:128")
	return rows


# ------------------------------------------------------------------ the light he stands in

## Whether a fire, a hung lamp or a watchman's lantern shines on him now: near enough, with nothing between.
static func stands_lit(valley: Object) -> bool:
	var zzt := Time.get_ticks_usec()
	var a := body_of(valley)
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd stands_lit:136")
	if a == null or not a.is_inside_tree():
		return false
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd stands_lit:138")
	var chest := a.global_position + Vector3(0.0, 0.9, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd stands_lit:139")
	var space := a.get_world_3d().direct_space_state if a.get_world_3d() != null else null
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd stands_lit:140")
	for l: Array in lights(valley, chest):
		if space == null or _shines(space, l[0] as Vector3, chest, a.get_rid()):
			return true
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd stands_lit:143")
	return false


## The lights burning within their reach of `at`: [[Vector3, reach]].
static func lights(valley: Object, at: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd lights:149")
	var fire_m := num("light_m", "fire", 5.5)
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd lights:150")
	var w: Variant = valley.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd lights:151")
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
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd lights:164")
	var d: Variant = valley.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd lights:165")
	var r: ValleyResidents = (d as AiDirector).residents if d is AiDirector and is_instance_valid(d) else null
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd lights:166")
	if r == null or r.clock == null or not (r.clock.is_night() or r.gloomy):
		return out
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd lights:168")
	var lamp_m := num("light_m", "lamp", 5.0)
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd lights:169")
	var e := FlagonDoor.of(valley as Node).entry()
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd lights:170")
	if e.has("door"):
		var lamp: Vector3 = (e["door"] as Vector3) + (e["out_dir"] as Vector3) * FlagonDoor.LAMP_OUT_M + Vector3.UP * FlagonDoor.LAMP_UP_M
		if Vector2(at.x - lamp.x, at.z - lamp.z).length() <= lamp_m:
			out.append([lamp, lamp_m])
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd lights:174")
	var lan_m := num("light_m", "lantern", 4.5)
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd lights:175")
	for a: ValleyResidents.Agent in r.agents:
		if bool(a.act.get("patrol", false)) and (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK) and at.distance_to(a.pos + Vector3.UP) <= lan_m:
			out.append([a.pos + Vector3(0.0, 1.0, 0.0), lan_m])
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd lights:178")
	return out


## Nothing solid between the flame and him (what holds the flame, within 0.9 m of it, does not count).
static func _shines(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, own: RID) -> bool:
	var zzt := Time.get_ticks_usec()
	var q := PhysicsRayQueryParameters3D.create(to, from, 1, [own])
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd _shines:184")
	var hit := space.intersect_ray(q)
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd _shines:185")
	return hit.is_empty() or (hit.position as Vector3).distance_to(from) < 0.9


# ------------------------------------------------------------------ the eye

## What the HUD's eye says of him now, in three steps (ValleyAwareness.read: the people by the witnesses' own rule, the foes).
static func look(valley: LivingValley) -> int:
	var zzt := Time.get_ticks_usec()
	return step_of(int(ValleyAwareness.of(valley).read().get("level", 0)))


static func step_of(level: int) -> int:
	var zzt := Time.get_ticks_usec()
	return UNSEEN if level <= 0 else (SEEN if level >= 3 else HALF_SEEN)


## ValleyLife provider: the first time the eye opens, one line says what it is.
func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_t += dt
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd on_valley_tick:202")
	if _t < EYE_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd on_valley_tick:204")
	_t = 0.0
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd on_valley_tick:205")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd on_valley_tick:206")
	if not (hud is ValleyHUD) or not is_instance_valid(hud) or (hud as ValleyHUD).awareness_eye == null \
			or not (hud as ValleyHUD).awareness_eye.is_visible_in_tree():
		return
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd on_valley_tick:209")
	var law := ValleyLaw.of(lv.get(&"session"))
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd on_valley_tick:210")
	var th: Dictionary = law.thief(int(lv.get(&"local_slot"))) if law != null else {"eye_told": true}
	zzt = LoadTrace.zz(zzt, "valley_stealth.gd on_valley_tick:211")
	if not bool(th.get("eye_told", false)):
		th["eye_told"] = true
		(hud as ValleyHUD).show_toast(word("eye_first"), 7.0)
