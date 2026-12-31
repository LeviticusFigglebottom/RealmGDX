class_name SiteDungeonSave
extends RefCounted
## Every site dungeon's state in the save (docs/slice/site-dungeons/STORY.md "Saves", docs/SAVES.md `DUNG`): a
## GameSession subsystem "site_dungeons", chunk `DUNG`, mixed scope, beside the Hollowbone Barrow's "barrow" adapter.
##   shared section 255, keyed by site id: what changed in the place for everyone: locks opened, secret doors
##     opened, the shortcut opened, traps sprung, reward rooms emptied, occupant packs slain, boss slain, cleared;
##   per player slot, keyed by site id: what that player has: keys taken, secrets found, levels visited, rewards
##     they took, packs they slew, and the stage of the dungeon's errand in their journal ("" | "open" | "done").
## No player singletons (MULTIPLAYER_READY): every per-player answer takes a player_slot. Ids are the plan's own
## (lock, secret and trap ids, room ids, `pack_key`), levels are ints; sets are stored as sorted Arrays so the same
## state always writes the same bytes. Whole numbers and strings only (canonical JSON keeps them exact); no
## var_to_bytes, no store_var.

const SUB_NAME := "site_dungeons"
const SCHEMA_VERSION := 1
const SHARED_SETS := ["locks_opened", "secrets_opened", "oneways_opened", "traps_sprung", "rewards_looted", "packs_slain"]
const SHARED_FLAGS := ["shortcut_opened", "boss_slain", "cleared"]
const SLOT_SETS := ["keys_taken", "secrets_found", "rewards_taken", "packs_slain"]
const SLOT_INT_SETS := ["levels_visited"]
## Cloud S (puzzles, clues): sets written only when they hold something, so a save without them stays byte-equal.
## cloud DB: delve_falls (falls the place remembers), boss_end (how its boss was settled), trophy (what its slain boss left to be taken by hand: SiteTrophy), posts (prices paid, rests taken, what a den asked: SitePostsSave); delve_marks (supplies found,
## falls of this player, DelveRecord), boss_phase (the phase a fight now on has come to: ["1"], DbBossLive._resume), boss_known (where its boss's weakness was learnt), boss_strokes (what he has learnt of its strokes, BossLessons)
const BODIES := "bodies_slain"      # single bodies ("<pack_key>#n") put down of packs that still stand
const SHARED_OPT_SETS := ["puzzles_solved", "puzzles_skipped", "delve_falls", "boss_end", "trophy", "boss_phase", "boss_hall", "posts", "puzzle_marks", BODIES]
const SLOT_OPT_SETS := ["clues_read", "delve_marks", "boss_known", "boss_strokes"]
const STAGES := ["", "open", "done"]

var shared: Dictionary = {}          # site_id -> {SHARED_SETS: Array[String], SHARED_FLAGS: int 0/1}
var slots: Dictionary = {}           # player_slot (int) -> {site_id -> {SLOT_SETS, levels_visited: Array[int], stage}}
## Cloud DB life after (SiteAfterLive): {day, sites: {site_id -> row}}; written as DUNG[255] `after` only when a site
## has a row, so a save without it stays byte-equal.
var after: Dictionary = {}
## Cloud DB loot (SiteLootBook, docs/cloud/db/LOOT.md): uniques and keepsakes taken, boss hoards granted (255) and
## per slot keepsake promises, charts, the key ring's spent locks. Written as "loot" only when not empty.
var loot_world: Dictionary = {}
var loot_slots: Dictionary = {}      # player_slot (int) -> SiteLootBook slot row
## The plans of the sites that have a record (SiteKept): site_id -> {rev, plan}; written as "plans" only when there is one.
## `away` true in a row: its kind's mod is off and another plan stands there (SiteKept.lay).
var kept: Dictionary = {}
var moved: Dictionary = {}           # site_id -> true: since this save was made its plan has given way to another, or come back (not saved)


## Registers the adapter on `session.game_session` (idempotent); null when the session has none.
static func register(session: Object) -> SiteDungeonSave:
	var gs: Object = session.get("game_session") if session != null else null
	if gs == null or not gs.has_method(&"register_subsystem"):
		return null
	var cur: Object = gs.call(&"get_subsystem", SUB_NAME)
	if cur is SiteDungeonSave:
		return cur as SiteDungeonSave
	var a := SiteDungeonSave.new()
	gs.call(&"register_subsystem", SUB_NAME, a)
	return a


