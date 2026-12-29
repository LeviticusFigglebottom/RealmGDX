class_name WildHunt
extends RefCounted
## Cloud Y, the hunt (docs/cloud/y/HUNT.md; data/surfacing/hunt.json): a hunting ground's population made flesh. Held and
## ticked by ValleyPlaces. The ground's own beasts stand some way off as a herd of the living WildlifeHerds; prints lead
## from the ground to them; they hear a man by his gait (WildlifeHerds) and smell him down the world's wind (WildScent);
## an arrow, a bolt or a thrown weapon wounds or kills (lane N's ValleyHunt); a wounded one leaves blood to follow; what
## falls is dressed with the interact key; and each one killed is one fewer in the ground (WildNests: the seasonal
## logistic brings it back). Also the one way in (the warden, the spoor post and the blind all say where the game stands)
## and the one buyer (the produce buyer takes hides and game).
##
## Kept: the population and what lies killed (WildPlacesStore `nests`, `lies`), what the buyer took lately (`hides`). The
## herd is set down again from the seed, the day and the population, so it is not saved. One body per player slot is
## looked at: the local one's (each peer runs its own beasts, as WildlifeHerds does).

const DATA_REL := "surfacing/hunt.json"
const TICK_S := 0.25
const NEAR_M := 185.0            # a ground's herd is set down when the player is this near to it
const AWAY_M := 240.0            # and let go when he is this far from the ground and from them
const SALT := 0x48554E
const SPOTS := 96                # places looked at for a day's herd, once a day and ground
const NEAR_SIDE := 6.0           # what a spot between the ground and its town counts against it: as much as six blocked steps
const FIRST_ID := 1 << 40        # the ids WildlifeHerds gives to herds it did not place itself
const PURSE := "merchant_coin"    # theme-lint: ok (ValleySurfaces market field, a save key)
const SELL := "sell:hunt"
const ASK := "where"
## The spoor post and the blind tell what the warden tells: one way in, whoever is asked (ValleyEconomyBinding).
const LED := {"hunters_trailhead": "post", "wildlife_tracking_blind": "blind"}

static var _doc: Dictionary = {}

var pl: ValleyPlaces = null
var tracks: WildTracks = null
var herds: Dictionary = {}       # ground id -> {herd, day, was: {beast id: last state}, kin: {beast id: true}, spot: Vector2}
var last_said: Dictionary = {}   # word key -> msec (a line is said once a while)
var last_line := ""
var frights := {"smelled": 0, "heard": 0}      # telemetry, tests
var _whiff: Dictionary = {}      # beast id -> seconds he has been in its nose
var _paths: Dictionary = {}      # beast id -> Vector2, where its last mark was made
var _seen: Dictionary = {}       # carcass id -> true: counted
var _stag_down: Dictionary = {}  # stag id -> carcass id
var _wildlife: WildlifeHerds = null
var _gen := -1
var _acc := 0.0


func _init(p_pl: ValleyPlaces) -> void:
	pl = p_pl


static func doc() -> Dictionary:
	if _doc.is_empty():
		var d: Variant = DataRoot.load_json(DATA_REL)
		_doc = d if d is Dictionary else {}
	return _doc


static func of(lv: Node) -> WildHunt:
	var life := ValleyLife.of(lv)
	var p: Variant = life.provider("places") if life != null else null
	return (p as ValleyPlaces).hunt if p is ValleyPlaces else null


static func word(key: String) -> String:
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


static func number(n: int) -> String:
	var w: Array = (doc().get("words", {}) as Dictionary).get("numbers", [])
	return String(w[n]) if n >= 0 and n < w.size() else str(n)


## The living body a ground's beast has ("" = none: that ground is still hunted by its card).
func body_of(id: String) -> String:
	var r := pl.wn.rec(id)
	return String((doc()["bodies"] as Dictionary).get(String(r.get("animal", "")), "")) if String(r.get("kind", "")) == "ground" else ""


## How many beasts of the ground can be met today: those over its hidden pairs, as many as a herd is.
func about(lv: Node, id: String) -> int:
	var ns := pl.nest_state(lv, id)
	return clampi(int(floor(float(ns.get("n", 0.0)) - pl.wn.floor_of(id))), 0, int((doc()["herds"][body_of(id)] as Dictionary)["max"]))


# ------------------------------------------------------------------ the frame

