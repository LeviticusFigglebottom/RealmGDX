extends RefCounted
## What can be dug at the old places of the country is dug with the player's own spade. A body of a kind of place
## (game/world/pois/bodies) marks bare ground with the hook `dig`; his own strokes that open it deep enough bring up what
## lies there, once for the world: a find of the kind, its people and its age (data/ai/earth_ways.json `places`, drawn by
## the place's id), in his pack like any other thing. Where somebody was laid it is a grave: a stray stroke is refused, he
## says by the card that he means it, and then it is what robbing a mound is (EarthWaysGrave): Desecrate with whoever saw,
## and the curse of tongues until it is laid back.
##   state  shared `places` {place id: {s: begun | bare | taken | empty | mended, by, day, x, z (the cell), deed, item, cp}}, absent
##          while nothing was dug. bare: uncovered, and his pack would not take it.
## The place's own card (ValleyPlaces "rob") and the spade never both pay: a grave opened by one is empty for the other.

const NEAR_M := 60.0                 # hooks are looked up this far round him
const GUARD_M := 1.1                 # so much round the hook is the grave
const LOOK_S := 1.0
const DRAW := 700                    # on EarthWays.DRAW_ENTITY
const FOR_GOOD := 36500              # days: a grave opened with the spade is empty for the place's card

var spots: Dictionary = {}           # place id -> {kind, pos, people, row}: the bodies near him that have a `dig`
var _ears: WeakRef = null
var _lv: WeakRef = null
var _looked := -1000000
var _fresh: Dictionary = {}          # place id -> true: his strokes touched it since the last look


static func num(key: String) -> float:
	return EarthWays.num("places", key)


static func word(key: String) -> String:
	return String((EarthWays.cfg("places").get("words", {}) as Dictionary).get(key, ""))


static func kind_row(kind: String) -> Dictionary:
	return (EarthWays.cfg("places").get("kinds", {}) as Dictionary).get(kind, {})


static func is_grave(kind: String) -> bool:
	return bool(kind_row(kind).get("grave", false))


## What is remembered of a place's ground, {} when nobody dug there. `make` begins it.
static func rec(lv: Node, id: String, make := false) -> Dictionary:
	var sh := EarthWays.state(lv).shared
	if not make:
		return (sh.get("places", {}) as Dictionary).get(id, {})
	var all := EarthWays.state(lv).part("places")
	if not (all.get(id) is Dictionary):
		all[id] = {"s": "begun", "by": -1, "day": EarthWays.tick_of(lv) / 1440}
	return all[id]


# ------------------------------------------------------------------ where

static func places_of(lv: Node) -> ValleyPlaces:
	var vl := ValleyLife.of(lv)
	return vl.provider("places") as ValleyPlaces if vl != null else null


## What a find is made from: a weapon or shield by its base, a thing of the pack (items/things.json) by its name.
static func base_of(f: Dictionary) -> String:
	return String(f.get("base", "kit." + String(f.get("thing", ""))))


func look(lv: Node, at: Vector3) -> void:
	var now := Time.get_ticks_msec()
	if now - _looked < int(LOOK_S * 1000.0):
		return
	_looked = now
	spots = {}
	var vp := places_of(lv)
	if vp == null or not is_instance_valid(vp.bodies):
		return
	for id: String in vp.bodies.rows:
		var r: Dictionary = vp.bodies.rows[id]
		var p: Vector3 = r["pos"]
		if kind_row(String(r["kind"])).is_empty() or Vector2(p.x - at.x, p.z - at.z).length() > NEAR_M or not vp.bodies.is_up(id):
			continue
		var hs := vp.bodies.hooks_of(id, "dig")
		if not hs.is_empty():
			var h: Vector3 = hs[0]["pos"]
			spots[id] = {"kind": String(r["kind"]), "pos": Vector3(h.x, EarthWaysEarth.base_y(lv, h.x, h.z), h.z), "people": String(r["culture"]), "row": r["row"]}


## The place in whose dig ground (x, z) lies, "" none.
func spot_at(x: float, z: float, r: float) -> String:
	for id: String in spots:
		var p: Vector3 = spots[id]["pos"]
		if Vector2(p.x - x, p.z - z).length() <= r:
			return id
	return ""


