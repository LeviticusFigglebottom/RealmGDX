extends SceneTree
## Cloud X voice, item 3 (docs/cloud/x/VOICE.md section 6): no two living people in one valley share a first name, and
## every hand-written name is spelled as in data/names/canon.json. From New Journey into Belorgard:
##   VN1  the valley's living people (its PersonStore, the drawn residents, the companions waiting in town, the
##        councillors of Belorgard's own factions) never share a first name between two different people. The
##        Chronicle's notables of other realms (named in native code) live in their own towns and are not counted.
##   VN2  every hand-written person (belorgard_residents, valley_cast, inn_cast, the default companions, the councillors,
##        the fallback knights, the sellsword captains) is on the canon list, spelled the same
##   VN3  the residents' generated names (name pools) take no hand-written first name and no one else's
##   VN4  road walkers' names (AmbientBarkGate.road_name): no hand-written first name, no repeat while the pool lasts
##   VN5  hired retainers (WarBandData.retainer_name with the band's names in use): the same
##   VN6  the name lists generated people are drawn from (resident pools, road walkers, war-band firsts, manor
##        retainers, guild apprentices, quest rivals) hold no hand-written first name and no two lists share one
##   VN7  no misspelling from the canon list in the valley's code and data
##   VN8  planted fault: a duplicate first name and a misspelt name are caught by the same checks
##
## Run: godot --headless --path game --script res://tests/voice/test_voice_names.gd

const LJ := preload("res://tests/life/life_journey.gd")
const ValleyNames := preload("res://people/valley_names.gd")
const E := preload("res://people/people_enums.gd")
const QuestNames := preload("res://quests/quest_names.gd")

## Code and data a player's valley reads names from (VN7).
const SCAN_DIRS := ["res://scenes/valley", "res://scenes/inn", "res://ui/codex", "res://ai", "res://people",
	"res://progression", "res://quests"]

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## The name without its titles ("Mastersmith Orin Hartley" -> "Orin Hartley").
static func _bare(full: String) -> String:
	var titles: Array = ValleyNames.canon().get("titles", []) as Array
	var w := full.strip_edges().split(" ", false)
	var i := 0
	while i < w.size() - 1 and w[i] in titles:
		i += 1
	return " ".join(w.slice(i))


## True when a and b name the same person: the bare names match, or one is the other with its "of <place>"
## ("Aldric" / "Aldric of Belorgard"). "Marta" and "Marta Quillfeather" are two people.
static func _same(a: String, b: String) -> bool:
	var x := _bare(a)
	var y := _bare(b)
	return x == y or x.begins_with(y + " of ") or y.begins_with(x + " of ")


## Rows {who, name} -> ["First: name (who) / name (who)", ...] for every first name two different people share.
static func twins(rows: Array) -> Array:
	var by_first: Dictionary = {}
	for r: Dictionary in rows:
		var f := ValleyNames.first_of(String(r["name"]))
		if f == "":
			continue
		if not by_first.has(f):
			by_first[f] = []
		(by_first[f] as Array).append(r)
	var out: Array = []
	for f: String in by_first:
		var rs: Array = by_first[f]
		for i in rs.size():
			for k in range(i + 1, rs.size()):
				if not _same(String(rs[i]["name"]), String(rs[k]["name"])):
					out.append("%s: %s (%s) / %s (%s)" % [f, rs[i]["name"], rs[i]["who"], rs[k]["name"], rs[k]["who"]])
	return out


## Hand-written names that are not on the canon list exactly as spelled.
static func off_canon(names: Array) -> Array:
	var out: Array = []
	for n_v: Variant in names:
		if not ValleyNames.is_hand_written(String(n_v)):
			out.append(String(n_v))
	return out


static func _json(rel: String) -> Dictionary:
	var v: Variant = DataRoot.load_json(rel)
	return v as Dictionary if v is Dictionary else {}


static func _res_json(path: String) -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v as Dictionary if v is Dictionary else {}


## Every hand-written person of the valley as the game's own data has them (VN2).
func _hand_written(v: LivingValley) -> Array:
	var out: Array = []
	for r: Dictionary in (_json("ai/belorgard_residents.json").get("residents", []) as Array):
		if not bool(r.get("generated", false)):
			out.append(String(r["name"]))
	for p: Dictionary in (_res_json("res://people/data/valley_cast.json").get("people", []) as Array):
		out.append(String(p["name"]))
	for p: Dictionary in (_res_json("res://people/data/inn_cast.json").get("people", []) as Array):
		out.append(String(p["name"]))
	var party := _party(v)
	if party != null:
		for cid: String in party._default_ids:
			out.append(String((party.catalog[cid] as Dictionary)["name"]))
	for c: String in _councillors(v):
		out.append(c)
	for k: Dictionary in FestivalTourneySim.FALLBACK_KNIGHTS:
		out.append(String(k["name"]))
	for c: Dictionary in (_json("combat/sellswords.json").get("companies", []) as Array):
		out.append(String(c.get("captain", "")))
	out.append("Maud Harrow")
	var seen: Dictionary = {}
	var uniq: Array = []
	for n: String in out:
		if n != "" and not seen.has(n):
			seen[n] = true
			uniq.append(n)
	return uniq