func tick(lv: Node, dt: float) -> void:
	_acc += dt
	if _acc < TICK_S:
		return
	var step := _acc
	_acc = 0.0
	var land := ValleyLand.of(lv)
	var actor := lv.get(&"player_actor") as Node3D
	var st := pl.store(lv)
	if land == null or land.hunt == null or st == null or actor == null or not is_instance_valid(actor) or bool(lv.get(&"_in_dungeon")):
		return
	var w := land.hunt.herds()
	if w == null:
		return
	if w != _wildlife or st.gen != _gen:             # another country, or a load: what is on the ground is the save's
		_begin(lv, land, st, w)
	var me := Vector2(actor.global_position.x, actor.global_position.z)
	for n: Dictionary in pl.nest_list:
		if body_of(String(n["id"])) != "":
			_keep_herd(lv, w, n, me)
	_fallen(lv, land, st)
	var wind := WildScent.wind_of(_weather(lv))
	_watch(lv, land, w, me, wind, step)
	_stags(lv, land, me, wind, step)


func _weather(lv: Node) -> Object:
	var s := ValleyPlaces._session(lv)
	return s.get(&"weather_sim") as Object if s != null else null


func _begin(lv: Node, land: ValleyLand, st: WildPlacesStore, w: WildlifeHerds) -> void:
	for id: String in herds:
		w.remove_herd(int(herds[id]["herd"]))
	for cid: int in land.hunt.carcasses.keys():
		land.hunt._clear_away(cid)
	_wildlife = w
	_gen = st.gen
	for d: Dictionary in [herds, _whiff, _paths, _seen, _stag_down, last_said]:
		d.clear()
	if tracks == null or not is_instance_valid(tracks):
		tracks = WildTracks.new()
		tracks.name = "WildTracks"
		lv.add_child(tracks)
	tracks.clear()
	tracks.cap = int(doc()["tracks"]["cap"])
	tracks.ground = Callable(land.world, &"ground_y_at")
	tracks.visuals = StandIns.shown()
	for l: Dictionary in st.lies:
		var x := float(l["x"])
		var z := float(l["z"])
		land.hunt.lay(int(l["id"]), String(l["species"]), Vector3(x, float(land.world.ground_y_at(x, z)), z), float(l["yaw"]), int(l["at"]))
		if int(l.get("kept", 0)) == 1:
			land.hunt.carcasses[int(l["id"])]["kept"] = true
		_seen[int(l["id"])] = true


# ------------------------------------------------------------------ the ground's herd

func members(w: WildlifeHerds, id: String) -> Array[WildlifeHerds.Animal]:
	var out: Array[WildlifeHerds.Animal] = []
	if herds.has(id):
		for a: WildlifeHerds.Animal in w.animals:
			if a.herd == int(herds[id]["herd"]):
				out.append(a)
	return out


## Where they are now (the middle of them), or INF.
func where(w: WildlifeHerds, id: String) -> Vector2:
	var sum := Vector2.ZERO
	var ms := members(w, id)
	for a in ms:
		sum += a.pos
	return sum / float(ms.size()) if not ms.is_empty() else Vector2.INF


func _keep_herd(lv: Node, w: WildlifeHerds, n: Dictionary, me: Vector2) -> void:
	var id := String(n["id"])
	var at := Vector2((n["pos"] as Vector3).x, (n["pos"] as Vector3).z)
	var off := me.distance_to(at)
	var day := ValleyPlaces.today(lv)
	if herds.has(id):
		var here := where(w, id)
		var from_them := me.distance_to(here) if here.is_finite() else INF
		if (off > AWAY_M and from_them > AWAY_M * 0.5) or (int(herds[id]["day"]) != day and minf(off, from_them) > 90.0):
			w.remove_herd(int(herds[id]["herd"]))
			tracks.drop(id)
			herds.erase(id)
		return
	if off > NEAR_M:
		return
	var count := about(lv, id)
	if count > 0:
		_set_down(lv, w, id, at, me, count, day)


func _set_down(lv: Node, w: WildlifeHerds, id: String, at: Vector2, me: Vector2, count: int, day: int) -> void:
	var body := body_of(id)
	var spot := _pick_spot(lv, w, id, body, at, me, day)
	if not spot.is_finite():
		return
	var herd := w.add_crossing(body, count, spot + (spot - at).normalized() * -2.0, spot, 1.0)
	if herd < 0:
		return
	var kin := {}
	for a: WildlifeHerds.Animal in w.animals:
		if a.herd == herd:
			kin[a.id] = true
	herds[id] = {"herd": herd, "day": day, "kin": kin, "was": {}, "spot": spot}
	lead(id, at, spot)