## Is the ground over it open: `cols` columns within `half_m` dug `deep_m`, or down to the rock.
static func opened(lv: Node, at: Vector3) -> bool:
	var e := EarthWaysEarth.node(lv)
	if e == null:
		return false
	var n := 0
	var half := num("half_m")
	var k := ceili(half / EarthWaysEarth.CELL_M)
	var c := EarthWaysEarth.cell_of(at)
	for i in range(-k, k + 1):
		for j in range(-k, k + 1):
			var p := EarthWaysEarth.centre_of(Vector3i(c.x + i, c.y, c.z + j))
			if Vector2(p.x - at.x, p.z - at.z).length() > half:
				continue
			var d := EarthWaysEarth.dug_depth(lv, p.x, p.z)
			if d >= num("deep_m") - 0.01 or (d >= num("rock_m") - 0.01 and _on_rock(e, p.x, p.z)):
				n += 1
	return n >= int(num("cols"))


static func _on_rock(e: Object, x: float, z: float) -> bool:
	return not EarthStrata.is_loose(int(e.call(&"material", EarthWaysEarth.cell_of(Vector3(x, float(e.call(&"ground_y", x, z)) - 0.05, z)))))


# ------------------------------------------------------------------ the strokes

## ValleyEarth's guard. The dead are not dug up by a stray stroke, nor by another than who said he means it.
func guard(slot: int, c: Vector3i) -> Dictionary:
	var lv := _lv.get_ref() as Node if _lv != null else null
	if slot < 0 or lv == null or not is_instance_valid(lv):
		return {}
	var p := EarthWaysEarth.centre_of(c)
	var id := spot_at(p.x, p.z, GUARD_M)
	if id == "" or not is_grave(String(spots[id]["kind"])):
		return {}
	var m := rec(lv, id)
	if String(m.get("s", "")) in ["bare", "taken", "empty"] or (String(m.get("s", "")) == "begun" and int(m.by) == slot):
		return {}
	return {"ok": false, "reason": EarthWays.word("mound_guard"), "deed": &""}


## ValleyEarth.earth_changed: only his own strokes count; what they opened is looked at once they are down.
func heard(slot: int, cells: Array[Vector3i], what: StringName) -> void:
	var lv := _lv.get_ref() as Node if _lv != null else null
	if slot < 0 or what != &"dug" or lv == null or not is_instance_valid(lv) or slot != EarthWays.slot_of(lv):
		return
	for c: Vector3i in cells:
		var p := EarthWaysEarth.centre_of(c)
		var id := spot_at(p.x, p.z, num("half_m") + 0.2)
		if id != "":
			_fresh[id] = true


func tick(lv: Node, slot: int, ew: EarthWays) -> void:
	var e := EarthWaysEarth.node(lv)
	if e != null and (_ears == null or _ears.get_ref() != e):
		_ears = weakref(e)
		_lv = weakref(lv)
		e.call(&"add_guard", &"earth_ways_places", guard)
		if e.has_signal(&"earth_changed") and not e.is_connected(&"earth_changed", heard):
			e.connect(&"earth_changed", heard)
	var a := lv.get(&"player_actor") as Node3D
	if a != null and is_instance_valid(a):
		look(lv, a.global_position)
	for id: String in _fresh.keys():
		_fresh.erase(id)
		if spots.has(id):
			ew.say(lv, struck(lv, slot, id), slot)


## His strokes fell at `id`. Returns the line when something came of it.
func struck(lv: Node, slot: int, id: String) -> String:
	var sp: Dictionary = spots[id]
	var grave := is_grave(String(sp["kind"]))
	var m := rec(lv, id)
	if String(m.get("s", "begun")) not in ["begun", "bare"] or (grave and int(m.get("by", -1)) != slot):
		return ""
	if grave and int(m.get("deed", 0)) == 0:                # the first of them is the deed, whatever he finds
		m["deed"] = maxi(1, int(EarthWays.deeds(lv).record(slot, &"Desecrate", {"pos": sp["pos"], "observers": EarthWays.observers(lv),
			"los": EarthWays.sight(lv), "magnitude": 1.0, "subkind": "grave", "victim": 0}).get("event", 0)))
	return bring_up(lv, slot, id) if opened(lv, sp["pos"]) else ""


