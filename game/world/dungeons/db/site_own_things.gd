class_name SiteOwnThings
extends RefCounted
## The one thing a dungeon has that no other of its kind near it has (docs/cloud/db/OWN.md): what the planner deals as
## mission.own = {id, room, level} made to work in play. The rows are theme data (dungeons/own.json: kinds.<kind>[]; a
## place laid out by hand has its own in its document, mission.own). It stands at a clue spot of its room as a point of
## SiteLive ("own:<id>"); the interact key looks first (its `line`: what it is and what it may cost), then does it, once
## for the whole world (SiteDungeonSave puzzles_solved holds "own:<id>": no new save field).
##   row(id, kind, plan)      the row behind a dealt id ({} when there is none)
##   fits(plan, room, row)    may the planner deal it there: is there something for it to do in that place
##   point(plan, level)       its SiteLive point on a level ({} when it stands on another, or the plan was dealt none)
##   use(sd, slot, point, player_slot, act)   ValleySiteDungeons.use_s_point's answer
##   stand(sd, slot)          the plain thing that is drawn until the PC lanes draw the piece
##   lint(doc, kinds, props)  what is wrong with the list
## What a row `does` goes over the CommandBus (site_dungeon_progress: open_lock, find_secret, open_oneway, spring_trap,
## boss_learn, solve_puzzle) and the ItemLedger (add_site_find); health and light are the level's own.

const SUB := "dungeons/own.json"
const PREFIX := "own:"
const AT := ["set_piece", "boss", "entrance", "any"]
const OPENS := ["lock", "secret", "way"]
const VERBS := ["opens", "teaches", "warns", "mends", "pays", "lights", "wakes", "costs"]
const GIVES := ["opens", "teaches", "warns", "mends", "pays", "lights"]       # a row that only takes is no gift
const LEAST := 8                       # rows a kind
const LIGHT_K := 1.8                   # how much brighter a lit room is
const BY_TIER := [1.0, 1.3, 1.7, 2.2, 2.8, 3.5]      # what it pays, by the place's tier


static func doc() -> Dictionary:
	var v: Variant = ThemeData.cached_json(SUB)
	return v if v is Dictionary else {}


static func rows(kind: String, D: Dictionary = {}) -> Array:
	return ((D if not D.is_empty() else doc()).get("kinds", {}) as Dictionary).get(kind, [])


static func row(id: String, kind: String, plan: Dictionary = {}) -> Dictionary:
	var laid: Dictionary = (SitePreset.of(plan).get("mission", {}) as Dictionary).get("own", {})
	if not laid.is_empty() and String(laid.get("id", "")) == id:
		return laid
	for r: Dictionary in rows(kind):
		if String(r.id) == id:
			return r
	return {}


## The dealt thing's row with its room and level ({} when the plan was dealt none or names one the theme has not).
static func of(plan: Dictionary) -> Dictionary:
	var o: Dictionary = (plan.get("mission", {}) as Dictionary).get("own", {})
	if o.is_empty():
		return {}
	var r := row(String(o.get("id", "")), String(plan.get("kind", "")), plan)
	if r.is_empty():
		return {}
	var out := r.duplicate()
	out["room"] = String(o.get("room", ""))
	out["level"] = int(o.get("level", 0))
	return out


# ------------------------------------------------------------------ what there is for it to do

## May `r` stand in `room` of `plan`: the room is of the sort it asks for, no hidden room, and what it does has something
## to be done to (a lock whose far side the room is not on, a hidden door or a one-way door of the level, a plate, a lord).
static func fits(plan: Dictionary, room: String, r: Dictionary) -> bool:
	var lv := SiteMission._lvl(room)
	if lv >= (plan.levels as Array).size() or not ((plan.levels[lv] as Dictionary).rooms as Dictionary).has(room):
		return false
	var m: Dictionary = plan.mission
	var role := String((plan.levels[lv].rooms[room] as Dictionary).role)
	if role == "secret":
		return false
	match String(r.get("at", "any")):
		"set_piece":
			if not (m.get("set_pieces", []) as Array).any(func(s: Dictionary) -> bool: return String(s.room) == room):
				return false
		"boss":
			if room != String((m.get("boss", {}) as Dictionary).get("room", "")):
				return false
		"entrance":
			if room != String(plan.levels[0].entry):
				return false
	var does: Dictionary = r.get("does", {})
	if does.has("opens") and _shut(plan, lv, room, String(does.opens), {}).is_empty():
		return false
	if bool(does.get("teaches", false)) and DbBossBook.boss_pack(plan).is_empty():
		return false
	if bool(does.get("warns", false)) and not (m.get("traps", []) as Array).any(func(t: Dictionary) -> bool: return int(t.level) == lv):
		return false
	return true


