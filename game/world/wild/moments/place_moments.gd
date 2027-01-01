class_name PlaceMoments
extends RefCounted
## The moments of the places (docs/cloud/y/MOMENTS.md): something to do in the world at the thing itself, one of its own for each kind that
## has a file in data/surfacing/moments/. ValleyPlaces owns it, asks it for the key's spots (`candidates`), and lets it `tick` every frame.
## A PlaceMoment lives while he is within LIVE_M of its place and the place's body stands; at most LIVE_MOST at once. What it keeps is whole
## numbers in the place's shared state (WildPlacesStore, "mo_..."), so there is no save section of its own.
##
## Three tales that belong to every land, and a people's own (docs/cloud/y/TWICE.md): the first place of a kind he comes to in a people's land
## tells that people's tale where the kind has one; every other place tells whichever of the three he has met least in this country, and which
## of them comes first is the journey's own. What a place tells is written down there (mo_tale): 0 to 2, or OWN and the people's number.

const DIR := "surfacing/moments/"
const Green := preload("res://world/pois/bodies/poi_green.gd")
const Marks := preload("res://world/wild/moments/moment_marks.gd")
const LIVE_M := 95.0
const DROP_MORE_M := 25.0
const LIVE_MOST := 6                     # (three were too few at home: lodge, ring and shrine had them, and the den he stood at had none)
const LOOK_S := 0.4
const REACH_M := 1.7
const TALE := "mo_tale"
const OWN := 100                         # a tale number from here on is a people's own: OWN + its place in `peoples` of _moments.json
const ENDED := "mo_end"
const TOLD := "moment_"                  # what the town speaks of: the act's name in PlaceWord, with the end's id

static var _docs: Dictionary = {}        # kind -> its file
static var _common: Dictionary = {}

var pl: ValleyPlaces = null
var live: Dictionary = {}                # place id -> PlaceMoment
var said: Array[String] = []             # the last lines told (tests)
var sounds: Array = []                   # the last cues played, [cue, place] (tests)
var wind_said: Dictionary = {}           # tests: a wind instead of the world's
var prove := false                       # tests: everything is drawn, seen or not, and what comes out empty is named in `empty`
var empty: Array[String] = []
var _acc := 0.0
var _gen := -1
var _asking: PlaceMoment = null
var _styles: Dictionary = {}
var carried: Dictionary = {}             # what he carries from one place to another: {what, from (place id), ...}; a load puts it down
var _hand: OmniLight3D = null
var beacons: Dictionary = {}             # place id -> the light over a place that ended with one


func _init(p_pl: ValleyPlaces) -> void:
	pl = p_pl


# ------------------------------------------------------------------ the files (pure)

static func kinds() -> Array[String]:
	var out: Array[String] = []
	for k: String in (common_doc().get("kinds", []) as Array):
		out.append(k)
	return out


static func common_doc() -> Dictionary:
	if _common.is_empty():
		var v: Variant = DataRoot.load_json(DIR + "_moments.json")
		_common = v if v is Dictionary else {"kinds": [], "words": {}}
	return _common


static func common(key: String) -> String:
	return String((common_doc().get("words", {}) as Dictionary).get(key, ""))


static func doc_of(kind: String) -> Dictionary:
	if not kind in kinds():
		return {}
	if not _docs.has(kind):
		var v: Variant = DataRoot.load_json(DIR + kind + ".json")
		_docs[kind] = v if v is Dictionary else {}
	return _docs[kind]


static func script_of(kind: String) -> GDScript:
	return load("res://world/wild/moments/kinds/%s.gd" % kind) as GDScript


## The end a place's number stands for: its row, with the tale's own words over the file's. {} while it is open.
static func end_of(doc: Dictionary, n: int, tale: int) -> Dictionary:
	var ends: Array = doc.get("ends", [])
	if n < 1 or n > ends.size():
		return {}
	var r: Dictionary = (ends[n - 1] as Dictionary).duplicate(true)
	r.merge((tale_of(doc, tale).get("ends", {}) as Dictionary).get(String(r["id"]), {}), true)
	return r


## The row of the tale a number stands for, {} where the file has none.
static func tale_of(doc: Dictionary, tale: int) -> Dictionary:
	if tale >= OWN:
		return (doc.get("peoples", {}) as Dictionary).get(people_of(tale), {})
	var ts: Array = doc.get("tales", [])
	return ts[posmod(tale, ts.size())] if not ts.is_empty() else {}


static func people_of(tale: int) -> String:
	var ps: Array = common_doc().get("peoples", [])
	return String(ps[tale - OWN]) if tale >= OWN and tale - OWN < ps.size() else ""