## What lies at `id` comes up, once for the world.
func bring_up(lv: Node, slot: int, id: String) -> String:
	var sp: Dictionary = spots[id]
	var kind := String(sp["kind"])
	var grave := is_grave(kind)
	var m := rec(lv, id, true)
	if String(m["s"]) not in ["begun", "bare"]:
		return ""
	var c := EarthWaysEarth.cell_of(sp["pos"])
	m.merge({"by": slot, "x": c.x, "z": c.z}, true)
	var vp := places_of(lv)
	var pst: Dictionary = vp.store(lv).place(id) if vp != null and vp.store(lv) != null else {}
	var today := EarthWays.tick_of(lv) / 1440
	if grave and int(pst.get("looted_until", -1)) > today:   # somebody was here by the card
		m["s"] = "empty"
		_curse(lv, slot, id, m)
		return word("robbed")
	var f := find_of(lv, id)
	var it := _make(lv, slot, id, kind, f)
	var g := PlayerGear.of(lv.get(&"session"), slot)
	var r: Dictionary = g.take_new(it, false) if it != null and g != null else {}
	if not bool(r.get("ok", false)):
		var again := String(m["s"]) == "bare"
		m["s"] = "bare"
		return "" if again else word("no_room")
	m["s"] = "taken"
	m["item"] = int(r["item_id"])
	m["cp"] = int(f["cp"])
	EarthWays.pay(lv, slot, int(f["cp"]))
	if grave:
		_curse(lv, slot, id, m)
		pst["looted_until"] = today + FOR_GOOD
		pst[ValleyPlaces.DID + "rob"] = today              # its body lies open
	var line := String(f["say"]).replace("{coin}", VoiceWords.money(int(f["cp"])))
	EarthWays.journal(lv, slot, _title(kind), line)
	return line


func _curse(lv: Node, slot: int, id: String, m: Dictionary) -> void:
	EarthWays.state(lv).of_slot(slot)["curse"] = {"left": int(EarthWaysGrave.num("curse_days")), "day": EarthWays.tick_of(lv) / 1440, "id": "place:" + id, "ev": int(m.get("deed", 0))}


# ------------------------------------------------------------------ what lies there

static func _pick(seed_v: int, id: String, k: int, lo: int, hi: int) -> int:
	return RealmRng.draw_int_range(seed_v, EarthWays.DRAW_ENTITY + DRAW, EarthWays.STREAM, RealmRng.hash_string(id) & 0x3FFFFFFF, k, lo, hi)


## The find of a place: {name, base, worn, say, cp, age}. The same for a seed, whoever digs and whenever.
static func drawn(seed_v: int, id: String, kind: String, people: String, known_age: int) -> Dictionary:
	var row := kind_row(kind)
	var ages: Array = row["age"]
	var age := known_age if known_age >= 0 else _pick(seed_v, id, 1, int(ages[0]), int(ages[1]))
	var own: Array = []
	var any: Array = []
	for f: Dictionary in row["finds"]:
		if age < int(f.get("from", 0)) or age > int(f.get("to", 1 << 20)):
			continue
		if people in (f.get("peoples", []) as Array):
			own.append(f)
		elif not f.has("peoples"):
			any.append(f)
	var from := own + own + any                              # its people's own things twice as likely as anybody's
	var f2: Dictionary = (from[_pick(seed_v, id, 2, 0, from.size() - 1)] as Dictionary).duplicate()
	var cp: Array = row["coin_cp"]
	f2.merge({"cp": _pick(seed_v, id, 3, int(cp[0]), int(cp[1])), "age": age})
	return f2


func find_of(lv: Node, id: String) -> Dictionary:
	var sp: Dictionary = spots[id]
	var year := _year(lv)
	var site: Variant = (sp["row"] as Dictionary).get("site", {})      # a battlefield of the Chronicle's has its year
	var y := int((site as Dictionary).get("year", 0)) if site is Dictionary else 0
	return drawn(EarthWays._seed(lv), id, String(sp["kind"]), String(sp["people"]), clampi(year - y, 0, 9999) if y > 0 else -1)


