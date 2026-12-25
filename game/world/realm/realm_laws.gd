class_name RealmLaws
extends RefCounted
## The laws of a realm (cloud U laws, docs/cloud/u/LAWS.md; GAME_PLAN 4.5 "policies are templates"): a pure function
## of the world seed, the realm (id, government, people) and its ruler (id, traits), so nothing is simulated and
## nothing is saved: every client and every reload reads the same laws off the same Chronicle.
##
##   CUSTOM   three or four laws drawn once for the realm, by its people's leaning (data/cultures/<id>.json
##            law.policy_bias) and its government. Every ruler inherits them.
##   OWN      one or two laws of the ruler's own, the ones the ruler's temperament likes best (`likes` over the
##            Chronicle's traits). The greedy one tolls, the pious one tithes. The next ruler's replace them: one or
##            two laws change with a reign, never the whole book.
##
## Numbers: data/politics/realm_laws.json. Words: data/themes/<theme>/realm/law_words.json (names by people, a plain
## sentence, reasons by temperament). RealmLawBook reads a live session through this; RealmLawLife acts in the town.
## Draws: RealmRng counter draws, stream POL_Policy. No singletons, no player.

const DATA_REL := "politics/realm_laws.json"
const WORDS_SUB := "realm/law_words.json"
const TRAITS: Array[String] = ["bold", "kind", "honest", "greedy", "pious", "ambitious", "loyal", "hot"]   # Chronicle order
## What a lean of each trait is called in the words (positive, negative): keys of `reasons`.
const LEANS := {
	"bold": ["bold", "careful"], "kind": ["kind", "hard"], "honest": ["honest", "sly"], "greedy": ["greedy", "open_handed"],
	"pious": ["pious", "godless"], "ambitious": ["ambitious", "content"], "loyal": ["loyal", "fickle"], "hot": ["hot", "cool"],
}
## The ids of two laws whose name another system's code must spell (data/politics/realm_laws.json).
const TITHES := "tithes"                 # theme-lint: ok (a law's data id, never shown)
const CHARTER := "guild_charter"         # theme-lint: ok (a law's data id, never shown)
const BP := 10000
const CASTING := "magic_license"
const DRAW_COUNT := 0x4C31        # draw keys of this file on STREAM_POL_POLICY
const DRAW_CUSTOM := 0x4C32
const DRAW_OWN := 0x4C33


# ------------------------------------------------------------------ data

static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d: Variant = DataRoot.load_json(DATA_REL)
	zzt = LoadTrace.zz(zzt, "realm_laws.gd doc:39")
	return d if d is Dictionary else {}


static func words_doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ThemeData.cached_json(WORDS_SUB)


static func template(tag: String, d: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for t: Variant in ((d if not d.is_empty() else doc()).get("laws", []) as Array):
		if t is Dictionary and String((t as Dictionary).get("id", "")) == tag:
			return t
	zzt = LoadTrace.zz(zzt, "realm_laws.gd template:50")
	return {}


static func tags(d: Dictionary = {}) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "realm_laws.gd tags:55")
	for t: Variant in ((d if not d.is_empty() else doc()).get("laws", []) as Array):
		if t is Dictionary:
			out.append(String((t as Dictionary).get("id", "")))
	zzt = LoadTrace.zz(zzt, "realm_laws.gd tags:58")
	return out


static func number(tag: String, key: String, fallback: int = 0) -> int:
	var zzt := Time.get_ticks_usec()
	return int((template(tag).get("n", {}) as Dictionary).get(key, fallback))