## The number of a people's own tale of this kind, -1 when it has none.
static func own_tale(doc: Dictionary, people: String) -> int:
	return OWN + (common_doc()["peoples"] as Array).find(people) if (doc.get("peoples", {}) as Dictionary).has(people) and people in common_doc().get("peoples", []) else -1


## Which of the three a tale is played as: a people's own says so (`as`), for what stands there and what is done.
static func played_as(doc: Dictionary, tale: int) -> int:
	return int(tale_of(doc, tale).get("as", 0)) if tale >= OWN else tale


## How far off a kind lives.
static func live_m(doc: Dictionary) -> float:
	return float(doc.get("live_m", LIVE_M))


## How far off what it sets down is still drawn: a ship out there is seen from further than he need be near (`seen_m`).
static func seen_m(doc: Dictionary) -> float:
	return maxf(live_m(doc), float(doc.get("seen_m", 0.0)))


## What the place's body is to know of its moment: "mo_<name>" for each of the file's `shows` that is its end, or a number that is not 0.
static func body_marks(kind: String, pst: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var doc := doc_of(kind)
	var how := String(end_of(doc, int(pst.get(ENDED, 0)), int(pst.get(TALE, 0))).get("id", ""))
	for k: String in doc.get("shows", []):
		if k == how or int(pst.get(PlaceMoment.PRE + k, 0)) != 0:
			out.append(PlaceMoment.PRE + k)
	return out


static func end_no(doc: Dictionary, how: String) -> int:
	var ends: Array = doc.get("ends", [])
	for i in ends.size():
		if String(ends[i]["id"]) == how:
			return i + 1
	return 0


## What the place's own card says of it: while it is open what people say of the place, afterwards what became of it.
static func card_line(kind: String, pst: Dictionary) -> String:
	var doc := doc_of(kind)
	if doc.is_empty():
		return ""
	var tale := int(pst.get(TALE, 0))
	var r := end_of(doc, int(pst.get(ENDED, 0)), tale)
	if not r.is_empty():
		return String(r.get("after", ""))
	return String(tale_of(doc, tale).get("said", doc.get("said", "")))


## The town's words for how it ended (PlaceWord.row asks): {heard, again}, {} when `act` is no moment's. `again` is empty: the card has `after`.
static func word_row(kind: String, act: String) -> Dictionary:
	if not act.begins_with(TOLD):
		return {}
	var doc := doc_of(kind)
	var how := act.trim_prefix(TOLD)
	var tale := int(how.get_slice("-", 1))
	var r := end_of(doc, end_no(doc, how.get_slice("-", 0)), tale)
	return {"heard": r["heard"], "again": ""} if r.has("heard") else {}


# ------------------------------------------------------------------ who is near

func tick(p_lv: Node, dt: float) -> void:
	var a := p_lv.get(&"player_actor") as Node3D
	if a == null or not is_instance_valid(a) or not is_instance_valid(pl.bodies):
		return
	var st := pl.store(p_lv)
	if st == null:
		return
	if st.gen != _gen:                                       # another state was loaded: what stood of the old one goes
		_gen = st.gen
		clear()
	_acc += dt
	var at := a.global_position
	if _acc >= LOOK_S:
		_acc = 0.0
		_look(p_lv, at)
		_tend_beacons(p_lv, at)
	for id: String in live.keys():
		var m: PlaceMoment = live[id]
		m.time += dt
		_greet(m, at)
		if not m._to_pale.is_empty():
			m._make_pale()
		m.near(dt, at)
		if not m._herds.is_empty() and pl.bodies.visuals:
			_draw_herds(m, dt, at)
	if carried.has("what"):                                  # (his kind tends it on the road: carry(pm, lv, dt))
		script_of(String(carried.get("kind", "wayshrine"))).call(&"carry", self, p_lv, dt)
	else:
		_empty_hands()


func _look(p_lv: Node, at: Vector3) -> void:
	for id: String in live.keys():
		var m: PlaceMoment = live[id]
		var r := row_of(id)
		if m.lv != p_lv or r.is_empty() or String(r["kind"]) != m.kind or not (built.has(id) or pl.bodies.is_up(id)) or PlaceMoment.flat(at, r["pos"]) > live_m(m.doc) + DROP_MORE_M:
			drop(id)
		elif absf(float(r["floor"]) - m.floor_y) > 0.05 and (built.has(id) or _is_solid(id)):         # its ground came, and it was set down anew
			_lie(m, r)
			m.again()
	if live.size() >= LIVE_MOST:
		return
	var near_ones: Array = []
	for id: String in pl.bodies.rows.keys() + built.keys():
		var r := row_of(id)
		if live.has(id) or doc_of(String(r["kind"])).is_empty():
			continue
		var d := PlaceMoment.flat(at, r["pos"])
		if d <= live_m(doc_of(String(r["kind"]))) and (_ground_is_in(p_lv, r) if built.has(id) else pl.bodies.is_settled(id) and _is_solid(id)):
			near_ones.append([d, id])
	near_ones.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))      # where many lie together, the one he stands at comes first
	if not near_ones.is_empty():                             # one a look: what it sets down is drawn in this frame
		_begin(p_lv, String(near_ones[0][1]), row_of(String(near_ones[0][1])))


