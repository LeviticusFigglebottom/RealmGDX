class_name SiteDungeonStory
extends RefCounted
## The story layer of a site dungeon plan (docs/slice/site-dungeons/STORY.md): turns a frozen plan (and, when known,
## its nearest settlement) into the text a player reads: the dungeon's proper name, the notice-board line, the
## rumours heard in the near settlement, journal lines for each stage, the history readable in the place, room
## labels; and `hooks(plan)`, the NoticeFeed and journal records in the shapes those systems already take.
##
## Pure functions. Every choice is a RealmRng draw on STREAM_CNT_TEXT keyed by the plan's own seed (never a world
## seed, never global RNG), so the same plan always reads the same on every machine. Core code: no theme words here;
## every name and line comes from data/themes/<theme>/dungeons/site_text.json (and the culture and species files of
## the theme). Missing text falls back to the file's `generic` lines, and past those to an empty-safe neutral word:
## nothing here raises on a plan that lacks a field.
##
## `near` (optional everywhere): {name, id | settlement | settlement_id, culture} of the nearest settlement, as
## SiteDungeonRoster gives it (`near_by_site_id`).

## In the active theme (ThemeData; the default theme's copy when it ships none).
const TEXT_SUB := "dungeons/site_text.json"
const SPECIES_SUB := "monsters/species.json"
const CULTURE_SUB := "cultures/%s.json"

## Journal stages: the reason's own lines, then the deed lines (by the kind's tone).
const STAGES := ["open", "done"]
const EVENTS := ["boss_slain", "secret_found", "looted", "cleared", "level_reached"]
const RUMOURS := 3

## RealmRng keys (STREAM_CNT_TEXT, entity = a salt per text use, world seed slot = the plan's seed).
const S_NAME := 0x7E01
const S_PLACE := 0x7E02
const S_GIVEN := 0x7E03
const S_NOTICE := 0x7E04
const S_RUMOUR := 0x7E05
const S_JOURNAL := 0x7E06
const S_ERA := 0x7E07
const S_REWARD := 0x7E08
const S_EVENT := 0x7E09
const S_NEAR := 0x7E0A
const S_YEARS := 0x7E0B

## A neutral last resort when even the theme's generic text is missing (never shown in a complete theme).
const LAST_RESORT := "..."
const BREACH_MAX_YEARS := 900

const HISTORY_MARK_KINDS: Array[String] = ["siege", "fire", "boom", "plague", "conquest"]
const _HISTORY_MARK_INSCRIPTIONS := {
	"siege": "Deep impact fractures and patched breaches remain visible along the outer masonry.",
	"fire": "Charred beam sockets and soot-darkened lintels mark where flames once swept the structure.",
	"boom": "Carved relief bands and widened halls show a former season of rapid prosperity.",
	"plague": "Sealed side passages and lime-washed walls recall a long season of quarantine.",
	"conquest": "Recarved boundary markers and overlaid banners record a change of dominion.",
}
const _HISTORY_MARK_DEEP_HOOKS := {
	"siege": "Weathered stone plaques recount the defenders who held the outer breach.",
	"fire": "Ash-stained foundation blocks preserve the date of the great blaze.",
	"boom": "Builder marks cut along the archways commemorate a flourishing trade era.",
	"plague": "Chiseled tally lines beside the entry record the weeks of closed gates.",
	"conquest": "Dual-script lintel inscriptions preserve the old border names beneath the new.",
}

static var _text_cache: Dictionary = {}
static var _species_cache: Dictionary = {}
static var _culture_cache: Dictionary = {}
static var _cache_theme := ""
static var _tables := Mutex.new()          # levels are planned on several workers at once


## The caches follow the active theme: a theme change empties them.
static func _follow_theme() -> void:
	_tables.lock()
	if _cache_theme != ThemeData.active_id():
		_cache_theme = ThemeData.active_id()
		_text_cache = {}
		_species_cache = {}
		_culture_cache = {}
	_tables.unlock()
static var _token_re: RegEx = null

var knob_content_history_marks: float = 1.0


func apply_knobs(overrides: Dictionary) -> Dictionary:
	knob_content_history_marks = resolve_history_marks(overrides)
	return {
		"ok": true,
		"content.history_marks": knob_content_history_marks,
	}


static func resolve_history_marks(overrides: Dictionary = {}) -> float:
	if overrides.is_empty():
		return 1.0
	var raw: Variant = overrides.get("content.history_marks", overrides.get("history_marks", 1.0))
	if (raw is float or raw is int) and not (raw is bool) and is_finite(float(raw)):
		return clampf(float(raw), 0.0, 2.0)
	return 1.0


static func _infer_mark_kind(event_or_cause: String) -> String:
	var low := event_or_cause.strip_edges().to_lower()
	if low in HISTORY_MARK_KINDS:
		return low
	if ("fire" in low) or ("burn" in low) or ("collapse" in low):
		return "fire"
	if ("sack" in low) or ("siege" in low) or ("delv" in low):
		return "siege"
	if ("plague" in low) or ("famine" in low) or ("dead" in low):
		return "plague"
	if ("captur" in low) or ("conquest" in low) or ("war" in low):
		return "conquest"
	return "boom"