static func of(session: Object) -> SiteDungeonSave:
	var gs: Object = session.get("game_session") if session != null else null
	if gs == null or not gs.has_method(&"get_subsystem"):
		return null
	var cur: Object = gs.call(&"get_subsystem", SUB_NAME)
	return cur as SiteDungeonSave if cur is SiteDungeonSave else register(session)


## The key of an occupant pack line of a plan (`occupants.packs[]`): level, room and species.
static func pack_key(pack: Dictionary) -> String:
	return "%d/%s/%s" % [int(pack.get("level", 0)), String(pack.get("room", "")), String(pack.get("species", ""))]


static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot < 255


# ------------------------------------------------------------------ state

static func _blank_site() -> Dictionary:
	var d := {}
	for k: String in SHARED_SETS:
		d[k] = []
	for k: String in SHARED_FLAGS:
		d[k] = 0
	return d


static func _blank_slot_site() -> Dictionary:
	var d := {}
	for k: String in SLOT_SETS:
		d[k] = []
	for k: String in SLOT_INT_SETS:
		d[k] = []
	d["stage"] = ""
	return d


func _site(site_id: String) -> Dictionary:
	if not shared.has(site_id):
		_first(site_id)
		shared[site_id] = _blank_site()
	return shared[site_id]


func _slot_site(player_slot: int, site_id: String) -> Dictionary:
	if not slots.has(player_slot):
		slots[player_slot] = {}
	var s: Dictionary = slots[player_slot]
	if not s.has(site_id):
		_first(site_id)
		s[site_id] = _blank_slot_site()
	return s[site_id]


## The first record of a site: its plan is today's (SiteKept).
func _first(site_id: String) -> void:
	if not kept.has(site_id) and not site_ids().has(site_id):
		kept[site_id] = {"rev": SiteKept.REV}


## Adds `v` to the sorted set `arr`; true when it was not there.
static func _add(arr: Array, v: Variant) -> bool:
	if arr.has(v):
		return false
	arr.append(v)
	arr.sort()
	return true


## A copy of the shared state of a site (blank when nothing happened there).
func site_state(site_id: String) -> Dictionary:
	return (shared.get(site_id, _blank_site()) as Dictionary).duplicate(true)


## A copy of `player_slot`'s state in a site (blank when the slot has not been there).
func slot_state(player_slot: int, site_id: String) -> Dictionary:
	return ((slots.get(player_slot, {}) as Dictionary).get(site_id, _blank_slot_site()) as Dictionary).duplicate(true)


func site_ids() -> Array:
	var ids := {}
	for k: Variant in shared.keys():
		ids[k] = true
	for s: Variant in slots.values():
		for k: Variant in (s as Dictionary).keys():
			ids[k] = true
	var out: Array = ids.keys()
	out.sort()
	return out


# ------------------------------------------------------------------ what happens in a dungeon
# Each returns {ok, first (bool: the first time), events: [String]}: the story events it completes (boss_slain,
# cleared, looted, secret_found, level_reached), which the caller turns into SiteDungeonStory.hooks(plan) records.

func _r(ok: bool, first: bool, events: Array = []) -> Dictionary:
	return {"ok": ok, "first": first, "events": events}


func take_key(player_slot: int, site_id: String, lock_id: String) -> Dictionary:
	if not is_valid_slot(player_slot) or site_id == "" or lock_id == "":
		return _r(false, false)
	return _r(true, _add(_slot_site(player_slot, site_id).keys_taken, lock_id))


func has_key(player_slot: int, site_id: String, lock_id: String) -> bool:
	return (slot_state(player_slot, site_id).keys_taken as Array).has(lock_id)


func open_lock(player_slot: int, site_id: String, lock_id: String) -> Dictionary:
	if not is_valid_slot(player_slot) or site_id == "" or lock_id == "":
		return _r(false, false)
	return _r(true, _add(_site(site_id).locks_opened, lock_id))


func is_lock_open(site_id: String, lock_id: String) -> bool:
	return (site_state(site_id).locks_opened as Array).has(lock_id)


## A secret found by `player_slot`: their discovery, and the door stands open for everyone.
func find_secret(player_slot: int, site_id: String, secret_id: String) -> Dictionary:
	if not is_valid_slot(player_slot) or site_id == "" or secret_id == "":
		return _r(false, false)
	var first := _add(_slot_site(player_slot, site_id).secrets_found, secret_id)
	_add(_site(site_id).secrets_opened, secret_id)
	return _r(true, first, ["secret_found"] if first else [])


