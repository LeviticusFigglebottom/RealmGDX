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
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd fighters:23")
	for i in (form["beasts"] as Array).size():
		var b: Dictionary = form["beasts"][i]
		if String(b["role"]) != "young" and String(b["role"]) != "worker" and not BeastHome.CALM.has(String(b["species"])) or String(b["role"]) == "watch" and String(b["species"]) == "giant_termite":
			out.append(i)
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd fighters:27")
	return out


static func lair_id(id: String) -> int:
	var zzt := Time.get_ticks_usec()
	return LAIR_BIT | (hash(id) & 0xFFFFFF)


func is_live(id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return _up.has(id) and _up[id]["lair"] != null and is_instance_valid(_up[id]["lair"])


## What the den's body was grown from, held while he is there: nobody is wiped out before his eyes.
func held(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (_up[id]["held"] as Dictionary) if _up.has(id) else {}


func tick(lv: Node, vp: ValleyPlaces, at: Vector3, p_hour: float, p_season: String) -> void:
	var zzt := Time.get_ticks_usec()
	hour = p_hour
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd tick:45")
	season = p_season
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd tick:46")
	var w: Object = vp.bodies.world if is_instance_valid(vp.bodies) else null
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd tick:47")
	var wm: WildMonsters = w.get(&"wild_monsters") as WildMonsters if is_instance_valid(w) and w.get(&"wild_monsters") is WildMonsters else null
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd tick:48")
	for id: String in _up.keys():
		if not vp.bodies.rows.has(id) or _far(vp, id, at) > DROP_M:
			_let_go(id, wm)
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd tick:51")
	if wm == null or not wm.enabled():
		return
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd tick:53")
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


static func _far(vp: ValleyPlaces, id: String, at: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	var p: Vector3 = vp.bodies.rows[id]["pos"]
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _far:67")
	return Vector2(p.x - at.x, p.z - at.z).length()


func _keep(lv: Node, vp: ValleyPlaces, wm: WildMonsters, id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var form: Dictionary = vp.bodies.made_of(id).get("form", {})
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:72")
	if form.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:74")
	if not _up.has(id):
		_up[id] = {"lair": null, "who": [], "dead": {}, "held": (vp.body_state(id, lv)["marks"] as Dictionary).duplicate(true), "fled": false}
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:76")
	var u: Dictionary = _up[id]
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:77")
	if bool(u["fled"]):
		return
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:79")
	var lair: WildBestiary = u["lair"] as WildBestiary if is_instance_valid(u["lair"]) else null
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:80")
	var stirred := false
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:81")
	if lair != null:
		for rec: Dictionary in lair.occupants:
			stirred = stirred or bool(rec.awake) or not bool(rec.alive)
			if not bool(rec.alive) and not (u["dead"] as Dictionary).has(int(rec.uid)):
				u["dead"][int(rec.uid)] = true
				vp.beast_fell(lv, id)
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:87")
	if stirred:
		_young_run(vp, id)
		return                                                 # from here on it is a fight, and nobody goes about his day
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:90")
	var here := _rows(vp, id, form)
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:91")
	var who: Array = []
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:92")
	for i in fighters(form):
		if bool(here[i]["shown"]):
			who.append(i)
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:95")
	if who == u["who"]:
		return
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:97")
	if lair != null:
		wm.drop_home(lair_id(id))
		u["lair"] = null
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:100")
	u["who"] = who
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:101")
	if who.is_empty():
		_hide_grown(vp, id, false)
		return
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:104")
	var node := vp.bodies.node_of(id)
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:105")
	var bodies: Array = []
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:106")
	for i: int in who:
		bodies.append({"species": String(form["beasts"][i]["species"]), "pos": node.global_transform * ((here[i]["at"] as Vector3) + (form["off"] as Vector3)),
			"yaw": node.global_rotation.y + float(here[i]["yaw"]), "leads": i == 0})
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:109")
	var c: Vector3 = vp.bodies.rows[id]["pos"]
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:110")
	var b := wm.raise_home(lair_id(id), String(form["beasts"][int(who[0])]["species"]), String(vp.bodies.rows[id]["kind"]), bodies, c)
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:111")
	u["lair"] = b
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:112")
	_hide_grown(vp, id, b != null)
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _keep:113")
	if b != null:
		b.life = _live.bind(vp, id)


## The day of one of them, asked by its lair while nothing has roused it.
func _live(rec: Dictionary, vp: ValleyPlaces, id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var form: Dictionary = vp.bodies.made_of(id).get("form", {})
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _live:120")
	if not _up.has(id) or form.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _live:122")
	var who: Array = _up[id]["who"]
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _live:123")
	var i := int(who[int(rec.uid) - 1]) if int(rec.uid) <= who.size() else -1
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _live:124")
	var here := _rows(vp, id, form)
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _live:125")
	if i < 0 or i >= here.size() or not bool(here[i]["shown"]):
		return
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _live:127")
	var node := vp.bodies.node_of(id)
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _live:128")
	var lair: WildBestiary = _up[id]["lair"]
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _live:129")
	rec.cell = lair.world_to_cell(node.global_transform * ((here[i]["at"] as Vector3) + (form["off"] as Vector3)))
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _live:130")
	rec.yaw = node.global_rotation.y + float(here[i]["yaw"])
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _live:131")
	rec.doing = String(here[i]["clip"])
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _live:132")
	rec.own_day = true                                    # the clip is what he is about, for a wolf as well


func _rows(_vp: ValleyPlaces, id: String, form: Dictionary) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var kind := String(form["kind"])
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _rows:137")
	var ms := Time.get_ticks_msec()
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _rows:138")
	if _now.has(id) and ms - int(_now[id][0]) < 90 and (_now[id][1] as Array).size() == (form["beasts"] as Array).size():
		return _now[id][1]
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _rows:140")
	var home := _home(_vp, id)                               # with a display its body keeps the finer clock: one time for both
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _rows:141")
	var out := BeastLife.now(kind, form, home.now_hour() if home != null else hour, home.hour_s if home != null else hour_s, season, home.now_t() if home != null else float(ms) / 1000.0)
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _rows:142")
	_now[id] = [ms, out]
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _rows:143")
	return out


static func _home(vp: ValleyPlaces, id: String) -> BeastHome:
	var zzt := Time.get_ticks_usec()
	var n := vp.bodies.node_of(id)
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _home:148")
	if n == null:
		return null
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _home:150")
	for h: Node in n.find_children("*", "BeastHome", true, false):
		return h as BeastHome
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _home:152")
	return null


func _hide_grown(vp: ValleyPlaces, id: String, on: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var h := _home(vp, id)
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _hide_grown:157")
	if h != null:
		h.gone = {}
		if on:
			for i in fighters(h.made):
				h.gone[i] = true


func _young_run(vp: ValleyPlaces, id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var h := _home(vp, id)
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _young_run:166")
	if h != null and h.scared < 0.0:
		h.scared = 0.0


## The card's "go in after them": they all know he is there. False when nobody is at home as a live foe.
func rouse(id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	if not is_live(id):
		return false
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd rouse:174")
	var any := false
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd rouse:175")
	for rec: Dictionary in (_up[id]["lair"] as WildBestiary).occupants:
		if bool(rec.alive):
			rec.awake = true
			rec.leash_m = 45.0
			any = true
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd rouse:180")
	return any


## The card's "drive them off": the live ones give way to runners, who are gone when they are out of sight.
func drive(vp: ValleyPlaces, id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if not _up.has(id):
		return
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd drive:187")
	var w: Object = vp.bodies.world
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd drive:188")
	if is_live(id):
		(w.get(&"wild_monsters") as WildMonsters).drop_home(lair_id(id))
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd drive:190")
	_up[id]["lair"] = null
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd drive:191")
	_up[id]["fled"] = true
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd drive:192")
	_hide_grown(vp, id, false)
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd drive:193")
	var h := _home(vp, id)
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd drive:194")
	if h != null:
		h.all_run = true
		h.scared = 0.0


func _let_go(id: String, wm: WildMonsters) -> void:
	var zzt := Time.get_ticks_usec()
	if is_live(id) and wm != null:
		wm.drop_home(lair_id(id))
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _let_go:202")
	_up.erase(id)
	zzt = LoadTrace.zz(zzt, "beast_lairs.gd _let_go:203")
	_now.erase(id)
