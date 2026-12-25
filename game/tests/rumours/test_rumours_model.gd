extends SceneTree
## Cloud U parts 4/5: RumourMill, RumourBook and MapKnowledge as pure models (no scene).
##   RM1  the teller table: a guard is right about outlaws, a hunter about beasts, a child exaggerates, an innkeeper
##        repeats what travellers saw
##   RM2  outcome on arrival: true / exaggerated / false against what is there now
##   RM3  determinism: the same seed, teller and day say the same thing; another day may not
##   RM4  regulation soak (120 days, 3 tellers a day, the player follows one rumour every other day): the open marks
##        hover about mean_open and never pass cap_open
##   RM5  decay: an unfollowed rumour fades after fade_days; closed rumours keep only resolved_keep
##   RM6  caps: per teller per day, heard_cap, the map's MARKS_MAX (open marks kept before closed ones)
##   MK1  fog: walking reveals a disc, nothing outside it; a road band reveals along the road
##   MK2  danger as last heard fades by half every 3 days and is pruned below the floor
##   MK3  filters: road classes, mark states and kinds, danger off, notes and pins
##   MK4  save round trip through JSON text (map and book): the same state hash
##   MK5  a corrupt save is refused whole and the slot keeps what it had
##   PF1..PF6 planted faults: each turns its check red (liar guard, no regulation, nondeterministic draws, no danger
##        fading, no mark cap, fog off)
##
## Run: godot --headless --path game --script res://tests/rumours/test_rumours_model.gd

