class_name SitePuzzleStage
extends Node3D
## The puzzles of the mounted level, seen and worked by hand (SitePuzzlePieces says where the things stand, SitePuzzleHands
## what the key does at each). A child of the level's node (ValleySiteDungeons._commit, `works` in the slot's state), in that
## node's metres.
##
## What is so is what SiteDungeonSave holds (`puzzle_marks`, written over the bus by whoever worked something), and this
## node shows it: a second player, a level left and come back to, and a save loaded in the middle all see the same bells,
## fires and weights. A bell rings to a blow or an arrow as to a hand; the old bolt beside every puzzle gives to blows.
## Plates are trodden, not pressed. Words, sounds and colours: dungeons/puzzle_hands.json.

signal happened(what: String, id: String)      # "bell", "grind", ... , "solved" (tests; a camera)

const S := 0.0625
const F := 0.03125                             # the moving things are finer than the walls
const POLL_S := 0.2
const REACH_M := 2.2
const BLOW_M := 1.9
const EASE_S := 0.35
const WORDS := "dungeons/puzzle_hands.json"

var sd: ValleySiteDungeons = null
var slot := -1
var built: Dictionary = {}
var plan: Dictionary = {}
var site_id := ""
var works: Array = []
var sounds_made: Array = []                    # [when, cue, world position]
var _by_id: Dictionary = {}                    # puzzle id -> work
var _poll := 0.0
var _hurts := 0                                # what the last thing worked cost whoever worked it
var _swing := -1
var _stood: Dictionary = {}                    # whatever else has weight -> the plate it was last on
var _from := Vector3.INF                       # where whoever asked last for something to work stood
var _carry: Dictionary = {}                    # "<puzzle>/<thing>" -> the node that goes with whoever carries it


static func make(p_sd: ValleySiteDungeons, p_slot: int, p_built: Dictionary, p_plan: Dictionary) -> SitePuzzleStage:
	if (p_built.get("works", []) as Array).is_empty():
		return null
	var n := SitePuzzleStage.new()
	n.name = "SitePuzzleStage"
	n.sd = p_sd
	n.slot = p_slot
	n.built = p_built
	n.plan = p_plan
	n.site_id = String(p_plan.get("site_id", ""))
	n.works = p_built.works
	for w: Dictionary in n.works:
		n._by_id[String(w.id)] = w
		w["pz"] = SiteLive.puzzle_of(p_plan, String(w.id))
		w["nodes"] = {}
		w["shown"] = ""
	return n


func _ready() -> void:
	for w: Dictionary in works:
		for p: Dictionary in w.pieces:
			SitePuzzleShapes.build(self, w, p)
		if bool(w.here):
			SitePuzzleShapes.field(self, w)
		_show(w, true)


# ------------------------------------------------------------------ the state, as the save has it

static func words() -> Dictionary:
	return ThemeData.table(WORDS)


func has_puzzle(pid: String) -> bool:
	return _by_id.has(pid) and bool((_by_id[pid] as Dictionary).here)


## Whether that thing of it stands on this level.
func has_thing(pid: String, id: String) -> bool:
	return not _split("%s/%s" % [pid, id]).is_empty()


## Where it is now, on the floor; INF when it is not here.
func thing_at(pid: String, id: String) -> Vector3:
	var wp := _split("%s/%s" % [pid, id])
	return place(wp[0], wp[1], state_of(pid)) if not wp.is_empty() else Vector3.INF


## The same as a voxel of the level's plan.
func cell_of_thing(pid: String, id: String) -> Vector3i:
	var wp := _split("%s/%s" % [pid, id])
	return Vector3i((wp[1].at as Vector3).floor()) + (built.get("origin", Vector3i.ZERO) as Vector3i) if not wp.is_empty() else Vector3i(-999, -999, -999)


## What of the puzzles stands away from them: the stones with a clue cut in and the hanging keys, as SiteLive's points are.
func far_things() -> Dictionary:
	var out := {}
	for w: Dictionary in works:
		for p: Dictionary in w.pieces:
			var kind := String(p.kind)
			if kind == "tablet" and int(p.n) >= 0 or kind == "key" and int((state_of(String(w.id)).v as Array)[0]) == 0:
				var id := "%s/%s" % [String(w.id), String(p.id)]
				out["thing:" + id] = {kind = "thing", pos = cell_of_thing(String(w.id), String(p.id)), room = String(p.room), text = "", ref = String(w.id)}
	return out