## The next shut thing of sort `what` on level `lv` that a hero in `room` could open with it, as a bus step
## [action, arg]; [] when none is left. `st`: SiteDungeonSave.site_state ({} = nothing open yet).
static func _shut(plan: Dictionary, lv: int, room: String, what: String, st: Dictionary) -> Array:
	var m: Dictionary = plan.mission
	match what:
		"lock":
			for l: Dictionary in m.get("locks", []):
				if int(l.level) != lv or (st.get("locks_opened", []) as Array).has(String(l.id)):
					continue
				if (SiteDungeonLint.solve(plan, String(plan.levels[0].entry), {String(l.id): true}).reached as Dictionary).has(room):
					return ["open_lock", String(l.id)]
		"secret":
			for s: Dictionary in m.get("secrets", []):
				if int(s.level) == lv and not (st.get("secrets_opened", []) as Array).has(String(s.id)):
					return ["find_secret", String(s.id)]
		"way":
			for e: Dictionary in (plan.levels[lv] as Dictionary).edges:
				if String(e.kind) == "oneway" and not (st.get("oneways_opened", []) as Array).has(String(e.id)):
					return ["open_oneway", String(e.id)]
	return []


# ------------------------------------------------------------------ the point

## {id: point} for SiteLive.points: at most one, on its own level. `spot`: where in its room (voxels).
static func point(plan: Dictionary, level: int, spot: Callable) -> Dictionary:
	var o := of(plan)
	if o.is_empty() or int(o.level) != level or not ((plan.levels[level] as Dictionary).rooms as Dictionary).has(String(o.room)):
		return {}
	var id := PREFIX + String(o.id)
	return {id: {kind = "own", pos = spot.call(String(o.room)), room = String(o.room), text = String(o.line), ref = id}}


static func word(key: String) -> String:
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


## The interact key's words: a look first, then what it does, then that it is spent.
static func prompt(plan: Dictionary, looked: bool) -> String:
	var o := of(plan)
	return word("look") if o.is_empty() or not looked else word("prompt").replace("{do}", String(o.get("do", "")))


static func spent(save: SiteDungeonSave, site_id: String, plan: Dictionary) -> bool:
	return save != null and save.is_puzzle_solved(site_id, PREFIX + String(((plan.get("mission", {}) as Dictionary).get("own", {}) as Dictionary).get("id", "")))


# ------------------------------------------------------------------ play

## `act` "" looks; anything else does it (once). The answer has ValleySiteDungeons.use_s_point's shape, and `hero`: the
## health it gave or took ({mends, costs}).
static func use(sd: ValleySiteDungeons, slot: int, p: Dictionary, player_slot: int, act: String) -> Dictionary:
	var st: Dictionary = sd.slots[slot]
	var plan: Dictionary = st.plan
	var site_id := String(st.site_id)
	var session: Object = sd.world.get(&"session")
	var save := ValleySiteDungeons.save_of(session)
	var o := of(plan)
	var out := {ok = true, why = "", text = "", verbs = [], solved = false, events = [], opened = [], results = [], hero = {}}
	if o.is_empty() or save == null or session == null:
		out.ok = false
		out.why = "no_such_point"
		return out
	if spent(save, site_id, plan):
		out.solved = true
		out.why = "already_solved"
		out.text = word("spent")
		return out
	if act == "":
		out.text = String(o.line)
		out.verbs = ["do"]
		return out
	var steps: Array = []
	var does: Dictionary = o.does
	var state := save.site_state(site_id)
	if does.has("opens"):
		var s := _shut(plan, int(o.level), String(o.room), String(does.opens), state)
		if s.is_empty():
			out.text = word("nothing")        # somebody was there before it; it can still do the rest
		else:
			steps.append(s)
	if bool(does.get("warns", false)):
		for t: Dictionary in plan.mission.get("traps", []):
			if int(t.level) == int(o.level) and not (state.get("traps_sprung", []) as Array).has(String(t.id)):
				steps.append(["spring_trap", String(t.id)])
	if bool(does.get("teaches", false)):
		steps.append(["boss_learn", "own"])
	steps.append(["solve_puzzle", String(p.ref)])
	for step: Array in steps:
		var c: Variant = session.call(&"submit_sim_command", player_slot, &"site_dungeon_progress", {site_id = site_id, action = String(step[0]), arg = step[1]})
		(out.results as Array).append(c)
	out.solved = spent(save, site_id, plan)
	if not bool(out.solved):
		out.ok = false
		out.why = "refused"
		return out
	if out.text == "":
		out.text = String(o.after)
	if int(does.get("pays", 0)) > 0:
		_pay(session, player_slot, plan, String(o.room), int(does.pays))
	var hero := {mends = int(does.get("mends", 0)), costs = int(does.get("costs", 0))}
	out.hero = hero
	_body(st, player_slot, hero)
	if bool(does.get("lights", false)):
		_light(st, String(o.room))
	if bool(does.get("wakes", false)):
		_wake(sd, slot, plan, p, player_slot)
	out.opened = sd.sync_blockers(slot)
	return out


