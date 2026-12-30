extends SceneTree
## Cloud CT: what the quarters of a place are called (QuarterNames, lands/quarter_names.json), on made-up records in the shape of
## docs/cloud/QUARTERS.md: hamlets, villages, towns, cities and the seat of a realm, of twenty-four seeds and every people.
##   QN1  the table has every kind of lands/quarters.json, each row two strings, no name over its 18 letters with the longest family put in
##   QN2  no two quarters of a place have one name                                         planted: nobody asks what is taken
##   QN3  no quarter goes without a name, and none shows a brace or a second "the"
##   QN4  the same on every load, from a record read back from JSON, in any order of asking
##   QN5  a clan row bears the family of a household that lives in that very quarter, and no two rows one family
##   QN6  ... and keeps it when the house burns and when another moves in                  planted: by the houses that stand today
##   QN7  the seat's quarters (castle, garrison, foreign, noble, games) and the market are what they are called
##   QN8  a plain quarter goes by what it lies at: the river, the wall, the gate; a craft's by its commonest trade
##   QN9  a record without quarters, with none, with broken ones: nothing said and no fault; one quarter and an outlying hamlet: the place's own name
##   QN10 outlying hamlets: no two of a parish alike, and worldgen's first name for each kind is still the first
##   QN11 the plate has its capital, the phrase in speech has none it should not have
##   QN12 the other theme's table holds too
##   godot --headless --path game --script res://world/settlement/tests/test_quarter_names.gd [-- show]

const SIZES := {"hamlet": ["mill_yard"], "village": ["heart", "homes", "clan", "fold"], "town": ["market", "inns", "old_core", "homes", "homes", "craft", "clan", "poor"],
	"city": ["market", "inns", "old_core", "craft", "craft", "temple", "industry", "stores", "garrison", "homes", "homes", "homes", "noble", "clan", "clan", "foreign", "poor", "games"],
	"seat": ["castle", "noble", "noble", "old_core", "market", "inns", "craft", "craft", "temple", "industry", "stores", "garrison", "clan", "clan", "foreign", "homes", "homes", "homes", "poor", "games"]}
const LIES := ["bank", "wall", "gate", "climb", "through", "fields", "round", "wood"]
const PEOPLES := ["hearthfolk", "fjordfolk", "imperial", "clanfolk", "fenfolk", "wellfolk", "steppe_riders", "canopy_kin", "hedgefolk", "forgefolk"]

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail.left(900) + "]") if detail != "" else ""])


static func made(size: String, n: int, houses := 5) -> Dictionary:
	var kinds: Array = SIZES[size]
	var rec := {"id": "set_%s_%d" % [size, n], "settlement_id": 1000 + n, "name": "Draunbrook", "culture": PEOPLES[n % PEOPLES.size()], "tier": size if size != "seat" else "capital", "wealth": n % 4, "pos": Vector2.ZERO,
		"radius": 90.0, "centre_pieces": [], "streets": [], "buildings": [], "quarters": []}
	for i in kinds.size():
		(rec["quarters"] as Array).append({"id": "q%d" % i, "kind": kinds[i], "people": rec["culture"], "lies": LIES[(i + n) % LIES.size()]})
		for h in houses:
			var craft: String = ["weaver", "smithy", "pottery"][(i + n) % 3]
			var home: bool = h > 1 or kinds[i] in ["homes", "clan", "poor"]
			(rec["buildings"] as Array).append({"id": "b%d_%d" % [i, h], "type": "cottage" if home else craft, "role": "home" if home else "work", "quarter": "q%d" % i, "quarter_kind": kinds[i],
				"pos": Vector2(i * 20.0, h * 9.0), "door": Vector2(i * 20.0, h * 9.0 + 3.0), "half": Vector2(3, 3)})
	return rec


static func _all(rec: Dictionary, s: int) -> Array:
	return (rec["quarters"] as Array).map(func(q: Dictionary) -> String: return QuarterNames.of(rec, q, s))


static func twice(l: Array) -> bool:
	var d := {}
	for x: Variant in l:
		d[x] = true
	return d.size() != l.size()


func _run() -> void:
	var show := OS.get_cmdline_user_args().has("show")
	for theme: String in ["fantasy", "prehistoric"]:         # theme-lint: ok (the two themes there are)
		ThemeData.set_active(theme)
		_table("QN1" if theme == "fantasy" else "QN12", theme)         # theme-lint: ok
		_places("QN2" if theme == "fantasy" else "QN12b", show)         # theme-lint: ok
	ThemeData.set_active("")
	_steady()
	_clans()
	_meaning()
	_broken()
	_outlying()
	print("RESULT quarter_names %s" % ("ALL_PASS" if fails == 0 else "%d FAILED" % fails))
	quit(int(fails > 0))


func _rows(d: Dictionary) -> Array:
	var out: Array = (d["clan"] as Array) + (d["spare"] as Array)
	for g: String in ["kinds", "craft", "place"]:
		for l: Array in (d[g] as Dictionary).values():
			out.append_array(l)
	return out


