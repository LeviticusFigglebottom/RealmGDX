class_name SiteJudge
extends RefCounted
## Cloud DB "play" item 2 (docs/cloud/db/JUDGE.md): what a player remembers of a site dungeon, kept in its plan, and
## the check that no kind feels like another with other walls.
##   apply(plan)          after the planner's occupants: the kind's own boss body (a dragon in every roost), the moment
##                        to tell about (mission.moment: a room and its event type), the real choice (mission.choice: an
##                        ending of the plan's boss other than the sword) and the way out after the boss (mission.way_out:
##                        a rope or lift link from the boss room straight to the way in, made the plan's shortcut).
##   check(plan)          the judge's faults for one plan: NO_WAY_OUT, WAY_OUT_NOT_FROM_BOSS, WAY_OUT_LONG, NO_MOMENT,
##                        NO_CHOICE, NOT_OWN_BOSS. Empty when the plan passes.
##   walks(plan)          {in: rooms from the way in to the boss, out: from the boss back out with the way out open,
##                        back: the whole way back without it}.
##   fingerprint(kind) / alike(a, b)   what a kind is in play (shape, dwellers, hazards, puzzles, boss, moment,
##                        choice, way out), and how alike two kinds are (0..1, the mean of eight parts).
## Data: theme `dungeons/judge.json` (per kind: boss, moment, choice, way_out with their words), kinds.json, puzzles.json,
## data/dungeons/db/bosses.json. Pure; deterministic (a SiteRng of the plan's own seed); no theme nouns (ids only).

const THEME_SUB := "dungeons/judge.json"
const KEY := 0x4A0D6E                        # the SiteRng key of the judge's one draw (the boss body)
const ALIKE_MAX := 0.5                       # no two kinds more alike than this (JUDGE.md)
const CORE_MAX := 0.6                        # nor in what is built alone (shape, dwellers, hazards, puzzles), names aside
const CORE := ["shape", "dwellers", "hazards", "puzzles"]
const PARTS := ["shape", "dwellers", "hazards", "puzzles", "boss", "moment", "choice", "way_out"]

static var _data: Dictionary = {}
static var _data_id := ""
static var _lock := Mutex.new()            # plans are made on workers too (SitePlansAhead)


static func data() -> Dictionary:
	var id := String(ThemeData.active_id())
	_lock.lock()
	var have := _data if _data_id == id else {}
	_lock.unlock()
	if not have.is_empty():
		return have
	var v: Variant = ThemeData.load_json(THEME_SUB)
	have = v if v is Dictionary else {}
	_lock.lock()
	_data = have
	_data_id = id
	_lock.unlock()
	return have


## The judge's row of `kind` ({} when the theme has none).
static func row(kind: String, J: Dictionary = {}) -> Dictionary:
	return ((J if not J.is_empty() else data()).get("kinds", {}) as Dictionary).get(kind, {})


# ------------------------------------------------------------------ apply

## Fills plan.mission.moment / choice / way_out and sets the kind's own boss body, in place. `J` (tests): judge data.
static func apply(plan: Dictionary, J: Dictionary = {}, TH: Dictionary = {}) -> void:
	var r := row(String(plan.get("kind", "")), J)
	if r.is_empty() or not plan.has("mission"):
		return
	var mission: Dictionary = plan.mission
	_own_boss(plan, r, TH)
	var boss := String((mission.get("boss", {}) as Dictionary).get("room", ""))
	# the moment: the kind's set piece when the plan has one, else the room it names (the boss room, or the spine's
	# last room before the boss: a den's chamber)
	var mo: Dictionary = r.get("moment", {})
	if not mo.is_empty():
		var at := ""
		if String(mo.get("at", "set_piece")) == "boss" and not mission.has("great") and not bool(mission.get("signs", false)):
			at = boss
		else:
			for sp: Variant in mission.get("set_pieces", []):
				at = String((sp as Dictionary).get("room", ""))
				break
			if at == "":
				at = _before_boss(plan, boss)
		mission["moment"] = {type = String(mo.get("type", "")), room = at, level = SiteMission._lvl(at)}
		# (a country of number 5: the moment is what stands in the great room the place was dealt; without one, a sign of its lord)
		if mission.has("great"):
			mission.moment["type"] = String((mission.great as Dictionary).purpose)
			mission.moment["great"] = true
		elif bool(mission.get("signs", false)):
			mission.moment["type"] = "sign_of:%s" % DbBossBook.pick(plan).get("id", "")
	# the choice: an ending of the boss other than the sword (the kind's own when its boss has it)
	var ch: Dictionary = r.get("choice", {})
	var def := DbBossBook.pick(plan)
	var ends: Array = def.get("endings", [])
	if not ch.is_empty() and not ends.is_empty():
		var eid := String(ch.get("ending", ""))
		var e: Dictionary = {}
		for x: Variant in ends:
			if String((x as Dictionary).get("id", "")) == eid:
				e = x
		if e.is_empty():
			e = ends[0]
		mission["choice"] = {type = String(e.get("kind", "")), ending = String(e.get("id", "")), boss = String(def.get("id", "")), room = boss}
	# the way out after the boss: a link from the boss room to the way in (the kind's rope or lift), the shortcut
	var wo: Dictionary = r.get("way_out", {})
	if not wo.is_empty() and boss != "":
		_way_out(plan, boss, String(wo.get("type", "")), String(wo.get("link", "rope")))


