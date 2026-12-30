class_name SitePuzzles
extends RefCounted
## Dungeon puzzles of a site dungeon plan (docs/cloud/s/PUZZLES.md). `generate(plan)` reads a finished plan (never
## changes it, so its digest holds) and returns the puzzles of the dungeon: which rooms hold one (mostly off the main
## way), which family (by the kind's weights in the theme's dungeons/puzzles.json), the model's layout and start
## state, the goal, the player verbs, every honest way through (logic or knowledge, force, skill, magic), the skip and
## its price, the clues and the rooms they lie in, and what solving opens. Deterministic from plan.seed on its own
## fork key; SiteRng only. `act` and `skip` drive a puzzle by player commands; SitePuzzleSolver proves it.
##
## Core: models, verbs and numbers only; family names, text and spell names come from the theme.

const FORMAT := "realm-site-puzzles"
const VERSION := 1
const RULES_REL := "dungeons/puzzle_rules.json"
const THEME_SUB := "dungeons/puzzles.json"
const K_PUZZLES := 0x9A22
## The riddles' revision. 2 (2026-12-23, INBOX_DB "content, not length"): at least 1 / 3 / 4 in a hold / delve / deep
## delve, no family twice in a place, a clue in another room, and what a riddle lies over is held by it. The riddles are
## drawn from the plan each time, so the plan says which: `rev`, written by the planner before the digest. A place
## somebody has entered keeps the plan it was made by (the save holds it), and a plan from before says nothing: it gets
## the riddles of revision 1, as it had them. Dens have those too, and a hand-laid place has its author's.
const REV := 2
const FACETS := ["builder", "age", "breach", "faction"]

static var _rules_cache: Dictionary = {}
static var _theme_cache: Dictionary = {}
static var _theme_cache_id := ""
static var _tables := Mutex.new()          # several workers plan levels at once


static func rules() -> Dictionary:
	_tables.lock()
	if _rules_cache.is_empty():
		var v: Variant = DataRoot.load_json(RULES_REL)
		_rules_cache = v if v is Dictionary else {}
	var out := _rules_cache
	_tables.unlock()
	return out


static func theme() -> Dictionary:
	_tables.lock()
	if _theme_cache.is_empty() or _theme_cache_id != ThemeData.active_id():
		var v: Variant = ThemeData.load_json(THEME_SUB)
		_theme_cache = v if v is Dictionary else {}
		_theme_cache_id = ThemeData.active_id()
	var out := _theme_cache
	_tables.unlock()
	return out


## The riddles' revision a plan goes by: its own `rev`; without one it is of 1, unless it was dealt a thing of its own
## (`mission.own`), which plans of before never were.
static func rev(plan: Dictionary) -> int:
	if String(plan.get("preset", "")) != "" or String(plan.get("size", "")) == SiteSize.DEN:
		return 1
	if plan.has("rev"):
		return clampi(int(plan.rev), 1, REV)
	return REV if is_new(plan) else 1


## Was the plan (a generated one or a hand-laid one) made since 2026-12-23: it has a mark, or a thing of its own.
static func is_new(plan: Dictionary) -> bool:
	return int(plan.get("rev", 1)) >= 2 or not ((plan.get("mission", {}) as Dictionary).get("own", {}) as Dictionary).is_empty()


# ------------------------------------------------------------------------------------------------ generate

## The puzzles of one planned dungeon: {format, version, site_id, plan_digest, puzzles [Puzzle]}.
static func generate(plan: Dictionary, p_rules: Dictionary = {}, p_theme: Dictionary = {}) -> Dictionary:
	var RU: Dictionary = p_rules if not p_rules.is_empty() else rules()
	var TH: Dictionary = p_theme if not p_theme.is_empty() else theme()
	var doc := {format = FORMAT, version = VERSION, site_id = String(plan.get("site_id", "")),
		plan_digest = String(plan.get("digest", "")), puzzles = []}
	if (plan.get("levels", []) as Array).is_empty() or (TH.get("families", {}) as Dictionary).is_empty():
		return doc
	if String(plan.get("preset", "")) != "":
		doc.puzzles = SitePreset.puzzles(plan, RU, TH)
		return doc
	var R := SiteRng.new(int(plan.seed), K_PUZZLES)
	var tier := clampi(int(plan.get("tier", 1)), 1, 6)
	var mission: Dictionary = plan.get("mission", {})
	var spine: Array = mission.get("spine", [])
	var boss := String((mission.get("boss", {}) as Dictionary).get("room", ""))
	var entrance := String(plan.levels[0].entry)
	var roles: Array = (RU.get("rooms", {}) as Dictionary).get("roles", ["room", "set_piece", "lever", "key", "reward", "secret"])
	# candidate rooms, sorted, with the main-way flag (on the spine, or holding the key or lever of a spine lock)
	var opens_of := _opens(plan)
	var cands: Array = []
	for L: Dictionary in plan.levels:
		var ids: Array = (L.rooms as Dictionary).keys()
		ids.sort()
		for id: String in ids:
			var r: Dictionary = L.rooms[id]
			if id == boss or id == entrance or not (String(r.role) in roles):
				continue
			cands.append(id)
	if rev(plan) >= 2:
		_generate2(plan, doc, cands, opens_of, R, RU, TH)
		return doc
	RU = RU.duplicate()
	RU["count_by_tier"] = RU.get("count_by_tier_rev1", RU.get("count_by_tier", {}))
	var RR: Dictionary = RU.get("rooms", {})
	var n := mini(R.ir((RU.get("count_by_tier", {}) as Dictionary).get(str(tier), [1, 1])), cands.size())
	var spine_cap := int(floor(float(n) * float(RR.get("spine_max_share", 0.34))))
	var chosen: Array = []
	var on_spine := 0
	var pool := cands.duplicate()
	while chosen.size() < n and not pool.is_empty():
		var w := {}
		for id: String in pool:
			var main := _is_main(plan, id, opens_of)
			if main and on_spine >= spine_cap:
				continue
			w[id] = float(RR.get("spine_weight", 0.25)) if main else float(RR.get("off_spine_weight", 1.0))
		if w.is_empty():
			break
		var pick := R.pick_w(w)
		pool.erase(pick)
		chosen.append(pick)
		if _is_main(plan, pick, opens_of):
			on_spine += 1
	chosen.sort()
	var used_fam := {}
	var ix := 0
	for rid: String in chosen:
		var room := _room(plan, rid)
		var lvl_kind := String((plan.levels[int(room.level)] as Dictionary).get("kind", plan.kind))
		var kw: Dictionary = (TH.get("kind_weights", {}) as Dictionary).get(lvl_kind, (TH.get("kind_weights", {}) as Dictionary).get(String(plan.kind), {}))
		var fw := {}
		for f: String in kw.keys():
			if float(kw[f]) > 0.0 and (TH.families as Dictionary).has(f):
				fw[f] = float(kw[f]) / (1.0 + 2.0 * float(used_fam.get(f, 0)))
		if fw.is_empty():
			for f: String in drawn(TH):
				fw[f] = 1.0
		var fam := R.pick_w(fw)
		used_fam[fam] = int(used_fam.get(fam, 0)) + 1
		var pz := build(plan, rid, fam, "pz%d" % ix, R.fork(1000 + ix), RU, TH, opens_of)
		(doc.puzzles as Array).append(pz)
		ix += 1
	return doc


