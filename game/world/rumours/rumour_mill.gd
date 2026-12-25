class_name RumourMill
extends RefCounted
## Cloud U part 4 (docs/cloud/u/RUMOURS.md): who says what about which place, pure. Reads data/surfacing/rumours.json.
##
## A subject is a real thing near the town: {id, topic, level 0..3, name, pos: Vector3, road: road id or "",
## source: place | nest | ground | villain | heard}. A teller {kind, id, pos, name} picks one subject within reach that
## the slot has not heard of (weights: the teller's topics, heard_bonus on what travellers saw), draws its honesty
## from the teller table (true / exaggerated / false; `accurate` topics use accurate_odds), turns that into a claim
## {topic, level} and says it in the teller's voice with the way there. On arrival, outcome() compares the claim with
## what is there then: same topic at or under the real level -> true; same topic above it -> exaggerated; another
## topic or nothing there now -> false.
##
## Regulation (VISION 2.1): may_tell() holds a slot's open rumours about mean_open (a chance that falls to 0 at
## cap_open). Randomness: RealmRng STREAM_TRV_NEWS keyed by the world seed, the teller and the day only.

const DATA_REL := "surfacing/rumours.json"
const STREAM := RealmRng.STREAM_TRV_NEWS
const HONESTY: Array[String] = ["true", "exaggerated", "false"]

var data: Dictionary = {}
var reg: Dictionary = {}
## Planted faults for the model test: "liar_guard" makes every teller use plain odds (a guard no surer about outlaws),
## "no_regulate" lets may_tell always tell, "nondeterministic" mixes the call count into the draws.
var fault := ""
var _calls := 0


func _init(p_data: Dictionary = {}) -> void:
	var zzt := Time.get_ticks_usec()
	data = p_data if not p_data.is_empty() else load_data()
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd _init:30")
	reg = data.get("regulation", {})


static func load_data() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d: Variant = DataRoot.load_json(DATA_REL)
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd load_data:35")
	return d if d is Dictionary else {}