## Applies `content.history_marks` (`[0.0, 2.0]`, default `1.0`) to a site/building mark record or story dict.
## At `0.0`, buildings/sites rebuild seamlessly (`scar_intensity = 0.0`, scar tags & hooks stripped).
## At `2.0`, siege/fire/boom/plague/conquest scars double in intensity & extra historical inscription hooks surface.
static func apply_history_marks(story_or_marks: Dictionary, overrides: Dictionary = {}) -> Dictionary:
	var scale := resolve_history_marks(overrides)
	var out: Dictionary = story_or_marks.duplicate(true)
	var raw_marks: Array = []
	if out.get("marks") is Array:
		raw_marks = (out["marks"] as Array).duplicate(true)
	elif out.get("era_layers") is Array:
		for e_v: Variant in (out["era_layers"] as Array):
			if e_v is Dictionary and String((e_v as Dictionary).get("era", "")) == "breach":
				var ev_tok := String((e_v as Dictionary).get("event", (e_v as Dictionary).get("cause", "siege")))
				var mk := _infer_mark_kind(ev_tok)
				raw_marks.append({
					"kind": mk,
					"intensity": 1.0,
					"tag": "scar:" + mk,
					"years_ago": int((e_v as Dictionary).get("years_ago", 0)),
				})

	var base_tags: Array[String] = []
	if out.get("scar_tags") is Array:
		for tv: Variant in (out["scar_tags"] as Array):
			var ts := String(tv)
			if ts != "" and not (ts in base_tags):
				base_tags.append(ts)

	if scale <= 0.0:
		out["history_marks_scale"] = 0.0
		out["rebuilt_seamlessly"] = true
		out["scar_intensity"] = 0.0
		out["marks"] = []
		out["scar_tags"] = []
		out["inscription_hooks"] = []
		return out

	var scaled_marks: Array[Dictionary] = []
	var out_tags: Array[String] = base_tags.duplicate()
	var hooks_out: Array[Dictionary] = []
	var intensity_sum := 0.0
	for mv: Variant in raw_marks:
		if not (mv is Dictionary):
			continue
		var md: Dictionary = (mv as Dictionary).duplicate(true)
		var kind := _infer_mark_kind(String(md.get("kind", "siege")))
		var base_int := clampf(float(md.get("intensity", 1.0)), 0.0, 2.0)
		var eff_int := snappedf(clampf(base_int * scale, 0.0, 4.0), 0.001)
		md["kind"] = kind
		md["intensity"] = eff_int
		var tag := String(md.get("tag", "scar:" + kind))
		md["tag"] = tag
		if tag != "" and not (tag in out_tags):
			out_tags.append(tag)
		scaled_marks.append(md)
		intensity_sum += eff_int
		hooks_out.append({
			"kind": kind,
			"depth": "surface",
			"intensity": eff_int,
			"text": String(_HISTORY_MARK_INSCRIPTIONS.get(kind, _HISTORY_MARK_INSCRIPTIONS["siege"])),
		})
		if scale >= 1.5:
			hooks_out.append({
				"kind": kind,
				"depth": "inscription",
				"intensity": eff_int,
				"text": String(_HISTORY_MARK_DEEP_HOOKS.get(kind, _HISTORY_MARK_DEEP_HOOKS["siege"])),
			})

	out["history_marks_scale"] = scale
	out["rebuilt_seamlessly"] = false
	out["marks"] = scaled_marks
	out["scar_tags"] = out_tags
	out["inscription_hooks"] = hooks_out
	out["scar_intensity"] = snappedf(intensity_sum / float(scaled_marks.size()), 0.001) if not scaled_marks.is_empty() else snappedf(scale, 0.001)
	return out


## The theme text (cached). `rel` reads another file (tests, other themes) without touching the cache.
static func text(rel := "") -> Dictionary:
	if rel != "":
		var v2: Variant = DataRoot.load_json(rel)
		return v2 if v2 is Dictionary else {}
	_tables.lock()
	_follow_theme()
	if _text_cache.is_empty():
		var v: Variant = ThemeData.load_json(TEXT_SUB)
		_text_cache = v if v is Dictionary else {}
	var out := _text_cache
	_tables.unlock()
	return out


# ------------------------------------------------------------------ public text