## Revision 2. One riddle a level first (a delve's levels are places of their own), then others until the tier's count
## stands: in side rooms, and one on the main way at most, unless the band's least (`least`) needs more of them there.
## Never behind a hidden door. No family twice in a place. A share of them (at least one, puzzle_rules `far`) cannot be
## read off the thing itself, and all they need to be told lies in one other room, reached before.
static func _generate2(plan: Dictionary, doc: Dictionary, cands: Array, opens_of: Dictionary, R: SiteRng, RU: Dictionary, TH: Dictionary) -> void:
	var tier := clampi(int(plan.get("tier", 1)), 1, 6)
	var pool: Array = cands.filter(func(id: String) -> bool: return String(_room(plan, id).role) != "secret")
	var least := int((RU.get("least", {}) as Dictionary).get(String(plan.get("size", "")), 1))
	if pool.size() < least:               # a small place: a hall or a crossing with a floor to stand it on will do
		for L: Dictionary in plan.levels:
			var ids: Array = (L.rooms as Dictionary).keys()
			ids.sort()
			for id: String in ids:
				var r: Dictionary = L.rooms[id]
				if String(r.role) in ["hall", "junction", "side"] and not (r.features as Array).any(func(f: Dictionary) -> bool: return String(f.id) in ["lake", "lava", "spiral_stair", "chasm_edge", "chasm_bridge", "pool"]):
					pool.append(id)
	var n := maxi(R.ir((RU.get("count_by_tier", {}) as Dictionary).get(str(tier), [2, 3])), least)
	var RR: Dictionary = RU.get("rooms", {})
	var mains := {}
	for id: String in pool:
		mains[id] = _is_main(plan, id, opens_of)
	var main_n := 0
	var chosen: Array = []
	var per_level := {}
	while chosen.size() < n and not pool.is_empty():
		var low := 1 << 30                    # the levels with the fewest riddles so far have the next
		for id: String in pool:
			low = mini(low, int(per_level.get(int(_room(plan, id).level), 0)))
		var w := {}
		var main_w := {}
		for id: String in pool:
			var x := 1.0 if int(per_level.get(int(_room(plan, id).level), 0)) == low else 0.02
			if (opens_of.get(id, {}) as Dictionary).has("reward"):
				x *= 2.0
			if bool(mains[id]):
				main_w[id] = x
			else:
				w[id] = x * float(RR.get("off_spine_weight", 1.0))
		if main_n < 1:
			for id: String in main_w.keys():
				w[id] = float(main_w[id]) * float(RR.get("spine_weight", 0.25))
		elif w.is_empty() and chosen.size() < least:
			w = main_w
		if w.is_empty():
			break
		var pick := R.pick_w(w)
		pool.erase(pick)
		chosen.append(pick)
		var plv := int(_room(plan, pick).level)
		per_level[plv] = int(per_level.get(plv, 0)) + 1
		main_n += int(bool(mains[pick]))
	# which of them have their clue in another room
	var clue_rooms := {}
	for rid: String in chosen:
		var b := SitePuzzleSolver.before_rooms(plan, rid)
		b.erase(rid)
		if b.size() > 1:                      # at the door only when there is nowhere else
			b.erase(String(plan.levels[0].entry))
		clue_rooms[rid] = b
	var far_n := maxi(1, int(round(float(chosen.size()) * float((RU.get("far", {}) as Dictionary).get("share", 0.5)))))
	var order: Array = R.shuffled(chosen)
	var far := {}
	for rid: String in order:
		if far.size() < far_n and not (clue_rooms[rid] as Dictionary).is_empty():
			far[rid] = true
	chosen.sort()
	var used_fam := {}
	var taken := {}                      # clue rooms spoken for
	for rid: String in chosen:
		taken[rid] = true
	var ix := 0
	# the far ones choose their family first: there are fewer to choose from
	var turn: Array = chosen.filter(func(id: String) -> bool: return far.has(id))
	turn.append_array(chosen.filter(func(id: String) -> bool: return not far.has(id)))
	for rid: String in turn:
		var fam := _family2(plan, rid, far.has(rid), used_fam, R, TH)
		if used_fam.has(fam) and ix >= least:
			break                             # every kind of riddle that suits the place is in it
		used_fam[fam] = int(used_fam.get(fam, 0)) + 1
		var RB := R.fork(1000 + ix)
		var where := rid if String((TH.families[fam] as Dictionary).model) != "lock" else ""      # a key hangs elsewhere in any case
		if far.has(rid) and bool((TH.families[fam] as Dictionary).get("far", false)):
			where = _clue_room(plan, rid, clue_rooms[rid], taken, RB.fork(7), RU)
			taken[where] = true
		(doc.puzzles as Array).append(build(plan, rid, fam, "pz%d" % ix, RB, RU, TH, opens_of, {}, where))
		ix += 1



## The families a planner may draw: not those laid out by hand only (`by_hand`), or a place already begun would change its riddles.
static func drawn(TH: Dictionary) -> Array:
	return (TH.families as Dictionary).keys().filter(func(f: String) -> bool: return not bool((TH.families[f] as Dictionary).get("by_hand", false)))


