extends SceneTree
## The folk of a place (game/people/place_folk.gd). Headless, no world, some seconds.
##   PF0  the proof it was made for: a row a hook (person:day, person:night) gives two faces to one hermit
##   PF1  the same person at every hour, next day, next year and in another session; another place, another seed: another one
##   PF2  he is of the land's people
##   PF3  a kind has folk, or a reason for having none and its traces; every body that stands is written
##   PF4  words of the data only: poses, props, roles; the hours of a day do not overlap; nobody is at two spots
##   PF5  quiet places stay quiet: never more than the kind's own number, guests come on some days and not on all
##   PF6  who died or moved stays gone, tomorrow as well; the check bites: without the place's memory he is there
##   PF7  a storm drives him in, rain does not (PoiSky.gone_in); in a ruin nobody lives
##   PF8  over the grown body there is a way on foot between all the spots its people go to, in and out as well, on a slope too;
##        the check bites: a wall round one of them, and there is none. Who is posted is spoken to over his counter (talks_over)
##   PF9  on falling ground nobody stands in the air (PlaceWays.settle); the check bites: without it some do
##   godot --headless --path game --script res://people/tests/test_place_folk.gd

const Folk := preload("res://people/place_folk.gd")

var _n := 0
var _bad := 0


func _ok(id: String, good: bool, what: String, detail := "") -> void:
	_n += 1
	_bad += int(not good)
	print("%s %s %s%s" % ["PASS" if good else "FAIL", id, what, "  [%s]" % detail if detail != "" else ""])


static func place(kind: String, id := "country:7", key := 5, day := 3, more := {}) -> Dictionary:
	var p := {"id": id, "kind": kind, "key": key, "day": day, "culture": "fjordfolk", "state": "intact"}
	p.merge(more, true)
	return p


static func seeds(list: Array) -> Array:
	return list.map(func(p: Dictionary) -> int: return int(p["who"][&"person_seed"]))