## The dungeon's proper name as it reads inside a sentence ("the Silent Howe of Eskmere").
static func name(plan: Dictionary, near: Dictionary = {}) -> String:
	if SitePreset.word(plan, "name") != "":             # a dungeon laid out by hand has its own name (SitePreset)
		return SitePreset.word(plan, "name")
	var T := text()
	var kind := String(plan.get("kind", ""))
	var K: Dictionary = _d(_d(T, "kinds"), kind)
	var pats: Variant = _d(_d(T, "names"), "patterns").get(kind, _d(_d(T, "names"), "patterns").get("default", []))
	var pat := _pick_weighted(pats, plan, S_NAME, 0)
	if pat == "":
		return String(_d(T, "generic").get("name", LAST_RESORT))
	var nouns: Array = _a(K, "nouns")
	var adjs: Array = _a(K, "adjs")
	var vals := {
		"Noun": _pick(nouns, plan, S_NAME, 1, String(_d(T, "generic").get("kind", ""))),
		"Adj": _pick(adjs, plan, S_NAME, 2, ""),
		"place": _place(plan, near).trim_prefix("-").trim_prefix("van "),     # (a fen surname's particle is no part of a place)
		"given": _given(plan, near),
		"epithet": _pick(_a(_d(T, "names"), "epithets"), plan, S_NAME, 3, ""),
		"beast": _pick(_a(_d(T, "names"), "beast_pre"), plan, S_NAME, 4, "") + _pick(_a(_d(T, "names"), "beast_suf"), plan, S_NAME, 5, ""),
	}
	for i in adjs.size():                                # no "Dripping Dripping Halls", no "Deep Deeps"
		if not _echoes(String(vals.Adj), String(vals.Noun)):
			break
		vals.Adj = String(adjs[posmod(adjs.find(vals.Adj) + 1, adjs.size())])
	var out := _fill(pat, vals)
	if out == "" or _has_token(out):
		return String(_d(T, "generic").get("name", LAST_RESORT))
	return out.strip_edges()


## Whether a word of `noun` begins as `adj` does.
static func _echoes(adj: String, noun: String) -> bool:
	for w: String in noun.replace("-", " ").split(" "):
		if adj != "" and w.left(4).to_lower() == adj.left(4).to_lower():
			return true
	return false


## The name at the start of a line or on a map label ("The Silent Howe of Eskmere").
static func title_name(plan: Dictionary, near: Dictionary = {}) -> String:
	return _cap(name(plan, near))


## The kind's short description ("A grave-mound of an old chieftain, ...").
static func kind_line(plan: Dictionary) -> String:
	if SitePreset.word(plan, "short") != "":
		return SitePreset.word(plan, "short")
	var K: Dictionary = _d(_d(text(), "kinds"), String(plan.get("kind", "")))
	return String(K.get("short", _d(text(), "generic").get("era", LAST_RESORT)))


## The entrance's look, for the surface marker or the first room.
static func entrance_line(plan: Dictionary) -> String:
	if SitePreset.word(plan, "entrance") != "":
		return SitePreset.word(plan, "entrance")
	var E: Dictionary = _d(_d(text(), "entrances"), String(plan.get("entrance_piece", "")))
	return String(E.get("line", "")) if E.has("line") else _cap(String(_d(text(), "generic").get("entrance", LAST_RESORT)))


## The notice-board paper for the dungeon's reason.
static func notice(plan: Dictionary, near: Dictionary = {}) -> String:
	var R: Dictionary = _reason(plan)
	var ctx := context(plan, near)
	if SitePreset.word(plan, "notice") != "":
		return _resolve(SitePreset.word(plan, "notice"), ctx)
	return _line(_a(R, "notice"), _a(_d(text(), "generic"), "notice"), ctx, plan, S_NOTICE, 0)


## RUMOURS distinct rumour lines heard in the near settlement (the reason's pool, shuffled by the plan's seed).
static func rumours(plan: Dictionary, near: Dictionary = {}, count := RUMOURS) -> Array[String]:
	var ctx := context(plan, near)
	var own := SitePreset.words(plan, "rumours")
	var pool: Array = (_a(_reason(plan), "rumours") if own.is_empty() else own).duplicate()
	var gen: Array = _a(_d(text(), "generic"), "rumour")
	for g: Variant in gen:
		if pool.size() >= count:
			break
		pool.append(g)
	var order := _shuffled(pool, plan, S_RUMOUR)
	var out: Array[String] = []
	for raw: Variant in order:
		if out.size() >= count:
			break
		var s := _resolve(String(raw), ctx)
		if s != "" and not out.has(s):
			out.append(s)
	var k := 0
	while out.size() < count and k < gen.size():
		var s2 := _resolve(String(gen[k]), ctx)
		if s2 != "" and not out.has(s2):
			out.append(s2)
		k += 1
	return out


## The journal title for the dungeon's errand ("The Ancestor Blade").
static func journal_title(plan: Dictionary, near: Dictionary = {}) -> String:
	var t := String(_reason(plan).get("title", "")) if SitePreset.word(plan, "title") == "" else SitePreset.word(plan, "title")
	var ctx := context(plan, near)
	var s := _resolve(t, ctx) if t != "" else ""
	return s if s != "" else _resolve(String(_d(text(), "generic").get("title", LAST_RESORT)), ctx)


