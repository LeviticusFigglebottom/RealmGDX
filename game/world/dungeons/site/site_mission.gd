class_name SiteMission
extends RefCounted
## The mission layer of a site dungeon (GAME_PLAN 4.11 step 1, PLAN_FORMAT "Mission records"), over every level at
## once: the spine from the way in to the boss, locks on it (key, lever, valve or seal by the kind's mechanics) with
## each key placed where it can be reached before its lock, side branches gated by their own levers, loops that
## would skip a lock turned into one-way doors opened from the deep side (shortcuts), a shortcut back to the
## entrance (a one-way door when the level allows, else a lift or rope link), secret rooms behind hidden doors,
## rewards in side branches, set pieces, traps and hazards. Pure data; SiteRng only.

const LOCK_KIND_OF := {"portcullis": "lever", "lever_bridge": "lever", "water_level": "valve", "seal": "seal"}
const OPENER_ROLE := {"key": "key", "lever": "lever", "valve": "lever", "seal": "lever"}


## Fills plan.mission and room roles in place. `tier` is the tier row of site_rules.json; `K` the kind.
static func apply(plan: Dictionary, K: Dictionary, tier: Dictionary, knobs: Dictionary, R: SiteRng) -> void:
	var G := graph(plan)
	var entrance: String = plan.levels[0].entry
	var boss := String(((plan.levels as Array)[(plan.levels as Array).size() - 1] as Dictionary).boss)
	var tree := _tree(G, entrance)
	var spine := _path(tree, entrance, boss)
	var mission := {spine = spine, locks = [], secrets = [], shortcut = {}, boss = {room = boss, level = _lvl(boss)},
		rewards = [], traps = [], mechanics = [], set_pieces = []}
	plan.mission = mission
	var used := {entrance: true, boss: true}
	for L: Dictionary in plan.levels:
		if String(L.exit_down) != "":
			used[L.exit_down] = true
		used[L.entry] = true

	# --- locks on the spine: the boss door last, the rest spread along it
	var spine_edges: Array = []                  # edge records on the spine (links excluded)
	for i in range(1, spine.size()):
		var e: Variant = _edge_between(plan, spine[i - 1], spine[i])
		if e is Dictionary and String((e as Dictionary).kind) != "link":
			spine_edges.append(e)
	var n_locks := mini(R.ir(tier.locks), maxi(spine_edges.size() - 1, 0))
	var lock_edges: Array = []
	if n_locks > 0 and not spine_edges.is_empty():
		lock_edges.append(spine_edges[spine_edges.size() - 1])
		for k in range(1, n_locks):
			var idx := int(round(float(spine_edges.size() - 1) * float(k) / float(n_locks)))
			idx = clampi(idx, 1, spine_edges.size() - 2)
			var e: Dictionary = spine_edges[idx]
			for off in spine_edges.size():               # not where one can go round: a choice of way is worth more than a lock there
				var near: Dictionary = spine_edges[clampi(idx + (off + 1) / 2 * (1 if off % 2 == 0 else -1), 0, spine_edges.size() - 2)]
				e = near if not SiteContent.round_about(plan, near) else {}
				if not e.is_empty() and not lock_edges.has(e):
					break
			if not e.is_empty() and not lock_edges.has(e):
				lock_edges.append(e)
	# side locks: a bridge or a branch into a reward wing gets a lever of its own on deeper tiers
	var mech_w: Dictionary = (K.get("mechanics", {}) as Dictionary).duplicate()
	var side_lock_n := 1 if int(tier.get("mechanics", [0, 0])[1]) >= 2 else 0
	for e: Dictionary in _all_edges(plan):
		if side_lock_n <= 0:
			break
		if String(e.kind) == "bridge" and not bool(e.loop) and not lock_edges.has(e) and not spine_edges.has(e):
			lock_edges.append(e)
			side_lock_n -= 1
	# lock kinds by the kind's mechanics (key stays the commonest)
	var kind_w := {"key": 3.0}
	for m: String in mech_w.keys():
		if LOCK_KIND_OF.has(m) and float(mech_w[m]) > 0.0:
			var lk: String = LOCK_KIND_OF[m]
			kind_w[lk] = float(kind_w.get(lk, 0.0)) + float(mech_w[m]) * 0.6
	var lock_ix := 0
	for e: Dictionary in lock_edges:
		var lk := R.pick_w(kind_w)
		if String(e.kind) == "bridge":
			lk = "lever"
		e.lock = "lock%d" % lock_ix
		if String(e.kind) in ["open", "crawl", "collapse", "flooded"]:
			e.kind = "door" if lk == "key" else "lever_gate"
		elif String(e.kind) == "door":
			e.kind = "door" if lk == "key" else "lever_gate"
		if lk == "valve":
			e.kind = "flooded"
		(mission.locks as Array).append({id = e.lock, kind = lk, edge = e.id, level = _lvl(String(e.a)), key_room = "", key_level = -1})
		lock_ix += 1

	# --- keys, in tree order of their locks: a room whose locks are all ancestors of the lock's near side
	var path_locks := _path_locks(plan, tree, entrance)
	var locks_sorted: Array = (mission.locks as Array).duplicate()
	var depth_of := _depths(tree, entrance)
	locks_sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _lock_depth(plan, a, depth_of) < _lock_depth(plan, b, depth_of))
	var dropped := {}
	for lock: Dictionary in locks_sorted:
		var e: Dictionary = _edge_by_id(plan, String(lock.edge))
		var near := String(e.a) if int(depth_of.get(e.a, 0)) <= int(depth_of.get(e.b, 0)) else String(e.b)
		var allowed: Array = path_locks.get(near, [])
		var cands: Array = []
		for id: String in _room_ids(plan):
			if used.has(id):
				continue
			var pl: Array = path_locks.get(id, [])
			var ok := true
			for l: String in pl:
				if not allowed.has(l):
					ok = false
					break
			if ok and not pl.has(String(lock.id)):
				cands.append(id)
		if cands.is_empty():
			dropped[lock.id] = true
			continue
		# prefer leaves off the spine, far from it, on the lock's own level
		var best := ""
		var bs := -1e9
		for id: String in cands:
			var r: Dictionary = room(plan, id)
			var s := float(depth_of.get(id, 0)) * 0.5
			if not spine.has(id):
				s += 6.0
			if _degree(G, id) == 1:
				s += 4.0
			if _lvl(id) == int(lock.level):
				s += 5.0
			if String(r.role) in ["room", "side", "junction"]:
				s += 1.0
			s += R.f() * 2.0
			if s > bs:
				bs = s
				best = id
		lock.key_room = best
		lock.key_level = _lvl(best)
		used[best] = true
		var kr: Dictionary = room(plan, best)
		kr.role = OPENER_ROLE.get(String(lock.kind), "key")
	if not dropped.is_empty():
		var kept: Array = []
		for lock: Dictionary in mission.locks:
			if dropped.has(lock.id):
				var e: Dictionary = _edge_by_id(plan, String(lock.edge))
				e.lock = ""
				e.kind = "door"
			else:
				kept.append(lock)
		mission.locks = kept
		path_locks = _path_locks(plan, tree, entrance)

	# --- zones and one-way loops: a loop that would skip a lock opens only from its deep side
	var zone := {}
	for id: String in _room_ids(plan):
		zone[id] = (path_locks.get(id, []) as Array).size()
		room(plan, id).zone = int(zone[id])
		room(plan, id).depth = int(depth_of.get(id, 0))
	var oneways: Array = []
	for e: Dictionary in _all_edges(plan):
		if not bool(e.loop):
			continue
		var la: Array = path_locks.get(e.a, [])
		var lb: Array = path_locks.get(e.b, [])
		if _same(la, lb):
			continue
		# deep side = the superset side; one-way only when the shallow side's locks are a subset, else walled up
		var a_sup := _subset(lb, la)
		var b_sup := _subset(la, lb)
		if not a_sup and not b_sup:
			e.kind = "walled"
			continue
		var deep := String(e.a) if a_sup else String(e.b)
		var shallow := String(e.b) if deep == String(e.a) else String(e.a)
		e.kind = "oneway"
		e["from"] = deep
		oneways.append({edge = e.id, deep = deep, shallow = shallow, gain = int(zone[deep]) - int(zone[shallow])})

	# --- the shortcut back toward the entrance
	var best_sc: Dictionary = {}
	var walk: Dictionary = SiteDungeonLint.solve(plan, entrance, {}).steps
	for o: Dictionary in oneways:
		if int(walk.get(o.shallow, 0)) >= int(walk.get(o.deep, 0)):
			continue
		if best_sc.is_empty() or int(o.gain) > int(best_sc.gain) or (int(o.gain) == int(best_sc.gain) and int(depth_of.get(o.shallow, 0)) < int(depth_of.get(best_sc.shallow, 0))):
			best_sc = o
	if not best_sc.is_empty() and int(best_sc.gain) > 0 and _lvl(String(best_sc.deep)) == (plan.levels as Array).size() - 1:
		mission.shortcut = {kind = "oneway", edge = best_sc.edge, level = _lvl(String(best_sc.deep)), from_room = best_sc.deep, to_room = best_sc.shallow}
	else:
		var from_room := boss
		var lk_kind := "lift" if (plan.levels as Array).size() > 1 else "rope"
		var link := {id = "K%02d" % (plan.links as Array).size(), from_level = _lvl(from_room), from_room = from_room,
			to_level = 0, to_room = entrance, kind = lk_kind, oneway = true, shortcut = true}
		(plan.links as Array).append(link)
		mission.shortcut = {kind = lk_kind, link = link.id, level = _lvl(from_room), from_room = from_room, to_room = entrance}
		(mission.mechanics as Array).append({id = "m_shortcut", kind = "lift" if lk_kind == "lift" else "rope", room = from_room, level = _lvl(from_room), link = link.id})

	# --- secrets: dead-end rooms behind a hidden door
	var n_sec := R.ir(tier.secrets)
	var tells := ["draught", "odd_brick", "scratches", "bones"]
	var leaves: Array = []
	for id: String in _room_ids(plan):
		if used.has(id) or spine.has(id) or _degree(G, id) != 1:
			continue
		if String(room(plan, id).role) in ["room", "side", "junction"]:
			leaves.append(id)
	leaves = R.shuffled(leaves)
	var s_ix := 0
	for id: String in leaves:
		if s_ix >= n_sec:
			break
		var e: Variant = _only_edge(plan, id)
		if not (e is Dictionary) or String((e as Dictionary).lock) != "":
			continue
		e.kind = "secret"
		var r: Dictionary = room(plan, id)
		r.role = "secret"
		used[id] = true
		(mission.secrets as Array).append({id = "sec%d" % s_ix, edge = e.id, room = id, level = _lvl(id), tell = R.pick(tells)})
		(mission.rewards as Array).append({room = id, level = _lvl(id), kind = _reward_kind(K, R), tier = _lvl(id) + 1, secret = true})
		s_ix += 1
	# not enough dead ends: a same-zone loop becomes a hidden passage
	if s_ix < n_sec:
		for e: Dictionary in _all_edges(plan):
			if s_ix >= n_sec:
				break
			if bool(e.loop) and String(e.kind) in ["open", "door", "crawl"] and int(zone[e.a]) == int(zone[e.b]):
				var was := String(e.kind)
				var ways := SiteContent.ways(plan)
				e.kind = "secret"
				if SiteContent.ways(plan) < ways:        # the one way round is worth more in the open
					e.kind = was
					continue
				(mission.secrets as Array).append({id = "sec%d" % s_ix, edge = e.id, room = "", level = _lvl(String(e.a)), tell = R.pick(tells)})
				s_ix += 1

	# --- rewards in side branches, the boss hoard, set pieces
	var loot := float(knobs.get("loot_richness", 1.0))
	var n_rew := int(round(R.ir(tier.rewards) * clampf(loot, 0.0, 3.0)))
	var side_rooms: Array = []
	for id: String in _room_ids(plan):
		if used.has(id) or spine.has(id):
			continue
		if String(room(plan, id).role) in ["room", "side", "junction"]:
			side_rooms.append(id)
	side_rooms.sort_custom(func(a: String, b: String) -> bool:
		var da := int(depth_of.get(a, 0)) + (3 if _degree(G, a) == 1 else 0)
		var db := int(depth_of.get(b, 0)) + (3 if _degree(G, b) == 1 else 0)
		return da > db or (da == db and a < b))
	for i in mini(n_rew, side_rooms.size()):
		var id: String = side_rooms[i]
		room(plan, id).role = "reward"
		used[id] = true
		(mission.rewards as Array).append({room = id, level = _lvl(id), kind = _reward_kind(K, R), tier = _lvl(id) + 1, secret = false})
	if n_rew > 0 and (mission.rewards as Array).is_empty():      # no room off the way (a den): the find lies on it, before the boss
		for i in range(spine.size() - 2, 0, -1):
			var id2 := String(spine[i])
			if not used.has(id2) and String(room(plan, id2).role) in ["room", "side", "junction"]:
				room(plan, id2).role = "reward"
				used[id2] = true
				(mission.rewards as Array).append({room = id2, level = _lvl(id2), kind = _reward_kind(K, R), tier = _lvl(id2) + 1, secret = false})
				break
	if boss != "":
		(mission.rewards as Array).append({room = boss, level = _lvl(boss), kind = _reward_kind(K, R), tier = (plan.levels as Array).size() + int(plan.tier), secret = false, boss = true})
	var sp: Array = knobs.get("set_pieces", [1, 2])
	var n_sp := R.ir(sp)
	var big: Array = []
	for id: String in _room_ids(plan):
		if used.has(id):
			continue
		var r: Dictionary = room(plan, id)
		if String(r.role) in ["room", "hall", "junction", "side"]:
			big.append(id)
	big.sort_custom(func(a: String, b: String) -> bool:
		var aa := _area(room(plan, a))
		var bb := _area(room(plan, b))
		return aa > bb or (aa == bb and a < b))
	for i in mini(n_sp, big.size()):
		var id: String = big[i]
		var r: Dictionary = room(plan, id)
		if String(r.role) != "hall":
			r.role = "set_piece"
		r.tags.append("set_piece")
		used[id] = true
		(mission.set_pieces as Array).append({room = id, level = _lvl(id)})

	# --- traps and hazards
	var total_rooms := _room_ids(plan).size()
	var n_traps := int(round(total_rooms * float(tier.trap_per_room) * clampf(float(knobs.get("trap_rate", 1.0)), 0.0, 2.0)))
	var trap_rooms: Array = []
	for id: String in _room_ids(plan):
		var r: Dictionary = room(plan, id)
		if String(r.role) in ["entrance", "secret", "stair_up"]:
			continue
		trap_rooms.append(id)
	trap_rooms = R.shuffled(trap_rooms)
	# spine rooms and rooms just past a lock first
	trap_rooms.sort_custom(func(a: String, b: String) -> bool:
		var sa := (2 if spine.has(a) else 0) + (1 if String(room(plan, a).role) == "reward" else 0)
		var sb := (2 if spine.has(b) else 0) + (1 if String(room(plan, b).role) == "reward" else 0)
		return sa > sb)
	var tw: Dictionary = K.get("traps", {})
	for i in mini(n_traps, trap_rooms.size()):
		var id: String = trap_rooms[i]
		(mission.traps as Array).append({id = "trap%d" % i, room = id, level = _lvl(id), kind = R.pick_w(tw), dc = 10 + int(plan.tier) * 2 + _lvl(id)})
	for lock: Dictionary in mission.locks:
		if String(lock.kind) != "key":
			var mk := "portcullis" if String(lock.kind) == "lever" else ("water_level" if String(lock.kind) == "valve" else "seal")
			var e: Dictionary = _edge_by_id(plan, String(lock.edge))
			if String(e.kind) == "bridge":
				mk = "lever_bridge"
			(mission.mechanics as Array).append({id = "m_" + String(lock.id), kind = mk, room = lock.key_room, level = lock.key_level, lock = lock.id, edge = lock.edge})
	var n_mech := R.ir(tier.mechanics)
	var have := (mission.mechanics as Array).size()
	if float(mech_w.get("collapse_floor", 0.0)) > 0.0:
		for id: String in spine:
			if have >= n_mech:
				break
			var r: Dictionary = room(plan, id)
			var here: Dictionary = plan.levels[_lvl(id)]
			var same_zone := _same(path_locks.get(id, []), path_locks.get(String(here.exit_down), ["?"]))
			if same_zone and String(r.role) in ["hall", "room", "junction"] and _lvl(id) < (plan.levels as Array).size() - 1 and R.chance(0.5):
				var nxt: Dictionary = plan.levels[_lvl(id) + 1]
				var link := {id = "K%02d" % (plan.links as Array).size(), from_level = _lvl(id), from_room = id,
					to_level = _lvl(id) + 1, to_room = String(nxt.entry), kind = "drop", oneway = true, shortcut = false}
				(plan.links as Array).append(link)
				(mission.mechanics as Array).append({id = "m_collapse%d" % have, kind = "collapse_floor", room = id, level = _lvl(id), link = link.id})
				r.features.append({id = "cracked_floor"})
				have += 1
	if float(mech_w.get("water_level", 0.0)) > 0.0 and have < n_mech:
		for id: String in _room_ids(plan):
			if have >= n_mech:
				break
			var r: Dictionary = room(plan, id)
			if String(r.role) in ["room", "junction", "hall"] and R.chance(0.25):
				r.features.append({id = "flood_line"})
				(mission.mechanics as Array).append({id = "m_water%d" % have, kind = "water_level", room = id, level = _lvl(id)})
				have += 1


