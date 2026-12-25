class_name SiteLootCatalog
extends RefCounted
## Cloud DB part 3, loot worth the trip (docs/cloud/db/LOOT.md): the rules (data/dungeons/db/loot_rules.json, core
## bounds) and the active theme's catalogue of meant things (data/themes/<theme>/dungeons/loot.json: uniques, sets,
## tools, lore, charts, keepsakes, relics, who lived where and what they left, the boss hoards by kind). Core code: no
## theme nouns, every name is the theme's. `check()` is the structural lint the tests plant faults into; the data gate
## in CI is tools/dungeon_loot/loot_lint.py (same rules plus the cross-file ones).

const RULES_REL := "dungeons/db/loot_rules.json"
const THEME_REL := "dungeons/loot.json"
const TOOLS: Array[String] = ["grapnel", "lantern", "key_ring"]
const WARDS: Array[String] = ["cut", "pierce", "crush", "all"]
const ANY_KIND := "*"

var rules: Dictionary = {}
var cat: Dictionary = {}

static var _cache: SiteLootCatalog = null
static var _cache_theme := ""


## The shared catalogue for the active theme (loaded once per theme).
static func get_default() -> SiteLootCatalog:
	var _qt := ValleyLife.QB()
	var _qr: SiteLootCatalog = get_default_q102()
	ValleyLife.QE("site_loot_catalog.get_default", _qt)
	return _qr


static func get_default_q102() -> SiteLootCatalog:
	if _cache == null or _cache_theme != ThemeData.active_id():
		var r: Variant = DataRoot.load_json(RULES_REL)
		var c: Variant = ThemeData.load_json(THEME_REL)
		_cache = SiteLootCatalog.from_dicts(r if r is Dictionary else {}, c if c is Dictionary else {})
		_cache_theme = ThemeData.active_id()
	return _cache


static func from_dicts(p_rules: Dictionary, p_cat: Dictionary) -> SiteLootCatalog:
	var _qt := ValleyLife.QB()
	var _qr: SiteLootCatalog = from_dicts_q102(p_rules, p_cat)
	ValleyLife.QE("site_loot_catalog.from_dicts", _qt)
	return _qr


static func from_dicts_q102(p_rules: Dictionary, p_cat: Dictionary) -> SiteLootCatalog:
	var c := SiteLootCatalog.new()
	c.rules = p_rules
	c.cat = p_cat
	return c


func ok() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = ok_q102()
	ValleyLife.QE("site_loot_catalog.ok", _qt)
	return _qr


func ok_q102() -> bool:
	return not rules.is_empty() and not cat.is_empty()


# ------------------------------------------------------------------ reading

func caps() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = caps_q102()
	ValleyLife.QE("site_loot_catalog.caps", _qt)
	return _qr


func caps_q102() -> Dictionary:
	return rules.get("caps", {})


func cap(key: String, dflt: int = 0) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = cap_q102(key, dflt)
	ValleyLife.QE("site_loot_catalog.cap", _qt)
	return _qr


func cap_q102(key: String, dflt: int = 0) -> int:
	return int(caps().get(key, dflt))


## A tier array of `caps` (tier 1..6) at `tier`.
func cap_at(key: String, tier: int) -> Variant:
	var _qt := ValleyLife.QB()
	var _qr: Variant = cap_at_q102(key, tier)
	ValleyLife.QE("site_loot_catalog.cap_at", _qt)
	return _qr


func cap_at_q102(key: String, tier: int) -> Variant:
	var a: Variant = caps().get(key, [])
	if not (a is Array) or (a as Array).is_empty():
		return null
	return (a as Array)[clampi(tier, 1, (a as Array).size()) - 1]


