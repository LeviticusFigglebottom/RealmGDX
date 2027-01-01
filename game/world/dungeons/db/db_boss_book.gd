class_name DbBossBook
extends RefCounted
## Cloud DB item 2 (docs/cloud/db/BOSSES.md): which boss a site dungeon plan has, and its words.
##
## The rules and the bosses are core data (data/dungeons/db/bosses.json); the names, lines and cues are the active
## theme's (dungeons/boss_text.json, by boss id). A plan's boss pack (`occupants.packs[]` with role boss) takes the
## first boss that fits, in this order: its kind is listed and its body is one of `bodies`; its faction is listed and
## its body is one of `bodies` (any kind); its kind is listed and the boss takes `any_body`. None fits: the pack
## fights as it always did. The plan is never changed (its pack keys are in saves).
##
## card(plan, near): the boss as one fight needs it: {id, def, pack_key, species, level, room, named, region, name,
## given, title, body, place, near}. line(card, path): a theme line with its tokens filled. lint(): the data and text
## checked (each check has a planted fault in tests/test_db_bosses_unit.gd). arena(): the fair-arena check.
## Pure data, no nodes; SiteRng on the plan's own seed (no raw RNG). No theme nouns: every id comes from data.

const NamesT := preload("res://people/valley_names.gd")
const DATA_REL := "dungeons/db/bosses.json"
const TEXT_SUB := "dungeons/boss_text.json"
const SPECIES_REL := "monsters/species.json"
const KEY := 0x0B055
const SOURCES := ["rumour", "record", "survivor"]
const ROOM_ACTIONS := ["adds", "dark", "collapse", "flood", "fire", "ward"]
const DTYPES := ["", "cut", "crush", "pierce", "heat", "cold", "water", "shock", "sanctity", "arcane"]
const MIN_BOSSES := 15

static var _data: Dictionary = {}
static var _text: Dictionary = {}
static var _text_theme := ""
static var _lock := Mutex.new()      # the levels' workers ask for the bosses too (own_body): one fills the table, the others wait


static func data() -> Dictionary:
	_lock.lock()
	if _data.is_empty():
		var v: Variant = DataRoot.load_json(DATA_REL)
		_data = v if v is Dictionary else {}
	var out: Dictionary = _data
	_lock.unlock()
	return out


static func rules() -> Dictionary:
	return data().get("rules", {})


## The active theme's boss text (cached; a theme change reloads it).
static func text() -> Dictionary:
	_lock.lock()
	if _text_theme != ThemeData.active_id() or _text.is_empty():
		_text_theme = ThemeData.active_id()
		var v: Variant = ThemeData.load_json(TEXT_SUB)
		_text = v if v is Dictionary else {}
	var out: Dictionary = _text
	_lock.unlock()
	return out


## The boss's own body: `rows` (SiteDungeonOccupants.plan's, one a body) with the boss of `plan` standing in the figure its
## row names (`body`, a species id), its escort in their own. The plan, its pack and the pack's key stay as the save knows
## them. A row without `body`, or with one the species do not hold yet, leaves the plan's borrowed one.
static func own_body(rows: Array, plan: Dictionary, D: Dictionary = {}, known_species: Variant = null) -> Array:
	var body := body_of(plan, D, known_species)
	if body == "":
		return rows
	var id := "%s#0" % SiteDungeonSave.pack_key(boss_pack(plan))
	var out: Array = []
	for r_v: Variant in rows:
		var r: Dictionary = r_v
		if String(r.get("id", "")) == id:
			r = r.duplicate()
			r["species"] = body
		out.append(r)
	return out


## The species the boss of `plan` stands in when it is his own ("" when he wears the plan's borrowed one: his row names
## none, the species do not hold it yet, or it is too great for this hall). The one rule for who asks what he wears.
static func body_of(plan: Dictionary, D: Dictionary = {}, known_species: Variant = null) -> String:
	var pk := boss_pack(plan)
	var row: Dictionary = pick(plan, D) if not pk.is_empty() else {}
	var body := String(row.get("body", ""))
	var known: Dictionary = known_species if known_species is Dictionary else species_ids()      # (workers run this: typed, op_lint)
	if body == "" or not known.has(body):
		return ""
	# a body too great for a common hall (`body_style`: the dragon) waits for a level laid out for it
	var fit := String(row.get("body_style", ""))
	if fit != "":
		var levels: Array = plan.get("levels", [])
		var at: int = int(pk.get("level", 0))
		if at >= levels.size() or String((levels[at] as Dictionary).get("style", "")) != fit:
			return ""
	return body