# ------------------------------------------------------------------------------------------------ graph helpers

static func _lvl(id: String) -> int:
	if id.length() < 2 or id[0] != "L":
		return 0
	var r := id.find("R")
	return int(id.substr(1, r - 1)) if r > 1 else 0


static func room(plan: Dictionary, id: String) -> Dictionary:
	return (plan.levels[_lvl(id)] as Dictionary).rooms[id]


static func _room_ids(plan: Dictionary) -> Array:
	var out: Array = []
	for L: Dictionary in plan.levels:
		var ks: Array = (L.rooms as Dictionary).keys()
		ks.sort()
		out.append_array(ks)
	return out


static func _all_edges(plan: Dictionary) -> Array:
	var out: Array = []
	for L: Dictionary in plan.levels:
		out.append_array(L.edges)
	return out


## Is lock `lock`'s door bound with iron? Such a door gives to its key only, and the builder makes it look it; any other
## wooden one can be broken (SiteBreak). The plan's lock may say so itself (`bound`); else it is the door whose key a
## riddle guards, and the last one before the lord of the place.
static func bound(plan: Dictionary, lock: Dictionary) -> bool:
	if String(lock.get("kind", "key")) != "key":
		return false
	if lock.has("bound"):
		return bool(lock.bound)
	var e := _edge_by_id(plan, String(lock.get("edge", "")))
	var boss := String(((plan.get("mission", {}) as Dictionary).get("boss", {}) as Dictionary).get("room", ""))
	if boss != "" and (String(e.get("a", "")) == boss or String(e.get("b", "")) == boss):
		return true
	for pz: Dictionary in (SiteLive.site(plan).puzzles as Dictionary).get("puzzles", []):
		if String((pz.get("opens", {}) as Dictionary).get("lock", "")) == String(lock.id):
			return true
	return false


