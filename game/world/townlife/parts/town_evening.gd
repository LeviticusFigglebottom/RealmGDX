class_name TownEvening
extends RefCounted
## Lane N, a place's part "evening" (docs/cloud/n/VILLAGE_EVENING.md): the inn between 18 and 24 o'clock, where the day is told. Those
## who are at the inn by their own day (SettlementCrowd) sit on its benches (InnRoom: the house's own, read from its collision), and he
## can go in, speak with each of them, or sit down at their table: how the day went, what is on the road, a round of dice, a song, a
## drink for all, the old story at the last table, a bed. What is told is so: the hours they had, the Chronicle, the neighbours' matters
## (HamletBook), the markets, the places of the country. What they name goes on the map, and whoever named it may show him the way
## in the morning: he waits by the door then (SettlementCrowd.ask_out).
##
## Kept per slot in TownLifeLog part "evening": {night, sid, sat, heard [ids], road [ids], last {}, rounds, won, game {}, song, drinks,
## tale, guide {sid, key, name, place, pos [x, z], day, done}}; a new night clears all but the guide. The rules: TavernEvening.

const PART := "evening"
const NODE := "InnPeople"
const LOOK_S := 0.4
const SEATED_DEG := 30.0            # so far from the middle of his view a neighbour may be to be meant before the table he sits at

var room := {}                     # the inn he is near, in the world (InnRoom.world_of), {} until it is read
var seated := {}                   # who is drawn or counted in it now: key -> {pos, yaw, sit, name}
var last_said := ""                # the last words over the page (tests)
var _rooms := {}                   # building id -> the room, once read
var _sit_in := ""                 # the house he means to sit down in, while its room is being read
var _sit_from := Vector3.INF
var _room_of := ""
var _task := -1
var _made := {}
var _wait := 0.0
var _people: StandIns = null


# ------------------------------------------------------------------ who is there

static func _rec(lv: Node) -> Dictionary:
	var rec := TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART)
	var night := night_of(lv)
	if int(rec.get("night", -1)) != night:
		var guide: Variant = rec.get("guide", {})
		var was := {"night": int(rec.get("night", -1)), "sid": String(rec.get("sid", "")), "sat": bool(rec.get("sat", false)), "won": int(rec.get("won", 0)),
			"drinks": bool(rec.get("drinks", false)), "song": bool(rec.get("song", false)), "road": (rec.get("road", []) as Array).duplicate()}
		rec.clear()
		rec.merge({"night": night, "sid": "", "sat": false, "heard": [], "road": [], "rounds": 0, "won": 0, "game": {}, "song": false, "drinks": false, "tale": false,
			"guide": guide if guide is Dictionary else {}, "last": was})
	return rec


## A night runs from noon to noon.
static func night_of(lv: Node) -> int:
	return floori((TownLife.now_min(lv) - 720.0) / 1440.0)


static func _town(lv: Node, sid: String) -> SettlementCrowd.Town:
	var sc := SettlementTalk.crowd_of(lv)
	for t: SettlementCrowd.Town in (sc.towns if sc != null else []):
		if "s%d" % int(t.rec.get("settlement_id", 0)) == sid and String(t.rec.get("of", "")) == "":      # (the village itself, not a hamlet of its name)
			return t
	return null


## Everybody of the place, and of the hamlets that belong to it.
static func _folk(tw: SettlementCrowd.Town) -> Array:
	var out: Array = tw.agents if tw != null and tw.live else []
	for t: SettlementCrowd.Town in (tw.hamlets if tw != null else []):
		if t.live:
			out = out + t.agents
	return out


static func _building(tw: SettlementCrowd.Town, id: String) -> Dictionary:
	for b: Dictionary in tw.rec["buildings"]:
		if String(b["id"]) == id:
			return b
	return {}


## The houses where a place sits of an evening, by building id: a village's one inn, a town's inn and the taverns of its quarters (CityDay).
static func taps_of(tw: SettlementCrowd.Town) -> Array:
	var h: Array = tw.ctx.get("houses", [])
	return h if not h.is_empty() else [VillageDay.tap_of(tw.cast)]


## Whether `biz` is one of them.
static func is_tap(lv: Node, biz: Dictionary) -> bool:
	var tw := _town(lv, String(biz.get("sid", "")))
	return tw != null and String(biz.get("building_id", "")) != "" and String(biz["building_id"]) in taps_of(tw)


## Whether `a` is in the house `bid` now, as a guest or as its keeper.
static func _in_house(a: SettlementCrowd.Agent, bid: String) -> bool:
	if a.place_kind == "core":                          # from a hamlet of the village
		return a.phase == SettlementCrowd.PH_INDOORS and not a.elsewhere and String((a.spots[a.entry] as Dictionary).get("house", "")) == bid
	return a.phase == SettlementCrowd.PH_INDOORS and not a.elsewhere and (a.place_kind in [CityDay.INN, "inside"] or String(a.r.get("role", "")) == "innkeep") and String((a.spots[a.entry] as Dictionary)["anchor"]) == "b:" + bid


## Whether they keep it.
static func _keeps(a: SettlementCrowd.Agent, bid: String) -> bool:
	return String(a.r.get("role", "")) == "innkeep" or CityDay.work_of(a.r, a.town.ctx) == bid


static func _evening(lv: Node) -> bool:
	var h := TownLife.hour_of(lv)
	return h >= TavernEvening.num("from") and h < TavernEvening.num("until")


## Who sits in the house `bid` of `tw` now (by default its first): [{key, name, ri, why, age, bold, keeper, quarter}], the cast's order; a keeper
## only when nobody else is there.
static func sitters(tw: SettlementCrowd.Town, bid := "") -> Array:
	var out: Array = []
	var host := {}
	if tw != null and bid == "":
		bid = String(taps_of(tw)[0])
	var at := {}
	for b: Dictionary in (tw.rec["buildings"] if tw != null else []):
		at[String(b["id"])] = b
	for t: SettlementCrowd.Town in (tw.hamlets if tw != null else []):
		for b2: Dictionary in t.rec["buildings"]:
			at[String(b2["id"])] = b2
	for a: SettlementCrowd.Agent in _folk(tw):
		if not _in_house(a, bid):
			continue
		var keeper := _keeps(a, bid)
		var row := {"key": a.key, "name": a.name, "ri": a.ri, "age": a.age, "keeper": keeper,
			"quarter": CityDay.quarter_of(at.get(CityDay.work_of(a.r, a.town.ctx), at.get(String(a.r.get("home", "")), {}))),
			"why": "keeper" if keeper else TavernEvening.why_of(a.r, CityDay.hours_of_day(a.r, a.ri, a.town.ctx, a.town.day), a.town.ctx, a.town.day),
			"bold": RealmRng.draw_f01(int(tw.ctx.get("seed", 1)), AiData.key_id(a.key), RealmRng.STREAM_PLR_GAMBLE, TavernEvening.SALT, 0)}
		if not keeper:
			out.append(row)
		elif host.is_empty():
			host = row
	return out if not out.is_empty() or host.is_empty() else [host]


## The names of those who had a drink of him: all who sit there and the keeper, each once.
static func stood_a_drink(who: Array, keeper: String) -> Array[String]:
	var out: Array[String] = []
	for w: Dictionary in who:
		if not out.has(String(w["name"])):
			out.append(String(w["name"]))
	if keeper != "" and not out.has(keeper):
		out.append(keeper)
	return out


static func _first(name: String) -> String:
	return name.get_slice(" ", 0)


# ------------------------------------------------------------------ the room and its people

func tick(tl: Object, lv: Node, dt: float) -> void:
	_sit_still()
	_wait -= dt
	if _wait > 0.0 or not (lv is LivingValley) or TavernEvening.doc().is_empty():
		return
	_wait = LOOK_S
	_keep_word(lv)
	_look(lv)