func open_shortcut(player_slot: int, site_id: String) -> Dictionary:
	if not is_valid_slot(player_slot) or site_id == "":
		return _r(false, false)
	var st := _site(site_id)
	var first := int(st.shortcut_opened) == 0
	st.shortcut_opened = 1
	return _r(true, first)


## A one-way door (a loop that skipped a lock) opened from its deep side: open for everyone from then on.
func open_oneway(player_slot: int, site_id: String, edge_id: String) -> Dictionary:
	if not is_valid_slot(player_slot) or site_id == "" or edge_id == "":
		return _r(false, false)
	return _r(true, _add(_site(site_id).oneways_opened, edge_id))


func spring_trap(site_id: String, trap_id: String) -> Dictionary:
	if site_id == "" or trap_id == "":
		return _r(false, false)
	return _r(true, _add(_site(site_id).traps_sprung, trap_id))


## `player_slot` empties a reward room. Not `ok` when someone already did: the chest is empty for everyone.
func loot_reward(player_slot: int, site_id: String, room_id: String, plan: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(player_slot) or site_id == "" or room_id == "":
		return _r(false, false)
	if not _add(_site(site_id).rewards_looted, room_id):
		return _r(false, false)
	_add(_slot_site(player_slot, site_id).rewards_taken, room_id)
	var ev: Array = ["looted"]
	ev.append_array(_cleared_events(site_id, plan))
	return _r(true, true, ev)


## `player_slot` slays an occupant pack (`pack_key`). With the plan, a boss pack also marks the boss slain.
func slay(player_slot: int, site_id: String, key: String, plan: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(player_slot) or site_id == "" or key == "":
		return _r(false, false)
	var st := _site(site_id)
	var first := _add(st.packs_slain, key)
	_add(_slot_site(player_slot, site_id).packs_slain, key)
	if st.has(BODIES):                       # (the pack says it for all of them)
		st[BODIES] = (st[BODIES] as Array).filter(func(b: Variant) -> bool: return String(b).get_slice("#", 0) != key)
		if (st[BODIES] as Array).is_empty():
			st.erase(BODIES)
	var ev: Array = []
	if first and not plan.is_empty():
		for pk: Variant in (plan.get("occupants", {}) as Dictionary).get("packs", []):
			if pk is Dictionary and pack_key(pk) == key and String((pk as Dictionary).get("role", "")) == "boss" and int(st.boss_slain) == 0:
				st.boss_slain = 1
				st.erase("boss_phase")
				ev.append("boss_slain")
		ev.append_array(_cleared_events(site_id, plan))
	return _r(true, first, ev)


## One body of a pack that still stands is down, and stays down: whoever falls after it does not meet it again.
func slay_body(site_id: String, body: String) -> Dictionary:
	if site_id == "" or not body.contains("#") or (_site(site_id).packs_slain as Array).has(body.get_slice("#", 0)):
		return _r(false, false)
	return _r(true, _add(_site(site_id).get_or_add(BODIES, []), body))


## The packs that are down and the single bodies of those that stand: what a level built now leaves out.
func fallen_of(site_id: String) -> Array:
	var st := site_state(site_id)
	return (st.get("packs_slain", []) as Array) + (st.get(BODIES, []) as Array)


func visit_level(player_slot: int, site_id: String, level: int) -> Dictionary:
	if not is_valid_slot(player_slot) or site_id == "" or level < 0:
		return _r(false, false)
	var first := _add(_slot_site(player_slot, site_id).levels_visited, level)
	return _r(true, first, ["level_reached"] if first and level > 0 else [])


## The errand's stage in `player_slot`'s journal: "" (not taken), "open", "done".
func set_stage(player_slot: int, site_id: String, p_stage: String) -> Dictionary:
	if not is_valid_slot(player_slot) or site_id == "" or not (p_stage in STAGES):
		return _r(false, false)
	var s := _slot_site(player_slot, site_id)
	var first := String(s.stage) != p_stage
	s.stage = p_stage
	return _r(true, first)


func stage(player_slot: int, site_id: String) -> String:
	return String(slot_state(player_slot, site_id).stage)


## Cleared = the boss is slain and every boss/guard/lair pack of the plan is slain (wanderers may roam on).
func _cleared_events(site_id: String, plan: Dictionary) -> Array:
	var st := _site(site_id)
	if plan.is_empty() or int(st.cleared) != 0:
		return []
	var has_boss := false
	for pk: Variant in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		if not (pk is Dictionary):
			continue
		var role := String((pk as Dictionary).get("role", ""))
		has_boss = has_boss or role == "boss"
		if role != "wander" and not bool((pk.get("scene", {}) as Dictionary).get("asleep", false)) and not (st.packs_slain as Array).has(pack_key(pk)):
			return []
	if has_boss and int(st.boss_slain) == 0 and not boss_settled(site_id):
		return []
	st.cleared = 1
	return ["cleared"]


# ------------------------------------------------------------------ GameSession subsystem protocol

func save_chunk_tag() -> String:
	return "DUNG"


func save_chunk_scope() -> String:
	return "mixed"


func save_shared_dict() -> Dictionary:
	var sites := {}
	for id: Variant in _sorted(shared.keys()):
		sites[String(id)] = _canon_site(shared[id], SHARED_SETS, [], SHARED_FLAGS)
		_canon_opt(shared[id], sites[String(id)], SHARED_OPT_SETS)
	var out := {"schema_version": SCHEMA_VERSION, "sites": sites}
	var aft := SiteAfter.canon(after)   # cloud DB life after: only when a site has a row
	if not aft.is_empty():
		out["after"] = aft
	var lw := SiteLootBook.canon_world(loot_world)   # cloud DB loot: only when something was found
	if not lw.is_empty():
		out["loot"] = lw
	if not kept.is_empty():
		var ks := {}
		for id2: Variant in _sorted(kept.keys()):
			ks[String(id2)] = (kept[id2] as Dictionary).duplicate()
		out["plans"] = ks
	return out


func load_shared_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "DUNG[255].site_dungeons is not a Dictionary"}
	var dd: Dictionary = d
	loot_world = SiteLootBook.clean_world(dd.get("loot", {}))   # cloud DB loot
	kept = {}
	moved = {}
	var ks: Variant = dd.get("plans", {})
	if ks is Dictionary:
		for id2: Variant in (ks as Dictionary).keys():
			var k: Variant = ks[id2]
			if k is Dictionary:
				var kr := {"rev": int((k as Dictionary).get("rev", 1))}
				if (k as Dictionary).get("plan") is String:
					kr["plan"] = String(k.plan)
				if (k as Dictionary).get("away") is bool and bool(k.away):
					kr["away"] = true
				kept[String(id2)] = kr
	if dd.is_empty():
		shared = {}
		after = {}
		return {"ok": true, "error": ""}
	var ver := int(dd.get("schema_version", 0))
	if ver < 1 or ver > SCHEMA_VERSION:
		return {"ok": false, "error": "DUNG[255].site_dungeons schema_version %s" % str(dd.get("schema_version", "?"))}
	var aft := SiteAfter.read(dd.get("after", {}))   # cloud DB life after
	if not bool(aft.ok):
		return {"ok": false, "error": "DUNG[255].site_dungeons.%s" % String(aft.error)}
	if not (dd.get("sites") is Dictionary):
		return {"ok": false, "error": "DUNG[255].site_dungeons.sites is not a Dictionary"}
	var out := {}
	for id: Variant in (dd.sites as Dictionary).keys():
		var row: Variant = dd.sites[id]
		if not (row is Dictionary):
			return {"ok": false, "error": "DUNG[255].site_dungeons.sites.%s is not a Dictionary" % String(id)}
		out[String(id)] = _read_site(row, _blank_site(), SHARED_SETS, [], SHARED_FLAGS)
		_read_opt(row, out[String(id)], SHARED_OPT_SETS)
	shared = out
	after = aft.after
	return {"ok": true, "error": ""}


func to_dict(player_slot: int) -> Dictionary:
	var sites := {}
	var mine: Dictionary = slots.get(player_slot, {})
	for id: Variant in _sorted(mine.keys()):
		var row := _canon_site(mine[id], SLOT_SETS, SLOT_INT_SETS, [])
		row["stage"] = String((mine[id] as Dictionary).get("stage", ""))
		_canon_opt(mine[id], row, SLOT_OPT_SETS)
		sites[String(id)] = row
	var ls := SiteLootBook.canon_slot(loot_slots.get(player_slot, {}))   # cloud DB loot
	if sites.is_empty() and ls.is_empty():
		return {}
	var out := {"schema_version": SCHEMA_VERSION, "sites": sites}
	if not ls.is_empty():
		out["loot"] = ls
	return out


func from_dict(player_slot: int, d: Variant) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "DUNG[%d].site_dungeons is not a Dictionary" % player_slot}
	var dd: Dictionary = d
	var ls := SiteLootBook.clean_slot(dd.get("loot", {}))   # cloud DB loot
	if ls.is_empty():
		loot_slots.erase(player_slot)
	else:
		loot_slots[player_slot] = ls
	if dd.is_empty():
		slots.erase(player_slot)
		return {"ok": true, "error": ""}
	var ver := int(dd.get("schema_version", 0))
	if ver < 1 or ver > SCHEMA_VERSION:
		return {"ok": false, "error": "DUNG[%d].site_dungeons schema_version %s" % [player_slot, str(dd.get("schema_version", "?"))]}
	if not (dd.get("sites") is Dictionary):
		return {"ok": false, "error": "DUNG[%d].site_dungeons.sites is not a Dictionary" % player_slot}
	var out := {}
	for id: Variant in (dd.sites as Dictionary).keys():
		var row: Variant = dd.sites[id]
		if not (row is Dictionary):
			return {"ok": false, "error": "DUNG[%d].site_dungeons.sites.%s is not a Dictionary" % [player_slot, String(id)]}
		var r := _read_site(row, _blank_slot_site(), SLOT_SETS, SLOT_INT_SETS, [])
		_read_opt(row, r, SLOT_OPT_SETS)
		var stg := String((row as Dictionary).get("stage", ""))
		r["stage"] = stg if stg in STAGES else ""
		out[String(id)] = r
	slots[player_slot] = out
	return {"ok": true, "error": ""}