## The prints from the ground's post to where they are.
func lead(id: String, at: Vector2, to: Vector2) -> void:
	tracks.drop(id)
	var way := (to - at).normalized()
	tracks.trail(id, at + way * 2.0, to - way * 4.0, float(doc()["tracks"]["step_m"]))


## Today's place for them: open ground for that beast, `from_m` off the post, out of the player's sight and ears, and by
## choice beyond the post as one comes from the nearest town (on the near side he walked into them, or his scent did, on his
## way to the prints) and with no river, road or town between. The same on every load of the same day.
func _pick_spot(lv: Node, w: WildlifeHerds, id: String, body: String, at: Vector2, me: Vector2, day: int) -> Vector2:
	var h: Dictionary = doc()["herds"][body]
	var key := RealmRng.hash_string("hunt|" + id) & 0x7FFFFFFF
	var best := Vector2.INF
	var best_s := INF
	var home := Vector2.ZERO                         # the valley's own town; the country's others are in the herds' list
	for t: Dictionary in w.towns:
		if (t["c"] as Vector2).distance_to(at) < home.distance_to(at):
			home = t["c"]
	for k in SPOTS:
		var ang := RealmRng.draw_float_range(pl._seed(lv), key, ValleyPlaces.STREAM_HUNT, SALT + day, k * 2, 0.0, TAU)
		var r := RealmRng.draw_float_range(pl._seed(lv), key, ValleyPlaces.STREAM_HUNT, SALT + day, k * 2 + 1, float(h["from_m"][0]), float(h["from_m"][1]))
		var p := at + Vector2(sin(ang), cos(ang)) * r
		if not w._place_ok(p, body, true) or p.distance_to(me) < float(h["unseen_m"]):
			continue
		var s := NEAR_SIDE if p.distance_to(home) < at.distance_to(home) + 10.0 else 0.0
		for q in 6:
			if not w._place_ok(at.lerp(p, 0.3 + 0.1 * float(q)), body, true):
				s += 1.0
		var y := w._ground(p.x, p.y)
		s += absf(w._ground(p.x + 3.0, p.y) - y) + absf(w._ground(p.x, p.y + 3.0) - y)
		if s < best_s - 0.001:
			best_s = s
			best = p
	return best


# ------------------------------------------------------------------ ears, nose, wounds

func _armed(lv: Node) -> bool:
	return lv.has_method(&"_active_archetype") and String(lv.call(&"_active_archetype")) == "recurve_bow"


func _watch(lv: Node, land: ValleyLand, w: WildlifeHerds, me: Vector2, wind: Dictionary, step: float) -> void:
	var ours := {}
	for id: String in herds:
		ours[int(herds[id]["herd"])] = id
	var armed := _armed(lv)
	var re: Dictionary = w._doc.get("reactions", {})
	var gait := WildlifeHerds.gait_of(lv.get(&"player_actor") as Object)
	var ours_go := {}                                # herd -> where it runs to, decided in this look
	var off := {}                                    # herds that bolt for his scent now
	for a: WildlifeHerds.Animal in w.animals:
		if ValleyHunt.kind(a.species).is_empty():
			continue
		var gid := String(ours.get(a.herd, ""))
		if land.hunt.hp.has(a.id):
			_bleed(lv, a)
		if gid == "" and not (armed and a.pos.distance_to(me) < 60.0):
			continue
		var fleeing := a.state == WildlifeHerds.FLEE
		if gid != "":
			var rec: Dictionary = herds[gid]
			var was := int((rec["was"] as Dictionary).get(a.id, WildlifeHerds.FLEE))       # (set down, they walk to their place)
			if fleeing and was != WildlifeHerds.FLEE and a.delay <= 0.0 and not land.hunt.hp.has(a.id) and int(_whiff.get(a.id, 0)) == 0 \
					and gait != "sneak" and a.pos.distance_to(me) < w.flee_radius(a.species, gait) + 4.0:
				frights["heard"] = int(frights["heard"]) + 1
				_say(lv, "heard", {}, 45.0)
			if fleeing and was != WildlifeHerds.FLEE and not land.hunt.hp.has(a.id):
				_together(w, rec, a, ours_go)
			rec["was"][a.id] = a.state
			if fleeing and (rec["kin"] as Dictionary).keys().find(a.id) < int(doc()["tracks"]["flight_beasts"]) and a.flee_speed > 2.0:
				_step(gid, a, "print", float(doc()["tracks"]["flight_step_m"]))
		if fleeing:
			_whiff.erase(a.id)
			continue
		if not WildScent.smells(doc()["scent"], float(doc()["nose_m"][a.species]), me, a.pos, wind):
			if _whiff.has(a.id):
				_whiff[a.id] = float(_whiff[a.id]) - step
				if float(_whiff[a.id]) <= 0.0:
					_whiff.erase(a.id)
			continue
		_whiff[a.id] = float(_whiff.get(a.id, 0.0)) + step
		a.head_down = false                          # the head comes up, into the wind: he can still go round
		a.walk_to = Vector2.INF
		if a.state == WildlifeHerds.GRAZE:
			a.state = WildlifeHerds.WARY
			a.t = 0.0
			_say(lv, "warned", {}, 45.0)
		a.calm = 0.0
		if float(_whiff[a.id]) >= float(doc()["scent"]["doubt_s"]):
			off[a.herd] = true
	for herd: int in off:
		var first := true
		for a: WildlifeHerds.Animal in w.animals:
			if a.herd == herd and a.state != WildlifeHerds.FLEE:
				w._bolt(a, me, 0.0 if first else 0.3, re)
				first = false
		frights["smelled"] = int(frights["smelled"]) + 1
		_say(lv, "smelled", {}, 45.0)