## The inn he is near is read (on a worker, once), and whoever sits there is given a place.
func _look(lv: Node) -> void:
	var at := TownCity._where(lv)
	var sc := SettlementTalk.crowd_of(lv)
	var here: SettlementCrowd.Town = null
	var b := {}
	for tw: SettlementCrowd.Town in (sc.towns if sc != null and at.is_finite() else []):
		if not tw.live:
			continue
		if at.distance_to(tw.rec["pos"]) > float(tw.rec.get("radius", 200.0)) + 40.0:
			continue
		for id1: String in taps_of(tw):
			var b1 := _building(tw, id1)
			if not b1.is_empty() and at.distance_to(b1["pos"]) < minf(TavernEvening.num("draw_m"), at.distance_to(b["pos"]) if not b.is_empty() else INF):
				here = tw
				b = b1
	if here == null:
		_clear()
		return
	var id := String(b["id"])
	if _room_of != id:
		_clear()
		_room_of = id
	if not _rooms.has(id):
		_read(lv, id, b)
		return
	room = _rooms[id]
	_seat(lv, here)
	if _sit_in != "":
		var pc := lv.get(&"player_actor") as Node3D
		if pc != null and pc.global_position.distance_to(_sit_from) < 0.6 and _sit_in == id:
			_take_seat(pc, id)
		_sit_in = ""


func _read(lv: Node, id: String, b: Dictionary) -> void:
	if _task >= 0:
		if WorkerThreadPool.is_task_completed(_task):
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
			var did := String(_made["id"])
			_rooms[did] = InnRoom.world_of(_made["b"], _made["room"])
			_made = {}
		return
	var d := SettlementServices.design_of(lv)
	var part := SettlementDoors.part_of(d, b)
	var kit := SettlementServices.kit_of(lv)
	if SettlementDoors.known(part, kit).is_empty():
		return                               # it has not grown yet: asked again
	_made = {"id": id, "b": b, "room": {}}
	TableSets.doc()                          # read here, asked on the worker (InnRoom.measure)
	var into := _made
	_task = WorkerThreadPool.add_task(func() -> void: into["room"] = InnRoom.grown(part, kit), false, "the evening house's room")


## Everybody keeps the place he has while he stays; who comes takes a free one, benches before standing room.
func _seat(lv: Node, tw: SettlementCrowd.Town) -> void:
	var want := {}
	var most := int(TavernEvening.num("drawn_town" if CityDay.has_day(tw.rec) else "drawn"))
	for keepers: bool in [true, false]:                       # the keeper is never the one there is no room for
		for a: SettlementCrowd.Agent in _folk(tw):
			if want.size() < most and _in_house(a, _room_of) and _keeps(a, _room_of) == keepers:
				want[a.key] = a
	for key: String in seated.keys():
		if not want.has(key):
			seated.erase(key)
			if _people != null and is_instance_valid(_people):
				_people.drop_person(key)
	var taken := {}
	for s: Dictionary in seated.values():
		taken[s["place"]] = true
	var seats: Array = room.get("seats", [])
	var stands: Array = room.get("stands", [])
	var me := lv.get(&"player_actor") as RigActor
	for i3 in (seats.size() if me != null and me.bench != null else 0):          # where he sits nobody comes and sits
		if Vector2((seats[i3]["at"] as Vector3).x - me.bench.at.x, (seats[i3]["at"] as Vector3).z - me.bench.at.z).length() < InnRoom.APART_M:
			taken["s%d" % i3] = true
	for key2: String in want:
		if seated.has(key2):
			continue
		var a2: SettlementCrowd.Agent = want[key2]
		var keeper := _keeps(a2, _room_of)
		var place := ""
		var p := {}
		for i in (0 if keeper else maxi(0, seats.size() - 1)):           # one seat is left for him who comes in
			if p.is_empty() and not taken.has("s%d" % i):
				place = "s%d" % i
				p = seats[i]
		for k in stands.size():
			var i2 := stands.size() - 1 - k                                # from the far end of the room
			if p.is_empty() and not taken.has("t%d" % i2):
				place = "t%d" % i2
				p = stands[i2]
		if p.is_empty():
			continue
		taken[place] = true
		var sit := place.begins_with("s")
		var up := maxf(0.0, float(p["h"]) - InnRoom.POSE_SEAT_M) if sit else 0.0      # on the bench, not in it
		var pos := Vector3((p["at"] as Vector3).x, float(room["floor"]) + up, (p["at"] as Vector3).z)
		seated[key2] = {"place": place, "pos": pos, "yaw": float(p["yaw"]), "sit": sit, "name": a2.name}
		if StandIns.shown():
			if _people == null or not is_instance_valid(_people):
				_people = StandIns.make(lv, NODE)
			var talks := AiData.key_id(key2) % 3 == 0
			_people.person(key2, SettlementTalk.crowd_of(lv)._look_person(a2), pos, float(p["yaw"]),
				(&"sit_talk" if talks else &"sit_drink") if sit else (&"idle_look" if keeper or talks else &"stand_drink"), &"" if keeper else &"tankard")


## Whoever has a bench sits on it, as soon as he has a body.
func _sit_still() -> void:
	if _people == null or not is_instance_valid(_people):
		return
	for key: String in seated:
		var w: Dictionary = _people._people.get(key, {})
		if bool(seated[key]["sit"]) and not w.is_empty() and w["anim"] != null:
			(w["anim"] as RigAnimator).sit = &"sit"


## The world goes: what is being read is waited for.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)


func _clear() -> void:
	if _people != null and is_instance_valid(_people):
		_people.queue_free()
	_people = null
	seated = {}
	room = {}
	_room_of = ""


## Whether somebody at `pos` is in the room of the house `bid`. (That the room has been read says only that he is near.)
func holds_him(lv: Node, bid: String) -> bool:
	var me := lv.get(&"player_actor") as Node3D if lv != null else null
	return me != null and holds(me.global_position, bid)


func holds(pos: Vector3, bid: String) -> bool:
	if room.is_empty() or _room_of != bid:
		return false
	var up := pos.y - float(room["floor"])
	return up > -1.2 and up < 8.0 and Geometry2D.is_point_in_polygon(Vector2(pos.x, pos.z), room.get("ground", PackedVector2Array()) as PackedVector2Array)


# ------------------------------------------------------------------ the key: a neighbour on the bench, the table, him who waits by the door

func part_candidates(_tl: Object, lv: Node, pos: Vector3) -> Array:
	var out: Array = []
	var inside := not room.is_empty() and absf(pos.y - float(room["floor"])) < 1.2
	if inside:
		for key: String in seated:
			var at: Vector3 = seated[key]["pos"]
			if Vector2(at.x - pos.x, at.z - pos.z).length() <= TavernEvening.num("speak_m"):
				out.append({"id": "who:" + key, "pos": at, "reach": TavernEvening.num("speak_m"), "bias_deg": 0.0})
		if _evening(lv):
			var t := _table()
			if t.is_finite() and Vector2(t.x - pos.x, t.z - pos.z).length() <= TavernEvening.num("sit_m"):
				var me := lv.get(&"player_actor") as Node      # who sits at it already means the neighbour he looks at, and else the table
				out.append({"id": "table", "pos": t, "reach": TavernEvening.num("sit_m"), "bias_deg": -SEATED_DEG if me != null and me.has_method(&"on_seat") and me.call(&"on_seat") else 20.0})
	var g := _waiting(lv)
	if not g.is_empty() and Vector2(g["at"].x - pos.x, g["at"].y - pos.z).length() <= 2.6:
		out.append({"id": "guide", "pos": Vector3(g["at"].x, pos.y, g["at"].y), "reach": 2.6, "bias_deg": 120.0})      # before the door he stands at: one word, and the door is free again
	return out


## The seat that is left for him.
func _table() -> Vector3:
	var seats: Array = room.get("seats", [])
	if not seats.is_empty():
		return seats[seats.size() - 1]["at"]
	var stands: Array = room.get("stands", [])
	return stands[0]["at"] if not stands.is_empty() else Vector3.INF