## A canonical hash of the whole state (tests: equal state, equal hash).
func state_hash() -> String:
	var parts := {"shared": save_shared_dict()}
	(parts.shared as Dictionary).erase("plans")        # (what the planner made, not what happened)
	var ids := slots.keys()
	for ls: Variant in loot_slots.keys():   # cloud DB loot: a slot with loot rows only
		if not ids.has(ls):
			ids.append(ls)
	for s: Variant in _sorted(ids):
		var d := to_dict(int(s))
		if not d.is_empty():
			parts[str(s)] = d
	return JSON.stringify(parts, "", true).sha256_text()


static func _canon_site(src: Variant, sets: Array, int_sets: Array, flags: Array) -> Dictionary:
	var row: Dictionary = src if src is Dictionary else {}
	var o := {}
	for k: String in sets:
		var a: Array = []
		for v: Variant in row.get(k, []):
			a.append(String(v))
		a.sort()
		o[k] = a
	for k: String in int_sets:
		var a2: Array = []
		for v: Variant in row.get(k, []):
			a2.append(int(v))
		a2.sort()
		o[k] = a2
	for k: String in flags:
		o[k] = 1 if int(row.get(k, 0)) != 0 else 0
	return o


static func _read_site(row: Dictionary, blank: Dictionary, sets: Array, int_sets: Array, flags: Array) -> Dictionary:
	var r := blank
	for k: String in sets:
		var a: Array = []
		var src: Variant = row.get(k, [])
		if src is Array:
			for v: Variant in src:
				if (v is String or v is StringName) and not a.has(String(v)):
					a.append(String(v))
		a.sort()
		r[k] = a
	for k: String in int_sets:
		var a2: Array = []
		var src2: Variant = row.get(k, [])
		if src2 is Array:
			for v: Variant in src2:
				if (v is int or v is float) and not a2.has(int(v)):
					a2.append(int(v))
		a2.sort()
		r[k] = a2
	for k: String in flags:
		r[k] = 1 if int(row.get(k, 0)) != 0 else 0
	return r


