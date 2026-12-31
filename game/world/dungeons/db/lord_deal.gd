class_name LordDeal
extends RefCounted
## No lord lives twice in one world while another may live there (the lead, 31 December 2026: does one play like the next?). Each kind of
## place has a lord of its own (judge.json `boss`), and a world of twelve places holds one kind twice or three times: in twelve worlds 27
## lords were met again. In a journey of country number FROM on the place nearest to the start keeps its kind's own lord; the next that
## would have the same one is given another whom his row lets live there (bosses.json `kinds`) and who is not in that world yet, with his own
## weakness, his fight and the other way it can end. Where nobody is left the lord stays. Marks the record: `other_lord` (SiteJudge.apply reads it off the plan).
## A place laid out by hand, the troll's and the great dragon's keep theirs, and no older journey is asked.

const FROM := LordHalls.FROM
const KEY := 0x1D8A

static var planted_nobody := false       # (test: every kind has its own lord wherever it lies, as before)


static func choose(rows: Array, region_plan: Dictionary, country: int) -> void:
	if country < FROM or planted_nobody:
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
	# whoever is at home somewhere in this world is not sent to another place: first all who keep their own
	var again: Array = []
	for f: Array in free:
		var own := own_of(String(f[3]))
		if own == "" or used.has(own):
			again.append(f)
		else:
			used[own] = true
	for f: Array in again:
		var may := others(String(f[3])).filter(func(id: String) -> bool: return not used.has(id))
		if may.is_empty():
			continue
		var id := String(may[SiteRng.new(int((f[2] as Dictionary).seed), KEY).i(0, may.size() - 1)])
		(f[2] as Dictionary)["other_lord"] = id
		used[id] = true


## The lord a kind of place has of its own.
static func own_of(kind: String) -> String:
	return String(SiteJudge.row(kind).get("boss", ""))


## Who else may live in a place of this kind: named in his row, and with a way to end it but the sword.
static func others(kind: String) -> Array:
	var out: Array = []
	for b: Dictionary in DbBossBook.data().get("bosses", []):
		if (b.get("kinds", []) as Array).has(kind) and String(b.id) != own_of(kind) and not (b.get("endings", []) as Array).is_empty() and String(b.id) != LordHalls.LORD:
			out.append(String(b.id))
	out.sort()
	return out