func part_prompt(_tl: Object, lv: Node, id: String) -> String:
	if id == "table":
		return TavernEvening.word("sit")
	if id == "guide":
		return TavernEvening.word("met_prompt", {"who": _first(String(_rec(lv)["guide"].get("name", "")))})
	return TavernEvening.word("speak", {"who": String((seated.get(id.trim_prefix("who:"), {}) as Dictionary).get("name", ""))})


func part_open(tl: Object, lv: Node, id: String) -> void:
	if id.begins_with("who:"):
		SettlementTalk.of(lv).talk_to_key(id.trim_prefix("who:"))
		return
	if id == "guide":
		_meet(tl as TownLife, lv)
		return
	for b: Dictionary in (tl as TownLife).businesses(lv):
		if String(b.get("building_id", "")) == _room_of:
			if extra_choices(tl, lv, b, (tl as TownLife).state_of(lv, b)).is_empty():
				(tl as TownLife).open_card(lv, b)          # shut, or he is not served here: the house says so itself
			else:
				_take_seat(lv.get(&"player_actor") as Node3D, _room_of)
				_page(tl as TownLife, lv, b, "")
			return


# ------------------------------------------------------------------ the inn's own card

func extra_choices(tl: Object, lv: Node, biz: Dictionary, st: Dictionary) -> Array:
	var inside_inn := String(biz.get("kind", "")) == "inn" and holds_him(lv, String(biz.get("building_id", "")))  # theme-lint: ok (catalog kind id)
	if not _evening(lv) or not is_tap(lv, biz) or (not (tl as TownLife).is_open_now(lv, biz) and not inside_inn) or (tl as TownLife).banned(st) or (tl as TownLife).manner_of(lv, biz) == "refuse":
		return []
	var who := sitters(_town(lv, String(biz["sid"])), String(biz["building_id"]))
	var text := TavernEvening.word("row_none") if who.is_empty() else (TavernEvening.word("row_one", {"who": who[0]["name"]}) if who.size() == 1 else TavernEvening.word("row", {"n": who.size()}))
	return [{"id": PART + ":sit", "text": text, "enabled": true, "hint": TavernEvening.word("row_hint"), "early": true}]


## The same door has a card of its beds (SettlementServices.open_inn_card), and which of the two answers the key hangs on a step to the
## side: so that one leads in here as well, to the table and to the counter. [] where the house has no card of its own.
static func door_rows(host: Node, building: String) -> Array:
	var tl := _life(host)
	var biz := _business(tl, host, building)
	if biz.is_empty():
		return []
	var h: TownEvening = tl.handlers.get(PART, null)
	var out: Array = h.extra_choices(tl, host, biz, tl.state_of(host, biz)) if h != null else []
	return out + [_choice("counter", TavernEvening.word("counter", {"house": biz["name"]}), TavernEvening.word("counter_hint"))]


## The page of its beds, where that house lets them itself (TownLife `beds`): one price for a bed, whichever card he came by. False where
## it lets none.
static func has_beds(host: Node, building: String) -> bool:
	var tl := _life(host)
	var biz := _business(tl, host, building)
	return not biz.is_empty() and TownLife.planted != "two_prices" and not tl._beds(host, biz, tl.state_of(host, biz), tl.crises_at(host, String(biz["sid"]))).is_empty()


static func beds_from_door(host: Node, building: String) -> void:
	var tl := _life(host)
	tl.open_card(host, _business(tl, host, building))
	if tl.last_card["choices"].any(func(c: Dictionary) -> bool: return String(c["id"]) == "beds" and bool(c["enabled"])):
		tl.choose(host, "beds")                    # else its first page says why there is none


static func from_door(host: Node, building: String, id: String) -> void:
	var tl := _life(host)
	var biz := _business(tl, host, building)
	if not biz.is_empty():
		tl.open_card(host, biz)
		if id == PART + ":sit":
			tl.choose(host, id)


static func _life(host: Node) -> TownLife:
	return ValleyLife.of(host).provider("townlife") as TownLife if host is LivingValley and not TavernEvening.doc().is_empty() else null


static func _business(tl: TownLife, host: Node, building: String) -> Dictionary:
	for b: Dictionary in (tl.businesses(host) if tl != null and building != "" else []):
		if String(b.get("building_id", "")) == building:
			return b
	return {}


## The morning after, over the keeper's greeting, once.
func extra_body(_tl: Object, lv: Node, biz: Dictionary, _st: Dictionary) -> String:
	var h := TownLife.hour_of(lv)
	if h < 5.0 or h >= 12.0 or not is_tap(lv, biz):
		return ""
	var rec := _rec(lv)                    # until noon the night before is the same night
	if String(rec["sid"]) != String(biz["sid"]) or not bool(rec["sat"]):
		return ""
	var g: Dictionary = rec["guide"]
	var v := {"keeper": _first(String(biz["keeper"])), "who": _first(String(g.get("name", "")))}
	if not g.is_empty() and not bool(g.get("done", false)) and int(g["day"]) == TownLife.today(lv) and h < TavernEvening.num("guide_until"):
		return TavernEvening.word("after_guide", v)
	return TavernEvening.word("after_won" if int(rec["won"]) > 0 else ("after_drinks" if bool(rec["drinks"]) else ("after_song" if bool(rec["song"]) else "after_sat")), v)


# ------------------------------------------------------------------ the table

static func _choice(id: String, text: String, hint := "", on := true) -> Dictionary:
	return {"id": PART + ":" + id, "text": text, "enabled": on, "hint": hint}


## The cheapest bed that is still free (cloud W: it was the first of the house's list, a private room, so that one with ten coppers was sent away
## from a house that had a loft for ten); whoever wants a better one asks at the counter.
static func _bed_row(tl: TownLife, lv: Node, biz: Dictionary) -> Dictionary:
	var crises: Array = tl.crises_at(lv, String(biz["sid"]))
	var st := tl.state_of(lv, biz)
	var best := {}
	var least := 0
	for r: Dictionary in TownModel.rows_of(biz, crises):
		if not TownModel.sleeps(r.get("use", {})) or int((st["stock"] as Dictionary).get(String(r["id"]), 0)) <= 0:
			continue
		var price := tl.row_price(lv, biz, r, crises, int(st.get("friend", 0)), [])
		if best.is_empty() or price < least:
			best = r
			least = price
	return best


func _stake(biz: Dictionary) -> int:
	var by := TavernEvening.list("stake")
	return int(by[clampi(int(biz.get("wealth", 1)), 0, by.size() - 1)])