static func _canon_opt(src: Variant, o: Dictionary, sets: Array) -> void:
	var row: Dictionary = src if src is Dictionary else {}
	for k: String in sets:
		var a: Array = []
		for v: Variant in row.get(k, []):
			a.append(String(v))
		if not a.is_empty():
			a.sort()
			o[k] = a


static func _read_opt(row: Dictionary, r: Dictionary, sets: Array) -> void:
	for k: String in sets:
		var src: Variant = row.get(k, [])
		if src is Array and not (src as Array).is_empty():
			var a: Array = []
			for v: Variant in src:
				if (v is String or v is StringName) and not a.has(String(v)):
					a.append(String(v))
			a.sort()
			r[k] = a


# ------------------------------------------------------------------ cloud S: puzzles and clues

## A puzzle of `site_id` solved (or skipped at its price) for everyone in the world. No story event (yet).
func solve_puzzle(site_id: String, puzzle_id: String, skipped := false) -> Dictionary:
	var st := _site(site_id)
	if not st.has("puzzles_solved"):
		st["puzzles_solved"] = []
	var first := _add(st["puzzles_solved"], puzzle_id)
	if skipped:
		if not st.has("puzzles_skipped"):
			st["puzzles_skipped"] = []
		_add(st["puzzles_skipped"], puzzle_id)
	return _r(true, first)