## A journal line: `stage` "open" / "done" (the reason's lines) or an EVENTS id (the kind's tone lines).
static func journal(plan: Dictionary, stage: String, near: Dictionary = {}) -> String:
	var ctx := context(plan, near)
	var G: Dictionary = _d(text(), "generic")
	if SitePreset.word(plan, "journal_" + stage) != "":
		return _resolve(SitePreset.word(plan, "journal_" + stage), ctx)
	if stage == "open" or stage == "done":
		var key := "journal_" + stage
		return _line(_a(_reason(plan), key), _a(G, key), ctx, plan, S_JOURNAL, 0 if stage == "open" else 1)
	var ev: Dictionary = _d(_d(text(), "events"), stage)
	var tone := String(_d(_d(text(), "kinds"), String(plan.get("kind", ""))).get("tone", "plain"))
	var pool: Array = ev.get(tone, ev.get("plain", [])) if ev.get(tone, ev.get("plain", [])) is Array else []
	return _line(pool, _a(G, "journal_done"), ctx, plan, S_EVENT, EVENTS.find(stage) + 2)


## The history readable in the place: the builders, any later breach, its history rows, who holds it now.
## Optional `overrides` honors `content.history_marks` (default `1.0` preserves 100% bit-identical output).
static func era_lines(plan: Dictionary, near: Dictionary = {}, overrides: Dictionary = {}) -> Array[String]:
	var marks_scale := resolve_history_marks(overrides)
	var T := text()
	var E: Dictionary = _d(T, "eras")
	var ctx := context(plan, near)
	var out: Array[String] = []
	var i := 0
	var breach_kinds: Array[String] = []
	for e_v: Variant in plan.get("era_layers", []):
		if not (e_v is Dictionary):
			continue
		var e: Dictionary = e_v
		var c := ctx.duplicate()
		var era := String(e.get("era", ""))
		if era == "breach":
			var bk := _infer_mark_kind(String(e.get("event", e.get("cause", "siege"))))
			if not (bk in breach_kinds):
				breach_kinds.append(bk)
			if marks_scale <= 0.0:
				i += 1
				continue
		# A later hand broke in within reckoned time: a breach never reads as older than BREACH_MAX_YEARS.
		var ya := int(e.get("years_ago", 0))
		c["years"] = years_phrase(plan, mini(ya, BREACH_MAX_YEARS) if era == "breach" else ya, i)
		var pool: Array = []
		match era:
			"builder":
				var cul := String(e.get("culture", ""))
				pool = _a(E, "builder") if cul != "" and not _culture_display(cul).is_empty() else _a(E, "builder_anon")
				c["culture"] = _culture_word(cul, "plural")
				c["culture_adj"] = _culture_word(cul, "adjective")
			"formed":
				pool = _a(E, "formed")
			"breach":
				pool = _a(_d(E, "breach"), String(e.get("cause", "")))
				var bc := String(e.get("culture", ""))
				c["breacher"] = _culture_word(bc, "plural") if bc != "" and not _culture_display(bc).is_empty() \
					else _pick(_a(E, "breacher_anon"), plan, S_ERA, 40 + i, String(_d(T, "generic").get("culture", "")))
		var s := _line(pool, [String(_d(T, "generic").get("era", ""))], c, plan, S_ERA, i)
		if s != "":
			out.append(s)
		# A Chronicle event behind the layer (SiteDungeonRoster.from_chronicle_sites keeps its kind token and year).
		var tok := String(e.get("event", ""))
		if tok != "" and _d(E, "history").has(tok) and marks_scale > 0.0:
			var c2 := c.duplicate()
			c2["years_event"] = _years_event(plan, e, i)
			var h := _resolve(String(_d(E, "history")[tok]), c2)
			if h != "":
				out.append(h)
		i += 1
	if marks_scale >= 1.5:
		var extra_kinds := breach_kinds if not breach_kinds.is_empty() else ["siege"]
		for mk: String in extra_kinds:
			out.append(String(_HISTORY_MARK_INSCRIPTIONS.get(mk, _HISTORY_MARK_INSCRIPTIONS["siege"])))
			out.append(String(_HISTORY_MARK_DEEP_HOOKS.get(mk, _HISTORY_MARK_DEEP_HOOKS["siege"])))
	var occ := _line(_a(E, "occupant"), [], ctx, plan, S_ERA, 90)
	if occ != "":
		out.append(occ)
	if out.is_empty():
		out.append(_resolve(String(_d(T, "generic").get("era", LAST_RESORT)), ctx))
	for l: Variant in SitePreset.words(plan, "history"):    # what this one place remembers, level by level, before the kind's own lines
		out.insert(SitePreset.words(plan, "history").find(l), _resolve(String(l), ctx))
	return out


## A room's label from its purpose ("Ossuary"); the generic room word when the purpose has no name.
static func room_label(plan: Dictionary, room_id: String) -> String:
	var P: Dictionary = _d(text(), "purposes")
	for L_v: Variant in plan.get("levels", []):
		var rooms: Dictionary = (L_v as Dictionary).get("rooms", {}) if L_v is Dictionary else {}
		if rooms.has(room_id):
			var own := SitePreset.room_word(plan, String((rooms[room_id] as Dictionary).get("name", "")))
			if own != "":
				return own
			var pid := String((rooms[room_id] as Dictionary).get("purpose", ""))
			if P.has(pid):
				return String(P[pid])
	return String(_d(text(), "generic").get("room", LAST_RESORT))


