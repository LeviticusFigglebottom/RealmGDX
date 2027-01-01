extends RefCounted
## What the map page shows of the walked valley for one player slot, read from the world when asked:
## {ground (chart_ground.gd), places (chart_canvas.gd rows), hero, goal, pins, marks, fog (Texture2D), sight, seen_pct,
## hearsay, sky}.

const Ground := preload("res://ui/map/chart_ground.gd")
const QuestGoal := preload("res://quests/quest_goal.gd")
const PlaceBook := preload("res://ui/map/place_book.gd")
const LANDS_STEP_M := 80.0
const LANDS_FROM_M := 256.0              # Belorgard's own square has its own names
const LANDMARK_ID0 := 8001
const SAME_SPOT_M := 15.0                # a landmark and the wild place that is it
const MARK_KINDS: Array[String] = ["danger", "harvest", "shelter", "cache", "errand"]      # his own marks
const MARK_APART_M := 8.0                # the same mark nearer than this is the same mark


static func words(key: String) -> String:
	return UiPanelModel.shared_strings().tr_key("screen.map." + key)


static func read(lv: Node, slot: int, sites: Array) -> Dictionary:
	var w := lv.get(&"world") as ValleyWorld
	var s: Object = lv.get(&"session")
	if w == null or s == null or w.landscape == null:
		return {}
	var mk := MapKnowledge.of(s)
	var out := {"ground": Ground.of(w, "country" if w.region != null else "valley"), "places": places(lv, slot, sites), "hero": {}, "goal": {}, "pins": [], "fog": fog(mk, slot)}
	if w.region != null:
		out["finer"] = func(view: Rect2) -> Array[RefCounted]: return Ground.finer(w, view)      # one map: closer, it is drawn in a finer hand
	out["houses"] = houses(lv, slot)
	var hero: Variant = lv.get(&"player_actor")
	if is_instance_valid(hero):
		var p := (hero as Node3D).global_position
		var level := ValleyWorld.dungeon_slot_at(p)
		if level >= 0:
			p = w.dungeon_entrance_world()                # below: he stands under its mouth
		var pc: Variant = lv.get(&"player_ctrl")
		out["hero"] = {"at": Vector2(p.x, p.z), "yaw": float((pc as Object).get(&"cam_yaw")) if pc is Object else 0.0, "below": level >= 0}
	var ps: Variant = lv.get(&"prefs_store")
	if not (ps is ClientPrefsStore) or bool((ps as ClientPrefsStore).get_pref(slot, "gameplay.quest_marks")):
		var g := QuestGoal.goal(lv, slot)
		if not g.is_empty():
			var gp: Vector3 = g["pos"]
			if ValleyWorld.in_dungeon(gp):
				gp = w.dungeon_entrance_world()
			out["goal"] = {"at": Vector2(gp.x, gp.z), "title": " ".join(PackedStringArray([String(g["title"]), QuestGoal.sleeps(lv, slot)])).strip_edges(),
				"name": String(g["title"]), "line": ValleyFirstHour.of(lv).goal() if lv is LivingValley else ""}      # the same sentence as on the screen
	var pin := QuestGoal.pin(lv, slot)
	if not pin.is_empty():
		out["pins"] = [{"id": pin["id"], "at": Vector2(pin["pos"].x, pin["pos"].z), "label": String(pin["title"]), "kind": "waypoint"}]
	if w.region != null:
		out["lands"] = lands(w, mk, slot)
		out["to_come"] = PlaceBook.spots(lv)
		if not (out["hero"] as Dictionary).is_empty():
			var stands: Vector2 = out["hero"]["at"]
			if maxf(absf(stands.x), absf(stands.y)) > LANDS_FROM_M:
				out["land"] = w.get_district_at(Vector3(stands.x, 0.0, stands.y))
	out["marks"] = []
	for n: Dictionary in mk.slot(slot)["notes"]:
		out["marks"].append({"id": int(n["id"]), "at": Vector2(float(n["pos"][0]), float(n["pos"][1])), "label": String(n["text"]), "kind": "mark", "sign": String(n.get("kind", ""))})
	if not (out["hero"] as Dictionary).is_empty() and not bool(out["hero"]["below"]):
		out["sight"] = sight(lv, mk, slot, out["hero"]["at"])
	out["seen_pct"] = seen_pct(mk, slot, out["ground"].get(&"rect"))
	out["hearsay"] = (out["places"] as Array).filter(func(p: Dictionary) -> bool: return String(p.get("state", "")) == "heard").size()      # what he has only heard of: the pale signs
	out["sky"] = sky_words(lv, w)
	return out