## They run as one: whoever is off first says where to, the others go there too, each to its own place about it. (Each for
## itself they went to every side, and after two frights there was no herd left to follow.) A hurt one goes its own way.
func _together(w: WildlifeHerds, rec: Dictionary, a: WildlifeHerds.Animal, went: Dictionary) -> void:
	if not went.has(a.herd):
		went[a.herd] = a.flee_to
		return
	var k := float((rec["kin"] as Dictionary).keys().find(a.id))
	var to: Vector2 = (went[a.herd] as Vector2) + Vector2(sin(k * 2.4), cos(k * 2.4)) * (1.6 + 0.5 * k)
	a.flee_to = to if w._place_ok(to, a.species, true) else went[a.herd]


## A hurt beast's way: prints set deep, and blood where the journey shows any.
func _bleed(lv: Node, a: WildlifeHerds.Animal) -> void:
	_step("wound:%d" % a.id, a, "blood" if gore(lv) != "off" else "print", float(doc()["tracks"]["wound_step_m"]))


static func gore(lv: Node) -> String:
	var ps: Variant = lv.get(&"prefs_store")
	return String((ps as ClientPrefsStore).get_pref(ValleyPlaces._slot(lv), "gameplay.gore")) if ps is ClientPrefsStore else "low"


func _step(tag: String, a: WildlifeHerds.Animal, kind: String, every: float) -> void:
	var last: Vector2 = _paths.get(a.id, Vector2.INF)
	if last.is_finite() and last.distance_to(a.pos) < every:
		return
	if last.is_finite() and last.distance_to(a.pos) < 12.0:          # at the run it covers more than a stride a look
		var n := maxi(1, int(last.distance_to(a.pos) / every))
		for i in range(1, n + 1):
			tracks.add(tag, kind, last.lerp(a.pos, float(i) / float(n)), a.yaw)
	else:
		tracks.add(tag, kind, a.pos, a.yaw)
	_paths[a.id] = a.pos


## What has fallen since the last look: one fewer in its ground. The store keeps what lies there.
func _fallen(lv: Node, land: ValleyLand, st: WildPlacesStore) -> void:
	var lies: Array = []
	var ids := land.hunt.carcasses.keys()
	ids.sort()
	for cid: int in ids:
		var c: Dictionary = land.hunt.carcasses[cid]
		var p: Vector3 = c["pos"]
		if _seen.has(cid):
			lies.append(_lie(cid, c))
			continue
		_seen[cid] = true
		if cid >= FIRST_ID and land.shared.has("culled"):      # this number is a herd's of today, not a beast's for good
			(land.shared["culled"] as Dictionary).erase(str(cid))
		for id: String in herds:
			if (herds[id]["kin"] as Dictionary).has(cid):
				_taken(lv, id)
				if ValleyHuntingLaw.of(lv) != null:
					c["kept"] = ValleyHuntingLaw.kept(id)
					ValleyHuntingLaw.of(lv).on_fallen(lv, ValleyPlaces._slot(lv), id, p)      # cloud WE: whose deer it was
		lies.append(_lie(cid, c))
	st.lies = lies


