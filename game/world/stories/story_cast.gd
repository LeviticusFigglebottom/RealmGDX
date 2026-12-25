class_name StoryCast
extends RefCounted
## Cloud MQ: casting the great stories from the living world (docs/cloud/mq/STORIES.md, section "Casting").
##
## Pure and deterministic: reads only a snapshot (StoryEngine's snap, built by ValleyStories.snapshot from the live
## Chronicle) and returns who plays a role. A role names a rule; a rule picks a real person, realm, town or site of
## this generated history by named scores, nearest the valley's town first, ties by id. When the world has no one who
## fits (a small preset, a realm with no clergy), the role falls back to a "figure": a named townsperson of the story's
## own, drawn from data/stories/stories.json by a keyed draw, who exists only in the story (person 0, never dies in
## the Chronicle). So every line casts in every preset and any generated world.
##
## snap: {seed, day, home, home_name, realm, realm_name, settlements: {sid: row}, realms: [get_realms rows],
##        notables: [get_notables rows], sites: [get_sites rows], parties: [get_parties rows], past: {...}}
## A cast entry: {kind: "person"|"realm"|"town"|"site"|"figure", ref: int (Chronicle id or 0), name: String, rule}

## Trait indices of the Chronicle's Person.traits (chronicle/src/core_tokens.h enum Trait).
const T_BOLD := 0
const T_KIND := 1
const T_HONEST := 2
const T_GREEDY := 3
const T_PIOUS := 4
const T_AMBITIOUS := 5
const T_LOYAL := 6
const TRAIT_IDS := {"bold": 0, "kind": 1, "honest": 2, "greedy": 3, "pious": 4, "ambitious": 5, "loyal": 6}
const HOME_BONUS := 25          # a person who lives in the valley's town is preferred by this much
## Chronicle role tokens (theme::role_name) and keys of the notable row, as the binding spells them.
const FIELD_REALM_OF := "liege"  # theme-lint: ok (get_notables dictionary key)
const R_RULER := "ruler"
const R_HEIR := "heir"
const R_NOBLE := "noble"  # theme-lint: ok (Chronicle role token from get_notables)
const R_CLERIC := "priest"  # theme-lint: ok (Chronicle role token from get_notables)
const R_OFFICIAL := "official"
const R_GUARD := "guard"
const R_SOLDIER := "soldier"
const R_MERCHANT := "merchant"
const R_ARTISAN := "artisan"
const R_CRIMINAL := "criminal"
const R_SCHOLAR := "scholar"
const R_HEALER := "healer"
const R_FARMER := "farmer"
const R_HERDER := "herder"
const R_MINER := "miner"
const R_LABOURER := "laborer"
const R_ENTERTAINER := "entertainer"
const R_GRAVEDIGGER := "gravedigger"
const NOT_ADULT: Array[String] = ["child"]