static func _way_out(plan: Dictionary, boss: String, type: String, link_kind: String) -> void:
	var mission: Dictionary = plan.mission
	var entrance := String(plan.levels[0].entry)
	var link: Dictionary = {}
	for lk: Dictionary in plan.links:
		if bool(lk.get("shortcut", false)):
			link = lk
	if link.is_empty() or String(link.from_room) != boss or String(link.to_room) != entrance:
		link = {id = "K%02d" % (plan.links as Array).size(), from_level = SiteMission._lvl(boss), from_room = boss,
			to_level = 0, to_room = entrance, kind = link_kind, oneway = true, shortcut = true}
		for lk: Dictionary in plan.links:
			lk["shortcut"] = false
		(plan.links as Array).append(link)
	link["kind"] = link_kind
	mission.shortcut = {kind = link_kind, link = String(link.id), level = SiteMission._lvl(boss), from_room = boss, to_room = entrance}
	var mechs: Array = (mission.get("mechanics", []) as Array).filter(func(m: Dictionary) -> bool: return String(m.get("id", "")) != "m_shortcut")
	mechs.append({id = "m_shortcut", kind = link_kind, room = boss, level = SiteMission._lvl(boss), link = String(link.id)})
	mission["mechanics"] = mechs
	mission["way_out"] = {type = type, link = String(link.id), kind = link_kind, from_room = boss, to_room = entrance}


## The room on the spine just before the boss (a den's chamber), else the boss room.
static func _before_boss(plan: Dictionary, boss: String) -> String:
	var spine: Array = (plan.mission as Dictionary).get("spine", [])
	for i in range(spine.size() - 2, 0, -1):
		var id := String(spine[i])
		if String(SiteMission.room(plan, id).get("role", "")) in ["room", "hall", "junction", "set_piece", "side"]:
			return id
	return boss


## The lord this place was dealt (SiteDeal), else the one its kind is known for.
static func dealt(plan: Dictionary, own: String) -> String:
	return String(((plan.get("mission", {}) as Dictionary).get("boss", {}) as Dictionary).get("deal", own))


## The kind's own boss: when the plan's boss body is not one of the kind's boss definition's bodies, it becomes one
## (one the kind's dwellers name as a boss when there is one), so DbBossBook.pick gives the kind its own boss.
static func _own_boss(plan: Dictionary, r: Dictionary, TH: Dictionary) -> void:
	var want := dealt(plan, String(r.get("boss", "")))
	if want == "" or ((plan.get("mission", {}) as Dictionary).get("boss", {}) as Dictionary).has("lord"):      # (a lord was called here: LordHalls)
		return
	var def: Dictionary = {}
	for b: Variant in DbBossBook.data().get("bosses", []):
		if String((b as Dictionary).get("id", "")) == want:
			def = b
	var pk := DbBossBook.boss_pack(plan)
	if def.is_empty() or pk.is_empty():
		return
	var bodies: Array = def.get("bodies", [])
	if bodies.has(String(pk.get("species", ""))) and String(DbBossBook.pick(plan).get("id", "")) == want:
		return
	var T: Dictionary = TH if not TH.is_empty() else SiteDungeonPlanner.theme_kinds()
	var K: Dictionary = (T.get("kinds", {}) as Dictionary).get(String(plan.get("kind", "")), {})
	var named := {}
	for f: String in (K.get("factions", {}) as Dictionary).keys():
		if float(K.factions[f]) <= 0.0:
			continue
		var F: Dictionary = (T.get("factions", {}) as Dictionary).get(f, {})
		for s: Variant in F.get("boss", []):
			named[String(s)] = true
		for sw: Variant in (F.get("biome_swap", {}) as Dictionary).values():
			for s: Variant in (sw as Dictionary).get("boss", []):
				named[String(s)] = true
	var pool: Array = bodies.filter(func(s: Variant) -> bool: return named.has(String(s)))
	if pool.is_empty():
		pool = bodies.duplicate()
	# no boss further above the site than site_rules lets one stand there (tier_rules.species_tier.boss_over); when
	# every body of this boss is, its weakest stays, and DbBossBook.body_band keeps its fight to the site's tier
	var gate: Dictionary = (SiteDungeonPlanner.rules().get("tier_rules", {}) as Dictionary).get("species_tier", {})
	if gate.has("boss_over"):
		pool = SiteDungeonPlanner.species_within(pool, int(plan.get("tier", 1)) + int(gate["boss_over"]))
	pool.sort()
	# from a seeded start, the first body that DbBossBook.pick reads as this boss (a body two bosses share may not)
	var at := SiteRng.new(int(plan.get("seed", 0)), KEY).i(0, pool.size() - 1)
	var was := String(pk.get("species", ""))
	for j in pool.size():
		pk["species"] = String(pool[(at + j) % pool.size()])
		if String(DbBossBook.pick(plan).get("id", "")) == want:
			return
	pk["species"] = was