## What the store keeps of one that lies there. `kept` (cloud WE): it was somebody's own, and that deed is done: dressing it is no second one.
static func _lie(cid: int, c: Dictionary) -> Dictionary:
	var p: Vector3 = c["pos"]
	var out := {"id": cid, "species": String(c["species"]), "x": snappedf(p.x, 0.01), "z": snappedf(p.z, 0.01), "yaw": snappedf(float(c["yaw"]), 0.01), "at": int(c["at"])}
	if bool(c.get("kept", false)):
		out["kept"] = 1
	return out


func _taken(lv: Node, id: String) -> void:
	var ns := pl.nest_state(lv, id)
	if pl.wn.take(id, ns, 1) == 0:
		return
	var day := ValleyPlaces.today(lv)
	var hunts: Dictionary = pl.store(lv).slot(ValleyPlaces._slot(lv))["hunts"]
	var hd: Array = hunts.get(id, [-1, 0])
	hunts[id] = [day, (int(hd[1]) if int(hd[0]) == day else 0) + 1]
	if float(ns.get("n", 0.0)) <= pl.wn.floor_of(id) + 1.0:
		pl._rumour(lv, "wild_ground:%s:thin:%d" % [id, day], WildPlaces.fill(String(pl.wn.words().get("hunted_rumour", "")), pl._nwords(id)["vars"]))


## The three red stags of the hollow are ValleyCombatEncounters' (they take a blow as well as an arrow). Here they smell
## the wind like any deer, and one that falls lies there to be dressed and is one fewer in its ground.
func _stags(lv: Node, land: ValleyLand, me: Vector2, wind: Dictionary, step: float) -> void:
	var rule: Dictionary = doc()["stags"]
	var ce: Object = lv.get(&"combat_encounters")
	var rows: Variant = ce.get(&"_stags") if ce != null and is_instance_valid(ce) else null
	if not (rows is Array) or not pl.wn.by_id.has(String(rule["ground"])):
		return
	for s: Dictionary in rows:
		var sid := String(s["id"])
		var p := Vector2((s["pos"] as Vector3).x, (s["pos"] as Vector3).z)
		if bool(s["alive"]):
			_stag_down.erase(sid)
			if bool(s["fleeing"]) or not WildScent.smells(doc()["scent"], float(doc()["nose_m"][String(rule["as"])]), me, p, wind):
				_whiff.erase(sid)
				continue
			_whiff[sid] = float(_whiff.get(sid, 0.0)) + step
			if float(_whiff[sid]) >= float(doc()["scent"]["doubt_s"]):
				s["fleeing"] = true
				s["flee_timer"] = 6.5
				s["flee_dir"] = Vector3(p.x - me.x, 0.0, p.y - me.y).normalized()
				frights["smelled"] = int(frights["smelled"]) + 1
				_say(lv, "smelled", {}, 45.0)
			continue
		var cid := -1 - (rule["ids"] as Array).find(sid)
		if not _stag_down.has(sid):
			_stag_down[sid] = cid
			if not land.hunt.carcasses.has(cid) and float(s.get("corpse_t", -1.0)) > 0.0:
				land.hunt.lay(cid, String(rule["as"]), s["pos"], float(s["yaw"]), land.now_minutes(), false)
				_seen[cid] = true
				_taken(lv, String(rule["ground"]))
		elif float(s.get("corpse_t", -1.0)) <= 0.0:
			land.hunt.show_body(cid)                    # the encounter has taken its own body away; the carcass still lies


# ------------------------------------------------------------------ reading the ground