static func _edge_by_id(plan: Dictionary, eid: String) -> Dictionary:
	for e: Dictionary in _all_edges(plan):
		if String(e.id) == eid:
			return e
	return {}


static func _edge_between(plan: Dictionary, a: String, b: String) -> Variant:
	for e: Dictionary in _all_edges(plan):
		if (String(e.a) == a and String(e.b) == b) or (String(e.a) == b and String(e.b) == a):
			return e
	return null


static func _only_edge(plan: Dictionary, id: String) -> Variant:
	var found: Variant = null
	for e: Dictionary in _all_edges(plan):
		if String(e.a) == id or String(e.b) == id:
			if found is Dictionary:
				return null
			found = e
	return found


## Adjacency over every edge and link: {id: [[other, edge_or_link_id, is_loop], ...]}.
static func graph(plan: Dictionary) -> Dictionary:
	var G := {}
	for id: String in _room_ids(plan):
		G[id] = []
	for e: Dictionary in _all_edges(plan):
		(G[e.a] as Array).append([e.b, e.id, bool(e.loop)])
		(G[e.b] as Array).append([e.a, e.id, bool(e.loop)])
	for k: Dictionary in plan.links:
		if bool(k.get("oneway", false)) or not G.has(String(k.from_room)) or not G.has(String(k.to_room)):
			continue
		(G[k.from_room] as Array).append([k.to_room, k.id, false])
		(G[k.to_room] as Array).append([k.from_room, k.id, false])
	return G