## How far he sees from where he stands: farther from a height, less far in thick weather. `fresh`: ground in it that his
## chart does not have yet.
static func sight(lv: Node, mk: MapKnowledge, slot: int, at: Vector2) -> Dictionary:
	var eyes := ValleyRumours._provider(lv, ValleyRumours.PROVIDER) as ValleyRumours
	var h := eyes._ground_y(lv, at.x, at.y) - eyes._ground_y(lv, 0.0, 0.0)
	var o: Variant = lv.get(&"hud_orchestrator")
	var air := float(CartographySim.WEATHER_VISIBILITY_BPS.get(o._current_weather_state_for_sims(), 10000) if o != null else 10000) / 10000.0
	var m := ValleyRumours.lookout_m(lv, eyes.view_m(h)) * air
	return {"m": m, "thick": air < 0.9, "fresh": mk.unseen(slot, Vector3(at.x, 0.0, at.y), m)}


## He stops and looks about him: all he sees from here is on his chart.
static func survey(lv: Node, slot: int) -> int:
	var hero: Variant = lv.get(&"player_actor")
	if not is_instance_valid(hero) or ValleyWorld.dungeon_slot_at((hero as Node3D).global_position) >= 0:
		return 0
	var mk := MapKnowledge.of(lv.get(&"session"))
	var p := (hero as Node3D).global_position
	return mk.reveal(slot, p, float(sight(lv, mk, slot, Vector2(p.x, p.z))["m"]))


## How much of the sheet he has seen, in hundredths; counted again only when he has seen more.
static func seen_pct(mk: MapKnowledge, slot: int, rect: Rect2) -> int:
	var key := StringName("chart_seen_%d" % slot)
	var want := [mk.revealed_cells(slot), rect]
	if mk.has_meta(key) and mk.get_meta(key)[0] == want:
		return mk.get_meta(key)[1]
	var c := mk.seen_in(slot, rect)
	var pct := clampi(roundi(100.0 * c[0] / maxi(1, c[1])), int(c[0] > 0), 100 if c[0] == c[1] else 99)
	mk.set_meta(key, [want, pct])
	return pct


## The sky in one line: the moon and the weather, the stars on a clear night, an omen when there is one, the tide where
## there is a sea.
static func sky_words(lv: Node, w: ValleyWorld) -> String:
	var o: Variant = lv.get(&"hud_orchestrator")
	if o == null:
		return ""
	var sim: AstronomyOmensSim = o.ensure_astronomy_sim()
	var eph := sim.get_current_ephemeris()
	var moon := String(eph.get("lunar_phase", "full_moon")).replace("_", " ")
	if not moon.contains("moon"):
		moon += " moon"
	var sky := String(eph.get("weather", "clear"))
	var said: Array[String] = [words("sky").format({"moon": moon.left(1).to_upper() + moon.substr(1), "sky": words("sky." + sky)})]
	if bool(eph.get("sky_clear_for_stargazing", false)):
		var stars: Array[String] = []
		for z: Variant in eph.get("zenith_constellations", []):
			var nm := sim.get_constellation_cultural_name(String(z), o._current_culture_for_sims())
			if nm != "":
				stars.append(nm)
		if not stars.is_empty():
			said.append(words("sky_stars").format({"stars": ", ".join(stars)}))
	var ev: Dictionary = eph.get("events", {})
	for k: String in ["blood_moon", "solar_eclipse", "comet_passage"]:
		if bool(ev.get("is_" + k, false)):
			said.append(words("sky." + k).format({"name": String(ev.get("comet_name", ""))}))
	if has_sea(w):
		said.append(words("tide." + ("low" if bool((eph.get("tide", {}) as Dictionary).get("shallow_bar_passable", false)) else "high")))
	return " ".join(said)