func _table(id: String, theme: String) -> void:
	var d := QuarterNames.doc()
	var bad: Array = []
	for k: String in (ThemeData.table("lands/quarters.json")["quarters"] as Dictionary):
		if (d["kinds"] as Dictionary).get(k, []).is_empty():
			bad.append("no name for " + k)
	for r: Dictionary in _rows(d):
		if String(r.get("name", "")) == "" or String(r.get("in", "")) == "" or r.size() != 2 or String(r["name"]).format({"clan": "Ash"}).length() > int(d["longest"]):
			bad.append(str(r))
		if not String(r["in"]).split(" ")[0] in ["in", "at", "on", "by", "among", "under", "over", "down", "round", "up", "just", "outside"]:
			bad.append("no way to say " + str(r))
	for o: Variant in (d["outlying"] as Dictionary).values():
		if (o as Array).is_empty() or not (o as Array).all(func(x: String) -> bool: return x.contains("{village}")):
			bad.append(str(o))
	_ok(id, bad.is_empty() and int(d["longest"]) <= 18, "the table of %s names every kind, with a phrase to each" % theme, str(bad))


func _places(id: String, show: bool) -> void:
	var same: Array = []
	var caught := 0
	var odd: Array = []
	var long := 0
	for size: String in SIZES:
		for n in 24:
			var rec := made(size, n)
			var all := _all(rec, n)
			if twice(all):
				same.append("%s %d: %s" % [size, n, all])
			QuarterNames.planted = "twice"
			caught += int(twice(_all(rec, n)))
			QuarterNames.planted = ""
			for q: Dictionary in rec["quarters"]:
				var a := QuarterNames.at(rec, q, n)
				var o := QuarterNames.of(rec, q, n)
				if o == "" or a == "" or (o + a).contains("{") or a.contains("the the") or o != o.left(1).to_upper() + o.substr(1) or a.left(1) != a.left(1).to_lower() or (size != "hamlet" and o.length() > 18):
					odd.append("%s | %s" % [o, a])
				long = maxi(long, o.length())
			if show and n < 2:
				print("  %s %d: %s" % [size, n, "; ".join(PackedStringArray((rec["quarters"] as Array).map(func(q: Dictionary) -> String: return "%s = %s (%s)" % [q["kind"], QuarterNames.of(rec, q, n), QuarterNames.at(rec, q, n)])))])
	_ok(id, same.is_empty() and caught >= 24, "120 places, no name twice in one (planted: %d of them have one)" % caught, str(same.slice(0, 3)))
	_ok(id + "/QN3,11", odd.is_empty(), "each quarter has a name and a phrase, %d letters at the most, the capital on the plate alone" % long, str(odd.slice(0, 6)))


func _steady() -> void:
	var bad: Array = []
	for n in 12:
		var rec := made("city", n)
		var had := _all(rec, 7)
		QuarterNames._kept.clear()
		var again: Dictionary = JSON.parse_string(JSON.stringify(rec))
		var back: Array = []
		var qs: Array = (again["quarters"] as Array).duplicate()
		qs.reverse()
		for q: Dictionary in qs:
			back.push_front(QuarterNames.of(again, q["id"], 7))
		if back != had:
			bad.append("%s / %s" % [had, back])
	var here := made("city", 3)
	var other := _all(here, 8) != _all(here, 9)
	_ok("QN4", bad.is_empty() and other, "a record read back gives the same names; another seed gives others", str(bad))


## {name: quarter} of the clan rows of a record.
static func _clan_rows(rec: Dictionary, s: int) -> Dictionary:
	var out := {}
	for h: Dictionary in SettlementPeople.cast(rec, s)["households"]:
		for b: Dictionary in rec["buildings"]:
			var f := String(h["family"]).trim_prefix("of ").strip_edges()
			if String(b["id"]) == String(h["building"]) and f != "" and QuarterNames.of(rec, b["quarter"], s).begins_with(f.left(1).to_upper() + f.substr(1) + " "):
				out[f] = b["quarter"]
	return out


func _clans() -> void:
	var none: Array = []
	var moved: Array = []
	var planted := 0
	var n_rows := 0
	for n in 30:
		var rec := made("city", n)
		var clans := (rec["quarters"] as Array).filter(func(q: Dictionary) -> bool: return q["kind"] == "clan")
		var rows := _clan_rows(rec, n)
		n_rows += rows.size()
		var ids: Array = rows.values()
		for q0: Dictionary in clans:
			if not ids.has(q0["id"]):
				none.append("%s %s: %s; %s" % [rec["culture"], QuarterNames.of(rec, q0, n), str(QuarterNames._clans(rec, n).get(q0["id"], [])), str(rows)])
		if twice(ids):
			none.append(str(rows))
		var had := _all(rec, n)
		var burnt := rec.duplicate(true)
		for b: Dictionary in burnt["buildings"]:
			if rows.values().has(b["quarter"]) and String(b["id"]).ends_with("_0"):
				b["laid"] = {"type": b["type"], "role": b["role"]}
				b["role"] = "ruin"
				b["type"] = "burnt_house"
		QuarterNames._kept.clear()
		if _all(burnt, n) != had:
			moved.append("%s / %s" % [had, _all(burnt, n)])
		QuarterNames.planted = "today"
		planted += int(_all(burnt, n) != had)
		QuarterNames.planted = ""
	_ok("QN5", none.is_empty() and n_rows >= 60, "%d rows bear the family of a house in them, no two the same" % n_rows, str(none))
	_ok("QN6", moved.is_empty() and planted > 5, "and keep it when that house burns down (planted: %d of 30 places are renamed)" % planted, str(moved.slice(0, 2)))