static func def_of(id: String, D: Dictionary = {}) -> Dictionary:
	for b: Variant in (D if not D.is_empty() else data()).get("bosses", []):
		if b is Dictionary and String((b as Dictionary).get("id", "")) == id:
			return b
	return {}


## The plan's boss pack, or {} when it has none.
static func boss_pack(plan: Dictionary) -> Dictionary:
	for pk: Variant in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		if pk is Dictionary and String((pk as Dictionary).get("role", "")) == "boss":
			return pk
	return {}


## The boss definition that fits `plan` ({} when none does or the plan has no boss pack).
static func pick(plan: Dictionary, D: Dictionary = {}) -> Dictionary:
	var pk := boss_pack(plan)
	if pk.is_empty():
		return {}
	var kind := String(plan.get("kind", ""))
	var fac := String(plan.get("faction", (plan.get("occupants", {}) as Dictionary).get("faction", "")))
	var body := String(pk.get("species", ""))
	var bosses: Array = (D if not D.is_empty() else data()).get("bosses", [])
	var place := String(plan.get("preset", ""))
	var dealt := def_of(String(((plan.get("mission", {}) as Dictionary).get("boss", {}) as Dictionary).get("deal", "")), D)
	if (dealt.get("bodies", []) as Array).has(body):      # (two lords may share a body: the one this place was dealt)
		return dealt
	for b_v: Variant in bosses:                       # one who belongs to a place laid out by hand stands there, in a country new enough to know him
		if b_v is Dictionary and place != "" and ((b_v as Dictionary).get("places", []) as Array).has(place) \
				and RegionSwitch.number() >= int((b_v as Dictionary).get("from", 0)):
			return b_v
	for pass_i in 3:
		for b_v: Variant in bosses:
			if not (b_v is Dictionary) or (b_v as Dictionary).has("places"):
				continue
			var b: Dictionary = b_v
			var kinds: Array = b.get("kinds", [])
			var facs: Array = b.get("factions", [])
			var bodies: Array = b.get("bodies", [])
			match pass_i:
				0:
					if kinds.has(kind) and bodies.has(body):
						return b
				1:
					if facs.has(fac) and bodies.has(body):
						return b
				2:
					if kinds.has(kind) and bool(b.get("any_body", false)):
						return b
	return {}


## Everything one fight with the plan's boss needs to know of it, or {} when the plan has no boss that fits.
static func card(plan: Dictionary, near: Dictionary = {}, D: Dictionary = {}, T: Dictionary = {}) -> Dictionary:
	var def := pick(plan, D)
	if def.is_empty():
		return {}
	var pk := boss_pack(plan)
	var tx: Dictionary = (T if not T.is_empty() else text()).get("bosses", {}).get(String(def.id), {})
	if String(plan.get("site_id", "")) == DbBarrow.site_id_of():      # what is said over a fight in Hollowbone is one line long
		tx = tx.duplicate(true)
		_over_words(tx, (DbBarrow.text().get("lord", {}) as Dictionary).get("words", {}) as Dictionary)
	var needs := String((def.get("hall", {}) as Dictionary).get("needs", "-"))
	if def.has("hall") and RegionSwitch.number() >= int((def.hall as Dictionary).get("from", 0)) and (needs == "any" or LordPieces.has_kind(plan, needs) or LordBowls.of(plan).has(needs)):
		def = in_hall(def)
		tx = words_in_hall(tx)
	var R := SiteRng.new(int(plan.get("seed", 0)), KEY)
	var given := ""
	var nm := ""
	var place := SiteDungeonStory.name(plan, near)
	var body := SiteDungeonStory._boss_word(plan)
	var vals := {"place": place, "body": body, "near": SiteDungeonStory.context(plan, near).get("near", "")}
	if bool(def.get("named", false)) and not (tx.get("names", []) as Array).is_empty():
		given = String(R.pick(tx.get("names", [])))
		var ep: Array = tx.get("epithets", [])
		nm = "%s %s" % [given, String(R.pick(ep))] if not ep.is_empty() else given
		var own: Dictionary = DbBarrow.text().get("lord", {})      # who lies in Hollowbone is cut in the stone at his head (hollowbone.json)
		if not own.is_empty() and String(plan.get("site_id", "")) == DbBarrow.site_id_of() and RegionSwitch.number() >= RegionSwitch.GROUNDED:
			given = String(own.given)
			nm = String(own.name)
	else:
		var G: Dictionary = (T if not T.is_empty() else text()).get("generic", {})
		nm = _fill(String(tx.get("title", G.get("title_unnamed", "{body}"))), vals)
		given = nm
	return {
		id = String(def.id), def = def, tx = tx, pack_key = SiteDungeonSave.pack_key(pk), species = String(pk.get("species", "")),
		level = int(pk.get("level", 0)), room = String(pk.get("room", "")), named = bool(def.get("named", false)),
		region = bool(def.get("region", false)), name = nm, given = given, title = nm, body = body, place = place,
		near = String(vals.near), site_id = String(plan.get("site_id", "")),
	}