## The family of the riddle in `rid`, by its level's kind: one not in the place yet, that needs telling (a `far` one) or
## does not as asked; when the level's kind has none left, one of the place's own kind, then any. "" never.
static func _family2(plan: Dictionary, rid: String, far: bool, used: Dictionary, R: SiteRng, TH: Dictionary) -> String:
	var L: Dictionary = plan.levels[int(_room(plan, rid).level)]
	var KW: Dictionary = TH.get("kind_weights", {})
	var all := {}
	for f: String in drawn(TH):
		all[f] = 1.0
	var more: Dictionary = TH.get("kind_more", {})
	var tables: Array = []
	for k: String in [String(L.get("kind", plan.kind)), String(plan.kind)]:
		var t: Dictionary = (KW.get(k, {}) as Dictionary).duplicate()
		t.merge(more.get(k, {}) as Dictionary)
		tables.append(t)
	tables.append(all)
	for suits: bool in [true, false]:
		for ti in tables.size():
			var kw: Dictionary = tables[ti]
			var fw := {}
			for f: String in kw.keys():
				if float(kw[f]) <= 0.0 or used.has(f) or not (TH.families as Dictionary).has(f):
					continue
				if suits and bool((TH.families[f] as Dictionary).get("far", false)) != far:
					continue
				fw[f] = float(kw[f])
			if not fw.is_empty():
				return R.pick_w(fw)
	return R.pick_w(all)


## The room a far riddle's clue lies in: reached before it (`before`), on its own level, not next door, and sooner a room
## that would else hold nothing.
static func _clue_room(plan: Dictionary, rid: String, before: Dictionary, taken: Dictionary, R: SiteRng, RU: Dictionary) -> String:
	var FR: Dictionary = RU.get("far", {})
	var full := {}
	for pk: Dictionary in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		full[String(pk.room)] = true
	var lv := int(_room(plan, rid).level)
	var next := {}
	for e: Dictionary in (plan.levels[lv] as Dictionary).edges:
		if String(e.a) == rid or String(e.b) == rid:
			next[String(e.b) if String(e.a) == rid else String(e.a)] = true
	var w := {}
	for id: String in before.keys():
		var r := _room(plan, id)
		var x := 1.0
		if String(r.role) in ["room", "junction", "side", "hall"] and not full.has(id):
			x *= float(FR.get("empty_weight", 4.0))
		if next.has(id):
			x *= float(FR.get("near_weight", 0.3))
		if int(r.level) == lv:
			x *= float(FR.get("level_weight", 6.0))
		if taken.has(id):
			x *= 0.05
		w[id] = x
	return R.pick_w(w)


## One puzzle of `family` in room `rid` (generate's inner step; tests call it to plant faults).
static func build(plan: Dictionary, rid: String, family: String, pid: String, R: SiteRng, RU: Dictionary, TH: Dictionary, opens_of: Dictionary = {}, authored: Dictionary = {}, clue_room := "") -> Dictionary:
	if opens_of.is_empty():
		opens_of = _opens(plan)
	var F: Dictionary = (TH.families as Dictionary)[family]
	var model := String(F.model)
	var tier := clampi(int(plan.get("tier", 1)), 1, 6)
	var cr: Variant = (TH.get("grade_by_tier", {}) as Dictionary).get(str(tier), (RU.get("complexity_by_tier", {}) as Dictionary).get(str(tier), [1, 3]))
	var c := clampi(R.fork(1).ir(cr), 1, 5)
	var room := _room(plan, rid)
	var main := _is_main(plan, rid, opens_of)
	var g := authored if not authored.is_empty() else _gen(model, plan, c, R.fork(2), TH)
	var pz := {
		id = pid, family = family, model = model, room = rid, level = int(room.level), complexity = c, main = main,
		spine = (plan.mission.get("spine", []) as Array).has(rid), params = g.params,
		state = {v = (g.v as Array).duplicate(), solved = false, via = "", force = 0, skipped = false},
		start = (g.v as Array).duplicate(), goal = g.goal, actions = [], solutions = [], alts = {}, skip = {},
		clues = [], opens = opens_of.get(rid, {kind = "cache"}), grade = 1, length = -1,
		text = {name = "puzzle.%s.name" % family, intro = "puzzle.%s.intro" % family, solved = "puzzle.%s.solved" % family,
			args = g.get("text_args", {})},
	}
	# clues (and the lock's key) in rooms reached before the puzzle
	var before := SitePuzzleSolver.before_rooms(plan, rid)
	before.erase(rid)
	var bl: Array = before.keys()
	bl.sort()
	var RC := R.fork(3)
	var clue_before := String(F.get("clue", "local")) == "before"
	for cl: Dictionary in g.clues:
		var where := String(cl.get("room", rid))
		if not cl.has("key") and clue_before and not bl.is_empty():
			where = String(RC.pick(bl))
		if clue_room != "":                      # revision 2: all it needs to be told lies in one room
			where = clue_room
		(pz.clues as Array).append({key = String(cl.get("key", "puzzle.%s.clue.%s" % [family, cl.slot])), args = cl.get("args", {}), room = where,
			level = int(_room(plan, where).get("level", 0))})
	if model == "lock":
		if not bl.is_empty():
			var kr := clue_room if clue_room != "" else String(RC.pick(bl))
			pz.params.key_room = kr
			(pz.clues as Array).append({key = "puzzle.%s.clue.key" % family, args = {}, room = kr, level = int(_room(plan, kr).get("level", 0))})
		else:
			pz.params.key_room = ""
	# the logic way, the grade, the other ways
	var logic := SitePuzzleSolver.solve(pz, int((RU.get("solver", {}) as Dictionary).get("max_states", SitePuzzleSolver.DEFAULT_MAX_STATES)))
	var AL: Dictionary = RU.get("alternatives", {})
	var length := int(logic.length) if bool(logic.ok) else 1
	var grade := SitePuzzleSolver.grade_of(length, F, RU)
	pz.grade = grade
	pz.length = int(logic.length)
	if bool(logic.ok):
		(pz.solutions as Array).append({via = String(F.get("via", "logic")), cost = {time = int(logic.length)}, steps = logic.path})
	var fa: Dictionary = F.get("alternatives", {})
	var alt_ids: Array = fa.keys()
	alt_ids.sort()
	if main and alt_ids.is_empty():
		alt_ids = ["force"]
	for via: String in alt_ids:
		var spec: Dictionary = fa.get(via, {})
		match via:
			"force":
				var hits := int(AL.get("force_hits_base", 2)) + int(AL.get("force_hits_per_grade", 1)) * grade
				var nph := int(AL.get("force_noise_per_hit", 20))
				pz.alts.force = {hits = hits, noise_per_hit = nph}
				var st: Array = []
				for _i in hits:
					st.append("force")
				(pz.solutions as Array).append({via = "force", cost = {noise = hits * nph, time = hits}, steps = st})
			"skill":
				var dc := int(AL.get("dc_base", 8)) + int(AL.get("dc_per_grade", 3)) * grade
				pz.alts.skill = {skill = String(spec.get("skill", "")), dc = dc, fail_noise = int(AL.get("skill_fail_noise", 25))}
				(pz.solutions as Array).append({via = "skill", cost = {time = 2, skill = String(spec.get("skill", "")), dc = dc}, steps = ["skill:%d" % dc]})
			"magic":
				var tags: Array = spec.get("tags", [])
				if tags.is_empty():
					continue
				pz.alts.magic = {tags = tags.duplicate()}
				(pz.solutions as Array).append({via = "magic", cost = {time = 1, tag = String(tags[0]),
					spells = ((TH.get("magic_tags", {}) as Dictionary).get(String(tags[0]), []) as Array).duplicate()}, steps = ["cast:%s" % str(tags[0])]})
	# the skip, priced by grade
	var SK: Dictionary = RU.get("skip", {})
	var scale := 1.0 + float(SK.get("scale_per_grade", 0.25)) * float(grade - 1)
	var methods := {}
	var fs: Dictionary = F.get("skip", {})
	var mids: Array = fs.keys()
	mids.sort()
	var dflt := ""
	for m: String in mids:
		var src: Dictionary = (fs[m] as Dictionary).get("price", {})
		var price := {}
		for k: String in src.keys():
			if k == "item":
				price[k] = String(src[k])
			elif k == "reward_loss":
				price[k] = snappedf(minf(0.9, float(src[k]) * scale), 0.01)
			else:
				price[k] = int(round(float(src[k]) * scale))
		methods[m] = {price = price, effect = String((fs[m] as Dictionary).get("effect", "opens"))}
		if dflt == "" and not price.has("item"):
			dflt = m
	if dflt == "":
		dflt = "force_through"
		methods[dflt] = {price = {noise = int(round(60.0 * scale)), damage = int(round(6.0 * scale))}, effect = "opens"}
	pz.skip = {method = dflt, price = (methods[dflt] as Dictionary).price, effect = (methods[dflt] as Dictionary).effect, methods = methods}
	var verbs: Array = ((RU.get("models", {}) as Dictionary).get(model, []) as Array).duplicate()
	for via: String in ["force", "skill", "magic"]:
		if (pz.alts as Dictionary).has(via):
			verbs.append("cast" if via == "magic" else via)
	verbs.append("skip")
	pz.actions = verbs
	return pz