## A people's leaning to each law, as its culture file writes it ({} for a people nobody wrote).
static func bias_of(culture: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c: Variant = DataRoot.load_json("cultures/%s.json" % culture)
	zzt = LoadTrace.zz(zzt, "realm_laws.gd bias_of:68")
	if not (c is Dictionary):
		return {}
	zzt = LoadTrace.zz(zzt, "realm_laws.gd bias_of:70")
	var law: Variant = (c as Dictionary).get("law", {})
	zzt = LoadTrace.zz(zzt, "realm_laws.gd bias_of:71")
	return (law as Dictionary).get("policy_bias", {}) if law is Dictionary else {}


# ------------------------------------------------------------------ which laws stand

## The laws of `realm` = {id, name, government, culture, ruler_id, ruler, traits: [8 ints, Chronicle order]} in world
## `seed_v`: [{tag, own: bool}] in the order they are read out, custom first. `realm.without`: laws nobody could feel in this
## journey (RealmLawBook._unfelt), never drawn. `realm.casting`: "licensed" where MagicLaw asks a licence of this people: then
## that law is the first custom, else it stands nowhere (one law on spells, not two); without the key it is drawn like any other.
static func pick(seed_v: int, realm: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var d := doc()
	zzt = LoadTrace.zz(zzt, "realm_laws.gd pick:82")
	var ts: Array = d.get("laws", [])
	zzt = LoadTrace.zz(zzt, "realm_laws.gd pick:83")
	var cnt: Dictionary = d.get("count", {})
	zzt = LoadTrace.zz(zzt, "realm_laws.gd pick:84")
	var rid := int(realm.get("id", 0))
	zzt = LoadTrace.zz(zzt, "realm_laws.gd pick:85")
	if ts.is_empty() or rid == 0:
		return []
	zzt = LoadTrace.zz(zzt, "realm_laws.gd pick:87")
	var bias := bias_of(String(realm.get("culture", "")))
	zzt = LoadTrace.zz(zzt, "realm_laws.gd pick:88")
	var gov: Dictionary = (d.get("government", {}) as Dictionary).get(String(realm.get("government", "")), {})
	zzt = LoadTrace.zz(zzt, "realm_laws.gd pick:89")
	var n_old := RealmRng.draw_int_range(seed_v, rid, RealmRng.STREAM_POL_POLICY, DRAW_COUNT, 0, int(cnt.get("old_min", 3)), int(cnt.get("old_max", 4)))
	zzt = LoadTrace.zz(zzt, "realm_laws.gd pick:90")
	var ranked: Array = []
	zzt = LoadTrace.zz(zzt, "realm_laws.gd pick:91")
	for i in ts.size():
		var t: Dictionary = ts[i]
		var tag := String(t.id)
		if tag in (realm.get("without", []) as Array) or (tag == CASTING and realm.has("casting")):
			continue
		var b := float(bias.get(tag, 1.0))
		var w := b * b * float(gov.get(tag, 1.0)) * float(t.get("base", 1.0))
		if b < float(cnt.get("bias_floor", 0.05)) or w <= 0.0:
			continue
		# The leaning counts twice over (b * b): a people is known by what it leans to. Weighted draw without replacement: the greatest u^(1/w) come first.
		var u := maxf(1e-9, RealmRng.draw_f01(seed_v, rid, RealmRng.STREAM_POL_POLICY, DRAW_CUSTOM, _tag_key(tag)))
		ranked.append([pow(u, 1.0 / w), tag])
	zzt = LoadTrace.zz(zzt, "realm_laws.gd pick:103")
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or (a[0] == b[0] and String(a[1]) < String(b[1])))
	zzt = LoadTrace.zz(zzt, "realm_laws.gd pick:104")
	var out: Array = [{"tag": CASTING, "own": false}] if String(realm.get("casting", "")) == "licensed" else []
	zzt = LoadTrace.zz(zzt, "realm_laws.gd pick:105")
	n_old += out.size()                      # beside the drawn customs, not in the place of one: a toll or a tithe is met every week
	zzt = LoadTrace.zz(zzt, "realm_laws.gd pick:106")
	for r: Array in ranked:
		if out.size() >= n_old:
			break
		if _fits(String(r[1]), out, d):
			out.append({"tag": String(r[1]), "own": false})
	zzt = LoadTrace.zz(zzt, "realm_laws.gd pick:111")
	var liked := liked_by(seed_v, realm, d)
	zzt = LoadTrace.zz(zzt, "realm_laws.gd pick:112")
	var own := 0
	zzt = LoadTrace.zz(zzt, "realm_laws.gd pick:113")
	for l: Array in liked:
		if own >= int(cnt.get("own_max", 2)):
			break
		if not _fits(String(l[1]), out, d):
			continue
		if own >= int(cnt.get("own_min", 1)) and float(l[0]) < float(cnt.get("own_second_score", 0.09)):
			break
		out.append({"tag": String(l[1]), "own": true})
		own += 1
	zzt = LoadTrace.zz(zzt, "realm_laws.gd pick:122")
	return out


## Every law by how well it suits the ruler, best first: [[score, tag]]. The people's leaning and a small draw only
## settle what the ruler does not care about.
static func liked_by(seed_v: int, realm: Dictionary, d: Dictionary = {}) -> Array:
	var zzt := Time.get_ticks_usec()
	if d.is_empty():
		d = doc()
	zzt = LoadTrace.zz(zzt, "realm_laws.gd liked_by:130")
	var cnt: Dictionary = d.get("count", {})
	zzt = LoadTrace.zz(zzt, "realm_laws.gd liked_by:131")
	var bias := bias_of(String(realm.get("culture", "")))
	zzt = LoadTrace.zz(zzt, "realm_laws.gd liked_by:132")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "realm_laws.gd liked_by:133")
	for t_v: Variant in (d.get("laws", []) as Array):
		var t: Dictionary = t_v
		var tag := String(t.id)
		var b := float(bias.get(tag, 1.0))
		if b < float(cnt.get("bias_floor", 0.05)) or tag in (realm.get("without", []) as Array) or (tag == CASTING and realm.has("casting")):
			continue
		var j := RealmRng.draw_float_range(seed_v, int(realm.get("ruler_id", 0)), RealmRng.STREAM_POL_POLICY, DRAW_OWN, _tag_key(tag), -1.0, 1.0)
		out.append([liking(t, realm.get("traits", [])) + float(cnt.get("bias_pull", 0.06)) * log(b) + float(cnt.get("jitter", 0.02)) * j, tag])
	zzt = LoadTrace.zz(zzt, "realm_laws.gd liked_by:141")
	out.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0] or (x[0] == y[0] and String(x[1]) < String(y[1])))
	zzt = LoadTrace.zz(zzt, "realm_laws.gd liked_by:142")
	return out