func _meaning() -> void:
	var rec := made("seat", 4)
	var got := {}
	for q: Dictionary in rec["quarters"]:
		if not got.has(q["kind"]):
			got[q["kind"]] = QuarterNames.of(rec, q, 4)
	var want := {}
	for k: String in ["castle", "garrison", "foreign", "noble", "games", "market"]:
		want[k] = String(QuarterNames.doc()["kinds"][k][0]["name"])
	_ok("QN7", want.keys().all(func(k2: String) -> bool: return String(got[k2]).to_lower() == String(want[k2]).to_lower()), "the seat's quarters are what they are called", str(got))
	var v := made("town", 1)
	var by := {}
	for w: String in ["river", "wall", "gate"]:
		v["quarters"][3]["by"] = [w]
		v["id"] = "by_" + w
		by[w] = QuarterNames.at(v, "q3", 1).trim_prefix("in ").trim_prefix("at ")
	var d := QuarterNames.doc()
	var fits := by.keys().all(func(w2: String) -> bool: return (d["place"][w2] as Array).any(func(r: Dictionary) -> bool: return String(r["in"]).ends_with(by[w2])))
	var craft := (v["quarters"] as Array).filter(func(q: Dictionary) -> bool: return q["kind"] == "craft")
	var types: Array = (v["buildings"] as Array).filter(func(b: Dictionary) -> bool: return b["quarter"] == craft[0]["id"] and b["role"] == "work").map(func(b: Dictionary) -> String: return b["type"])
	var lane := QuarterNames.of(v, craft[0], 1)
	_ok("QN8", fits and (d["craft"][types[0]] as Array).any(func(r2: Dictionary) -> bool: return r2["name"] == lane), "homes by the river, under the wall, at the gate; the lane of the %s is %s" % [types[0], lane], str(by))


func _broken() -> void:
	var blank := made("village", 1)
	var said: Array = []
	for q: Variant in [null, [], {}, "x"]:
		var r := blank.duplicate(true)
		if q == null:
			r.erase("quarters")
		else:
			r["quarters"] = q
		said.append(QuarterNames.of(r, "q0", 1) + QuarterNames.at(r, {"id": "q1"}, 1))
	said.append(QuarterNames.of({}, {}, 1) + QuarterNames.of(blank, "q99", 1) + str(QuarterNames.of_building(blank, {}, 1).get("name", "")))
	var bare := {"id": "bare", "name": "Bare", "quarters": [{"id": "q0", "kind": "homes"}, {"id": "q1", "kind": "no_such_kind"}, {"id": "q2"}]}
	var bare_all := _all(bare, 1)
	var one := made("hamlet", 1)
	var out := made("village", 2).merged({"of": "hamlet_1", "name": "Draunbrook Mill"}, true)
	_ok("QN9", said.all(func(x: String) -> bool: return x == "") and not twice(bare_all) and not bare_all.has("") and QuarterNames.of(one, "q0", 1) == "Draunbrook" and QuarterNames.at(out, "q1", 1) == "in Draunbrook Mill",
		"nothing to say without quarters, a name even to a kind nobody knows, the place's own name where it is one quarter", "%s %s" % [said, bare_all])


func _outlying() -> void:
	var bad: Array = []
	var first := {"mill_yard": "Draunbrook Mill", "landing": "Draunbrook Landing", "farmyard": "Draunbrook Grange", "posting_yard": "Draunbrook Cross"}
	for k: String in first:
		if QuarterNames.outlying("Draunbrook", k) != first[k]:
			bad.append(QuarterNames.outlying("Draunbrook", k))
	var planted := false
	for k2: String in (QuarterNames.doc()["outlying"] as Dictionary):
		for pl: bool in [false, true]:
			QuarterNames.planted = "twice" if pl else ""
			var l: Array = []
			for i in 4:
				l.append(QuarterNames.outlying("Draunbrook", k2, l))
			if pl:
				planted = planted or twice(l)
			elif twice(l) or l.has("Draunbrook"):
				bad.append(str(l))
	QuarterNames.planted = ""
	_ok("QN10", bad.is_empty() and planted, "four hamlets of one kind in one parish have four names (planted: they have not)", str(bad))