## A purpose id's name, or "" when the theme has none (the lint uses this).
static func purpose_name(purpose: String) -> String:
	return String(_d(text(), "purposes").get(purpose, ""))


## The name of a mission reward record ({kind, tier, ...}) in this plan ("a chieftain's ring-sword, still keen").
static func reward_name(plan: Dictionary, reward: Dictionary) -> String:
	var RW: Dictionary = _d(_d(text(), "rewards"), String(reward.get("kind", "")))
	var tier := int(reward.get("tier", plan.get("tier", 1)))
	var band := "low" if tier <= 2 else ("mid" if tier <= 4 else "high")
	var by_kind: Dictionary = _d(RW, String(plan.get("kind", "")))
	var pool: Array = _a(by_kind, band)
	if pool.is_empty():
		pool = _a(_d(RW, "default"), band)
	var c := {"culture": _builder_word(plan, "plural"), "culture_adj": _builder_word(plan, "adjective")}
	var salt := String(reward.get("room", "")).hash() & 0xFFFF
	var s := _resolve(_pick(pool, plan, S_REWARD, salt, ""), c)
	return s if s != "" else String(_d(text(), "generic").get("reward", LAST_RESORT))


## The boss reward of the plan (the one the story promises), or {} when the plan has none.
static func boss_reward(plan: Dictionary) -> Dictionary:
	for rw: Variant in (plan.get("mission", {}) as Dictionary).get("rewards", []):
		if rw is Dictionary and bool((rw as Dictionary).get("boss", false)):
			return rw
	var best := {}
	for rw: Variant in (plan.get("mission", {}) as Dictionary).get("rewards", []):
		if rw is Dictionary and int((rw as Dictionary).get("tier", 0)) > int(best.get("tier", -1)):
			best = rw
	return best


## Every token value for this plan (and near settlement), resolved once.
static func context(plan: Dictionary, near: Dictionary = {}) -> Dictionary:
	var T := text()
	var G: Dictionary = _d(T, "generic")
	var nm := name(plan, near)
	var near_name := _near_name(near)
	if near_name == "":
		near_name = _pick(_a(G, "near"), plan, S_NEAR, 0, LAST_RESORT)
	var br := boss_reward(plan)
	return {
		"name": nm,
		"near": near_name,
		"place": _place(plan, near),
		"faction": String(_d(_d(T, "factions"), String(plan.get("faction", ""))).get("name", G.get("faction", LAST_RESORT))),
		"boss": _boss_word(plan),
		"reward": reward_name(plan, br) if not br.is_empty() else String(G.get("reward", LAST_RESORT)),
		"culture": _builder_word(plan, "plural"),
		"culture_adj": _builder_word(plan, "adjective"),
		"years": years_phrase(plan, _builder_years(plan), 0),
		"kind": String(_d(_d(T, "kinds"), String(plan.get("kind", ""))).get("name", G.get("kind", LAST_RESORT))),
		"entrance": String(_d(_d(T, "entrances"), String(plan.get("entrance_piece", ""))).get("name", G.get("entrance", LAST_RESORT))),
		"breacher": String(G.get("culture", LAST_RESORT)),
		"years_event": years_phrase(plan, _builder_years(plan), 7),
	}


## "some seven centuries ago": the theme's phrase for `years` (salt picks among the phrases of the band).
static func years_phrase(plan: Dictionary, years: int, salt := 0) -> String:
	var T := text()
	var nums: Array = _a(T, "numbers")
	for band_v: Variant in _a(T, "years"):
		var band: Dictionary = band_v if band_v is Dictionary else {}
		if years <= int(band.get("max", 0)):
			var raw := _pick(_a(band, "text"), plan, S_YEARS, salt, "")
			var tens := maxi(1, int(round(years / 10.0))) * 10
			var cent := clampi(int(round(years / 100.0)), 1, maxi(1, nums.size() - 1))
			return _fill(raw, {"tens": str(tens), "hundred": str(maxi(100, int(round(years / 10.0)) * 10)),
				"centuries": String(nums[cent]) if cent < nums.size() else str(cent)})
	return ""


# ------------------------------------------------------------------ hooks