func _initialize() -> void:
	PoiBody.warm()
	var d: Dictionary = Folk.doc()
	var si := StandIns.new()
	si.name = "BodyPeople"
	for h: String in ["person:day", "person:night"]:
		si.person("country:7/" + h, {"role": "healer"}, Vector3.ZERO, 0.0)
	var a := int(si._people["country:7/person:day"]["person"][&"person_seed"])
	var b := int(si._people["country:7/person:night"]["person"][&"person_seed"])
	_ok("PF0", a != b, "a row a hook gives one hermit two faces", "%d by day, %d by night" % [a, b])
	si.free()

	var base := Folk.of(place("windmill"))
	var mill: Dictionary = base[0]
	var same := true
	for day in [0, 1, 4, 400]:
		same = same and seeds(Folk.of(place("windmill", "country:7", 5, day)))[0] == seeds(base)[0]
	_ok("PF1", same and mill["slot"] == "miller", "one miller, every day of the year")
	_ok("PF1", seeds(Folk.of(place("windmill", "country:8")))[0] != seeds(base)[0] and seeds(Folk.of(place("windmill", "country:7", 6)))[0] != seeds(base)[0], "another mill, another world: another miller")
	_ok("PF1", int(mill["who"][&"person_seed"]) == absi(hash("folk|country:7|5|face|miller")) % 1000003, "his face hangs on the place, the seed and his name alone", str(mill["who"][&"person_seed"]))
	_ok("PF2", mill["who"][&"culture"] == &"fjordfolk" and Folk.of(place("windmill", "country:7", 5, 3, {"culture": "wellfolk"}))[0]["who"][&"culture"] == &"wellfolk", "he is of the land's people")

	var silent: Array = []
	for kind: String in PoiBody.rows():
		var r: Dictionary = d["kinds"].get(kind, {})
		var e: Dictionary = r.get("empty", {})
		var lives := not (r.get("live", []) as Array).is_empty()
		if not lives and (String(e.get("why", "")) == "" or String(e.get("trace", "")) == "") and (PoiBody.row(kind).get("people", []) as Array).is_empty():
			silent.append(kind)
	_ok("PF3", silent.is_empty(), "every body has folk, or a reason and traces", ", ".join(silent))

	var props: Dictionary = AiData.load_doc("voxel_props")
	var src := FileAccess.get_file_as_string("res://ai/resident_poses.gd")
	var odd: Array = []
	for c: String in d["callings"]:
		var end := 0.0
		for r: Array in d["callings"][c]["day"]:
			if float(r[0]) < end or float(r[1]) <= float(r[0]):
				odd.append("%s: hours %s" % [c, r])
			end = float(r[1])
			if not src.contains('&"%s"' % r[3]) and StringName(String(r[3])) not in StandIns.ON_THE_GROUND + [StandIns.LIES]:
				odd.append("%s: no pose %s" % [c, r[3]])
			if String(r[4]) != "" and not JSON.stringify(props).contains('"%s"' % r[4]):
				odd.append("%s: no prop %s" % [c, r[4]])
		if String(d["callings"][c].get("home", "")) == "":
			odd.append(c + ": nobody knows where he sleeps")
	_ok("PF4", PoiBodyStand.TALK_M == ResidentTalk.TALK_REACH_M, "one speaks to them from as far as in town")
	for k: String in d["kinds"]:
		for w: String in d["kinds"][k].get("live", []):
			if not d["callings"].has(w):
				odd.append("%s: %s is no calling" % [k, w])
		for w: Array in d["kinds"][k].get("come", []):
			if not d["callings"].has(w[0]):
				odd.append("%s: %s is no calling" % [k, w[0]])
	_ok("PF4", odd.is_empty(), "words the game has", "; ".join(odd))
	var twice := 0
	for kind: String in d["kinds"]:
		for q in 96:
			var at := {}
			for p: Dictionary in Folk.of(place(kind, "country:9", 5, q % 7)):
				var s := String(Folk.at_hour(p, float(q) * 0.25)["spot"])
				twice += int(s != "" and at.has(s))
				at[s] = true
	_ok("PF4", twice == 0, "never two at one spot", str(twice))

	var days := 0
	var most := 0
	for day in 200:
		var n := Folk.of(place("wayshrine", "country:3", 5, day)).size()
		days += int(n > 0)
		most = maxi(most, n)
	_ok("PF5", days > 80 and days < 160 and most == 1, "a pilgrim on some days", "%d of 200, at most %d" % [days, most])
	var apart := 0
	for day in 60:
		apart += int(Folk.of(place("hot_spring", "country:3", 5, day)).size() == 1)
	_ok("PF5", apart == 0, "the two carters come together")

	var gone := place("windmill", "country:7", 5, 3, {"folk": {"miller": {"gone": "dead"}}})
	var left := Folk.of(gone).filter(func(p: Dictionary) -> bool: return p["slot"] == "miller")
	gone["day"] = 90
	var later := Folk.of(gone).filter(func(p: Dictionary) -> bool: return p["slot"] == "miller")
	_ok("PF6", left.is_empty() and later.is_empty(), "the dead miller stays dead")
	_ok("PF6", base.any(func(p: Dictionary) -> bool: return p["slot"] == "miller"), "the check bites: without that memory he is there")

	var out := Folk.at_hour(mill, 9.0)
	var storm := Folk.at_hour(mill, 9.0, {"acts": true, "storm": true, "state": "storm"})
	var wet := Folk.at_hour(mill, 9.0, {"acts": true, "wet": 1, "falls": "rain", "state": "rain"})
	_ok("PF7", out["spot"] != "" and storm["spot"] == "" and storm["where"] != "" and wet["spot"] == out["spot"], "a storm drives him in, rain does not", str(storm["where"]))
	_ok("PF7", Folk.at_hour(mill, 2.0)["spot"] == "" and Folk.at_hour(mill, 2.0)["where"] != "", "at night he is asleep somewhere", str(Folk.at_hour(mill, 2.0)["where"]))
	_ok("PF7", Folk.of(place("windmill", "country:7", 5, 3, {"state": "ruined"})).is_empty(), "nobody lives in a ruin")
	_ok("PF7", Folk.at_hour(mill, 6.0, {}, ["person:miller"])["spot"] == "person:miller", "a body without a work spot has him where he is known")
	_ways()
	print("test_place_folk: %d/%d passed" % [_n - _bad, _n])
	quit(1 if _bad > 0 else 0)


## The spots of its people with nothing under them.
static func _in_the_air(m: Dictionary) -> Array:
	var c: PoiCanvas = m["canvas"]
	var land: PackedInt32Array = m["land"]
	var out: Array = []
	for h: Dictionary in m["hooks"]:
		var p: Vector3 = h["pos"]
		if not String(h["kind"]).get_slice(":", 0) in ["person", "work", "watch"]:
			continue
		var i := clampi(c.vi(p.x), 0, c.sx - 1)
		var k := clampi(c.vk(p.z), 0, c.sz - 1)
		var y := c.gy + roundi(p.y * PoiCanvas.INV)
		if y > (land[i + k * c.sx] if not land.is_empty() else c.gy) and c.vol.get_voxel(i, y - 1, k) == 0:
			out.append("%s %.2f" % [h["kind"], p.y])
	return out