static func _year(lv: Node) -> int:
	var ch: Variant = (lv.get(&"session") as Object).get(&"chronicle")
	return int((ch as Object).call(&"get_year")) if ch is Object and (ch as Object).has_method(&"get_year") else 100


static func _make(lv: Node, slot: int, id: String, kind: String, f: Dictionary) -> ItemModel:
	var led := EarthWays.ledger(lv)
	if led == null or not led.is_slot_active(slot):
		return null
	var ctx := GearMaker.context(lv.get(&"session"), 0, "poor", RealmRng.hash_string(id) & 0xFFFFF)
	var it := GearMaker.make(led.data, base_of(f), ctx, {"name": String(f["name"]), "worn": float(f.get("worn", 0.0))})
	if it != null:
		it.maker_name = "unknown"
		it.crafted_year = maxi(1, int(ctx["year"]) - int(f["age"]))   # the count of years begins long after most graves
		var age := int(f["age"])
		it.record_event("found", int(ctx["tick"]), int(ctx["year"]), 0, "", _title(kind), word("found").replace("{place}", String(WildPlaces.load_json("surfacing/wild_places.json")["places"][kind]["title"]))
			.replace("{years}", str(age if age < 20 else roundi(float(age) / 10.0) * 10)))
	return it


static func _title(kind: String) -> String:
	return WildPlaces.cap(String((WildPlaces.load_json("surfacing/wild_places.json")["places"].get(kind, {}) as Dictionary).get("title", kind)))


# ------------------------------------------------------------------ the key and the card

func candidates(lv: Node, pos: Vector3) -> Array:
	var id := spot_at(pos.x, pos.z, num("reach_m"))
	if id == "" or (String(rec(lv, id).get("s", "")) in ["taken", "empty"] and not is_grave(String(spots[id]["kind"]))):
		return []                                       # an honest hole that gave what it had is a hole like any other
	var p: Vector3 = spots[id]["pos"]
	return [{"ref": id, "pos": Vector3(p.x, pos.y, p.z), "reach": num("reach_m"), "words": word("prompt_grave" if is_grave(String(spots[id]["kind"])) else "prompt"), "bias_deg": -25.0}]


func card(lv: Node, slot: int, ref: Dictionary) -> Dictionary:
	var id := String(ref.get("ref", ""))
	if not spots.has(id):
		return {}
	var kind := String(spots[id]["kind"])
	var m := rec(lv, id)
	var s := String(m.get("s", ""))
	var tool := EarthWays.best_tool(lv, slot) != ""
	var need := "" if tool else EarthWays.word("dead_need")
	var rows: Array = []
	var body := word("honest")
	if is_grave(kind):
		body = word("grave") if s == "" else EarthWays.word("mound_body_open") if s in ["taken", "empty", "bare"] else word("grave_" + s)
		if s == "" or (s == "begun" and int(m.by) != slot):
			rows.append({"id": "mean", "text": word("mean"), "enabled": tool, "hint": EarthWays.word("mound_rob_hint") if tool else need})
		elif s == "begun":
			rows.append({"id": "close", "text": word("close"), "enabled": tool, "hint": word("close_hint") if tool else need})
		elif s in ["taken", "empty"]:
			var has := _has(lv, slot, m)
			rows.append({"id": "mend", "text": EarthWays.word("mound_mend"), "enabled": has and tool, "hint": need if not tool else word("mend_hint" if has else "mend_short")})
	if s == "bare":
		rows.append({"id": "take", "text": word("take"), "enabled": true, "hint": ""})
	rows.append({"id": "leave", "text": EarthWays.word("mound_leave"), "enabled": true, "hint": ""})
	return {"title": _title(kind), "subtitle": word("sub"), "body": body, "choices": rows}


func choose(lv: Node, slot: int, ref: Dictionary, id: String) -> Dictionary:
	var pid := String(ref.get("ref", ""))
	match id:
		"mean":
			return {"line": mean(lv, slot, pid), "close": true}
		"close":
			return {"line": lay_back(lv, slot, pid), "close": true}
		"mend":
			return {"line": lay_back(lv, slot, pid), "close": true}
		"take":
			return {"line": bring_up(lv, slot, pid), "close": true}
	return {}