static func has_sea(w: ValleyWorld) -> bool:
	var g: Variant = w.region.design.get(&"great_water") if w.region != null and w.region.design != null else null
	return g is Dictionary and String((g as Dictionary).get("kind", "")) == "sea"


## The settlements and dungeons of the page's own list where they truly lie, and Belorgard's landmarks. A place he has
## not seen keeps its name to itself (`known` false: a mark without one).
static func places(lv: Node, slot: int, sites: Array) -> Array[Dictionary]:
	var w := lv.get(&"world") as ValleyWorld
	var s: Object = lv.get(&"session")
	var mk := MapKnowledge.of(s)
	var here := int(s.get(&"active_settlement_id"))
	var out: Array[Dictionary] = []
	for row: Dictionary in sites:
		var at: Vector2 = row.get("pos_m", ((row["pos"] as Vector2) - Vector2(0.5, 0.5)) * 2000.0)
		var kind := String(row["kind"])
		if kind == "dungeon":
			at = Vector2(w.barrow_pos.x, w.barrow_pos.z)
		elif w.region != null:
			for h: Dictionary in w.hamlet_places:
				if int(h["settlement_id"]) == int(row["id"]):
					at = h["pos"]
		elif int(row["id"]) == here:
			at = Vector2.ZERO                               # the village he is in is the ground he walks
		elif kind != "settlement":
			continue                                        # a name with no ground in this world
		out.append({"id": int(row["id"]), "name": String(row["name"]), "at": at, "kind": "town" if kind == "settlement" else kind,
			"rank": 0 if kind == "settlement" else 1, "known": kind == "settlement" or mk.is_revealed(slot, at.x, at.y), "crisis": bool(row.get("has_crisis", false))})
	var wild := PlaceBook.rows(lv, slot)
	var marks: Dictionary = w.landscape.landmarks
	var list: Array = ThemeData.table(Ground.TABLE)["landmarks"]          # the most looked-for first: [key, sign, rank]
	for i in list.size():
		var l: Array = list[i]
		if marks.has(l[0]):
			var p: Vector3 = marks[l[0]]
			var same := wild.find_custom(func(r: Dictionary) -> bool: return float(r["area"]) == 0.0 and (r["at"] as Vector2).distance_to(Vector2(p.x, p.z)) < SAME_SPOT_M)
			if String(l[1]) != "":
				same = -1                                   # the inn and the smithy are themselves
			if same >= 0 and bool(wild[same]["known"]):
				continue                                    # the place says more than the landmark
			if same >= 0:
				wild.remove_at(same)
			out.append({"id": LANDMARK_ID0 + i, "name": words("place." + String(l[0])), "at": Vector2(p.x, p.z), "kind": "landmark", "sign": String(l[1]), "rank": int(l[2]),
				"known": mk.is_revealed(slot, p.x, p.z), "crisis": false})
	out.append_array(wild)
	out.append_array(PlaceBook.calls(lv, slot))
	return out