## The valley's own hand-built places (its shrine, its ring of stones) have no body of the contract, and are the first he meets. `built` of
## _moments.json says of those that can carry a moment where their middle, front and things are; the others have none, and their card
## promises none. id -> a row as the bodies have them, with its own `half`, `hooks` and `rules`.
var built: Dictionary = {}


func set_built(plan: Array, world_key: int, culture_at: Callable, biome_at: Callable) -> void:
	built = {}
	var how: Dictionary = common_doc().get("built", {})
	for p: Dictionary in plan:
		if not bool(p.get("anchor", false)) or not how.has(String(p["id"])):
			continue
		var id := String(p["id"])
		var h: Dictionary = how[id]
		var at: Vector3 = p["pos"]
		var yaw := deg_to_rad(float(h["front_deg"]))
		var mid := Vector2(at.x + float(h["mid"][0]), at.z + float(h["mid"][1]))
		built[id] = {"id": id, "kind": String(p["poi"]), "pos": at, "floor": at.y, "lie": {"mid": mid, "yaw": yaw}, "seed": PoiBodyStand.seed_of(world_key, id), "row": p,
			"half": Vector2(float(h["half"][0]), float(h["half"][1])), "hooks": h.get("hooks", {}), "rules": h.get("rules", {}),
			"culture": String(culture_at.call(at.x, at.z)), "biome": String(biome_at.call(at.x, at.z))}


## The dungeons' mouths (RegionDesign.entrances) whose kind has a moment and no body of the contract: DB's piece stands there instead. They live
## as the hand-built places do: middle and room are the piece's, its front looks along its way out. They are no places of the plan and have no
## card: what people say, and afterwards what became of it, he is told as he comes up (`_greet`). `sites`: the design's, which know the half.
func set_mouths(entrances: Array, sites: Array, world_key: int, culture_at: Callable, biome_at: Callable) -> void:
	var half_of := {}
	for s: Dictionary in sites:
		if String(s.get("kind", "")) == "entrance":
			half_of[String(s["id"])] = s["half"]
	for e: Dictionary in entrances:
		var kind := String(e["poi"])
		if e.has("body") or not at_mouth(kind):
			continue
		var id := String(e["id"])
		var m: Vector2 = e["mouth"]
		var o: Vector2 = e["out"]
		var y := float(e["y"])
		var h: Vector2 = half_of.get(id, Vector2(6.5, 6.8))      # in the land's axes
		if int(e.get("rot", 0)) & 1 == 1:
			h = Vector2(h.y, h.x)
		var hooks := {"mouth": [0.0, 0.0, PoiBody.turn(m - (e["pos"] as Vector2), -atan2(o.x, o.y)).y]}
		built[id] = {"id": id, "kind": kind, "pos": Vector3(m.x, y, m.y), "floor": y, "lie": {"mid": e["pos"], "yaw": atan2(o.x, o.y)}, "seed": PoiBodyStand.seed_of(world_key, id),
			"row": {"id": id, "poi": kind, "pos": Vector3(m.x, y, m.y)}, "half": h, "hooks": hooks, "mouth": true,
			"culture": String(culture_at.call(m.x, m.y)), "biome": String(biome_at.call(m.x, m.y))}


## Does this kind's moment stand before a dungeon's mouth?
static func at_mouth(kind: String) -> bool:
	return kind in kinds() and not PoiBody.has_body(kind)


const GREET_M := 24.0                     # so near the mouth he is told what people say of it, once a day
var _greeted: Dictionary = {}             # place id -> the day

func _greet(m: PlaceMoment, at: Vector3) -> void:
	if not bool(row_of(m.id).get("mouth", false)) or int(_greeted.get(m.id, -1)) == m.day() or PlaceMoment.flat(at, m.spot()) > GREET_M or absf(at.y - m.floor_y) > 8.0:
		return
	_greeted[m.id] = m.day()
	m.tell(card_line(m.kind, m.state()))


