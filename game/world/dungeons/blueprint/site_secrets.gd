class_name SiteSecrets
extends RefCounted
## Secrets with fair clues (cloud S, brief item 4; docs/cloud/s/SECRETS.md). Reads a plan and its furnishing
## (SiteFurnish) and never changes the plan. For every hidden door of the mission (SiteMission secrets) it places:
##   - the tell beside the door (draught, scrapes, a wrong brick, bones: the mission's own `tell`), at the outer
##     room's blueprint clue spot nearest the door;
##   - a second clue away from it: a torn plan in an earlier room of the level, or a rumour told in the nearest
##     settlement when the level has no earlier room;
## for the shortcut back to the entrance a mark on its barred side; one hidden cache per level from tier 2 (a loot
## spot of a dead-end room, with scrapes on the floor as its tell); and lore that rewards reading: notes and
## inscriptions at clue spots that tell the site's history and reveal a secret or a cache (reading one marks it).
## Fairness is proved, not assumed: `check()` walks the level graph without secret edges and requires every
## secret and cache to have a clue in a room reached before it (a clue behind its own secret fails).

const K_SECRETS := 0x5EC2
const TEXT_SUB := "dungeons/furnish_text.json"
## A mark this far (voxels) from the entry room's middle stays out of the mouth's reach (ValleySiteDungeons
## MOUTH_REACH_M 2.5 m), with a margin.
const MOUTH_CLEAR_VOX := 46.0