## The houses of trade by what they are for: [{at, text ("Bakery"), word ("The Warm Loaf, a bakery")}], those on ground he has seen.
## Asked of the towns' own cards, so the chart, the door and the keeper tell of one house.
static func houses(lv: Node, slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var life := ValleyLife.of(lv)
	var tl := (life.provider("townlife") if life != null else null) as TownLife
	if tl == null:
		return out
	var mk := MapKnowledge.of(lv.get(&"session"))
	for t: Dictionary in tl.towns(lv):
		for b: Dictionary in t["businesses"]:
			var p: Vector3 = b["pos"]
			var noun := String((TownCatalog.kind(String(b["kind"])).get("words", {}) as Dictionary).get("noun", ""))
			if noun != "" and mk.is_revealed(slot, p.x, p.z):
				out.append({"at": Vector2(p.x, p.z), "text": noun.left(1).to_upper() + noun.substr(1), "word": words("house").format({"name": b["name"], "use": noun})})
	return out


## The names of the stretches of country and of the highroads (RegionNames, as the banner says them) of which he has seen
## something, each once, about the middle of what he has seen of it.
static func lands(w: ValleyWorld, mk: MapKnowledge, slot: int) -> Array[Dictionary]:
	var d := w.region.design
	if not d.has_meta(&"chart_land_names"):
		w.get_district_at(Vector3(LANDS_FROM_M * 2.0, 0.0, 0.0))        # the names are made on the first asking
		var nm: RegionNames = w._region_names
		var by := {}                                    # name -> {road, spots}
		var n := floori(d.half / LANDS_STEP_M)
		for j in range(-n, n + 1):
			for i in range(-n, n + 1):
				var p := Vector2(i, j) * LANDS_STEP_M
				if maxf(absf(p.x), absf(p.y)) > LANDS_FROM_M:
					_land_spot(by, nm, p, false)
		var rs := w.region.roadside
		for id: String in (rs.road_poly if rs != null else {}):
			for p: Vector2 in rs.road_poly[id]:
				if maxf(absf(p.x), absf(p.y)) > LANDS_FROM_M:
					_land_spot(by, nm, p, true)
		var towns: Array = nm.places.map(func(h: Dictionary) -> String: return String(h["name"]))
		for t: String in towns:
			by.erase(t)
		d.set_meta(&"chart_land_names", by)
	var out: Array[Dictionary] = []
	var by2: Dictionary = d.get_meta(&"chart_land_names")
	for name: String in by2:
		var seen: Array = (by2[name]["spots"] as Array).filter(func(p: Vector2) -> bool: return mk.is_revealed(slot, p.x, p.y))
		if seen.is_empty():
			continue
		var mid: Vector2 = seen.reduce(func(a: Vector2, b: Vector2) -> Vector2: return a + b, Vector2.ZERO) / seen.size()
		seen.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(mid) < b.distance_squared_to(mid))
		out.append({"at": seen[0], "name": name, "road": by2[name]["road"]})
	return out


static func _land_spot(by: Dictionary, nm: RegionNames, p: Vector2, road: bool) -> void:
	var name := nm.name_at(p.x, p.y)
	if road != nm._list("highroad").has(name):
		return
	if not by.has(name):
		by[name] = {"road": road, "spots": []}
	by[name]["spots"].append(p)


static func fog(mk: MapKnowledge, slot: int) -> Texture2D:
	var n := MapKnowledge.GRID
	var bits: PackedByteArray = mk.slot(slot)["fog"]
	var key := StringName("chart_fog_%d" % slot)               # drawn again only when he has seen more
	if mk.has_meta(key) and mk.get_meta(key)[0] == bits:
		return mk.get_meta(key)[1]
	var px := PackedByteArray()
	px.resize(n * n)
	for i in bits.size():
		var b := bits[i]
		if b != 0:
			if b == 255:
				px.encode_u64(i * 8, -1)
				continue
			for k in 8:
				if (b >> k) & 1 == 1:
					px[i * 8 + k] = 255
	var tex := ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_L8, px))
	mk.set_meta(key, [bits.duplicate(), tex])
	return tex


## His own pin: there is one; a new one takes its place. An empty label is only the spot.
static func set_pin(lv: Node, slot: int, at: Vector2, label: String) -> void:
	var mk := MapKnowledge.of(lv.get(&"session"))
	clear_pin(lv, slot)
	mk.pin(slot, Vector3(at.x, 0.0, at.y), label)


## His mark of this kind where he stands; the same mark on the same spot is laid once.
static func set_mark(lv: Node, slot: int, kind: String) -> void:
	var hero: Variant = lv.get(&"player_actor")
	if not (kind in MARK_KINDS) or not is_instance_valid(hero):
		return
	var mk := MapKnowledge.of(lv.get(&"session"))
	var p := (hero as Node3D).global_position
	for n: Dictionary in (mk.slot(slot)["notes"] as Array).duplicate():
		if String(n.get("kind", "")) == kind and Vector2(float(n["pos"][0]) - p.x, float(n["pos"][1]) - p.z).length() < MARK_APART_M:
			mk.unpin(slot, int(n["id"]))
	mk.note(slot, p, words("mark." + kind), ValleyRumours._tick(lv), kind)


static func clear_mark(lv: Node, slot: int, id: int) -> void:
	MapKnowledge.of(lv.get(&"session")).unpin(slot, id)


static func clear_pin(lv: Node, slot: int) -> void:
	var mk := MapKnowledge.of(lv.get(&"session"))
	for p: Dictionary in (mk.slot(slot)["pins"] as Array).duplicate():
		mk.unpin(slot, int(p["id"]))
