extends RefCounted
## What the map page shows of the walked valley for one player slot, read from the world when asked:
## {ground (chart_ground.gd), places (chart_canvas.gd rows), hero, goal, pins, fog (Texture2D)}.

const Ground := preload("res://ui/map/chart_ground.gd")
const QuestGoal := preload("res://quests/quest_goal.gd")
const LANDMARK_ID0 := 8001


static func words(key: String) -> String:
	return UiPanelModel.shared_strings().tr_key("screen.map." + key)


static func read(lv: Node, slot: int, sites: Array) -> Dictionary:
	var w := lv.get(&"world") as ValleyWorld
	var s: Object = lv.get(&"session")
	if w == null or s == null or w.landscape == null:
		return {}
	var mk := MapKnowledge.of(s)
	var out := {"ground": Ground.of(w, "country" if w.region != null else "valley"), "places": places(lv, slot, sites), "hero": {}, "goal": {}, "pins": [], "fog": fog(mk, slot)}
	out["ground_near"] = out["ground"]
	var hero: Variant = lv.get(&"player_actor")
	if is_instance_valid(hero):
		var p := (hero as Node3D).global_position
		var level := ValleyWorld.dungeon_slot_at(p)
		if level >= 0:
			p = w.dungeon_entrance_world()                # below: he stands under its mouth
		var pc: Variant = lv.get(&"player_ctrl")
		if w.region != null and maxf(absf(p.x), absf(p.z)) < 240.0:
			out["ground_near"] = Ground.of(w, "valley")      # at home the finer sheet
		out["hero"] = {"at": Vector2(p.x, p.z), "yaw": float((pc as Object).get(&"cam_yaw")) if pc is Object else 0.0, "below": level >= 0}
	var ps: Variant = lv.get(&"prefs_store")
	if not (ps is ClientPrefsStore) or bool((ps as ClientPrefsStore).get_pref(slot, "gameplay.quest_marks")):
		var g := QuestGoal.goal(lv, slot)
		if not g.is_empty():
			var gp: Vector3 = g["pos"]
			if ValleyWorld.in_dungeon(gp):
				gp = w.dungeon_entrance_world()
			out["goal"] = {"at": Vector2(gp.x, gp.z), "title": " ".join(PackedStringArray([String(g["title"]), QuestGoal.sleeps(lv, slot)])).strip_edges()}
	var pin := QuestGoal.pin(lv, slot)
	if not pin.is_empty():
		out["pins"] = [{"id": pin["id"], "at": Vector2(pin["pos"].x, pin["pos"].z), "label": String(pin["title"]), "kind": "waypoint"}]
	return out


## The settlements and dungeons of the page's own list where they truly lie, and Belorgard's landmarks. A place he has
## not seen keeps its name to itself (`known` false: a mark without one).
static func places(lv: Node, slot: int, sites: Array) -> Array[Dictionary]:
	var w := lv.get(&"world") as ValleyWorld
	var s: Object = lv.get(&"session")
	var mk := MapKnowledge.of(s)
	var here := int(s.get(&"active_settlement_id"))
	var out: Array[Dictionary] = []
	for row: Dictionary in sites:
		var at := ((row["pos"] as Vector2) - Vector2(0.5, 0.5)) * 2000.0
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
	var marks: Dictionary = w.landscape.landmarks
	var list: Array = ThemeData.table(Ground.TABLE)["landmarks"]          # the most looked-for first: [key, sign, rank]
	for i in list.size():
		var l: Array = list[i]
		if marks.has(l[0]):
			var p: Vector3 = marks[l[0]]
			out.append({"id": LANDMARK_ID0 + i, "name": words("place." + String(l[0])), "at": Vector2(p.x, p.z), "kind": "landmark", "sign": String(l[1]), "rank": int(l[2]),
				"known": mk.is_revealed(slot, p.x, p.z), "crisis": false})
	return out


## Where he has been, one pixel for 16 m, over the frame of the largest country (MapKnowledge.FAR_*; chart_canvas.gd lays it).
static func fog(mk: MapKnowledge, slot: int) -> Texture2D:
	var n := MapKnowledge.GRID
	var st := mk.slot(slot)
	var bits: PackedByteArray = st["fog"]
	var far: PackedByteArray = st.get("fog_far", PackedByteArray())
	var key := StringName("chart_fog_%d" % slot)               # drawn again only when he has seen more
	if mk.has_meta(key) and mk.get_meta(key)[0] == bits and mk.get_meta(key)[1] == far:
		return mk.get_meta(key)[2]
	var px := PackedByteArray()
	px.resize(4 * n * n)
	for i in bits.size():
		var b := bits[i]
		if b != 0:
			for k in 8:
				if (b >> k) & 1 == 1:
					var c := i * 8 + k
					px[(c / n + n / 2) * 2 * n + c % n + n / 2] = 255
	for i in far.size():
		var b := far[i]
		if b != 0:
			for k in 8:
				if (b >> k) & 1 == 1:
					var c := i * 8 + k
					var at := (c / n) * 4 * n + (c % n) * 2      # one of the rim's cells is two by two of these
					for p: int in [at, at + 1, at + 2 * n, at + 2 * n + 1]:
						px[p] = 255
	var tex := ImageTexture.create_from_image(Image.create_from_data(2 * n, 2 * n, false, Image.FORMAT_L8, px))
	mk.set_meta(key, [bits.duplicate(), far.duplicate(), tex])
	return tex


## His own pin: there is one; a new one takes its place. An empty label is only the spot.
static func set_pin(lv: Node, slot: int, at: Vector2, label: String) -> void:
	var mk := MapKnowledge.of(lv.get(&"session"))
	clear_pin(lv, slot)
	mk.pin(slot, Vector3(at.x, 0.0, at.y), label)


static func clear_pin(lv: Node, slot: int) -> void:
	var mk := MapKnowledge.of(lv.get(&"session"))
	for p: Dictionary in (mk.slot(slot)["pins"] as Array).duplicate():
		mk.unpin(slot, int(p["id"]))