func row_of(id: String) -> Dictionary:
	return built[id] if built.has(id) else pl.bodies.rows.get(id, {})


## Can a moment of its kind live at this place of the plan?
func may_live(p: Dictionary) -> bool:
	return built.has(String(p["id"])) if bool(p.get("anchor", false)) else PoiBody.stands(p)


## The hooks of a place by name, a body's own or those the valley's own places are told to have.
func hooks_at(id: String, name: String) -> Array:
	if not built.has(id):
		return pl.bodies.hooks_of(id, name)
	var r: Dictionary = built[id]
	var h: Array = (r["hooks"] as Dictionary).get(name, [])
	if h.is_empty():
		return []
	var yaw := float(r["lie"]["yaw"])
	var q: Vector2 = (r["lie"]["mid"] as Vector2) + PoiBody.turn(Vector2(float(h[0]), float(h[2])), yaw)
	return [{"kind": name, "pos": Vector3(q.x, float(r["floor"]) + float(h[1]), q.y), "yaw": yaw}]


static func _ground_is_in(p_lv: Node, r: Dictionary) -> bool:
	var w: Variant = p_lv.get(&"world")
	var at: Vector3 = r["pos"]
	return not (w is Object and (w as Object).has_method(&"ground_live_at")) or bool((w as Object).call(&"ground_live_at", at.x, at.z))


var _stood: Dictionary = {}               # place id -> [its body's node, the physics frame it was first seen in]

## A body set down in this frame is no ground yet: a ray goes through it until physics has taken a step, and what a moment lays on a seat
## would lie on the land below it. So it waits until the body has stood for two.
func _is_solid(id: String) -> bool:
	var n := pl.bodies.node_of(id)
	var who := n.get_instance_id() if n != null else 0
	var now := Engine.get_physics_frames()
	var was: Array = _stood.get(id, [0, 0])
	if int(was[0]) != who:
		_stood[id] = [who, now]
		return false
	return now - int(was[1]) >= 2


func _begin(p_lv: Node, id: String, r: Dictionary) -> void:
	var kind := String(r["kind"])
	var m: PlaceMoment = script_of(kind).new()
	m.pm = self
	m.lv = p_lv
	m.id = id
	m.kind = kind
	m.doc = doc_of(kind) if not r.has("rules") else doc_of(kind).merged(r["rules"], true)
	var st: Dictionary = pl.store(p_lv).place(id)
	if not st.has(TALE):
		st[TALE] = tale_for(m.doc, String(r["culture"]), pl._seed(p_lv), pl.store(p_lv).places, pl.plan_list + ValleyPlaces.nest_bodies(pl.wn, pl.nest_list) + built.values().filter(func(b: Dictionary) -> bool: return b.has("mouth")).map(func(b: Dictionary) -> Dictionary: return b["row"]), kind)
	m.told = int(st[TALE])
	m.tale = played_as(m.doc, m.told)
	m.node = Node3D.new()
	m.node.name = "Moment_" + kind
	pl.bodies.add_child(m.node)
	m.folks = StandIns.make(m.node, "Folk")
	m.folks.host = p_lv
	_lie(m, r)
	live[id] = m
	m.ready()
	Marks.lay(m)


func _lie(m: PlaceMoment, r: Dictionary) -> void:
	m.mid = r["lie"]["mid"]
	m.yaw = float(r["lie"]["yaw"])
	m.floor_y = float(r["floor"])
	m.half = r["half"] if r.has("half") else PoiBody.half_of(m.kind)


## The tale a place tells from now on: its people's own, when no place of this kind has told that yet; else of the three the one told least, and of
## those the first in this journey's own order. So a second journey does not begin where the first did, and nothing that is told already changes.
static func tale_for(doc: Dictionary, people: String, seed_n: int, places: Dictionary, plan: Array, kind: String) -> int:
	var told := {}
	for p: Dictionary in plan:
		var pst: Dictionary = places.get(String(p["id"]), {})
		if String(p["poi"]) == kind and pst.has(TALE):
			var t := int(pst[TALE])
			t = t if t >= OWN else posmod(t, 3)
			told[t] = int(told.get(t, 0)) + 1
	var own := own_tale(doc, people)
	if own >= 0 and not told.has(own):
		return own
	var first := first_tale(seed_n, kind)
	var best := first
	for i in 3:
		var t := (first + i) % 3
		if int(told.get(t, 0)) < int(told.get(best, 0)):
			best = t
	return best