func _page(tl: TownLife, lv: Node, biz: Dictionary, said: String) -> void:
	var rec := _rec(lv)
	rec["sid"] = String(biz["sid"])
	rec["sat"] = true
	last_said = said
	var tw := _town(lv, String(biz["sid"]))
	var who := sitters(tw, String(biz["building_id"]))
	var h := TownLife.hour_of(lv)
	var u := int(rec["night"])
	var keeper := _first(String(biz["keeper"]))
	var body := said
	if said == "":
		var fete := tw != null and bool(tw.day.get("feast", false)) and h < 22.0 and String(tw.day.get("feast_name", "")) != ""
		var bell := maxi(int(tw.day.get("curfew_from", -1)), int(tw.day.get("law_from", -1))) if tw != null else -1
		var alone := who.is_empty() or bool(who[0]["keeper"])
		var rung := bell >= 0 and h >= float(bell) - (1.0 if alone else 0.0) and not fete
		var lines := PackedStringArray([TavernEvening.word("body_feast", {"keeper": keeper, "feast": tw.day["feast_name"]}) if fete else TavernEvening.word("body_bell" if alone else "body_stay", {"keeper": keeper, "clock": ValleyRest.clock_text(bell * 60)}) if rung else TavernEvening.word("body_none" if who.is_empty() or bool(who[0]["keeper"]) else ("body_early" if h < 19.0 else ("body_late" if h >= 21.0 else "body")), {"keeper": keeper})])
		var s: Object = lv.get(&"session")
		if s != null and String(biz["sid"]) == TownLife.VALLEY_SID and not fete and not rung and h < 22.0:        # two of his own town are wed today, and it is kept here
			var wed := TownYear.evening(s.get(&"chronicle"), int(s.get(&"active_settlement_id")), TownLife.today(lv), keeper)
			if wed != "":
				lines[0] = wed
		var from := quarters(tw, who, u)
		lines.append_array(PackedStringArray(from))
		for i in mini(who.size(), 4 if from.is_empty() else 2):
			lines.append(TavernEvening.line("why", String(who[i]["why"]), u + AiData.key_id(String(who[i]["key"])), {"who": who[i]["name"]}))
		if who.size() > 4 and from.is_empty():
			lines.append(TavernEvening.word("more", {"n": who.size() - 4}))
		body = "\n".join(lines)
	var money := String(TownCatalog.top().get("money_word", ""))
	var purse := TownLife.money_of(lv.get(&"session"), TownLife._slot(lv))
	var choices: Array = []
	if not who.is_empty():
		var more := not _next_told(tl, lv, biz, tw, who, rec).is_empty()
		choices.append(_choice("hear", TavernEvening.word("hear"), TavernEvening.word("hear_hint" if more else "hear_done", {"min": int(TavernEvening.num("hear_min"))}), more))
		var road := not _next_road(tl, lv, biz, tw, rec).is_empty()
		choices.append(_choice("road", TavernEvening.word("road"), TavernEvening.word("road_hint" if road else "road_done", {"min": int(TavernEvening.num("road_min"))}), road))
	var g: Dictionary = rec["guide"]
	var offer: Dictionary = rec.get("offer", {})
	if not offer.is_empty() and (g.is_empty() or bool(g.get("done", false)) or int(g["day"]) <= TownLife.today(lv)) and who.any(func(s: Dictionary) -> bool: return String(s["key"]) == String(offer["key"])):
		choices.append(_choice("guide", TavernEvening.word("guide"), TavernEvening.word("guide_hint", {"who": offer["name"], "place": offer["place"]})))
	if h >= TavernEvening.num("play_from"):
		var stake := _stake(biz)
		var live := TavernEvening.sound(rec["game"]) and not (rec["game"] as Dictionary).is_empty()
		var tired := int(rec["rounds"]) >= int(TavernEvening.num("rounds"))
		var why := "play_none" if who.is_empty() else ("play_done" if tired else ("play_poor" if purse < stake else "play_hint"))
		choices.append(_choice("play", TavernEvening.word("play", {"stake": stake, "money": money}), TavernEvening.word(why, {"stake": stake, "money": money}), live or why == "play_hint"))
	if h >= TavernEvening.num("song_from") and h < TavernEvening.num("song_until") and who.size() >= 2:
		var singer := _voice(who, u)
		choices.append(_choice("song", TavernEvening.word("song"), TavernEvening.word("song_done" if bool(rec["song"]) else "song_hint", {"who": singer["name"], "min": int(TavernEvening.num("song_min"))}), not bool(rec["song"])))
	if h >= TavernEvening.num("tale_from") and not who.is_empty():
		var old := _eldest(who)
		choices.append(_choice("tale", TavernEvening.word("tale"), TavernEvening.word("tale_done" if bool(rec["tale"]) else "tale_hint", {"who": old["name"], "min": int(TavernEvening.num("tale_min"))}), not bool(rec["tale"])))
	if not who.is_empty():
		var cost := mini(who.size() + 1, int(TavernEvening.num("drink_most"))) * int(TavernEvening.num("drink_cost"))
		choices.append(_choice("drinks", TavernEvening.word("drinks", {"cost": cost, "money": money}), TavernEvening.word("drinks_done" if bool(rec["drinks"]) else "drinks_hint"), not bool(rec["drinks"]) and purse >= cost))
	var bed := _bed_row(tl, lv, biz)
	var no := tl.no_bed(lv)
	if bed.is_empty():
		choices.append(_choice("bed", TavernEvening.word("bed_other", {"keeper": keeper}), no, no == ""))
	else:
		var price := tl.row_price(lv, biz, bed, tl.crises_at(lv, String(biz["sid"])), int(tl.state_of(lv, biz).get("friend", 0)), [])
		choices.append(_choice("bed", TavernEvening.word("bed"), no if no != "" else TavernEvening.word("bed_hint", {"item": bed["words"], "price": price, "money": money}), no == "" and purse >= price))
	choices.append({"id": "back", "text": TavernEvening.word("house"), "enabled": true, "hint": TavernEvening.word("house_hint", {"keeper": keeper})})
	choices.append({"id": "leave", "text": TavernEvening.word("leave"), "enabled": true, "hint": ""})
	tl.open_part_page(lv, biz, PART, {"title": TavernEvening.word("title", {"house": biz["name"]}), "subtitle": TavernEvening.word("sub", {"town": tw.rec.get("name", "") if tw != null else "", "clock": ValleyRest.clock_text(ValleyOrientation.visible_minute(lv))}),
		"body": body, "facts": [{"k": TavernEvening.word("fact_here"), "v": ", ".join(PackedStringArray(who.slice(0, 6).map(func(s: Dictionary) -> String: return _first(String(s["name"]))))) if not who.is_empty() else keeper},
			{"k": TavernEvening.word("fact_money"), "v": "%d %s" % [purse, money]}], "choices": choices, "show_hints": true})


## A town's evening by its quarters: who has come from which, the fullest first, and what brings them today. [] where a place has none.
static func quarters(tw: SettlementCrowd.Town, who: Array, u: int) -> Array:
	var by := {}
	for s: Dictionary in who:
		if String(s["quarter"]) != "" and not bool(s["keeper"]):
			(by.get_or_add(String(s["quarter"]), []) as Array).append(s)
	var order: Array = by.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return (by[a] as Array).size() > (by[b] as Array).size() or ((by[a] as Array).size() == (by[b] as Array).size() and a < b))
	var out: Array = []
	for q: String in order.slice(0, 3):
		var row: Dictionary = (TavernEvening.doc()["quarters"] as Dictionary).get(q, {})
		if row.is_empty():
			continue
		var l: Array = by[q]
		var names := ", ".join(PackedStringArray(l.slice(0, 2).map(func(s2: Dictionary) -> String: return String(s2["name"]))))
		out.append("%s %s" % [TavernEvening.word("from_many" if l.size() > 2 else ("from_two" if l.size() == 2 else "from_one"), {"names": names, "quarter": row["name"], "n": l.size() - 2}),
			TavernEvening.today_of(row, truths(tw, q), u)])
	return out


## What is so in the quarter `q` of a town today, for the words: "market", "rest", "feast", "fire" (a house of it burns), "curfew", and its crises.
static func truths(tw: SettlementCrowd.Town, q: String) -> Array:
	var out: Array = []
	for k: String in ["market", "rest", "feast"]:
		if bool(tw.day.get(k, false)):
			out.append(k)
	if int(tw.day.get("curfew_from", -1)) >= 0:
		out.append("curfew")
	if String(tw.day.get("fire_at", "")) != "" and CityDay.quarter_of(_building(tw, String(tw.day["fire_at"]))) == q:
		out.append("fire")
	for c: Variant in tw.day.get("crises", []):
		out.append("crisis_" + String(c))
	return out


static func _voice(who: Array, u: int) -> Dictionary:
	return who[posmod(u * 7 + 3, who.size())]


static func _eldest(who: Array) -> Dictionary:
	for s: Dictionary in who:
		if String(s["age"]) == "elder":
			return s
	return who[0]


## `name` of the place keeps this evening in mind (TownMemory): the next greeting says so.
static func _minds(lv: Node, tw: SettlementCrowd.Town, name: String, kind := "drank") -> void:
	if tw != null and name != "":
		TownMemory.note(lv.get(&"session") as Object, TownLife._slot(lv), int(tw.rec.get("settlement_id", 0)), name, kind)