var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("RUMOURS MODEL: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## A field of subjects round the town: every topic, levels 1..3, at many bearings.
static func _subjects(n: int) -> Array:
	var topics := ["bandits", "beasts", "haunt", "ruin", "shrine", "wonder", "work", "game", "battle", "grave", "dweller", "cave"]
	var out: Array = []
	for i in n:
		var a := float(i) * 2.39996
		var r := 60.0 + float(i * 37 % 160)
		out.append({"id": "s%d" % i, "topic": topics[i % topics.size()], "level": 1 + i % 3, "name": "the place %d" % i,
			"pos": Vector3(cos(a) * r, 0.0, sin(a) * r), "road": "north_quarry_road" if i % 2 == 0 else "", "source": "place"})
	return out


## Shares of true / exaggerated / false a teller kind says about one topic, over many tellers and days.
func _shares(mill: RumourMill, kind: String, topic: String) -> Dictionary:
	var c := {"true": 0, "exaggerated": 0, "false": 0}
	var n := 0
	for t in 40:
		for d in 10:
			var sb := {"id": "x%d" % d, "topic": topic, "level": 1, "name": "x", "pos": Vector3.ZERO}
			var h := mill.honesty(11, {"kind": kind, "id": "%s_%d" % [kind, t]}, sb, d)
			var cl := mill.claim_of(11, {"kind": kind, "id": "%s_%d" % [kind, t]}, sb, h, d)
			c[String(cl["intended"])] = int(c[String(cl["intended"])]) + 1
			n += 1
	return {"true": float(c["true"]) / n, "exaggerated": float(c["exaggerated"]) / n, "false": float(c["false"]) / n}


func _table_ok(mill: RumourMill) -> Dictionary:
	var guard := _shares(mill, "guard", "bandits")
	var hunter := _shares(mill, "hunter", "beasts")
	var child := _shares(mill, "child", "haunt")
	var inn := _shares(mill, "innkeeper", "haunt")
	var ok: bool = float(guard["true"]) >= 0.85 and float(hunter["true"]) >= 0.85 and float(child["exaggerated"]) >= 0.5 \
		and float(child["true"]) <= 0.25 and float(inn["true"]) < float(guard["true"])
	return {"ok": ok, "detail": "guard/bandits %s hunter/beasts %s child/haunt %s innkeeper %s" % [str(guard), str(hunter), str(child), str(inn)]}


## The innkeeper picks what travellers saw over a place at the same distance.
func _repeats_travellers(mill: RumourMill) -> float:
	var heard := 0
	for t in 60:
		var subs := [{"id": "p", "topic": "haunt", "level": 1, "name": "p", "pos": Vector3(100, 0, 0), "source": "place"},
			{"id": "h", "topic": "seen", "level": 2, "name": "h", "pos": Vector3(-100, 0, 0), "source": "heard"}]
		var sb := mill.pick_subject(11, {"kind": "innkeeper", "id": "inn%d" % t, "pos": Vector3.ZERO}, subs, {}, t, 0)
		if String(sb.get("id", "")) == "h":
			heard += 1
	return float(heard) / 60.0


func _deterministic(mill: RumourMill) -> bool:
	var subs := _subjects(30)
	var t := {"kind": "townsfolk", "id": "baker", "pos": Vector3.ZERO}
	var same := true
	for d in 8:
		same = same and mill.compose(11, t, subs, {}, d, 0).hash() == mill.compose(11, t, subs, {}, d, 0).hash()
	return same


## 120 days: three tellers a day; the player follows the oldest open rumour every other day.
func _soak(mill: RumourMill) -> Dictionary:
	var book := RumourBook.new()
	var subs := _subjects(60)
	var reg := mill.reg
	var lo := 99
	var hi := 0
	var sum := 0
	for d in range(0, 120):
		book.fade(0, d, int(reg["fade_days"]), int(reg["resolved_keep"]))
		for k: String in ["innkeeper", "guard", "child"]:
			for n in 3:
				var tid: String = "t_" + k
				var told := book.told_today(0, tid, d)
				if told >= mill.per_day(k) or not mill.may_tell(11, tid, d, told, book.open_count(0)):
					continue
				var c := mill.compose(11, {"kind": k, "id": tid, "pos": Vector3.ZERO}, subs, book.known_subjects(0), d, told)
				if c.is_empty():
					continue
				book.add(0, {"subject": String(c["subject"]["id"]), "claim_topic": c["claim_topic"], "claim_level": c["claim_level"], "teller_id": tid, "day": d, "pos": [0, 0]}, d, 64)
		if d % 2 == 0:
			var open := book.open_rumours(0)
			if not open.is_empty():
				book.resolve(0, String(open[0]["rid"]), "true", d, int(reg["resolved_keep"]))
		var o := book.open_count(0)
		if d >= 10:
			lo = mini(lo, o)
			hi = maxi(hi, o)
			sum += o
	return {"lo": lo, "hi": hi, "mean": float(sum) / 110.0, "closed": book.slot(0)["rumours"].size() - book.open_count(0)}


func _danger_fades(mk: MapKnowledge) -> bool:
	mk.danger(0, Vector3(10, 0, 10), 1.0, 0, "outlaws")
	var half := mk.danger_now(1.0, 0, MapKnowledge.DANGER_HALF_LIFE_TICKS)
	var snap_a := mk.snapshot(0, {"tick": 2 * 1440})
	var gone := mk.prune(0, 12 * 1440)
	return absf(half - 0.5) < 0.01 and (snap_a["dangers"] as Array).size() == 1 and float(snap_a["dangers"][0]["level"]) < 0.7 and gone == 1


func _mark_cap(mk: MapKnowledge) -> bool:
	for i in MapKnowledge.MARKS_MAX + 10:
		mk.mark(0, {"id": "m%03d" % i, "kind": "rumour", "pos": Vector3(i, 0, 0), "words": "w", "tick": i, "state": "true" if i < 20 else "rumoured"})
	var marks: Dictionary = mk.slot(0)["marks"]
	return marks.size() == MapKnowledge.MARKS_MAX and not marks.has("m000") and marks.has("m057") and mk.open_marks(0) == MapKnowledge.MARKS_MAX + 10 - 20


func _fog_ok(mk: MapKnowledge) -> bool:
	var n := mk.reveal(0, Vector3(0, 0, 0), 36.0)
	var expect := PI * 36.0 * 36.0 / (MapKnowledge.CELL_M * MapKnowledge.CELL_M)
	return absf(float(n) - expect) / expect < 0.35 and mk.is_revealed(0, 0.0, 0.0) and not mk.is_revealed(0, 100.0, 0.0) \
		and mk.reveal(0, Vector3(0, 0, 0), 36.0) == 0 and mk.revealed_cells(0) == n


func _country_line(mill: RumourMill) -> String:
	var far := {"id": "far", "topic": "wonder", "level": 1, "name": "the giant tree", "pos": Vector3(1200, 0, -1200), "road": "road_3", "road_words": "the road to Halafell", "town": "Osundor", "source": "place"}
	var c := mill.compose(11, {"kind": "pedlar", "id": "t", "pos": Vector3.ZERO, "country": true, "town": "Belorgard"}, [far], {}, 3, 0)
	return String(c.get("line", ""))


func _country_ok(mill: RumourMill) -> bool:
	var l := _country_line(mill)
	var far := {"id": "far", "topic": "wonder", "level": 1, "name": "the giant tree", "pos": Vector3(1200, 0, -1200), "road": "", "source": "place"}
	return l.contains("A good mile north-east along the road to Halafell") and l.contains(", by Osundor") \
		and mill.compose(11, {"kind": "child", "id": "t", "pos": Vector3.ZERO, "country": true}, [far], {}, 3, 0).is_empty() \
		and mill.compose(11, {"kind": "pedlar", "id": "t", "pos": Vector3.ZERO}, [far], {}, 3, 0).is_empty()


## The kinds of place nobody can say anything of.
static func _mute_kinds(mill: RumourMill, kinds: Dictionary) -> Array:
	var out: Array = []
	var topics: Dictionary = (mill.data["topics"] as Dictionary)["template"]
	for k: String in kinds:
		var e: Dictionary = kinds[k]
		var t := String(topics.get(String(e.get("template", "")), ""))
		var c: Dictionary = (mill.data["claims"] as Dictionary).get(t, {}) if t != "" else {}
		var tellers := 0
		for tk: String in (mill.data["tellers"] as Dictionary):
			if mill.data["tellers"][tk] is Dictionary and float(((mill.data["tellers"][tk] as Dictionary).get("topics", {}) as Dictionary).get(t, 0.0)) > 0.0:
				tellers += 1
		if String(e.get("title", "")) == "" or not c.has("1") or not (c.get("truth", {}) as Dictionary).has("0") or tellers < 2:
			out.append(k)
	return out


func _run() -> void:
	var mill := RumourMill.new()
	_gate("RM0", not mill.data.is_empty() and mill.teller_row("guard").has("odds"), "rumours.json loads with its teller table")
	var t := _table_ok(mill)
	_gate("RM1", bool(t.ok), "the teller table: guard and hunter accurate on their topics, a child exaggerates", String(t.detail))
	var rep := _repeats_travellers(mill)
	_gate("RM1b", rep > 0.65, "an innkeeper repeats what travellers saw", "heard picked %.2f" % rep)
	_gate("RM1c", mill.teller_kind_of_role("tavernkeep", "adult") == "innkeeper" and mill.teller_kind_of_role("guard", "adult") == "guard"
		and mill.teller_kind_of_role("merchant", "child") == "child" and mill.teller_kind_of_role("nobody", "adult") == "townsfolk", "residents' roles map to teller kinds")

	_gate("RM2", RumourMill.outcome("bandits", 2, "bandits", 2) == "true" and RumourMill.outcome("bandits", 1, "bandits", 3) == "true"
		and RumourMill.outcome("bandits", 3, "bandits", 2) == "exaggerated" and RumourMill.outcome("haunt", 1, "work", 2) == "false"
		and RumourMill.outcome("bandits", 2, "bandits", 0) == "false", "outcome: true / exaggerated / false")

	var subs := _subjects(30)
	var a := mill.compose(11, {"kind": "townsfolk", "id": "baker", "pos": Vector3.ZERO}, subs, {}, 3, 0)
	var differ := false
	for d in 10:
		differ = differ or mill.compose(11, {"kind": "townsfolk", "id": "baker", "pos": Vector3.ZERO}, subs, {}, d, 0).hash() != a.hash()
	_gate("RM3", _deterministic(mill) and differ and String(a.get("line", "")) != "" and String(a.get("way", "")) != "",
		"the same teller and day say the same; other days differ", String(a.get("line", "")))
	_gate("RM3b", String(a.get("mark", "")).begins_with("they say"), "the map mark is in the teller's words", String(a.get("mark", "")))

	var soak := _soak(mill)
	var reg := mill.reg
	_gate("RM4", int(soak.hi) <= int(reg["cap_open"]) and float(soak.mean) >= float(reg["mean_open"]) - 1.5 and float(soak.mean) <= float(reg["cap_open"]),
		"regulation soak: open rumours about mean_open, never past cap_open", str(soak))

	var bk := RumourBook.new()
	bk.add(0, {"subject": "a", "teller_id": "t", "day": 0, "pos": [0, 0]}, 0, 64)
	var faded_early := bk.fade(0, int(reg["fade_days"]) - 1, int(reg["fade_days"]), 24)
	var faded := bk.fade(0, int(reg["fade_days"]), int(reg["fade_days"]), 24)
	_gate("RM5", faded_early.is_empty() and faded.size() == 1 and String(bk.rumour(0, "r1")["state"]) == "faded" and not bk.known_subjects(0).has("a"),
		"an unfollowed rumour fades after fade_days (and may be told again)")
	_gate("RM5b", int(soak.closed) <= int(reg["resolved_keep"]), "closed rumours keep only resolved_keep", "closed %d" % int(soak.closed))

	var bc := RumourBook.new()
	for i in 3:
		bc.add(0, {"subject": "s%d" % i, "teller_id": "inn", "day": 5, "pos": [0, 0]}, 5, 64)
	for i in 30:
		bc.hear(0, {"id": "e%d" % i, "pos": [0, 0], "day": 1}, int(reg["heard_cap"]))
	var mk_cap := MapKnowledge.new()
	_gate("RM6", bc.told_today(0, "inn", 5) == 3 and bc.told_today(0, "inn", 6) == 0 and mill.per_day("innkeeper") == 3
		and (bc.slot(0)["heard"] as Array).size() == int(reg["heard_cap"]) and _mark_cap(mk_cap), "caps: per teller per day, heard_cap, MARKS_MAX keeps open marks")

	var mk := MapKnowledge.new()
	_gate("MK1", _fog_ok(mk), "fog: walking reveals a disc and nothing outside it", "cells %d" % mk.revealed_cells(0))
	var line := mk.reveal_line(0, PackedVector2Array([Vector2(0, -200), Vector2(0, -400)]), 20.0)
	_gate("MK1b", line > 20 and mk.is_revealed(0, 0.0, -300.0) and not mk.is_revealed(0, 80.0, -300.0), "a road band reveals along the road", "cells %d" % line)
	var md := MapKnowledge.new()
	_gate("MK2", _danger_fades(md), "danger as last heard halves in 3 days and is pruned below the floor")

	var mf := MapKnowledge.new()
	mf.know_road(0, "north_quarry_road", "arterial", "walked", 1)
	mf.know_road(0, "deepwood_glade_trail", "trail", "told", 1)
	_gate("MK3a", not mf.know_road(0, "north_quarry_road", "arterial", "told", 2) and mf.know_road(0, "deepwood_glade_trail", "trail", "walked", 3),
		"roads: walked beats told, told never downgrades walked")
	mf.mark(0, {"id": "r1", "kind": "rumour", "pos": Vector3(5, 0, 5), "words": "they say the mill is haunted"})
	mf.mark(0, {"id": "sign:a", "kind": "sign", "pos": Vector3(9, 0, 9), "words": "the signpost names the mill", "state": "known"})
	mf.confirm(0, "r1", "false", "The mill: not as told", 10)
	mf.note(0, Vector3(1, 0, 1), "good water here")
	var pid := mf.pin(0, Vector3(2, 0, 2), "camp")
	mf.danger(0, Vector3(50, 0, 50), 0.8, 0, "outlaws")
	var all := mf.snapshot(0, {"tick": 10})
	var arterial := mf.snapshot(0, {"roads": ["arterial"], "marks": ["false"], "danger": false, "notes": false, "tick": 10})
	var kinds := mf.snapshot(0, {"kinds": ["sign"], "tick": 10})
	_gate("MK3", (all["roads"] as Array).size() == 2 and (all["marks"] as Array).size() == 2 and (all["dangers"] as Array).size() == 1 and (all["notes"] as Array).size() == 1
		and (arterial["roads"] as Array).size() == 1 and (arterial["marks"] as Array).size() == 1 and String(arterial["marks"][0]["words"]) == "The mill: not as told"
		and (arterial["dangers"] as Array).is_empty() and (arterial["notes"] as Array).is_empty() and (kinds["marks"] as Array).size() == 1
		and mf.world_pins(0, 10).size() == 5 and mf.unpin(0, pid) and (mf.snapshot(0)["pins"] as Array).is_empty(), "filters: roads, mark states and kinds, danger, notes, pins")

	var text := JSON.stringify(mf.to_dict(0))
	var back := MapKnowledge.new()
	var res: Dictionary = back.from_dict(0, JSON.parse_string(text))
	var b2 := RumourBook.new()
	var bres: Dictionary = b2.from_dict(0, JSON.parse_string(JSON.stringify(bc.to_dict(0))))
	_gate("MK4", bool(res.ok) and back.state_hash(0) == mf.state_hash(0) and back.revealed_cells(0) == mf.revealed_cells(0)
		and bool(bres.ok) and b2.state_hash(0) == bc.state_hash(0), "save round trip (map and book) through JSON text", str(res) + str(bres))

	var good := back.state_hash(0)
	var corrupt: Array = []
	var d1: Dictionary = JSON.parse_string(text)
	d1["fog"] = "AAAA"
	corrupt.append(d1)
	var d2: Dictionary = JSON.parse_string(text)
	(d2["marks"] as Dictionary)["r1"]["state"] = "maybe"
	corrupt.append(d2)
	var d3: Dictionary = JSON.parse_string(text)
	d3["schema_version"] = 99
	corrupt.append(d3)
	var d4: Dictionary = JSON.parse_string(text)
	(d4["roads"] as Dictionary)["x"] = {"klass": "motorway", "how": "walked"}
	corrupt.append(d4)
	var d5: Dictionary = JSON.parse_string(text)
	d5["pins"] = [{"pos": "here"}]
	corrupt.append(d5)
	var refused := 0
	for c: Dictionary in corrupt:
		if not bool(back.from_dict(0, c).ok):
			refused += 1
	var bb := RumourBook.new()
	_gate("MK5", refused == corrupt.size() and back.state_hash(0) == good and not bool(bb.from_dict(0, {"schema_version": 1, "rumours": {"r1": {"state": "rumoured?"}}, "told": {}, "heard": []}).ok),
		"a corrupt save is refused whole; the slot keeps what it had", "refused %d/%d" % [refused, corrupt.size()])

	# ---------------------------------------------------------------- QA AUDIT_8: one view eight times, one piece of news at six places
	var told := {}
	var ride := 0
	var each := 0
	for m in range(0, 1200, 32):                    # along the back of one long hill, then over to another
		ride += 1 if ValleyRumours.new_height(told, 0, Vector3(m, 0, 0), 320.0) else 0
		each += 1 if ValleyRumours.new_height({}, 0, Vector3(m, 0, 0), 320.0) else 0
	var other := ValleyRumours.new_height(told, 0, Vector3(1200, 0, 900), 320.0)
	var again := ValleyRumours.new_height(told, 0, Vector3(40, 0, 10), 320.0)
	_gate("RV1", ride == 1 and other and not again, "the view is told once for each height", "one hill %d, another %s, the first again %s" % [ride, other, again])
	_gate("RV1p", each > 8, "planted fault: nothing remembered, it is told at every step", str(each))
	# What a place tells is its nearest town's (that nothing is told him twice is test_wild_places_data's: fresh_news).
	var towns := [{"settlement_id": 7, "pos": Vector2(500, 0)}, {"settlement_id": 9, "pos": Vector2(-500, 0)}]
	var of := func(x: float, ts: Array) -> int: return ValleyPlaces._town_of(ts, {"pos": Vector3(x, 0, 0)}, 1)
	_gate("RV2", of.call(400.0, towns) == 7 and of.call(-90.0, towns) == 9 and of.call(0.0, []) == 1, "each place tells the news of the town it lies nearest to")
	_gate("RV2p", of.call(400.0, towns.slice(1)) != 7, "planted: without that town it is another's")

	# ---------------------------------------------------------------- the open country
	_gate("RC1", _country_ok(mill), "in the open country a carter tells of a place a mile off by its road and the town it lies by; a child does not", _country_line(mill))
	var sr := RumourMill.new()
	sr.fault = "short_reach"
	_gate("RC1p", not _country_ok(sr), "planted fault: nobody speaks of what lies past the last houses")
	var place_kinds: Dictionary = DataRoot.load_json("surfacing/wild_places.json").get("places", {})
	var mute := _mute_kinds(mill, place_kinds)
	_gate("RC2", place_kinds.size() >= 88 and mute.is_empty(), "every kind of place has a name, something to be said of it, true and untrue, and two kinds of people who tell it", "%d kinds; %s" % [place_kinds.size(), str(mute)])
	var odd := place_kinds.duplicate(true)
	odd["planted"] = {"title": "the planted place", "template": "nobody_knows"}
	_gate("RC2p", _mute_kinds(mill, odd) == ["planted"], "planted fault: a kind nobody can speak of is found")

	# ---------------------------------------------------------------- planted faults
	var liar := RumourMill.new()
	liar.fault = "liar_guard"
	_gate("PF1", not bool(_table_ok(liar).ok), "planted fault: a guard on plain odds fails RM1")
	var loose := RumourMill.new()
	loose.fault = "no_regulate"
	var ls := _soak(loose)
	_gate("PF2", int(ls.hi) > int(reg["cap_open"]), "planted fault: no regulation passes cap_open (RM4 catches it)", str(ls))
	var nd := RumourMill.new()
	nd.fault = "nondeterministic"
	_gate("PF3", not _deterministic(nd), "planted fault: draws mixed with a call count fail RM3")
	var nf := MapKnowledge.new()
	nf.fault = "no_fade"
	_gate("PF4", not _danger_fades(nf), "planted fault: danger that never fades fails MK2")
	var nc := MapKnowledge.new()
	nc.fault = "no_cap"
	_gate("PF5", not _mark_cap(nc), "planted fault: no mark cap fails RM6")
	var fo := MapKnowledge.new()
	fo.fault = "fog_off"
	_gate("PF6", not _fog_ok(fo), "planted fault: fog that never lifts fails MK1")