# ------------------------------------------------------------------------------------------------ the player API

## One player command on a puzzle: a logic verb ("pour:0:1", "light:3", "press", ...), "reset", "force",
## "skill:<total>" (the roll plus the skill, resolved by the caller the way DungeonMechanics rolls a lockpick),
## "cast:<tag>" (a spell of that magic tag). Returns {ok, puzzle (the updated copy), state, solved, events}.
static func act(pz: Dictionary, action: Variant) -> Dictionary:
	var out := pz.duplicate(true)
	var s: Dictionary = out.state
	var a := String(action.get("verb", "")) if action is Dictionary else String(action)
	if action is Dictionary and (action as Dictionary).has("arg"):
		a += ":" + String(action.arg)
	var ev: Array = []
	if bool(s.solved):
		return {ok = true, puzzle = out, state = s, solved = true, events = [{kind = "already_solved"}]}
	var parts := a.split(":")
	var verb := parts[0]
	var alts: Dictionary = out.get("alts", {})
	var ok := true
	match verb:
		"reset":
			s.v = (out.start as Array).duplicate()
			ev.append({kind = "reset"})
		"force":
			if alts.has("force"):
				s.force = int(s.force) + 1
				ev.append({kind = "noise", noise = int(alts.force.noise_per_hit)})
				ev.append({kind = "strain", hits = int(s.force), of = int(alts.force.hits)})
				if int(s.force) >= int(alts.force.hits):
					_solve(s, "force", ev)
			else:
				ok = false
				ev.append({kind = "no_effect"})
		"skill":
			if alts.has("skill") and parts.size() > 1:
				if int(parts[1]) >= int(alts.skill.dc):
					_solve(s, "skill", ev)
				else:
					ev.append({kind = "skill_fail", dc = int(alts.skill.dc), noise = int(alts.skill.get("fail_noise", 25))})
			else:
				ok = false
				ev.append({kind = "no_effect"})
		"cast":
			if alts.has("magic") and parts.size() > 1 and (alts.magic.tags as Array).has(parts[1]):
				_solve(s, "magic", ev)
			else:
				ok = false
				ev.append({kind = "no_effect"})
		_:
			var model := String(out.model)
			if SitePuzzleModels.moves(model, out.params, s.v).has(a):
				var r := SitePuzzleModels.step(model, out.params, s.v, a)
				s.v = r.v
				ev.append_array(r.events)
				if SitePuzzleModels.goal(model, out.params, s.v):
					_solve(s, String(_logic_via(out)), ev)
			else:
				ok = false
				ev.append({kind = "no_effect"})
	return {ok = ok, puzzle = out, state = s, solved = bool(s.solved), events = ev}


## Skips a puzzle by one of its skip methods ("" = its default), charging the price. A method that costs an item
## needs it in `items`. Returns {ok, puzzle, state, solved, events, price, effect}.
static func skip(pz: Dictionary, method := "", items: Array = []) -> Dictionary:
	var out := pz.duplicate(true)
	var s: Dictionary = out.state
	var sk: Dictionary = out.get("skip", {})
	var m := method if method != "" else String(sk.get("method", ""))
	var spec: Dictionary = (sk.get("methods", {}) as Dictionary).get(m, {})
	if spec.is_empty():
		return {ok = false, puzzle = out, state = s, solved = bool(s.solved), events = [{kind = "no_such_skip"}], price = {}, effect = ""}
	var price: Dictionary = spec.price
	if price.has("item") and not items.has(String(price.item)):
		return {ok = false, puzzle = out, state = s, solved = bool(s.solved), events = [{kind = "needs_item", item = price.item}], price = price, effect = ""}
	var ev: Array = [{kind = "skip", method = m, price = price.duplicate(), effect = String(spec.effect)}]
	if price.has("noise"):
		ev.append({kind = "noise", noise = int(price.noise)})
	if price.has("damage"):
		ev.append({kind = "damage", damage = int(price.damage)})
	if not bool(s.solved):
		s.skipped = true
		_solve(s, "skip", ev)
	return {ok = true, puzzle = out, state = s, solved = true, events = ev, price = price.duplicate(), effect = String(spec.effect)}