## {clues: [Clue], caches: [Cache], lore: [Lore], shortcut: {} | {edge, level, mark_room, pos}}.
## Clue {id, for (secret or cache id), kind ("tell"|"plan"|"rumour"|"scrapes"), tell, level, room, pos (Vector3 voxels
## or null for a rumour), text, side}; Cache {id, level, room, pos}; Lore {id, level, room, pos, text, reveals}.
static func plan_secrets(plan: Dictionary, furnish: Dictionary) -> Dictionary:
	var R := SiteRng.new(int(plan.get("seed", 1)), K_SECRETS)
	var T := _text()
	var out := {clues = [], caches = [], lore = [], shortcut = {}}
	var levels: Array = plan.get("levels", [])
	var flv: Array = furnish.get("levels", [])
	var mission: Dictionary = plan.get("mission", {})
	var n := 0
	for s_v: Variant in mission.get("secrets", []):
		var s: Dictionary = s_v
		var li := int(s.get("level", 0))
		if li < 0 or li >= levels.size():
			continue
		var L: Dictionary = levels[li]
		var e := _edge(L, String(s.get("edge", "")))
		if e.is_empty():
			continue
		var inner := String(s.get("room", ""))
		var outer := String(e.b) if String(e.a) == inner else String(e.a)
		var door := _edge_end(e, outer)
		var fr: Dictionary = (flv[li] as Dictionary).get("rooms", {}) if li < flv.size() else {}
		var tell_pos := _nearest_spot((fr.get(outer, {}) as Dictionary).get("clue_spots", []), door)
		var tell := String(s.get("tell", "draught"))
		(out.clues as Array).append({id = "clue:%s:tell" % String(s.id), for_id = String(s.id), kind = "tell", tell = tell, level = li, room = outer,
			pos = tell_pos if tell_pos != Vector3.INF else door, text = _line(T, "tell", tell), side = _side_word(L, outer, door)})
		# the second clue: a torn plan in an earlier room (smaller depth, reached without this door), else a rumour
		var reach := reach_without_secrets(L)
		var depth_out := int(((L.rooms as Dictionary).get(outer, {}) as Dictionary).get("depth", 0))
		var cands: Array = []
		var ids := (L.rooms as Dictionary).keys()
		ids.sort()
		for id: Variant in ids:
			if String(id) == outer or not reach.has(id):
				continue
			var d := int((L.rooms[id] as Dictionary).get("depth", 0))
			if d < depth_out:
				cands.append(id)
		var RS := R.fork(n)
		n += 1
		if not cands.is_empty():
			var at: String = cands[RS.i(0, cands.size() - 1)]
			var sp := spots_of(fr, L, at)
			(out.clues as Array).append({id = "clue:%s:plan" % String(s.id), for_id = String(s.id), kind = "plan", tell = tell, level = li, room = at,
				pos = (sp[RS.fork(1).i(0, sp.size() - 1)] as Dictionary).pos,
				text = _line(T, "plan", "").format({room = SiteFurnish.purpose_label(String((fr.get(outer, {}) as Dictionary).get("use", ""))), side = _side_word(L, outer, door)}),
				side = _side_word(L, outer, door)})
		else:
			(out.clues as Array).append({id = "clue:%s:rumour" % String(s.id), for_id = String(s.id), kind = "rumour", tell = tell, level = li, room = "",
				pos = null, text = _line(T, "rumour", "").format({room = SiteFurnish.purpose_label(String((fr.get(outer, {}) as Dictionary).get("use", ""))),
				tell = _line(T, "tell_word", tell)}), side = ""})
	# the shortcut back: a mark on the barred side, so a player who finds the door from the deep side knows it
	var sc: Dictionary = mission.get("shortcut", {})
	if not sc.is_empty():
		if String(sc.get("edge", "")) != "":
			var li := int(sc.get("level", 0))
			if li >= 0 and li < levels.size():
				var e := _edge(levels[li], String(sc.edge))
				if not e.is_empty():
					out.shortcut = {edge = String(sc.edge), link = "", level = li, mark_room = String(sc.get("to_room", "")),
						pos = _edge_end(e, String(sc.get("to_room", ""))), text = _line(T, "shortcut", "")}
		elif String(sc.get("link", "")) != "" and not levels.is_empty():
			# a lift or rope from the deep end up to the entrance: its foot is marked in the entrance room
			var to := String(sc.get("to_room", ""))
			var fr0: Dictionary = (flv[0] as Dictionary).get("rooms", {}) if not flv.is_empty() else {}
			var sp := spots_of(fr0, levels[0], to)
			# the farthest spot from the room's middle: the middle is where the mouth sets a body down
			var r0: Dictionary = ((levels[0] as Dictionary).get("rooms", {}) as Dictionary).get(to, {})
			var mid := (SiteFurnish._v3(r0.get("lo")) + SiteFurnish._v3(r0.get("hi"))) * 0.5
			var far := Vector3.ZERO
			var fd := -1.0
			for q: Dictionary in sp:
				var dq := Vector2((q.pos as Vector3).x - mid.x, (q.pos as Vector3).z - mid.z).length()
				if dq > fd:
					fd = dq
					far = q.pos
			var mark_room := to
			if fd < MOUTH_CLEAR_VOX:
				# a small entry room: the mouth's own spot would swallow the mark (there the key is the way out), so
				# the shaft's foot is marked just past the entry, in the first room on the way in
				var L0: Dictionary = levels[0]
				var best_d := 1 << 30
				for e_v: Variant in L0.get("edges", []):
					var e: Dictionary = e_v
					if String(e.get("kind", "")) == "secret" or (String(e.a) != to and String(e.b) != to):
						continue
					var nb := String(e.b) if String(e.a) == to else String(e.a)
					var dn := int(((L0.rooms as Dictionary).get(nb, {}) as Dictionary).get("depth", 99))
					if dn < best_d or (dn == best_d and nb < mark_room):
						best_d = dn
						mark_room = nb
						far = _nearest_spot(spots_of(fr0, L0, nb), _edge_end(e, nb))
						if far == Vector3.INF:
							far = _edge_end(e, nb)
			out.shortcut = {edge = "", link = String(sc.link), level = 0, mark_room = mark_room, pos = far,
				text = _line(T, "shortcut", String(sc.get("kind", "")) + ("" if mark_room == to else "_near"))}
	# hidden caches: from tier 2, one per level in a dead end (side role, no reward, reached without secrets)
	var rewarded := {}
	for r_v: Variant in mission.get("rewards", []):
		rewarded["%d:%s" % [int((r_v as Dictionary).get("level", 0)), String((r_v as Dictionary).get("room", ""))]] = true
	var tier := int(plan.get("tier", 1))
	for li in levels.size():
		if tier < 2:
			break
		var L: Dictionary = levels[li]
		var fr: Dictionary = (flv[li] as Dictionary).get("rooms", {}) if li < flv.size() else {}
		var reach := reach_without_secrets(L)
		var deg := _degrees(L)
		var cands: Array = []
		var ids := (L.rooms as Dictionary).keys()
		ids.sort()
		for id: Variant in ids:
			var role := String((L.rooms[id] as Dictionary).get("role", ""))
			if reach.has(id) and int(deg.get(id, 0)) == 1 and role in ["side", "room", "junction", "key", "lever"] and not rewarded.has("%d:%s" % [li, id]):
				cands.append(id)
		if cands.is_empty():
			continue
		var RC := R.fork(100 + li)
		var at: String = cands[RC.i(0, cands.size() - 1)]
		var loot: Array = (fr.get(at, {}) as Dictionary).get("loot", [])
		if loot.is_empty():
			loot = spots_of(fr, L, at)
		var cpos: Vector3 = (loot[RC.fork(1).i(0, loot.size() - 1)] as Dictionary).pos
		var cid := "cache:%d:%s" % [li, at]
		(out.caches as Array).append({id = cid, level = li, room = at, pos = cpos})
		(out.clues as Array).append({id = "clue:%s:scrapes" % cid, for_id = cid, kind = "scrapes", tell = "scratches", level = li, room = at,
			pos = cpos, text = _line(T, "tell", "cache"), side = ""})
	# lore that rewards reading: one note per level at a clue spot of a reached room; it tells the history and reveals
	# the level's first secret, else its cache
	var st: Dictionary = furnish.get("story", {})
	for li in levels.size():
		var L: Dictionary = levels[li]
		var fr: Dictionary = (flv[li] as Dictionary).get("rooms", {}) if li < flv.size() else {}
		var reach := reach_without_secrets(L)
		var reveals := ""
		for c: Dictionary in out.clues:
			if int(c.level) == li and String(c.kind) == "tell":
				reveals = String(c.for_id)
				break
		if reveals == "":
			for c: Dictionary in out.caches:
				if int(c.level) == li:
					reveals = String(c.id)
		var spots: Array = []
		var ids := (L.rooms as Dictionary).keys()
		ids.sort()
		for id: Variant in ids:
			if reach.has(id):
				for sp: Dictionary in spots_of(fr, L, String(id)):
					spots.append([String(id), sp.pos])
		if spots.is_empty():
			continue
		var RL := R.fork(200 + li)
		var pick: Array = spots[RL.i(0, spots.size() - 1)]
		var pool := "history" if String(st.get("built_for", "")) != "" else "history_unknown"
		if String(st.get("builder_culture", "")) == "":        # no builder to thank and no years to count
			pool = "history_wild" if String(st.get("wild_origin", "")) != "" else "history_unknown"
		var lines: Array = T.get("lore", {}).get(pool, [""])
		var line := String(lines[RL.fork(1).i(0, maxi(0, lines.size() - 1))]) if not lines.is_empty() else ""
		(out.lore as Array).append({id = "lore:%d" % li, level = li, room = String(pick[0]), pos = pick[1], reveals = reveals,
			text = line.format({wild_origin = String(st.get("wild_origin", "")), built_for = String(st.get("built_for", "")), years = int(st.get("years_ago", 0)),
				who = String((SiteFurnish.text().get("cultures", {}) as Dictionary).get(String(st.get("builder_culture", "")), ""))})
				+ ((" " + _line(T, "lore", "reveals")) if reveals != "" else "")})
	SitePreset.secrets_words(plan, furnish, out)      # a dungeon laid out by hand says it in its author's words
	return out