static func paid(plan: Dictionary, base: int) -> int:
	return int(round(base * float(BY_TIER[clampi(int(plan.get("tier", 1)), 1, 6) - 1])))


static func _pay(session: Object, player_slot: int, plan: Dictionary, room: String, base: int) -> void:
	var led := SiteLoot.ledger_of(session, player_slot)
	if led == null:
		return
	led.submit_command(player_slot, "add_site_find", {site_id = String(plan.site_id), room_id = room, place = SiteLoot._place(session, plan), finds = [],
		cp = paid(plan, base), goods = []})
	var purse: Object = session.get(&"purse")   # theme-lint: ok (ValleySession member name: the one purse)
	if purse != null:
		purse.call(&"reconcile", player_slot)


## Health given or taken: never the last of it, like the site's plates.
static func _body(st: Dictionary, player_slot: int, hero: Dictionary) -> void:
	var best: Variant = st.get("bestiary", null)
	if not (best is DungeonBestiary) or not is_instance_valid(best):
		return
	for r: Dictionary in (best as DungeonBestiary)._rows:
		var act := r.get("actor") as RigActor
		if int(r.get("slot", 0)) == player_slot and act != null and is_instance_valid(act) and act.vitals != null and not act.is_down():
			act.vitals.hp = clampf(act.vitals.hp + float(hero.mends) - float(hero.costs), 1.0, maxf(act.vitals.max_hp, 1.0))
			return


## Whoever keeps the room hears it, else whoever keeps a room next to it.
static func _wake(sd: ValleySiteDungeons, slot: int, plan: Dictionary, p: Dictionary, player_slot: int) -> void:
	var best: Variant = (sd.slots[slot] as Dictionary).get("bestiary", null)
	if not (best is DungeonBestiary) or not is_instance_valid(best):
		return
	var room := String(p.room)
	var near: Array = [room]
	for e: Dictionary in (plan.levels[SiteMission._lvl(room)] as Dictionary).edges:
		if String(e.a) == room or String(e.b) == room:
			near.append(String(e.b) if String(e.a) == room else String(e.a))
	for rid: String in near:
		if (best as DungeonBestiary).rouse_keeper(player_slot, sd._stand_world(slot, p.pos as Vector3i), rid) != "":
			return


static func _light(st: Dictionary, room: String) -> void:
	var n: Variant = st.get("node", null)
	var vis: Node = (n as Node).get_node_or_null(^"DungeonVisuals") if n is Node and is_instance_valid(n) else null
	var rm: Dictionary = ((st.built as Dictionary).get("rooms", {}) as Dictionary).get(room, {})
	if vis == null or rm.is_empty():
		return
	var lo := (Vector3(rm.lo as Vector3i) + (st.local_off as Vector3)) * ValleySiteDungeons.S
	var hi := (Vector3(rm.hi as Vector3i) + (st.local_off as Vector3)) * ValleySiteDungeons.S
	for l: Node in vis.find_children("*", "OmniLight3D", true, false):
		if AABB(lo, hi - lo).has_point((n as Node3D).global_transform.affine_inverse() * (l as OmniLight3D).global_position):
			(l as OmniLight3D).light_energy *= LIGHT_K