func choose(tl: Object, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var t := tl as TownLife
	var rec := _rec(lv)
	var tw := _town(lv, String(biz["sid"]))
	var who := sitters(tw, String(biz["building_id"]))
	var out := {"ok": true, "text": "", "what": id.get_slice(":", 1)}
	match out["what"]:
		"sit":
			_go_in(lv, biz, tw)
			_page(t, lv, biz, "")
		"table":
			_page(t, lv, biz, "")
		"hear":
			var row := _next_told(t, lv, biz, tw, who, rec)
			if not row.is_empty():
				(rec["heard"] as Array).append(row["id"])
				out["text"] = row["text"]
				t._pass_time(lv, int(TavernEvening.num("hear_min")))
			_page(t, lv, biz, String(out["text"]))
		"road":
			out.merge(_tell_road(t, lv, biz, tw, who, rec), true)
			t._pass_time(lv, int(TavernEvening.num("road_min")))
			_page(t, lv, biz, String(out["text"]))
		"guide":
			out["text"] = _promise(lv, rec)
			out["ok"] = String(out["text"]) != ""
			if out["ok"]:
				_minds(lv, tw, String((rec["guide"] as Dictionary).get("name", "")))
			_page(t, lv, biz, String(out["text"]))
		"drinks":
			var cost := mini(who.size() + 1, int(TavernEvening.num("drink_most"))) * int(TavernEvening.num("drink_cost"))
			out["ok"] = not bool(rec["drinks"]) and not who.is_empty() and TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)) >= cost
			if out["ok"]:
				rec["drinks"] = true
				t.pay(lv, -cost)
				TownLifeLog.of(lv.get(&"session")).add_fame(TownLife._slot(lv), String(biz["sid"]), 2)
				var st := t.state_of(lv, biz)
				t._friend(st, maxi(2, TownModel.REGULAR - int(st.get("friend", 0))))      # they know him here tomorrow, as was said
				TownLifeLog.of(lv.get(&"session")).set_biz(TownLife._slot(lv), String(biz["bid"]), st)
				t._needs(lv, TownLife._slot(lv), {"kind": "drink", "amount": 25.0})
				for name: String in stood_a_drink(who, String(biz["keeper"])):      # they drank to him, and asked his name: tomorrow he is no stranger to them
					_minds(lv, tw, name)
				out["text"] = TavernEvening.word("drinks_said", {"keeper": _first(String(biz["keeper"])), "n": who.size() + 1})
			_page(t, lv, biz, String(out["text"]))
		"song":
			if not bool(rec["song"]) and who.size() >= 2:
				rec["song"] = true
				out["text"] = _song(t, lv, biz, tw, _voice(who, int(rec["night"])), int(rec["night"]))
				t._pass_time(lv, int(TavernEvening.num("song_min")))
			_page(t, lv, biz, String(out["text"]))
		"tale":
			if not bool(rec["tale"]) and not who.is_empty():
				rec["tale"] = true
				out["text"] = _tale(lv, tw, _eldest(who), int(rec["night"]))
				_minds(lv, tw, String(_eldest(who)["name"]), "met")
				t._pass_time(lv, int(TavernEvening.num("tale_min")))
			_page(t, lv, biz, String(out["text"]))
		"bed":
			var bed := _bed_row(t, lv, biz)
			if bed.is_empty():
				return ValleyTownHouse.open(t, lv, TownDuties.row_of("bed"), biz, "")
			t.put_down()
			out.merge(t.buy(lv, biz, String(bed["id"])), true)
		"play", "throw", "hold":
			out["ok"] = _play(t, lv, biz, who, rec, String(out["what"]))
	return out


## In at the door, if he stands before it, so that he sits where they sit.
func _go_in(lv: Node, biz: Dictionary, tw: SettlementCrowd.Town) -> void:
	var dr: Dictionary = tw.doors.get(String(biz["building_id"]), {}) if tw != null else {}
	var pc := lv.get(&"player_actor") as Node3D
	if pc == null or String(dr.get("source", "")) != "prefab":      # (not walk_in: an ale hall is a house of work to the doors, and he drinks in its room all the same)
		return
	if (pc.global_position - (dr["door"] as Vector3)).dot(dr["out_dir"]) > -0.1:
		HomeVisits.set_down(lv, dr["door"], dr["out_dir"], true)
	_take_seat(pc, String(biz["building_id"]))


## He sits down on the bench that is left for him (RigActor.take_seat, the motion lane's BenchSeat); any step and he is on his feet. In a house
## without a bench he stands by the table.
## A room that is still being read is waited for, as long as he stays where he came in (_look).
func _take_seat(pc: Node3D, bid: String) -> void:
	_sit_in = ""
	if pc != null and (_room_of != bid or room.is_empty()):
		_sit_in = bid
		_sit_from = pc.global_position
		return
	var seats: Array = room.get("seats", [])
	if pc == null or seats.is_empty() or not pc.has_method(&"take_seat"):
		return
	var s: Dictionary = seats[seats.size() - 1]
	var up := float(s["h"]) - InnRoom.BENCH_M              # he sits as on a bench of that height
	pc.call(&"take_seat", Vector3((s["at"] as Vector3).x, float(room["floor"]) + up, (s["at"] as Vector3).z), float(s["yaw"]), float(room["floor"]))


# ------------------------------------------------------------------ how the day went

## What is told here tonight, in its order: [{id, text}]. Each is so, or it is not there.
func told(tl: TownLife, lv: Node, biz: Dictionary, tw: SettlementCrowd.Town, who: Array, night: int) -> Array:
	var out: Array = []
	if tw == null or who.is_empty():
		return out
	var st := tw.day
	var sid := String(biz["sid"])
	var by := func(whys: Array, n: int) -> String:       # one who has it from his own day, else the next along the bench
		for s: Dictionary in who:
			if whys.any(func(w: String) -> bool: return String(s["why"]).begins_with(w)):
				return String(s["name"])
		return String(who[posmod(n, who.size())]["name"])
	var add := func(id: String, whys: Array, args: Dictionary) -> void:
		out.append({"id": id, "text": TavernEvening.line("day", id, night, args.merged({"who": by.call(whys, out.size())}))})
	var dead: Array = st.get("dead", [])
	if bool(st.get("sorrow", false)) and not dead.is_empty():
		add.call("sorrow", ["mourn"], {"text": told_as(String(dead[0]["text"]), 0)})
	for c: Variant in st.get("crises", []):
		if (TavernEvening.doc()["day"] as Dictionary).has("crisis_" + String(c)):
			add.call("crisis_" + String(c), ["work", "idle"], {})
	if bool(st.get("feast", false)):
		add.call("feast", ["fair", "young"], {"feast": String(st.get("feast_name", ""))})
	var hands := 0
	var folk: Array = tw.cast["residents"]
	for ri in folk.size():
		hands += int(tw.ctx.has("village") and TavernEvening.did(CityDay.hours_of_day(folk[ri], ri, tw.ctx, st), "field"))
	if hands >= 2:
		add.call("field_" + String(TavernEvening.SEASONS[clampi(int(st.get("season", 1)), 0, 3)]), ["field"], {"n": hands})
	if (st.get("absent", {}) as Dictionary).size() >= 2:
		add.call("away", ["water", "old"], {"n": (st["absent"] as Dictionary).size()})
	for ev: Dictionary in TownCity.news(lv, int(tw.rec.get("settlement_id", 0))):
		add.call("news", ["stall", "work"], {"text": String(ev["text"])})
	var left := TownBoard.market_in(TownLife._seed(lv.get(&"session")), tl.town_of(lv, sid), TownLife.today(lv))
	if left in [1, 2]:
		add.call("market", ["stall"], {"when": _when(left)})
	var carry: Dictionary = TownBoard.trade_of(tl, lv, sid).get("carry", {})
	if not carry.is_empty():
		add.call("price", ["stall", "work"], carry)
	out.append_array(_works(tl, lv, biz, tw, who, night, out.size()))
	if out.is_empty():
		add.call("quiet", ["old"], {})
	return out


