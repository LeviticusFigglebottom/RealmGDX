class_name TownArena
extends RefCounted
## Cloud CT: the arena part (docs/cloud/ct/TOWN_LIFE.md section 4). Bouts by class every afternoon; fight nights with a
## team fight, a beast and a title bout; a bookmaker's book on every bout; a named champion who holds the title until
## beaten; and a ring the player can step into once a day: a short round-by-round duel (the kind's `arena.duel.moves`)
## against a fighter whose habit is readable from their record. Every word and number is the kind file's `arena`
## object (any kind with one runs this part); this file names no noun.
##
## World-shared state is derived, not stored: the town's stable of fighters (roster) from the seed and the town's sid;
## each day's bill and every bout's result from the seed, the sid, the day and the bout (STREAM_TWN_ARENA), so a
## result is the same whether or not anybody bet; the fighters' records and form from the season's bouts so far
## (replayed from the season's first day); the champion from a chain of title nights. The player's own record is
## TownLifeLog.part(slot, "arena"):
##   towns   sid -> {w, l, cls {class id: wins}, sponsor (bid), sponsor_name}
##   titles  sid -> {holder ("you" or a fighter id), since (day)}: the chain's anchor once the player changed it
##   bets    [{sid, day, n, side ("a"|"b"), stake, pay_bp, p_bp, title (bool), who (the side's names)}]: open bets
##           (settled and dropped once fought)
##   fought  the day of the player's last bout (one a day)
##   duel    {} or the bout in progress (new_duel)
## Bounded (VISION 2.1): one bout a day, purses and stakes capped by the town's wealth, a champion's strength decays
## with time held so titles change hands, and a player champion must defend within `champion.defend_within` days.

const PART := "arena"
const BP := 10000
const YOU := "you"
const TITLE_N := 31
const STREAM := RealmRng.STREAM_TWN_ARENA

static var _roster_cache: Dictionary = {}
static var _season_cache: Dictionary = {}
static var _chain_cache: Dictionary = {}


# ------------------------------------------------------------------ data