## How a puzzle worked by hand stands ("<puzzle>=<SitePuzzleHands.write>"), the same for everyone; an empty one is dropped.
func mark_puzzle(site_id: String, mark: String) -> Dictionary:
	var at := mark.find("=")
	if at <= 0 or mark.length() > 200:
		return _r(false, false)
	var st := _site(site_id)
	var had: Array = st.get("puzzle_marks", [])
	var head := mark.left(at + 1)
	var now: Array = []
	for m: String in had:
		if not m.begins_with(head):
			now.append(m)
	if mark.length() > at + 1:
		now.append(mark)
	now.sort()
	var changed := now != had
	if now.is_empty():
		st.erase("puzzle_marks")
	else:
		st["puzzle_marks"] = now
	return _r(true, changed)


func puzzle_mark(site_id: String, puzzle_id: String) -> String:
	for m: String in site_state(site_id).get("puzzle_marks", []):
		if m.begins_with(puzzle_id + "="):
			return m.substr(puzzle_id.length() + 1)
	return ""


func is_puzzle_solved(site_id: String, puzzle_id: String) -> bool:
	return (site_state(site_id).get("puzzles_solved", []) as Array).has(puzzle_id)


## A clue, mark or lore note read by `player_slot` (what one player learns stays theirs).
func read_clue(player_slot: int, site_id: String, clue_id: String) -> Dictionary:
	if not is_valid_slot(player_slot):
		return _r(false, false)
	var st := _slot_site(player_slot, site_id)
	if not st.has("clues_read"):
		st["clues_read"] = []
	var first := _add(st["clues_read"], clue_id)
	return _r(true, first)


func has_read(player_slot: int, site_id: String, clue_id: String) -> bool:
	return (slot_state(player_slot, site_id).get("clues_read", []) as Array).has(clue_id)


static func _sorted(keys: Array) -> Array:
	var a := keys.duplicate()
	a.sort()
	return a


# ------------------------------------------------------------------ cloud DB: bosses (docs/cloud/db/BOSSES.md)

## `player_slot` learnt the weakness of `site_id`'s boss from `source` (rumour, book, survivor): theirs alone.
func learn_boss(player_slot: int, site_id: String, source: String) -> Dictionary:
	if not is_valid_slot(player_slot) or site_id == "" or source == "":
		return _r(false, false)
	var st := _slot_site(player_slot, site_id)
	if not st.has("boss_known"):
		st["boss_known"] = []
	return _r(true, _add(st["boss_known"], source))


## What `player_slot` learnt of one stroke of `site_id`'s boss: `arg` "<lord>/<stroke>|told", "|answer", "|right" (kept as right1, right2), "|felled" (both gone).
func learn_stroke(player_slot: int, site_id: String, arg: String) -> Dictionary:
	var k := arg.get_slice("|", 0)
	var what := arg.get_slice("|", 1)
	if not is_valid_slot(player_slot) or site_id == "" or k == "" or not what in ["told", "answer", "right", "felled"]:
		return _r(false, false)
	if what == "felled":
		for sid: String in slots.get(player_slot, {}):
			var row: Dictionary = slots[player_slot][sid]
			if row.has("boss_strokes"):
				(row["boss_strokes"] as Array).erase(k + "|right1")
				(row["boss_strokes"] as Array).erase(k + "|right2")
				if (row["boss_strokes"] as Array).is_empty():
					row.erase("boss_strokes")
		return _r(true, false)
	var st := _slot_site(player_slot, site_id)
	if not st.has("boss_strokes"):
		st["boss_strokes"] = []
	var has: Array = st["boss_strokes"]
	return _r(true, _add(has, "%s|%s" % [k, what] if what != "right" else k + ("|right2" if has.has(k + "|right1") else "|right1")))