func state_of(pid: String) -> Dictionary:
	var pz: Dictionary = (_by_id[pid] as Dictionary).pz
	var save := _save()
	var s := SitePuzzleHands.read(pz, save.puzzle_mark(site_id, pid) if save != null else "")
	s["solved"] = save != null and save.is_puzzle_solved(site_id, pid)
	return s


func _save() -> SiteDungeonSave:
	return ValleySiteDungeons.save_of(sd.world.get(&"session"))


func _send(who: int, action: String, arg: Variant) -> Dictionary:
	var session: Variant = sd.world.get(&"session")
	if not (session is Object) or not is_instance_valid(session):
		return {}
	var r: Dictionary = (session as Object).call(&"submit_sim_command", who, &"site_dungeon_progress", {site_id = site_id, action = action, arg = arg})
	return r.get("result", r) if r.get("result", null) is Dictionary else r


# ------------------------------------------------------------------ what is in reach

## Every thing of this level's puzzles that the key works now: {id: world place of its foot}.
func points() -> Dictionary:
	var out := {}
	for w: Dictionary in works:
		var pid := String(w.id)
		var s := state_of(pid)
		for p: Dictionary in w.pieces:
			var kind := String(p.kind)
			if kind == "plate" or kind == "scale" or kind == "basin":
				continue
			if bool(s.solved) and kind != "tablet":
				continue
			if kind == "key" and int((s.v as Array)[0]) == 1:
				continue
			out["%s/%s" % [pid, String(p.id)]] = place(w, p, s)
	return out


## Where a thing is now, on the floor (the statue goes about).
func place(w: Dictionary, p: Dictionary, s: Dictionary) -> Vector3:
	var at: Vector3 = p.at
	if String(p.kind) == "statue":
		at = SitePuzzlePieces.cell_at(w.board, SitePuzzleHands.cell_of(int((s.v as Array)[1]), int((w.board as Dictionary).w)))
	at.y = float(_floor_of(w, p))
	return sd.cell_world(slot, at)


func _floor_of(w: Dictionary, p: Dictionary) -> int:
	return int((p.at as Vector3).y) - (SitePuzzlePieces.TABLE_HIGH if w.has("board") and bool((w.board as Dictionary).table) and p.has("cell") else 0)


## The nearest of them to `at`, what he looks at before what is behind him: {id, pos, d} or {}.
func nearest(at: Vector3, look := Vector3.ZERO) -> Dictionary:
	_from = at
	var best := {}
	var least := INF
	var face := look if look != Vector3.ZERO or sd == null else sd.facing(at)
	var pts := points()
	for id: String in pts:
		var off := (pts[id] as Vector3) - at
		if absf(off.y) > 1.4:
			continue
		off.y = 0.0
		var d := off.length()
		if d > REACH_M:
			continue
		var score := KeyChoice.eyed(off, face)
		if score < least:
			least = score
			best = {id = id, pos = pts[id], d = score}
	return best


func _player() -> RigActor:
	var v := _valley()
	var a: Variant = v.get(&"player_actor") if v != null else null
	return a as RigActor if a is RigActor and is_instance_valid(a) else null


func _valley() -> Node:
	return sd.world.get_parent() if sd != null and is_instance_valid(sd.world) else null


## The slot of whoever plays on this machine (0 where nobody does: the bots' world).
func _local_slot() -> int:
	var v := _valley()
	var n: Variant = v.get(&"local_slot") if v != null else null
	return int(n) if n is int else 0


func _split(id: String) -> Array:
	var a := id.split("/")
	if a.size() != 2 or not _by_id.has(a[0]):
		return []
	var w: Dictionary = _by_id[a[0]]
	for p: Dictionary in w.pieces:
		if String(p.id) == a[1]:
			return [w, p]
	return []


# ------------------------------------------------------------------ words