static func _degree(G: Dictionary, id: String) -> int:
	return (G.get(id, []) as Array).size()


## BFS tree over non-loop edges and links: {id: parent} (root -> "").
static func _tree(G: Dictionary, root: String) -> Dictionary:
	var parent := {root: ""}
	var q: Array = [root]
	while not q.is_empty():
		var cur: String = q.pop_front()
		for nb: Array in G[cur]:
			if bool(nb[2]):
				continue
			if not parent.has(nb[0]):
				parent[nb[0]] = cur
				q.append(nb[0])
	return parent


static func _path(tree: Dictionary, root: String, to: String) -> Array:
	if not tree.has(to):
		return [root]
	var out: Array = []
	var cur := to
	while cur != "":
		out.push_front(cur)
		cur = String(tree[cur])
	return out


static func _depths(tree: Dictionary, root: String) -> Dictionary:
	var d := {}
	for id: String in tree.keys():
		d[id] = _path(tree, root, id).size() - 1
	return d


static func _lock_depth(plan: Dictionary, lock: Dictionary, depth_of: Dictionary) -> int:
	var e := _edge_by_id(plan, String(lock.edge))
	return maxi(int(depth_of.get(e.a, 0)), int(depth_of.get(e.b, 0)))


## Locks on each room's tree path from the root.
static func _path_locks(plan: Dictionary, tree: Dictionary, root: String) -> Dictionary:
	var out := {}
	for id: String in tree.keys():
		var p := _path(tree, root, id)
		var ls: Array = []
		for i in range(1, p.size()):
			var e: Variant = _edge_between(plan, p[i - 1], p[i])
			if e is Dictionary and String((e as Dictionary).lock) != "":
				ls.append(String(e.lock))
		out[id] = ls
	return out


static func _subset(small: Array, big: Array) -> bool:
	for x: Variant in small:
		if not big.has(x):
			return false
	return true


static func _same(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for x: Variant in a:
		if not b.has(x):
			return false
	return true


static func _area(r: Dictionary) -> int:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	return (hi.x - lo.x) * (hi.z - lo.z)


static func _reward_kind(K: Dictionary, R: SiteRng) -> String:
	var k := R.pick_w(K.get("rewards", {"hoard": 1}))
	return k if k != "" else "hoard"