## Level assembled in slot `slot`: the thing stands in it (a plain block of the piece's own size, never in the way: no
## body), and a room it lit before is lit. [NEEDS PC GPU REVIEW] the piece itself is the PC lanes' to draw.
static func stand(sd: ValleySiteDungeons, slot: int) -> void:
	var st: Dictionary = sd.slots[slot]
	var plan: Dictionary = st.plan
	var o := of(plan)
	if o.is_empty() or int(o.level) != int(st.level):
		return
	var n: Node3D = st.node
	if n.get_node_or_null(^"DungeonVisuals") == null:
		return
	var pts := SiteLive.points(plan, int(st.level))
	var p: Dictionary = pts.get(PREFIX + String(o.id), {})
	if p.is_empty():
		return
	var prop: Dictionary = (RoomBlueprints.library().get("props", {}) as Dictionary).get(String(o.piece), {})
	var size: Array = prop.get("size", [0.6, 0.6, 0.8])
	var mi := MeshInstance3D.new()
	mi.name = "OwnThing"
	var box := BoxMesh.new()
	box.size = Vector3(clampf(float(size[0]), 0.3, 1.2), clampf(float(size[2]), 0.3, 1.2), clampf(float(size[1]), 0.3, 1.2))
	mi.mesh = box
	n.add_child(mi)
	mi.global_position = sd._stand_world(slot, p.pos as Vector3i) + Vector3(0.0, box.size.y * 0.5 - 0.3 * ValleySiteDungeons.S, 0.0)
	mi.set_meta(&"piece", String(o.piece))
	if bool((o.does as Dictionary).get("lights", false)) and spent(ValleySiteDungeons.save_of(sd.world.get(&"session")), String(st.site_id), plan):
		_light(st, String(o.room))


# ------------------------------------------------------------------ the list

## What is wrong with list `D` ([] = nothing): a kind without its eight, an id twice, a room sort, verb or piece nobody
## knows, a row that gives nothing, one without words, two rows of a kind that say or do the very same.
static func lint(D: Dictionary, kinds: Array, props: Dictionary) -> Array[String]:
	var v: Array[String] = []
	for k: String in ["prompt", "look", "nothing", "spent"]:
		if String((D.get("words", {}) as Dictionary).get(k, "")) == "":
			v.append("words:%s" % k)
	for k: Variant in (D.get("kinds", {}) as Dictionary).keys():
		if not kinds.has(k):
			v.append("no such kind: %s" % String(k))
	for k: Variant in kinds:
		var list: Array = rows(String(k), D)
		if list.size() < LEAST:
			v.append("%s: %d rows" % [String(k), list.size()])
		var ids := {}
		var lines := {}
		var sorts := {}
		for r: Dictionary in list:
			var at := "%s/%s" % [String(k), String(r.get("id", "?"))]
			for x: String in row_faults(r, props):
				v.append("%s: %s" % [at, x])
			if ids.has(r.get("id", "")):
				v.append("%s: twice" % at)
			if lines.has(r.get("line", "")):
				v.append("%s: says what another says" % at)
			ids[r.get("id", "")] = true
			lines[r.get("line", "")] = true
			for g: String in GIVES:
				if (r.get("does", {}) as Dictionary).has(g):
					sorts[g] = true
		if list.size() >= LEAST and sorts.size() < 5:
			v.append("%s: only %d sorts of gift" % [String(k), sorts.size()])
		if not list.any(func(r: Dictionary) -> bool: return String(r.get("at", "")) == "any" and not (r.get("does", {}) as Dictionary).has("opens") and not (r.get("does", {}) as Dictionary).has("warns")):
			v.append("%s: none that fits every plan" % String(k))
	return v


static func row_faults(r: Dictionary, props: Dictionary) -> Array[String]:
	var v: Array[String] = []
	for k: String in ["id", "do", "line", "after"]:
		if String(r.get(k, "")) == "" or (k != "id" and String(r.get(k, "")).contains("{")):
			v.append("no %s" % k)
	if not String(r.get("id", "")).is_valid_identifier():
		v.append("id")
	if not AT.has(String(r.get("at", ""))):
		v.append("at %s" % String(r.get("at", "")))
	if not props.has(String(r.get("piece", ""))):
		v.append("piece %s" % String(r.get("piece", "")))
	var does: Dictionary = r.get("does", {})
	if not does.keys().any(func(k: Variant) -> bool: return GIVES.has(String(k))):
		v.append("gives nothing")
	for k: Variant in does.keys():
		if not VERBS.has(String(k)):
			v.append("does %s" % String(k))
	if does.has("opens") and not OPENS.has(String(does.opens)):
		v.append("opens %s" % String(does.opens))
	if int(does.get("mends", 0)) > 60 or int(does.get("pays", 0)) > 120 or int(does.get("costs", 0)) > 20:
		v.append("too much")
	return v