# ------------------------------------------------------------------------------------------------ text

## A text key's line from the theme (tokens filled from `args`); the key itself when the theme lacks it.
static func line(key: String, args: Dictionary = {}, TH: Dictionary = {}) -> String:
	var T: Dictionary = (TH if not TH.is_empty() else theme()).get("text", {})
	var raw := String(T.get(key, "")) if not key.begins_with("preset.") else SitePreset.line(key)
	if raw == "":
		raw = key
	for k: String in args.keys():
		raw = raw.replace("{%s}" % k, str(args[k]))
	return raw


## A clue's line, with the site's facts put into words (culture by the culture's own name, years as the story says
## them, causes and factions by the theme).
static func clue_line(plan: Dictionary, clue: Dictionary, TH: Dictionary = {}) -> String:
	var T := TH if not TH.is_empty() else theme()
	var args: Dictionary = (clue.get("args", {}) as Dictionary).duplicate()
	if args.has("culture"):
		args.culture = SiteDungeonStory._culture_word(String(args.culture), "plural")
	if args.has("years"):
		args.years = SiteDungeonStory.years_phrase(plan, int(args.years))
	if args.has("cause"):
		args.cause = String(((T.get("words", {}) as Dictionary).get("causes", {}) as Dictionary).get(String(args.cause), String(args.cause)))
	if args.has("faction"):
		var fac: Dictionary = (SiteDungeonStory.text().get("factions", {}) as Dictionary).get(String(args.faction), {})
		args.faction = String(fac.get("name", args.faction))
	if args.has("a") and str(args.a) in ["n", "e", "s", "w"]:
		args.a = str(((T.get("words", {}) as Dictionary).get("directions", {}) as Dictionary).get(str(args.a), args.a))
	return line(String(clue.key), args, T)


## The rooms, other than its own, that a riddle's clues lie in, sorted.
static func far_rooms(pz: Dictionary) -> Array:
	var out: Array = []
	for c: Dictionary in pz.get("clues", []):
		if String(c.room) != String(pz.room) and not out.has(String(c.room)):
			out.append(String(c.room))
	out.sort()
	return out


## The riddle that holds what mission point `kind` ("key" with a lock id, "reward" with a room id) gives, "" when none
## does: a chest, key or lever with a riddle over it is not simply taken (hand-laid places: SitePreset.guard_of).
static func guard_of(plan: Dictionary, doc: Dictionary, kind: String, id: String) -> String:
	if rev(plan) < 2:
		return ""
	for pz: Dictionary in doc.get("puzzles", []):
		var o: Dictionary = pz.get("opens", {})
		if kind == "key" and String(o.get("lock", "")) == id and String(o.get("kind", "")) in ["key", "lever"]:
			return String(pz.id)
		if kind == "reward" and String(o.get("kind", "")) == "reward" and String(pz.room) == id:
			return String(pz.id)
	return ""


## Every text key a doc uses (name, intro, solved, clues, skip effects): the theme must have each.
static func text_keys(doc: Dictionary) -> Array[String]:
	var out: Array[String] = ["puzzle.far.elsewhere", "puzzle.far.key", "puzzle.far.read"]
	for pz: Dictionary in doc.get("puzzles", []):
		out.append(String(pz.text.name))
		out.append(String(pz.text.intro))
		out.append(String(pz.text.solved))
		for c: Dictionary in pz.clues:
			out.append(String(c.key))
		for m: String in (pz.skip.methods as Dictionary).keys():
			out.append("puzzle.skip.%s" % String(pz.skip.methods[m].effect))
	return out


# ------------------------------------------------------------------------------------------------ helpers

static func _solve(s: Dictionary, via: String, ev: Array) -> void:
	s.solved = true
	s.via = via
	ev.append({kind = "solved", via = via})


static func _logic_via(pz: Dictionary) -> String:
	for sol: Dictionary in pz.get("solutions", []):
		if String(sol.via) in ["logic", "knowledge"]:
			return String(sol.via)
	return "logic"


static func _room(plan: Dictionary, id: String) -> Dictionary:
	for L: Dictionary in plan.levels:
		if (L.rooms as Dictionary).has(id):
			return L.rooms[id]
	return {}


## What solving a puzzle in each room opens: the key or lever of a lock, the room's reward, else a cache.
static func _opens(plan: Dictionary) -> Dictionary:
	var out := {}
	var mission: Dictionary = plan.get("mission", {})
	for rw: Dictionary in mission.get("rewards", []):
		out[String(rw.room)] = {kind = "reward", reward = String(rw.kind), secret = bool(rw.get("secret", false))}
	for lock: Dictionary in mission.get("locks", []):
		if String(lock.key_room) != "":
			out[String(lock.key_room)] = {kind = "key" if String(lock.kind) == "key" else "lever", lock = String(lock.id)}
	return out


## On the main way: a spine room, or the room holding the key or lever of a lock on the spine.
static func _is_main(plan: Dictionary, rid: String, opens_of: Dictionary) -> bool:
	var spine: Array = (plan.get("mission", {}) as Dictionary).get("spine", [])
	if spine.has(rid):
		return true
	var o: Dictionary = opens_of.get(rid, {})
	if String(o.get("lock", "")) == "":
		return false
	for lock: Dictionary in plan.mission.get("locks", []):
		if String(lock.id) == String(o.lock):
			for L: Dictionary in plan.levels:
				for e: Dictionary in L.edges:
					if String(e.id) == String(lock.edge):
						return spine.has(String(e.a)) and spine.has(String(e.b))
	return false


# ------------------------------------------------------------------------------------------------ model generators
# Each returns {params, v, goal, clues [{slot, args}], text_args}. Every layout is built so a solution exists (from a
# solved state backwards, or a goal picked from the states the model reaches); the solver proves it anyway.

static func _gen(model: String, plan: Dictionary, c: int, R: SiteRng, TH: Dictionary) -> Dictionary:
	match model:
		"pools":
			return _gen_pools(c, R)
		"flip_ring":
			return _gen_flip_ring(c, R)
		"balance":
			return _gen_balance(c, R)
		"beam":
			return _gen_beam(c, R)
		"tones":
			return _gen_tones(c, R)
		"lineage":
			return _gen_lineage(plan, c, R, TH)
		"seal":
			return _gen_seal(plan, c, R)
		"lock":
			return {params = {key_room = ""}, v = [0, 0], goal = {open = true}, clues = [], text_args = {}}
		"plates":
			return _gen_plates(c, R)
		"rings":
			return _gen_rings(c, R)
		"levers":
			return _gen_levers(c, R)
		"pipes":
			return _gen_pipes(c, R)
		"push":
			return _gen_push(c, R)
	return {params = {key_room = ""}, v = [0, 0], goal = {open = true}, clues = [], text_args = {}}