## The place under a hook where the player's feet are: the first solid thing below it, the canvas with its land laid (after Ways.new).
static func _on_ground(m: Dictionary, p: Vector3) -> Vector3:
	var c: PoiCanvas = m["canvas"]
	var y := c.gy + roundi(p.y * PoiCanvas.INV)
	while y > 1 and c.vol.get_voxel(c.vi(p.x), y - 1, c.vk(p.z)) == 0:
		y -= 1
	return Vector3(p.x, float(y - c.gy) / PoiCanvas.INV, p.z)


func _ways() -> void:
	const Ways := preload("res://world/pois/bodies/place_ways.gd")
	var bites := 0
	for kind: String in Folk.doc()["kinds"]:
		var need := {}
		var over: Array = []                               # [his spot behind a counter, the spot before it]
		for w: Variant in (Folk.doc()["kinds"][kind].get("live", []) as Array) + (Folk.doc()["kinds"][kind].get("come", []) as Array):
			var c: Dictionary = Folk.doc()["callings"][w[0] if w is Array else w]
			if bool(c.get("posted", false)):
				var one := {}
				for r: Array in c["day"]:
					one[r[2]] = true
				_ok("PF8", one.size() == 1, "%s: who is posted has one spot and never walks" % kind)
				if c.has("talks_over"):
					over = [one.keys()[0], c["talks_over"]]
				continue
			for r: Array in c["day"]:
				need[r[2]] = true
				for q: Array in (c.get("rounds", {}) as Dictionary).get(r[2], []):
					need[q[0]] = true
		if (need.is_empty() and over.is_empty()) or not PoiBody.has_body(kind):
			continue
		for i in 3:
			var spec := PoiBody.spec_of(kind, 11 + i * 101, ["temperate_meadow", "taiga", "desert_dunes"][i], ["hearthfolk", "fjordfolk", "wellfolk"][i], {"keep_canvas": true})
			if i == 2:
				spec["relief"] = PoiBody.relief(kind, Vector2.ZERO, 0.0, 0.0, func(x: float, _z: float) -> float: return minf(0.0, (x - PoiBody.half_of(kind).x) * 0.1))
			var m := PoiBody.make(spec, false)
			var at := {}
			var float0 := _in_the_air(m)
			Ways.settle(m["canvas"], m["land"], m["hooks"])
			var float1 := _in_the_air(m)
			if i == 2:
				_ok("PF9", float1.is_empty(), "%s: on falling ground its people stand on what is there" % kind, ", ".join(float1))
				bites += int(not float0.is_empty())
			var spot := {}
			for h: Dictionary in m["hooks"]:
				spot[h["kind"]] = h["pos"]
				if need.has(h["kind"]) or h["kind"] == "inside":
					at[h["kind"]] = h["pos"]
			var lacks: Array = need.keys().filter(func(s: String) -> bool: return not at.has(s))
			var t0 := Time.get_ticks_usec()
			var ways := Ways.new(kind, m["canvas"], m["land"])
			at["front"] = ways.front
			if not over.is_empty():
				var before := _on_ground(m, spot[over[1]])           # what lies on the counter is a hand's height; who comes to it stands on the land
				var gap: Vector3 = spot[over[0]] - before
				_ok("PF8", ways.way(ways.front, before).size() > 1 and gap.length() <= PoiBodyStand.TALK_M,
					"%s %d: he is spoken to over his counter" % [kind, i], "%.1f m; %s" % [gap.length(), ways.nav.find_path(ways.front * 8.0 + ways._off, before * 8.0 + ways._off)["why"]])
			if need.is_empty():
				continue
			var ms := float(Time.get_ticks_usec() - t0) / 1000.0
			var none: Array = []
			for a: String in at:
				for b: String in at:
					if a != b and ways.way(at[a], at[b]).size() < 2:
						none.append("%s to %s (%s)" % [a, b, ways.nav.find_path((at[a] as Vector3) * 8.0 + ways._off, (at[b] as Vector3) * 8.0 + ways._off)["why"]])
			_ok("PF8", none.is_empty(), "%s %d: on foot between its %d spots" % [kind, i, at.size()], "%.0f ms; without: %s; no way: %s" % [ms, ", ".join(lacks), ", ".join(none.slice(0, 4))])
			if kind == "windmill" and i == 0:
				var c2: PoiCanvas = m["canvas"]
				for q in 24:
					for y in 20:
						for w: Vector2i in [Vector2i(q - 12, -12), Vector2i(q - 12, 12), Vector2i(-12, q - 12), Vector2i(12, q - 12)]:
							c2.vol.set_voxel(c2.vi((at["watch"] as Vector3).x) + w.x, c2.gy + y, c2.vk((at["watch"] as Vector3).z) + w.y, 1)
				_ok("PF8", Ways.new(kind, c2, m["land"]).way(at["front"], at["watch"]).is_empty(), "the check bites: walled in, there is no way")
	_ok("PF9", bites > 0, "the check bites: as they were written some stood in the air", "%d kinds" % bites)