## Each quarter at the table tells what went on in it: how many of its houses were open today, and two of them by name.
func _works(tl: TownLife, lv: Node, biz: Dictionary, tw: SettlementCrowd.Town, who: Array, night: int, n: int) -> Array:
	var out: Array = []
	var seen := {}
	for s: Dictionary in who:
		var q := String(s["quarter"])
		if q == "" or seen.has(q) or bool(s["keeper"]) or out.size() >= 2:
			continue
		seen[q] = true
		var open: Array = []
		for b: Dictionary in tl.businesses(lv):
			if String(b["sid"]) == String(biz["sid"]) and String(b["bid"]) != String(biz["bid"]) and CityDay.quarter_of(_building(tw, String(b["building_id"]))) == q \
					and CityDay.is_open(tw.ctx, tw.day, String(b["building_id"]), 11):
				open.append(String(b["name"]))
		if open.size() >= 2:
			var i := posmod(night, open.size())
			out.append({"id": "works_" + q, "text": TavernEvening.line("day", "works", night + n + out.size(), {"who": s["name"], "n": open.size(), "quarter": ((TavernEvening.doc()["quarters"] as Dictionary).get(q, {}) as Dictionary).get("name", ""),
				"house": open[i], "other": open[(i + 1) % open.size()]})})
	return out


var _told_key := ""
var _told: Array = []


func _next_told(tl: TownLife, lv: Node, biz: Dictionary, tw: SettlementCrowd.Town, who: Array, rec: Dictionary) -> Dictionary:
	var key := "%s|%d|%s" % [biz["bid"], int(rec["night"]), str(who.map(func(s: Dictionary) -> String: return String(s["key"])))]
	if key != _told_key:                     # prices are asked of every place once an evening, not with each word
		_told_key = key
		_told = told(tl, lv, biz, tw, who, int(rec["night"]))
	for r: Dictionary in _told:
		if not r["id"] in (rec["heard"] as Array):
			return r
	return {}


static func _when(days: int) -> String:
	return TavernEvening.word("today" if days == 0 else ("tomorrow" if days == 1 else "in_days"), {"days": days})


# ------------------------------------------------------------------ what is heard on the road

static func _dir(from: Vector2, to: Vector2) -> String:
	var dirs := TavernEvening.list("dirs")
	return String(dirs[posmod(roundi(atan2(to.x - from.x, from.y - to.y) / (TAU / dirs.size())), dirs.size())])


## What leads somewhere from here tonight, the nearest to his hand first: [{id, kind, args, place, pos (Vector2)}]. The wild place is told
## through the rumours' own book (ValleyRumours.tell), so that the map and the journal have it as any other.
func roads(tl: TownLife, lv: Node, tw: SettlementCrowd.Town) -> Array:
	var out: Array = []
	var sc := SettlementTalk.crowd_of(lv)
	if tw == null or sc == null:
		return out
	var c: Vector2 = tw.rec["pos"]
	var hb := ValleyHamlets.book(lv)
	var slot := TownLife._slot(lv)
	var near: Array = sc.towns.filter(func(t: SettlementCrowd.Town) -> bool: return t != tw and int(t.rec.get("settlement_id", 0)) != 0)
	near.sort_custom(func(a: SettlementCrowd.Town, b: SettlementCrowd.Town) -> bool: return (a.rec["pos"] as Vector2).distance_squared_to(c) < (b.rec["pos"] as Vector2).distance_squared_to(c))
	if hb != null and ValleyHamlets.of(lv) != null:
		var run := hb.run_of(slot, String(tw.rec.get("hamlet_id", "")))
		if HamletBook.open(run) and String(run["state"]) != "asked":
			out.append({"id": "here:" + String(run["hid"]), "kind": "matter_here", "args": {"hint": HamletBook.hint(run)}, "place": "", "pos": ValleyHamlets._workhouse(tw.rec, run)["at"]})
		for t: SettlementCrowd.Town in near.slice(0, 3):
			var m := HamletBook.matter_for(t.rec, int(TownLife._seed(lv.get(&"session"))))
			if not m.is_empty() and String(hb.run_of(slot, String(t.rec["hamlet_id"])).get("state", "posted")) == "posted":
				out.append({"id": "there:" + String(t.rec["hamlet_id"]), "kind": "matter_there", "args": {"village": t.rec["name"], "dir": _dir(c, t.rec["pos"]), "breath": m["breath"]},
					"place": String(t.rec["name"]), "pos": t.rec.get("arrival", t.rec["pos"])})
	var seed := TownLife._seed(lv.get(&"session"))
	for t2: SettlementCrowd.Town in near.slice(0, 3):
		var sid := TownCity.sid_of(t2)
		var left := TownBoard.market_in(seed, tl.town_of(lv, sid), TownLife.today(lv))
		if int((TownHorses.doc().get("many", {}) as Dictionary).get(String(t2.rec.get("tier", "")), 0)) > 0 and left >= 1 and left <= int(TavernEvening.num("market_days")) and tl.crises_at(lv, sid).is_empty():
			out.append({"id": "market:%s:%d" % [sid, TownLife.today(lv) + left], "kind": "market", "args": {"village": t2.rec["name"], "dir": _dir(c, t2.rec["pos"]), "when": _when(left)},
				"place": String(t2.rec["name"]), "pos": t2.rec.get("arrival", t2.rec["pos"])})
			break
	out.append({"id": "place", "kind": "place", "args": {}, "place": "", "pos": Vector2.INF})
	return out


func _next_road(tl: TownLife, lv: Node, _biz: Dictionary, tw: SettlementCrowd.Town, rec: Dictionary) -> Dictionary:
	var old := {}                                     # what was told last night comes last tonight
	var last: Array = (rec.get("last", {}) as Dictionary).get("road", [])
	for r: Dictionary in roads(tl, lv, tw):
		if r["id"] in (rec["road"] as Array):
			continue
		if not r["id"] in last:
			return r
		if old.is_empty():
			old = r
	return old


func _tell_road(tl: TownLife, lv: Node, biz: Dictionary, tw: SettlementCrowd.Town, who: Array, rec: Dictionary) -> Dictionary:
	var r := _next_road(tl, lv, biz, tw, rec)
	if r.is_empty() or who.is_empty():
		return {"ok": false, "text": ""}
	# Whoever tells it could show him the way: a grown one without a trade first.
	var grown := who.filter(func(s: Dictionary) -> bool: return String(s["age"]) != "elder" and String(s["why"]) != "stall" and String(s["why"]) != "work")
	var teller: Dictionary = (grown if not grown.is_empty() else who)[posmod((rec["road"] as Array).size() + int(rec["night"]), (grown if not grown.is_empty() else who).size())]
	(rec["road"] as Array).append(r["id"])
	var args: Dictionary = (r["args"] as Dictionary).merged({"who": teller["name"]})
	var slot := TownLife._slot(lv)
	var pos: Vector2 = r["pos"]
	var place := String(r["place"])
	if String(r["kind"]) == "place":
		var ru := ValleyLife.of(lv).provider(ValleyRumours.PROVIDER) as ValleyRumours
		var got := ru.tell(lv, {"kind": "townsfolk", "honest": true, "id": "evening:" + String(teller["key"]), "name": teller["name"], "pos": biz["pos"]}) if ru != null else {}
		if String(got.get("line", "")) == "":
			return {"ok": false, "text": TavernEvening.word("road_done")}
		args["line"] = _bare(String(got["line"]))
		var sb := ru.subject_by_id(lv, String(got.get("subject", ""))) if got.has("subject") else {}
		if not sb.is_empty():
			pos = Vector2((sb["pos"] as Vector3).x, (sb["pos"] as Vector3).z)
			place = String(sb["name"])
	elif String(r["kind"]) != "matter_here":
		var mk := MapKnowledge.of(lv.get(&"session"))
		mk.mark(slot, {"id": PART + ":" + String(r["id"]), "kind": "rumour", "pos": Vector3(pos.x, 0.0, pos.y), "words": "%s: %s" % [place, String(args.get("breath", args.get("when", "")))],
			"source": String(teller["name"]), "truth": "true", "state": "rumoured", "tick": ValleyRumours._tick(lv)})
	if place != "" and not bool(teller["keeper"]) and pos.is_finite() and pos.distance_to(tw.rec["pos"]) < TavernEvening.num("guide_far_m") and String(teller["age"]) != "elder":
		rec["offer"] = {"house": String(biz["building_id"]), "key": teller["key"], "name": teller["name"], "place": place, "pos": [roundi(pos.x), roundi(pos.y)]}
	return {"ok": true, "text": ChronicleFormat.capitalize_sentences(TavernEvening.line("road", String(r["kind"]), int(rec["night"]), args)), "kind": r["kind"], "place": place, "pos": pos}