## Person rules: {roles: who may play it, score: {trait: weight}, realm: "ours"|"enemy"|"any", sort: "score"|"age"}.
## Every rule's score is a weighted sum of traits (+ HOME_BONUS for a resident of the valley's town).
const PERSON_RULES := {
	"realm_ruler": {"special": "ruler"},
	"realm_heir": {"special": "heir"},
	"claimant": {"special": "claimant"},
	"trade_master": {"special": "trade_master"},
	"enemy_ruler": {"special": "enemy_ruler"},
	"enemy_captain": {"special": "enemy_captain"},
	"army_captain": {"special": "army_captain"},
	"noble": {"roles": [R_NOBLE], "score": {"ambitious": 1}},  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
	"loyal_noble": {"roles": [R_NOBLE, R_OFFICIAL], "score": {"loyal": 2, "honest": 1}},  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
	"schemer": {"roles": [R_NOBLE, R_OFFICIAL, R_MERCHANT], "score": {"ambitious": 2, "honest": -1}},
	"official": {"roles": [R_OFFICIAL, R_NOBLE], "score": {"ambitious": 1, "greedy": 1}},
	"cleric": {"roles": [R_CLERIC], "score": {"pious": 2, "kind": 1}},  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
	"zealot": {"roles": [R_CLERIC, R_HEALER, R_SCHOLAR], "score": {"pious": 2, "ambitious": 1, "honest": -1}},
	"doubter": {"roles": [R_SCHOLAR, R_CLERIC, R_HEALER], "score": {"honest": 2, "pious": -1}},
	"scholar": {"roles": [R_SCHOLAR, R_CLERIC], "score": {"honest": 1}},
	"healer": {"roles": [R_HEALER, R_CLERIC], "score": {"kind": 2}},
	"merchant": {"roles": [R_MERCHANT], "score": {"greedy": 2, "ambitious": 1}},
	"honest_merchant": {"roles": [R_MERCHANT, R_ARTISAN], "score": {"honest": 2, "kind": 1}},
	"artisan": {"roles": [R_ARTISAN], "score": {"honest": 1, "bold": 1}},
	"criminal": {"roles": [R_CRIMINAL], "score": {"bold": 1, "greedy": 1}},
	"guard_captain": {"roles": [R_GUARD, R_SOLDIER], "score": {"bold": 1, "loyal": 1}},
	"soldier": {"roles": [R_SOLDIER, R_GUARD], "score": {"loyal": 1}},
	"hard_soldier": {"roles": [R_SOLDIER, R_GUARD], "score": {"bold": 2, "kind": -1}},
	"farmer": {"roles": [R_FARMER, R_HERDER], "score": {"kind": 1}},
	"woodfolk": {"roles": [R_HERDER, R_FARMER, R_LABOURER], "score": {"bold": 1, "pious": 1}},
	"miner": {"roles": [R_MINER, R_LABOURER], "score": {"bold": 1}},
	"labourer": {"roles": [R_LABOURER, R_FARMER, R_MINER], "score": {"loyal": 1}},
	"singer": {"roles": [R_ENTERTAINER], "score": {"bold": 1}},
	"gravedigger": {"roles": [R_GRAVEDIGGER, R_LABOURER], "score": {"pious": 1}},
	"elder": {"roles": [], "sort": "age"},
}
## Place rules: what kind of thing, and which Chronicle site kinds (get_sites kind tokens) count.
const PLACE_RULES := {
	"home": {"kind": "town"},
	"realm": {"kind": "realm"},
	"enemy_realm": {"kind": "realm", "special": "enemy_realm"},
	"enemy_town": {"kind": "town", "special": "enemy_town"},
	"near_town": {"kind": "town", "special": "near_town"},
	"deep_site": {"kind": "site", "sites": ["dungeon", "burial", "ruin", "lair"]},
	"faith_site": {"kind": "site", "sites": ["shrine", "faith", "burial"]},
	"wild_site": {"kind": "site", "sites": ["landmark", "resource", "lair", "meadow"]},
	"battlefield": {"kind": "site", "sites": ["battlefield", "mass_grave", "ruin"]},
	"lair": {"kind": "site", "sites": ["lair"]},
	"grave_site": {"kind": "site", "sites": ["burial", "mass_grave", "plague_pit", "execution"]},
}


static func traits_of(n: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var t: Variant = n.get("traits", [])
	zzt = LoadTrace.zz(zzt, "story_cast.gd traits_of:100")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "story_cast.gd traits_of:101")
	if t is Array or t is PackedInt32Array or t is PackedInt64Array:
		for v: Variant in t:
			out.append(int(v))
	zzt = LoadTrace.zz(zzt, "story_cast.gd traits_of:104")
	while out.size() < 8:
		out.append(0)
	zzt = LoadTrace.zz(zzt, "story_cast.gd traits_of:106")
	return out