## How far the ruler's traits lean to a law (-1..1 and a little past either).
static func liking(t: Dictionary, traits: Array) -> float:
	var zzt := Time.get_ticks_usec()
	var s := 0.0
	zzt = LoadTrace.zz(zzt, "realm_laws.gd liking:148")
	var likes: Dictionary = t.get("likes", {})
	zzt = LoadTrace.zz(zzt, "realm_laws.gd liking:149")
	for i in mini(TRAITS.size(), traits.size()):
		s += float(likes.get(TRAITS[i], 0.0)) * float(int(traits[i])) / 100.0
	zzt = LoadTrace.zz(zzt, "realm_laws.gd liking:151")
	return s


static func _fits(tag: String, have: Array, d: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var ex: Array = template(tag, d).get("excludes", [])
	zzt = LoadTrace.zz(zzt, "realm_laws.gd _fits:156")
	for h: Dictionary in have:
		if String(h.tag) == tag or String(h.tag) in ex or tag in (template(String(h.tag), d).get("excludes", []) as Array):
			return false
	zzt = LoadTrace.zz(zzt, "realm_laws.gd _fits:159")
	return true


static func _tag_key(tag: String) -> int:
	var zzt := Time.get_ticks_usec()
	return RealmRng.hash_string(tag) & 0x7FFFFFFF


# ------------------------------------------------------------------ in words

## The laws of `realm`, whole: [{tag, own, name, plain, reason, pleases, galls, n: {number: int}, scale_bp, realm,
## ruler}]. `forced` (tags) stands in for the draw (tests, the photographer).
static func of(seed_v: int, realm: Dictionary, forced: Array = []) -> Array:
	var zzt := Time.get_ticks_usec()
	var rows: Array = pick(seed_v, realm)
	zzt = LoadTrace.zz(zzt, "realm_laws.gd of:172")
	if not forced.is_empty():
		rows = forced.map(func(t: Variant) -> Dictionary: return {"tag": String(t), "own": true})
	zzt = LoadTrace.zz(zzt, "realm_laws.gd of:174")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "realm_laws.gd of:175")
	for r: Dictionary in rows:
		out.append(tell(realm, String(r.tag), bool(r.own)))
	zzt = LoadTrace.zz(zzt, "realm_laws.gd of:177")
	return out