## E at a hunting ground: the prints read, in one or two short lines; then it is up to his feet and his bow.
func read_sign(lv: Node, id: String) -> Dictionary:
	var land := ValleyLand.of(lv)
	var w := land.hunt.herds() if land.hunt != null else null
	var out := {"ok": true, "choice": "track", "id": id, "taken": 0, "goods": [], "close": true, "count": 0}
	var vars: Dictionary = (pl._nwords(id)["vars"] as Dictionary).duplicate()
	(pl.store(lv).slot(ValleyPlaces._slot(lv))["tracked"] as Dictionary)[id] = ValleyPlaces.today(lv)
	var actor := lv.get(&"player_actor") as Node3D
	var ms := members(w, id) if w != null else ([] as Array[WildlifeHerds.Animal])
	if ms.is_empty():
		out["text"] = WildPlaces.fill(word("sign_cold" if about(lv, id) == 0 else "sign_gone"), vars)
	else:
		var to := where(w, id)
		var me := Vector2(actor.global_position.x, actor.global_position.z)
		var at := pl.pos_of(lv, id)
		lead(id, Vector2(at.x, at.z), to)
		vars["count"] = number(ms.size())
		vars["Count"] = WildPlaces.cap(number(ms.size()))
		vars["beasts"] = String(vars["beast"]) if ms.size() == 1 else String(vars["beasts"])
		vars["dir"] = pl._dir_word(actor.global_position, Vector3(to.x, 0.0, to.y))
		out["count"] = ms.size()
		out["to"] = to
		out["text"] = WildPlaces.fill(word("sign_near" if me.distance_to(to) < 25.0 else "sign"), vars)
		out["wind"] = wind_line(lv, me, to)
	_tell(lv, String(out["text"]))
	if String(out.get("wind", "")) != "":
		_tell(lv, String(out["wind"]))
	return out


func wind_line(lv: Node, me: Vector2, to: Vector2) -> String:
	var wind := WildScent.wind_of(_weather(lv))
	var from: Vector2 = -(wind["to"] as Vector2)
	return WildPlaces.fill(word("wind_" + WildScent.stance(doc()["scent"], me, to, wind)), {"from": pl._dir_word(Vector3.ZERO, Vector3(from.x, 0.0, from.y))})


# ------------------------------------------------------------------ one way in

## The ground to send a hunter to from `from`: deer before boar before rabbits, the nearest that has any to spare.
func best_ground(lv: Node, from: Vector3) -> String:
	for body: String in doc()["ask_order"]:
		var best := ""
		var bd := INF
		for n: Dictionary in pl.nest_list:
			var id := String(n["id"])
			if body_of(id) != body or about(lv, id) == 0:
				continue
			var d := (n["pos"] as Vector3).distance_to(from)
			if d < bd:
				bd = d
				best = id
		if best != "" and bd < 600.0:
			return best
	return ""


## Where the game stands, as the warden, the spoor post or the blind (`by`) tells it; the ground goes on his map.
func tell_where(lv: Node, by: String) -> Dictionary:
	pl.ensure_plan(lv)
	pl.live_to_today(lv)
	var actor := lv.get(&"player_actor") as Node3D
	var from := actor.global_position if actor != null else Vector3.ZERO
	var id := best_ground(lv, from)
	if id == "":
		return {"ok": true, "id": "", "line": word("none_" + by)}
	pl.discover(lv, id, true)
	var at := pl.pos_of(lv, id)
	var vars: Dictionary = (pl._nwords(id)["vars"] as Dictionary).duplicate()
	vars["Beasts"] = WildPlaces.cap(String(vars["beasts"]))
	vars["paces"] = maxi(20, roundi(Vector2(at.x - from.x, at.z - from.z).length() / 0.75 / 20.0) * 20)
	vars["dir"] = pl._dir_word(from, at)
	return {"ok": true, "id": id, "line": WildPlaces.fill(word(by), vars)}


## The spoor post's and the blind's interact key (ValleyEconomyBinding.open_rehost). True when it was used.
static func led(lv: Node, prop_id: String) -> bool:
	var h := of(lv) if LED.has(prop_id) else null
	if h == null:
		return false
	h._tell(lv, String(h.tell_where(lv, String(LED[prop_id]))["line"]))
	return true


## The warden's card (lane N's ValleyLand): the choice, and its answer with how the bow in his pack is used.
static func ask_row() -> Dictionary:
	return {"id": ASK, "text": word("ask"), "enabled": true, "hint": word("ask_hint")}


static func ask(land: ValleyLand, slot: int) -> Dictionary:
	var h := of(land.host)
	if h == null:
		return {"ok": false, "line": ""}
	var r := h.tell_where(land.host, "warden")
	r["line"] = (String(r["line"]) + " " + bow_words(land, slot)).strip_edges()
	return r


