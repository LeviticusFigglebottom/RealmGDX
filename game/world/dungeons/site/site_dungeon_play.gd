class_name SiteDungeonPlay
extends RefCounted
## The rules of a site dungeon's mechanics at play time (pure: no nodes, no voxels touched here). A player slot uses a
## mission point of a built level (SiteDungeonBuilder.build_level(...).mission_points) and the shared and per-slot
## state lives in SiteDungeonSave; the answer says which blockers (built.blockers ids) now stand open, so the scene
## clears those voxel boxes, and which story events happened (for SiteDungeonStory.hooks(plan).deeds).
##
##   key:<lock>       kind key: the slot takes the key (theirs alone). kind lever / valve / seal: the slot pulls the
##                    lever, turns the valve (the water falls), breaks the ward: the lock opens for everyone.
##   lock:<lock>      a key lock opens for everyone once a slot that holds its key uses it; other kinds answer "use
##                    the lever/valve/seal" (the lock stays shut).
##   secret:<id>      the slot finds the secret door (their discovery); it stands open for everyone.
##   oneway:<edge>    opens from the deep side only (`from_room`, the room the slot stands in); the plan's shortcut edge
##                    also marks the shortcut opened.
##   reward:<n>       the slot empties the reward room (once for everyone).
##   trap:<id>        sprung (shared).
##   boss / set_piece / mech:* / spiral:*   nothing to open: {ok, opened: []}.
## No player singletons: every call takes a player_slot (MULTIPLAYER_READY).


## Blocker ids of `built` that stand open in `save` for `site_id` (to clear when a level is built or loaded).
static func open_blockers(save: SiteDungeonSave, site_id: String, built: Dictionary) -> Array:
	var st := save.site_state(site_id)
	var out: Array = []
	for b: Dictionary in built.get("blockers", []):
		var id := String(b.id)
		var parts := id.split(":", true, 1)
		if parts.size() < 2:
			continue
		var open := false
		match parts[0]:
			"lock": open = (st.get("locks_opened", []) as Array).has(parts[1])
			"secret": open = (st.get("secrets_opened", []) as Array).has(parts[1])
			"oneway": open = (st.get("oneways_opened", []) as Array).has(parts[1])
		if open and not SiteDoors.is_shut(st, id):
			out.append(id)
	for b: Dictionary in built.get("breakables", []):
		if (st.get("broken", []) as Array).has(String(b.id)):
			out.append(String(b.id))
	out.sort()
	return out


## The blockers of `built` still shut: {id: true} (SiteDungeonWalk.lint opts.closed).
static func closed_blockers(save: SiteDungeonSave, site_id: String, built: Dictionary) -> Dictionary:
	var open := open_blockers(save, site_id, built)
	var out := {}
	for b: Dictionary in built.get("blockers", []):
		if not open.has(String(b.id)):
			out[String(b.id)] = true
	return out


## `player_slot` uses mission point `point_id` of `built` (a level of `plan`), standing in room `from_room`.
## Returns {ok, why, opened: [blocker ids now open], events: [story event ids]}.
static func use(save: SiteDungeonSave, plan: Dictionary, built: Dictionary, player_slot: int, point_id: String, from_room := "") -> Dictionary:
	var site_id := String(plan.get("site_id", ""))
	var mp: Dictionary = (built.get("mission_points", {}) as Dictionary).get(point_id, {})
	if mp.is_empty() or not SiteDungeonSave.is_valid_slot(player_slot) or site_id == "":
		return _r(false, "no_such_point")
	var parts := point_id.split(":", true, 1)
	var id := parts[1] if parts.size() > 1 else ""
	match parts[0]:
		"key":
			var lock := _lock(plan, id)
			var gp := SiteLive.guard_of(plan, "key", id)      # the riddle over it gives it, and must be worked first
			if gp != "" and not save.is_puzzle_solved(site_id, gp) and not save.is_lock_open(site_id, id):
				return _r(false, "the_mechanism_holds_it")
			if String(lock.get("kind", "key")) == "key":
				var r := save.take_key(player_slot, site_id, id)
				return _r(bool(r.ok), "" if bool(r.first) else "already_held")
			var r2 := save.open_lock(player_slot, site_id, id)
			return _r(bool(r2.ok), "" if bool(r2.first) else "already_open", ["lock:" + id] if bool(r2.first) else [])
		"lock":
			if save.is_lock_open(site_id, id):
				return _r(true, "already_open")
			var lock := _lock(plan, id)
			if String(lock.get("kind", "key")) != "key":
				return _r(false, "use_the_" + String(lock.get("kind", "")))
			if not save.has_key(player_slot, site_id, id):
				return _r(false, "no_key")
			save.open_lock(player_slot, site_id, id)
			return _r(true, "", ["lock:" + id])
		"secret":
			var r := save.find_secret(player_slot, site_id, id)
			return _r(bool(r.ok), "", ["secret:" + id] if bool(r.first) else [], r.events)
		"oneway":
			if from_room != String(mp.get("from_room", "")):
				return _r(false, "barred_from_this_side")
			var r := save.open_oneway(player_slot, site_id, id)
			var ev: Array = []
			if String((plan.get("mission", {}) as Dictionary).get("shortcut", {}).get("edge", "")) == id:
				save.open_shortcut(player_slot, site_id)
				ev.append("shortcut_opened")
			return _r(bool(r.ok), "" if bool(r.first) else "already_open", ["oneway:" + id] if bool(r.first) else [], ev)
		"reward":
			var gr := SiteLive.guard_of(plan, "reward", String(mp.get("room", "")))
			if gr != "" and not save.is_puzzle_solved(site_id, gr):
				return _r(false, "the_mechanism_holds_it")
			var r := save.loot_reward(player_slot, site_id, String(mp.get("room", "")), plan)
			return _r(bool(r.ok), "" if bool(r.ok) else "already_looted", [], r.events)
		"trap":
			var r := save.spring_trap(site_id, id)
			return _r(bool(r.ok), "")
	return _r(true, "")


static func _lock(plan: Dictionary, id: String) -> Dictionary:
	for l: Dictionary in (plan.get("mission", {}) as Dictionary).get("locks", []):
		if String(l.id) == id:
			return l
	return {}


static func _r(ok: bool, why: String, opened: Array = [], events: Array = []) -> Dictionary:
	return {ok = ok, why = why, opened = opened, events = events}