func prompt(id: String) -> String:
	var wp := _split(id)
	if wp.is_empty():
		return ""
	var w: Dictionary = wp[0]
	var p: Dictionary = wp[1]
	var s := state_of(String(w.id))
	var kind := String(p.kind)
	var key := kind
	var n := int(p.n)
	var pz: Dictionary = w.pz
	var P: Dictionary = pz.params
	var args := {}
	var W := words()
	match kind:
		"bell": args = {n = _count("notches", int((P.pitch as Array)[n]))}
		"fire": key = "fire.lit" if int((s.v as Array)[n]) == 1 else ("fire.torch" if _torch(_local_slot()) else "fire.out")
		"weight":
			args = {n = int((P.masses as Array)[n])}
			key = "weight.held" if int(s.hold) == n else "weight"
		"pan":
			args = {side = String((W.sides as Array)[n])}
			key = "pan.held" if int(s.hold) >= 0 else "pan"
		"ring": args = {n = _count("nth", n)}
		"dial": args = {what = option(pz, n, int((s.v as Array)[n]))}
		"niche":
			args = {n = _count("nth", n), who = String((P.names as Array)[int((s.v as Array)[n if int(s.hold) < 0 else int(s.hold)])])}
			key = "niche.held" if int(s.hold) >= 0 else "niche"
		"lock": key = "lock.key" if int((s.v as Array)[0]) == 1 else "lock"
		"lever":
			key = "lever.up" if int((s.v as Array)[n + SitePuzzleHands.lever_from(pz)]) == 1 else "lever.down"
			args = {n = _count("nth", n)}
		"gate": args = {n = (n & 7) + 1}
		"tablet": key = "sign" if n < 0 else "clue"
		"heart": args = {n = int(s.force), of = SitePuzzleHands.blows(pz)}
	var own: Dictionary = pz.get("hands", {})        # laid out by hand: its own words
	var things: Array = own.get("things", [])
	if n >= 0 and n < things.size():
		args["what"] = String(things[n])
	var places: Array = own.get("places", [])
	if n >= 0 and n < places.size():
		args["what"] = String(places[n])
	var line := _own(pz, "prompts", key, args)
	return "[@interact] " + line if line != "" else ""


## How thing `id` stands, where the eye does not tell: which way the beam hangs and by how much, how deep a basin is, where
## the needle came to rest. "" for whatever one can see (a fire, a lever, a plate) and for what has been solved.
func state_word(id: String) -> String:
	var wp := _split(id)
	if wp.is_empty():
		return ""
	var w: Dictionary = wp[0]
	var pz: Dictionary = w.pz
	var s := state_of(String(w.id))
	if bool(s.solved):
		return ""
	var n := int((wp[1] as Dictionary).n)
	match String((wp[1] as Dictionary).kind):
		"pan", "scale", "weight":
			var d := SitePuzzleModels.balance_diff(pz.params, s.v)
			return say("told", "tilt.%d" % (0 if d == 0 else (1 if d > 0 else 2)), {n = absi(d)})
		"tap", "plug", "basin", "gate":
			var b := n >> 3 if String((wp[1] as Dictionary).kind) == "gate" else n
			return say("told", "water", {n = b + 1, of = int((s.v as Array)[b])})
		"handle":
			return say("told", "needle_at", {n = int(s.hold), of = int((pz.params as Dictionary).n)}) if int(s.hold) >= 0 else ""
	return ""