## A line without the marks of speech round it: it stands in somebody's speech already.
static func _bare(s: String) -> String:
	return s.strip_edges().trim_prefix("\"").trim_suffix("\"")


# ------------------------------------------------------------------ the morning: a word given is kept

func _promise(lv: Node, rec: Dictionary) -> String:
	var o: Dictionary = rec.get("offer", {})
	if o.is_empty():
		return ""
	var g := o.duplicate()
	var h := TownLife.hour_of(lv)
	g.merge({"sid": String(rec["sid"]), "day": TownLife.today(lv) + (0 if h < TavernEvening.num("guide_from") else 1), "done": false})
	rec["guide"] = g
	rec.erase("offer")
	_keep_word(lv)
	return TavernEvening.word("guide_said", {"who": g["name"], "from": ValleyRest.clock_text(int(TavernEvening.num("guide_from")) * 60), "until": ValleyRest.clock_text(int(TavernEvening.num("guide_until")) * 60)})


## He is by the door in the hours he said, on that day; after it, or once he has been met, his day is his own.
func _keep_word(lv: Node) -> void:
	var sc := SettlementTalk.crowd_of(lv)
	if sc == null:
		return
	var g: Dictionary = _rec(lv)["guide"]
	var sid := int(String(g.get("sid", "s0")).trim_prefix("s"))
	var today := TownLife.today(lv)
	var on := not g.is_empty() and not bool(g["done"]) and (int(g["day"]) == today or (int(g["day"]) == today + 1 and TownLife.hour_of(lv) >= 21.0)) \
		and not (int(g["day"]) == today and TownLife.hour_of(lv) >= TavernEvening.num("guide_until"))
	for tw: SettlementCrowd.Town in sc.towns:
		var id := int(tw.rec.get("settlement_id", 0))
		var tap := String(g.get("house", VillageDay.tap_of(tw.cast))) if on and id == sid else ""
		var want := {String(g["key"]): [[int(TavernEvening.num("guide_from")) - 1, int(TavernEvening.num("guide_until")), "queue", tap]]} if tap != "" else {}
		if tw.asked != want:
			sc.ask_out(id, want)


## Him who waits by the door now: {at}, {} when nobody does.
func _waiting(lv: Node) -> Dictionary:
	if TavernEvening.doc().is_empty():
		return {}
	var h := TownLife.hour_of(lv)
	if h < 5.0 or h >= TavernEvening.num("guide_until") + 0.5:
		return {}
	var g: Dictionary = _rec(lv)["guide"]
	if g.is_empty() or bool(g["done"]) or int(g["day"]) != TownLife.today(lv):
		return {}
	var a := SettlementTalk.crowd_of(lv).agent(String(g["key"])) if SettlementTalk.crowd_of(lv) != null else null
	return {"at": a.pos2, "agent": a} if a != null and a.phase == SettlementCrowd.PH_AT and a.place_kind == "queue" else {}


func _meet(tl: TownLife, lv: Node) -> void:
	var g: Dictionary = _rec(lv)["guide"]
	var at := _waiting(lv)
	if at.is_empty():
		return
	var slot := TownLife._slot(lv)
	var to := Vector2(float(g["pos"][0]), float(g["pos"][1]))
	var from: Vector2 = at["at"]
	var far := from.distance_to(to)
	var way := TavernEvening.word("way_near" if far < 500.0 else ("way_mid" if far < 1600.0 else "way_far"), {"dir": _dir(from, to)})
	var who := _first(String(g["name"]))
	g["done"] = true
	preload("res://ui/map/chart_source.gd").set_pin(lv, slot, to, TavernEvening.word("met_pin", {"place": String(g["place"]), "who": who}))
	tl._needs(lv, slot, {"kind": "food", "nutrition": 20.0})
	TownMemory.note(lv.get(&"session"), slot, int(String(g["sid"]).trim_prefix("s")), String(g["name"]), "met")
	last_said = TavernEvening.word("met_said", {"who": who, "way": way.left(1).to_upper() + way.substr(1)})
	tl.open_part_page(lv, {"bid": PART + ":" + String(g["key"]), "sid": String(g["sid"]), "kind": "", "name": "", "keeper": ""}, PART, {"title": TavernEvening.word("met_title", {"who": g["name"]}), "subtitle": String(g["place"]),
		"body": last_said, "facts": [], "choices": [{"id": "leave", "text": TavernEvening.word("met_go"), "enabled": true, "hint": ""}], "show_hints": false})


# ------------------------------------------------------------------ a song, an old story

func _song(tl: TownLife, lv: Node, biz: Dictionary, tw: SettlementCrowd.Town, singer: Dictionary, night: int) -> String:
	var m := ValleyTownHouse.matters(lv, {"id": int(tw.rec.get("settlement_id", 0)), "town": String(tw.rec.get("name", ""))})
	var names: Dictionary = (m["names"] as Dictionary).merged({"town": String(tw.rec.get("name", ""))})
	var why: Array = (m["reasons"] as Array).map(func(r: Variant) -> String: return String(r)) + tl.crises_at(lv, String(biz["sid"]))
	var plain: Array = []
	var pick := {}
	for s: Dictionary in TavernEvening.list("songs"):
		if (s["if"] as Array).is_empty():
			plain.append(s)
		elif pick.is_empty() and (s["if"] as Array).any(func(k: Variant) -> bool: return String(k) in why) and (not String(s["title"]).contains("{enemy}") or String(names.get("enemy", "")) != ""):
			pick = s
	if pick.is_empty() or posmod(night, 2) == 1:            # their own trouble every second night, no oftener
		@warning_ignore("integer_division")
		pick = plain[posmod(night / 2, plain.size())]
	TownLifeLog.of(lv.get(&"session")).add_fame(TownLife._slot(lv), String(biz["sid"]), 1)
	var said := TavernEvening.list("song_said")
	return "%s\n\n%s\n%s" % [VoiceWords.fill(String(said[posmod(night, said.size())]), {"who": singer["name"]}), VoiceWords.fill(String(pick["title"]), names),
		"\n".join(PackedStringArray((pick["lines"] as Array).map(func(l: Variant) -> String: return VoiceWords.fill(String(l), names))))]


## Something the Chronicle has of this very place, older than a season, no secret; what was heaviest is told most. Where nothing ever
## happened, of the nearest place where something did, and he says so.
## What the Chronicle writes, as somebody says it: whole sentences, no counters of its own ("(strike 2)").
static func told_as(text: String, tick: int) -> String:
	var row := ChronicleFormat.parse_event_line(text, tick)
	return ValleyWarCampaign._sentence(ChronicleFormat.prose(String(row.get("tag", "")), String(row.get("body", text))))


