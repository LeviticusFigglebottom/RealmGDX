class_name BeastLairs
extends RefCounted
## The grown beasts of a den are no picture: as he comes near, those that are at home by the hour stand there as live foes (a
## WildBestiary of WildMonsters), exactly where and as BeastLife had them, and go on with their day until they notice him.
## What he kills is one fewer in the den (WildNests), what he drives off runs. Their young are not for killing: they run for it.
## ValleyPlaces owns it and ticks it; with no region, or with monsters switched off, the den is fought on its card as before.

const RAISE_M := 62.0                    # nearer than this they are live
const DROP_M := 95.0
const LAIR_BIT := 1 << 26                # their ids among WildMonsters' lairs, over any cell's
const HOUR_S := 75.0

var _up: Dictionary = {}                 # nest id -> {lair: WildBestiary, who: [index in the form's beasts], dead: {}, held: marks, fled: bool}
var _now: Dictionary = {}                # nest id -> [msec, BeastLife rows]
var hour := 12.0
var hour_s := HOUR_S
var season := "summer"


## The beasts of the form that fight: grown, and of a species the monsters' rules know.
static func fighters(form: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for i in (form["beasts"] as Array).size():
		var b: Dictionary = form["beasts"][i]
		if String(b["role"]) != "young" and String(b["role"]) != "worker" and not BeastHome.CALM.has(String(b["species"])) or String(b["role"]) == "watch" and String(b["species"]) == "giant_termite":
			out.append(i)
	return out


static func lair_id(id: String) -> int:
	return LAIR_BIT | (hash(id) & 0xFFFFFF)


func is_live(id: String) -> bool:
	return _up.has(id) and _up[id]["lair"] != null and is_instance_valid(_up[id]["lair"])


## What the den's body was grown from, held while he is there: nobody is wiped out before his eyes.
func held(id: String) -> Dictionary:
	return (_up[id]["held"] as Dictionary) if _up.has(id) else {}


func tick(lv: Node, vp: ValleyPlaces, at: Vector3, p_hour: float, p_season: String) -> void:
	var _pt := Time.get_ticks_usec()
	hour = p_hour
	LoadTrace.add("DT.44", _pt)
	_pt = Time.get_ticks_usec()
	season = p_season
	LoadTrace.add("DT.45", _pt)
	_pt = Time.get_ticks_usec()
	var w: Object = vp.bodies.world if is_instance_valid(vp.bodies) else null
	LoadTrace.add("DT.46", _pt)
	_pt = Time.get_ticks_usec()
	var wm: WildMonsters = w.get(&"wild_monsters") as WildMonsters if is_instance_valid(w) and w.get(&"wild_monsters") is WildMonsters else null
	LoadTrace.add("DT.47", _pt)
	_pt = Time.get_ticks_usec()
	for id: String in _up.keys():
		if not vp.bodies.rows.has(id) or _far(vp, id, at) > DROP_M:
			_let_go(id, wm)
	LoadTrace.add("DT.48", _pt)
	_pt = Time.get_ticks_usec()
	if wm == null or not wm.enabled():
		return
	LoadTrace.add("DT.51", _pt)
	_pt = Time.get_ticks_usec()
	for id: String in vp.bodies.rows:
		var r: Dictionary = vp.bodies.rows[id]
		if not bool((r["row"] as Dictionary).get("nest", false)) or not vp.bodies.is_up(id):
			continue
		if String(vp.wn.rec(id).get("fight", "card")) == "live_pack":        # the valley's own pack is out there already
			_hide_grown(vp, id, true)
			continue
		if _far(vp, id, at) > RAISE_M and not _up.has(id):
			continue
		_keep(lv, vp, wm, id)
	LoadTrace.add("DT.53", _pt)


static func _far(vp: ValleyPlaces, id: String, at: Vector3) -> float:
	var p: Vector3 = vp.bodies.rows[id]["pos"]
	return Vector2(p.x - at.x, p.z - at.z).length()


func _keep(lv: Node, vp: ValleyPlaces, wm: WildMonsters, id: String) -> void:
	var _pt := Time.get_ticks_usec()
	var form: Dictionary = vp.bodies.made_of(id).get("form", {})
	LoadTrace.add("DK.85", _pt)
	_pt = Time.get_ticks_usec()
	if form.is_empty():
		return
	LoadTrace.add("DK.86", _pt)
	_pt = Time.get_ticks_usec()
	if not _up.has(id):
		_up[id] = {"lair": null, "who": [], "dead": {}, "held": (vp.body_state(id, lv)["marks"] as Dictionary).duplicate(true), "fled": false}
	LoadTrace.add("DK.88", _pt)
	_pt = Time.get_ticks_usec()
	var u: Dictionary = _up[id]
	LoadTrace.add("DK.90", _pt)
	_pt = Time.get_ticks_usec()
	if bool(u["fled"]):
		return
	LoadTrace.add("DK.91", _pt)
	_pt = Time.get_ticks_usec()
	var lair: WildBestiary = u["lair"] as WildBestiary if is_instance_valid(u["lair"]) else null
	LoadTrace.add("DK.93", _pt)
	_pt = Time.get_ticks_usec()
	var stirred := false
	LoadTrace.add("DK.94", _pt)
	_pt = Time.get_ticks_usec()
	if lair != null:
		for rec: Dictionary in lair.occupants:
			stirred = stirred or bool(rec.awake) or not bool(rec.alive)
			if not bool(rec.alive) and not (u["dead"] as Dictionary).has(int(rec.uid)):
				u["dead"][int(rec.uid)] = true
				vp.beast_fell(lv, id)
	LoadTrace.add("DK.95", _pt)
	_pt = Time.get_ticks_usec()
	if stirred:
		_young_run(vp, id)
		return                                                 # from here on it is a fight, and nobody goes about his day
	LoadTrace.add("DK.101", _pt)
	_pt = Time.get_ticks_usec()
	var here := _rows(vp, id, form)
	LoadTrace.add("DK.104", _pt)
	_pt = Time.get_ticks_usec()
	var who: Array = []
	LoadTrace.add("DK.105", _pt)
	_pt = Time.get_ticks_usec()
	for i in fighters(form):
		if bool(here[i]["shown"]):
			who.append(i)
	LoadTrace.add("DK.106", _pt)
	_pt = Time.get_ticks_usec()
	if who == u["who"]:
		return
	LoadTrace.add("DK.109", _pt)
	_pt = Time.get_ticks_usec()
	if who.any(func(i: int) -> bool: return not wm.models_of(String(form["beasts"][i]["species"]))):
		return                                                 # a worker makes them; till then the place shows its own
	LoadTrace.add("DK.111", _pt)
	_pt = Time.get_ticks_usec()
	if lair != null:
		wm.drop_home(lair_id(id))
		u["lair"] = null
	LoadTrace.add("DK.113", _pt)
	_pt = Time.get_ticks_usec()
	u["who"] = who
	LoadTrace.add("DK.116", _pt)
	_pt = Time.get_ticks_usec()
	if who.is_empty():
		_hide_grown(vp, id, false)
		return
	LoadTrace.add("DK.117", _pt)
	_pt = Time.get_ticks_usec()
	var node := vp.bodies.node_of(id)
	LoadTrace.add("DK.120", _pt)
	_pt = Time.get_ticks_usec()
	var bodies: Array = []
	LoadTrace.add("DK.121", _pt)
	_pt = Time.get_ticks_usec()
	for i: int in who:
		bodies.append({"species": String(form["beasts"][i]["species"]), "pos": node.global_transform * ((here[i]["at"] as Vector3) + (form["off"] as Vector3)),
			"yaw": node.global_rotation.y + float(here[i]["yaw"]), "leads": i == 0})
	LoadTrace.add("DK.122", _pt)
	_pt = Time.get_ticks_usec()
	var c: Vector3 = vp.bodies.rows[id]["pos"]
	LoadTrace.add("DK.125", _pt)
	_pt = Time.get_ticks_usec()
	var b := wm.raise_home(lair_id(id), String(form["beasts"][int(who[0])]["species"]), String(vp.bodies.rows[id]["kind"]), bodies, c)
	LoadTrace.add("DK.126", _pt)
	_pt = Time.get_ticks_usec()
	u["lair"] = b
	LoadTrace.add("DK.127", _pt)
	_pt = Time.get_ticks_usec()
	_hide_grown(vp, id, b != null)
	LoadTrace.add("DK.128", _pt)
	_pt = Time.get_ticks_usec()
	if b != null:
		b.life = _live.bind(vp, id)
	LoadTrace.add("DK.129", _pt)


## The day of one of them, asked by its lair while nothing has roused it.
func _live(rec: Dictionary, vp: ValleyPlaces, id: String) -> void:
	var form: Dictionary = vp.bodies.made_of(id).get("form", {})
	if not _up.has(id) or form.is_empty():
		return
	var who: Array = _up[id]["who"]
	var i := int(who[int(rec.uid) - 1]) if int(rec.uid) <= who.size() else -1
	var here := _rows(vp, id, form)
	if i < 0 or i >= here.size() or not bool(here[i]["shown"]):
		return
	var node := vp.bodies.node_of(id)
	var lair: WildBestiary = _up[id]["lair"]
	rec.cell = lair.world_to_cell(node.global_transform * ((here[i]["at"] as Vector3) + (form["off"] as Vector3)))
	rec.yaw = node.global_rotation.y + float(here[i]["yaw"])
	rec.doing = String(here[i]["clip"])
	rec.own_day = true                                    # the clip is what he is about, for a wolf as well


func _rows(_vp: ValleyPlaces, id: String, form: Dictionary) -> Array[Dictionary]:
	var kind := String(form["kind"])
	var ms := Time.get_ticks_msec()
	if _now.has(id) and ms - int(_now[id][0]) < 90 and (_now[id][1] as Array).size() == (form["beasts"] as Array).size():
		return _now[id][1]
	var home := _home(_vp, id)                               # with a display its body keeps the finer clock: one time for both
	var out := BeastLife.now(kind, form, home.now_hour() if home != null else hour, home.hour_s if home != null else hour_s, season, home.now_t() if home != null else float(ms) / 1000.0)
	_now[id] = [ms, out]
	return out


static func _home(vp: ValleyPlaces, id: String) -> BeastHome:
	var n := vp.bodies.node_of(id)
	if n == null:
		return null
	for h: Node in n.find_children("*", "BeastHome", true, false):
		return h as BeastHome
	return null


func _hide_grown(vp: ValleyPlaces, id: String, on: bool) -> void:
	var h := _home(vp, id)
	if h != null:
		h.gone = {}
		if on:
			for i in fighters(h.made):
				h.gone[i] = true


func _young_run(vp: ValleyPlaces, id: String) -> void:
	var h := _home(vp, id)
	if h != null and h.scared < 0.0:
		h.scared = 0.0


## The card's "go in after them": they all know he is there. False when nobody is at home as a live foe.
func rouse(id: String) -> bool:
	if not is_live(id):
		return false
	var any := false
	for rec: Dictionary in (_up[id]["lair"] as WildBestiary).occupants:
		if bool(rec.alive):
			rec.awake = true
			rec.leash_m = 45.0
			any = true
	return any


## The card's "drive them off": the live ones give way to runners, who are gone when they are out of sight.
func drive(vp: ValleyPlaces, id: String) -> void:
	if not _up.has(id):
		return
	var w: Object = vp.bodies.world
	if is_live(id):
		(w.get(&"wild_monsters") as WildMonsters).drop_home(lair_id(id))
	_up[id]["lair"] = null
	_up[id]["fled"] = true
	_hide_grown(vp, id, false)
	var h := _home(vp, id)
	if h != null:
		h.all_run = true
		h.scared = 0.0


func _let_go(id: String, wm: WildMonsters) -> void:
	if is_live(id) and wm != null:
		wm.drop_home(lair_id(id))
	_up.erase(id)
	_now.erase(id)