static func _over_words(tx: Dictionary, own: Dictionary) -> void:
	for k: Variant in own:
		if own[k] is Dictionary and tx.get(k) is Dictionary:
			_over_words(tx[k] as Dictionary, own[k] as Dictionary)
		else:
			tx[k] = own[k].duplicate(true) if own[k] is Dictionary or own[k] is Array else own[k]


## The boss `def` in the hall that was made for him: the hall's strokes and phases in place of his own; `event` is the rest (LordEvent).
static func in_hall(def: Dictionary) -> Dictionary:
	var out := def.duplicate()
	var h: Dictionary = def.hall
	for k: String in ["strokes", "phases", "endings", "band_k"]:
		if h.has(k):
			out[k] = h[k]
	out["event"] = h
	out.erase("hall")
	return out


## The measure of a lord's fight in his hall (the lead, 30 December 2026): learn, use, change. Every part has a move of its own, that comes
## at least twice before the part can end; no two parts that follow one another have the same; and each names something he can do there.
static func learn_use_change(def: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var h: Dictionary = def.get("hall", {})
	var before := ""
	for i in (h.get("phases", []) as Array).size():
		var p: Dictionary = h.phases[i]
		var own := String(p.get("own", ""))
		var at := "%s/%d" % [String(def.get("id", "")), i + 1]
		if own == "":
			out.append("no_move_of_its_own:" + at)
			continue
		if int(p.get("shows", 0)) < 2:
			out.append("shown_only_once:" + at)
		if own == before:
			out.append("nothing_changes:" + at)
		before = own
		var can := (p.get("strokes", []) as Array).has(own) or (own == "charge" and bool(p.get("charge", false))) or (own == "pass" and bool(p.get("flies", false))) \
			or (own == "swings_over" and bool(p.get("quays", false))) or (own == "breath" and h.has("breath")) or (own == "sets_a_pod" and h.has("pod")) or (own == "writes" and h.has("line")) or (own == "snuff" and h.has("snuff")) or (own == "from_the_sheet" and h.has("sheet")) or (own == "foreseen" and h.has("look"))
		if not can:
			out.append("cannot_do_it_there:%s:%s" % [at, own])
	return out


static func words_in_hall(tx: Dictionary) -> Dictionary:
	var out := tx.duplicate()
	var h: Dictionary = tx.get("hall", {})
	for k: String in ["phases", "cues", "intro"]:
		if h.has(k):
			out[k] = h[k]
	out["hall"] = h
	for k: String in ["tells", "signs", "answer", "weakness"]:
		out[k] = (tx.get(k, {}) as Dictionary).merged(h.get(k, {}), true)
	return out


## A line of the card's boss: `path` is "intro", "phases/2", "tells/heavy", "weakness/record", "endings/rest/done", ...;
## falls back to the theme's generic line of the same path. Tokens filled from the card and `extra`.
static func line(c: Dictionary, path: String, extra: Dictionary = {}, T: Dictionary = {}) -> String:
	var v: Variant = _walk(c.get("tx", {}), path)
	if v == null or (v is String and String(v) == ""):
		v = _walk((T if not T.is_empty() else text()).get("generic", {}), path)
	if not (v is String):
		return ""
	var vals := {"name": String(c.get("name", "")), "given": String(c.get("given", "")), "body": String(c.get("body", "")),
		"place": String(c.get("place", "")), "near": String(c.get("near", ""))}
	vals.merge(extra, true)
	return _fill(String(v), vals)


## What one would call a lord's relic when he speaks of it: "crown" for "Oathkeeper Sovereign Crown of ..." ("" for one without a word; its
## whole name stands in the pack).
static func plain_thing(relic: String) -> String:
	var words: Dictionary = (text().get("generic", {}) as Dictionary).get("things", {})
	for noun: String in words:
		if relic.contains(noun):
			return String(words[noun])
	return ""


## What stands on the slayer's page of the lord of `plan` ("" for one without words of his own).
static func fallen_page(plan: Dictionary, near: Dictionary) -> String:
	var c := card(plan, near)
	return line(c, "fallen/page") if not c.is_empty() else ""


static func _walk(root: Variant, path: String) -> Variant:
	var cur: Variant = root
	for part: String in path.split("/"):
		if cur is Dictionary:
			cur = (cur as Dictionary).get(part, null)
		elif cur is Array and part.is_valid_int() and int(part) < (cur as Array).size():
			cur = (cur as Array)[int(part)]
		else:
			return null
	return cur


static func _fill(s: String, vals: Dictionary) -> String:
	var out := s
	for k: String in vals:
		out = out.replace("{%s}" % k, String(vals[k]))
	return out


## What a body of `health` (already x hp_k) and plain blow `damage` brings to the boss fight of a site of `site_tier`:
## {health, damage} kept inside rules.body_band, so a rat's body is a fight and a wyrm's can be won.
static func body_band(health: float, damage: float, site_tier: int, R: Dictionary = {}) -> Dictionary:
	var B: Dictionary = (R if not R.is_empty() else rules()).get("body_band", {})
	var out := {health = health, damage = damage}
	for k: String in ["health", "damage"]:
		var rows: Array = B.get(k, [])
		if not rows.is_empty():
			var row: Array = rows[clampi(site_tier, 1, rows.size()) - 1]
			out[k] = clampf(float(out[k]), float(row[0]), float(row[1]))
	return out


# ------------------------------------------------------------------ fair arena

## Is the boss room of `built` a fair arena? Against data/dungeons/play_space.json (boss_clear: the clear width;
## boss_h_min: the clear height) and the walk flood `reach` (volume-local stand cells): the room box is at least
## boss_clear_m across and the disc of half that round its middle is mostly walkable. An unfair room keeps the fight
## but drops the room actions that need floor (arena.drop_when_tight): {ok, across_m, h_m, share, drop}.
## `stands_m`: how high he stands at his tallest (of_body "needs"; 0: nobody has said). A hall under it is low too: a place
## entered before its hall was raised keeps the old one, and the fight goes on there without what would need the height.
static func arena(built: Dictionary, room_id: String, reach: Dictionary, R: Dictionary = {}, stands_m := 0.0) -> Dictionary:
	var A: Dictionary = (R if not R.is_empty() else rules()).get("arena", {})
	var room: Dictionary = (built.get("rooms", {}) as Dictionary).get(room_id, {})
	if room.is_empty():
		return {ok = false, across_m = 0.0, h_m = 0.0, share = 0.0, drop = A.get("drop_when_tight", []), why = "no_room"}
	var origin: Vector3i = built.get("origin", Vector3i.ZERO)
	var lo: Vector3i = (room.lo as Vector3i) - origin
	var hi: Vector3i = (room.hi as Vector3i) - origin
	var across := float(mini(hi.x - lo.x, hi.z - lo.z)) / 16.0
	var h := float(hi.y - int(room.get("floor_y", lo.y + origin.y)) + origin.y) / 16.0 if room.has("floor_y") else float(hi.y - lo.y) / 16.0
	var need := float(A.get("boss_clear_m", 12.0))
	var cx := (lo.x + hi.x) / 2
	var cz := (lo.z + hi.z) / 2
	var r_vox := int(need * 0.5 * 16.0 * 0.5)          # half the clear radius: the middle that must be floor
	var fy := int(room.get("floor_y", lo.y + origin.y)) - origin.y
	var have := 0
	var total := 0
	for z in range(cz - r_vox, cz + r_vox + 1, 4):
		for x in range(cx - r_vox, cx + r_vox + 1, 4):
			if (x - cx) * (x - cx) + (z - cz) * (z - cz) > r_vox * r_vox:
				continue
			total += 1
			for dy in range(-3, 7):
				if reach.has(Vector3i(x, fy + dy, z)):
					have += 1
					break
	var share := float(have) / float(maxi(1, total))
	var high := maxf(float(A.get("boss_h_min_m", 4.0)), stands_m)
	var ok := across >= need * 0.999 and h >= high * 0.999 and share >= float(A.get("reach_share_min", 0.45))
	return {ok = ok, across_m = across, h_m = h, share = snappedf(share, 0.01), drop = [] if ok else A.get("drop_when_tight", []),
		why = "" if ok else ("narrow" if across < need * 0.999 else ("low" if h < high * 0.999 else "cluttered"))}


## What a creature's own file says of its body in a fight, metres at size 1: "reach" {plain, heavy, sweep}, how far each of
## its blows is drawn from its middle; "needs" {high, half}, its tallest moment and its widest to a side. {} for a body whose
## file says nothing, and while MonsterLook has no such word (it comes with the bosses' bodies).
static var look: Object = null            # (tests put their own in)

static func of_body(what: String, creature: String) -> Dictionary:
	var src: Object = look if look != null else (MonsterLook as Object)
	if creature == "" or src == null:
		return {}
	var known := src.has_method(StringName(what))
	if src is GDScript:
		known = (src as GDScript).get_script_method_list().any(func(m: Dictionary) -> bool: return String(m.name) == what)
	var v: Variant = src.call(StringName(what), creature) if known else {}
	return v if v is Dictionary else {}


## A name and an epithet are drawn apart and said together: no word of weight may stand in both ("Physician Ibb Tansley the Black Physician").
static func said_twice(id: String, names: Array, epithets: Array) -> Array[String]:
	var errs: Array[String] = []
	for n: Variant in names:
		var words := Array(String(n).to_lower().split(" ")).filter(func(w: String) -> bool: return w.length() > 3)
		for e: Variant in epithets:
			for w: String in String(e).to_lower().split(" "):
				if words.has(w):
					errs.append("%s:said_twice:%s %s" % [id, String(n), String(e)])
	return errs


# ------------------------------------------------------------------ lint

## Every fault in the boss data `D` and its theme text `T` (empty = sound). `species`: the monster species ids that
## exist (a body that is not one is a fault); `kinds`: the dungeon kind ids that exist, and `pending`: kind ids
## another part is adding (a boss may wait for one of those, never for an unknown one).
## A lord bears no name of somebody whom the player knows by hand (data/names/canon.json): neither the first name nor the last. (The lord
## of the blight was once Maud Harrow, who keeps his mare.)
static func namesakes(id: String, names: Array) -> Array[String]:
	var out: Array[String] = []
	var C: Dictionary = NamesT.canon()
	var known := {}
	for p: Variant in C.get("people", []):
		var w := Array(String(p).split(" ")).filter(func(x: String) -> bool: return not (C.get("titles", []) as Array).has(x))
		if not w.is_empty():
			known[w[0]] = p
			known[w[-1]] = p
	for n: Variant in names:
		for w2: String in String(n).split(" "):
			if known.has(w2) and not (C.get("titles", []) as Array).has(w2):
				out.append("%s:namesake:%s:%s" % [id, n, known[w2]])
	return out


static func lint(D: Dictionary, T: Dictionary, species: Dictionary = {}, kinds: Dictionary = {}, pending: Array = []) -> Array[String]:
	var errs: Array[String] = []
	var R: Dictionary = D.get("rules", {})
	var sigs: Dictionary = R.get("signatures", {})
	var endk: Array = (R.get("endings", {}) as Dictionary).get("kinds", [])
	var endr: Array = (R.get("endings", {}) as Dictionary).get("results", [])
	var cap := int((R.get("endings", {}) as Dictionary).get("cost_cp_max", 400))
	var bosses: Array = D.get("bosses", [])
	if bosses.size() < MIN_BOSSES:
		errs.append("too_few_bosses:%d" % bosses.size())
	var seen := {}
	var TB: Dictionary = (T.get("bosses", {}) as Dictionary).duplicate()
	bosses = bosses.duplicate()
	for h_v: Variant in D.get("bosses", []):                  # a hall made for him is a fight of its own, held to the same rules
		if h_v is Dictionary and (h_v as Dictionary).has("hall"):
			var hid := String((h_v as Dictionary).id) + "@hall"
			errs.append_array(learn_use_change(h_v))
			bosses.append(in_hall(h_v).merged({id = hid, body = "boss_" + hid}, true))
			TB[hid] = words_in_hall(TB.get(String((h_v as Dictionary).id), {}))
	for b_v: Variant in bosses:
		var b: Dictionary = b_v if b_v is Dictionary else {}
		var id := String(b.get("id", ""))
		if id == "" or seen.has(id):
			errs.append("bad_or_repeated_id:%s" % id)
			continue
		seen[id] = true
		var strokes: Dictionary = b.get("strokes", {})
		for sk: String in strokes:
			var st: Dictionary = strokes[sk]
			var c := float(st.get("cone_deg", 0.0))
			if float(st.get("windup_k", 1.0)) < 0.6 or float(st.get("damage_k", 1.0)) > 2.0 or c < 0.0 or c > 360.0 or absf(float(st.get("reach_add_m", 0.0))) > (2.5 if float(st.get("windup_k", 1.0)) >= 1.6 else 1.5):      # (a long reach only for a slow stroke: a pillar in his hands)
				errs.append("%s:stroke_%s_unfair_numbers" % [id, sk])
			if st.has("tolls") and (int(st.tolls) < 3 or float(st.get("toll_s", 0.0)) < 0.4 or String(st.get("read", "")) != "parry"):
				errs.append("%s:stroke_%s_uncountable" % [id, sk])
			# every stroke has an answer: a guard, a step off its line, or a step out of its reach
			if bool(st.get("guard_break", false)) and (c <= 0.0 or c > 200.0) and float(st.get("reach_add_m", 0.0)) > 0.0:
				errs.append("%s:stroke_%s_no_answer" % [id, sk])
			var tq: Dictionary = TB.get(id, {})
			if String((tq.get("tells", {}) as Dictionary).get(sk, "")) == "" or String((tq.get("answer", {}) as Dictionary).get(sk, "")) == "":
				errs.append("%s:text_no_stroke:%s" % [id, sk])
		if String(b.get("host", "")) == "" and (b.get("kinds", []) as Array).is_empty() and (b.get("factions", []) as Array).is_empty():
			errs.append("%s:keyed_by_nothing" % id)
		for k: Variant in b.get("kinds", []):
			if not kinds.is_empty() and not kinds.has(String(k)) and not pending.has(String(k)):
				errs.append("%s:unknown_kind:%s" % [id, String(k)])
		if (b.get("bodies", []) as Array).is_empty():
			errs.append("%s:no_bodies" % id)
		for sp: Variant in b.get("bodies", []):
			if not species.is_empty() and not species.has(String(sp)):
				errs.append("%s:unknown_body:%s" % [id, String(sp)])
		var hp_k := float(b.get("hp_k", 1.0))
		if b.has("body") and String(b.body) != "boss_" + id:
			errs.append("%s:body_not_its_own:%s" % [id, String(b.body)])      # nobody shares one
		if hp_k < 1.0 or hp_k > float(R.get("hp_k_max", 4.0)):
			errs.append("%s:hp_k_out_of_band" % id)
		var ph: Array = b.get("phases", [])
		if ph.size() < 2 or ph.size() > 3:
			errs.append("%s:phases_not_2_or_3" % id)
		var reads := {}
		for p_v: Variant in ph:
			for k: String in ["sig", "sig2"]:
				var sid := String((p_v as Dictionary).get(k, "")) if p_v is Dictionary else ""
				if sid != "":
					reads[String((strokes.get(sid, sigs.get(sid, {})) as Dictionary).get("read", ""))] = true
					if k == "sig2" and not sigs.has(sid) and not strokes.has(sid):
						errs.append("%s:unknown_second_signature:%s" % [id, sid])
			for sq: Variant in (p_v as Dictionary).get("strokes", []) if p_v is Dictionary else []:
				reads[String((strokes.get(String(sq), {}) as Dictionary).get("read", ""))] = true
		for want: String in ["parry", "dodge"]:
			if not reads.has(want):
				errs.append("%s:no_%s_read" % [id, want])
		for i in ph.size():
			var fe: Dictionary = (ph[i] as Dictionary).get("feint", {}) if ph[i] is Dictionary else {}
			if fe.is_empty():
				continue
			if bool(b.get("beginner", false)):
				errs.append("%s:phase_%d_feint_on_a_beginners_boss" % [id, i])
			var row: Dictionary = ph[i]
			var shown: Array = [String(row.get("sig", "")), String(row.get("sig2", ""))] if (row.get("strokes", []) as Array).is_empty() else row.strokes
			var into := String(fe.get("into", ""))
			var gone := sigs if (row.get("strokes", []) as Array).is_empty() else strokes
			if i == 0 or not shown.has(String(fe.get("of", ""))) or not gone.has(into) or into in ["gaze", String(fe.get("of", ""))] or String(fe.get("of", "")) == "gaze":
				errs.append("%s:phase_%d_feint_unknown" % [id, i])
			if fe.has("reach_m") and (float(fe.reach_m) < 0.5 or float(fe.reach_m) > 8.0) or fe.has("cone_deg") and (float(fe.cone_deg) < 60.0 or float(fe.cone_deg) > 360.0):
				errs.append("%s:phase_%d_feint_reach" % [id, i])
			if float(fe.get("turns_s", 0.0)) < float((R.get("feint", {}) as Dictionary).get("turns_min_s", 0.6)):
				errs.append("%s:phase_%d_feint_too_late" % [id, i])
		var last := 2.0
		for i in ph.size():
			var p: Dictionary = ph[i] if ph[i] is Dictionary else {}
			var at := float(p.get("at", -1.0))
			if (i == 0 and not is_equal_approx(at, 1.0)) or at >= last or at <= 0.0:
				errs.append("%s:phase_%d_threshold" % [id, i])
			last = at
			for sq: Variant in p.get("strokes", []):
				if not strokes.has(String(sq)):
					errs.append("%s:phase_%d_unknown_stroke:%s" % [id, i, String(sq)])
			if (p.get("strokes", []) as Array).is_empty() and not sigs.has(String(p.get("sig", ""))) and not strokes.has(String(p.get("sig", ""))):      # (a stroke of his own may take a signature's turn)
				errs.append("%s:phase_%d_unknown_signature:%s" % [id, i, String(p.get("sig", ""))])
			for ra: Variant in p.get("room", []):
				if not ROOM_ACTIONS.has(String(ra)):
					errs.append("%s:phase_%d_unknown_room_action:%s" % [id, i, String(ra)])
			if float(p.get("windup_k", 1.0)) < 0.6 or float(p.get("damage_k", 1.0)) > 2.0:
				errs.append("%s:phase_%d_unfair_numbers" % [id, i])
		var wk: Dictionary = b.get("weakness", {})
		var from: Array = wk.get("from", [])
		if from.is_empty():
			errs.append("%s:weakness_not_learnable" % id)
		for s: Variant in from:
			if not SOURCES.has(String(s)):
				errs.append("%s:unknown_source:%s" % [id, String(s)])
		if not DTYPES.has(String(wk.get("dtype", ""))):
			errs.append("%s:unknown_dtype:%s" % [id, String(wk.get("dtype", ""))])
		if String(wk.get("dtype", "")) == "" and not bool(wk.get("open", false)):
			errs.append("%s:weakness_changes_nothing" % id)
		var ends := {}
		for e_v: Variant in b.get("endings", []):
			var e: Dictionary = e_v if e_v is Dictionary else {}
			var eid := String(e.get("id", ""))
			if eid == "" or ends.has(eid):
				errs.append("%s:bad_ending_id:%s" % [id, eid])
			ends[eid] = true
			if not endk.has(String(e.get("kind", ""))):
				errs.append("%s:%s:unknown_ending_kind" % [id, eid])
			if not endr.has(String(e.get("result", ""))):
				errs.append("%s:%s:unknown_ending_result" % [id, eid])
			if absi(int(e.get("cost_cp", 0))) > cap:
				errs.append("%s:%s:cost_over_cap" % [id, eid])
			if int(e.get("from_phase", 0)) >= ph.size() and ph.size() > 0:
				errs.append("%s:%s:from_phase_never_comes" % [id, eid])
		# the theme's words
		var tx: Dictionary = TB.get(id, {})
		if tx.is_empty():
			errs.append("%s:no_text" % id)
			continue
		if String(tx.get("intro", "")) == "":
			errs.append("%s:text_no_intro" % id)
		if (tx.get("phases", []) as Array).size() != ph.size():
			errs.append("%s:text_phases_count" % id)
		if (tx.get("cues", []) as Array).size() != ph.size():
			errs.append("%s:text_cues_count" % id)
		for i in ph.size():
			var sg := String((ph[i] as Dictionary).get("sig", ""))
			if not ((ph[i] as Dictionary).get("strokes", []) as Array).is_empty():
				sg = ""
			if sg != "" and String((tx.get("tells", {}) as Dictionary).get(sg, "")) == "":
				errs.append("%s:text_no_tell:%s" % [id, sg])
			if sg != "" and String((tx.get("answer", {}) as Dictionary).get(sg, "")) == "":
				errs.append("%s:text_no_answer:%s" % [id, sg])
			var sg2 := String((ph[i] as Dictionary).get("sig2", ""))
			if sg2 != "" and (String((tx.get("tells", {}) as Dictionary).get(sg2, "")) == "" or String((tx.get("answer", {}) as Dictionary).get(sg2, "")) == ""):
				errs.append("%s:text_no_tell:%s" % [id, sg2])
			if i > 0 and String((tx.get("phases", []) as Array)[i] if i < (tx.get("phases", []) as Array).size() else "") == "":
				errs.append("%s:text_no_phase_line:%d" % [id, i])
		if bool(b.get("named", false)) and ((tx.get("names", []) as Array).is_empty() or (tx.get("epithets", []) as Array).is_empty()):
			errs.append("%s:named_without_names" % id)
		if not id.ends_with("@hall"):
			errs.append_array(namesakes(id, tx.get("names", [])))
			errs.append_array(said_twice(id, tx.get("names", []), tx.get("epithets", [])))
		for s: Variant in from:
			if String((tx.get("weakness", {}) as Dictionary).get(String(s), "")) == "":
				errs.append("%s:text_no_weakness_line:%s" % [id, String(s)])
		if String((tx.get("weakness", {}) as Dictionary).get("known", "")) == "":
			errs.append("%s:text_no_known_line" % id)
		if from.has("record") and String(tx.get("what", "")) == "":
			errs.append("%s:text_record_without_what" % id)
		if from.has("survivor") and String(tx.get("who", "")) == "":
			errs.append("%s:text_survivor_without_who" % id)
		for eid: String in ends:
			var et: Dictionary = (tx.get("endings", {}) as Dictionary).get(eid, {})
			for f: String in ["prompt", "done", "talk", "deed"]:
				if String(et.get(f, "")) == "":
					errs.append("%s:text_ending_%s_no_%s" % [id, eid, f])
		if String(tx.get("slain", "")) == "":
			errs.append("%s:text_no_slain" % id)
		var fa: Variant = b.get("fall", null)
		if not (fa is Dictionary) or not String((fa as Dictionary).get("people", "?")) in ["", "fall", "run"]:
			errs.append("%s:no_fall" % id)
		else:
			for f: String in ["town", "page"] + (["people"] if String(fa.people) != "" else []):
				if String((tx.get("fallen", {}) as Dictionary).get(f, "")) == "":
					errs.append("%s:text_no_fallen_%s" % [id, f])
	return errs


## Every species id of the monster data (for lint).
static func species_ids() -> Dictionary:
	var v: Variant = DataRoot.load_json(SPECIES_REL)
	return (v as Dictionary).get("species", {}) if v is Dictionary else {}
