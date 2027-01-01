class_name SitePacing
extends RefCounted
## Pacing of a site dungeon (cloud S, brief item 6; docs/cloud/s/PACING.md): the beats a run walks through, read from
## the plan's spine, occupants, traps, locks, puzzles and shortcut. Never changes the plan.
##   entry    the level 0 entry room
##   tension  spine rooms with a guard pack or a trap before the turn
##   turn     the first key, lever, puzzle or level link on the main way past the spine's first third
##   rest     a room on or beside the spine before the boss with no pack and no trap (a place to breathe)
##   climax   the boss room
##   way_out  the shortcut back (one-way door, lift or rope)
## `ok` when all six are there and the danger along the spine does not fall from the first half to the second.

const BEATS := ["entry", "tension", "turn", "rest", "climax", "way_out"]


## {beats: {beat: [room ids]}, missing: [beats], ramp: [first_half_danger, second_half_danger], ok}.
static func pace(plan: Dictionary, puzzles: Dictionary = {}) -> Dictionary:
	var mission: Dictionary = plan.get("mission", {})
	var spine: Array = mission.get("spine", [])
	var boss := String((mission.get("boss", {}) as Dictionary).get("room", ""))
	var levels: Array = plan.get("levels", [])
	var beats := {}
	for b: String in BEATS:
		beats[b] = []
	if levels.is_empty():
		return {beats = beats, missing = BEATS.duplicate(), ramp = [0, 0], ok = false}
	beats.entry = [String((levels[0] as Dictionary).get("entry", ""))]
	var danger := {}
	for pk: Variant in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		var p: Dictionary = pk
		var c: Variant = p.get("count", [1, 1])
		danger[String(p.get("room", ""))] = int(danger.get(String(p.get("room", "")), 0)) + (int(c[1]) if c is Array else int(c)) * (3 if String(p.get("role", "")) == "boss" else 1)
	var trapped := {}
	for t: Variant in mission.get("traps", []):
		trapped[String((t as Dictionary).get("room", ""))] = true
	var turnish := {}
	for l: Variant in mission.get("locks", []):
		turnish[String((l as Dictionary).get("key_room", ""))] = true
	for pz: Variant in puzzles.get("puzzles", []):
		turnish[String((pz as Dictionary).get("room", ""))] = true
	for m: Variant in mission.get("mechanics", []):
		turnish[String((m as Dictionary).get("room", ""))] = true
	var n := spine.size()
	var turn_at := -1
	for i in n:
		var r := String(spine[i])
		if i >= n / 3 and r != boss and turnish.has(r):
			turn_at = i
			beats.turn = [r]
			break
	if turn_at < 0:
		# a level link on the spine is a turn too (the way goes down)
		for i in range(maxi(1, n / 3), n):
			var r := String(spine[i])
			if r != boss and _level_of(plan, r) != _level_of(plan, String(spine[i - 1])):
				turn_at = i
				beats.turn = [r]
				break
	if turn_at < 0:
		# small dungeons: the boss door's key (or lever) is the turn, wherever it lies
		for l: Variant in mission.get("locks", []):
			var lk: Dictionary = l
			var kr := String(lk.get("key_room", ""))
			if kr != "" and kr != boss and _role(plan, kr) != "":
				beats.turn = [kr]
				turn_at = n
	if turn_at < 0:
		# else a set piece, lever or key room anywhere (a drowned lake seen from its ledge turns a run too)
		for L: Variant in levels:
			var ids := ((L as Dictionary).get("rooms", {}) as Dictionary).keys()
			ids.sort()
			for id: Variant in ids:
				if String(id) != boss and _role(plan, String(id)) in ["set_piece", "lever", "key", "hall"]:
					beats.turn = [String(id)]
					turn_at = n
					break
			if turn_at >= 0:
				break
	if turn_at < 0 and n >= 2:
		# cloud DB: a den (SiteSize), or any place whose boss stands next to its way in, with nothing else to turn the
		# run: the turn is the last step before the boss's room
		beats.turn = [String(spine[n - 2])]
		turn_at = n - 2
	for i in n:
		var r := String(spine[i])
		if (turn_at < 0 or i < turn_at) and i > 0 and (int(danger.get(r, 0)) > 0 or trapped.has(r)):
			(beats.tension as Array).append(r)
	if beats.tension.is_empty() and n >= 1 and (String(plan.get("size", "")) == "den" or n <= 2):
		beats.tension = [String(spine[0])]   # cloud DB: a den's (or a two-room run's) tension is its mouth: the bones, the dark ahead
	if beats.tension.is_empty():
		for i in range(1, n):
			var r := String(spine[i])
			if r != boss and (int(danger.get(r, 0)) > 0 or trapped.has(r)):
				(beats.tension as Array).append(r)
				break
	# rest: walking back from the boss, the first quiet room on the spine or one step off it
	var adj := {}
	for L: Variant in levels:
		for e: Variant in (L as Dictionary).get("edges", []):
			var a := String((e as Dictionary).a)
			var b := String((e as Dictionary).b)
			if not adj.has(a):
				adj[a] = []
			if not adj.has(b):
				adj[b] = []
			(adj[a] as Array).append(b)
			(adj[b] as Array).append(a)
	for i in range(n - 2, 0, -1):
		var r := String(spine[i])
		var opts: Array = [r]
		var nb: Array = adj.get(r, [])
		nb = nb.duplicate()
		nb.sort()
		opts.append_array(nb)
		for o: Variant in opts:
			var os := String(o)
			if os != boss and not danger.has(os) and not trapped.has(os) and _role(plan, os) != "secret":
				beats.rest = [os]
				break
		if not beats.rest.is_empty():
			break
	if beats.rest.is_empty():
		# no quiet room on the way: any quiet room of the dungeon, else the entry (the way back out)
		for L: Variant in levels:
			var ids := ((L as Dictionary).get("rooms", {}) as Dictionary).keys()
			ids.sort()
			for id: Variant in ids:
				var os := String(id)
				if os != boss and not danger.has(os) and not trapped.has(os) and _role(plan, os) != "secret":
					beats.rest = [os]
					break
			if not beats.rest.is_empty():
				break
	if beats.rest.is_empty():
		beats.rest = [String((levels[0] as Dictionary).get("entry", ""))]
	if boss != "":
		beats.climax = [boss]
	var sc: Dictionary = mission.get("shortcut", {})
	if not sc.is_empty():
		beats.way_out = [String(sc.get("from_room", ""))]
	elif String((mission.get("way_out", {}) as Dictionary).get("type", "")) == "none":
		beats.way_out = [String(mission.way_out.from_room)]
	var missing: Array = []
	for b: String in BEATS:
		if (beats[b] as Array).is_empty() or String(beats[b][0]) == "":
			missing.append(b)
	var h1 := 0
	var h2 := 0
	for i in n:
		var d := int(danger.get(String(spine[i]), 0))
		if i < n / 2:
			h1 += d
		else:
			h2 += d
	return {beats = beats, missing = missing, ramp = [h1, h2], ok = missing.is_empty() and h2 >= h1}


static func _level_of(plan: Dictionary, rid: String) -> int:
	var levels: Array = plan.get("levels", [])
	for i in levels.size():
		if ((levels[i] as Dictionary).get("rooms", {}) as Dictionary).has(rid):
			return i
	return -1


static func _role(plan: Dictionary, rid: String) -> String:
	for L: Variant in plan.get("levels", []):
		var rooms: Dictionary = (L as Dictionary).get("rooms", {})
		if rooms.has(rid):
			return String((rooms[rid] as Dictionary).get("role", ""))
	return ""