func _party(v: LivingValley) -> CompanionParty:
	var pr: Variant = v.session.get(&"progression")
	return (pr as Object).get(&"companion_party") as CompanionParty if pr != null else null


func _councillors(v: LivingValley) -> Array:
	var out: Array = []
	var pr: Variant = v.session.get(&"progression")
	var fl: Variant = (pr as Object).get(&"faction_ledger") if pr != null else null
	if fl == null:
		return out
	for fid: Variant in (fl as Object).get(&"factions"):
		if String(fid).begins_with("chron_realm_"):
			continue        # the Chronicle's realms elsewhere: their notables live in their own towns, not this valley
		var f: Dictionary = ((fl as Object).get(&"factions") as Dictionary)[fid]
		for c: Dictionary in (f.get("councillors", []) as Array):
			out.append(String(c["name"]))
	return out


## The valley's living people now: {who, name} rows (VN1).
func _living(v: LivingValley, table: ResidentScheduleTable) -> Array:
	var rows: Array = []
	var store: Object = v.session.deeds.ensure()
	var players: Array = (v.session.deeds.slots as Dictionary).values()
	for id: int in store.persons:
		var flags := int((store.persons[id] as Dictionary)["flags"])
		if flags & E.P_ALIVE == 0 or flags & E.P_PLAYER != 0 or id in players:
			continue
		rows.append({"who": "store:" + String((store.extra.get(id, {}) as Dictionary).get("key", str(id))),
			"name": String((store.names[id] as Dictionary)["name"])})
	for p: Dictionary in table.people:
		rows.append({"who": "resident:" + String(p["key"]), "name": String(p["name"])})
	var party := _party(v)
	if party != null:
		for cid: String in party._default_ids:
			rows.append({"who": "companion:" + cid, "name": String((party.catalog[cid] as Dictionary)["name"])})
	for c: String in _councillors(v):
		rows.append({"who": "council", "name": c})
	return rows


## Files under `dir` (recursive) with one of `exts`.
static func _files(dir: String, exts: Array, out: Array) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.get_extension() in exts:
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		if sub != "tests" and sub != "tools" and not sub.begins_with("."):
			_files(dir.path_join(sub), exts, out)


func _misspelt() -> Array:
	var miss: Dictionary = ValleyNames.canon().get("misspellings", {}) as Dictionary
	var paths: Array = []
	for d: String in SCAN_DIRS:
		_files(d, ["gd", "json"], paths)
	for d: String in ["ai", "combat", "surfacing", "themes/fantasy/quests", "themes/fantasy/dialogue", "progression"]:
		_files(DataRoot.path(d), ["json"], paths)
	var out: Array = []
	for p: String in paths:
		var txt := FileAccess.get_file_as_string(p)
		for w: String in miss:
			if txt.contains(w):
				out.append("%s in %s" % [w, p])
	return out