## The one of the three that a journey begins with, for each kind another.
static func first_tale(seed_n: int, kind: String) -> int:
	return mini(int(RealmRng.draw_f01(seed_n, RealmRng.hash_string("tale|" + kind) & 0x7FFFFFFF, ValleyPlaces.STREAM_HUNT, 0, 12290) * 3.0), 2)


func drop(id: String) -> void:
	if not live.has(id):
		return
	var m: PlaceMoment = live[id]
	live.erase(id)
	if _asking == m:
		_asking = null
	for k: String in m._things.keys():                       # its walls at once: after a load the same thing is set down in the same frame
		m.gone(k)
	for k: String in m._herds.keys():
		m.no_host(k)
	if is_instance_valid(m.folks):
		m.folks.clear()
	if is_instance_valid(m.node):
		m.node.queue_free()


func clear() -> void:
	carried = {}
	_greeted = {}
	for id: String in live.keys():
		drop(id)
	for id: String in beacons:
		if is_instance_valid(beacons[id]):
			(beacons[id] as Node3D).queue_free()
	beacons.clear()


const FIRE_M := 6.0                       # so near a moment's fire he stands at it
const PEACE_M := 160.0                    # a pack at home so near is of that wood


## Does he stand at a fire that some moment keeps?
func at_a_fire(p: Vector3) -> bool:
	return live.values().any(func(m: PlaceMoment) -> bool: return m.fire().is_finite() and PlaceMoment.flat(m.fire(), p) <= FIRE_M)


## Does a moment keep the peace round `p` just now?
func keeps_peace(p: Vector3) -> bool:
	return live.values().any(func(m: PlaceMoment) -> bool: return PlaceMoment.flat(p, m.over(0.0, 0.0, 0.0)) <= PEACE_M and m.peace())


# ------------------------------------------------------------------ lights that are seen from afar

## The beacon of a place, if it ended with one: {role, y_m, m}, {} for none.
func beacon_of(p_lv: Node, id: String, kind: String) -> Dictionary:
	var pst: Dictionary = pl.store(p_lv).places.get(id, {})
	return end_of(doc_of(kind), int(pst.get(ENDED, 0)), int(pst.get(TALE, 0))).get("beacon", {})


## A place that ended with a light has it by night, seen over the land from as far as its row says; as large to the eye at 600 m as at 60.
func _tend_beacons(p_lv: Node, at: Vector3) -> void:
	var dark := ValleyPlaces.darkness(ValleyPlaces.hour(p_lv))
	for id: String in pl.bodies.rows.keys() + built.keys():
		var r := row_of(id)
		var b := beacon_of(p_lv, id, String(r["kind"]))
		if b.is_empty():
			continue
		var d := PlaceMoment.flat(at, r["pos"])
		var on := dark > 0.02 and d <= float(b["m"])
		if on and not beacons.has(id) and pl.bodies.visuals:
			beacons[id] = _light_node(r, b)
		if beacons.has(id):
			var n: Node3D = beacons[id]
			n.visible = on
			n.scale = Vector3.ONE * clampf(d / 60.0, 0.6, 9.0) * dark