static func tell(realm: Dictionary, tag: String, own: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := template(tag)
	zzt = LoadTrace.zz(zzt, "realm_laws.gd tell:182")
	var w := words_doc()
	zzt = LoadTrace.zz(zzt, "realm_laws.gd tell:183")
	var n: Dictionary = (t.get("n", {}) as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "realm_laws.gd tell:184")
	var vars := {"ruler": String(realm.get("ruler", "")), "realm": String(realm.get("name", ""))}
	zzt = LoadTrace.zz(zzt, "realm_laws.gd tell:185")
	vars.merge(number_words(n))
	zzt = LoadTrace.zz(zzt, "realm_laws.gd tell:186")
	var plain := fill(String((w.get("plain", {}) as Dictionary).get(tag, "")), vars)
	zzt = LoadTrace.zz(zzt, "realm_laws.gd tell:187")
	return {"tag": tag, "own": own, "name": name_of(tag, String(realm.get("culture", ""))), "plain": plain,
		"reason": reason_of(realm, t, own), "pleases": _folk(t.get("pleases", [])), "galls": _folk(t.get("galls", [])),
		"n": n, "scale_bp": scale_bp(t, realm.get("traits", [])), "realm": String(realm.get("name", "")), "ruler": String(realm.get("ruler", ""))}


## The law's name in the people's own words, read after "By the".
static func name_of(tag: String, culture: String) -> String:
	var zzt := Time.get_ticks_usec()
	var w := words_doc()
	zzt = LoadTrace.zz(zzt, "realm_laws.gd name_of:195")
	var names: Dictionary = w.get("names", {})
	zzt = LoadTrace.zz(zzt, "realm_laws.gd name_of:196")
	var mine: Dictionary = names.get(culture, {})
	zzt = LoadTrace.zz(zzt, "realm_laws.gd name_of:197")
	if String(mine.get(tag, "")) != "":
		return String(mine[tag])
	zzt = LoadTrace.zz(zzt, "realm_laws.gd name_of:199")
	return String((names.get(String(w.get("default_culture", "")), {}) as Dictionary).get(tag, tag))


## Why it stands: the lean of the ruler's that speaks for it ("Greedy: ..."), or the old custom's own story.
static func reason_of(realm: Dictionary, t: Dictionary, own: bool) -> String:
	var zzt := Time.get_ticks_usec()
	var w := words_doc()
	zzt = LoadTrace.zz(zzt, "realm_laws.gd reason_of:205")
	var told: Dictionary = (w.get("reasons", {}) as Dictionary).get(String(t.get("id", "")), {})
	zzt = LoadTrace.zz(zzt, "realm_laws.gd reason_of:206")
	var vars := {"ruler": short_name(String(realm.get("ruler", ""))), "realm": String(realm.get("name", ""))}
	zzt = LoadTrace.zz(zzt, "realm_laws.gd reason_of:207")
	if own:
		return motive(String(t.get("id", "")), realm.get("traits", []), String(realm.get("ruler", "")))
	zzt = LoadTrace.zz(zzt, "realm_laws.gd reason_of:209")
	var ln := lean_for(t, realm.get("traits", []))
	zzt = LoadTrace.zz(zzt, "realm_laws.gd reason_of:210")
	if ln.size() == 2 and told.has(ln[1]):
		var i: int = (LEANS[ln[0]] as Array).find(ln[1])
		var lean_word := String(((w.get("leans", {}) as Dictionary).get(ln[0], ["", ""]) as Array)[i])
		return fill(String(w.get("reason_named", "{reason}")), {"lean": lean_word, "reason": fill(String(told[ln[1]]), vars)})
	zzt = LoadTrace.zz(zzt, "realm_laws.gd reason_of:214")
	var old := fill(String(told.get("old", "")), vars)
	zzt = LoadTrace.zz(zzt, "realm_laws.gd reason_of:215")
	if liking(t, realm.get("traits", [])) < -float(int((doc().get("count", {}) as Dictionary).get("reason_trait", 8))) / 100.0:
		return fill(String(w.get("reason_grudged", "{reason}")), {"ruler": vars.ruler, "reason": old})
	zzt = LoadTrace.zz(zzt, "realm_laws.gd reason_of:217")
	return old


## Why this ruler does this: `act` a law's id or a decree's (DirectiveDesk: raise_taxes, lower_taxes, make_peace, muster,
## build_wall), from the traits alone. The loudest lean speaks: one the act has a reason for, at its full weight (a
## law's own `likes`), any other at any_motive_weight of it with the lean's general reason. "Greedy: ...".
static func motive(act: String, traits: Array, ruler: String) -> String:
	var zzt := Time.get_ticks_usec()
	var w := words_doc()
	zzt = LoadTrace.zz(zzt, "realm_laws.gd motive:225")
	var cnt: Dictionary = doc().get("count", {})
	zzt = LoadTrace.zz(zzt, "realm_laws.gd motive:226")
	var t := template(act)
	zzt = LoadTrace.zz(zzt, "realm_laws.gd motive:227")
	var likes: Dictionary = t.get("likes", {})
	zzt = LoadTrace.zz(zzt, "realm_laws.gd motive:228")
	var told: Dictionary = (w.get("reasons", {}) as Dictionary).get(act, (w.get("decrees", {}) as Dictionary).get(act, {}))
	zzt = LoadTrace.zz(zzt, "realm_laws.gd motive:229")
	var any: Dictionary = w.get("any_motive", {})
	zzt = LoadTrace.zz(zzt, "realm_laws.gd motive:230")
	var best := 0.0
	zzt = LoadTrace.zz(zzt, "realm_laws.gd motive:231")
	var lean_word := ""
	zzt = LoadTrace.zz(zzt, "realm_laws.gd motive:232")
	var text := ""
	zzt = LoadTrace.zz(zzt, "realm_laws.gd motive:233")
	for i in mini(TRAITS.size(), traits.size()):
		var v := int(traits[i])
		if absi(v) < int(cnt.get("reason_trait", 8)):
			continue
		var side := 0 if v > 0 else 1
		var ln: String = (LEANS[TRAITS[i]] as Array)[side]
		var own_weight := maxf(0.0, float(likes.get(TRAITS[i], 0.0)) * signf(float(v))) if not t.is_empty() else 1.0
		var tries: Array = [[own_weight * absf(float(v)), String(told.get(ln, ""))], [float(cnt.get("any_motive_weight", 0.35)) * absf(float(v)), String(any.get(ln, ""))]]
		for c: Array in tries:
			if String(c[1]) != "" and float(c[0]) > best:
				best = float(c[0])
				text = String(c[1])
				lean_word = String(((w.get("leans", {}) as Dictionary).get(TRAITS[i], ["", ""]) as Array)[side])
	zzt = LoadTrace.zz(zzt, "realm_laws.gd motive:246")
	var vars := {"ruler": short_name(ruler)}
	zzt = LoadTrace.zz(zzt, "realm_laws.gd motive:247")
	if text == "":
		return fill(String(w.get("no_motive", "")), vars)
	zzt = LoadTrace.zz(zzt, "realm_laws.gd motive:249")
	return fill(String(w.get("reason_named", "{reason}")), {"lean": lean_word, "reason": fill(text, vars)})


## A ruler as people speak of one they talk about all day: the name before the seat ("Aldith" of "Aldith of Testmark").
static func short_name(full: String) -> String:
	var zzt := Time.get_ticks_usec()
	return full.get_slice(" of ", 0)


## [trait, lean] of the ruler that speaks loudest for law `t`, [] when none leans far enough to be named.
static func lean_for(t: Dictionary, traits: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var need := int((doc().get("count", {}) as Dictionary).get("reason_trait", 8))
	zzt = LoadTrace.zz(zzt, "realm_laws.gd lean_for:260")
	var likes: Dictionary = t.get("likes", {})
	zzt = LoadTrace.zz(zzt, "realm_laws.gd lean_for:261")
	var best := 0.0
	zzt = LoadTrace.zz(zzt, "realm_laws.gd lean_for:262")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "realm_laws.gd lean_for:263")
	for i in mini(TRAITS.size(), traits.size()):
		var v := int(traits[i])
		var s := float(likes.get(TRAITS[i], 0.0)) * float(v)
		if absi(v) >= need and s > best:
			best = s
			out = [TRAITS[i], (LEANS[TRAITS[i]] as Array)[0 if v > 0 else 1]]
	zzt = LoadTrace.zz(zzt, "realm_laws.gd lean_for:269")
	return out


## How hard the ruler leans on the law (basis points of the written number): greed on the toll, piety on the tithe.
static func scale_bp(t: Dictionary, traits: Array) -> int:
	var zzt := Time.get_ticks_usec()
	var sc: Dictionary = t.get("scale", {})
	zzt = LoadTrace.zz(zzt, "realm_laws.gd scale_bp:275")
	var i := TRAITS.find(String(sc.get("trait", "")))
	zzt = LoadTrace.zz(zzt, "realm_laws.gd scale_bp:276")
	if i < 0 or i >= traits.size():
		return BP
	zzt = LoadTrace.zz(zzt, "realm_laws.gd scale_bp:278")
	return clampi(BP + int(traits[i]) * int(sc.get("per_point_bp", 0)), int(sc.get("min_bp", BP)), int(sc.get("max_bp", BP)))


## The numbers a sentence may name, from a law's `n`.
static func number_words(n: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"fine": int(n.get("fine_cp", 0)), "cost": int(n.get("cost_cp", 0)), "days": int(n.get("days", 0)),
		"from": int(n.get("from_hour", 0)), "until": int(n.get("until_hour", 0)), "bucket": int(n.get("bucket_cp", 0)),
		"off": maxi(0, -int(n.get("price_bp", 0))) / 100 if n.has("price_bp") else (BP - int(n.get("bed_bp", BP))) / 100,
		"more": maxi(0, int(n.get("price_bp", 0))) / 100, "give": int(n.get("give_cp", 0)), "under": int(n.get("under_cp", 0)),
		"every": int(n.get("every_days", 0))}


static func _folk(keys: Array) -> String:
	var zzt := Time.get_ticks_usec()
	var f: Dictionary = words_doc().get("folk", {})
	zzt = LoadTrace.zz(zzt, "realm_laws.gd _folk:292")
	var out: Array = keys.map(func(k: Variant) -> String: return String(f.get(String(k), String(k))))
	zzt = LoadTrace.zz(zzt, "realm_laws.gd _folk:293")
	if out.size() < 2:
		return String(out[0]) if out.size() == 1 else ""
	zzt = LoadTrace.zz(zzt, "realm_laws.gd _folk:295")
	return ", ".join(PackedStringArray(out.slice(0, out.size() - 1))) + " and " + String(out[-1])


static func fill(tpl: String, vars: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var out := tpl
	zzt = LoadTrace.zz(zzt, "realm_laws.gd fill:300")
	for k: Variant in vars.keys():
		out = out.replace("{%s}" % String(k), str(vars[k]))
	zzt = LoadTrace.zz(zzt, "realm_laws.gd fill:302")
	return out


## The card a law is read on ("page") or asked on ("watch"): the theme's own.
static func material(of_what: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((words_doc().get("cards", {}) as Dictionary).get(of_what, ""))


# ------------------------------------------------------------------ what changed

## From one book to the next: {in: [tags], out: [tags]}.
static func change(before: Array, after: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"in": after.filter(func(t: Variant) -> bool: return not (t in before)), "out": before.filter(func(t: Variant) -> bool: return not (t in after))}