static func _gen_pools(c: int, R: SiteRng) -> Dictionary:
	var np := 2 if c <= 2 else (3 if c <= 4 else 4)
	var caps: Array = []
	for i in np:
		caps.append(R.i(3, 4 + c))
	var sluices: Array = []
	for i in np - 1:
		sluices.append([i, i + 1])
		sluices.append([i + 1, i])
	var P := {caps = caps, inlets = [0], outlets = [np - 1], sluices = sluices, goal_pool = 0, goal_level = 0}
	var v0: Array = []
	for i in np:
		v0.append(0)
	var all := SitePuzzleSolver.reach_all("pools", P, v0, 3000)
	var best := {}
	for k: String in (all.dist as Dictionary).keys():
		var v: Array = all.vals[k]
		var d := int(all.dist[k])
		for i in np:
			var lv := int(v[i])
			if lv <= 0 or lv == int(caps[i]):
				continue
			var gk := "%d:%d" % [i, lv]
			if not best.has(gk) or d < int(best[gk]):
				best[gk] = d
	var want := 1 + c * 2
	var keys: Array = best.keys()
	keys.sort()
	var pickable: Array = []
	var diff := 1 << 30
	for gk: String in keys:
		var dd := absi(int(best[gk]) - want)
		if dd < diff:
			diff = dd
			pickable = [gk]
		elif dd == diff:
			pickable.append(gk)
	if pickable.is_empty():
		P.goal_pool = 0
		P.goal_level = int(caps[0])
	else:
		var gk: String = R.pick(pickable)
		P.goal_pool = int(gk.split(":")[0])
		P.goal_level = int(gk.split(":")[1])
	return {params = P, v = v0, goal = {pool = P.goal_pool, level = P.goal_level},
		clues = [{slot = "goal", args = {a = int(P.goal_pool) + 1, b = int(P.goal_level)}}], text_args = {n = np}}


static func _gen_flip_ring(c: int, R: SiteRng) -> Dictionary:
	var n := 3 + c
	var links: Array = []
	for i in n:
		links.append([(i + n - 1) % n, i, (i + 1) % n])
	var P := {links = links}
	var v: Array = []
	for _t in 12:
		v = []
		for i in n:
			v.append(1)
		var idx := R.shuffled(range(n))
		for k in mini(c + 1, n - 1):
			for j: int in links[int(idx[k])]:
				v[j] = 1 - int(v[j])
		if not SitePuzzleModels.goal("flip_ring", P, v):
			break
	if SitePuzzleModels.goal("flip_ring", P, v):
		for j: int in links[0]:
			v[j] = 0
	return {params = P, v = v, goal = {all_lit = true}, clues = [{slot = "rule", args = {}}], text_args = {n = n}}


static func _gen_balance(c: int, R: SiteRng) -> Dictionary:
	var k := mini(2 + c, 6)
	var masses: Array = []
	for i in k:
		masses.append(R.i(1, 3 + 2 * c))
	# the target: a difference whose fewest placed weights is as near the complexity as the masses allow
	var fewest := {}
	var total := 1
	for i in k:
		total *= 3
	for code in total:
		var x := code
		var d := 0
		var placed := 0
		for i in k:
			var t := x % 3
			x /= 3
			if t == 1:
				d += int(masses[i])
			elif t == 2:
				d -= int(masses[i])
			if t != 0:
				placed += 1
		if d > 0 and (not fewest.has(d) or placed < int(fewest[d])):
			fewest[d] = placed
	var want := mini(c + 1, k)
	var cands: Array = []
	var cd := 1 << 30
	var ds: Array = fewest.keys()
	ds.sort()
	for d: int in ds:
		var dd := absi(int(fewest[d]) - want)
		if dd < cd:
			cd = dd
			cands = [d]
		elif dd == cd:
			cands.append(d)
	var target: int = int(R.pick(cands)) if not cands.is_empty() else int(masses[0])
	var v0: Array = []
	for i in k:
		v0.append(0)
	return {params = {masses = masses, target = target}, v = v0, goal = {diff = target},
		clues = [{slot = "goal", args = {a = target}}], text_args = {n = k}}


static func _gen_beam(c: int, R: SiteRng) -> Dictionary:
	var w := 3 + (c + 1) / 2
	var h := 3 + c / 2
	var m := mini(1 + c, 6)
	var np := 0 if c < 3 else (1 if c < 5 else 2)
	var best := {}
	for _t in 30:
		var cells: Array = []
		for y in h:
			for x in w:
				cells.append([x, y])
		cells = R.shuffled(cells)
		var mirrors: Array = cells.slice(0, m)
		var pillars: Array = cells.slice(m, m + np)
		var P := {w = w, h = h, src_row = R.i(0, h - 1), mirrors = mirrors, pillars = pillars, recv = ["e", 0]}
		var sol: Array = []
		for i in m:
			sol.append(R.i(0, 1))
		var ex := SitePuzzleModels.beam_exit(P, sol)
		if ex.is_empty() or (String(ex[0]) == "w" and int(ex[1]) == int(P.src_row)) or (String(ex[0]) == "e" and int(ex[1]) == int(P.src_row)):
			continue
		P.recv = ex
		# start as far (in flips) from every setting that solves it as the mirrors allow
		var goals: Array = []
		for bits in 1 << m:
			if SitePuzzleModels.goal("beam", P, _bits(bits, m)):
				goals.append(bits)
		var far: Array = []
		var far_d := 0
		for bits in 1 << m:
			var dmin := m + 1
			for gb: int in goals:
				dmin = mini(dmin, _popcount(bits ^ gb))
			if dmin > far_d:
				far_d = dmin
				far = [bits]
			elif dmin == far_d:
				far.append(bits)
		if far_d < 1 or (far_d < mini(c, m) and _t < 29):
			continue
		best = {params = P, v = _bits(int(R.pick(far)), m)}
		break
	if best.is_empty():
		# fallback that always works: one mirror on the source row sends the beam north
		var P2 := {w = w, h = h, src_row = h - 1, mirrors = [[1, h - 1]], pillars = [], recv = ["n", 1]}
		best = {params = P2, v = [1]}
	var P3: Dictionary = best.params
	return {params = P3, v = best.v, goal = {exit = P3.recv},
		clues = [{slot = "goal", args = {a = String(P3.recv[0]), b = int(P3.recv[1]) + 1}}], text_args = {a = String(P3.recv[0])}}