## The NoticeFeed and journal records of this dungeon, in the shapes those systems take today (NoticeFeed.push_*,
## ValleySurfaces `add_journal`). The caller fills `player_slot`, `tick`, `now_ms`, `event_id` and `witnessed` in each
## ctx when it fires one; everything else is here. Deeds the systems lack a kind for are listed under `proposed`
## (docs/slice/site-dungeons/STORY.md, "New entry kinds").
##   {site_id, name, title, situation, settlement_id,
##    notice: {call: "push_situation", situation_kind, stage: "simmer", ctx},
##    rumours: [String], journal: {open: Journal, done: Journal},
##    deeds: {dungeon_cleared: [Push..., Journal], dungeon_looted: [Journal], boss_slain: [Push, Journal],
##            secret_found: [Journal]}, proposed: {deed_id: {feed, kind, why}}}
##   Push = {call: "push_event" | "push_deed" | "push_situation", kind | situation_kind, stage?, ctx}
##   Journal = {op: "add_journal", args: {kind: "dungeon", title, body}}
static func hooks(plan: Dictionary, near: Dictionary = {}, overrides: Dictionary = {}) -> Dictionary:
	var sid := _near_id(near)
	var ttl := journal_title(plan, near)
	var sit := String(_reason(plan).get("situation", "threat"))
	var base := {"settlement_id": sid, "importance": 0.5, "player_caused": false, "site_id": String(plan.get("site_id", "")),
		"tick": 0, "event_id": 0}
	var c_notice := base.duplicate()
	c_notice["text"] = notice(plan, near)
	var c_clear := base.duplicate()
	c_clear["text"] = _cap(journal(plan, "cleared", near))
	c_clear["importance"] = 0.8
	c_clear["player_caused"] = true
	c_clear["is_actor"] = true
	var c_boss := c_clear.duplicate()
	var fell := DbBossBook.fallen_page(plan, near)        # cloud DB: a lord's own words, where he has some
	var on_his_card := not DbBossBook.card(plan, near).is_empty()                         # (his fall is told on the screen by the card of his hall, DbBossLive._finish: the page is for the journal)
	if fell == "":
		fell = journal(plan, "boss_slain", near)
	c_boss["text"] = _cap(fell)
	c_boss["importance"] = 0.9
	var out := {
		"site_id": String(plan.get("site_id", "")),
		"name": name(plan, near),
		"title": ttl,
		"situation": sit,
		"settlement_id": sid,
		"notice": {"call": "push_situation", "situation_kind": sit, "stage": "simmer", "ctx": c_notice},
		"rumours": rumours(plan, near),
		"journal": {"open": _journal_op(ttl, journal(plan, "open", near)), "done": _journal_op(ttl, journal(plan, "done", near))},
		"deeds": {
			"dungeon_cleared": [
				{"call": "push_event", "kind": "SiteCleared", "ctx": c_clear},
				{"call": "push_situation", "situation_kind": sit, "stage": "closed", "ctx": c_clear},
				_journal_op(ttl, journal(plan, "done", near)),
			],
			"boss_slain": ([] if on_his_card else [{"call": "push_deed", "kind": "Defeat", "ctx": c_boss}]) + [_journal_op(ttl, fell)],
			"dungeon_looted": [_journal_op(ttl, journal(plan, "looted", near))],
			"secret_found": [_journal_op(ttl, journal(plan, "secret_found", near))],
		},
		"proposed": {
			"dungeon_looted": {"feed": "world_events", "kind": "event.TreasureFound",
				"why": "no surfacing entry says a hoard came out of a dungeon; rumour + chronicle_page, background"},
			"secret_found": {"feed": "none", "kind": "", "why": "journal only: a found door is the finder's knowledge"},
		},
	}
	var marks_scale := resolve_history_marks(overrides)
	if not is_equal_approx(marks_scale, 1.0):
		var mark_seed := {"era_layers": plan.get("era_layers", [])}
		out["history_marks"] = apply_history_marks(mark_seed, overrides)
	return out


static func _journal_op(title: String, body: String) -> Dictionary:
	return {"op": "add_journal", "args": {"kind": "dungeon", "title": title, "body": _cap(body)}}


# ------------------------------------------------------------------ lint