func section(key: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = section_q102(key)
	ValleyLife.QE("site_loot_catalog.section", _qt)
	return _qr


func section_q102(key: String) -> Dictionary:
	var v: Variant = cat.get(key, {})
	return v if v is Dictionary else {}


func row(section_key: String, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = row_q102(section_key, id)
	ValleyLife.QE("site_loot_catalog.row", _qt)
	return _qr


func row_q102(section_key: String, id: String) -> Dictionary:
	var v: Variant = section(section_key).get(id, {})
	return v if v is Dictionary else {}


func text(key: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = text_q102(key)
	ValleyLife.QE("site_loot_catalog.text", _qt)
	return _qr


func text_q102(key: String) -> String:
	return String(section("text").get(key, ""))


## Who lives there now: the plan's faction, else the kind's builders, else the theme's default.
func occupants(kind: String, faction: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = occupants_q102(kind, faction)
	ValleyLife.QE("site_loot_catalog.occupants", _qt)
	return _qr


func occupants_q102(kind: String, faction: String) -> String:
	var dw := section("dwellers")
	var bf: Dictionary = dw.get("by_faction", {})
	if faction != "" and bf.has(faction):
		return String(bf[faction])
	return builders(kind)


## Who built or kept the place (by kind), else the theme's default.
func builders(kind: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = builders_q102(kind)
	ValleyLife.QE("site_loot_catalog.builders", _qt)
	return _qr


func builders_q102(kind: String) -> String:
	var dw := section("dwellers")
	var bk: Dictionary = dw.get("by_kind", {})
	return String(bk.get(kind, dw.get("default", "")))


func goods_row(dwellers: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = goods_row_q102(dwellers)
	ValleyLife.QE("site_loot_catalog.goods_row", _qt)
	return _qr


func goods_row_q102(dwellers: String) -> Dictionary:
	var g := section("goods")
	var v: Variant = g.get(dwellers, g.get(String(section("dwellers").get("default", "")), {}))
	return v if v is Dictionary else {}


func boss_row(kind: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = boss_row_q102(kind)
	ValleyLife.QE("site_loot_catalog.boss_row", _qt)
	return _qr


func boss_row_q102(kind: String) -> Dictionary:
	var b := section("boss_hoards")
	var v: Variant = b.get(kind, b.get("_default", {}))
	return v if v is Dictionary else {}


static func fits(row_d: Dictionary, kind: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = fits_q102(row_d, kind)
	ValleyLife.QE("site_loot_catalog.fits", _qt)
	return _qr


static func fits_q102(row_d: Dictionary, kind: String) -> bool:
	var ks: Variant = row_d.get("kinds", [])
	return ks is Array and ((ks as Array).has(kind) or (ks as Array).has(ANY_KIND))


static func _ids(d: Dictionary) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _ids_q102(d)
	ValleyLife.QE("site_loot_catalog._ids", _qt)
	return _qr


static func _ids_q102(d: Dictionary) -> Array:
	var out: Array = []
	for k: Variant in d.keys():
		if not String(k).begins_with("_"):
			out.append(String(k))
	out.sort()
	return out


## Candidate catalogue ids of class `cls` for a site of `kind` at `tier` with these dwellers, in id order.
## Set pieces are "<set>:<piece>". Boss-only uniques only when `boss`.
func candidates(cls: String, kind: String, tier: int, occ: String, bld: String, boss := false) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = candidates_q102(cls, kind, tier, occ, bld, boss)
	ValleyLife.QE("site_loot_catalog.candidates", _qt)
	return _qr


func candidates_q102(cls: String, kind: String, tier: int, occ: String, bld: String, boss := false) -> Array:
	var out: Array = []
	match cls:
		"unique":
			var u := section("uniques")
			for id: String in _ids(u):
				var r: Dictionary = u[id]
				if fits(r, kind) and not r.has("laid_in") and int(r.get("min_tier", 1)) <= tier and (boss or not bool(r.get("boss_only", false))):
					out.append(id)
		"set":
			var s := section("sets")
			for sid: String in _ids(s):
				if fits(s[sid], kind):
					for p: Variant in (s[sid] as Dictionary).get("pieces", []):
						out.append("%s:%s" % [sid, String((p as Dictionary).get("id", ""))])
		"tool":
			for id: String in _ids(section("tools")):
				if fits(section("tools")[id], kind):
					out.append(id)
		"lore":
			for id: String in _ids(section("lore")):
				if fits(section("lore")[id], kind):
					out.append(id)
		"chart":
			for id: String in _ids(section("charts")):
				if fits(section("charts")[id], kind):
					out.append(id)
		"keepsake":
			for id: String in _ids(section("keepsakes")):
				if fits(section("keepsakes")[id], kind):
					out.append(id)
		"relic":
			var rl := section("relics")
			for id: String in _ids(rl):
				var dw: Array = (rl[id] as Dictionary).get("dwellers", [])
				if dw.has(occ) or dw.has(bld):
					out.append(id)
	return out


## The boss-only uniques of `kind` first, then the kind's other uniques (the order a boss hoard tries them in).
func boss_uniques(kind: String, tier: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = boss_uniques_q102(kind, tier)
	ValleyLife.QE("site_loot_catalog.boss_uniques", _qt)
	return _qr


func boss_uniques_q102(kind: String, tier: int) -> Array:
	var first: Array = []
	var rest: Array = []
	var u := section("uniques")
	for id: String in _ids(u):
		var r: Dictionary = u[id]
		if not fits(r, kind) or r.has("laid_in") or int(r.get("min_tier", 1)) > tier:   # (laid_in: made for one dungeon laid out by hand)
			continue
		if bool(r.get("boss_only", false)):
			first.append(id)
		else:
			rest.append(id)
	first.append_array(rest)
	return first


## The relic made for the dungeon laid out by hand `preset` (its row's `laid_in`), "" for a generated one.
func relic_of(preset: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = relic_of_q102(preset)
	ValleyLife.QE("site_loot_catalog.relic_of", _qt)
	return _qr


func relic_of_q102(preset: String) -> String:
	if preset == "":
		return ""
	var u := section("uniques")
	for id: String in _ids(u):
		if String((u[id] as Dictionary).get("laid_in", "")) == preset:
			return id
	return ""


## The catalogue row behind a find {cls, id}: for a set piece the piece row merged with its set's.
func find_row(cls: String, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = find_row_q102(cls, id)
	ValleyLife.QE("site_loot_catalog.find_row", _qt)
	return _qr


func find_row_q102(cls: String, id: String) -> Dictionary:
	match cls:
		"unique": return row("uniques", id)
		"tool": return row("tools", id)
		"lore": return row("lore", id)
		"chart": return row("charts", id)
		"keepsake": return row("keepsakes", id)
		"relic": return row("relics", id)
		"trophy": return row("trophies", id)
		"history": return row("history", id)
		"set":
			var parts := id.split(":", true, 1)
			var s := row("sets", parts[0])
			for p: Variant in s.get("pieces", []):
				if parts.size() > 1 and String((p as Dictionary).get("id", "")) == parts[1]:
					var m := (p as Dictionary).duplicate()
					m["set"] = parts[0]
					m["set_name"] = String(s.get("name", ""))
					m["ward"] = String(s.get("ward", "all"))
					m["value"] = float(s.get("value", 1.0))
					m["past"] = String(s.get("past", ""))
					return m
	return {}


# ------------------------------------------------------------------ the structural lint

## Errors in the rules and the catalogue (empty when sound). `kinds`: kind ids that must each have a boss hoard, at
## least one unique and one book. Every check here has a planted fault in tests/test_db_loot_rules.gd.
func check(kinds: Array = []) -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = check_q102(kinds)
	ValleyLife.QE("site_loot_catalog.check", _qt)
	return _qr


func check_q102(kinds: Array = []) -> Array[String]:
	var e: Array[String] = []
	if rules.is_empty() or cat.is_empty():
		e.append("rules or catalogue missing")
		return e
	var c := caps()
	for k: String in ["room_things", "room_goods_stacks", "room_goods_count", "site_uniques", "boss_things", "boss_uniques",
			"boss_cp_max", "ceiling_hoard_cp", "ceiling_hoard_things", "ceiling_hoard_uniques", "ceiling_goods_count", "ceiling_site_cp"]:
		if int(c.get(k, -1)) < 0:
			e.append("caps.%s missing" % k)
	for k: String in ["room_cp", "site_things", "site_cp"]:
		if not (c.get(k) is Array) or (c[k] as Array).size() != 6:
			e.append("caps.%s must hold six tiers" % k)
	if not e.is_empty():
		return e
	if int(c.boss_cp_max) > int(c.ceiling_hoard_cp) or int(c.boss_things) > int(c.ceiling_hoard_things):
		e.append("an ordinary boss hoard may not pass the ceilings")
	var classes: Array = rules.get("classes", [])
	var room_mult := room_cp_mult()
	for t in 6:
		var band: Array = (c.room_cp as Array)[t]
		if int(band[0]) > int(band[1]):
			e.append("caps.room_cp tier %d: low above high" % (t + 1))
		if int((c.site_cp as Array)[t]) > int(c.ceiling_site_cp):
			e.append("caps.site_cp tier %d above the ceiling" % (t + 1))
	var rooms: Dictionary = rules.get("rooms", {})
	for rk: String in _ids(rooms):
		var r: Dictionary = rooms[rk]
		if int(r.get("goods", 0)) > int(c.room_goods_stacks):
			e.append("rooms.%s: %d goods stacks, cap %d" % [rk, int(r.get("goods", 0)), int(c.room_goods_stacks)])
		if int(r.get("draws", 0)) + int(rules.get("secret_draws", 0)) > int(c.room_things) + 1:
			e.append("rooms.%s: %d draws a room, cap %d" % [rk, int(r.get("draws", 0)), int(c.room_things)])
		for cls: Variant in (r.get("things", {}) as Dictionary).keys():
			if String(cls) != "none" and not classes.has(String(cls)):
				e.append("rooms.%s: unknown class %s" % [rk, cls])
	# goods: no showers
	var g := section("goods")
	for dw: String in _ids(g):
		var gr: Dictionary = g[dw]
		if float(gr.get("cp", 1.0)) * room_mult > float(c.get("room_cp_max_mult", 2.0)) + 0.001:
			e.append("goods.%s: cp x%.2f passes the room cap x%.2f" % [dw, float(gr.get("cp", 1.0)) * room_mult, float(c.get("room_cp_max_mult", 2.0))])
		for row_v: Variant in gr.get("goods", []):
			var cnt: Array = (row_v as Dictionary).get("count", [1, 1])
			if int(cnt[1]) > int(c.room_goods_count) or int(cnt[0]) > int(cnt[1]) or int(cnt[0]) < 1:
				e.append("goods.%s.%s: count %s passes room_goods_count %d" % [dw, (row_v as Dictionary).get("id", "?"), str(cnt), int(c.room_goods_count)])
	# boss hoards: bounded, the grand one by the ceilings
	var bm: Array = rules.get("boss_tier_mult", [1.0])
	var bmax := 0.0
	for m: Variant in bm:
		bmax = maxf(bmax, float(m))
	var bh := section("boss_hoards")
	for k: Variant in bh.keys():
		if String(k) == "_doc":
			continue
		var b: Dictionary = bh[k]
		var grand := bool(b.get("grand", false))
		var cp_cap := int(c.ceiling_hoard_cp) if grand else int(c.boss_cp_max)
		var th_cap := int(c.ceiling_hoard_things) if grand else int(c.boss_things)
		var cp: Array = b.get("cp", [0, 0])
		if float(cp[1]) * bmax > float(cp_cap) and not grand:
			e.append("boss_hoards.%s: up to %d cp passes boss_cp_max %d" % [k, int(float(cp[1]) * bmax), cp_cap])
		if grand and float(cp[1]) > float(cp_cap):
			e.append("boss_hoards.%s: %d cp passes the ceiling %d" % [k, int(cp[1]), cp_cap])
		if int(b.get("things", 0)) > th_cap:
			e.append("boss_hoards.%s: %d things, cap %d" % [k, int(b.get("things", 0)), th_cap])
	# rows: names, pasts, values in their bands
	var bands: Dictionary = rules.get("tier_value_band", {})
	for pair: Array in [["uniques", "unique"], ["relics", "relic"], ["keepsakes", "keepsake"], ["lore", "lore"], ["tools", "tool"], ["charts", "chart"], ["sets", "set"], ["trophies", "trophy"], ["history", "history"]]:
		var sec := section(String(pair[0]))
		for id: String in _ids(sec):
			var r: Dictionary = sec[id]
			if String(r.get("name", "")) == "":
				e.append("%s.%s: no name" % [pair[0], id])
			var band_v: Variant = bands.get(String(pair[1]), [])
			if band_v is Array and (band_v as Array).size() == 6:
				var t0 := clampi(int(r.get("min_tier", 1)), 1, 6)
				for t in range(t0, 7):
					var bd: Array = (band_v as Array)[t - 1]
					var v := float(r.get("value", 0.0))
					if v < float(bd[0]) or v > float(bd[1]):
						e.append("%s.%s: value %.2f outside the tier %d band %s" % [pair[0], id, v, t, str(bd)])
						break
	for id: String in _ids(section("uniques")):
		var r: Dictionary = section("uniques")[id]
		if String(r.get("maker", "")) == "" or String(r.get("past", "")) == "" or (r.get("kinds", []) as Array).is_empty():
			e.append("uniques.%s: a unique needs a maker, a past and the kinds it is found in" % id)
		if r.has("tool") and not TOOLS.has(String(r.tool)):
			e.append("uniques.%s: unknown tool %s" % [id, r.tool])
		if r.has("laid_in") and not (r.has("tool") or r.has("feeds") or r.has("quiet")):
			e.append("uniques.%s: a relic made for one dungeon opens play (tool, feeds or quiet)" % id)
	for id: String in _ids(section("tools")):
		if not TOOLS.has(String(section("tools")[id].get("tool", ""))):
			e.append("tools.%s: unknown tool %s" % [id, section("tools")[id].get("tool", "")])
	for id: String in _ids(section("sets")):
		var s: Dictionary = section("sets")[id]
		var bases := {}
		for p: Variant in s.get("pieces", []):
			bases[String((p as Dictionary).get("base", ""))] = true
		if (s.get("pieces", []) as Array).size() < 2 or bases.size() != (s.get("pieces", []) as Array).size():
			e.append("sets.%s: a set needs two or more pieces of different bases" % id)
		if not WARDS.has(String(s.get("ward", ""))):
			e.append("sets.%s: unknown ward %s" % [id, s.get("ward", "")])
	for id: String in _ids(section("keepsakes")):
		var k: Dictionary = section("keepsakes")[id]
		if (k.get("owners", []) as Array).is_empty() or String(k.get("return_line", "")) == "" or String(k.get("sold_line", "")) == "" or String(k.get("kept_line", "")) == "":
			e.append("keepsakes.%s: an owner and the return, kept and sold lines are needed" % id)
		if int(k.get("reward_cp", 0)) > int(c.get("keepsake_reward_max", 200)):
			e.append("keepsakes.%s: reward %d cp passes keepsake_reward_max" % [id, int(k.get("reward_cp", 0))])
	var hist := section("history")
	for h: Array in SiteHistory.HOWS:         # every way the log tells of a killing has its thing, and its line names whom
		var hl := String((hist.get("h_" + String(h[0]), {}) as Dictionary).get("line", ""))
		if not hl.contains("{victim}") or not hl.contains("{killer}"):
			e.append("history.h_%s: its line must say {victim} and {killer}" % h[0])
	if String((hist.get(SiteHistory.PLAIN, {}) as Dictionary).get("past", "")) == "":
		e.append("history.%s: no line for a world without a killing" % SiteHistory.PLAIN)
	for kind: Variant in kinds:
		var ks := String(kind)
		if not bh.has(ks):
			e.append("kind %s has no boss hoard" % ks)
		if boss_uniques(ks, 6).is_empty():
			e.append("kind %s has no unique" % ks)
		if candidates("lore", ks, 6, "", "").is_empty():
			e.append("kind %s has no lore" % ks)
	return e


## The biggest coin multiplier of a kind of reward room.
func room_cp_mult() -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = room_cp_mult_q102()
	ValleyLife.QE("site_loot_catalog.room_cp_mult", _qt)
	return _qr


func room_cp_mult_q102() -> float:
	var mx := 0.0
	for rk: Variant in (rules.get("rooms", {}) as Dictionary).values():
		if rk is Dictionary:
			mx = maxf(mx, float((rk as Dictionary).get("cp", 0.0)))
	return mx