func boss_strokes(player_slot: int, site_id: String) -> Array:
	return (slot_state(player_slot, site_id).get("boss_strokes", []) as Array)


## Where `player_slot` learnt the weakness of `site_id`'s boss ([] = not at all).
func boss_known(player_slot: int, site_id: String) -> Array:
	return (slot_state(player_slot, site_id).get("boss_known", []) as Array)


## How `site_id`'s boss was settled other than by the sword, as tags: an ending id, "sealed@<day>" (shut in to
## starve), "starved" (it did). One ending a boss: a second, or one after it was slain, is refused (`tag` "starved"
## follows "sealed@" only). `pack_key` (the boss pack) is marked dealt with unless the tag is a seal; `slain` also
## marks the boss slain (the story's boss_slain event follows). `forfeit_room`: the boss reward room is emptied.
func end_boss(player_slot: int, site_id: String, tag: String, pack_key_s: String, slain: bool, forfeit_room: String, plan: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(player_slot) or site_id == "" or tag == "" or pack_key_s == "":
		return _r(false, false)
	var st := _site(site_id)
	var tags: Array = st.get("boss_end", [])
	var sealed := tags.any(func(t: Variant) -> bool: return String(t).begins_with("sealed@"))
	if int(st.boss_slain) != 0 or (not tags.is_empty() and not (tag == "starved" and sealed and not tags.has("starved"))):
		return _r(false, false)
	if tag == "starved" and not sealed:
		return _r(false, false)
	if not st.has("boss_end"):
		st["boss_end"] = []
	_add(st["boss_end"], tag)
	st.erase("boss_phase")
	var ev: Array = ["boss_ended"]
	if tag.begins_with("sealed@"):
		return _r(true, true, ev)
	_add(st.packs_slain, pack_key_s)
	_add(_slot_site(player_slot, site_id).packs_slain, pack_key_s)
	if forfeit_room != "":
		_add(st.rewards_looted, forfeit_room)
	if slain:
		st.boss_slain = 1
		ev.append("boss_slain")
	ev.append_array(_cleared_events(site_id, plan))
	return _r(true, true, ev)


## The phase a fight with `site_id`'s boss has come to (0: none is on), for a save made in the middle of it.
func set_boss_phase(site_id: String, n: int) -> Dictionary:
	if site_id == "" or n < 0 or n > 9:
		return _r(false, false)
	var was := boss_phase(site_id)
	if n == 0 or int(site_state(site_id).boss_slain) != 0 or boss_settled(site_id):
		if was > 0:
			_site(site_id).erase("boss_phase")
	else:
		_site(site_id)["boss_phase"] = [str(n)]
	return _r(true, was != n)


## How the hall of `site_id`'s boss stands (LordEvent): "<piece>=<state>", "seen=1", "stone=<x>_<z>_<yaw>" and, in the fight, "hp=<share>",
## joined by ";". What is not of that form is left out. "" forgets it.
func set_boss_hall(site_id: String, arg: String) -> Dictionary:
	if site_id == "" or arg.length() > 600:
		return _r(false, false)
	var tags: Array = []
	for t: String in arg.split(";", false):
		if t.count("=") == 1 and t.length() <= 48 and tags.size() < 24:
			tags.append(t)
	tags.sort()
	var was: Array = site_state(site_id).get("boss_hall", [])
	if tags.is_empty():
		if not was.is_empty():
			_site(site_id).erase("boss_hall")
	else:
		_site(site_id)["boss_hall"] = tags
	return _r(true, was != tags)


func boss_phase(site_id: String) -> int:
	var v: Array = site_state(site_id).get("boss_phase", [])
	return clampi(String(v[0]).to_int(), 0, 9) if v.size() == 1 else 0


## The tags of `site_id`'s boss ending ([] when it has none).
func boss_end_tags(site_id: String) -> Array:
	return (site_state(site_id).get("boss_end", []) as Array)


## True when the boss of `site_id` was settled without being slain (gone, or starved), not merely sealed in.
func boss_settled(site_id: String) -> bool:
	for t: Variant in boss_end_tags(site_id):
		if not String(t).begins_with("sealed@"):
			return true
	return false