## Every id kinds.json uses that has no text here, as "section:id" strings (empty = complete).
static func lint(kinds: Dictionary, T: Dictionary = {}) -> Array[String]:
	var TT: Dictionary = T if not T.is_empty() else text()
	var miss: Array[String] = []
	var reasons_seen := {}
	for kind: String in _sorted_keys(_d(kinds, "kinds")):
		var K: Dictionary = _d(kinds, "kinds")[kind]
		var KT: Dictionary = _d(_d(TT, "kinds"), kind)
		for f: String in ["name", "short", "tone"]:
			if String(KT.get(f, "")) == "":
				miss.append("kind.%s:%s" % [f, kind])
		if _a(KT, "nouns").is_empty() or _a(KT, "adjs").is_empty():
			miss.append("kind.names:%s" % kind)
		var ent := String(K.get("entrance", ""))
		if ent != "" and (String(_d(_d(TT, "entrances"), ent).get("name", "")) == "" or String(_d(_d(TT, "entrances"), ent).get("line", "")) == ""):
			miss.append("entrance:%s" % ent)
		for fac: String in _sorted_keys(_d(K, "factions")):
			if String(_d(_d(TT, "factions"), fac).get("name", "")) == "":
				miss.append("faction:%s" % fac)
		for role: String in _sorted_keys(_d(K, "purposes")):
			for pid: Variant in _a(_d(K, "purposes"), role):
				if String(_d(TT, "purposes").get(String(pid), "")) == "":
					miss.append("purpose:%s" % String(pid))
		for rid: String in _sorted_keys(_d(K, "reasons")):
			reasons_seen[rid] = true
		for rw: String in _sorted_keys(_d(K, "rewards")):
			var RW: Dictionary = _d(_d(TT, "rewards"), rw)
			for band: String in ["low", "mid", "high"]:
				if _a(_d(RW, kind), band).is_empty() and _a(_d(RW, "default"), band).is_empty():
					miss.append("reward:%s.%s.%s" % [rw, kind, band])
		for cul: String in _sorted_keys(_d(K, "builder_cultures")):
			if cul != "" and _culture_display(cul).is_empty():
				miss.append("culture:%s" % cul)
	for fac: String in _sorted_keys(_d(kinds, "factions")):
		if String(_d(_d(TT, "factions"), fac).get("name", "")) == "":
			miss.append("faction:%s" % fac)
	for rid: String in _sorted_keys(reasons_seen):
		var R: Dictionary = _d(_d(TT, "reasons"), rid)
		if String(R.get("title", "")) == "":
			miss.append("reason.title:%s" % rid)
		if _a(R, "notice").is_empty():
			miss.append("reason.notice:%s" % rid)
		if _a(R, "rumours").size() < 3:
			miss.append("reason.rumours:%s" % rid)
		for k: String in ["journal_open", "journal_done"]:
			if _a(R, k).is_empty():
				miss.append("reason.%s:%s" % [k, rid])
	for cause: String in ["delving", "collapse", "flood", "rebuild"]:
		if _a(_d(_d(TT, "eras"), "breach"), cause).is_empty():
			miss.append("era.breach:%s" % cause)
	for e: String in ["builder", "builder_anon", "formed", "occupant"]:
		if _a(_d(TT, "eras"), e).is_empty():
			miss.append("era:%s" % e)
	for ev: String in EVENTS:
		for tone: String in ["dark", "regal", "plain"]:
			if _a(_d(_d(TT, "events"), ev), tone).is_empty():
				miss.append("event:%s.%s" % [ev, tone])
	return miss


# ------------------------------------------------------------------ internals

static func _reason(plan: Dictionary) -> Dictionary:
	var st: Dictionary = plan.get("story", {}) if plan.get("story") is Dictionary else {}
	return _d(_d(text(), "reasons"), String(st.get("reason", "")))


## A line from `pool` (else `fallback`), tokens resolved; the first candidate that resolves completely wins.
static func _line(pool: Array, fallback: Array, ctx: Dictionary, plan: Dictionary, salt: int, n: int) -> String:
	for src: Array in [pool, fallback]:
		if src.is_empty():
			continue
		var start := _draw(plan, salt, n, 0, src.size() - 1)
		for k in src.size():
			var s := _resolve(String(src[(start + k) % src.size()]), ctx)
			if s != "":
				return s
	return ""


## Fills {tokens} from ctx; "" when a token stays unresolved (the caller falls back), sentence-capitalised.
static func _resolve(raw: String, ctx: Dictionary) -> String:
	if raw == "":
		return ""
	var s := _fill(raw, ctx)
	if _has_token(s):
		return ""
	return _cap(s.strip_edges())


static func _fill(raw: String, vals: Dictionary) -> String:
	var s := raw
	for k: Variant in vals.keys():
		s = s.replace("{%s}" % String(k), String(vals[k]))
	return s


static func _has_token(s: String) -> bool:
	if _token_re == null:
		_token_re = RegEx.create_from_string("\\{[A-Za-z_]+\\}")
	return _token_re.search(s) != null


## Upper-cases the first letter of each sentence start ("the barrow..." -> "The barrow...").
static func _cap(s: String) -> String:
	if s == "":
		return s
	var out := s.substr(0, 1).to_upper() + s.substr(1)
	for stop: String in [". ", "! ", "? "]:                # ({near}, {boss} may begin a later sentence: "the great cave troll ...")
		var at := out.find(stop)
		while at >= 0:
			var i := at + stop.length()
			if i < out.length():
				out = out.substr(0, i) + out.substr(i, 1).to_upper() + out.substr(i + 1)
			at = out.find(stop, i)
	return out


static func _draw(plan: Dictionary, salt: int, n: int, lo: int, hi: int) -> int:
	if hi <= lo:
		return lo
	return RealmRng.draw_int_range(int(plan.get("seed", 0)), salt, RealmRng.STREAM_CNT_TEXT, 0x7E, n, lo, hi)


static func _pick(pool: Array, plan: Dictionary, salt: int, n: int, fallback: String) -> String:
	if pool.is_empty():
		return fallback
	return String(pool[_draw(plan, salt, n, 0, pool.size() - 1)])


## A weighted pick over [[text, weight], ...] (or plain strings, weight 1).
static func _pick_weighted(opts: Variant, plan: Dictionary, salt: int, n: int) -> String:
	if not (opts is Array) or (opts as Array).is_empty():
		return ""
	var texts: Array = []
	var ws: Array = []
	for o: Variant in opts:
		if o is Array and (o as Array).size() >= 2:
			texts.append(String(o[0]))
			ws.append(float(o[1]))
		elif o is String:
			texts.append(String(o))
			ws.append(1.0)
	if texts.is_empty():
		return ""
	var i := RealmRng.pick_weighted(ws, int(plan.get("seed", 0)), salt, RealmRng.STREAM_CNT_TEXT, 0x7F, n)
	return String(texts[clampi(i, 0, texts.size() - 1)])