func _light_node(r: Dictionary, b: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.name = "Beacon"
	var c := PoiCanvas.new(PoiStyle.make(String(r["culture"]), String(r["biome"])), Vector2(0.5, 0.5), 0.8, 0.5, 1, "intact", "low")
	PlaceMoment.lump(c, String(b["role"]), Vector3(0.0, 0.3, 0.0), Vector3(0.18, 0.24, 0.18), 0.1)
	c.clear_border()
	var mats: Array = pl.bodies._mats()
	PoiBodyStand._meshes(n, PoiBody._shape(c, true, Vector3(-c.cx, -c.gy, -c.cz), false), mats[0], mats[1], float(b["m"]) + 50.0)
	pl.bodies.add_child(n)
	var on: Vector2 = r["lie"]["mid"]
	n.global_position = Vector3(on.x, ground(pl._lv, Vector3(on.x, 0.0, on.y)) + float(b["y_m"]), on.y)
	return n


# ------------------------------------------------------------------ the key

## The spots the key works at near `pos`: [{id (place), key, pos, reach, text}].
func candidates(pos: Vector3) -> Array:
	var out: Array = []
	for id: String in live:
		for s: Dictionary in (live[id] as PlaceMoment).spots():
			var p: Vector3 = s["at"]
			var reach := float(s.get("reach", REACH_M))
			if Vector2(p.x - pos.x, p.z - pos.z).length() <= reach and absf(p.y - pos.y) < 2.4:
				out.append({"id": id, "key": String(s["key"]), "pos": p, "reach": reach, "text": String(s["text"])})
	return out


func prompt(id: String, key: String) -> String:
	if live.has(id):
		for s: Dictionary in (live[id] as PlaceMoment).spots():
			if String(s["key"]) == key:
				return String(s["text"])
	return ""


func use(id: String, key: String) -> bool:
	if not live.has(id) or prompt(id, key) == "":
		return false
	(live[id] as PlaceMoment).use(key)
	return true


func open_card(m: PlaceMoment, title: String, text: String, rows: Array) -> void:
	_asking = m
	pl.open_moment(m.lv, m.id, {"title": title, "subtitle": "", "body": text, "facts": [], "choices": rows.map(func(r: Dictionary) -> Dictionary:
		return {"id": String(r["id"]), "text": String(r["text"]), "hint": String(r.get("hint", "")), "enabled": bool(r.get("enabled", true))}), "show_hints": true})


## That card was put away with no row taken (Esc): whoever waited for the answer goes on. Without this the stone never walked again.
func put_away() -> void:
	_asking = null


## A row of that card was taken. The card is closed first; the moment may open another.
func chose(choice: String) -> void:
	var m := _asking
	_asking = null
	if m != null and choice != "leave":
		m.chose(choice)


# ------------------------------------------------------------------ what comes of it

func give(m: PlaceMoment, w: Dictionary) -> String:
	var lv := m.lv
	var st := pl.store(lv)
	var slot := ValleyPlaces._slot(lv)
	var text := WildPlaces.fill(String(w.get("text", "")), {"item_name": pl.wp.item_name(String(w.get("item", "")))})
	m.pass_minutes(int(w.get("minutes", 0)))
	pl._pay(lv, int(w.get("pay_cp", 0)) - int(w.get("cost_cp", 0)))
	pl._heal(lv, float(w.get("heal", 0.0)) - float(w.get("hurt", 0.0)))
	if String(w.get("item", "")) != "":
		if not bool(pl.give(lv, [{"id": String(w["item"]), "count": int(w.get("count", 1))}]).get("ok", false)):
			text += " " + String((pl.wp.data["words"] as Dictionary).get("no_pack", ""))
	var boon := String(w.get("boon", ""))
	if boon != "":
		var b: Dictionary = st.slot(slot)["boons"]
		b[boon] = maxi(int(b.get(boon, -1)), ValleyPlaces.today(lv) + int(w.get("boon_days", 1)) - 1)
		text += " " + String(((pl.wp.data["boons"] as Dictionary)[boon] as Dictionary)["text"])
	var n := int(w.get("reveal", 0))
	if n > 0:
		var rs := pl.reveal_near(lv, m.spot(), 10000.0, n)
		if not rs.is_empty():
			text += " " + WildPlaces.fill(String((pl.wp.data["words"] as Dictionary).get("boon_reveal", "")), {"list": ValleyPlaces._titles(rs)})
	return text.strip_edges()


func end(m: PlaceMoment, how: String, with: Dictionary) -> void:
	var n := end_no(m.doc, how)
	if n == 0 or m.ended() != 0:
		return
	m.put(PlaceMoment.END, n)
	m.put("end_day", m.day())
	var r := m.end_row()
	var got := give(m, r.get("win", {}))
	var used: Dictionary = pl.store(m.lv).slot(ValleyPlaces._slot(m.lv))["used"]
	if r.has("heard"):
		used["did|%s|%s%s-%d" % [m.id, TOLD, how, m.told]] = m.day()
	pl.store(m.lv).add_log(m.day(), "moment", m.id, WildPlaces.fill(String(r.get("title", "")), with))
	m.again()
	m.show(WildPlaces.fill(String(r.get("title", "")), with), (WildPlaces.fill(String(r.get("text", "")), with) + "\n" + got).strip_edges())


func pass_minutes(p_lv: Node, n: int) -> void:
	if int(ValleyPlaces._session(p_lv).surfaces.slots.count()) <= 1:
		ValleyOrientation.pass_minutes(p_lv, n)


## A line told by what no moment stands for just now (something he carries).
func tell(p_lv: Node, text: String) -> void:
	if text != "":
		said.append(text)
		pl._toast(p_lv, text)


## The light in his hand while he carries one, `k` of its strength.
func hand_light(p_lv: Node, k: float) -> void:
	var a := p_lv.get(&"player_actor") as Node3D
	if not is_instance_valid(_hand):
		_hand = OmniLight3D.new()
		_hand.name = "CarriedLight"
		_hand.shadow_enabled = false
		_hand.omni_range = 9.0
		var c := PoiCanvas.new(PoiStyle.make("hearthfolk", "temperate_meadow"), Vector2(0.5, 0.5), 0.5, 0.5, 1, "intact", "low")      # land: ok, a flame's colour is the same in every land
		c.lamp_light("lamp", Vector3.ZERO)
		_hand.light_color = (c.lights[0] as Dictionary)["color"]
		a.add_child(_hand)
		var fl := VoxelFlame.new()
		fl.size = 0.12
		_hand.add_child(fl)
		_hand.position = Vector3(0.18, 1.15, -0.42)
	_hand.light_energy = 1.5 * k * (0.9 + 0.1 * sin(float(Time.get_ticks_msec()) * 0.013))


var _held: Node3D = null                 # what he carries the light in, when it is more than his hands
var _other: Node3D = null                # a second light that goes along with him

func hold(p_lv: Node, n: Node3D) -> void:
	_empty_hands()
	_held = n
	(p_lv.get(&"player_actor") as Node3D).add_child(n)


## Where he has it this frame: before him, a little to the right, the flame `flame_y` over its foot; or it comes along behind him by itself.
func held_at(p_lv: Node, behind: bool, flame_y: float) -> void:
	var p := (p_lv.get(&"player_actor") as Node3D).global_position
	var f := pl.facing(p_lv)
	f = f if f.length() > 0.5 else Vector3.BACK
	var at := p + f * 0.62 + f.cross(Vector3.UP) * 0.24 + Vector3(0.0, 0.98, 0.0) if not behind else p - f * 1.5 + Vector3(0.0, 0.1, 0.0)
	if is_instance_valid(_held):
		_held.global_transform = Transform3D(Basis(Vector3.UP, atan2(f.x, f.z)), at)
	if is_instance_valid(_hand):
		_hand.global_position = at + Vector3(0.0, flame_y, 0.0)


## Another light beside his own, in the world at `p`, while he carries one.
func other_light(p_lv: Node, p: Vector3) -> void:
	if not is_instance_valid(_other):
		_other = OmniLight3D.new()
		_other.name = "OtherLight"
		(_other as OmniLight3D).shadow_enabled = false
		(_other as OmniLight3D).omni_range = 6.0
		(_other as OmniLight3D).light_color = _hand.light_color
		pl.bodies.add_child(_other)
		var fl := VoxelFlame.new()
		fl.size = 0.3
		_other.add_child(fl)
	_other.global_position = p


func _empty_hands() -> void:
	for n: Variant in [_hand, _held, _other]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_hand = null
	_held = null
	_other = null


# ------------------------------------------------------------------ sounds, shapes

static func ground(lv: Node, p: Vector3) -> float:
	var w: Variant = lv.get(&"world")
	return float((w as Object).call(&"ground_y_at", p.x, p.z)) if w is Object and is_instance_valid(w) and (w as Object).has_method(&"ground_y_at") else p.y


func sound(cue: String, p: Vector3, db: float, pitch: float, far: float) -> void:
	sounds.append([cue, p])
	if sounds.size() > 60:
		sounds.remove_at(0)
	var br: Variant = pl._lv.get(&"audio_bridge") if pl._lv != null else null
	if br is WorldAudioBridge and is_instance_valid(br):
		(br as WorldAudioBridge).play_deed(StringName(cue), p, -1, pitch, db, far, 0.0)


## The shades of the land and people a place lies in.
func _style(m: PlaceMoment) -> Dictionary:
	var r := row_of(m.id)
	var key := "%s|%s" % [r["culture"], r["biome"]]
	if not _styles.has(key):
		_styles[key] = PoiStyle.make(String(r["culture"]), String(r["biome"]))
	return _styles[key]


func colour(m: PlaceMoment, role: String) -> Color:
	var c := PoiCanvas.new(_style(m), Vector2(0.5, 0.5), 0.5, 0.5, 1, "intact", "low")
	c.lamp_light(role, Vector3.ZERO)
	return (c.lights[0] as Dictionary)["color"]


func shape(m: PlaceMoment, name: String, half_m: Vector2, high: float, draw: Callable, solid: bool, carved := false) -> Node3D:
	var n := Node3D.new()
	n.name = name
	var shown: bool = pl.bodies.visuals
	if not shown and not solid and not prove:
		return n
	var c := PoiCanvas.new(_style(m), half_m, high, 0.5, int(row_of(m.id)["seed"]) ^ (hash(name) & 0xFFFF), "intact", "low")
	if carved:
		PoiGem.open(c)
	draw.call(c)
	c.clear_border()
	if prove:
		var some := not c.plants.is_empty() or carved and not (c.get_meta(PoiGem.META) as Array).is_empty()
		for b: int in c.vol.get_data():
			if b != 0:
				some = true
				break
		if not some:
			empty.append("%s: %s" % [m.kind, name])
	var cut := PoiGem.lay(c, c.vol.get_data(), shown) if carved else {}
	var made := PoiBody._shape(c, shown, Vector3(-c.cx, -c.gy, -c.cz), solid, PoiBody._with(c, cut["data"]) if not cut.is_empty() else null)
	if not cut.is_empty():
		PoiBody._add(made, cut, shown, solid)
	if shown:
		var mats: Array = pl.bodies._mats()
		PoiBodyStand._meshes(n, made, mats[0], mats[1], seen_m(m.doc))
		Green.stand(n, c.plants, c.ribbons, mats[2], shown, seen_m(m.doc), false)      # the woods' own trees, and no walls: a moment's tree comes down
		for f: Dictionary in c.flames:
			var fl := VoxelFlame.new()
			fl.size = float(f["size"])
			fl.position = f["pos"]
			n.add_child(fl)
	if solid:
		var b := StaticBody3D.new()
		var sh := PoiBodyStand.shape_of(made["faces"])
		if sh != null:
			var cs := CollisionShape3D.new()
			cs.shape = sh
			b.add_child(cs)
		n.add_child(b)
	return n


## The one form of a `many`: a MultiMesh of `n`, an empty one without a display.
func shape_many(m: PlaceMoment, name: String, n: int, half_m: Vector2, high: float, draw: Callable, carved := false) -> Node3D:
	var one := shape(m, name, half_m, high, draw, false, carved)
	var near := one.get_node_or_null(^"Near") as MeshInstance3D
	var out := MultiMeshInstance3D.new()
	out.name = name
	if near != null:
		var mesh := near.mesh as ArrayMesh
		for si in mesh.get_surface_count():
			mesh.surface_set_material(si, near.get_surface_override_material(si))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = n
		out.multimesh = mm
		out.visibility_range_end = seen_m(m.doc)
	one.free()
	return out


func _draw_herds(m: PlaceMoment, dt: float, eye: Vector3) -> void:
	for name: String in m._herds:
		var h: Dictionary = m._herds[name]
		var rows: Array = h["rows"]
		if h["crowd"] == null:
			if not CreatureLibrary.has(String(h["species"])):
				continue
			var made := CreatureCrowd.make("Herd_" + name, String(h["species"]), [], rows.size())
			m.node.add_child(made)
			made.global_transform = Transform3D.IDENTITY
			h["crowd"] = made
		var crowd: CreatureCrowd = h["crowd"]
		crowd.begin()
		for r: Dictionary in rows:
			var p: Vector3 = r["pos"]
			if not bool(r.get("shown", true)) or p.distance_to(eye) > float(h["seen"]):
				r.erase("_at")                                       # comes back where it is then, not at a run
				continue
			if not r.has("_play"):
				r["_play"] = CreatureCrowd.Play.new()
				(r["_play"] as CreatureCrowd.Play).phase = fposmod(p.x * 0.37 + p.z * 0.21, 1.0)
			var step: Vector3 = p - (r.get("_at", p) as Vector3)
			r["_at"] = p
			step.y = 0.0
			var metres := step.length() if step.length() < 2.0 else 0.0
			r["_mps"] = lerpf(float(r.get("_mps", 0.0)), metres / maxf(dt, 0.001), minf(1.0, dt * 10.0))
			var mps := float(r["_mps"])
			var clip := String(r.get("clip", "stand"))
			if mps > 0.25:
				clip = "gallop" if mps > 7.0 and crowd.has_clip("gallop") else ("canter" if mps > 4.5 and crowd.has_clip("canter") else ("run" if mps > 2.6 and crowd.has_clip("run") else "walk"))
			crowd.advance(r["_play"], clip if crowd.has_clip(clip) else "stand", dt, metres)
			crowd.add(Transform3D(Basis(Vector3.UP, float(r["yaw"])).scaled(Vector3.ONE * float(r.get("scale", 1.0))), p), r["_play"], int(r.get("coat", 0)) % maxi(1, crowd.model.coats.size()), r.get("tint", Color.WHITE))
		crowd.finish()