static func bow_words(land: ValleyLand, slot: int) -> String:
	var it := land.string_bow(slot)
	var g := PlayerGear.of(land._session(), slot) if it != null else null
	if g == null:
		return ""
	var c := g.quick_cell_of(it.item_id)
	return WildPlaces.fill(word("bow" if c > 0 else "bow_pack"), {"key": c})


# ------------------------------------------------------------------ one buyer

## What of the pack the woods gave: [{id, count, cp}], the hides and game this buyer takes.
static func game_goods(land: ValleyLand, slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var led := land._ledger()
	if led == null or not led.is_slot_active(slot):
		return out
	var b: Dictionary = doc()["buyer"]
	for row: Dictionary in led.goods_rows(slot):
		var id := String(row["id"])
		var def: Dictionary = led.data.loot_items.get(id, {})
		var cp := int((b["prices_cp"] as Dictionary).get(id, 0))
		if cp == 0 and String(def.get("material", "")) in (b["materials"] as Array):
			cp = maxi(1, roundi(float(def.get("value", 1.0)) * float(b["value_cp"])))
		if cp > 0 and int(row["count"]) > 0 and not bool(row.get("stolen", false)):
			out.append({"id": id, "count": int(row["count"]), "cp": cp})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return String(x["id"]) < String(y["id"]))
	return out


## The pieces he has taken lately: half forgotten every day.
static func _lately(st: WildPlacesStore, day: int) -> float:
	return float(st.hides.get("n", 0)) * pow(0.5, float(maxi(0, day - int(st.hides.get("day", day)))))


## {n, cp}: what the whole lot fetches today, each piece a little less than the one before it (pure).
static func worth(goods: Array[Dictionary], lately: float) -> Dictionary:
	var b: Dictionary = doc()["buyer"]
	var n := 0
	var cp := 0.0
	for g: Dictionary in goods:
		for _i in int(g["count"]):
			cp += float(g["cp"]) * (1.0 - minf(float(b["fall_most"]), float(b["fall_per_sale"]) * (lately + float(n))))
			n += 1
	return {"n": n, "cp": int(floor(cp))}


static func buyer_row(land: ValleyLand, slot: int) -> Dictionary:
	var h := of(land.host)
	var goods := game_goods(land, slot)
	if h == null or goods.is_empty():
		return {}
	var w := worth(goods, _lately(h.pl.store(land.host), ValleyPlaces.today(land.host)))
	return {"id": SELL, "text": WildPlaces.fill(word("sell"), w), "enabled": int(w["cp"]) > 0, "hint": ""}


static func sell(land: ValleyLand, slot: int) -> Dictionary:
	var h := of(land.host)
	var goods := game_goods(land, slot)
	if h == null or goods.is_empty():
		return {"ok": false, "line": word("sell_none")}
	var st := h.pl.store(land.host)
	var day := ValleyPlaces.today(land.host)
	var late := _lately(st, day)
	var w := worth(goods, late)
	var s := land._session()
	if int(s.surfaces.market.get(PURSE, 0)) < int(w["cp"]):
		return {"ok": false, "line": ValleyLand.line("buyer_broke")}
	for g: Dictionary in goods:
		land._ledger().take_goods(slot, String(g["id"]), int(g["count"]), "", 0)
	s.surfaces.market[PURSE] = int(s.surfaces.market[PURSE]) - int(w["cp"])
	s.surfaces.credit_coin(slot, int(w["cp"]))
	land._reconcile(slot)
	st.hides = {"day": day, "n": roundi(late) + int(w["n"])}
	return {"ok": true, "qty": int(w["n"]), "paid": int(w["cp"]), "line": WildPlaces.fill(word("sold"), {"cp": w["cp"], "n": VoiceWords.count(int(w["n"]), "piece")})}


## The hide that comes off a dressed beast, into the pack (ValleyHunt.dress).
static func give_hide(lv: Node, n: int) -> void:
	var h := of(lv)
	if h != null and n > 0:
		h.pl.give(lv, [{"id": "beast_hide", "count": n}])


# ------------------------------------------------------------------ words

func _tell(lv: Node, text: String) -> void:
	last_line = text
	pl._toast(lv, text)


func _say(lv: Node, key: String, vars: Dictionary, every_s: float) -> void:
	var now := Time.get_ticks_msec()
	if last_said.has(key) and now - int(last_said[key]) < int(every_s * 1000.0):
		return
	last_said[key] = now
	_tell(lv, WildPlaces.fill(word(key), vars))