func _run() -> void:
	var j := await LJ.begin(self, "voice_names")
	_gate("VN0", bool(j.get("ok", false)), "New Journey reaches Belorgard", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		await LJ.finish(self, j)
		quit(1)
		return
	var v: LivingValley = j["v"]
	var seed_v := int(v.session.world_seed)
	var table: ResidentScheduleTable = null
	if v.ai_director != null and v.ai_director.table != null:
		table = v.ai_director.table
	else:
		table = ResidentScheduleTable.new(seed_v, true)
	var hand := ValleyNames.hand_first_names()

	# VN1
	var rows := _living(v, table)
	var tw := twins(rows)
	_gate("VN1", tw.is_empty() and rows.size() >= 30, "no two living people of the valley share a first name",
		"%d people; %s" % [rows.size(), "; ".join(tw.slice(0, 6))])

	# VN2
	var hw := _hand_written(v)
	var off := off_canon(hw)
	_gate("VN2", off.is_empty() and hw.size() >= 40, "every hand-written name is on data/names/canon.json, spelled the same",
		"%d names; off: %s" % [hw.size(), ", ".join(off)])

	# VN3
	var gen_rows: Array = []
	var bad3: Array = []
	for p: Dictionary in table.people:
		var row: Dictionary = table._rows[String(p["row_key"])]
		if bool(row.get("generated", false)):
			gen_rows.append({"who": String(p["key"]), "name": String(p["name"])})
			if hand.has(ValleyNames.first_of(String(p["name"]))):
				bad3.append(String(p["name"]))
	_gate("VN3", bad3.is_empty() and twins(gen_rows).is_empty() and gen_rows.size() >= 3,
		"generated residents take no hand-written first name and none twice", "%s / %s" % [", ".join(bad3), str(gen_rows)])

	# VN4
	# A fresh gate with the valley's generated residents reserved, as AiDirector.setup does (the live one has already
	# named the road traffic of the first minutes, and a round may have started again).
	var gate := AmbientBarkGate.new(seed_v)
	gate.reserve_names(table.people.map(func(p: Dictionary) -> String: return String(p["name"])))
	var road: Array = []
	var bad4: Array = []
	for i in 12:
		var nm := gate.road_name(9000 + i * 4)
		road.append({"who": "road:%d" % i, "name": nm})
		if hand.has(ValleyNames.first_of(nm)):
			bad4.append(nm)
	var again := gate.road_name(9000) == String(road[0]["name"])
	_gate("VN4", bad4.is_empty() and twins(road).is_empty() and again, "road walkers: no hand-written first name, none twice, stable per walker",
		"%s" % ", ".join(road.map(func(r: Dictionary) -> String: return String(r["name"]))))

	# VN5
	var in_use: Array = []
	var bad5: Array = []
	for num in 10:
		var nm := WarBandData.retainer_name(seed_v, 0, num, in_use)
		if hand.has(ValleyNames.first_of(nm)):
			bad5.append(nm)
		in_use.append(nm)
	var ret_rows: Array = in_use.map(func(n: String) -> Dictionary: return {"who": "retainer", "name": n})
	_gate("VN5", bad5.is_empty() and twins(ret_rows).is_empty(), "hired retainers: no hand-written first name, none twice in a band",
		", ".join(in_use))

	# VN6
	var bad6: Array = []
	var pools := {
		"quest rivals": QuestNames.rival_names(), "guild apprentices": CraftGuildSim.APPRENTICE_FIRST_NAMES,
		"war-band firsts": (WarBandData.doc().get("names", {}) as Dictionary).get("first", []),
		"road walkers": (_json("ai/ambient_barks.json").get("road_names", {}) as Dictionary).get("given", []),
	}
	for sex: String in (TownLives.cfg()["names"] as Dictionary):
		pools["heirs and children " + sex] = (TownLives.cfg()["names"] as Dictionary)[sex]
	for role: String in ManorEstateSim.RETAINER_NAMES:
		pools["manor " + role] = ManorEstateSim.RETAINER_NAMES[role]
	for r: Dictionary in (_json("ai/belorgard_residents.json").get("residents", []) as Array):
		if r.has("name_pool"):
			pools["residents " + String(r["key"])] = r["name_pool"]
	var owner: Dictionary = {}     # first name -> the pool that has it
	for k: String in pools:
		for n_v: Variant in (pools[k] as Array):
			var f := ValleyNames.first_of(String(n_v))
			if hand.has(f):
				bad6.append("%s (%s) is %s" % [String(n_v), k, hand[f]])
			var o := String(owner.get(f, k))
			if o != k and not (o.begins_with("manor ") and k.begins_with("manor ")):
				bad6.append("%s in %s and %s" % [f, o, k])
			owner[f] = k
	_gate("VN6", bad6.is_empty(), "the name lists generated people are drawn from hold no hand-written first name and share none",
		", ".join(bad6))

	# VN7
	var ms := _misspelt()
	_gate("VN7", ms.is_empty(), "no canon misspelling (Belongard...) in the valley's code and data", "; ".join(ms.slice(0, 6)))

	# VN8 planted fault: a second Marta and a misspelt drill-master.
	var planted := rows.duplicate()
	planted.append({"who": "planted", "name": "Goodwife Marta Pruett"})
	var caught_twin := twins(planted)
	var caught_off := off_canon(["Ser Aldric of Belongard"])
	var only_marta := not caught_twin.is_empty()
	for t: Variant in caught_twin:
		only_marta = only_marta and String(t).begins_with("Marta:")
	_gate("VN8", only_marta and caught_off.size() == 1,
		"planted fault: a duplicate first name and a misspelt name are caught", "%s | %s" % [str(caught_twin), str(caught_off)])

	await LJ.finish(self, j)
	print("voice names: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
