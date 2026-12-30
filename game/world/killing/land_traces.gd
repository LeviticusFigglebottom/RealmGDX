class_name LandTraces
extends RefCounted
## What tells on him when nobody saw it (cloud U, docs/cloud/u/KILLING.md; the lead, 30 December): a dog of the place that barks and gets
## somebody up, the blood on him the next days, and the dead one's purse when he pays with it in the same place. Any of them puts a name to
## the dead whom nobody could say anything of (LandDead `named`), and the place comes out as if it had seen it (LandHorn).
## Water takes the blood away: whoever swims or is soaked is clean. A hood, worn at the deed, keeps his face out of it for good.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const LOOK_S := 1.0

static var planted_none := false        # op_lint: static ok, tests only (test_land_traces): nothing ever tells on him, as it was

var lf: WeakRef = null
var planted_dog := Vector2.INF          # tests: a dog barks here
var last_said := ""                     # tests
var _t := 0.0
var _dog := {}                          # {key, left}: the dead by whom a dog may still bark
var _up := {}                           # {key, eid}: who got up for it


func _init(p_lf: LandFighters) -> void:
	lf = weakref(p_lf)


func _f() -> LandFighters:
	return lf.get_ref() as LandFighters


static func rules() -> Dictionary:
	return LandDead.doc()["traces"]


## `key` was killed and nobody saw it.
func unseen(key: String) -> void:
	_dog = {"key": key, "left": float(rules()["dog_s"])}


func tick(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or planted_none:
		return
	_t = LOOK_S
	var f := _f()
	var lv := f.valley()
	var book := f.book()
	var now := TownMemory.tick_of(lv.session)
	var slot := str(lv.local_slot)
	var hero := lv.player_actor
	if book.stain.has(slot) and (hero.rig.wetness > 0.5 or now - int(book.stain[slot]) > int(rules()["blood_days"]) * LandDead.DAY):
		book.stain.erase(slot)
	_barks(f, book, hero.global_position)
	if book.stain.has(slot) and _day(lv):
		for a: ValleyResidents.Agent in f.folk.agents:
			var d := _whom(book, a, now) if a.phase != ValleyResidents.PH_INDOORS and a.age != "child" and not f.rows.has(a.eid) \
				and a.pos.distance_to(hero.global_position) <= float(rules()["blood_m"]) else {}
			if not d.is_empty():
				_told(a, d, "blood")
				return


static func _day(lv: LivingValley) -> bool:
	var h := TownLife.hour_of(lv)
	return h >= 6.0 and h < 20.0


## The dead of `a`'s place whom he killed and nobody can put a name to yet: {key, d}, the last one.
func _whom(book: LandDead, a: ValleyResidents.Agent, now: int, purse := false) -> Dictionary:
	var c: SettlementCrowd.Agent = _f().folk.figures.get(a.key)
	var out := {}
	for key: String in book.dead:
		var d: Dictionary = book.dead[key]
		if c != null and c.town != null and String(d["rec"]) == String(c.town.rec["id"]) and not bool(d["named"]) and not bool(d["hood"]) and int(d["found"]) >= 0 \
				and (not purse or bool(d["purse"])) and now - int(d["tick"]) <= int(rules()["purse_days" if purse else "blood_days"]) * LandDead.DAY \
				and (out.is_empty() or int(d["tick"]) > int(out["d"]["tick"])):
			out = {"key": key, "d": d}
	return out


## A dog of the place gives tongue over what lies there: somebody gets up and comes to look, and finds him if he is still there.
func _barks(f: LandFighters, book: LandDead, hero: Vector3) -> void:
	if not _up.is_empty():
		var a: ValleyResidents.Agent = f.folk.agent(String(_up["who"]))
		_up["left"] = float(_up["left"]) - LOOK_S
		if a == null or float(_up["left"]) <= 0.0 or not book.dead.has(String(_up["key"])):
			_up = {}
		elif a.pos.distance_to(hero) <= float(rules()["dog_sees_m"]):
			var d := {"key": _up["key"], "d": book.dead[_up["key"]]}
			_up = {}
			_told(a, d, "dog")
		return
	if _dog.is_empty():
		return
	_dog["left"] = float(_dog["left"]) - LOOK_S
	var key := String(_dog["key"])
	if float(_dog["left"]) <= 0.0 or not book.fallen.has(key) or not book.dead.has(key) or bool(book.dead[key]["hood"]):
		_dog = {}
		return
	var p: Array = book.fallen[key]["pos"]
	var at := Vector2(float(p[0]), float(p[2]))
	var dog := planted_dog
	var sa: SettlementAnimals = f.valley().ai_director.settlement_animals
	for y: YardAnimals in (sa.yards() if sa != null and is_instance_valid(sa) and dog == Vector2.INF else []):
		var b := y.barking_near(at, float(rules()["dog_m"]))
		if b != Vector2.INF:
			dog = b
	if dog == Vector2.INF:
		return
	_dog = {}
	var tw := f.folk.town_at(at)
	var best: ValleyResidents.Agent = null
	for a: ValleyResidents.Agent in (f.horn._free(tw) if tw != null else []):
		if a.age in ["adult", "elder"] and (best == null or Vector2(a.pos.x, a.pos.z).distance_to(at) < Vector2(best.pos.x, best.pos.z).distance_to(at)):
			best = a
	if best == null:
		return
	f._run(best, at, "looks")
	_up = {"key": key, "who": best.key, "left": 40.0}
	_say("dog_barks", {})


## He pays or sells in place `rec` (SettlementServices): out of the dead one's purse, and somebody knows it.
func paid_in(rec: String) -> void:
	var f := _f()
	if f.folk == null or f.book() == null or planted_none:
		return
	var now := TownMemory.tick_of(f.valley().session)
	var best: ValleyResidents.Agent = null
	for a: ValleyResidents.Agent in f.folk.agents:
		var c: SettlementCrowd.Agent = f.folk.figures.get(a.key)
		if c != null and c.town != null and String(c.town.rec["id"]) == rec and a.phase != ValleyResidents.PH_INDOORS and a.age != "child" and not f.rows.has(a.eid) \
				and (best == null or a.pos.distance_to(f.valley().player_actor.global_position) < best.pos.distance_to(f.valley().player_actor.global_position)):
			best = a
	var d := _whom(f.book(), best, now, true) if best != null else {}
	if d.is_empty():
		return
	d["d"]["shown"] = int(d["d"].get("shown", 0)) + 1
	if RealmRng.draw_f01(1, AiData.key_id(String(d["key"])), RealmRng.STREAM_DEM_DEATH, 79, int(d["d"]["shown"])) < float(rules()["purse_p"]):
		_told(best, d, "purse")


## `a` knows now who it was, and does not keep it to themselves.
func _told(a: ValleyResidents.Agent, whom: Dictionary, how: String) -> void:
	var f := _f()
	var d: Dictionary = whom["d"]
	var c: SettlementCrowd.Agent = f.folk.figures[a.key]
	d["named"] = true
	f.book().rev += 1
	_say("told_" + how, {"name": a.speaker, "dead": d["name"]})
	f._talked_of(d, "blood")
	f.horn.raise(c.town, null, int(String(d["ev"])), true)
	f.horn.tell_law(a, int(String(d["ev"])))


func _say(key: String, with: Dictionary) -> void:
	last_said = ScreenWords.w("valley.land_dead." + key, with)
	_f().valley().hud.show_toast(last_said)