## What is said of a great room as it is furnished (SiteFurnish): its line when the piece it speaks of stands in it, else "".
static func great_line(fr: Dictionary) -> String:
	var g: Dictionary = (data().get("greats", {}) as Dictionary).get(String(fr.get("purpose", "")), {})
	return String(g.get("line", "")) if (fr.get("props", []) as Array).any(func(p: Dictionary) -> bool: return String(p.id) == String(g.get("needs", ""))) else ""


## The moment's line when `room_id` is the plan's moment room and this slot state `st` ({plan, level, ...}, the
## live slot of ValleySiteDungeons) has not shown it yet; it is then marked shown for this visit. "" otherwise.
static func moment_line(st: Dictionary, room_id: String) -> String:
	var plan: Dictionary = st.get("plan", {})
	var mo: Dictionary = (plan.get("mission", {}) as Dictionary).get("moment", {})
	if mo.is_empty() or String(mo.get("room", "")) != room_id or int(mo.get("level", -1)) != int(st.get("level", -2)):
		return ""
	if bool(st.get("judge_moment_shown", false)):
		return ""
	st["judge_moment_shown"] = true
	if SitePreset.word(plan, "moment") != "":
		return SitePreset.word(plan, "moment")
	# No line tells of what does not stand or happen (`line` of the kind's row says what is to be built there, and is not told):
	# what the room is, as it is furnished, in a journey of any number; where that says nothing, a sign of the lord, but not before his face
	var great := great_line(SiteFurnish.level(plan, int(mo.level)).get(room_id, {}))
	if great != "" or room_id == String(((plan.get("mission", {}) as Dictionary).get("boss", {}) as Dictionary).get("room", "")):
		return great
	return String((data().get("signs", {}) as Dictionary).get(String(DbBossBook.pick(plan).get("id", "")), ""))


# ------------------------------------------------------------------ check

## Rooms walked: from the way in to the boss (`in`), from the boss out to the way in with the way out open (`out`), and
## the whole way back without it (`back`); -1 when there is no way. Every lock counts as open (the boss is behind them).
static func walks(plan: Dictionary) -> Dictionary:
	var entrance := String(plan.levels[0].entry)
	var boss := String(((plan.get("mission", {}) as Dictionary).get("boss", {}) as Dictionary).get("room", ""))
	var din := _bfs(plan, entrance, false)
	var dout := _bfs(plan, boss, true)
	var dback := _bfs(plan, boss, false)
	return {"in": int(din.get(boss, -1)), "out": int(dout.get(entrance, -1)), "back": int(dback.get(entrance, -1))}


static func _bfs(plan: Dictionary, start: String, way_out_open: bool) -> Dictionary:
	var adj := {}
	var sc_edge := String(((plan.get("mission", {}) as Dictionary).get("shortcut", {}) as Dictionary).get("edge", ""))
	for L: Dictionary in plan.levels:
		for e: Dictionary in L.edges:
			var k := String(e.kind)
			if k == "walled":
				continue
			if k == "oneway":
				if String(e.id) == sc_edge and not way_out_open:
					continue
				var f := String(e.get("from", e.a))
				_arc(adj, f, String(e.b) if f == String(e.a) else String(e.a))
			else:
				_arc(adj, String(e.a), String(e.b))
				_arc(adj, String(e.b), String(e.a))
	for lk: Dictionary in plan.links:
		if String(lk.from_room) == "" or String(lk.to_room) == "":
			continue
		if bool(lk.get("shortcut", false)) and not way_out_open:
			continue
		_arc(adj, String(lk.from_room), String(lk.to_room))
		if not bool(lk.get("oneway", false)):
			_arc(adj, String(lk.to_room), String(lk.from_room))
	var d := {start: 0}
	var q: Array = [start]
	while not q.is_empty():
		var x: String = q.pop_front()
		for y: String in adj.get(x, []):
			if not d.has(y):
				d[y] = int(d[x]) + 1
				q.append(y)
	return d