static func realm_row(snap: Dictionary, realm: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for r: Variant in snap.get("realms", []):
		if r is Dictionary and int((r as Dictionary).get("id", 0)) == realm:
			return r
	zzt = LoadTrace.zz(zzt, "story_cast.gd realm_row:113")
	return {}


static func notable(snap: Dictionary, pid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if pid == 0:
		return {}
	zzt = LoadTrace.zz(zzt, "story_cast.gd notable:119")
	var idx: Dictionary = snap.get("_by_id", {})
	zzt = LoadTrace.zz(zzt, "story_cast.gd notable:120")
	if not idx.is_empty():
		return idx.get(pid, {})
	zzt = LoadTrace.zz(zzt, "story_cast.gd notable:122")
	for n: Variant in snap.get("notables", []):
		if n is Dictionary and int((n as Dictionary).get("id", 0)) == pid:
			return n
	zzt = LoadTrace.zz(zzt, "story_cast.gd notable:125")
	return {}


## Builds the id index once per snapshot (the notables list can be long).
static func index(snap: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if snap.has("_by_id"):
		return
	zzt = LoadTrace.zz(zzt, "story_cast.gd index:132")
	var idx := {}
	zzt = LoadTrace.zz(zzt, "story_cast.gd index:133")
	for n: Variant in snap.get("notables", []):
		if n is Dictionary:
			idx[int((n as Dictionary).get("id", 0))] = n
	zzt = LoadTrace.zz(zzt, "story_cast.gd index:136")
	snap["_by_id"] = idx


static func alive(snap: Dictionary, pid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return pid != 0 and not notable(snap, pid).is_empty()


static func home_xz(snap: Dictionary) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var s: Dictionary = (snap.get("settlements", {}) as Dictionary).get(int(snap.get("home", 0)), {})
	zzt = LoadTrace.zz(zzt, "story_cast.gd home_xz:145")
	return Vector2(float(s.get("x", 0)), float(s.get("z", 0)))


static func settlement(snap: Dictionary, sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (snap.get("settlements", {}) as Dictionary).get(sid, {})


## The realm the valley's realm fights first; else one that claims it or that it claims; else the nearest other
## realm by its seat. 0 when the world has one realm.
static func enemy_realm(snap: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var ours := int(snap.get("realm", 0))
	zzt = LoadTrace.zz(zzt, "story_cast.gd enemy_realm:156")
	var row := realm_row(snap, ours)
	zzt = LoadTrace.zz(zzt, "story_cast.gd enemy_realm:157")
	for e: Variant in row.get("at_war_with", []):
		if int(e) != 0 and int(e) != ours:
			return int(e)
	zzt = LoadTrace.zz(zzt, "story_cast.gd enemy_realm:160")
	for c: Variant in row.get("claims", []):
		if int(c) != 0 and int(c) != ours and not realm_row(snap, int(c)).is_empty():
			return int(c)
	zzt = LoadTrace.zz(zzt, "story_cast.gd enemy_realm:163")
	for r: Variant in snap.get("realms", []):
		var rr: Dictionary = r
		for c: Variant in rr.get("claims", []):
			if int(c) == ours and int(rr.get("id", 0)) != ours:
				return int(rr.get("id", 0))
	zzt = LoadTrace.zz(zzt, "story_cast.gd enemy_realm:168")
	var home := home_xz(snap)
	zzt = LoadTrace.zz(zzt, "story_cast.gd enemy_realm:169")
	var best := 0
	zzt = LoadTrace.zz(zzt, "story_cast.gd enemy_realm:170")
	var best_d := INF
	zzt = LoadTrace.zz(zzt, "story_cast.gd enemy_realm:171")
	for r: Variant in snap.get("realms", []):
		var rr: Dictionary = r
		var rid := int(rr.get("id", 0))
		if rid == ours or rid == 0:
			continue
		var cap := settlement(snap, int(rr.get("capital", 0)))
		if cap.is_empty():
			continue
		var d := home.distance_squared_to(Vector2(float(cap.get("x", 0)), float(cap.get("z", 0))))
		if d < best_d or (d == best_d and rid < best):
			best_d = d
			best = rid
	zzt = LoadTrace.zz(zzt, "story_cast.gd enemy_realm:183")
	return best


static func at_war(snap: Dictionary, a: int, b: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if a == 0 or b == 0:
		return false
	zzt = LoadTrace.zz(zzt, "story_cast.gd at_war:189")
	for e: Variant in realm_row(snap, a).get("at_war_with", []):
		if int(e) == b:
			return true
	zzt = LoadTrace.zz(zzt, "story_cast.gd at_war:192")
	return false


static func _score(n: Dictionary, weights: Dictionary, home: int) -> int:
	var zzt := Time.get_ticks_usec()
	var t := traits_of(n)
	zzt = LoadTrace.zz(zzt, "story_cast.gd _score:197")
	var sc := 0
	zzt = LoadTrace.zz(zzt, "story_cast.gd _score:198")
	for k: String in weights.keys():
		sc += int(weights[k]) * int(t[int(TRAIT_IDS.get(k, 0))])
	zzt = LoadTrace.zz(zzt, "story_cast.gd _score:200")
	if int(n.get("residence", 0)) == home and home != 0:
		sc += HOME_BONUS
	zzt = LoadTrace.zz(zzt, "story_cast.gd _score:202")
	return sc


static func _person_entry(n: Dictionary, rule: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if n.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "story_cast.gd _person_entry:208")
	return {"kind": "person", "ref": int(n.get("id", 0)), "name": String(n.get("name", "")), "rule": rule, "role_token": String(n.get("role", ""))}


## The best living person for a person rule (never a player's own person), of realm `realm` (0 = any), not in `taken`. {} when none fits.
static func cast_person(snap: Dictionary, rule: String, taken: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (snap.get("missing", {}) as Dictionary).is_empty():      # nor whoever the board says is missing (QA AUDIT_9 no. 2)
		taken = taken.merged(snap["missing"])
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_person:215")
	index(snap)
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_person:216")
	var spec: Dictionary = PERSON_RULES.get(rule, {})
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_person:217")
	if spec.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_person:219")
	if not (snap.get("players", []) as Array).is_empty():
		taken = taken.duplicate()
		for p: Variant in snap["players"]:
			taken[int(p)] = true      # a player is never cast: not as the king, not as the one who dies
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_person:223")
	var ours := int(snap.get("realm", 0))
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_person:224")
	var home := int(snap.get("home", 0))
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_person:225")
	var rrow := realm_row(snap, ours)
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_person:226")
	match String(spec.get("special", "")):
		"ruler":
			var p := int(rrow.get("leader", 0))
			return _person_entry(notable(snap, p), rule) if not taken.has(p) else {}
		"heir":
			var p := int(rrow.get("heir", 0))
			return _person_entry(notable(snap, p), rule) if not taken.has(p) else {}
		"trade_master":      # the villain who buys up the town's trade (VillainRoll), so that story and wanted post name one man
			var p := int(snap.get("trade_master", 0))
			return _person_entry(notable(snap, p), rule) if not taken.has(p) else {}
		"claimant":
			var p := int(rrow.get("crisis_claimant", 0))
			if p != 0 and not taken.has(p) and alive(snap, p):
				return _person_entry(notable(snap, p), rule)
			return _best(snap, [R_NOBLE, R_HEIR, R_OFFICIAL], {"ambitious": 2, "loyal": -2}, ours, home, taken, rule, [int(rrow.get("leader", 0))])
		"enemy_ruler":
			var er := enemy_realm(snap)
			var p := int(realm_row(snap, er).get("leader", 0))
			return _person_entry(notable(snap, p), rule) if er != 0 and not taken.has(p) else {}
		"enemy_captain":
			var er := enemy_realm(snap)
			if er == 0:
				return {}
			var e := _army_leader(snap, er, taken)
			if not e.is_empty():
				e["rule"] = rule
				return e
			return _best(snap, [R_NOBLE, R_SOLDIER, R_GUARD], {"bold": 2}, er, 0, taken, rule, [int(realm_row(snap, er).get("leader", 0))])
		"army_captain":
			var e := _army_leader(snap, ours, taken)
			if not e.is_empty():
				e["rule"] = rule
				return e
			return _best(snap, [R_NOBLE, R_SOLDIER, R_GUARD], {"bold": 1, "loyal": 1}, ours, home, taken, rule, [int(rrow.get("leader", 0))])
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_person:260")
	if String(spec.get("sort", "")) == "age":
		var best := {}
		for n_v: Variant in snap.get("notables", []):
			var n: Dictionary = n_v
			var pid := int(n.get("id", 0))
			if taken.has(pid) or String(n.get("role", "")) in NOT_ADULT or String(n.get("role", "")) in [R_RULER, R_HEIR] or int(n.get(FIELD_REALM_OF, 0)) != ours:
				continue
			if best.is_empty() or int(n.get("age", 0)) > int(best.get("age", 0)) or (int(n.get("age", 0)) == int(best.get("age", 0)) and pid < int(best.get("id", 0))):
				best = n
		return _person_entry(best, rule)
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_person:270")
	var roles: Array = spec.get("roles", [])
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_person:271")
	return _best(snap, roles, spec.get("score", {}), ours, home, taken, rule, [int(rrow.get("leader", 0))])


static func _best(snap: Dictionary, roles: Array, weights: Dictionary, realm: int, home: int, taken: Dictionary, rule: String, exclude: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var best := {}
	zzt = LoadTrace.zz(zzt, "story_cast.gd _best:276")
	var best_sc: int = -(1 << 40)
	zzt = LoadTrace.zz(zzt, "story_cast.gd _best:277")
	for n_v: Variant in snap.get("notables", []):
		var n: Dictionary = n_v
		var pid := int(n.get("id", 0))
		if pid == 0 or taken.has(pid) or pid in exclude or not (String(n.get("role", "")) in roles):
			continue
		if realm != 0 and int(n.get(FIELD_REALM_OF, 0)) != realm:
			continue
		var sc := _score(n, weights, home)
		if sc > best_sc or (sc == best_sc and pid < int(best.get("id", 0))):
			best_sc = sc
			best = n
	zzt = LoadTrace.zz(zzt, "story_cast.gd _best:288")
	return _person_entry(best, rule)


static func _army_leader(snap: Dictionary, realm: int, taken: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var best := {}
	zzt = LoadTrace.zz(zzt, "story_cast.gd _army_leader:293")
	for p_v: Variant in snap.get("parties", []):
		var p: Dictionary = p_v
		if String(p.get("kind", "")) != "army" or int(p.get("owner", 0)) != realm:
			continue
		var lid := int(p.get("leader", 0))
		if lid == 0 or taken.has(lid) or not alive(snap, lid):
			continue
		if best.is_empty() or int(p.get("troops", 0)) > int(best.get("troops", 0)):
			best = p
	zzt = LoadTrace.zz(zzt, "story_cast.gd _army_leader:302")
	if best.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "story_cast.gd _army_leader:304")
	return _person_entry(notable(snap, int(best.get("leader", 0))), "")


## A place rule: a realm, a town or a Chronicle site. {} when the world has none.
static func cast_place(snap: Dictionary, rule: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var spec: Dictionary = PLACE_RULES.get(rule, {})
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_place:310")
	var ours := int(snap.get("realm", 0))
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_place:311")
	var home := int(snap.get("home", 0))
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_place:312")
	match String(spec.get("kind", "")):
		"town":
			var sid := home
			match String(spec.get("special", "")):
				"enemy_town":
					sid = _nearest_town(snap, enemy_realm(snap), home)
				"near_town":
					sid = _nearest_town(snap, -1, home)
			var s := settlement(snap, sid)
			if sid == 0 or s.is_empty():
				return {}
			var nm := String(s.get("name", ""))
			if sid == home and String(snap.get("home_name", "")) != "":
				nm = String(snap["home_name"])
			return {"kind": "town", "ref": sid, "name": nm, "rule": rule}
		"realm":
			var rid := ours if String(spec.get("special", "")) == "" else enemy_realm(snap)
			var rr := realm_row(snap, rid)
			if rid == 0 or rr.is_empty():
				return {}
			return {"kind": "realm", "ref": rid, "name": String(rr.get("name", "")), "rule": rule}
		"site":
			var want: Array = spec.get("sites", [])
			var hx := home_xz(snap)
			var best := {}
			var best_k := 1 << 30
			var best_d := INF
			for s_v: Variant in snap.get("sites", []):
				var s: Dictionary = s_v
				var k := want.find(String(s.get("kind", "")))
				if k < 0:
					continue
				var d := hx.distance_squared_to(Vector2(float(s.get("x", 0)), float(s.get("z", 0))))
				# the first kind in the rule's list wins; within a kind the nearest, ties by id
				if k < best_k or (k == best_k and (d < best_d or (d == best_d and int(s.get("id", 0)) < int(best.get("id", 0))))):
					best_k = k
					best_d = d
					best = s
			if best.is_empty():
				return {}
			var nm := String(best.get("name", ""))
			if nm == "":
				nm = StoryEngine.word("site_names." + String(best.get("kind", "")), {"home": String(snap.get("home_name", ""))})
			return {"kind": "site", "ref": int(best.get("id", 0)), "name": nm, "rule": rule, "site_kind": String(best.get("kind", "")),
				"x": int(best.get("x", 0)), "z": int(best.get("z", 0))}
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_place:357")
	return {}


static func _nearest_town(snap: Dictionary, realm: int, home: int) -> int:
	var zzt := Time.get_ticks_usec()
	var hx := home_xz(snap)
	zzt = LoadTrace.zz(zzt, "story_cast.gd _nearest_town:362")
	var best := 0
	zzt = LoadTrace.zz(zzt, "story_cast.gd _nearest_town:363")
	var best_d := INF
	zzt = LoadTrace.zz(zzt, "story_cast.gd _nearest_town:364")
	for k: Variant in (snap.get("settlements", {}) as Dictionary).keys():
		var sid := int(k)
		var s: Dictionary = (snap["settlements"] as Dictionary)[k]
		if sid == home or int(s.get("ruined", 0)) != 0:
			continue
		if realm >= 0 and int(s.get("owner", 0)) != realm:
			continue
		var d := hx.distance_squared_to(Vector2(float(s.get("x", 0)), float(s.get("z", 0))))
		if d < best_d or (d == best_d and sid < best):
			best_d = d
			best = sid
	zzt = LoadTrace.zz(zzt, "story_cast.gd _nearest_town:375")
	return best


## A figure of the story's own: a name from stories.json "figures.<key>" by a keyed draw (seed, line, role).
static func figure(seed_v: int, line_id: String, role: String, key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var names: Array = (StoryEngine.words().get("figures", {}) as Dictionary).get(key, [])
	zzt = LoadTrace.zz(zzt, "story_cast.gd figure:381")
	if names.is_empty():
		names = (StoryEngine.words().get("figures", {}) as Dictionary).get("townsfolk", ["?"])
	zzt = LoadTrace.zz(zzt, "story_cast.gd figure:383")
	var h := RealmRng.hash_string(line_id + ":" + role)
	zzt = LoadTrace.zz(zzt, "story_cast.gd figure:384")
	var nm := String(RealmRng.pick_from(names, seed_v, h & 0x7fffffff, RealmRng.STREAM_QST_BEAT, 0))
	zzt = LoadTrace.zz(zzt, "story_cast.gd figure:385")
	return {"kind": "figure", "ref": 0, "name": nm, "rule": "figure:" + key}


## Casts one role spec {rule, fallback} against the snapshot. Never {}: the last resort is a figure.
static func cast_role(snap: Dictionary, line_id: String, role: String, spec: Dictionary, taken: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rule := String(spec.get("rule", ""))
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_role:391")
	var out := {}
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_role:392")
	if PERSON_RULES.has(rule):
		out = cast_person(snap, rule, taken)
	elif PLACE_RULES.has(rule):
		out = cast_place(snap, rule)
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_role:396")
	if (out.is_empty() or String(out.get("name", "")) == "") and String((PLACE_RULES.get(rule, {}) as Dictionary).get("kind", "")) == "site":
		# a site the world does not have is still a place: the kind's own name ("the old barrows"), never a person's
		var k0 := String(((PLACE_RULES[rule] as Dictionary).get("sites", [""]) as Array)[0])
		out = {"kind": "site", "ref": 0, "name": StoryEngine.word("site_names." + k0, {"home": String(snap.get("home_name", ""))}), "rule": rule, "site_kind": k0}
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_role:400")
	if out.is_empty() or String(out.get("name", "")) == "":
		var fb := String(spec.get("fallback", rule if rule.begins_with("figure:") else "figure:townsfolk"))   # play: a child was "Old Tobin"
		if fb.begins_with("figure:"):
			out = figure(int(snap.get("seed", 0)), line_id, role, fb.substr(7))
		elif PLACE_RULES.has(fb):
			out = cast_place(snap, fb)
			if out.is_empty():
				out = figure(int(snap.get("seed", 0)), line_id, role, "townsfolk")
		else:
			out = figure(int(snap.get("seed", 0)), line_id, role, "townsfolk")
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_role:410")
	out["role"] = role
	zzt = LoadTrace.zz(zzt, "story_cast.gd cast_role:411")
	return out