static func _gen_tones(c: int, R: SiteRng) -> Dictionary:
	var n := mini(2 + c, 6)
	var pitch := R.shuffled(range(n))
	var melody: Array = []
	if c <= 2:
		melody = range(n)
	else:
		var ln := n + c - 2
		var last := -1
		for _i in ln:
			var p := R.i(0, n - 1)
			if p == last:
				p = (p + 1) % n
			melody.append(p)
			last = p
	var order := "-".join(PackedStringArray(melody.map(func(x: Variant) -> String: return str(int(x) + 1))))
	return {params = {pitch = pitch, melody = melody}, v = [0], goal = {melody = melody.duplicate()},
		clues = [{slot = "goal", args = {order = order}}], text_args = {n = n}}


static func _gen_lineage(plan: Dictionary, c: int, R: SiteRng, TH: Dictionary) -> Dictionary:
	var k := mini(2 + c, 6)
	var culture := SiteDungeonStory._builder_culture(plan)
	if culture == "":
		culture = String(SiteDungeonStory.text().get("default_culture", ""))
	var fallback: Array = ((TH.get("names", {}) as Dictionary).get("given", []) as Array)
	var names: Array = []
	var seed := int(plan.seed)
	for i in k:
		var nm := ""
		for t in 4:
			nm = HamletPeople.generate(culture, "given_m" if R.chance(0.5) else "given_f", seed, 0x7A00 + R.i(0, 1 << 20))
			if nm != "" and not names.has(nm):
				break
		if nm == "" or names.has(nm):
			nm = String(fallback[i % maxi(fallback.size(), 1)]) if not fallback.is_empty() else "N%d" % i
			while names.has(nm):
				nm += "'"
		names.append(nm)
	var v: Array = range(k)
	for _s in c + 1:
		var i := R.i(0, k - 1)
		var j := R.i(0, k - 2)
		if j >= i:
			j += 1
		var t: int = v[i]
		v[i] = v[j]
		v[j] = t
	if SitePuzzleModels.goal("lineage", {}, v):
		var t2: int = v[0]
		v[0] = v[1]
		v[1] = t2
	var clues: Array = [{slot = "founder", args = {name = names[0]}}]
	for i in range(1, k):
		clues.append({slot = "descent", args = {child = names[i], parent = names[i - 1]}})
	return {params = {names = names, culture = culture}, v = v, goal = {order = range(k)}, clues = R.shuffled(clues), text_args = {n = k}}


static func _gen_seal(plan: Dictionary, c: int, R: SiteRng) -> Dictionary:
	var TK := SiteDungeonPlanner.theme_kinds()
	var kinds: Dictionary = TK.get("kinds", {})
	var K: Dictionary = kinds.get(String(plan.kind), {})
	var facts: Array = []   # [facet, answer, options]
	var builder := ""
	var years := -1
	var cause := ""
	for e: Dictionary in plan.get("era_layers", []):
		match String(e.get("era", "")):
			"builder":
				builder = String(e.get("culture", ""))
				years = int(e.get("years_ago", 0))
			"formed":
				years = int(e.get("years_ago", 0))
			"breach":
				cause = String(e.get("cause", ""))
	if builder != "":
		var opts := {}
		for kk: String in kinds.keys():
			for cu: String in ((kinds[kk] as Dictionary).get("builder_cultures", {}) as Dictionary).keys():
				if cu != "":
					opts[cu] = true
		facts.append(["builder", builder, _options(builder, opts.keys(), 4, R)])
	if years >= 0:
		var band := SitePuzzleModels.age_band(years)
		facts.append(["age", band, [0, 1, 2, 3]])
	if cause != "":
		facts.append(["breach", cause, ["collapse", "delving", "flood", "rebuild"]])
	var fac := String(plan.get("faction", ""))
	if fac != "":
		var fo: Array = (K.get("factions", {}) as Dictionary).keys()
		if fo.size() < 3:
			fo = (TK.get("factions", {}) as Dictionary).keys()
		facts.append(["faction", fac, _options(fac, fo, 4, R)])
	var q := clampi(1 + c / 2, 1, facts.size())
	facts = R.shuffled(facts).slice(0, q)
	facts.sort_custom(func(a: Array, b: Array) -> bool: return FACETS.find(a[0]) < FACETS.find(b[0]))
	var options: Array = []
	var answers: Array = []
	var facets: Array = []
	var clues: Array = []
	var v: Array = []
	for f: Array in facts:
		var o: Array = R.shuffled(f[2])
		options.append(o)
		answers.append(o.find(f[1]))
		facets.append(f[0])
		v.append(R.i(0, o.size() - 1))
		match String(f[0]):
			"builder":
				clues.append({slot = "builder", args = {culture = f[1]}})
			"age":
				clues.append({slot = "age", args = {years = years}})
			"breach":
				clues.append({slot = "breach", args = {cause = f[1]}})
			"faction":
				clues.append({slot = "faction", args = {faction = f[1]}})
	v.append(0)
	return {params = {facets = facets, options = options, answers = answers, wrong_damage = 2 + c}, v = v,
		goal = {answers = answers.duplicate()}, clues = clues, text_args = {n = facets.size()}}


static func _bits(bits: int, m: int) -> Array:
	var v: Array = []
	for k in m:
		v.append((bits >> k) & 1)
	return v


static func _popcount(x: int) -> int:
	var n := 0
	var y := x
	while y != 0:
		n += y & 1
		y >>= 1
	return n


static func _options(answer: Variant, pool: Array, n: int, R: SiteRng) -> Array:
	var p := pool.duplicate()
	p.erase(answer)
	p.sort()
	p = R.shuffled(p)
	var out: Array = [answer]
	for x: Variant in p:
		if out.size() >= n:
			break
		out.append(x)
	out.sort()
	return out