## The things of puzzle `pid` nobody has tried since this level was entered, in words, in their order. It never says which of them
## matters, or how. Nothing of it is saved.
func untouched(pid: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not has_puzzle(pid) or bool(state_of(pid).solved):
		return out
	var w: Dictionary = _by_id[pid]
	var pz: Dictionary = w.pz
	var hands: Dictionary = pz.get("hands", {})
	for p: Dictionary in w.pieces:
		var kind := String(p.kind)
		if kind in ["tablet", "key", "heart", "scale", "basin"] or (_tried.get(pid, {}) as Dictionary).has("plate" if kind == "plate" else String(p.id)):
			continue
		var n := int(p.n)
		var args := {n = _count("nth", n)}
		match kind:
			"weight": args.n = int(((pz.params as Dictionary).masses as Array)[n])
			"pan": args.n = String((words().sides as Array)[n])
			"bell": args.n = _count("notches", int(((pz.params as Dictionary).pitch as Array)[n]))
			"gate": args.n = _count("nth", n >> 3)
		var own: Array = hands.get("things", [])
		var word := String(own[n]) if n < own.size() and kind in ["bell", "fire"] and not (words().nth as Array).has(own[n]) else _own(pz, "names", kind, args)
		if word != "" and not out.has(word):
			out.append(word)
	return out


## The words of a puzzle laid out by hand, else everybody's.
func _own(pz: Dictionary, part: String, key: String, args: Dictionary = {}) -> String:
	var raw := String(((pz.get("hands", {}) as Dictionary).get(part, {}) as Dictionary).get(key, ""))
	if raw == "":
		return say(part, key, args)
	for k: String in args:
		raw = raw.replace("{%s}" % k, str(args[k]))
	return raw.left(1).to_upper() + raw.substr(1)


func say(part: String, key: String, args: Dictionary = {}) -> String:
	var raw := String((words().get(part, {}) as Dictionary).get(key, ""))
	for k: String in args:
		raw = raw.replace("{%s}" % k, str(args[k]))
	return raw


func _count(list: String, n: int) -> String:
	var a: Array = words().get(list, [])
	return String(a[n]) if n >= 0 and n < a.size() else str(n + 1)


## What a ring of the seal says at place `at`, in words.
static func option(pz: Dictionary, q: int, at: int) -> String:
	var P: Dictionary = pz.params
	var facet := String((P.facets as Array)[q])
	var o: Variant = ((P.options as Array)[q] as Array)[at]
	if facet == "age":
		return String((((SitePuzzles.theme().get("words", {}) as Dictionary).get("age_bands", []) as Array))[int(o)])
	return SitePuzzles.clue_line({}, {key = "puzzle.history_seal.option.%s" % facet, args = {{"builder": "culture", "breach": "cause", "faction": "faction"}[facet]: o}})


## What the tablet beside a puzzle says: what it is, what is cut here of how it goes, and what this player has read elsewhere.
func _read(w: Dictionary, who: int) -> String:
	var pz: Dictionary = w.pz
	var lines: Array[String] = [SitePuzzles.line(String((pz.text as Dictionary).intro), (pz.text as Dictionary).get("args", {}))]
	var missing := false
	var known: Array[String] = []
	for i in (pz.clues as Array).size():
		var c: Dictionary = pz.clues[i]
		if String(c.room) == String(pz.room):
			lines.append(SitePuzzles.clue_line(plan, c))
		elif _has_read(who, "%s/clue%d" % [String(pz.id), i]):
			known.append(SitePuzzles.clue_line(plan, c))
		elif not String(c.key).ends_with(".key"):
			missing = true
	if not known.is_empty():
		lines.append(say("say", "known"))
		lines.append_array(known)
	var far: Array = SitePuzzles.far_rooms(pz) if SitePuzzles.rev(plan) >= 2 else []
	var save := _save()
	var read: Array = save.slot_state(who, site_id).get("clues_read", []) if save != null else []
	for rid: String in far:                     # the room is named: he knows where to look
		if not SiteLive.told_in(pz, rid, read) or (String(pz.model) == "lock" and int((state_of(String(w.id)).v as Array)[0]) == 0):
			lines.append(SiteLive.elsewhere(plan, pz, rid))
	if missing and far.is_empty():
		lines.append(say("say", "elsewhere"))
	return " ".join(lines)


func _has_read(who: int, clue: String) -> bool:
	var save := _save()
	return save != null and save.has_read(who, site_id, clue)


# ------------------------------------------------------------------ the hand

## Player `who` works thing `id`. Returns ValleySiteDungeons.use_point's shape.
func use(id: String, who: int) -> Dictionary:
	var out := {ok = false, why = "no_such_point", opened = [], events = [], results = [], text = "", solved = false}
	var wp := _split(id)
	if wp.is_empty():
		return out
	var w: Dictionary = wp[0]
	var p: Dictionary = wp[1]
	var pz: Dictionary = w.pz
	var pid := String(w.id)
	out.ok = true
	out.why = ""
	if String(p.kind) == "tablet":
		_sound("lift", _at(w, p))
		if int(p.n) < 0:
			out.text = _read(w, who)
			if String(p.get("shape", "")) == "frieze" and not _has_read(who, "%s/sign" % pid):      # the picture he looked at is his to look at again
				_send(who, "read_clue", "%s/sign" % pid)
		else:
			out.text = SitePuzzles.clue_line(plan, pz.clues[int(p.n)])
			_send(who, "read_clue", "%s/%s" % [pid, String(p.id)])
		return out
	var s := state_of(pid)
	if bool(s.solved):
		out.why = "already_solved"
		return out
	s.erase("solved")
	var here := place(w, p, s)
	var side := Vector2(_from.x - here.x, _from.z - here.z) if _from.is_finite() else Vector2.ZERO
	var r := SitePuzzleHands.strike(pz, s) if String(p.kind) == "heart" else SitePuzzleHands.work(pz, s, String(p.id), side)
	_done(w, p, r, who, out)
	return out


var _tried: Dictionary = {}                   # puzzle id -> {thing: true}: what somebody has put a hand to on this visit
var _caught := ""                             # the bowl whose flame went out again as it was lit


func _done(w: Dictionary, p: Dictionary, r: Dictionary, who: int, out: Dictionary) -> void:
	var pz: Dictionary = w.pz
	var pid := String(w.id)
	(_tried.get_or_add(pid, {}) as Dictionary)["plate" if String(p.kind) == "plate" else String(p.id)] = true
	out.ok = bool(r.ok)
	var at := _at(w, p)
	if String(r.say) != "":
		out.text = say("say", String(r.say))
	if not bool(r.ok):
		_sound("no", at)
		out.why = String(r.say)
		return
	_hurts = 0
	_send(who, "puzzle_mark", "%s=%s" % [pid, SitePuzzleHands.write(pz, r.s)])
	for ev: Dictionary in r.events:
		_event(w, p, ev, who, at, out)
	if bool(r.solved):
		var skipped := String(r.get("via", "")) == "skip"
		for step: Array in SiteLive.solved_steps(plan, pz, skipped):
			var c := _send(who, String(step[0]), step[1])
			(out.results as Array).append(c)
			if String(step[0]) == "loot_reward" and bool(c.get("first", false)):
				sd.rouse_keeper_of(slot, sd.world_cell(slot, at), String(step[1]), who)
		out.text = SitePuzzles.line(String((pz.text as Dictionary).solved), (pz.text as Dictionary).get("args", {})) if String(p.kind) != "heart" else say("told", "broken")
		out.solved = true
		out.opened = sd.sync_blockers(slot)
		_sound("solved", at)
		happened.emit("solved", pid)
	out["hurt"] = _hurts
	if _caught != "":                        # it takes fire, and does not hold it: seen, so that he need not be told
		SitePuzzleShapes.gutter(self, w, _caught)
		_caught = ""
	(out.events as Array).append_array((r.events as Array).map(func(e: Dictionary) -> String: return String(e.kind)))
	_show(w, false)
	_ring_out(w, p, r)


## What a move does besides: its sound, what it tells whoever cannot hear or see it, and what it costs.
func _event(w: Dictionary, p: Dictionary, ev: Dictionary, who: int, at: Vector3, out: Dictionary) -> void:
	var told := ""
	match String(ev.kind):
		"tone":
			var pitch := int(ev.pitch)
			_sound(_as_shaped("hand", p), at)
			_sound(_as_shaped("bell", p), at, pow(2.0, float(pitch) * 0.25 - 0.75))
			var P: Dictionary = (w.pz as Dictionary).params
			var whose: Array = ((w.pz as Dictionary).get("hands", {}) as Dictionary).get("things", [])
			told = _own(w.pz, "told", "tone", {what = String(whose[int(p.n)]) if int(p.n) < whose.size() else "", n = _count("notches", pitch), of = "%d / %d" % [int(ev.progress), (P.melody as Array).size()]})
		"discord":
			_noise(25, at, who)
			if String((w.pz as Dictionary).model) == "train":
				_caught = String(p.id)
				_sound("wrong", at)
		"light": _sound("fire" if int((ev.lit as Array)[int(p.n)]) == 1 else "out", at)
		"gust":
			_sound("out", at)
			told = _own(w.pz, "told", "gust")
			_sound("wrong", at)
			_caught = String(p.id)
		"tilt":
			_sound("tilt", at)
			var d := int(ev.diff)
			told = say("told", "tilt.%d" % (0 if d == 0 else (1 if d > 0 else 2)), {n = absi(d)})
		"beam", "grind": _sound("grind", at)
		"moved", "changed": _sound(_as_shaped("bones", p), at)
		"lifted", "set_down": _sound("lift" if String(p.kind) != "niche" else _as_shaped("bones", p), at)
		"wrong":
			_sound("no", at)
			_hurt(int(ev.damage), who)
			told = say("told", "wrong")
		"item":
			_sound("key", at)
			told = say("told", "key")
		"plate": _sound("plate", at)
		"trap":
			_sound("darts", at)
			_hurt(int(ev.damage), who)
			_noise(int(ev.get("noise", 15)), at, who)
		"lever": _sound("lever", at)
		"needle":
			_sound("needle", at)
			told = _own(w.pz, "told", "needle", {n = int(ev.right), of = int(ev.of)})
		"scrape": _sound("scrape", at)
		"water":                                      # his hand turns a wheel, and the water answers
			_sound("wheel", at)
			_sound("water", at)
			told = say("told", "water", {n = int(ev.pool) + 1, of = int(ev.level)})
		"strain":
			_sound("strain", at)
			told = say("told", "strain", {n = int(ev.hits), of = int(ev.of)})
		"damage": _hurt(int(ev.damage), who)
		"noise": _noise(int(ev.noise), at, who)
		"wound_back":
			_sound("wheel", at)
			_sound("scrape", at)
			told = say("told", "wound_back")
	if told != "" and String(out.text) == "":
		out.text = told
	happened.emit(String(ev.kind), "%s/%s" % [String(w.id), String(p.id)])


func _at(w: Dictionary, p: Dictionary) -> Vector3:
	return place(w, p, state_of(String(w.id))) + Vector3(0.0, float(p.high) * S, 0.0)


func _hurt(n: int, who: int) -> void:
	_hurts += n
	var a := _player()
	if a == null or a.vitals == null or _local_slot() != who:
		return
	a.vitals.hp = maxf(1.0, a.vitals.hp - n)
	if a.anim != null:
		a.anim.hit_react(Vector3(0.0, 0.0, -0.2), 0.35)


## Heard to an eighth of a metre a point: whoever sleeps so near wakes.
func _noise(n: int, at: Vector3, who: int) -> void:
	var best: Variant = sd.state(slot).get("bestiary", null)
	if not (best is DungeonBestiary) or not is_instance_valid(best):
		return
	for rec: Dictionary in (best as DungeonBestiary).occupants:
		if bool(rec.alive) and not bool(rec.awake) and not bool(rec.get("dormant", false)) and not bool(rec.get("lurk", false)) and not rec.has("db_boss") \
				and (best as DungeonBestiary).cell_to_world(rec.cell as Vector3).distance_to(at) <= n * 0.125:
			rec.awake = true
			if int(rec.hurt_by_slot) < 0:
				(best as DungeonBestiary).stirring.emit(String(rec.id), (best as DungeonBestiary).cell_to_world(rec.cell as Vector3))


## The row of a thing laid out by hand, if it has one of its own (a bell that is a chair): "bell.chair", else "bell".
func _as_shaped(when: String, p: Dictionary) -> String:
	var own := "%s.%s" % [when, String(p.get("shape", ""))]
	return own if (words().get("sounds", {}) as Dictionary).has(own) else when


func _sound(when: String, at: Vector3, pitch := 1.0) -> void:
	var a: Array = (words().get("sounds", {}) as Dictionary).get(when, [])
	if a.size() < 3:
		return
	sounds_made.append([when, String(a[0]), at])
	var v := _valley()
	var bank: Variant = v.get(&"sound_bank") if v != null else null
	if bank is SoundBank and is_instance_valid(bank):
		(bank as SoundBank).play_3d(StringName(String(a[0])), at, SoundBank.BUS_SFX, hash(when) & 0xffff, slot, float(a[1]) * pitch, float(a[2]), 28.0, "")


# ------------------------------------------------------------------ the foot, the blade, the arrow

## Thing `id`'s node goes with whoever carries it, or no longer does.
func carried(w: Dictionary, id: String, n: Node3D, yes: bool) -> void:
	var key := "%s/%s" % [String(w.id), id]
	if yes:
		_carry[key] = n
	elif _carry.has(key):
		_carry.erase(key)


## Before his breast; laid by the things it belongs to when he is not near them.
func _bear() -> void:
	var p := _player()
	for key: String in _carry:
		var n: Node3D = _carry[key]
		var host := n.get_parent() as Node3D
		if p != null and p.global_position.distance_to(host.global_position) < 9.0:
			n.global_position = p.global_position + p.global_basis.z.normalized() * 0.42 + Vector3(0.0, 0.92, 0.0)
			n.global_rotation = Vector3(0.0, p.global_rotation.y, 0.0)


func _physics_process(dt: float) -> void:
	_bear()
	_poll += dt
	if _poll >= POLL_S:
		_poll = 0.0
		for w: Dictionary in works:
			_show(w, false)
			if String(w.model) == "plates" and bool(w.here):
				_weights(w)
	var p := _player()
	if p == null or p.is_down():
		return
	var who := _local_slot()
	if p.is_on_floor():
		tread(p.global_position, who)
	if p.fsm != null and p.fsm.state == ActionFSM.State.ACTIVE and p.fsm.swing_id != _swing:
		_swing = p.fsm.swing_id
		blow(p.global_position, p.global_basis.z, who)


## A body's feet are at `at`: what it treads on sinks, and what it leaves comes up. Returns the plate, -1 none.
func tread(at: Vector3, who: int) -> int:
	for w: Dictionary in works:
		if String(w.model) != "plates" or not bool(w.here):
			continue
		var s := state_of(String(w.id))
		if bool(s.solved):
			continue
		s.erase("solved")
		var cell := sd.world_cell(slot, at)
		var b: Dictionary = w.board
		if absf(cell.y - float(b.y)) > 5.0:
			continue
		var c := SitePuzzlePieces.cell_under(b, cell)
		var k := -1
		for p: Dictionary in w.pieces:
			if p.has("cell") and p.cell == c:
				k = int(p.n)
				var out := {text = "", results = [], events = [], opened = [], ok = true, why = "", solved = false}
				var r := SitePuzzleHands.work(w.pz, s, String(p.id))
				if bool(r.ok):
					_done(w, p, r, who, out)
					_toast(String(out.text), who)
				return k
		var far := maxf(maxf(float(b.x0) - cell.x, cell.x - float(b.x0) - float(b.w) * float(b.pitch)), maxf(float(b.z0) - cell.z, cell.z - float(b.z0) - float(b.h) * float(b.pitch)))
		if far > 3.0 and int(s.hold) >= 0:
			var off := SitePuzzleHands.step_off(w.pz, s)
			_send(who, "puzzle_mark", "%s=%s" % [String(w.id), SitePuzzleHands.write(w.pz, off.s)])
			_toast(say("say", String(off.say)), who)
			_show(w, false)
	return -1


## What else has weight: a foe that runs over the plates while he is on his way, and a thing let fall on one. The next plate
## sinks under it as under his foot; under a sunken one the darts fly, at the foe.
func _weights(w: Dictionary) -> void:
	var s := state_of(String(w.id))
	if bool(s.solved) or int(s.hold) < 0:
		_stood.clear()
		return
	var best: Variant = sd.state(slot).get("bestiary", null)
	if best is DungeonBestiary and is_instance_valid(best):
		for rec: Dictionary in (best as DungeonBestiary).occupants:
			if bool(rec.alive) and weigh(w, String(rec.id), (best as DungeonBestiary).cell_to_world(rec.cell as Vector3), true):
				(best as DungeonBestiary)._damage_occupant(rec, 14.0, "pierce", _local_slot(), Vector3.FORWARD, 0, "trap")
	var v := _valley()
	var fights: Variant = v.get(&"combat_encounters") if v != null else null
	if fights is Object and is_instance_valid(fights):
		for d: Dictionary in (fights as Object).get(&"_loot_drops"):
			if not bool(d.get("picked_up", false)) and d.get("pos", null) is Vector3:
				weigh(w, "thing:%s" % str(d.get("id", d.pos)), d.pos, false)


## Something heavy (`what`) is at `at`: true when the darts flew at it.
func weigh(w: Dictionary, what: String, at: Vector3, alive: bool) -> bool:
	var b: Dictionary = w.board
	var cell := sd.world_cell(slot, at)
	var c := SitePuzzlePieces.cell_under(b, cell) if absf(cell.y - float(b.y)) <= 8.0 else Vector2i(-1, -1)
	var k := -1
	var piece := {}
	for p: Dictionary in w.pieces:
		if p.has("cell") and p.cell == c:
			k = int(p.n)
			piece = p
	if k == int(_stood.get(what, -1)):
		return false
	_stood[what] = k
	var s := state_of(String(w.id))
	s.erase("solved")
	if k < 0 or k == int((s.v as Array)[0]) or not SitePuzzleModels.moves("plates", (w.pz as Dictionary).params, s.v).has("step:%d" % k):
		return false
	var sunk := (int((s.v as Array)[1]) >> k) & 1 == 1
	if sunk and not alive:
		return false
	var r := SitePuzzleHands.work(w.pz, s, String(piece.id))
	if sunk:                                         # the darts are the foe's, not his
		r.events = [{kind = "plate", cell = k}]
		r.say = "foe_darts"
		_sound("darts", _at(w, piece))
	var out := {text = "", results = [], events = [], opened = [], ok = true, why = "", solved = false}
	_done(w, piece, r, _local_slot(), out)
	_toast(String(out.text), _local_slot())
	return sunk


## A blow from `at` along `dir` (flat): a bell answers it, and so does the part that gives. Returns the thing struck, "" none.
func blow(at: Vector3, dir: Vector3, who: int) -> String:
	var best := ""
	var least := BLOW_M
	var f := Vector3(dir.x, 0.0, dir.z).normalized()
	for w: Dictionary in works:
		if not bool(w.here):
			continue
		var s := state_of(String(w.id))
		if bool(s.solved):
			continue
		for p: Dictionary in w.pieces:
			var kind := String(p.kind)
			if kind != "bell" and kind != "heart" and not (kind == "fire" and _torch(who) and int((s.v as Array)[int(p.n)]) == 0):
				continue
			var off := place(w, p, s) - at
			if absf(off.y) > 1.4:
				continue
			off.y = 0.0
			if off.length() < least and off.normalized().dot(f) > 0.7:
				least = off.length()
				best = "%s/%s" % [String(w.id), String(p.id)]
	if best != "":
		_toast(String(use(best, who).text), who)
	return best


## Does `who` carry a burning torch or lantern (WeHandLight: only who plays here carries one yet)?
func _torch(who: int) -> bool:
	return who == _local_slot() and WeHandLight.burning(_valley())


## An arrow, a stone or a bolt has struck at world place `at`: a bell so near to it rings. What burns (`with` "fire") lights a
## cold brazier, what is wet or cold ("water") smothers a burning one.
func struck_at(at: Vector3, who: int, with := "") -> String:
	for w: Dictionary in works:
		if not bool(w.here) or bool(state_of(String(w.id)).solved):
			continue
		for p: Dictionary in w.pieces:
			var kind := String(p.kind)
			var lit := kind == "fire" and int((state_of(String(w.id)).v as Array)[int(p.n)]) == 1
			if (kind == "bell" or kind == "fire" and (with == "fire" and not lit or with == "water" and lit)) and _at(w, p).distance_to(at) < (0.55 if kind == "bell" else 0.75):
				var id := "%s/%s" % [String(w.id), String(p.id)]
				_toast(String(use(id, who).text), who)
				return id
	return ""


func _toast(line: String, who: int) -> void:
	var v := _valley()
	if line == "" or v == null or _local_slot() != who:
		return
	var hud: Variant = v.get(&"hud")
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", line)


# ------------------------------------------------------------------ what is seen

## Brings the things of a puzzle to where the save has them.
func _show(w: Dictionary, at_once: bool) -> void:
	var s := state_of(String(w.id))
	var sign := "%s|%s|%s" % [SitePuzzleModels.key(s.v), str(s.hold), "%d%s" % [int(s.force), str(s.solved)]]
	if String(w.shown) == sign:
		return
	w["shown"] = sign
	SitePuzzleShapes.pose(self, w, s, at_once)


## A bell swings, whatever is broken shakes: seen by whoever stands near.
func _ring_out(w: Dictionary, p: Dictionary, _r: Dictionary) -> void:
	var n: Variant = (w.nodes as Dictionary).get(String(p.id), null)
	if not (n is Node3D) or not (String(p.kind) in ["bell", "heart"]):
		return
	var tw := create_tween()
	var k := 0.55 if String(p.kind) == "bell" else 0.12
	for i in 7:
		tw.tween_property(n, ^"rotation:x", k * pow(0.62, i) * (1.0 if posmod(i, 2) == 0 else -1.0), 0.16)
	tw.tween_property(n, ^"rotation:x", 0.0, 0.15)