static func _arc(adj: Dictionary, a: String, b: String) -> void:
	if not adj.has(a):
		adj[a] = []
	(adj[a] as Array).append(b)


## The interact line at the way out's foot: the author's own for a dungeon laid out by hand, else the kind's.
static func way_out_prompt(plan: Dictionary) -> String:
	var own := SitePreset.word(plan, "way_out_prompt")
	if own == "" and String(((plan.get("mission", {}) as Dictionary).get("way_out", {}) as Dictionary).get("type", "")) == "bar":
		own = String((data().get("barred", {}) as Dictionary).get("prompt", ""))
	return own if own != "" else String((row(String(plan.get("kind", ""))).get("way_out", {}) as Dictionary).get("prompt", ""))


## The judge's faults for `plan` (empty: it passes). `J` (tests): judge data.
static func check(plan: Dictionary, J: Dictionary = {}) -> Array:
	var v: Array = []
	var mission: Dictionary = plan.get("mission", {})
	var boss := String((mission.get("boss", {}) as Dictionary).get("room", ""))
	var wo: Dictionary = mission.get("way_out", {})
	if String(wo.get("type", "")) in ["none", "barred"]:          # he walks, and it is short (SiteWaysOut)
		v.append_array(SiteWaysOut.check(plan))
	elif wo.is_empty() or (mission.get("shortcut", {}) as Dictionary).is_empty():
		v.append("NO_WAY_OUT")
	else:
		if String(wo.get("from_room", "")) != boss:
			v.append("WAY_OUT_NOT_FROM_BOSS:%s" % String(wo.get("from_room", "")))
		var w := walks(plan)
		if int(w.out) < 1 or int(w.out) > maxi(1, int(w["in"]) / 2):
			v.append("WAY_OUT_LONG:in %d out %d" % [int(w["in"]), int(w.out)])
	var mo: Dictionary = mission.get("moment", {})
	if mo.is_empty() or String(mo.get("type", "")) == "" or SiteMission.room(plan, String(mo.get("room", ""))).is_empty():
		v.append("NO_MOMENT")
	var ch: Dictionary = mission.get("choice", {})
	var def := DbBossBook.pick(plan)
	var has_end := false
	for e: Variant in def.get("endings", []):
		if String((e as Dictionary).get("id", "")) == String(ch.get("ending", "")):
			has_end = true
	if not has_end:
		v.append("NO_CHOICE")
	var want := dealt(plan, String(row(String(plan.get("kind", "")), J).get("boss", "")))
	var body := String(DbBossBook.boss_pack(plan).get("species", ""))
	if LordHalls.has_come(plan):                                  # (the one called to a village's nearest place, whatever its kind)
		want = LordHalls.LORD
	if want != "" and (String(def.get("id", "")) != want or not (def.get("bodies", []) as Array).has(body)):
		v.append("NOT_OWN_BOSS:%s/%s" % [String(def.get("id", "")), body])
	return v


# ------------------------------------------------------------------ alike

