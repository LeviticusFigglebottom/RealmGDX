class_name LordDeal
extends RefCounted
## No lord lives twice in one world while another may live there (the lead, 31 December 2026: does one play like the next?). Each kind of
## place has a lord of its own (judge.json `boss`), and a world of twelve places holds one kind twice or three times: in twelve worlds 27
## lords were met again. In a journey of country number FROM on the place nearest to the start keeps its kind's own lord; the next that
## would have the same one is given another whom his row lets live there (bosses.json `kinds`) and who is not in that world yet, with his own
## weakness, his fight and the other way it can end. Where nobody is left the lord stays. Marks the record: `other_lord` (SiteJudge.apply reads it off the plan).
## A place laid out by hand, the troll's and the great dragon's keep theirs, and no older journey is asked.

const FROM := 5                          # RegionSwitch: journeys of 3 and 4 are begun with a build that knows no second lords, and keep theirs (the lead, 1 January 2027)
const KEY := 0x1D8A

static var planted_nobody := false       # (test: every kind has its own lord wherever it lies, as before)
static var planted_older := false        # (test: journeys already begun are asked as well)


static func choose(rows: Array, region_plan: Dictionary, country: int) -> void:
	if country < FROM and not planted_older or planted_nobody:
		return
	var world_seed := int(region_plan.get("seed", 0))
	var home := SiteDungeonRoster.SiteMade._home(region_plan)
	var at := {}
	for s: Variant in region_plan.get("sites", []):
		if s is Dictionary and (s as Dictionary).get("pos") is Vector2:
			at[String((s as Dictionary).get("id", ""))] = ((s as Dictionary).pos as Vector2).distance_to(home)
	var by_hand := SitePreset.choose(rows.map(func(r: Array) -> Dictionary: return r[0]), world_seed)
	var used := {}
	var free: Array = []
	for r: Array in rows:
		var rec: Dictionary = r[0]
		if (r[2] as Dictionary).is_empty():
			continue
		var laid := String(rec.get("preset", by_hand.get(String(rec.site_id), "")))
		var kind := String(SitePreset.doc(laid).get("kind", "")) if laid != "" else String(rec.get("kind", ""))
		if kind == "":
			kind = SiteDungeonRoster.kind_of(rec)
		if LordHalls.called(rec):
			used[LordHalls.LORD] = true
		elif laid != "" or bool(rec.get("first", false)) or kind == LordHalls.HERS:
			used[own_of(kind)] = true
		else:
			free.append([float(at.get(String(rec.site_id), INF)), String(rec.site_id), rec, kind])
	free.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]) or float(a[0]) == float(b[0]) and String(a[1]) < String(b[1]))
	var firsts: Array = free.map(func(f: Array) -> Array: return at_home(String(f[3]), SiteDungeonPlanner.holder_of(f[2])))
	for i in free.size():
		var rec2: Dictionary = free[i][2]
		var may: Array = (firsts[i] as Array).filter(func(id: String) -> bool: return not used.has(id)).slice(0, 1)
		if may.is_empty():
			# nobody who belongs there is left: another who may live there, and who is not at home in a place farther on
			var later := {}
			for k in range(i + 1, free.size()):
				if not (firsts[k] as Array).is_empty():
					later[String(firsts[k][0])] = true
			may = others(String(free[i][3])).filter(func(id: String) -> bool: return not used.has(id) and not later.has(id))
		var own := own_of(String(free[i][3]))
		var id2 := String(may[SiteRng.new(int(rec2.seed), KEY).i(0, may.size() - 1)]) if not may.is_empty() else (String(firsts[i][0]) if not (firsts[i] as Array).is_empty() else own)
		if id2 != own:
			rec2["other_lord"] = id2
		used[id2] = true


## The lord a kind of place has of its own.
static func own_of(kind: String) -> String:
	return String(SiteJudge.row(kind).get("boss", ""))


## Lords whose blows cannot be told apart yet (CREATURES, 31 December: no body of their own, PARRY and NO PARRY look alike) are at home
## where they always were and are sent nowhere else. Take one out when his body is there.
const NOT_YET := ["blight_source", "day_keeper", "singing_drake", "vault_warden", "gaoler", "sapper_captain", "smuggler_queen"]      # theme-lint: ok (ids of rows in bosses.json)

## Whose place it is, the likeliest first: the lord of the people who hold it (a mine held by robbers ends at their captain, not at a troll)
## where the kind's own is none of theirs; who belongs to the place itself (no people named in his row) is its lord whoever moved in.
static func at_home(kind: String, people: String) -> Array:
	var own := own_of(kind)
	var theirs: Array = DbBossBook.def_of(own).get("factions", [])
	var out: Array = others(kind).filter(func(id: String) -> bool: return (DbBossBook.def_of(id).get("factions", []) as Array).has(people))
	if own != "" and (theirs.is_empty() or theirs.has(people) or out.is_empty()):
		out.push_front(own)
	return out


## Nobody can ever be met who is no kind's own lord and whom no row lets live in one: their ids (test_db_lord_deal names them, so that it is
## never silent again: the Warden of the vault stood finished and uncalled for weeks).
static func never_met() -> Array:
	var met := {}
	for kind: String in SiteDungeonPlanner.theme_kinds().kinds:
		met[own_of(kind)] = true
		for id: String in others(kind):
			met[id] = true
	return (DbBossBook.data().get("bosses", []) as Array).map(func(b: Dictionary) -> String: return String(b.id)).filter(func(id: String) -> bool: return not met.has(id) and id != LordHalls.LORD)


## Who else may live in a place of this kind: named in his row, and with a way to end it but the sword.
static func others(kind: String) -> Array:
	var out: Array = []
	for b: Dictionary in DbBossBook.data().get("bosses", []):
		if (b.get("kinds", []) as Array).has(kind) and String(b.id) != own_of(kind) and not (b.get("endings", []) as Array).is_empty() and String(b.id) != LordHalls.LORD and not NOT_YET.has(String(b.id)):
			out.append(String(b.id))
	out.sort()
	return out