func _tale(lv: Node, tw: SettlementCrowd.Town, teller: Dictionary, night: int) -> String:
	var ch: Variant = (lv.get(&"session") as Object).get(&"chronicle")
	var by := {}                      # settlement -> [[importance, days, event, text]]
	if ch is Object and ch != null and (ch as Object).has_method(&"events_since"):
		var now := int((ch as Object).call(&"get_tick"))
		var kinds := {}
		for k: Variant in TavernEvening.list("tale_events"):
			kinds[PeopleEnums.EVENT_KINDS.find(StringName(String(k)))] = true
		for ev: Dictionary in (ch as Object).call(&"events_since", maxi(0, int((ch as Object).call(&"event_count")) - int(TavernEvening.num("tale_back"))), 0.0, false):
			@warning_ignore("integer_division")
			var days := (now - int(ev.get("tick", 0))) / 1440
			if kinds.has(int(ev.get("kind", 0))) and int(ev.get("place", 0)) != 0 and not bool(ev.get("secret", false)) and days > 90:
				(by.get_or_add(int(ev["place"]), []) as Array).append([float(ev.get("importance", 0.0)), days, int(ev.get("id", 0)), String(ev.get("text", "")), int(ev.get("tick", 0))])
	var own := int(tw.rec.get("settlement_id", 0))
	var at := own if by.has(own) else 0
	var where := ""
	if at == 0:
		var near: Array = SettlementTalk.crowd_of(lv).towns.filter(func(t: SettlementCrowd.Town) -> bool: return by.has(int(t.rec.get("settlement_id", 0))))
		near.sort_custom(func(a: SettlementCrowd.Town, b: SettlementCrowd.Town) -> bool: return (a.rec["pos"] as Vector2).distance_squared_to(tw.rec["pos"]) < (b.rec["pos"] as Vector2).distance_squared_to(tw.rec["pos"]))
		var home := AwayTown.home_of(lv)
		if not near.is_empty():
			at = int((near[0] as SettlementCrowd.Town).rec["settlement_id"])
			where = String((near[0] as SettlementCrowd.Town).rec["name"])
		elif by.has(home):
			at = home
			for t2: Dictionary in (ch as Object).call(&"get_settlements"):
				if int(t2.get("id", 0)) == home:
					where = String(t2.get("name", ""))
	if at == 0 or (at != own and where == ""):
		var none := TavernEvening.list("tale_none")
		return VoiceWords.fill(String(none[posmod(night, none.size())]), {"who": teller["name"]})
	var rows: Array = by[at]
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or (a[0] == b[0] and a[2] > b[2]))
	var r: Array = rows[posmod(night, mini(rows.size(), 12))]
	@warning_ignore("integer_division")
	var years := int(r[1]) / 360
	var when: Dictionary = TavernEvening.doc()["tale_when"]
	var said := TavernEvening.list("tale_said" if at == own else "tale_there")
	return VoiceWords.fill(String(said[posmod(night, said.size())]), {"who": teller["name"], "text": told_as(String(r[3]), int(r[4])), "village": where,
		"when": VoiceWords.fill(String(when["season" if years < 1 else ("year" if years < 45 else "life")]), {"years": years})})


# ------------------------------------------------------------------ the dice

func _play(tl: TownLife, lv: Node, biz: Dictionary, who: Array, rec: Dictionary, what: String) -> bool:
	var g: Dictionary = rec["game"] if TavernEvening.sound(rec["game"]) else {}
	var stake := _stake(biz)
	var slot := TownLife._slot(lv)
	var ok := true
	match what:
		"play":
			if g.is_empty():
				if who.is_empty() or int(rec["rounds"]) >= int(TavernEvening.num("rounds")) or TownLife.money_of(lv.get(&"session"), slot) < stake:
					_page(tl, lv, biz, "")
					return false
				tl.pay(lv, -stake)
				var ent := int(tl.town_of(lv, String(biz["sid"])).get("entity", 0))
				var from := posmod(int(rec["night"]), who.size())
				var them: Array = range(mini(who.size(), int(TavernEvening.num("at_table")))).map(func(i: int) -> Dictionary: return who[(from + i) % who.size()])
				g = TavernEvening.begin(TownLife._seed(lv.get(&"session")), ent, int(rec["night"]), int(rec["rounds"]), them, stake)
				rec["rounds"] = int(rec["rounds"]) + 1
				for s0: Dictionary in them:                              # whoever has thrown dice with him knows him again
					_minds(lv, _town(lv, String(biz["sid"])), String(s0["name"]), "met")
		"throw":
			ok = TavernEvening.throw(g) > 0 if not g.is_empty() else false
		"hold":
			if not g.is_empty():
				TavernEvening.hold(g)
	if g.is_empty():
		_page(tl, lv, biz, "")
		return false
	rec["game"] = g
	var ended := ""
	if TavernEvening.over(g):
		var w := TavernEvening.won(g)
		if String(w["key"]) == TavernEvening.ME:
			tl.pay(lv, int(w["pot"]))
			rec["won"] = int(rec["won"]) + int(w["pot"]) - stake
			var beaten: Array = (g["seats"] as Array).filter(func(s: Dictionary) -> bool: return String(s["key"]) != TavernEvening.ME)
			ended = TavernEvening.word("dice_won", {"pot": w["pot"], "money": _money(), "who": _first(String(beaten[0]["name"]))})
		elif String(w["key"]) == "":
			tl.pay(lv, stake)
			ended = TavernEvening.word("dice_all_out")
		else:
			rec["won"] = int(rec["won"]) - stake
			ended = TavernEvening.word("dice_lost", {"who": _first(String(w["name"])), "sum": w["sum"]})
		rec["game"] = {}
		tl._pass_time(lv, int(TavernEvening.num("round_min")))
	_dice_page(tl, lv, biz, g, rec, ended)
	return ok


static func _money() -> String:
	return String(TownCatalog.top().get("money_word", ""))


func _dice_page(tl: TownLife, lv: Node, biz: Dictionary, g: Dictionary, rec: Dictionary, ended: String) -> void:
	var lines := PackedStringArray()
	var lead := {}
	for i in mini(int(g["at"]), (g["seats"] as Array).size()):
		var s: Dictionary = g["seats"][i]
		var me := String(s["key"]) == TavernEvening.ME
		var v := {"who": _first(String(s["name"])), "throws": ", ".join(PackedStringArray((s["throws"] as Array).map(func(t: Variant) -> String: return str(int(t))))), "sum": int(s["sum"])}
		lines.append(TavernEvening.word(("dice_me_" if me else "dice_") + ("out" if int(s["sum"]) <= 0 else "kept"), v))
		if int(s["sum"]) > int(lead.get("sum", 0)):
			lead = v
	var stake := int(g["stake"])
	var choices: Array = []
	if ended != "":
		lines.append("")
		lines.append(ended)
		var on := int(rec["rounds"]) < int(TavernEvening.num("rounds")) and TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)) >= stake
		choices.append(_choice("play", TavernEvening.word("again", {"stake": stake, "money": _money()}), "" if on else TavernEvening.word("play_done"), on))
		choices.append(_choice("table", TavernEvening.word("from_dice")))
	else:
		var mine := TavernEvening.mine(g)
		var had := TavernEvening.so_far(mine)
		lines.append(TavernEvening.word("dice_beat", lead) if not lead.is_empty() else TavernEvening.word("dice_none_yet"))
		lines.append(TavernEvening.word("dice_me_first") if had == 0 else TavernEvening.word("dice_me_now", {"throws": ", ".join(PackedStringArray((mine["throws"] as Array).map(func(t: Variant) -> String: return str(int(t))))), "sum": had}))
		choices.append(_choice("throw", TavernEvening.word("throw" if had > 0 else "throw_first"), TavernEvening.word("throw_hint")))
		if had > 0:
			choices.append(_choice("hold", TavernEvening.word("hold", {"sum": had}), TavernEvening.word("hold_hint")))
	last_said = "\n".join(lines)
	tl.open_part_page(lv, biz, PART, {"title": TavernEvening.word("dice_title"), "subtitle": TavernEvening.word("dice_sub", {"n": (g["seats"] as Array).size(), "pot": stake * (g["seats"] as Array).size(), "money": _money()}),
		"body": last_said, "facts": [{"k": TavernEvening.word("fact_money"), "v": "%d %s" % [TownLife.money_of(lv.get(&"session"), TownLife._slot(lv)), _money()]}], "choices": choices, "show_hints": true})