## A room's clue spots from its blueprint; without a blueprint, the middle of its far wall (north) at floor height.
static func spots_of(fr: Dictionary, L: Dictionary, id: String) -> Array:
	var sp: Array = (fr.get(id, {}) as Dictionary).get("clue_spots", [])
	if not sp.is_empty():
		return sp
	var r: Dictionary = (L.get("rooms", {}) as Dictionary).get(id, {})
	if r.is_empty():
		return []
	var lo := SiteFurnish._v3(r.lo)
	var hi := SiteFurnish._v3(r.hi)
	return [{pos = Vector3((lo.x + hi.x) * 0.5, float(r.get("floor_y", lo.y)), lo.z + 2.0), kind = "wall"}]


## Fairness: every secret and cache has at least one clue a player meets before it. A clue counts when it is a
## rumour, or in a room reached without crossing any secret edge and not inside the secret's own room. Returns
## {ok, faults: [String]}.
static func check(plan: Dictionary, secrets: Dictionary) -> Dictionary:
	var faults: Array[String] = []
	var levels: Array = plan.get("levels", [])
	var need := {}
	for s_v: Variant in (plan.get("mission", {}) as Dictionary).get("secrets", []):
		need[String((s_v as Dictionary).id)] = s_v
	for c: Dictionary in secrets.get("caches", []):
		need[String(c.id)] = c
	var reach_by := {}
	for id: Variant in need:
		var s: Dictionary = need[id]
		var li := int(s.get("level", 0))
		if li < 0 or li >= levels.size():
			continue
		if not reach_by.has(li):
			reach_by[li] = reach_without_secrets(levels[li])
		var reach: Dictionary = reach_by[li]
		var fair := false
		for c: Dictionary in secrets.get("clues", []):
			if String(c.for_id) != String(id):
				continue
			if String(c.kind) == "rumour":
				fair = true
			elif int(c.level) == li and reach.has(String(c.room)) and String(c.room) != String(s.get("room", "")) or (String(c.kind) == "scrapes" and reach.has(String(c.room))):
				fair = true
		if not fair:
			faults.append("no fair clue for %s" % String(id))
	return {ok = faults.is_empty(), faults = faults}


