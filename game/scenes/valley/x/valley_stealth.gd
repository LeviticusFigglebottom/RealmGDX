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
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = doc_q98()
	ValleyLife.QE("valley_stealth.doc", _qt)
	return _qr


static func doc_q98() -> Dictionary:
	if _doc.is_empty():
		var d: Variant = DataRoot.load_json(DATA_REL)
		_doc = d as Dictionary if d is Dictionary else {}
	return _doc


static func num(table: String, key: String, fallback: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = num_q98(table, key, fallback)
	ValleyLife.QE("valley_stealth.num", _qt)
	return _qr


static func num_q98(table: String, key: String, fallback: float) -> float:
	return float((doc().get(table, {}) as Dictionary).get(key, fallback))


## The number `key` of the table `inner` within `table`.
static func num2(table: String, inner: String, key: String, fallback: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = num2_q98(table, inner, key, fallback)
	ValleyLife.QE("valley_stealth.num2", _qt)
	return _qr


static func num2_q98(table: String, inner: String, key: String, fallback: float) -> float:
	return float(((doc().get(table, {}) as Dictionary).get(inner, {}) as Dictionary).get(key, fallback))


static func words() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = words_q98()
	ValleyLife.QE("valley_stealth.words", _qt)
	return _qr


static func words_q98() -> Dictionary:
	if _words.is_empty():
		var d: Variant = ThemeData.load_json(WORDS_REL)
		_words = d as Dictionary if d is Dictionary else {}
	return _words


static func word(key: String, vars := {}) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = word_q98(key, vars)
	ValleyLife.QE("valley_stealth.word", _qt)
	return _qr


static func word_q98(key: String, vars := {}) -> String:
	return String(words().get(key, "")).format(vars)


## Line `i` of a list of words.
static func word_at(key: String, i: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = word_at_q98(key, i)
	ValleyLife.QE("valley_stealth.word_at", _qt)
	return _qr


static func word_at_q98(key: String, i: int) -> String:
	var l: Array = words().get(key, [])
	return String(l[clampi(i, 0, l.size() - 1)]) if not l.is_empty() else ""


# ------------------------------------------------------------------ what there is of him to see and hear

static func body_of(valley: Object) -> RigActor:
	var _qt := ValleyLife.QB()
	var _qr: RigActor = body_of_q98(valley)
	ValleyLife.QE("valley_stealth.body_of", _qt)
	return _qr


static func body_of_q98(valley: Object) -> RigActor:
	var a: Variant = valley.get(&"player_actor") if valley != null and is_instance_valid(valley) else null
	return a as RigActor if a is RigActor and is_instance_valid(a) else null


static func crouched(valley: Object) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = crouched_q98(valley)
	ValleyLife.QE("valley_stealth.crouched", _qt)
	return _qr


static func crouched_q98(valley: Object) -> bool:
	var a := body_of(valley)
	return a != null and a.crouched and not planted_no_crouch


static func _moving(a: RigActor) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _moving_q98(a)
	ValleyLife.QE("valley_stealth._moving", _qt)
	return _qr


static func _moving_q98(a: RigActor) -> bool:
	return Vector2(a.velocity.x, a.velocity.z).length() > 0.3


## The share of the usual range from which he is seen for the way he holds himself: 1.0 upright.
static func share(valley: Object) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = share_q98(valley)
	ValleyLife.QE("valley_stealth.share", _qt)
	return _qr


static func share_q98(valley: Object) -> float:
	if not crouched(valley):
		return 1.0
	return maxf(num("body", "creep" if _moving(body_of(valley)) else "still", 0.5), 1.0 if band_upright(valley) else 0.0)


## Whether one of his own stands upright beside him (band_m): whoever sees them sees him. They go down when he does
## (ValleyWarBand), so this holds for the moment they take to, or while they fight.
static func band_upright(valley: Object) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = band_upright_q98(valley)
	ValleyLife.QE("valley_stealth.band_upright", _qt)
	return _qr


static func band_upright_q98(valley: Object) -> bool:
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
	var _qt := ValleyLife.QB()
	var _qr: float = noise_q98(valley)
	ValleyLife.QE("valley_stealth.noise", _qt)
	return _qr


static func noise_q98(valley: Object) -> float:
	if crouched(valley):
		return num("noise", "creep" if _moving(body_of(valley)) else "still", 0.2)
	var a := body_of(valley)
	return num("noise", "run", 2.0) if a != null and a.sprint_blend > 0.5 and _moving(a) else 1.0


## The witness rows (ValleyPeople.observers_*) with what is to be seen and heard of him now. `by_fire`: the deed lights
## itself. `upright`: it is done standing and at once, however he held himself.
static func mark_rows(valley: Object, rows: Array, by_fire := false, upright := false) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = mark_rows_q98(valley, rows, by_fire, upright)
	ValleyLife.QE("valley_stealth.mark_rows", _qt)
	return _qr


static func mark_rows_q98(valley: Object, rows: Array, by_fire := false, upright := false) -> Array:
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
	var _qt := ValleyLife.QB()
	var _qr: Array = turned_q98(rows, at, m)
	ValleyLife.QE("valley_stealth.turned", _qt)
	return _qr


static func turned_q98(rows: Array, at: Vector3, m: float) -> Array:
	for o: Dictionary in rows:
		var d := Vector3(at.x - (o.pos as Vector3).x, 0.0, at.z - (o.pos as Vector3).z)
		if d.length() <= m and d.length() > 0.05:
			o["facing"] = d.normalized()
	return rows


# ------------------------------------------------------------------ the light he stands in

## Whether a fire, a hung lamp or a watchman's lantern shines on him now: near enough, with nothing between.
static func stands_lit(valley: Object) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = stands_lit_q98(valley)
	ValleyLife.QE("valley_stealth.stands_lit", _qt)
	return _qr


static func stands_lit_q98(valley: Object) -> bool:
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
	var _qt := ValleyLife.QB()
	var _qr: Array = lights_q98(valley, at)
	ValleyLife.QE("valley_stealth.lights", _qt)
	return _qr


static func lights_q98(valley: Object, at: Vector3) -> Array:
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
	var _qt := ValleyLife.QB()
	var _qr: bool = _shines_q98(space, from, to, own)
	ValleyLife.QE("valley_stealth._shines", _qt)
	return _qr


static func _shines_q98(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, own: RID) -> bool:
	var q := PhysicsRayQueryParameters3D.create(to, from, 1, [own])
	var hit := space.intersect_ray(q)
	return hit.is_empty() or (hit.position as Vector3).distance_to(from) < 0.9


# ------------------------------------------------------------------ the eye

## What the HUD's eye says of him now, in three steps (ValleyAwareness.read: the people by the witnesses' own rule, the foes).
static func look(valley: LivingValley) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = look_q98(valley)
	ValleyLife.QE("valley_stealth.look", _qt)
	return _qr


static func look_q98(valley: LivingValley) -> int:
	return step_of(int(ValleyAwareness.of(valley).read().get("level", 0)))


static func step_of(level: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = step_of_q98(level)
	ValleyLife.QE("valley_stealth.step_of", _qt)
	return _qr


static func step_of_q98(level: int) -> int:
	return UNSEEN if level <= 0 else (SEEN if level >= 3 else HALF_SEEN)


## ValleyLife provider: the first time the eye opens, one line says what it is.
func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q98(lv, dt)
	ValleyLife.QE("valley_stealth.on_valley_tick", _qt)


func on_valley_tick_q98(lv: Node, dt: float) -> void:
	_t += dt
	if _t < EYE_S:
		return
	_t = 0.0
	var hud: Variant = lv.get(&"hud")
	if not (hud is ValleyHUD) or not is_instance_valid(hud) or (hud as ValleyHUD).awareness_eye == null \
			or not (hud as ValleyHUD).awareness_eye.is_visible_in_tree():
		return
	var law := ValleyLaw.of(lv.get(&"session"))
	var th: Dictionary = law.thief(int(lv.get(&"local_slot"))) if law != null else {"eye_told": true}
	if not bool(th.get("eye_told", false)):
		th["eye_told"] = true
		(hud as ValleyHUD).show_toast(word("eye_first"), 7.0)