## What kind `kind` is in play: sets of ids per part. `TH`, `P`, `J` (tests): kinds.json, puzzles.json, judge data.
static func fingerprint(kind: String, TH: Dictionary = {}, P: Dictionary = {}, J: Dictionary = {}) -> Dictionary:
	var T: Dictionary = TH if not TH.is_empty() else SiteDungeonPlanner.theme_kinds()
	var K: Dictionary = (T.get("kinds", {}) as Dictionary).get(kind, {})
	var RU := SiteDungeonPlanner.rules()
	var vw: Dictionary = K.get("variants", {}) if K.get("variants", {}) is Dictionary else {}
	if vw.is_empty():
		var sv: Variant = ((RU.get("styles", {}) as Dictionary).get(String(K.get("style", "")), {}) as Dictionary).get("variants", {})
		vw = sv if sv is Dictionary else {}
	var variants := {}
	for k: Variant in vw.keys():
		if float(vw[k]) > 0.0:
			variants[String(k)] = 1.0
	var species := {}
	for f: Variant in (K.get("factions", {}) as Dictionary).keys():
		if float(K.factions[f]) <= 0.0:
			continue
		var F: Dictionary = (T.get("factions", {}) as Dictionary).get(String(f), {})
		for role: String in ["guard", "boss"]:
			for s: Variant in F.get(role, []):
				species[String(s)] = 1.0
	var pz: Dictionary = ((P if not P.is_empty() else ThemeData.load_json("dungeons/puzzles.json")) as Dictionary).get("kind_weights", {}).get(kind, {})
	var r := row(kind, J)
	return {style = String(K.get("style", "")), links = String(K.get("links", "")), variants = variants, species = species,
		traps = _nz(K.get("traps", {})), mechanics = _nz(K.get("mechanics", {})), puzzles = pz,
		boss = String(r.get("boss", "")), moment = String((r.get("moment", {}) as Dictionary).get("type", "")),
		choice = _ending_kind(String(r.get("boss", "")), String((r.get("choice", {}) as Dictionary).get("ending", ""))), way_out = String((r.get("way_out", {}) as Dictionary).get("type", ""))}


## The kind of ending `eid` of boss `bid` (bargain, rest, trick, starve, spare, free, leave), "" when none.
static func _ending_kind(bid: String, eid: String) -> String:
	for b: Variant in DbBossBook.data().get("bosses", []):
		if String((b as Dictionary).get("id", "")) == bid:
			for e: Variant in (b as Dictionary).get("endings", []):
				if String((e as Dictionary).get("id", "")) == eid:
					return String((e as Dictionary).get("kind", ""))
	return ""


## How alike two fingerprints are: {score 0..1 (all eight parts), core 0..1 (the four built ones), parts {part: 0..1}}. Names never count: only what is played.
static func alike(a: Dictionary, b: Dictionary) -> Dictionary:
	var p := {}
	p.shape = 0.5 * float(a.style == b.style) + 0.25 * float(a.links == b.links) + 0.25 * _jac(a.variants, b.variants)
	p.dwellers = _jac(a.species, b.species)
	p.hazards = 0.5 * _jac(a.traps, b.traps) + 0.5 * _jac(a.mechanics, b.mechanics)
	p.puzzles = _jac(a.puzzles, b.puzzles)
	for k: String in ["boss", "moment", "choice", "way_out"]:
		p[k] = float(String(a[k]) != "" and String(a[k]) == String(b[k]))
	var s := 0.0
	var c := 0.0
	for k: String in PARTS:
		s += float(p[k])
		if CORE.has(k):
			c += float(p[k])
	return {score = s / float(PARTS.size()), core = c / float(CORE.size()), parts = p}


## Weighted Jaccard of two {id: weight} maps.
static func _jac(a: Dictionary, b: Dictionary) -> float:
	var lo := 0.0
	var hi := 0.0
	var ks := a.duplicate()
	ks.merge(b)
	for k: Variant in ks.keys():
		lo += minf(float(a.get(k, 0.0)), float(b.get(k, 0.0)))
		hi += maxf(float(a.get(k, 0.0)), float(b.get(k, 0.0)))
	return lo / hi if hi > 0.0 else 1.0


static func _nz(m: Variant) -> Dictionary:
	var out := {}
	if m is Dictionary:
		for k: Variant in (m as Dictionary).keys():
			if float(m[k]) > 0.0:
				out[String(k)] = 1.0
	return out


## The pairs of kinds more alike than `limit` (or in their built parts than CORE_MAX): [[score, a, b, parts, core]],
## most alike first.
static func alike_pairs(limit := ALIKE_MAX, TH: Dictionary = {}, P: Dictionary = {}, J: Dictionary = {}) -> Array:
	var T: Dictionary = TH if not TH.is_empty() else SiteDungeonPlanner.theme_kinds()
	var kinds: Array = (T.get("kinds", {}) as Dictionary).keys()
	kinds.sort()
	var fps := {}
	for k: Variant in kinds:
		fps[k] = fingerprint(String(k), T, P, J)
	var out: Array = []
	for i in kinds.size():
		for j in range(i + 1, kinds.size()):
			var r := alike(fps[kinds[i]], fps[kinds[j]])
			if float(r.score) > limit or (limit >= ALIKE_MAX and float(r.core) > CORE_MAX):
				out.append([float(r.score), String(kinds[i]), String(kinds[j]), r.parts, float(r.core)])
	out.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) > float(y[0]))
	return out