## Rooms of level L reached from its entry without crossing a secret edge (locks and one-way doors count as
## passable: the mission lint already proves keys come before their locks).
static func reach_without_secrets(L: Dictionary) -> Dictionary:
	var adj := {}
	for e_v: Variant in L.get("edges", []):
		var e: Dictionary = e_v
		if String(e.get("kind", "")) == "secret":
			continue
		for pr: Array in [[String(e.a), String(e.b)], [String(e.b), String(e.a)]]:
			if not adj.has(pr[0]):
				adj[pr[0]] = []
			(adj[pr[0]] as Array).append(pr[1])
	var entry := String(L.get("entry", ""))
	if entry == "":
		var ids := (L.get("rooms", {}) as Dictionary).keys()
		ids.sort()
		entry = String(ids[0]) if not ids.is_empty() else ""
	var seen := {entry: true}
	var q: Array = [entry]
	for er: Variant in L.get("entries", []):             # rooms a link comes back to (a preset's way round)
		seen[er] = true
		q.append(er)
	while not q.is_empty():
		var r: String = q.pop_back()
		for nb: Variant in adj.get(r, []):
			if not seen.has(nb):
				seen[nb] = true
				q.append(nb)
	return seen


static func _degrees(L: Dictionary) -> Dictionary:
	var d := {}
	for e_v: Variant in L.get("edges", []):
		var e: Dictionary = e_v
		d[String(e.a)] = int(d.get(String(e.a), 0)) + 1
		d[String(e.b)] = int(d.get(String(e.b), 0)) + 1
	return d


static func _edge(L: Dictionary, id: String) -> Dictionary:
	for e_v: Variant in L.get("edges", []):
		if String((e_v as Dictionary).get("id", "")) == id:
			return e_v
	return {}


## The corridor's end on room `room`'s wall (voxels).
static func _edge_end(e: Dictionary, room: String) -> Vector3:
	var path: Array = e.get("path", [])
	if path.is_empty():
		return Vector3.ZERO
	return SiteFurnish._v3(path[0] if String(e.a) == room else path[path.size() - 1])


static func _nearest_spot(spots: Array, p: Vector3) -> Vector3:
	var best := Vector3.INF
	var bd := INF
	for s: Dictionary in spots:
		var q: Vector3 = s.pos
		var d := Vector2(q.x - p.x, q.z - p.z).length()
		if d < bd:
			bd = d
			best = q
	return best


static func _side_word(L: Dictionary, room: String, p: Vector3) -> String:
	var r: Dictionary = (L.get("rooms", {}) as Dictionary).get(room, {})
	if r.is_empty():
		return ""
	var side := SiteFurnish.side_of_point(p, SiteFurnish._v3(r.lo), SiteFurnish._v3(r.hi))
	return String((_text().get("sides", {}) as Dictionary).get(side, side))


static func _text() -> Dictionary:
	var v: Variant = ThemeData.cached_json(TEXT_SUB)
	return (v as Dictionary).get("secrets", {}) if v is Dictionary else {}


static func _line(T: Dictionary, group: String, key: String) -> String:
	var g: Variant = T.get(group, {})
	if g is Dictionary:
		var v: Variant = (g as Dictionary).get(key, (g as Dictionary).get("", ""))
		if v is Array:
			return String((v as Array)[0]) if not (v as Array).is_empty() else ""
		return String(v)
	return String(g)
