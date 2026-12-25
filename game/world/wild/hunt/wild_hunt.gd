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
	var zzt := Time.get_ticks_usec()
	pl = p_pl


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		var d: Variant = DataRoot.load_json(DATA_REL)
		_doc = d if d is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd doc:54")
	return _doc


static func of(lv: Node) -> WildHunt:
	var zzt := Time.get_ticks_usec()
	var life := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd of:59")
	var p: Variant = life.provider("places") if life != null else null
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd of:60")
	return (p as ValleyPlaces).hunt if p is ValleyPlaces else null


static func word(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


static func number(n: int) -> String:
	var zzt := Time.get_ticks_usec()
	var w: Array = (doc().get("words", {}) as Dictionary).get("numbers", [])
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd number:69")
	return String(w[n]) if n >= 0 and n < w.size() else str(n)


## The living body a ground's beast has ("" = none: that ground is still hunted by its card).
func body_of(id: String) -> String:
	var zzt := Time.get_ticks_usec()
	var r := pl.wn.rec(id)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd body_of:75")
	return String((doc()["bodies"] as Dictionary).get(String(r.get("animal", "")), "")) if String(r.get("kind", "")) == "ground" else ""


## How many beasts of the ground can be met today: those over its hidden pairs, as many as a herd is.
func about(lv: Node, id: String) -> int:
	var zzt := Time.get_ticks_usec()
	var ns := pl.nest_state(lv, id)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd about:81")
	return clampi(int(floor(float(ns.get("n", 0.0)) - pl.wn.floor_of(id))), 0, int((doc()["herds"][body_of(id)] as Dictionary)["max"]))


# ------------------------------------------------------------------ the frame

func tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_acc += dt
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tick:88")
	if _acc < TICK_S:
		return
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tick:90")
	var step := _acc
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tick:91")
	_acc = 0.0
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tick:92")
	var land := ValleyLand.of(lv)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tick:93")
	var actor := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tick:94")
	var st := pl.store(lv)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tick:95")
	if land == null or land.hunt == null or st == null or actor == null or not is_instance_valid(actor) or bool(lv.get(&"_in_dungeon")):
		return
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tick:97")
	var w := land.hunt.herds()
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tick:98")
	if w == null:
		return
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tick:100")
	if w != _wildlife or st.gen != _gen:             # another country, or a load: what is on the ground is the save's
		_begin(lv, land, st, w)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tick:102")
	var me := Vector2(actor.global_position.x, actor.global_position.z)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tick:103")
	for n: Dictionary in pl.nest_list:
		if body_of(String(n["id"])) != "":
			_keep_herd(lv, w, n, me)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tick:106")
	_fallen(lv, land, st)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tick:107")
	var wind := WildScent.wind_of(_weather(lv))
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tick:108")
	_watch(lv, land, w, me, wind, step)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tick:109")
	_stags(lv, land, me, wind, step)


func _weather(lv: Node) -> Object:
	var zzt := Time.get_ticks_usec()
	var s := ValleyPlaces._session(lv)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _weather:114")
	return s.get(&"weather_sim") as Object if s != null else null


func _begin(lv: Node, land: ValleyLand, st: WildPlacesStore, w: WildlifeHerds) -> void:
	var zzt := Time.get_ticks_usec()
	for id: String in herds:
		w.remove_herd(int(herds[id]["herd"]))
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _begin:120")
	for cid: int in land.hunt.carcasses.keys():
		land.hunt._clear_away(cid)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _begin:122")
	_wildlife = w
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _begin:123")
	_gen = st.gen
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _begin:124")
	for d: Dictionary in [herds, _whiff, _paths, _seen, _stag_down, last_said]:
		d.clear()
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _begin:126")
	if tracks == null or not is_instance_valid(tracks):
		tracks = WildTracks.new()
		tracks.name = "WildTracks"
		lv.add_child(tracks)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _begin:130")
	tracks.clear()
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _begin:131")
	tracks.cap = int(doc()["tracks"]["cap"])
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _begin:132")
	tracks.ground = Callable(land.world, &"ground_y_at")
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _begin:133")
	tracks.visuals = StandIns.shown()
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _begin:134")
	for l: Dictionary in st.lies:
		var x := float(l["x"])
		var z := float(l["z"])
		land.hunt.lay(int(l["id"]), String(l["species"]), Vector3(x, float(land.world.ground_y_at(x, z)), z), float(l["yaw"]), int(l["at"]))
		_seen[int(l["id"])] = true


# ------------------------------------------------------------------ the ground's herd

func members(w: WildlifeHerds, id: String) -> Array[WildlifeHerds.Animal]:
	var zzt := Time.get_ticks_usec()
	var out: Array[WildlifeHerds.Animal] = []
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd members:145")
	if herds.has(id):
		for a: WildlifeHerds.Animal in w.animals:
			if a.herd == int(herds[id]["herd"]):
				out.append(a)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd members:149")
	return out


## Where they are now (the middle of them), or INF.
func where(w: WildlifeHerds, id: String) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var sum := Vector2.ZERO
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd where:155")
	var ms := members(w, id)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd where:156")
	for a in ms:
		sum += a.pos
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd where:158")
	return sum / float(ms.size()) if not ms.is_empty() else Vector2.INF


func _keep_herd(lv: Node, w: WildlifeHerds, n: Dictionary, me: Vector2) -> void:
	var zzt := Time.get_ticks_usec()
	var id := String(n["id"])
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _keep_herd:163")
	var at := Vector2((n["pos"] as Vector3).x, (n["pos"] as Vector3).z)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _keep_herd:164")
	var off := me.distance_to(at)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _keep_herd:165")
	var day := ValleyPlaces.today(lv)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _keep_herd:166")
	if herds.has(id):
		var here := where(w, id)
		var from_them := me.distance_to(here) if here.is_finite() else INF
		if (off > AWAY_M and from_them > AWAY_M * 0.5) or (int(herds[id]["day"]) != day and minf(off, from_them) > 90.0):
			w.remove_herd(int(herds[id]["herd"]))
			tracks.drop(id)
			herds.erase(id)
		return
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _keep_herd:174")
	if off > NEAR_M:
		return
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _keep_herd:176")
	var count := about(lv, id)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _keep_herd:177")
	if count > 0:
		_set_down(lv, w, id, at, me, count, day)


func _set_down(lv: Node, w: WildlifeHerds, id: String, at: Vector2, me: Vector2, count: int, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var body := body_of(id)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _set_down:183")
	var spot := _pick_spot(lv, w, id, body, at, me, day)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _set_down:184")
	if not spot.is_finite():
		return
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _set_down:186")
	var herd := w.add_crossing(body, count, spot + (spot - at).normalized() * -2.0, spot, 1.0)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _set_down:187")
	if herd < 0:
		return
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _set_down:189")
	var kin := {}
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _set_down:190")
	for a: WildlifeHerds.Animal in w.animals:
		if a.herd == herd:
			kin[a.id] = true
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _set_down:193")
	herds[id] = {"herd": herd, "day": day, "kin": kin, "was": {}, "spot": spot}
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _set_down:194")
	lead(id, at, spot)


## The prints from the ground's post to where they are.
func lead(id: String, at: Vector2, to: Vector2) -> void:
	var zzt := Time.get_ticks_usec()
	tracks.drop(id)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd lead:200")
	var way := (to - at).normalized()
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd lead:201")
	tracks.trail(id, at + way * 2.0, to - way * 4.0, float(doc()["tracks"]["step_m"]))


## Today's place for them: open ground for that beast, `from_m` off the post, out of the player's sight and ears, and by
## choice beyond the post as one comes from the nearest town (on the near side he walked into them, or his scent did, on his
## way to the prints) and with no river, road or town between. The same on every load of the same day.
func _pick_spot(lv: Node, w: WildlifeHerds, id: String, body: String, at: Vector2, me: Vector2, day: int) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var h: Dictionary = doc()["herds"][body]
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _pick_spot:209")
	var key := RealmRng.hash_string("hunt|" + id) & 0x7FFFFFFF
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _pick_spot:210")
	var best := Vector2.INF
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _pick_spot:211")
	var best_s := INF
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _pick_spot:212")
	var home := Vector2.ZERO                         # the valley's own town; the country's others are in the herds' list
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _pick_spot:213")
	for t: Dictionary in w.towns:
		if (t["c"] as Vector2).distance_to(at) < home.distance_to(at):
			home = t["c"]
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _pick_spot:216")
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
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _pick_spot:231")
	return best


# ------------------------------------------------------------------ ears, nose, wounds

func _armed(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	return lv.has_method(&"_active_archetype") and String(lv.call(&"_active_archetype")) == "recurve_bow"


func _watch(lv: Node, land: ValleyLand, w: WildlifeHerds, me: Vector2, wind: Dictionary, step: float) -> void:
	var zzt := Time.get_ticks_usec()
	var ours := {}
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _watch:242")
	for id: String in herds:
		ours[int(herds[id]["herd"])] = id
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _watch:244")
	var armed := _armed(lv)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _watch:245")
	var re: Dictionary = w._doc.get("reactions", {})
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _watch:246")
	var gait := WildlifeHerds.gait_of(lv.get(&"player_actor") as Object)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _watch:247")
	var ours_go := {}                                # herd -> where it runs to, decided in this look
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _watch:248")
	var off := {}                                    # herds that bolt for his scent now
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _watch:249")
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
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _watch:289")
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
	var zzt := Time.get_ticks_usec()
	if not went.has(a.herd):
		went[a.herd] = a.flee_to
		return
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _together:305")
	var k := float((rec["kin"] as Dictionary).keys().find(a.id))
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _together:306")
	var to: Vector2 = (went[a.herd] as Vector2) + Vector2(sin(k * 2.4), cos(k * 2.4)) * (1.6 + 0.5 * k)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _together:307")
	a.flee_to = to if w._place_ok(to, a.species, true) else went[a.herd]


## A hurt beast's way: prints set deep, and blood where the journey shows any.
func _bleed(lv: Node, a: WildlifeHerds.Animal) -> void:
	var zzt := Time.get_ticks_usec()
	_step("wound:%d" % a.id, a, "blood" if gore(lv) != "off" else "print", float(doc()["tracks"]["wound_step_m"]))


static func gore(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var ps: Variant = lv.get(&"prefs_store")
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd gore:317")
	return String((ps as ClientPrefsStore).get_pref(ValleyPlaces._slot(lv), "gameplay.gore")) if ps is ClientPrefsStore else "low"


func _step(tag: String, a: WildlifeHerds.Animal, kind: String, every: float) -> void:
	var zzt := Time.get_ticks_usec()
	var last: Vector2 = _paths.get(a.id, Vector2.INF)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _step:322")
	if last.is_finite() and last.distance_to(a.pos) < every:
		return
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _step:324")
	if last.is_finite() and last.distance_to(a.pos) < 12.0:          # at the run it covers more than a stride a look
		var n := maxi(1, int(last.distance_to(a.pos) / every))
		for i in range(1, n + 1):
			tracks.add(tag, kind, last.lerp(a.pos, float(i) / float(n)), a.yaw)
	else:
		tracks.add(tag, kind, a.pos, a.yaw)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _step:330")
	_paths[a.id] = a.pos


## What has fallen since the last look: one fewer in its ground. The store keeps what lies there.
func _fallen(lv: Node, land: ValleyLand, st: WildPlacesStore) -> void:
	var zzt := Time.get_ticks_usec()
	var lies: Array = []
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _fallen:336")
	var ids := land.hunt.carcasses.keys()
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _fallen:337")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _fallen:338")
	for cid: int in ids:
		var c: Dictionary = land.hunt.carcasses[cid]
		var p: Vector3 = c["pos"]
		lies.append({"id": cid, "species": String(c["species"]), "x": snappedf(p.x, 0.01), "z": snappedf(p.z, 0.01), "yaw": snappedf(float(c["yaw"]), 0.01), "at": int(c["at"])})
		if _seen.has(cid):
			continue
		_seen[cid] = true
		if cid >= FIRST_ID and land.shared.has("culled"):      # this number is a herd's of today, not a beast's for good
			(land.shared["culled"] as Dictionary).erase(str(cid))
		for id: String in herds:
			if (herds[id]["kin"] as Dictionary).has(cid):
				_taken(lv, id)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _fallen:350")
	st.lies = lies


func _taken(lv: Node, id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var ns := pl.nest_state(lv, id)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _taken:355")
	if pl.wn.take(id, ns, 1) == 0:
		return
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _taken:357")
	var day := ValleyPlaces.today(lv)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _taken:358")
	var hunts: Dictionary = pl.store(lv).slot(ValleyPlaces._slot(lv))["hunts"]
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _taken:359")
	var hd: Array = hunts.get(id, [-1, 0])
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _taken:360")
	hunts[id] = [day, (int(hd[1]) if int(hd[0]) == day else 0) + 1]
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _taken:361")
	if float(ns.get("n", 0.0)) <= pl.wn.floor_of(id) + 1.0:
		pl._rumour(lv, "wild_ground:%s:thin:%d" % [id, day], WildPlaces.fill(String(pl.wn.words().get("hunted_rumour", "")), pl._nwords(id)["vars"]))


## The three red stags of the hollow are ValleyCombatEncounters' (they take a blow as well as an arrow). Here they smell
## the wind like any deer, and one that falls lies there to be dressed and is one fewer in its ground.
func _stags(lv: Node, land: ValleyLand, me: Vector2, wind: Dictionary, step: float) -> void:
	var zzt := Time.get_ticks_usec()
	var rule: Dictionary = doc()["stags"]
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _stags:369")
	var ce: Object = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _stags:370")
	var rows: Variant = ce.get(&"_stags") if ce != null and is_instance_valid(ce) else null
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _stags:371")
	if not (rows is Array) or not pl.wn.by_id.has(String(rule["ground"])):
		return
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _stags:373")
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
	var zzt := Time.get_ticks_usec()
	var land := ValleyLand.of(lv)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd read_sign:405")
	var w := land.hunt.herds() if land.hunt != null else null
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd read_sign:406")
	var out := {"ok": true, "choice": "track", "id": id, "taken": 0, "goods": [], "close": true, "count": 0}
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd read_sign:407")
	var vars: Dictionary = (pl._nwords(id)["vars"] as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd read_sign:408")
	(pl.store(lv).slot(ValleyPlaces._slot(lv))["tracked"] as Dictionary)[id] = ValleyPlaces.today(lv)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd read_sign:409")
	var actor := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd read_sign:410")
	var ms := members(w, id) if w != null else ([] as Array[WildlifeHerds.Animal])
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd read_sign:411")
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
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd read_sign:426")
	_tell(lv, String(out["text"]))
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd read_sign:427")
	if String(out.get("wind", "")) != "":
		_tell(lv, String(out["wind"]))
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd read_sign:429")
	return out


func wind_line(lv: Node, me: Vector2, to: Vector2) -> String:
	var zzt := Time.get_ticks_usec()
	var wind := WildScent.wind_of(_weather(lv))
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd wind_line:434")
	var from: Vector2 = -(wind["to"] as Vector2)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd wind_line:435")
	return WildPlaces.fill(word("wind_" + WildScent.stance(doc()["scent"], me, to, wind)), {"from": pl._dir_word(Vector3.ZERO, Vector3(from.x, 0.0, from.y))})


# ------------------------------------------------------------------ one way in

## The ground to send a hunter to from `from`: deer before boar before rabbits, the nearest that has any to spare.
func best_ground(lv: Node, from: Vector3) -> String:
	var zzt := Time.get_ticks_usec()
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
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd best_ground:455")
	return ""


## Where the game stands, as the warden, the spoor post or the blind (`by`) tells it; the ground goes on his map.
func tell_where(lv: Node, by: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	pl.ensure_plan(lv)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tell_where:461")
	pl.live_to_today(lv)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tell_where:462")
	var actor := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tell_where:463")
	var from := actor.global_position if actor != null else Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tell_where:464")
	var id := best_ground(lv, from)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tell_where:465")
	if id == "":
		return {"ok": true, "id": "", "line": word("none_" + by)}
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tell_where:467")
	pl.discover(lv, id, true)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tell_where:468")
	var at := pl.pos_of(lv, id)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tell_where:469")
	var vars: Dictionary = (pl._nwords(id)["vars"] as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tell_where:470")
	vars["Beasts"] = WildPlaces.cap(String(vars["beasts"]))
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tell_where:471")
	vars["paces"] = maxi(20, roundi(Vector2(at.x - from.x, at.z - from.z).length() / 0.75 / 20.0) * 20)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tell_where:472")
	vars["dir"] = pl._dir_word(from, at)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd tell_where:473")
	return {"ok": true, "id": id, "line": WildPlaces.fill(word(by), vars)}


## The spoor post's and the blind's interact key (ValleyEconomyBinding.open_rehost). True when it was used.
static func led(lv: Node, prop_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var h := of(lv) if LED.has(prop_id) else null
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd led:479")
	if h == null:
		return false
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd led:481")
	h._tell(lv, String(h.tell_where(lv, String(LED[prop_id]))["line"]))
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd led:482")
	return true


## The warden's card (lane N's ValleyLand): the choice, and its answer with how the bow in his pack is used.
static func ask_row() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"id": ASK, "text": word("ask"), "enabled": true, "hint": word("ask_hint")}


static func ask(land: ValleyLand, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h := of(land.host)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd ask:492")
	if h == null:
		return {"ok": false, "line": ""}
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd ask:494")
	var r := h.tell_where(land.host, "warden")
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd ask:495")
	r["line"] = (String(r["line"]) + " " + bow_words(land, slot)).strip_edges()
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd ask:496")
	return r


static func bow_words(land: ValleyLand, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var it := land.string_bow(slot)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd bow_words:501")
	var g := PlayerGear.of(land._session(), slot) if it != null else null
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd bow_words:502")
	if g == null:
		return ""
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd bow_words:504")
	var c := g.quick_cell_of(it.item_id)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd bow_words:505")
	return WildPlaces.fill(word("bow" if c > 0 else "bow_pack"), {"key": c})


# ------------------------------------------------------------------ one buyer

## What of the pack the woods gave: [{id, count, cp}], the hides and game this buyer takes.
static func game_goods(land: ValleyLand, slot: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd game_goods:513")
	var led := land._ledger()
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd game_goods:514")
	if led == null or not led.is_slot_active(slot):
		return out
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd game_goods:516")
	var b: Dictionary = doc()["buyer"]
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd game_goods:517")
	for row: Dictionary in led.goods_rows(slot):
		var id := String(row["id"])
		var def: Dictionary = led.data.loot_items.get(id, {})
		var cp := int((b["prices_cp"] as Dictionary).get(id, 0))
		if cp == 0 and String(def.get("material", "")) in (b["materials"] as Array):
			cp = maxi(1, roundi(float(def.get("value", 1.0)) * float(b["value_cp"])))
		if cp > 0 and int(row["count"]) > 0 and not bool(row.get("stolen", false)):
			out.append({"id": id, "count": int(row["count"]), "cp": cp})
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd game_goods:525")
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return String(x["id"]) < String(y["id"]))
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd game_goods:526")
	return out


## The pieces he has taken lately: half forgotten every day.
static func _lately(st: WildPlacesStore, day: int) -> float:
	var zzt := Time.get_ticks_usec()
	return float(st.hides.get("n", 0)) * pow(0.5, float(maxi(0, day - int(st.hides.get("day", day)))))


## {n, cp}: what the whole lot fetches today, each piece a little less than the one before it (pure).
static func worth(goods: Array[Dictionary], lately: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var b: Dictionary = doc()["buyer"]
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd worth:537")
	var n := 0
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd worth:538")
	var cp := 0.0
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd worth:539")
	for g: Dictionary in goods:
		for _i in int(g["count"]):
			cp += float(g["cp"]) * (1.0 - minf(float(b["fall_most"]), float(b["fall_per_sale"]) * (lately + float(n))))
			n += 1
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd worth:543")
	return {"n": n, "cp": int(floor(cp))}


static func buyer_row(land: ValleyLand, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h := of(land.host)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd buyer_row:548")
	var goods := game_goods(land, slot)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd buyer_row:549")
	if h == null or goods.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd buyer_row:551")
	var w := worth(goods, _lately(h.pl.store(land.host), ValleyPlaces.today(land.host)))
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd buyer_row:552")
	return {"id": SELL, "text": WildPlaces.fill(word("sell"), w), "enabled": int(w["cp"]) > 0, "hint": ""}


static func sell(land: ValleyLand, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h := of(land.host)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd sell:557")
	var goods := game_goods(land, slot)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd sell:558")
	if h == null or goods.is_empty():
		return {"ok": false, "line": word("sell_none")}
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd sell:560")
	var st := h.pl.store(land.host)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd sell:561")
	var day := ValleyPlaces.today(land.host)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd sell:562")
	var late := _lately(st, day)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd sell:563")
	var w := worth(goods, late)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd sell:564")
	var s := land._session()
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd sell:565")
	if int(s.surfaces.market.get(PURSE, 0)) < int(w["cp"]):
		return {"ok": false, "line": ValleyLand.line("buyer_broke")}
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd sell:567")
	for g: Dictionary in goods:
		land._ledger().take_goods(slot, String(g["id"]), int(g["count"]), "", 0)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd sell:569")
	s.surfaces.market[PURSE] = int(s.surfaces.market[PURSE]) - int(w["cp"])
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd sell:570")
	s.surfaces.credit_coin(slot, int(w["cp"]))
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd sell:571")
	land._reconcile(slot)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd sell:572")
	st.hides = {"day": day, "n": roundi(late) + int(w["n"])}
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd sell:573")
	return {"ok": true, "qty": int(w["n"]), "paid": int(w["cp"]), "line": WildPlaces.fill(word("sold"), {"cp": w["cp"], "n": VoiceWords.count(int(w["n"]), "piece")})}


## The hide that comes off a dressed beast, into the pack (ValleyHunt.dress).
static func give_hide(lv: Node, n: int) -> void:
	var zzt := Time.get_ticks_usec()
	var h := of(lv)
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd give_hide:579")
	if h != null and n > 0:
		h.pl.give(lv, [{"id": "beast_hide", "count": n}])


# ------------------------------------------------------------------ words

func _tell(lv: Node, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	last_line = text
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _tell:587")
	pl._toast(lv, text)


func _say(lv: Node, key: String, vars: Dictionary, every_s: float) -> void:
	var zzt := Time.get_ticks_usec()
	var now := Time.get_ticks_msec()
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _say:592")
	if last_said.has(key) and now - int(last_said[key]) < int(every_s * 1000.0):
		return
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _say:594")
	last_said[key] = now
	zzt = LoadTrace.zz(zzt, "wild_hunt.gd _say:595")
	_tell(lv, WildPlaces.fill(word(key), vars))