static func _shuffled(items: Array, plan: Dictionary, salt: int) -> Array:
	var a := items.duplicate()
	for k in range(a.size() - 1, 0, -1):
		var j := _draw(plan, salt, 100 + k, 0, k)
		var t: Variant = a[k]
		a[k] = a[j]
		a[j] = t
	return a


static func _near_name(near: Dictionary) -> String:
	return String(near.get("name", "")).strip_edges()


static func _near_id(near: Dictionary) -> int:
	for k: String in ["settlement_id", "id", "settlement"]:
		var v: Variant = near.get(k, null)
		if v is int:
			return int(v)
		if v is float:
			return int(v)
		if v is String and String(v).is_valid_int():
			return String(v).to_int()
	return 0


## The place word of a name: the near settlement's name (most of the time), else a place-like family name from
## the builders' (or near settlement's, or the theme's default) culture grammar.
static func _place(plan: Dictionary, near: Dictionary) -> String:
	var nn := _near_name(near)
	if nn != "" and _draw(plan, S_PLACE, 0, 0, 9) < 6:
		return nn
	return HamletPeople.generate(_name_culture(plan, near), "family", int(plan.get("seed", 0)), S_PLACE)


static func _given(plan: Dictionary, near: Dictionary) -> String:
	return HamletPeople.generate(_name_culture(plan, near), "given_m", int(plan.get("seed", 0)), S_GIVEN)


static func _name_culture(plan: Dictionary, near: Dictionary) -> String:
	var c := _builder_culture(plan)
	if c == "":
		c = String(near.get("culture", ""))
	if c == "" or _culture_display(c).is_empty():
		c = String(text().get("default_culture", ""))
	return c


static func _builder_culture(plan: Dictionary) -> String:
	for e: Variant in plan.get("era_layers", []):
		if e is Dictionary and String((e as Dictionary).get("era", "")) == "builder":
			return String((e as Dictionary).get("culture", ""))
	return ""


static func _builder_years(plan: Dictionary) -> int:
	for e: Variant in plan.get("era_layers", []):
		if e is Dictionary and String((e as Dictionary).get("era", "")) in ["builder", "formed"]:
			return int((e as Dictionary).get("years_ago", 0))
	return 0


static func _years_event(plan: Dictionary, e: Dictionary, salt: int) -> String:
	return years_phrase(plan, int(e.get("years_ago", 0)), salt + 13)


static func _builder_word(plan: Dictionary, field: String) -> String:
	return _culture_word(_builder_culture(plan), field)


static func _culture_word(culture: String, field: String) -> String:
	var d := _culture_display(culture)
	var w := String(d.get(field, ""))
	if w != "":
		return w
	var G: Dictionary = _d(text(), "generic")
	return String(G.get("culture_adj" if field == "adjective" else "culture", LAST_RESORT))


static func _culture_display(culture: String) -> Dictionary:
	if culture == "" or not culture.is_valid_identifier():
		return {}
	_tables.lock()
	_follow_theme()
	if not _culture_cache.has(culture):
		var v: Variant = ThemeData.load_json(CULTURE_SUB % culture)
		_culture_cache[culture] = ((v as Dictionary).get("display", {}) as Dictionary) if v is Dictionary and (v as Dictionary).get("display") is Dictionary else {}
	var out: Dictionary = _culture_cache[culture]
	_tables.unlock()
	return out


## The boss's species name, lower case for use inside a sentence ("hill troll").
static func _boss_word(plan: Dictionary) -> String:
	_tables.lock()
	_follow_theme()
	if _species_cache.is_empty():
		var v: Variant = ThemeData.load_json(SPECIES_SUB)
		_species_cache = (v as Dictionary).get("species", {}) if v is Dictionary and (v as Dictionary).get("species") is Dictionary else {"_": {}}
	var species := _species_cache
	_tables.unlock()
	var packs: Array = (plan.get("occupants") as Dictionary).get("packs", []) if plan.get("occupants") is Dictionary else []
	for pk: Variant in packs:
		if pk is Dictionary and String((pk as Dictionary).get("role", "")) == "boss":
			var nm := String(_d(species, String((pk as Dictionary).get("species", ""))).get("name", ""))
			if nm != "":
				return nm.to_lower()
	return String(_d(text(), "generic").get("boss", LAST_RESORT))


static func _d(d: Variant, k: String) -> Dictionary:
	if d is Dictionary:
		var v: Variant = (d as Dictionary).get(k, null)
		if v is Dictionary:
			return v
	return {}


static func _a(d: Variant, k: String) -> Array:
	if d is Dictionary:
		var v: Variant = (d as Dictionary).get(k, null)
		if v is Array:
			return v
	return []


static func _sorted_keys(d: Dictionary) -> Array:
	var ks: Array = []
	for k: Variant in d.keys():
		ks.append(String(k))
	ks.sort()
	return ks