func teller_row(kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t: Dictionary = data.get("tellers", {})
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd teller_row:40")
	return t.get(kind, t.get("townsfolk", {}))


func teller_kind_of_role(role: String, age: String) -> String:
	var zzt := Time.get_ticks_usec()
	var m: Dictionary = data.get("resident_roles", {})
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd teller_kind_of_role:45")
	if age == "child":
		return String(m.get("child", "child"))
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd teller_kind_of_role:47")
	return String(m.get(role, m.get("", "townsfolk")))


static func hash_id(s: String) -> int:
	var zzt := Time.get_ticks_usec()
	return RealmRng.hash_string(s) & 0x7FFFFFFF


# ------------------------------------------------------------------ regulation

## True when a teller tells this slot something new now. open: the slot's open rumours.
func may_tell(seed: int, teller_id: String, day: int, n: int, open: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if fault == "no_regulate":
		return true
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd may_tell:60")
	var mean := int(reg.get("mean_open", 4))
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd may_tell:61")
	var cap := int(reg.get("cap_open", 8))
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd may_tell:62")
	if open < mean:
		return true
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd may_tell:64")
	if open >= cap:
		return false
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd may_tell:66")
	var p := float(cap - open) / float(cap - mean + 1)
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd may_tell:67")
	return RealmRng.draw_chance(seed, hash_id(teller_id), STREAM, day * 64 + 32 + n, 0, p)


func per_day(kind: String) -> int:
	var zzt := Time.get_ticks_usec()
	return int(teller_row(kind).get("per_day", 1))


# ------------------------------------------------------------------ picking

## How far off a thing may lie that this teller still speaks of (m). With the country open those who travel know of places a mile
## and more away; a child knows what lies round the houses.
func reach_of(kind: String, country: bool) -> float:
	var zzt := Time.get_ticks_usec()
	var near := float(reg.get("teller_reach_m", 320.0))
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd reach_of:80")
	if not country or fault == "short_reach":
		return near
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd reach_of:82")
	var far: Dictionary = reg.get("country_reach_m", {})
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd reach_of:83")
	return maxf(near, float(far.get(kind, far.get("", near))))


## The subject this teller talks about, {} when none fits. known: subject id -> rid the slot already holds.
func pick_subject(seed: int, teller: Dictionary, subjects: Array, known: Dictionary, day: int, n: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var row := teller_row(String(teller.get("kind", "")))
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd pick_subject:89")
	var topics: Dictionary = row.get("topics", {})
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd pick_subject:90")
	var reach := reach_of(String(teller.get("kind", "")), bool(teller.get("country", false)))
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd pick_subject:91")
	var tp: Vector3 = teller.get("pos", Vector3.ZERO)
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd pick_subject:92")
	var cands: Array = []
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd pick_subject:93")
	var weights: Array = []
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd pick_subject:94")
	for sv: Variant in subjects:
		var sb: Dictionary = sv
		if known.has(String(sb["id"])) or int(sb.get("level", 0)) <= 0:
			continue
		var w := float(topics.get(String(sb["topic"]), 0.0))
		if w <= 0.0:
			continue
		var p: Vector3 = sb["pos"]
		var d := Vector2(p.x - tp.x, p.z - tp.z).length()
		if d > reach:
			continue
		if String(sb.get("source", "")) == "heard":
			w *= float(row.get("heard_bonus", 1.0))
		w *= 1.0 + (reach - d) / reach      # nearer things are talked of more
		cands.append(sb)
		weights.append(w)
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd pick_subject:110")
	if cands.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd pick_subject:112")
	var i := RealmRng.pick_weighted(weights, seed, hash_id(String(teller.get("id", ""))), STREAM, day * 64 + n, _noise())
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd pick_subject:113")
	return cands[i] if i >= 0 and i < cands.size() else {}


## How true this teller is about this subject: true | exaggerated | false.
func honesty(seed: int, teller: Dictionary, subject: Dictionary, day: int) -> String:
	var zzt := Time.get_ticks_usec()
	var row := teller_row(String(teller.get("kind", "")))
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd honesty:119")
	var odds: Array = row.get("odds", [0.6, 0.3, 0.1])
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd honesty:120")
	if fault != "liar_guard" and String(subject.get("topic", "")) in (row.get("accurate", []) as Array):
		odds = row.get("accurate_odds", odds)
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd honesty:122")
	var i := RealmRng.pick_weighted(odds, seed, hash_id(String(teller.get("id", ""))), STREAM, day * 64 + 48 + (hash_id(String(subject.get("id", ""))) & 15), _noise())
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd honesty:123")
	return HONESTY[clampi(i, 0, 2)]


## The claim {topic, level, intended}: what the teller says is there.
func claim_of(seed: int, teller: Dictionary, subject: Dictionary, hon: String, day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var row := teller_row(String(teller.get("kind", "")))
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd claim_of:129")
	var topic := String(subject["topic"])
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd claim_of:130")
	var level := clampi(int(subject.get("level", 1)), 1, 3)
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd claim_of:131")
	match hon:
		"exaggerated":
			var up := mini(3, level + int(row.get("exaggerate_by", 1)))
			if up == level:
				return {"topic": topic, "level": level, "intended": "true"}
			return {"topic": topic, "level": up, "intended": "exaggerated"}
		"false":
			var pool: Array = []
			for t: Variant in row.get("false_topics", ["haunt"]):
				if String(t) != topic and (data.get("claims", {}) as Dictionary).has(String(t)):
					pool.append(String(t))
			if pool.is_empty():
				return {"topic": topic, "level": level, "intended": "true"}
			var tid := hash_id(String(teller.get("id", "")))
			var ft := String(RealmRng.pick_from(pool, seed, tid, STREAM, day * 64 + 56, _noise()))
			var fl := RealmRng.draw_int_range(seed, tid, STREAM, day * 64 + 57, _noise(), 1, 2)
			return {"topic": ft, "level": fl, "intended": "false"}
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd claim_of:148")
	return {"topic": topic, "level": level, "intended": "true"}


## What a claim turns out to be against what is there (truth_topic at truth_level 0..3).
static func outcome(claim_topic: String, claim_level: int, truth_topic: String, truth_level: int) -> String:
	var zzt := Time.get_ticks_usec()
	if claim_topic != truth_topic or truth_level <= 0:
		return "false"
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd outcome:155")
	return "true" if claim_level <= truth_level else "exaggerated"


func _noise() -> int:
	var zzt := Time.get_ticks_usec()
	if fault == "nondeterministic":
		_calls += 1
		return _calls
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd _noise:162")
	return 0


# ------------------------------------------------------------------ words

static func fill(tpl: String, vars: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var s := tpl
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd fill:169")
	for k: Variant in vars.keys():
		s = s.replace("{" + String(k) + "}", str(vars[k]))
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd fill:171")
	return s


static func cap(s: String) -> String:
	var zzt := Time.get_ticks_usec()
	return s.substr(0, 1).to_upper() + s.substr(1) if s != "" else s


func claim_text(topic: String, level: int, name: String) -> String:
	var zzt := Time.get_ticks_usec()
	var c: Dictionary = (data.get("claims", {}) as Dictionary).get(topic, {})
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd claim_text:180")
	return fill(String(c.get(str(clampi(level, 1, 3)), "{name}")), {"name": name, "Name": cap(name)})


func truth_text(topic: String, level: int, name: String) -> String:
	var zzt := Time.get_ticks_usec()
	var c: Dictionary = ((data.get("claims", {}) as Dictionary).get(topic, {}) as Dictionary).get("truth", {})
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd truth_text:185")
	return fill(String(c.get(str(clampi(level, 0, 3)), "{name}")), {"name": name, "Name": cap(name)})


## The way there from the teller, in words: distance band, bearing, the road it lies along.
## `at` (the open country): {road_words, town}: the road's own words out there, and the town it lies by when that is not the
## teller's own.
func way_text(from: Vector3, to: Vector3, road_id: String, at := {}) -> String:
	var zzt := Time.get_ticks_usec()
	var w: Dictionary = data.get("way", {})
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd way_text:193")
	var d := Vector2(to.x - from.x, to.z - from.z)
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd way_text:194")
	var dist := d.length()
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd way_text:195")
	var band := "near" if dist < float(w.get("near_m", 90.0)) else ("mid" if dist < float(w.get("far_m", 170.0)) else "far")
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd way_text:196")
	for row: Array in w.get("miles", []):              # past a good walk: in miles
		if dist >= float(row[0]):
			band = String(row[1])
	# Bearing: north is -z (the valley's quarry road runs north to negative z), east is +x.
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd way_text:200")
	var ang := fposmod(atan2(d.x, -d.y), TAU)
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd way_text:201")
	var dirs: Array = w.get("dir", ["north"])
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd way_text:202")
	var dir := String(dirs[int(round(ang / (TAU / dirs.size()))) % dirs.size()])
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd way_text:203")
	var vars := {"dist": String((w.get("dist", {}) as Dictionary).get(band, "")), "dir": dir}
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd way_text:204")
	vars["town"] = String(at.get("town", ""))
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd way_text:205")
	var by := fill(String(w.get("by", "")), vars) if vars["town"] != "" else ""
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd way_text:206")
	if road_id != "":
		vars["road"] = String((w.get("roads", {}) as Dictionary).get(road_id, at.get("road_words", w.get("road_word", "the road"))))
		return fill(String(w.get("along", "{dist} {dir} along {road}")), vars) + by
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd way_text:209")
	return fill(String(w.get("off", "{dist} {dir}")), vars) + by


## The road's words and the town the subject lies by, "" when it is the teller's own town or none is near.
static func where_of(teller: Dictionary, sb: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd where_of:215")
	if String(sb.get("road_words", "")) != "":
		out["road_words"] = String(sb["road_words"])
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd where_of:217")
	if String(sb.get("town", "")) != "" and String(sb["town"]) != String(teller.get("town", "")) and not String(out.get("road_words", "")).contains(String(sb["town"])):
		out["town"] = String(sb["town"])
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd where_of:219")
	return out


func voice_line(kind: String, claim: String, way: String, seed: int, teller_id: String, day: int) -> String:
	var zzt := Time.get_ticks_usec()
	var lines: Array = teller_row(kind).get("voice", ["{Claim}. {Way}."])
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd voice_line:224")
	var l := String(RealmRng.pick_from(lines, seed, hash_id(teller_id), STREAM, day * 64 + 60, _noise()))
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd voice_line:225")
	return fill(l, {"claim": claim, "Claim": cap(claim), "way": way, "Way": cap(way)})


func mark_words(kind: String, claim: String) -> String:
	var zzt := Time.get_ticks_usec()
	return fill(String(teller_row(kind).get("mark", "they say {claim}")), {"claim": claim})


func danger_weight(topic: String) -> float:
	var zzt := Time.get_ticks_usec()
	return float(((data.get("danger", {}) as Dictionary).get("topics", {}) as Dictionary).get(topic, 0.0))


## Everything a teller says now (pure): {} when there is nothing to tell, else {subject, honesty, claim_topic,
## claim_level, intended, text (the claim), way, line (spoken), mark (map words)}.
func compose(seed: int, teller: Dictionary, subjects: Array, known: Dictionary, day: int, n: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sb := pick_subject(seed, teller, subjects, known, day, n)
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd compose:240")
	if sb.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd compose:242")
	var kind := String(teller.get("kind", "townsfolk"))
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd compose:243")
	var hon := honesty(seed, teller, sb, day)
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd compose:244")
	var c := claim_of(seed, teller, sb, hon, day)
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd compose:245")
	var name := String(sb.get("name", ""))
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd compose:246")
	var text := claim_text(String(c["topic"]), int(c["level"]), name)
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd compose:247")
	var way := way_text(teller.get("pos", Vector3.ZERO), sb["pos"], String(sb.get("road", "")), where_of(teller, sb))
	zzt = LoadTrace.zz(zzt, "rumour_mill.gd compose:248")
	return {"subject": sb, "honesty": hon, "claim_topic": String(c["topic"]), "claim_level": int(c["level"]), "intended": String(c["intended"]),
		"text": text, "way": way, "line": voice_line(kind, text, way, seed, String(teller.get("id", "")), day), "mark": mark_words(kind, text)}