## The `arena` object of a business's kind ({} when the kind has none).
static func cfg_of(biz: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return TownCatalog.kind(String(biz.get("kind", ""))).get(PART, {}) as Dictionary


## The arena's culture row for a town's culture id or style family (through `culture_alias`), {} when none.
static func culture_row(cfg: Dictionary, culture: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c: Dictionary = cfg.get("culture", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_arena.gd culture_row:44")
	var al: Dictionary = cfg.get("culture_alias", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_arena.gd culture_row:45")
	var key := String(al.get(culture, culture))
	zzt = LoadTrace.zz(zzt, "town_arena.gd culture_row:46")
	return c.get(key, {}) as Dictionary


static func culture_key(biz: Dictionary, cfg: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	for k: String in [String(biz.get("culture", "")), String(biz.get("family", ""))]:
		if k != "" and not culture_row(cfg, k).is_empty():
			return k
	zzt = LoadTrace.zz(zzt, "town_arena.gd culture_key:53")
	return ""


static func w(cfg: Dictionary, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((cfg.get("words", {}) as Dictionary).get(key, ""))


static func class_ids(cfg: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd class_ids:62")
	for c_v: Variant in (cfg.get("classes", []) as Array):
		out.append(String((c_v as Dictionary).get("id", "")))
	zzt = LoadTrace.zz(zzt, "town_arena.gd class_ids:64")
	return out


static func class_row(cfg: Dictionary, cls: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for c_v: Variant in (cfg.get("classes", []) as Array):
		if String((c_v as Dictionary).get("id", "")) == cls:
			return c_v
	zzt = LoadTrace.zz(zzt, "town_arena.gd class_row:71")
	return {}


static func class_words(cfg: Dictionary, culture: String, cls: String) -> String:
	var zzt := Time.get_ticks_usec()
	var cw: Variant = (culture_row(cfg, culture).get("classes", {}) as Dictionary).get(cls, null)
	zzt = LoadTrace.zz(zzt, "town_arena.gd class_words:76")
	return String(cw) if cw != null else String(class_row(cfg, cls).get("words", cls))


static func beasts_of(cfg: Dictionary, culture: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var b: Variant = culture_row(cfg, culture).get("beasts", null)
	zzt = LoadTrace.zz(zzt, "town_arena.gd beasts_of:81")
	return b as Array if b is Array and not (b as Array).is_empty() else cfg.get("beasts", []) as Array


static func move_words(cfg: Dictionary, culture: String, mv: String) -> String:
	var zzt := Time.get_ticks_usec()
	var mw: Variant = (culture_row(cfg, culture).get("moves", {}) as Dictionary).get(mv, null)
	zzt = LoadTrace.zz(zzt, "town_arena.gd move_words:86")
	return String(mw) if mw != null else String(((cfg.get("words", {}) as Dictionary).get("move_words", {}) as Dictionary).get(mv, mv))


static func town_ent(sid: String) -> int:
	var zzt := Time.get_ticks_usec()
	return absi(("%s:%s" % [PART, sid]).hash())


static func _wi(cfg: Dictionary, key: String, wealth: int) -> int:
	var zzt := Time.get_ticks_usec()
	var a: Array = cfg.get(key, [0]) as Array
	zzt = LoadTrace.zz(zzt, "town_arena.gd _wi:95")
	return int(a[clampi(wealth, 0, a.size() - 1)]) if not a.is_empty() else 0


# ------------------------------------------------------------------ the calendar

static func week_day(cfg: Dictionary, day: int) -> int:
	var zzt := Time.get_ticks_usec()
	return posmod(day, maxi(1, int(cfg.get("week", 7))))


static func is_fight_night(cfg: Dictionary, day: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return _has_int(cfg.get("fight_nights", []) as Array, week_day(cfg, day))


static func is_title_night(cfg: Dictionary, day: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return week_day(cfg, day) == int(cfg.get("title_night", -1))


static func is_unarmed_night(cfg: Dictionary, day: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return _has_int(cfg.get("unarmed_nights", []) as Array, week_day(cfg, day))


## JSON numbers load as floats: an int list test that does not care.
static func _has_int(a: Array, v: int) -> bool:
	var zzt := Time.get_ticks_usec()
	for x: Variant in a:
		if int(x) == v:
			return true
	zzt = LoadTrace.zz(zzt, "town_arena.gd _has_int:121")
	return false


static func night_key(cfg: Dictionary, day: int) -> String:
	var zzt := Time.get_ticks_usec()
	if is_fight_night(cfg, day):
		return "night_fight"
	zzt = LoadTrace.zz(zzt, "town_arena.gd night_key:127")
	if is_unarmed_night(cfg, day):
		return "night_unarmed"
	zzt = LoadTrace.zz(zzt, "town_arena.gd night_key:129")
	return "night_day"


static func bout_hour(cfg: Dictionary, n: int) -> float:
	var zzt := Time.get_ticks_usec()
	return float(cfg.get("first_bout_hour", 15)) + float(n) * float(cfg.get("bout_gap_h", 1))


# ------------------------------------------------------------------ the roster

## The town's stable of fighters: [{id, name, class, power, habit, bw, bl}], classes in turn, seeded by the town.
static func roster(seed: int, sid: String, cfg: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var n := int(cfg.get("roster_size", 16))
	zzt = LoadTrace.zz(zzt, "town_arena.gd roster:141")
	var key := "%d:%s:%d" % [seed, sid, n]
	zzt = LoadTrace.zz(zzt, "town_arena.gd roster:142")
	if _roster_cache.has(key):
		return _roster_cache[key]
	zzt = LoadTrace.zz(zzt, "town_arena.gd roster:144")
	var ent := town_ent(sid)
	zzt = LoadTrace.zz(zzt, "town_arena.gd roster:145")
	var classes := class_ids(cfg)
	zzt = LoadTrace.zz(zzt, "town_arena.gd roster:146")
	var habits: Array = (cfg.get("habits", {}) as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "town_arena.gd roster:147")
	habits.sort()
	zzt = LoadTrace.zz(zzt, "town_arena.gd roster:148")
	var eps: Array = cfg.get("epithets", []) as Array
	zzt = LoadTrace.zz(zzt, "town_arena.gd roster:149")
	var given: Array = TownModel._names_pool()[0] as Array
	zzt = LoadTrace.zz(zzt, "town_arena.gd roster:150")
	var pw: Array = cfg.get("power", [35, 80]) as Array
	zzt = LoadTrace.zz(zzt, "town_arena.gd roster:151")
	var br: Array = cfg.get("base_record", [0, 15]) as Array
	zzt = LoadTrace.zz(zzt, "town_arena.gd roster:152")
	var used: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_arena.gd roster:153")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd roster:154")
	for i in n:
		var nm := ""
		for t in 12:
			var g := String(RealmRng.pick_from(given, seed, ent, STREAM, 0x100 + i, t * 2))
			var e := String(RealmRng.pick_from(eps, seed, ent, STREAM, 0x100 + i, t * 2 + 1)) if not eps.is_empty() else ""
			nm = (g + " " + e).strip_edges()
			if not used.has(nm):
				break
		used[nm] = true
		out.append({"id": "f%d" % i, "name": nm, "class": String(classes[i % maxi(1, classes.size())]) if not classes.is_empty() else "",
			"power": RealmRng.draw_int_range(seed, ent, STREAM, 0x200 + i, 0, int(pw[0]), int(pw[1])),
			"habit": String(RealmRng.pick_from(habits, seed, ent, STREAM, 0x200 + i, 1)) if not habits.is_empty() else "",
			"bw": RealmRng.draw_int_range(seed, ent, STREAM, 0x200 + i, 2, int(br[0]), int(br[1])),
			"bl": RealmRng.draw_int_range(seed, ent, STREAM, 0x200 + i, 3, int(br[0]), int(br[1]))})
	zzt = LoadTrace.zz(zzt, "town_arena.gd roster:168")
	_roster_cache[key] = out
	zzt = LoadTrace.zz(zzt, "town_arena.gd roster:169")
	return out


static func fighter(seed: int, sid: String, cfg: Dictionary, fid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for f: Dictionary in roster(seed, sid, cfg):
		if String(f["id"]) == fid:
			return f
	zzt = LoadTrace.zz(zzt, "town_arena.gd fighter:176")
	return {}


# ------------------------------------------------------------------ strength and the book

## A fighter's strength today: power times their form (the last `form_len` results, +1 a win, -1 a loss).
static func strength(f: Dictionary, form: Array, cfg: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	var s := 0
	zzt = LoadTrace.zz(zzt, "town_arena.gd strength:184")
	for r: Variant in form:
		s += int(r)
	zzt = LoadTrace.zz(zzt, "town_arena.gd strength:186")
	return float(int(f.get("power", 50))) * (1.0 + float(int(cfg.get("form_bp", 400)) * s) / float(BP))


## Side a's chance against side b (strengths summed, the scale widened by the side's size).
static func p_win(sa: float, sb: float, size: int, cfg: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	var sc := float((cfg.get("odds", {}) as Dictionary).get("scale", 14.0)) * sqrt(float(maxi(1, size)))
	zzt = LoadTrace.zz(zzt, "town_arena.gd p_win:192")
	return 1.0 / (1.0 + exp(-(sa - sb) / sc))


## The book's return per stake in basis points (stake included) for a side with chance `p`: fair odds less the
## bookmaker's margin, inside min/max_payout_bp. Over both sides the book's implied chances sum to 1 + margin.
static func payout_bp(p: float, cfg: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var o: Dictionary = cfg.get("odds", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_arena.gd payout_bp:199")
	var m := 1.0 + float(int(o.get("margin_bp", 1000))) / float(BP)
	zzt = LoadTrace.zz(zzt, "town_arena.gd payout_bp:200")
	var raw := float(BP) / (maxf(p, 0.001) * m)
	zzt = LoadTrace.zz(zzt, "town_arena.gd payout_bp:201")
	return clampi(int(floor(raw)), int(o.get("min_payout_bp", 10500)), int(o.get("max_payout_bp", 80000)))


## The result of bout `n` of `day` (side a won?): drawn on the town, the day and the bout, against p (in bp).
static func a_won(seed: int, sid: String, day: int, n: int, p_bp: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return RealmRng.draw_f01(seed, town_ent(sid), STREAM, day * 64 + n, 7) * float(BP) < float(p_bp)


# ------------------------------------------------------------------ the season: records and form

## {rec {fid: [w, l]}, form {fid: [..]}} at the start of `day`, replayed from the season's first day.
static func season_state(seed: int, sid: String, day: int, cfg: Dictionary, culture: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sd := maxi(1, int(cfg.get("season_days", 28)))
	zzt = LoadTrace.zz(zzt, "town_arena.gd season_state:214")
	var start := int(floor(float(day) / float(sd))) * sd
	zzt = LoadTrace.zz(zzt, "town_arena.gd season_state:215")
	var key := "%d:%s:%s:%d" % [seed, sid, culture, start]
	zzt = LoadTrace.zz(zzt, "town_arena.gd season_state:216")
	var c: Dictionary = _season_cache.get(key, {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_arena.gd season_state:217")
	if c.is_empty() or int(c["day"]) > day:
		var st0 := {"rec": {}, "form": {}}
		for f: Dictionary in roster(seed, sid, cfg):
			(st0["rec"] as Dictionary)[String(f["id"])] = [0, 0]
			(st0["form"] as Dictionary)[String(f["id"])] = []
		c = {"day": start, "state": st0}
	zzt = LoadTrace.zz(zzt, "town_arena.gd season_state:223")
	var st: Dictionary = c["state"]
	zzt = LoadTrace.zz(zzt, "town_arena.gd season_state:224")
	var fl := int(cfg.get("form_len", 3))
	zzt = LoadTrace.zz(zzt, "town_arena.gd season_state:225")
	var d := int(c["day"])
	zzt = LoadTrace.zz(zzt, "town_arena.gd season_state:226")
	while d < day:
		for b: Dictionary in _undercard(seed, sid, d, cfg, culture, st):
			var won := bool(b["a_won"])
			for fid: String in (b["a"] as Array):
				_note(st, fid, won, fl)
			for fid: String in (b["b"] as Array):
				_note(st, fid, not won, fl)
		d += 1
	zzt = LoadTrace.zz(zzt, "town_arena.gd season_state:234")
	c["day"] = day
	zzt = LoadTrace.zz(zzt, "town_arena.gd season_state:235")
	if _season_cache.size() > 64:
		_season_cache.clear()
	zzt = LoadTrace.zz(zzt, "town_arena.gd season_state:237")
	_season_cache[key] = c
	zzt = LoadTrace.zz(zzt, "town_arena.gd season_state:238")
	return st.duplicate(true)


static func _note(st: Dictionary, fid: String, won: bool, fl: int) -> void:
	var zzt := Time.get_ticks_usec()
	var r: Array = (st["rec"] as Dictionary).get(fid, [0, 0]) as Array
	zzt = LoadTrace.zz(zzt, "town_arena.gd _note:243")
	r[0 if won else 1] = int(r[0 if won else 1]) + 1
	zzt = LoadTrace.zz(zzt, "town_arena.gd _note:244")
	(st["rec"] as Dictionary)[fid] = r
	zzt = LoadTrace.zz(zzt, "town_arena.gd _note:245")
	var fo: Array = (st["form"] as Dictionary).get(fid, []) as Array
	zzt = LoadTrace.zz(zzt, "town_arena.gd _note:246")
	fo.append(1 if won else -1)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _note:247")
	while fo.size() > fl:
		fo.pop_front()
	zzt = LoadTrace.zz(zzt, "town_arena.gd _note:249")
	(st["form"] as Dictionary)[fid] = fo


# ------------------------------------------------------------------ the bill

## The undercard of `day` (singles, then on fight nights a team fight and a beast bout), each bout with its sides,
## strengths, side a's chance, the book's returns, its hour and its result.
static func _undercard(seed: int, sid: String, day: int, cfg: Dictionary, culture: String, st: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var ent := town_ent(sid)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _undercard:258")
	var ros := roster(seed, sid, cfg)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _undercard:259")
	var classes := class_ids(cfg)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _undercard:260")
	var fight := is_fight_night(cfg, day)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _undercard:261")
	var bouts: Dictionary = cfg.get("bouts", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_arena.gd _undercard:262")
	var n_single := int(bouts.get("fight_night" if fight else "day", 3))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _undercard:263")
	var used: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_arena.gd _undercard:264")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd _undercard:265")
	var k := day * 64
	zzt = LoadTrace.zz(zzt, "town_arena.gd _undercard:266")
	for i in n_single:
		var cls := String(classes[0]) if is_unarmed_night(cfg, day) or classes.size() == 1 \
			else String(RealmRng.pick_from(classes, seed, ent, STREAM, k + i, 1))
		var a := _pick(ros, used, cls, seed, ent, k + i, 2)
		var b := _pick(ros, used, cls, seed, ent, k + i, 3)
		out.append(_bout(seed, sid, day, out.size(), "single", cls, [a], [b], {}, cfg, st))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _undercard:272")
	if fight:
		var sizes: Array = cfg.get("team_sizes", [2]) as Array
		var sz := int(RealmRng.pick_from(sizes, seed, ent, STREAM, k + 20, 1))
		var ta: Array = []
		var tb: Array = []
		for j in sz:
			ta.append(_pick(ros, used, "", seed, ent, k + 20, 2 + j * 2))
			tb.append(_pick(ros, used, "", seed, ent, k + 20, 3 + j * 2))
		out.append(_bout(seed, sid, day, out.size(), "team", "", ta, tb, {}, cfg, st))
		var bs := beasts_of(cfg, culture)
		if not bs.is_empty():
			var beast: Dictionary = RealmRng.pick_from(bs, seed, ent, STREAM, k + 21, 1)
			var fa: Array = []
			for j in maxi(1, int(beast.get("vs", 1))):
				fa.append(_pick(ros, used, "", seed, ent, k + 21, 2 + j))
			out.append(_bout(seed, sid, day, out.size(), "beast", "", fa, [], beast, cfg, st))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _undercard:288")
	return out


static func _pick(ros: Array, used: Dictionary, cls: String, seed: int, ent: int, key: int, n: int) -> String:
	var zzt := Time.get_ticks_usec()
	var cand: Array = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd _pick:293")
	for f: Dictionary in ros:
		if not used.has(String(f["id"])) and (cls == "" or String(f["class"]) == cls):
			cand.append(String(f["id"]))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _pick:296")
	if cand.is_empty():
		for f: Dictionary in ros:
			if not used.has(String(f["id"])):
				cand.append(String(f["id"]))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _pick:300")
	if cand.is_empty():
		for f: Dictionary in ros:
			cand.append(String(f["id"]))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _pick:303")
	var id := String(RealmRng.pick_from(cand, seed, ent, STREAM, key, n))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _pick:304")
	used[id] = true
	zzt = LoadTrace.zz(zzt, "town_arena.gd _pick:305")
	return id


static func _bout(seed: int, sid: String, day: int, n: int, type: String, cls: String, a: Array, b: Array, beast: Dictionary,
		cfg: Dictionary, st: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sa := 0.0
	zzt = LoadTrace.zz(zzt, "town_arena.gd _bout:311")
	var sb := 0.0
	zzt = LoadTrace.zz(zzt, "town_arena.gd _bout:312")
	for fid: String in a:
		sa += strength(fighter(seed, sid, cfg, fid), (st.get("form", {}) as Dictionary).get(fid, []) as Array, cfg)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _bout:314")
	if beast.is_empty():
		for fid: String in b:
			sb += strength(fighter(seed, sid, cfg, fid), (st.get("form", {}) as Dictionary).get(fid, []) as Array, cfg)
	else:
		sb = float(int(beast.get("power", 60))) * float(a.size())
	zzt = LoadTrace.zz(zzt, "town_arena.gd _bout:319")
	var p := p_win(sa, sb, a.size(), cfg)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _bout:320")
	var p_bp := clampi(roundi(p * float(BP)), 1, BP - 1)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _bout:321")
	return {"n": n, "type": type, "class": cls, "a": a, "b": b, "beast": beast, "sa": sa, "sb": sb, "p_bp": p_bp,
		"pay_a": payout_bp(p, cfg), "pay_b": payout_bp(1.0 - p, cfg), "hour": bout_hour(cfg, n), "a_won": a_won(seed, sid, day, n, p_bp)}


## The day's bill: the undercard, then on a title night the title bout (the champion against a challenger; when the
## player holds the title, their defence, which is not on the book). `anchor` is the player's title record for the town.
static func bill(seed: int, sid: String, day: int, cfg: Dictionary, culture: String, anchor: Dictionary = {}) -> Array:
	var zzt := Time.get_ticks_usec()
	var st := season_state(seed, sid, day, cfg, culture)
	zzt = LoadTrace.zz(zzt, "town_arena.gd bill:329")
	var out := _undercard(seed, sid, day, cfg, culture, st)
	zzt = LoadTrace.zz(zzt, "town_arena.gd bill:330")
	if is_title_night(cfg, day):
		var ch := champion(seed, sid, day, cfg, anchor)
		var holder := String(ch["holder"])
		var chal := challenger(seed, sid, day, cfg, holder)
		var n := out.size()
		if holder == YOU:
			out.append({"n": n, "type": "defence", "class": "", "a": [YOU], "b": [chal], "beast": {}, "sa": 0.0, "sb": 0.0, "p_bp": 0,
				"pay_a": 0, "pay_b": 0, "hour": bout_hour(cfg, n), "a_won": false})
		else:
			var p_bp := title_p_bp(seed, sid, day, cfg, holder, int(ch["since"]), chal)
			var p := float(p_bp) / float(BP)
			out.append({"n": n, "type": "title", "class": "", "a": [holder], "b": [chal], "beast": {}, "sa": 0.0, "sb": 0.0, "p_bp": p_bp,
				"pay_a": payout_bp(p, cfg), "pay_b": payout_bp(1.0 - p, cfg), "hour": bout_hour(cfg, n),
				"a_won": RealmRng.draw_f01(seed, town_ent(sid), STREAM, day * 64 + TITLE_N, 7) * float(BP) < float(p_bp)})
	zzt = LoadTrace.zz(zzt, "town_arena.gd bill:344")
	return out


static func bout_of(bl: Array, n: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for b: Dictionary in bl:
		if int(b["n"]) == n:
			return b
	zzt = LoadTrace.zz(zzt, "town_arena.gd bout_of:351")
	return {}


# ------------------------------------------------------------------ the champion

## The title night's challenger: a fighter other than the holder, weighted by power, drawn on the night.
static func challenger(seed: int, sid: String, day: int, cfg: Dictionary, holder: String) -> String:
	var zzt := Time.get_ticks_usec()
	var ids: Array = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd challenger:359")
	var ws: Array = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd challenger:360")
	for f: Dictionary in roster(seed, sid, cfg):
		if String(f["id"]) != holder:
			ids.append(String(f["id"]))
			ws.append(float(int(f["power"])))
	zzt = LoadTrace.zz(zzt, "town_arena.gd challenger:364")
	var i := RealmRng.pick_weighted(ws, seed, town_ent(sid), STREAM, day * 64 + TITLE_N, 1)
	zzt = LoadTrace.zz(zzt, "town_arena.gd challenger:365")
	return String(ids[i]) if i >= 0 else ""


## The holder's chance (bp) in the title bout of `day`: their power, worn down by the days held, against the challenger's.
static func title_p_bp(seed: int, sid: String, day: int, cfg: Dictionary, holder: String, since: int, chal: String) -> int:
	var zzt := Time.get_ticks_usec()
	var cc: Dictionary = cfg.get("champion", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_arena.gd title_p_bp:371")
	var decay := minf(float(cc.get("decay_max", 0.35)), float(cc.get("decay_per_day", 0.006)) * float(maxi(0, day - since)))
	zzt = LoadTrace.zz(zzt, "town_arena.gd title_p_bp:372")
	var hp := float(int(fighter(seed, sid, cfg, holder).get("power", 50)) + int(cc.get("edge", 0))) * (1.0 - decay)
	zzt = LoadTrace.zz(zzt, "town_arena.gd title_p_bp:373")
	var cp := float(int(fighter(seed, sid, cfg, chal).get("power", 50)))
	zzt = LoadTrace.zz(zzt, "town_arena.gd title_p_bp:374")
	return clampi(roundi(p_win(hp, cp, 1, cfg) * float(BP)), 1, BP - 1)


static func _first_title_night(cfg: Dictionary, from_day: int) -> int:
	var zzt := Time.get_ticks_usec()
	var wk := maxi(1, int(cfg.get("week", 7)))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _first_title_night:379")
	return from_day + posmod(int(cfg.get("title_night", 0)) - posmod(from_day, wk), wk)


## {holder, since}: who holds the title before `day`'s title bout. From the player's anchor (or the strongest of the
## stable from day 0), each title night in between: an NPC holder defends against the night's challenger (title_p_bp);
## a player holder who has not defended within `champion.defend_within` days loses the title to that night's challenger.
static func champion(seed: int, sid: String, day: int, cfg: Dictionary, anchor: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var holder := String(anchor.get("holder", ""))
	zzt = LoadTrace.zz(zzt, "town_arena.gd champion:387")
	var since := int(anchor.get("since", 0))
	zzt = LoadTrace.zz(zzt, "town_arena.gd champion:388")
	if holder == "":
		var best := -1
		for f: Dictionary in roster(seed, sid, cfg):
			if int(f["power"]) > best:
				best = int(f["power"])
				holder = String(f["id"])
		since = 0
	zzt = LoadTrace.zz(zzt, "town_arena.gd champion:395")
	var key := "%d:%s:%s:%d:%d" % [seed, sid, holder, since, int(cfg.get("roster_size", 16))]
	zzt = LoadTrace.zz(zzt, "town_arena.gd champion:396")
	var fn := _first_title_night(cfg, since + 1)
	zzt = LoadTrace.zz(zzt, "town_arena.gd champion:397")
	var c: Dictionary = _chain_cache.get(key, {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_arena.gd champion:398")
	if not c.is_empty() and int(c["fn"]) <= day:
		holder = String(c["holder"])
		since = int(c["since"])
		fn = int(c["fn"])
	zzt = LoadTrace.zz(zzt, "town_arena.gd champion:402")
	var wk := maxi(1, int(cfg.get("week", 7)))
	zzt = LoadTrace.zz(zzt, "town_arena.gd champion:403")
	var within := int((cfg.get("champion", {}) as Dictionary).get("defend_within", 14))
	zzt = LoadTrace.zz(zzt, "town_arena.gd champion:404")
	while fn < day:
		var chal := challenger(seed, sid, fn, cfg, holder)
		if holder == YOU:
			if fn - since > within:
				holder = chal
				since = fn
		elif RealmRng.draw_f01(seed, town_ent(sid), STREAM, fn * 64 + TITLE_N, 7) * float(BP) >= float(title_p_bp(seed, sid, fn, cfg, holder, since, chal)):
			holder = chal
			since = fn
		fn += wk
	zzt = LoadTrace.zz(zzt, "town_arena.gd champion:414")
	if _chain_cache.size() > 256:
		_chain_cache.clear()
	zzt = LoadTrace.zz(zzt, "town_arena.gd champion:416")
	_chain_cache[key] = {"fn": fn, "holder": holder, "since": since}
	zzt = LoadTrace.zz(zzt, "town_arena.gd champion:417")
	return {"holder": holder, "since": since}


## The holder now: after today's title bout once its hour has passed.
static func champion_now(seed: int, sid: String, day: int, hour: float, cfg: Dictionary, culture: String, anchor: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var past := is_title_night(cfg, day) and hour >= bout_hour(cfg, title_n(cfg, culture, day))
	zzt = LoadTrace.zz(zzt, "town_arena.gd champion_now:423")
	return champion(seed, sid, day + (1 if past else 0), cfg, anchor)


## The title bout's number on `day`'s bill (after the singles, the team fight and the beast).
static func title_n(cfg: Dictionary, culture: String, day: int) -> int:
	var zzt := Time.get_ticks_usec()
	var fight := is_fight_night(cfg, day)
	zzt = LoadTrace.zz(zzt, "town_arena.gd title_n:429")
	var n := int((cfg.get("bouts", {}) as Dictionary).get("fight_night" if fight else "day", 3))
	zzt = LoadTrace.zz(zzt, "town_arena.gd title_n:430")
	if fight:
		n += 1 + (1 if not beasts_of(cfg, culture).is_empty() else 0)
	zzt = LoadTrace.zz(zzt, "town_arena.gd title_n:432")
	return n


# ------------------------------------------------------------------ the player's record

static func ensure(rec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for k: String in ["towns", "titles", "duel"]:
		if not (rec.get(k) is Dictionary):
			rec[k] = {}
	zzt = LoadTrace.zz(zzt, "town_arena.gd ensure:441")
	if not (rec.get("bets") is Array):
		rec["bets"] = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd ensure:443")
	if not rec.has("fought"):
		rec["fought"] = -1
	zzt = LoadTrace.zz(zzt, "town_arena.gd ensure:445")
	return rec


static func town_rec(rec: Dictionary, sid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	ensure(rec)
	zzt = LoadTrace.zz(zzt, "town_arena.gd town_rec:450")
	var t: Dictionary = rec["towns"]
	zzt = LoadTrace.zz(zzt, "town_arena.gd town_rec:451")
	if not (t.get(sid) is Dictionary):
		t[sid] = {"w": 0, "l": 0, "cls": {}, "sponsor": "", "sponsor_name": ""}
	zzt = LoadTrace.zz(zzt, "town_arena.gd town_rec:453")
	return t[sid]


static func anchor_of(rec: Dictionary, sid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	ensure(rec)
	zzt = LoadTrace.zz(zzt, "town_arena.gd anchor_of:458")
	var a: Variant = (rec["titles"] as Dictionary).get(sid, null)
	zzt = LoadTrace.zz(zzt, "town_arena.gd anchor_of:459")
	return {"holder": String((a as Dictionary).get("holder", "")), "since": int((a as Dictionary).get("since", 0))} if a is Dictionary else {}


# ------------------------------------------------------------------ betting

## Places a bet on bout `n` of `day`'s bill `bl` (pure; the caller takes the stake from the purse). {ok, why, bet}:
## why is bad (no such bout or not on the book), fought (its hour has come), cap (above the stake cap), short
## (cannot cover it) or twice (already a bet on it).
static func place_bet(rec: Dictionary, bl: Array, sid: String, day: int, hour: float, n: int, side: String, stake: int, cap: int,
		money: int, cfg: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	ensure(rec)
	zzt = LoadTrace.zz(zzt, "town_arena.gd place_bet:470")
	var b := bout_of(bl, n)
	zzt = LoadTrace.zz(zzt, "town_arena.gd place_bet:471")
	if b.is_empty() or int(b.get("p_bp", 0)) <= 0 or not (side in ["a", "b"]) or stake <= 0:
		return {"ok": false, "why": "bad"}
	zzt = LoadTrace.zz(zzt, "town_arena.gd place_bet:473")
	if hour >= float(b["hour"]):
		return {"ok": false, "why": "fought"}
	zzt = LoadTrace.zz(zzt, "town_arena.gd place_bet:475")
	if stake > cap:
		return {"ok": false, "why": "cap"}
	zzt = LoadTrace.zz(zzt, "town_arena.gd place_bet:477")
	if money < stake:
		return {"ok": false, "why": "short"}
	zzt = LoadTrace.zz(zzt, "town_arena.gd place_bet:479")
	for x: Dictionary in (rec["bets"] as Array):
		if String(x.get("sid", "")) == sid and int(x.get("day", -1)) == day and int(x.get("n", -1)) == n:
			return {"ok": false, "why": "twice"}
	zzt = LoadTrace.zz(zzt, "town_arena.gd place_bet:482")
	if (rec["bets"] as Array).size() >= int(cfg.get("bets_max", 40)):
		return {"ok": false, "why": "bad"}
	zzt = LoadTrace.zz(zzt, "town_arena.gd place_bet:484")
	var bet := {"sid": sid, "day": day, "n": n, "side": side, "stake": stake, "pay_bp": int(b["pay_a" if side == "a" else "pay_b"]),
		"p_bp": int(b["p_bp"]), "title": String(b["type"]) == "title"}
	zzt = LoadTrace.zz(zzt, "town_arena.gd place_bet:486")
	(rec["bets"] as Array).append(bet)
	zzt = LoadTrace.zz(zzt, "town_arena.gd place_bet:487")
	return {"ok": true, "why": "", "bet": bet}


## Settles every open bet whose bout has been fought by (`day`, `hour`): [{bet, won, ret}], dropped from the record.
static func settle_bets(rec: Dictionary, seed: int, day: int, hour: float, cfg: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	ensure(rec)
	zzt = LoadTrace.zz(zzt, "town_arena.gd settle_bets:493")
	var keep: Array = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd settle_bets:494")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd settle_bets:495")
	for x: Dictionary in (rec["bets"] as Array):
		var bd := int(x.get("day", 0))
		var n := int(x.get("n", 0))
		if bd > day or (bd == day and hour < bout_hour(cfg, n)):
			keep.append(x)
			continue
		var aw: bool
		if bool(x.get("title", false)):
			aw = RealmRng.draw_f01(seed, town_ent(String(x["sid"])), STREAM, bd * 64 + TITLE_N, 7) * float(BP) < float(int(x["p_bp"]))
		else:
			aw = a_won(seed, String(x["sid"]), bd, n, int(x["p_bp"]))
		var won := aw == (String(x.get("side", "a")) == "a")
		out.append({"bet": x, "won": won, "ret": (int(x["stake"]) * int(x["pay_bp"])) / BP if won else 0})
	zzt = LoadTrace.zz(zzt, "town_arena.gd settle_bets:508")
	rec["bets"] = keep
	zzt = LoadTrace.zz(zzt, "town_arena.gd settle_bets:509")
	return out


## Voids (refunds) the open bets on the title bout of `day` (the player fought for the title that night): the refund.
static func void_title_bets(rec: Dictionary, sid: String, day: int) -> int:
	var zzt := Time.get_ticks_usec()
	ensure(rec)
	zzt = LoadTrace.zz(zzt, "town_arena.gd void_title_bets:515")
	var keep: Array = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd void_title_bets:516")
	var refund := 0
	zzt = LoadTrace.zz(zzt, "town_arena.gd void_title_bets:517")
	for x: Dictionary in (rec["bets"] as Array):
		if String(x.get("sid", "")) == sid and int(x.get("day", -1)) == day and bool(x.get("title", false)):
			refund += int(x.get("stake", 0))
		else:
			keep.append(x)
	zzt = LoadTrace.zz(zzt, "town_arena.gd void_title_bets:522")
	rec["bets"] = keep
	zzt = LoadTrace.zz(zzt, "town_arena.gd void_title_bets:523")
	return refund


# ------------------------------------------------------------------ the player's duel

## The player's strength in a class: base_power + per_skill x the weapon family's level, plus the arena buffs running.
static func power_from(level: float, buffs: Array, cfg: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var d: Dictionary = cfg.get("duel", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_arena.gd power_from:531")
	var p := float(d.get("base_power", 32)) + float(d.get("per_skill", 0.5)) * level
	zzt = LoadTrace.zz(zzt, "town_arena.gd power_from:532")
	var bt: Dictionary = cfg.get("buffs", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_arena.gd power_from:533")
	for b: Variant in buffs:
		p += float(int(bt.get(String(b), 0)))
	zzt = LoadTrace.zz(zzt, "town_arena.gd power_from:535")
	return clampi(roundi(p), 5, 120)


## A new duel. `kind` is class, title or defend; `opp` a roster fighter.
static func new_duel(seed: int, slot: int, sid: String, day: int, cfg: Dictionary, opp: Dictionary, my_power: int, cls: String,
		kind: String, purse: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var hp := int((cfg.get("duel", {}) as Dictionary).get("hp", 10))
	zzt = LoadTrace.zz(zzt, "town_arena.gd new_duel:542")
	return {"sid": sid, "day": day, "opp": String(opp.get("id", "")), "opp_name": String(opp.get("name", "")), "opp_power": int(opp.get("power", 50)),
		"habit": String(opp.get("habit", "")), "cls": cls, "kind": kind, "my_power": my_power, "hp": hp, "opp_hp": hp, "round": 0,
		"favour": 0, "riled": false, "key": absi(("%d:%s:%d" % [slot, sid, day]).hash()), "prize": purse, "over": false, "won": false,
		"last": {}}


## The opponent's move this round: their habit's weights (a riled opponent leans riled_bonus more to riled_move).
static func opp_move(duel: Dictionary, cfg: Dictionary, seed: int) -> String:
	var zzt := Time.get_ticks_usec()
	var d: Dictionary = cfg.get("duel", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_arena.gd opp_move:551")
	var moves: Array = d.get("moves", []) as Array
	zzt = LoadTrace.zz(zzt, "town_arena.gd opp_move:552")
	var hw: Dictionary = (((cfg.get("habits", {}) as Dictionary).get(String(duel.get("habit", "")), {}) as Dictionary).get("weights", {}) as Dictionary)
	zzt = LoadTrace.zz(zzt, "town_arena.gd opp_move:553")
	var ws: Array = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd opp_move:554")
	for m: Variant in moves:
		var x := float(int(hw.get(String(m), 25)))
		if bool(duel.get("riled", false)) and String(m) == String(d.get("riled_move", "")):
			x += float(int(d.get("riled_bonus", 30)))
		ws.append(x)
	zzt = LoadTrace.zz(zzt, "town_arena.gd opp_move:559")
	var i := RealmRng.pick_weighted(ws, seed, int(duel["key"]), STREAM, int(duel["round"]), 0)
	zzt = LoadTrace.zz(zzt, "town_arena.gd opp_move:560")
	return String(moves[maxi(0, i)])


## One round: the player's move against the opponent's, through the matrix, scaled by the strengths, a glance now
## and then (both sides). Returns the round {mine, theirs, dealt, taken, fav, riled, over, won}; `duel` is updated.
static func duel_round(duel: Dictionary, mine: String, cfg: Dictionary, seed: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d: Dictionary = cfg.get("duel", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:567")
	if bool(duel.get("over", false)) or not (mine in (d.get("moves", []) as Array)):
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:569")
	var theirs := opp_move(duel, cfg, seed)
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:570")
	var row: Array = ((d.get("matrix", {}) as Dictionary).get(mine, {}) as Dictionary).get(theirs, [0, 0, 0]) as Array
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:571")
	var lim: Array = d.get("mult", [0.5, 1.7]) as Array
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:572")
	var sc := float(d.get("scale", 60.0))
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:573")
	var mp := float(int(duel["my_power"]))
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:574")
	var op := float(int(duel["opp_power"]))
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:575")
	var m_me := clampf(1.0 + (mp - op) / sc, float(lim[0]), float(lim[1]))
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:576")
	var m_op := clampf(1.0 + (op - mp) / sc, float(lim[0]), float(lim[1]))
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:577")
	var dealt := roundi(float(int(row[0])) * m_me)
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:578")
	var taken := roundi(float(int(row[1])) * m_op)
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:579")
	var gl := float(d.get("glance", 0.2))
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:580")
	var r := int(duel["round"])
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:581")
	if dealt > 0 and RealmRng.draw_f01(seed, int(duel["key"]), STREAM, r, 1) < gl:
		dealt -= 1
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:583")
	if taken > 0 and RealmRng.draw_f01(seed, int(duel["key"]), STREAM, r, 2) < gl:
		taken -= 1
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:585")
	var fav := int(row[2]) if row.size() > 2 else 0
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:586")
	var riled := row.size() > 3 and int(row[3]) != 0
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:587")
	duel["opp_hp"] = int(duel["opp_hp"]) - dealt
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:588")
	duel["hp"] = int(duel["hp"]) - taken
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:589")
	duel["favour"] = clampi(int(duel["favour"]) + fav, -10, 10)
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:590")
	duel["riled"] = riled
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:591")
	duel["round"] = r + 1
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:592")
	var over := int(duel["opp_hp"]) <= 0 or int(duel["hp"]) <= 0 or int(duel["round"]) >= int(d.get("rounds", 5))
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:593")
	var won := false
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:594")
	if over:
		var mh := int(duel["hp"])
		var oh := int(duel["opp_hp"])
		if oh <= 0 and mh <= 0:
			won = int(duel["favour"]) > 0
		else:
			won = mh > 0 and (oh <= 0 or mh > oh or (mh == oh and int(duel["favour"]) > 0))
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:601")
	duel["over"] = over
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:602")
	duel["won"] = won
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:603")
	var out := {"ok": true, "mine": mine, "theirs": theirs, "dealt": dealt, "taken": taken, "fav": fav, "riled": riled, "over": over, "won": won}
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:604")
	duel["last"] = out.duplicate()
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_round:605")
	return out


## Records a finished duel in the player's record (pure): the town's tally, the class wins, the title. Returns
## {title: "won" | "kept" | "lost" | "", class_wins (after), wins (after)}.
static func record_result(rec: Dictionary, duel: Dictionary, day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	ensure(rec)
	zzt = LoadTrace.zz(zzt, "town_arena.gd record_result:612")
	var sid := String(duel["sid"])
	zzt = LoadTrace.zz(zzt, "town_arena.gd record_result:613")
	var t := town_rec(rec, sid)
	zzt = LoadTrace.zz(zzt, "town_arena.gd record_result:614")
	var won := bool(duel.get("won", false))
	zzt = LoadTrace.zz(zzt, "town_arena.gd record_result:615")
	t["w" if won else "l"] = int(t.get("w" if won else "l", 0)) + 1
	zzt = LoadTrace.zz(zzt, "town_arena.gd record_result:616")
	var cw: Dictionary = t.get("cls", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_arena.gd record_result:617")
	if won and String(duel.get("cls", "")) != "":
		cw[String(duel["cls"])] = int(cw.get(String(duel["cls"]), 0)) + 1
	zzt = LoadTrace.zz(zzt, "town_arena.gd record_result:619")
	t["cls"] = cw
	zzt = LoadTrace.zz(zzt, "town_arena.gd record_result:620")
	var title := ""
	zzt = LoadTrace.zz(zzt, "town_arena.gd record_result:621")
	match String(duel.get("kind", "")):
		"title":
			if won:
				(rec["titles"] as Dictionary)[sid] = {"holder": YOU, "since": day}
				title = "won"
		"defend":
			if won:
				(rec["titles"] as Dictionary)[sid] = {"holder": YOU, "since": day}
				title = "kept"
			else:
				(rec["titles"] as Dictionary)[sid] = {"holder": String(duel["opp"]), "since": day}
				title = "lost"
	zzt = LoadTrace.zz(zzt, "town_arena.gd record_result:633")
	rec["fought"] = day
	zzt = LoadTrace.zz(zzt, "town_arena.gd record_result:634")
	rec["duel"] = {}
	zzt = LoadTrace.zz(zzt, "town_arena.gd record_result:635")
	return {"title": title, "class_wins": int(cw.get(String(duel.get("cls", "")), 0)), "wins": int(t["w"])}


## The purse for beating `opp_power` in a town of `wealth` (the base purse scaled by the opponent, capped), times the
## crises' purse_bp.
static func prize_for(cfg: Dictionary, wealth: int, opp_power: int, kind: String, crises: Array) -> int:
	var zzt := Time.get_ticks_usec()
	var p: int
	zzt = LoadTrace.zz(zzt, "town_arena.gd prize_for:642")
	if kind == "class":
		p = mini(_wi(cfg, "prize_cap", wealth), roundi(float(_wi(cfg, "prize", wealth)) * float(opp_power) / 50.0))
	else:
		p = _wi(cfg, "title_prize", wealth)
	zzt = LoadTrace.zz(zzt, "town_arena.gd prize_for:646")
	for c: Variant in crises:
		p = (p * int(((cfg.get("crisis", {}) as Dictionary).get(String(c), {}) as Dictionary).get("prize_bp", BP))) / BP
	zzt = LoadTrace.zz(zzt, "town_arena.gd prize_for:648")
	return maxi(0, p)


static func stake_cap(cfg: Dictionary, wealth: int) -> int:
	var zzt := Time.get_ticks_usec()
	return _wi(cfg, "stake_cap", wealth)


# ================================================================== the card (walked world)

func handle(tl: TownLife, lv: Node, biz: Dictionary, act: Dictionary, _ctx: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var page := String(act.get("page", "card"))
	zzt = LoadTrace.zz(zzt, "town_arena.gd handle:659")
	_show(tl, lv, biz, page, "")
	zzt = LoadTrace.zz(zzt, "town_arena.gd handle:660")
	return {"ok": true, "text": "", "effects": []}


func choose(tl: TownLife, lv: Node, biz: Dictionary, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var parts := id.split(":")
	zzt = LoadTrace.zz(zzt, "town_arena.gd choose:665")
	var what := parts[1] if parts.size() > 1 else ""
	zzt = LoadTrace.zz(zzt, "town_arena.gd choose:666")
	var out := {"ok": true, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_arena.gd choose:667")
	match what:
		"card", "fight", "board":
			_show(tl, lv, biz, what, "")
		"bout":
			_show_bout(tl, lv, biz, int(parts[2]) if parts.size() > 2 else -1, "")
		"bet":
			out = bet(tl, lv, biz, int(parts[2]), parts[3], int(parts[4])) if parts.size() > 4 else {"ok": false, "text": ""}
			_show(tl, lv, biz, "card", String(out.get("text", "")))
		"sign":
			out = sign_up(tl, lv, biz, parts[2] if parts.size() > 2 else "")
			_show(tl, lv, biz, "fight", String(out.get("text", "")))
		"move":
			out = duel_move(tl, lv, biz, parts[2] if parts.size() > 2 else "")
			_show(tl, lv, biz, "fight", String(out.get("text", "")))
		_:
			out = {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_arena.gd choose:683")
	return out


func _ctx(tl: TownLife, lv: Node, biz: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_arena.gd _ctx:688")
	var slot := TownLife._slot(lv)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _ctx:689")
	var cfg := cfg_of(biz)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _ctx:690")
	var rec := ensure(TownLifeLog.of(s).part(slot, PART))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _ctx:691")
	var sid := String(biz["sid"])
	zzt = LoadTrace.zz(zzt, "town_arena.gd _ctx:692")
	return {"s": s, "slot": slot, "cfg": cfg, "rec": rec, "sid": sid, "seed": TownLife._seed(s), "day": TownLife.today(lv),
		"hour": TownLife.hour_of(lv), "cul": culture_key(biz, cfg), "wealth": int(biz.get("wealth", 1)), "money": TownLife.money_of(s, slot),
		"mw": String(TownCatalog.top().get("money_word", "")), "crises": tl.crises_at(lv, sid)}


func _name_of(c: Dictionary, fid: String) -> String:
	var zzt := Time.get_ticks_usec()
	if fid == YOU:
		return w(c["cfg"], "board_you")
	zzt = LoadTrace.zz(zzt, "town_arena.gd _name_of:700")
	return String(fighter(int(c["seed"]), String(c["sid"]), c["cfg"], fid).get("name", fid))


func _side_words(c: Dictionary, b: Dictionary, side: String) -> String:
	var zzt := Time.get_ticks_usec()
	if side == "b" and not (b["beast"] as Dictionary).is_empty():
		return String((b["beast"] as Dictionary).get("words", ""))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _side_words:706")
	var names: Array = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd _side_words:707")
	for fid: String in (b[side] as Array):
		names.append(_name_of(c, fid))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _side_words:709")
	return w(c["cfg"], "and").join(PackedStringArray(names))


func _bout_line(c: Dictionary, b: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var cfg: Dictionary = c["cfg"]
	zzt = LoadTrace.zz(zzt, "town_arena.gd _bout_line:714")
	var v := {"a": _side_words(c, b, "a"), "b": _side_words(c, b, "b"), "n": (b["a"] as Array).size(),
		"cls": class_words(cfg, String(c["cul"]), String(b["class"]))}
	zzt = LoadTrace.zz(zzt, "town_arena.gd _bout_line:716")
	var key := {"single": "single", "team": "team", "beast": "beast", "title": "title_bout_row", "defence": "defence_row"}.get(String(b["type"]), "single") as String
	zzt = LoadTrace.zz(zzt, "town_arena.gd _bout_line:717")
	return TownModel.fill(w(cfg, key), v)


func _fighter_line(c: Dictionary, fid: String) -> String:
	var zzt := Time.get_ticks_usec()
	var cfg: Dictionary = c["cfg"]
	zzt = LoadTrace.zz(zzt, "town_arena.gd _fighter_line:722")
	var f := fighter(int(c["seed"]), String(c["sid"]), cfg, fid)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _fighter_line:723")
	var st := season_state(int(c["seed"]), String(c["sid"]), int(c["day"]), cfg, String(c["cul"]))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _fighter_line:724")
	var r: Array = (st["rec"] as Dictionary).get(fid, [0, 0]) as Array
	zzt = LoadTrace.zz(zzt, "town_arena.gd _fighter_line:725")
	var fo: Array = (st["form"] as Dictionary).get(fid, []) as Array
	zzt = LoadTrace.zz(zzt, "town_arena.gd _fighter_line:726")
	var fs := 0
	zzt = LoadTrace.zz(zzt, "town_arena.gd _fighter_line:727")
	for x: Variant in fo:
		fs += int(x)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _fighter_line:729")
	var fw: Array = (cfg.get("words", {}) as Dictionary).get("form_words", []) as Array
	zzt = LoadTrace.zz(zzt, "town_arena.gd _fighter_line:730")
	var form := String(fw[clampi(roundi((float(fs) + 3.0) / 6.0 * float(fw.size() - 1)), 0, fw.size() - 1)]) if not fw.is_empty() else ""
	zzt = LoadTrace.zz(zzt, "town_arena.gd _fighter_line:731")
	var habit := String(((cfg.get("habits", {}) as Dictionary).get(String(f.get("habit", "")), {}) as Dictionary).get("words", ""))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _fighter_line:732")
	return TownModel.fill(w(cfg, "fighter_line"), {"name": String(f.get("name", "")), "cls": class_words(cfg, String(c["cul"]), String(f.get("class", ""))),
		"w": int(f.get("bw", 0)) + int(r[0]), "l": int(f.get("bl", 0)) + int(r[1]), "form": form, "habit": habit})


static func _purse_fact(c: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"k": TownCatalog.word("fact_purse"), "v": "%d %s" % [int(c["money"]), String(c["mw"])]}  # theme-lint: ok (TownLife's word key)


static func _odds_words(pay_bp: int) -> String:
	var zzt := Time.get_ticks_usec()
	return "%.2f" % (float(pay_bp) / float(BP))


## Settles the slot's fought bets into the purse: the lines to show.
func _settle(tl: TownLife, lv: Node, c: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var lines: Array = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd _settle:747")
	for r: Dictionary in settle_bets(c["rec"], int(c["seed"]), int(c["day"]), float(c["hour"]), c["cfg"]):
		var x: Dictionary = r["bet"]
		var side := String(x["side"])
		if bool(r["won"]):
			tl.pay(lv, int(r["ret"]))
		lines.append(TownModel.fill(w(c["cfg"], "bet_won" if bool(r["won"]) else "bet_lost"), {"n": int(x["n"]) + 1, "side": String(x.get("who", side.to_upper())),
			"ret": int(r["ret"]), "stake": int(x["stake"]), "money": c["mw"]}))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _settle:754")
	return "\n".join(PackedStringArray(lines))


func _fill(c: Dictionary, key: String, v: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return TownModel.fill(w(c["cfg"], key), v)


func _back_choices(c: Dictionary, here: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd _back_choices:763")
	for p: String in ["card", "fight", "board"]:
		if p != here:
			out.append({"id": "%s:%s" % [PART, p], "text": w(c["cfg"], "go_" + p), "enabled": true, "hint": w(c["cfg"], "go_%s_hint" % p)})
	zzt = LoadTrace.zz(zzt, "town_arena.gd _back_choices:766")
	out.append({"id": "back", "text": w(c["cfg"], "go_back"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "town_arena.gd _back_choices:767")
	return out


func _show(tl: TownLife, lv: Node, biz: Dictionary, page: String, extra: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := _ctx(tl, lv, biz)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show:772")
	var settled := _settle(tl, lv, c)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show:773")
	if settled != "":
		extra = (extra + "\n" + settled).strip_edges()
		c["money"] = TownLife.money_of(c["s"], int(c["slot"]))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show:776")
	match page:
		"fight":
			return _show_fight(tl, lv, biz, c, extra)
		"board":
			return _show_board(tl, lv, biz, c, extra)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show:781")
	return _show_card(tl, lv, biz, c, extra)


func _head(tl: TownLife, lv: Node, biz: Dictionary, c: Dictionary, key: String, extra_v: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var v := tl.vars_of(lv, biz)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _head:786")
	v.merge(extra_v, true)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _head:787")
	v["day"] = int(c["day"])
	zzt = LoadTrace.zz(zzt, "town_arena.gd _head:788")
	v["night"] = w(c["cfg"], night_key(c["cfg"], int(c["day"])))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _head:789")
	return {"title": TownModel.fill(w(c["cfg"], key), v), "subtitle": TownModel.fill(w(c["cfg"], "sub"), v)}


func _show_card(tl: TownLife, lv: Node, biz: Dictionary, c: Dictionary, extra: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cfg: Dictionary = c["cfg"]
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_card:794")
	var bl := bill(int(c["seed"]), String(c["sid"]), int(c["day"]), cfg, String(c["cul"]), anchor_of(c["rec"], String(c["sid"])))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_card:795")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_card:796")
	var tip := ""
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_card:797")
	var buffs := TownLifeLog.of(c["s"]).buffs_at(int(c["slot"]), TownLife.now_min(lv))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_card:798")
	for b: Dictionary in bl:
		var time := "%02d:00" % int(b["hour"])
		var fought := float(c["hour"]) >= float(b["hour"])
		var line := _bout_line(c, b)
		if fought and String(b["type"]) != "defence":
			var win_side := "a" if bool(b["a_won"]) else "b"
			choices.append({"id": "%s:bout:%d" % [PART, int(b["n"])], "text": _fill(c, "row_fought", {"time": time, "line": line,
				"winner": _side_words(c, b, win_side)}), "enabled": false, "hint": ""})
		else:
			var bettable := int(b["p_bp"]) > 0
			choices.append({"id": "%s:bout:%d" % [PART, int(b["n"])], "text": _fill(c, "row", {"time": time, "line": line}), "enabled": bettable,
				"hint": _fill(c, "row_hint_open", {"a": _side_words(c, b, "a"), "b": _side_words(c, b, "b"), "pa": _odds_words(int(b["pay_a"])),
					"pb": _odds_words(int(b["pay_b"]))}) if bettable else ""})
			if tip == "" and bettable and String(cfg.get("tip_buff", "")) in buffs:
				tip = _fill(c, "tip", {"n": int(b["n"]) + 1, "winner": _side_words(c, b, "a" if bool(b["a_won"]) else "b")})
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_card:813")
	choices.append_array(_back_choices(c, "card"))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_card:814")
	var body := w(cfg, "culture_line").replace("{line}", String(culture_row(cfg, String(c["cul"])).get("line", ""))) if String(c["cul"]) != "" else ""
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_card:815")
	for cr: Variant in (c["crises"] as Array):
		var ln := String(((cfg.get("crisis", {}) as Dictionary).get(String(cr), {}) as Dictionary).get("line", ""))
		if ln != "":
			body = (body + "\n" + ln).strip_edges()
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_card:819")
	if tip != "":
		body = (body + "\n\n" + tip).strip_edges()
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_card:821")
	if extra != "":
		body = (extra + "\n\n" + body).strip_edges()
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_card:823")
	var open: Array = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_card:824")
	for x: Dictionary in ((c["rec"] as Dictionary)["bets"] as Array):
		if String(x["sid"]) == String(c["sid"]):
			open.append("#%d %s %d" % [int(x["n"]) + 1, String(x["side"]).to_upper(), int(x["stake"])])
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_card:827")
	var h := _head(tl, lv, biz, c, "title_card")
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_card:828")
	var facts := [_purse_fact(c),
		{"k": w(cfg, "your_bets"), "v": ", ".join(PackedStringArray(open)) if not open.is_empty() else w(cfg, "no_bets")}]
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_card:830")
	return tl.show_page(lv, PART, {"title": h["title"], "subtitle": h["subtitle"], "body": body, "facts": facts, "choices": choices, "show_hints": true})


func _show_bout(tl: TownLife, lv: Node, biz: Dictionary, n: int, extra: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := _ctx(tl, lv, biz)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_bout:835")
	var cfg: Dictionary = c["cfg"]
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_bout:836")
	var bl := bill(int(c["seed"]), String(c["sid"]), int(c["day"]), cfg, String(c["cul"]), anchor_of(c["rec"], String(c["sid"])))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_bout:837")
	var b := bout_of(bl, n)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_bout:838")
	if b.is_empty():
		return _show(tl, lv, biz, "card", "")
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_bout:840")
	var lines: Array = [_bout_line(c, b)]
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_bout:841")
	for side: String in ["a", "b"]:
		for fid: String in (b[side] as Array):
			if fid != YOU:
				lines.append(_fighter_line(c, fid))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_bout:845")
	var cap := stake_cap(cfg, int(c["wealth"]))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_bout:846")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_bout:847")
	for side: String in ["a", "b"]:
		var pay := int(b["pay_" + side])
		for st_v: Variant in (cfg.get("stakes", []) as Array):
			var stake := int(st_v)
			if stake > cap:
				continue
			var ret := (stake * pay) / BP
			var v := {"stake": stake, "money": c["mw"], "side": _side_words(c, b, side), "ret": ret}
			choices.append({"id": "%s:bet:%d:%s:%d" % [PART, n, side, stake], "text": _fill(c, "bet_row", v),
				"enabled": int(c["money"]) >= stake and float(c["hour"]) < float(b["hour"]) and int(b["p_bp"]) > 0, "hint": _fill(c, "bet_hint", v)})
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_bout:857")
	choices.append_array(_back_choices(c, ""))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_bout:858")
	var h := _head(tl, lv, biz, c, "title_bout", {"n": n + 1})
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_bout:859")
	var body := "\n".join(PackedStringArray(lines))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_bout:860")
	if extra != "":
		body = extra + "\n\n" + body
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_bout:862")
	return tl.show_page(lv, PART, {"title": h["title"], "subtitle": h["subtitle"], "body": body,
		"facts": [_purse_fact(c)], "choices": choices, "show_hints": true})


## Bets `stake` on side `side` of bout `n` of today's bill at `biz`. {ok, text}.
func bet(tl: TownLife, lv: Node, biz: Dictionary, n: int, side: String, stake: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := _ctx(tl, lv, biz)
	zzt = LoadTrace.zz(zzt, "town_arena.gd bet:869")
	var cfg: Dictionary = c["cfg"]
	zzt = LoadTrace.zz(zzt, "town_arena.gd bet:870")
	if not tl.is_open_now(lv, biz):
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_arena.gd bet:872")
	var bl := bill(int(c["seed"]), String(c["sid"]), int(c["day"]), cfg, String(c["cul"]), anchor_of(c["rec"], String(c["sid"])))
	zzt = LoadTrace.zz(zzt, "town_arena.gd bet:873")
	var cap := stake_cap(cfg, int(c["wealth"]))
	zzt = LoadTrace.zz(zzt, "town_arena.gd bet:874")
	var r := place_bet(c["rec"], bl, String(c["sid"]), int(c["day"]), float(c["hour"]), n, side, stake, cap, int(c["money"]), cfg)
	zzt = LoadTrace.zz(zzt, "town_arena.gd bet:875")
	if not bool(r["ok"]):
		return {"ok": false, "why": r["why"], "text": _fill(c, "bet_refused_" + String(r["why"]), {"cap": cap, "stake": stake, "money": c["mw"]})}
	zzt = LoadTrace.zz(zzt, "town_arena.gd bet:877")
	tl.pay(lv, -stake)
	zzt = LoadTrace.zz(zzt, "town_arena.gd bet:878")
	var who := _side_words(c, bout_of(bl, n), side)
	zzt = LoadTrace.zz(zzt, "town_arena.gd bet:879")
	(r["bet"] as Dictionary)["who"] = who
	zzt = LoadTrace.zz(zzt, "town_arena.gd bet:880")
	return {"ok": true, "text": _fill(c, "bet_placed", {"stake": stake, "money": c["mw"], "side": who})}


func _player_level(c: Dictionary, cls: String) -> float:
	var zzt := Time.get_ticks_usec()
	var s: Object = c["s"]
	zzt = LoadTrace.zz(zzt, "town_arena.gd _player_level:885")
	var prog: Variant = s.get(&"progression") if s != null else null
	zzt = LoadTrace.zz(zzt, "town_arena.gd _player_level:886")
	if not (prog is Object) or prog == null:
		return 0.0
	zzt = LoadTrace.zz(zzt, "town_arena.gd _player_level:888")
	var ws: Variant = (prog as Object).get(&"weapon_skills")
	zzt = LoadTrace.zz(zzt, "town_arena.gd _player_level:889")
	if not (ws is Object) or ws == null or not (ws as Object).has_method(&"get_skill"):
		return 0.0
	zzt = LoadTrace.zz(zzt, "town_arena.gd _player_level:891")
	var sk: Variant = (ws as Object).call(&"get_skill", int(c["slot"]), String(class_row(c["cfg"], cls).get("skill", "")))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _player_level:892")
	return float((sk as Dictionary).get("level", 0)) if sk is Dictionary else 0.0


func _my_power(lv: Node, c: Dictionary, cls: String) -> int:
	var zzt := Time.get_ticks_usec()
	return power_from(_player_level(c, cls), TownLifeLog.of(c["s"]).buffs_at(int(c["slot"]), TownLife.now_min(lv)), c["cfg"])


## Whether the slot may challenge the town's champion: a title night, a name here (fame or wins), and not the holder.
func _may_challenge(c: Dictionary, holder: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var fm: Dictionary = (c["cfg"] as Dictionary).get("fame", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_arena.gd _may_challenge:902")
	var t := town_rec(c["rec"], String(c["sid"]))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _may_challenge:903")
	var fame := TownLifeLog.of(c["s"]).fame(int(c["slot"]), String(c["sid"]))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _may_challenge:904")
	return is_title_night(c["cfg"], int(c["day"])) and holder != YOU \
		and (fame >= int(fm.get("challenge_min", 6)) or int(t.get("w", 0)) >= int(fm.get("wins_to_challenge", 2)))


func _show_fight(tl: TownLife, lv: Node, biz: Dictionary, c: Dictionary, extra: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cfg: Dictionary = c["cfg"]
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_fight:910")
	var rec: Dictionary = c["rec"]
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_fight:911")
	var duel: Dictionary = rec["duel"]
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_fight:912")
	var day := int(c["day"])
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_fight:913")
	if not duel.is_empty() and (int(duel.get("day", -1)) != day or String(duel.get("sid", "")) != String(c["sid"])):
		duel["won"] = false     # a bout walked away from (another day, another town) is lost
		record_result(rec, duel, int(duel.get("day", day)))
		duel = {}
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_fight:917")
	var h := _head(tl, lv, biz, c, "title_fight")
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_fight:918")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_fight:919")
	var body := ""
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_fight:920")
	var facts: Array = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_fight:921")
	if not duel.is_empty() and String(duel.get("sid", "")) == String(c["sid"]) and not bool(duel.get("over", false)):
		var d: Dictionary = cfg.get("duel", {}) as Dictionary
		body = _fill(c, "duel_body", {"round": int(duel["round"]) + 1, "rounds": int(d.get("rounds", 5)), "opp_line": _fighter_line(c, String(duel["opp"]))})
		var mh: Dictionary = (cfg.get("words", {}) as Dictionary).get("move_hint", {}) as Dictionary
		for mv: Variant in (d.get("moves", []) as Array):
			choices.append({"id": "%s:move:%s" % [PART, String(mv)], "text": move_words(cfg, String(c["cul"]), String(mv)), "enabled": true,
				"hint": String(mh.get(String(mv), ""))})
		var fw: Array = (cfg.get("words", {}) as Dictionary).get("favour_words", []) as Array
		var fi := clampi(roundi((float(int(duel["favour"])) + 6.0) / 12.0 * float(fw.size() - 1)), 0, fw.size() - 1) if not fw.is_empty() else 0
		facts = [{"k": w(cfg, "duel_you"), "v": "%d / %d" % [maxi(0, int(duel["hp"])), int(d.get("hp", 10))]},
			{"k": _fill(c, "duel_them", {"opp": String(duel["opp_name"])}), "v": "%d / %d" % [maxi(0, int(duel["opp_hp"])), int(d.get("hp", 10))]},
			{"k": w(cfg, "duel_favour"), "v": String(fw[fi]) if not fw.is_empty() else str(int(duel["favour"]))}]
	elif int(rec.get("fought", -1)) == day:
		body = w(cfg, "fight_done_today")
		choices.append_array(_back_choices(c, "fight"))
	else:
		var t := town_rec(rec, String(c["sid"]))
		var fame := TownLifeLog.of(c["s"]).fame(int(c["slot"]), String(c["sid"]))
		var classes := [String(class_ids(cfg)[0])] if is_unarmed_night(cfg, day) else class_ids(cfg)
		body = _fill(c, "fight_body", {"power": _my_power(lv, c, String(classes[0])), "skill": class_words(cfg, String(c["cul"]), String(classes[0])),
			"fame": fame, "w": int(t.get("w", 0)), "l": int(t.get("l", 0))})
		for cls: Variant in classes:
			var top := _wi(cfg, "prize_cap", int(c["wealth"]))
			choices.append({"id": "%s:sign:%s" % [PART, String(cls)], "text": _fill(c, "sign_row", {"cls": class_words(cfg, String(c["cul"]), String(cls))}),
				"enabled": tl.is_open_now(lv, biz), "hint": _fill(c, "sign_hint", {"prize": top, "money": c["mw"]})})
		var an := anchor_of(rec, String(c["sid"]))
		var ch := champion(int(c["seed"]), String(c["sid"]), day, cfg, an)
		var fm: Dictionary = cfg.get("fame", {}) as Dictionary
		var tp := prize_for(cfg, int(c["wealth"]), 0, "title", c["crises"])
		if String(ch["holder"]) == YOU:
			if is_title_night(cfg, day):
				var chal := challenger(int(c["seed"]), String(c["sid"]), day, cfg, YOU)
				choices.append({"id": "%s:sign:defend" % PART, "text": _fill(c, "sign_defend", {"b": _name_of(c, chal)}), "enabled": tl.is_open_now(lv, biz),
					"hint": _fill(c, "sign_defend_hint", {"days": int((cfg.get("champion", {}) as Dictionary).get("defend_within", 14))})})
		else:
			choices.append({"id": "%s:sign:title" % PART, "text": _fill(c, "sign_title", {"champ": _name_of(c, String(ch["holder"]))}),
				"enabled": tl.is_open_now(lv, biz) and _may_challenge(c, String(ch["holder"])),
				"hint": _fill(c, "sign_title_hint", {"fame_min": int(fm.get("challenge_min", 6)), "wins": int(fm.get("wins_to_challenge", 2)), "prize": tp, "money": c["mw"]})})
		choices.append_array(_back_choices(c, "fight"))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_fight:960")
	if extra != "":
		body = (extra + "\n\n" + body).strip_edges()
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_fight:962")
	return tl.show_page(lv, PART, {"title": h["title"], "subtitle": h["subtitle"], "body": body, "facts": facts, "choices": choices, "show_hints": true})


## Signs the slot up for a bout: a class id, "title" (challenge the champion) or "defend". {ok, text}.
func sign_up(tl: TownLife, lv: Node, biz: Dictionary, what: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := _ctx(tl, lv, biz)
	zzt = LoadTrace.zz(zzt, "town_arena.gd sign_up:968")
	var cfg: Dictionary = c["cfg"]
	zzt = LoadTrace.zz(zzt, "town_arena.gd sign_up:969")
	var rec: Dictionary = c["rec"]
	zzt = LoadTrace.zz(zzt, "town_arena.gd sign_up:970")
	var day := int(c["day"])
	zzt = LoadTrace.zz(zzt, "town_arena.gd sign_up:971")
	var sid := String(c["sid"])
	zzt = LoadTrace.zz(zzt, "town_arena.gd sign_up:972")
	var seed := int(c["seed"])
	zzt = LoadTrace.zz(zzt, "town_arena.gd sign_up:973")
	if not tl.is_open_now(lv, biz) or int(rec.get("fought", -1)) == day or not (rec["duel"] as Dictionary).is_empty():
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_arena.gd sign_up:975")
	var ch := champion(seed, sid, day, cfg, anchor_of(rec, sid))
	zzt = LoadTrace.zz(zzt, "town_arena.gd sign_up:976")
	var opp: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_arena.gd sign_up:977")
	var cls := what
	zzt = LoadTrace.zz(zzt, "town_arena.gd sign_up:978")
	var kind := "class"
	zzt = LoadTrace.zz(zzt, "town_arena.gd sign_up:979")
	if what == "title":
		if not _may_challenge(c, String(ch["holder"])):
			return {"ok": false, "text": ""}
		opp = fighter(seed, sid, cfg, String(ch["holder"]))
		cls = String(opp.get("class", ""))
		kind = "title"
	elif what == "defend":
		if String(ch["holder"]) != YOU or not is_title_night(cfg, day):
			return {"ok": false, "text": ""}
		opp = fighter(seed, sid, cfg, challenger(seed, sid, day, cfg, YOU))
		cls = String(opp.get("class", ""))
		kind = "defend"
	else:
		if not (what in class_ids(cfg)) or (is_unarmed_night(cfg, day) and what != String(class_ids(cfg)[0])):
			return {"ok": false, "text": ""}
		var cand: Array = []
		for f: Dictionary in roster(seed, sid, cfg):
			if String(f["class"]) == what and String(f["id"]) != String(ch["holder"]):
				cand.append(f)
		if cand.is_empty():
			return {"ok": false, "text": ""}
		opp = RealmRng.pick_from(cand, seed, absi(("%d:%s" % [int(c["slot"]), sid]).hash()), STREAM, day, 11)
	zzt = LoadTrace.zz(zzt, "town_arena.gd sign_up:1001")
	var purse := prize_for(cfg, int(c["wealth"]), int(opp.get("power", 50)), kind, c["crises"])
	zzt = LoadTrace.zz(zzt, "town_arena.gd sign_up:1002")
	rec["duel"] = new_duel(seed, int(c["slot"]), sid, day, cfg, opp, _my_power(lv, c, cls), cls, kind, purse)
	zzt = LoadTrace.zz(zzt, "town_arena.gd sign_up:1003")
	var text := ""
	zzt = LoadTrace.zz(zzt, "town_arena.gd sign_up:1004")
	if kind != "class":
		var refund := void_title_bets(rec, sid, day)
		if refund > 0:
			tl.pay(lv, refund)
	zzt = LoadTrace.zz(zzt, "town_arena.gd sign_up:1008")
	return {"ok": true, "text": text}


## One round of the slot's bout at `biz`; at the end, the purse, the fame, the wounds, the trophies and the title.
func duel_move(tl: TownLife, lv: Node, biz: Dictionary, mv: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := _ctx(tl, lv, biz)
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_move:1014")
	var cfg: Dictionary = c["cfg"]
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_move:1015")
	var rec: Dictionary = c["rec"]
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_move:1016")
	var duel: Dictionary = rec["duel"]
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_move:1017")
	if duel.is_empty() or String(duel.get("sid", "")) != String(c["sid"]) or int(duel.get("day", -1)) != int(c["day"]):
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_move:1019")
	var r := duel_round(duel, mv, cfg, int(c["seed"]))
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_move:1020")
	if not bool(r.get("ok", false)):
		return {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_move:1022")
	var opp := String(duel["opp_name"])
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_move:1023")
	var text := _fill(c, "round_text", {"mine": move_words(cfg, String(c["cul"]), mv), "opp": opp,
		"theirs": move_words(cfg, String(c["cul"]), String(r["theirs"])), "dealt": int(r["dealt"]), "taken": int(r["taken"])})
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_move:1025")
	if bool(r["riled"]):
		text += " " + _fill(c, "riled", {"opp": opp})
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_move:1027")
	_train(c, duel, r)
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_move:1028")
	if bool(r["over"]):
		text += "\n\n" + _finish(tl, lv, biz, c, duel)
	zzt = LoadTrace.zz(zzt, "town_arena.gd duel_move:1030")
	return {"ok": true, "text": text, "round": r}


## Each round the slot lands a blow teaches the class's weapon family a little (a sparring partner's worth).
func _train(c: Dictionary, duel: Dictionary, r: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if int(r.get("dealt", 0)) <= 0:
		return
	zzt = LoadTrace.zz(zzt, "town_arena.gd _train:1037")
	var s: Object = c["s"]
	zzt = LoadTrace.zz(zzt, "town_arena.gd _train:1038")
	var prog: Variant = s.get(&"progression") if s != null else null
	zzt = LoadTrace.zz(zzt, "town_arena.gd _train:1039")
	var ws: Variant = (prog as Object).get(&"weapon_skills") if prog is Object and prog != null else null
	zzt = LoadTrace.zz(zzt, "town_arena.gd _train:1040")
	if ws is Object and ws != null and (ws as Object).has_method(&"record_combat_use"):
		(ws as Object).call(&"record_combat_use", int(c["slot"]), String(class_row(c["cfg"], String(duel["cls"])).get("skill", "")), "light_hit",
			{"target_kind": "sparring_partner"})


func _finish(tl: TownLife, lv: Node, biz: Dictionary, c: Dictionary, duel: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var cfg: Dictionary = c["cfg"]
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1047")
	var rec: Dictionary = c["rec"]
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1048")
	var sid := String(c["sid"])
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1049")
	var won := bool(duel["won"])
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1050")
	var fm: Dictionary = cfg.get("fame", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1051")
	var lines: Array = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1052")
	var effs: Array = []
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1053")
	var res := record_result(rec, duel, int(c["day"]))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1054")
	var opp := String(duel["opp_name"])
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1055")
	var fav := int(duel["favour"])
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1056")
	if won:
		var purse := int(duel["prize"])
		lines.append(_fill(c, "duel_won", {"opp": opp, "prize": purse, "money": c["mw"]}))
		effs.append({"coin": purse})  # theme-lint: ok (TownLife effect key)
		effs.append({"fame": int(fm.get("win", 2)) + maxi(0, fav) / maxi(1, int(fm.get("favour_div", 3)))})
		for cr: Variant in (c["crises"] as Array):
			effs.append_array((((cfg.get("crisis", {}) as Dictionary).get(String(cr), {}) as Dictionary).get("win", []) as Array).duplicate(true))
	else:
		lines.append(_fill(c, "duel_lost", {"opp": opp}))
		if int(fm.get("lose", 0)) != 0:
			effs.append({"fame": int(fm.get("lose", 0))})
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1067")
	var crowd := maxi(0, fav) * int(cfg.get("favour_pay", 1))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1068")
	if crowd > 0:
		effs.append({"coin": crowd})  # theme-lint: ok (TownLife effect key)
		lines.append(_fill(c, "duel_crowd", {"n": crowd, "money": c["mw"]}))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1071")
	var tr: Dictionary = cfg.get("trophies", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1072")
	var tw: Dictionary = (cfg.get("words", {}) as Dictionary).get("trophy_words", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1073")
	match String(res["title"]):
		"won":
			lines.append(_fill(c, "title_won", {"town": String(biz.get("town", ""))}))
			effs.append({"fame": int(fm.get("title", 10))})
			effs.append({"keep": String(tr.get("title", ""))})
			lines.append(_fill(c, "trophy", {"trophy": String(tw.get(String(tr.get("title", "")), ""))}))
		"kept":
			lines.append(w(cfg, "title_kept"))
			effs.append({"fame": int(fm.get("defend", 3))})
		"lost":
			lines.append(_fill(c, "title_lost", {"opp": opp}))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1084")
	if won and String(duel["kind"]) == "class" and int(res["class_wins"]) == int(tr.get("class_wins", 3)):
		var tid := String((tr.get("class", {}) as Dictionary).get(String(duel["cls"]), ""))
		if tid != "":
			effs.append({"keep": tid})
			lines.append(_fill(c, "trophy", {"trophy": String(tw.get(tid, tid))}))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1089")
	var st := tl.state_of(lv, biz)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1090")
	tl.apply_effects(lv, biz, st, effs)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1091")
	_wound(tl, lv, biz, c, st, int((cfg.get("duel", {}) as Dictionary).get("hp", 10)) - maxi(0, int(duel["hp"])))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1092")
	TownLifeLog.of(c["s"]).set_biz(int(c["slot"]), String(biz["bid"]), st)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1093")
	if won:
		var sp := _sponsor(tl, lv, c, int(res["wins"]))
		if sp != "":
			lines.append(sp)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _finish:1097")
	return "\n".join(PackedStringArray(lines))


## Wounds: the health lost on the sand (hp_per_point a point), the weariness (tire_per_point minutes a point), and the
## wound buff when the slot lost half or more.
func _wound(tl: TownLife, lv: Node, biz: Dictionary, c: Dictionary, st: Dictionary, lost: int) -> void:
	var zzt := Time.get_ticks_usec()
	if lost <= 0:
		return
	zzt = LoadTrace.zz(zzt, "town_arena.gd _wound:1105")
	var wd: Dictionary = (c["cfg"] as Dictionary).get("wound", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_arena.gd _wound:1106")
	var effs: Array = [{"tire": float(wd.get("tire_per_point", 6.0)) * float(lost)}]
	zzt = LoadTrace.zz(zzt, "town_arena.gd _wound:1107")
	if lost * 2 >= int(((c["cfg"] as Dictionary).get("duel", {}) as Dictionary).get("hp", 10)) and wd.get("buff") is Dictionary:
		effs.append({"buff": wd["buff"]})
	zzt = LoadTrace.zz(zzt, "town_arena.gd _wound:1109")
	tl.apply_effects(lv, biz, st, effs)
	zzt = LoadTrace.zz(zzt, "town_arena.gd _wound:1110")
	var pa: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "town_arena.gd _wound:1111")
	if pa is Object and pa != null and (pa as Object).get(&"hp") != null and (pa as Object).get(&"max_hp") != null:
		var mx := float((pa as Object).get(&"max_hp"))
		(pa as Object).set(&"hp", maxf(1.0, float((pa as Object).get(&"hp")) - mx * float(wd.get("hp_per_point", 0.05)) * float(lost)))


## At `sponsor.wins` wins in a town, a business there of one of `sponsor.kinds` sponsors the slot: friendship.
func _sponsor(tl: TownLife, lv: Node, c: Dictionary, wins: int) -> String:
	var zzt := Time.get_ticks_usec()
	var sp: Dictionary = (c["cfg"] as Dictionary).get("sponsor", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_arena.gd _sponsor:1119")
	var t := town_rec(c["rec"], String(c["sid"]))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _sponsor:1120")
	if wins < int(sp.get("wins", 3)) or String(t.get("sponsor", "")) != "":
		return ""
	zzt = LoadTrace.zz(zzt, "town_arena.gd _sponsor:1122")
	for k_v: Variant in (sp.get("kinds", []) as Array):
		for b2: Dictionary in tl.businesses(lv):
			if String(b2["sid"]) != String(c["sid"]) or String(b2["kind"]) != String(k_v):
				continue
			var st2 := tl.state_of(lv, b2)
			tl._friend(st2, int(sp.get("friend", 15)))
			TownLifeLog.of(c["s"]).set_biz(int(c["slot"]), String(b2["bid"]), st2)
			t["sponsor"] = String(b2["bid"])
			t["sponsor_name"] = String(b2["name"])
			return _fill(c, "sponsor", {"keeper": String(b2["keeper"]), "biz": String(b2["name"])})
	zzt = LoadTrace.zz(zzt, "town_arena.gd _sponsor:1132")
	return ""


func _show_board(tl: TownLife, lv: Node, biz: Dictionary, c: Dictionary, extra: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cfg: Dictionary = c["cfg"]
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_board:1137")
	var day := int(c["day"])
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_board:1138")
	var ch := champion_now(int(c["seed"]), String(c["sid"]), day, float(c["hour"]), cfg, String(c["cul"]), anchor_of(c["rec"], String(c["sid"])))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_board:1139")
	var holder := String(ch["holder"])
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_board:1140")
	var t := town_rec(c["rec"], String(c["sid"]))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_board:1141")
	var fame := TownLifeLog.of(c["s"]).fame(int(c["slot"]), String(c["sid"]))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_board:1142")
	var lines: Array = [_fill(c, "board_body", {"town": String(biz.get("town", "")), "champ": _name_of(c, holder), "since": int(ch["since"]),
		"held": day - int(ch["since"]), "champ_line": _fighter_line(c, holder) if holder != YOU else ""}),
		_fill(c, "board_record", {"w": int(t.get("w", 0)), "l": int(t.get("l", 0)), "fame": fame}),
		_fill(c, "board_sponsor", {"biz": String(t.get("sponsor_name", "")) if String(t.get("sponsor_name", "")) != "" else w(cfg, "board_nobody")})]
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_board:1146")
	var body := "\n".join(PackedStringArray(lines))
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_board:1147")
	if extra != "":
		body = extra + "\n\n" + body
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_board:1149")
	var h := _head(tl, lv, biz, c, "title_board")
	zzt = LoadTrace.zz(zzt, "town_arena.gd _show_board:1150")
	return tl.show_page(lv, PART, {"title": h["title"], "subtitle": h["subtitle"], "body": body, "facts": [], "choices": _back_choices(c, "board"),
		"show_hints": true})