static func _gen_plates(c: int, R: SiteRng) -> Dictionary:
	var want := mini(2 + 2 * c, 10)
	var w := 3 if want <= 6 else 4
	var h := 3 if want <= 9 else 4
	var walk: Array = []
	for _t in 40:
		var cur := Vector2i(R.i(0, w - 1), R.i(0, h - 1))
		var wk: Array = [cur]
		var seen := {cur: true}
		while wk.size() < want:
			var nb: Array = []
			for d: Vector2i in SitePuzzleModels.DIRS:
				var nx: Vector2i = cur + d
				if nx.x >= 0 and nx.y >= 0 and nx.x < w and nx.y < h and not seen.has(nx):
					nb.append(nx)
			if nb.is_empty():
				break
			cur = R.pick(nb)
			seen[cur] = true
			wk.append(cur)
		if wk.size() > walk.size():
			walk = wk
		if walk.size() >= want:
			break
	var order := R.shuffled(range(walk.size()))
	var cells: Array = []
	var start := 0
	for k in order.size():
		var p: Vector2i = walk[int(order[k])]
		cells.append([p.x, p.y])
		if int(order[k]) == 0:
			start = k
	return {params = {w = w, h = h, cells = cells, start = start, trap_damage = 2 + c}, v = [start, 1 << start],
		goal = {all_pressed = true}, clues = [{slot = "rule", args = {}}], text_args = {n = cells.size()}}


static func _gen_rings(c: int, R: SiteRng) -> Dictionary:
	var r := 2 + c / 2
	var s := 4 if c < 3 else 6
	var links: Array = []
	for i in r:
		links.append((i + 1) % r if (c >= 2 and R.chance(0.6)) else -1)
	var P := {positions = s, links = links}
	var v: Array = []
	for i in r:
		v.append(0)
	for _t in 2 + 2 * c:
		var i := R.i(0, r - 1)
		v[i] = (int(v[i]) + 1) % s
		if int(links[i]) >= 0:
			v[int(links[i])] = (int(v[int(links[i])]) + 1) % s
	if SitePuzzleModels.goal("rings", P, v):      # come out solved: one turn more, by hand, so that its linked ring goes too
		v = SitePuzzleModels.step("rings", P, v, "turn:0").v   # (ring 0 alone may be a place no turning leads out of)
	return {params = P, v = v, goal = {all_zero = true}, clues = [{slot = "goal", args = {}}], text_args = {n = r}}


static func _gen_levers(c: int, R: SiteRng) -> Dictionary:
	var n := mini(2 + c, 6)
	var target: Array = []
	var v: Array = []
	for i in n:
		target.append(R.i(0, 1))
		v.append(R.i(0, 1))
	if v == target:
		v[0] = 1 - int(v[0])
	v.append(0)
	return {params = {n = n, target = target}, v = v, goal = {levers = target.duplicate()},
		clues = [{slot = "rule", args = {}}], text_args = {n = n}}


static func _gen_pipes(c: int, R: SiteRng) -> Dictionary:
	var w := 2 if c <= 1 else (3 if c <= 4 else 4)
	var h := 2 if c <= 2 else 3
	var maxlen := 6
	var path: Array = []
	var src := R.i(0, h - 1)
	for _t in 40:
		var cur := Vector2i(0, src)
		var pth: Array = [cur]
		var seen := {cur: true}
		while cur.x < w - 1 and pth.size() < maxlen:
			var nb: Array = []
			for d: Vector2i in SitePuzzleModels.DIRS:
				var nx: Vector2i = cur + d
				if nx.x >= 0 and nx.y >= 0 and nx.x < w and nx.y < h and not seen.has(nx):
					nb.append(nx)
			if nb.is_empty():
				break
			cur = R.pick(nb)
			seen[cur] = true
			pth.append(cur)
		if cur.x == w - 1:
			path = pth
			break
	if path.is_empty():
		for x in w:
			path.append(Vector2i(x, src))
	var bit := {Vector2i(0, -1): 1, Vector2i(1, 0): 2, Vector2i(0, 1): 4, Vector2i(-1, 0): 8}
	var base: Array = []
	var fixed := [5, 10, 3, 6, 12, 9, 7, 11, 13, 14]
	for i in w * h:
		base.append(int(R.pick(fixed)))
	var rot_cells: Array = []
	for k in path.size():
		var p: Vector2i = path[k]
		var m := 8 if k == 0 else int(bit[(path[k - 1] as Vector2i) - p])
		m |= 2 if k == path.size() - 1 else int(bit[(path[k + 1] as Vector2i) - p])
		base[p.y * w + p.x] = m
		rot_cells.append(p.y * w + p.x)
	var others: Array = []
	for i in w * h:
		if not rot_cells.has(i):
			others.append(i)
	others = R.shuffled(others)
	for i in mini(maxi(0, 6 - rot_cells.size()), mini(c / 2, others.size())):
		rot_cells.append(int(others[i]))
	rot_cells.sort()
	var P := {w = w, h = h, src_row = src, sink_row = (path[path.size() - 1] as Vector2i).y, base = base, rot_cells = rot_cells}
	var v: Array = []
	for _t in 12:
		v = []
		for i in rot_cells.size():
			v.append(R.i(0, 3))
		if not SitePuzzleModels.pipes_flow(P, v):
			break
	if SitePuzzleModels.pipes_flow(P, v):
		# turn the first path block a quarter: a cell with two openings never matches itself a quarter turn on
		v = []
		for i in rot_cells.size():
			v.append(0)
		v[rot_cells.find(int(path[0].y) * w + int(path[0].x))] = 1
	return {params = P, v = v, goal = {flow = true}, clues = [{slot = "goal", args = {}}], text_args = {n = rot_cells.size()}}


static func _gen_push(c: int, R: SiteRng) -> Dictionary:
	var w := 4 + c / 2
	var h := w
	var want := 3 + 2 * c
	var best := {}
	var best_d := 1 << 30
	for _t in 25:
		var cells := R.shuffled(range(w * h))
		var nw := mini(c + 1, w * h - 3)
		var walls: Array = cells.slice(0, nw)
		var bl := int(cells[nw])
		var pl := int(cells[nw + 1])
		var player := int(cells[nw + 2])
		walls.sort()
		var P := {w = w, h = h, walls = walls, plate = pl}
		var pz := {model = "push", params = P, state = {v = [player, bl]}}
		var r := SitePuzzleSolver.solve(pz, 5000)
		if not bool(r.ok) or int(r.length) < 2:
			continue
		var d := absi(int(r.length) - want)
		if d < best_d:
			best_d = d
			best = {params = P, v = [player, bl]}
		if d <= 1:
			break
	if best.is_empty():
		best = {params = {w = w, h = h, walls = [], plate = w + 1}, v = [3 * w + 1, 2 * w + 1]}
	return {params = best.params, v = best.v, goal = {plate = best.params.plate}, clues = [{slot = "goal", args = {}}], text_args = {}}
