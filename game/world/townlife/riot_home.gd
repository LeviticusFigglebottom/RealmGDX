class_name RiotHome
extends RefCounted
## Cloud PR (the lead, 31 December: "in his own town people must be seen"): who stands before the granary of the player's own town while it has
## risen. Its nineteen by name all have their post, so these are others of the town's people: the Chronicle's own commoners (TownFolk.commoners),
## with their names, their age and their sex, by the rising's own number; nobody whose name somebody of the town's cast bears, nobody of the player's
## name. Three of them wear the watch's coat. Pure but for the reading; TownRiot has them drawn (StandIns), spoken to and struck at.

const ValleyDeedsT := preload("res://scenes/valley/valley_deeds.gd")
const POSES: Array[StringName] = [&"idle_look", &"idle_look", &"lean_rest", &"talk", &"idle_look", &"warm_hands"]
const LOT := 0x5758


## [{key, name, age, sex, watch, seed, pos (Vector2), yaw, pose}], the speaker first, then the watch; [] while the streets are not known yet.
## `voice` (TownRiot.own_voice): whoever speaks for them stands before the others, `speaks` and `own`.
static func folk(lv: Node, sid: int, eid: int, voice := {}) -> Array:
	var s: Object = lv.get(&"session")
	var ai: Variant = lv.get(&"ai_director")
	var nav: Variant = (ai as Object).get(&"nav") if ai is Object and is_instance_valid(ai) else null
	var res: Variant = (ai as Object).get(&"residents") if ai is Object and is_instance_valid(ai) else null
	var ru := RiotCrew.rules()
	if not (nav is TownNav) or not (res is ValleyResidents) or ru.is_empty():
		return []
	var taken := {}
	for a: ValleyResidents.Agent in (res as ValleyResidents).agents:
		taken[a.speaker.get_slice(" ", 0)] = true
	var can: Array = []
	for c: Dictionary in TownFolk.commoners(s.get(&"chronicle"), sid, []):
		var first := String(c["name"]).get_slice(" ", 0)
		if int(c["age"]) < 16 or taken.has(first) or int(c["id"]) == int(voice.get("id", 0)) or first == String(voice.get("name", "")).get_slice(" ", 0):
			continue
		taken[first] = true                           # and no two of one name among them
		can.append([RealmRng.draw_f01(int(s.get(&"world_seed")) if s.get(&"world_seed") != null else 1, int(c["id"]) & 0x7FFFFFFF, RealmRng.STREAM_PPL_SCHEDULE, LOT, eid & 0x7FFFFFFF), int(c["id"]), c])
	can.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	var pl := place(nav as TownNav)
	var n: Array = ru["people"]
	var want := int(n[0]) + posmod(eid, int(n[1]) - int(n[0]) + 1)
	var out: Array = []
	var free: Array = pl["crowd"]
	if not voice.is_empty() and not free.is_empty():
		var o: Vector2 = pl["face"]
		out.append(voice.merged({"watch": false, "speaks": true, "own": true, "pos": free[0], "yaw": atan2(-o.x, -o.y), "pose": &"talk"}))
		pl["crowd"] = free.slice(1)
	for part: Array in [[pl["watch"], true, int(ru["watch"])], [pl["crowd"], false, want]]:
		for k in mini((part[0] as Array).size(), int(part[2])):
			var i := can.find_custom(func(x: Array) -> bool: return not bool(part[1]) or int((x[2] as Dictionary)["age"]) < 55)
			if i < 0:
				break
			var c: Dictionary = (can.pop_at(i) as Array)[2]
			var d: Vector2 = pl["face"] if bool(part[1]) else -(pl["face"] as Vector2)
			out.append({"key": "riot_home:%d" % int(c["id"]), "name": String(c["name"]), "age": "elder" if int(c["age"]) >= 60 else ("youth" if int(c["age"]) < 20 else "adult"), "sex": String(c["sex"]),
				"watch": bool(part[1]), "seed": int(c["id"]) % 1000003 + 1, "pos": part[0][k], "yaw": atan2(d.x, d.y), "pose": &"guard" if bool(part[1]) else POSES[k % POSES.size()]})
	return out


## The same shape as RiotCrew.place, before the valley's own granary, on ground the town's own people can stand on.
static func place(nav: TownNav) -> Dictionary:
	var g := Vector2(ValleyDeedsT.GRANARY_POS.x, ValleyDeedsT.GRANARY_POS.z)
	var o := (Vector2(15.0, -14.5) - g).normalized()          # its yard (ValleyWorld.anchors granary_yard)
	var at := g
	while nav.box_index_at(at, 0.4) >= 0 and at.distance_to(g) < 12.0:
		at += o * 0.25
	var side := Vector2(-o.y, o.x)
	var free := func(p: Vector2) -> bool: return nav.box_index_at(p, 0.45) < 0
	var guard: Array = []
	for lat: float in [0.0, 1.3, -1.3, 2.6, -2.6]:
		if free.call(at + o * 0.6 + side * lat):
			guard.append(at + o * 0.6 + side * lat)
	var crowd: Array = []
	for row in 8:
		for k in 7 + 2 * (row / 2):
			var lat := ceilf(k / 2.0) * (1.0 if k % 2 == 1 else -1.0) * 1.25 + (0.6 if row % 2 == 1 else 0.0)
			var p := at + o * (3.2 + 1.3 * row - absf(lat) * 0.18) + side * lat
			if free.call(p):
				crowd.append(p)
	return {"at": at, "face": o, "watch": guard, "crowd": crowd}


## As NpcAssembler and StandIns want him described.
static func person(f: Dictionary) -> Dictionary:
	return {"named": f["key"], "person_seed": int(f["seed"]), "lineage_seed": int(f["seed"]) % 9973 + 1, "role": &"guard" if bool(f["watch"]) else &"commoner", "wealth": &"common" if bool(f["watch"]) else &"poor",
		"sex": StringName(String(f["sex"])), "age_band": StringName(String(f["age"]))}