## He says he means it: from now on the ground gives under his spade, and only under his.
func mean(lv: Node, slot: int, id: String) -> String:
	if not spots.has(id) or not is_grave(String(spots[id]["kind"])) or String(rec(lv, id).get("s", "begun")) != "begun":
		return ""
	rec(lv, id, true)["by"] = slot
	return word("meant")


## Does he have what he took out of it? (Whoever stands there with it may put it back.)
func _has(lv: Node, slot: int, m: Dictionary) -> bool:
	if int(m.get("item", 0)) == 0:
		return EarthWays.purse(lv, slot) >= int(m.get("cp", 0))
	var led := EarthWays.ledger(lv)
	return int(m.by) == slot and led != null and led.get_item(slot, int(m.item)) != null and EarthWays.purse(lv, slot) >= int(m.get("cp", 0))


## What came out goes back in and the earth over it; the talk ends. A grave only begun is trodden down again.
func lay_back(lv: Node, slot: int, id: String) -> String:
	var m := rec(lv, id)
	var s := String(m.get("s", ""))
	if s not in ["begun", "taken", "empty"] or not spots.has(id) or (s != "begun" and not _has(lv, slot, m)) or EarthWays.best_tool(lv, slot) == "":
		return ""
	if s == "taken":
		if int(m.get("item", 0)) != 0 and EarthWays.ledger(lv).remove_item(slot, int(m["item"])) == null:
			return ""
		EarthWays.pay(lv, slot, -int(m.get("cp", 0)))
	_fill(lv, spots[id]["pos"])
	ValleyLawLife.pass_minutes(lv, int(EarthWaysGrave.num("rob_min")))
	if s == "begun":
		(EarthWays.state(lv).shared["places"] as Dictionary).erase(id)
		if (EarthWays.state(lv).shared["places"] as Dictionary).is_empty():
			EarthWays.state(lv).shared.erase("places")
		return word("closed")
	m["s"] = "mended"
	m.erase("item")
	m.erase("cp")
	var vp := places_of(lv)
	if s == "taken" and vp != null and vp.store(lv) != null:       # the place lies as it did
		var pst: Dictionary = vp.store(lv).place(id)
		pst.erase("looted_until")
		pst.erase(ValleyPlaces.DID + "rob")
	var ss := EarthWays.state(lv).of_slot(slot)
	if String((ss.get("curse", {}) as Dictionary).get("id", "")) == "place:" + id:
		ss["curse"] = {}
		EarthWays.of(lv).say(lv, EarthWays.word("curse_lifted"), slot)
	return EarthWays.word("mound_mended")


func _fill(lv: Node, at: Vector3) -> void:
	var a := lv.get(&"player_actor") as Node3D
	var r := GUARD_M + 0.4
	if a != null and Vector2(a.global_position.x - at.x, a.global_position.z - at.z).length() < r + 0.5:
		for k in 16:                                        # nobody is closed into a grave
			var p := at + Vector3(sin(TAU * k / 16.0), 0.0, cos(TAU * k / 16.0)) * (r + 1.0)
			if EarthWaysEarth.dug_depth(lv, p.x, p.z) < 0.01 and _free(lv, p):
				(lv.get(&"world") as Object).call(&"teleport_player", a, Vector3(p.x, EarthWaysEarth.ground_y(lv, p.x, p.z) + 0.1, p.z))
				break
	var cells := EarthWaysEarth.in_ground(lv, EarthWaysEarth.slab(at, Vector3(1.0, 0.0, 0.0), -r, r, r, at.y + 1.0, at.y - 4.0))
	EarthWays.of(lv).close_ground(lv, cells, EarthWaysEarth.MAT_EARTH)


## No body's stone or wood where he would be set down.
static func _free(lv: Node, p: Vector3) -> bool:
	var w := lv.get(&"world") as Node3D
	if w == null or not w.is_inside_tree():
		return true
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0.0, 2.6, 0.0), p + Vector3(0.0, 0.05, 0.0), 1)
	var hit := w.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or absf((hit["position"] as Vector3).y - EarthWaysEarth.ground_y(lv, p.x, p.z)) < 0.2
