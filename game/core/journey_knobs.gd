extends RefCounted
## New Journey knobs on the live path (lane c-config, docs/slice/config/README.md).
##
## The menu hands the journey's world overrides (`session_config.overrides`, validated by the Living Valley into
## `ValleySession.game_session.config_overrides`) to the scenes. This file is the one place the live readers fetch
## them from, so each reader needs a single call:
##   - ValleyDeeds.ensure          -> the valley PersonStore (people, dialogue, crime, notables knobs)
##   - ValleyQuestBoard.ensure_density -> the M5 director and beat engine (quests.*, content.dark_events)
##   - ValleySpellCaster.bind_session -> magic.* and sim.fire_response* on every matter site
##   - RigActor.setup              -> combat.difficulty / hit_stop / directional_assist / defeat_outcomes
##   - ValleySession.boot          -> world.climate picks the valley's weather climate; player.skill_rate and
##                                    player.perk_pace set the valley's weapon skills (apply_progression)
##   - LivingValley._ready         -> New Journey's combat style, gore and starting view become the slot's prefs
##   - HamletDemo / SiteSource     -> the hamlet's Chronicle is created with the journey's rule sets
##   - MainMenu                    -> history.epoch_years (years of history) and history.start_mode (watch first)
## Only keys present in the overrides change anything: an untouched journey reads exactly what it read before.

const _DataRoot = preload("res://core/data_root.gd")

## Node metadata a world scene may carry instead of a `session` (any scene that is not the valley).
const META := &"journey_overrides"

## RigActor.config keys taken from the journey. combat.permadeath is not one of them: the save policy (ironman) is
## live, but the valley has no death screen yet, so a killed player would be stranded (README "What remains").
const COMBAT_KEYS: Array[String] = ["combat.difficulty", "combat.hit_stop", "combat.directional_assist", "combat.defeat_outcomes",
	"combat.wounds", "combat.npc_mercy", "combat.friendly_fire", "combat.helmet_vision"]

## Player-scope knobs offered by New Journey and the per-slot client pref each one sets (ClientPrefsStore.from_dict).
## camera.default is the view the journey begins in: set (the player changed the row) it becomes the slot's Settings >
## Camera View pref, which LivingValley._starting_view reads; untouched, the slot keeps its own Settings view.
const PLAYER_PREFS := {
	"combat.style": "gameplay.combat_style",
	"combat.directional_assist": "gameplay.directional_assist",
	"content.gore": "gameplay.gore",
	"camera.default": "camera.perspective",
}

## world.climate -> the biome whose weather the valley lives under (data/biomes/<id>.json `weather`, placement
## temperature closest to the option's mean). The temperate default is the valley's own meadow.
const CLIMATE_WEATHER := {
	"frozen": "tundra",
	"cold": "taiga",
	"temperate": "temperate_meadow",
	"warm": "river_delta",
	"hot": "jungle",
}
const DEFAULT_WEATHER_BIOME := "temperate_meadow"

## The history a journey opens on when the realm's rules leave history.epoch_years alone: the schema's own default
## (GAME_PLAN 2.3; it was 5 until 2026-12-23). A test or tool that wants a young world asks for its years itself.
const DEFAULT_PROLOGUE_YEARS := 100

## ValleySpellCaster.knobs keys (world magic/fire knobs + explicit machine-scope budgets).
const CASTER_KEYS: Array[String] = [
	"magic.cost_scale", "magic.backlash", "magic.cast_variance", "magic.will_regen", "magic.schools",
	"magic.cell_cap", "magic.cells_per_second", "magic.burning_cells_cap", "perf.matter_radius_m",
	"sim.fire_response", "sim.fire_response_delay_s", "systems.fire_spread",
	"systems.magic", "magic.prevalence",
]

## NotablesV2Sim.configure keys (Council politics, plots, elections, succession crises & law harshness).
const NOTABLES_KEYS: Array[String] = [
	"politics.law_harshness", "politics.election_volatility", "politics.plot_rate",
	"politics.succession_crisis_rate", "systems.plots", "systems.succession_crises",
]

## WeaponSkills.configure keys (the valley's use-based weapon skills, ProgressionWorld.weapon_skills).
const SKILL_KEYS := {
	"player.skill_rate": "skill_rate",
	"player.perk_pace": "perk_pace",
}

## DensityDirector.configure keys (and the two arrival knobs it keeps as fields).
const DIRECTOR_KEYS := {
	"quests.density": "density",
	"quests.director_strength": "director_strength",
	"content.dark_events": "dark_events",
	"quests.moot_enabled": "moot_enabled",
	"quests.clock_speed": "clock_speed",
	"quests.twist_rate": "twist_rate",
	"quests.complication_rate": "complication_rate",
}

## Rules whose reader starts from another value than the schema's default: a world that leaves them alone says them
## outright. politics.plot_rate: the menu shows "high" (The Old Empire: will it hold?), NotablesV2Sim starts at medium.
const SAID_OUTRIGHT: Array[String] = ["politics.plot_rate"]

static var _schema_cache: Dictionary = {}
static var _preset_cache: Dictionary = {}


## The journey's validated world overrides held by `holder`: a ValleySession (its GameSession's config_overrides), a
## GameSession, or any object with a `session` that is one of those. {} when there are none.
static func overrides_of(holder: Object) -> Dictionary:
	if not is_instance_valid(holder):
		return {}
	var ov: Variant = holder.get(&"config_overrides")
	if ov is Dictionary:
		return ov as Dictionary
	var gs: Variant = holder.get(&"game_session")
	if gs is Object and is_instance_valid(gs):
		var gov: Variant = (gs as Object).get(&"config_overrides")
		if gov is Dictionary:
			return gov as Dictionary
	var sess: Variant = holder.get(&"session")
	if sess is Object and is_instance_valid(sess) and (sess as Object).get_instance_id() != holder.get_instance_id():
		return overrides_of(sess as Object)
	return {}


## The rules the chosen world itself brings (data/config/presets/<preset>.json with what it inherits, root first),
## typed by the schema. The menu hands on only the rows the player changed, so without this the walked country read the
## schema's defaults in every preset (cloud PR: Dark Age's monsters, magic, cults and roads were The Old Empire's).
## {} for The Old Empire (the defaults are that world) and for a preset that is not there.
static func preset_rules(preset: String) -> Dictionary:
	if _preset_cache.has(preset):
		return (_preset_cache[preset] as Dictionary).duplicate(true)
	var chain: Array[Dictionary] = []
	var seen := {}
	var cur := preset
	while cur != "" and cur.is_valid_filename() and not seen.has(cur) and chain.size() < 4:
		seen[cur] = true
		var doc: Variant = _DataRoot.load_json("config/presets/%s.json" % cur)
		if not (doc is Dictionary):
			break
		chain.append(doc as Dictionary)
		var up: Variant = (doc as Dictionary).get("inherits")
		cur = String(up) if up is String else ""
	var defs := _knob_defs()
	var out := {}
	for i in range(chain.size() - 1, -1, -1):
		var ov: Variant = chain[i].get("overrides", {})
		if ov is Dictionary:
			for k: Variant in ov as Dictionary:
				out[String(k)] = _typed(String((defs.get(String(k), {}) as Dictionary).get("type", "")), (ov as Dictionary)[k])
	_preset_cache[preset] = out
	return out.duplicate(true)


## The rules of a preset whose pack is off, as the journey's save has them (PackPresets.keep). Returns them typed.
static func keep_preset_rules(preset: String, rules: Dictionary) -> Dictionary:
	var defs := _knob_defs()
	var out := {}
	for k: Variant in rules:
		if defs.has(String(k)):
			out[String(k)] = _typed(String((defs[String(k)] as Dictionary).get("type", "")), rules[k])
	_preset_cache[preset] = out
	return out.duplicate(true)


## The whole rules of a journey: the chosen world's own, with the player's changed rows (`own`) over them. This is what
## GameSession.config_overrides holds, so every live reader sees the world that was picked.
static func world_rules(preset: String, own: Dictionary) -> Dictionary:
	var out := preset_rules(preset)
	for k: String in SAID_OUTRIGHT:
		if not out.has(k) and (_knob_defs().get(k, {}) as Dictionary).has("default"):
			out[k] = _knob_defs()[k]["default"]
	for k: Variant in own:
		out[k] = own[k]
	return out


## The rows of `ov` the player changed himself: a trip carries the whole rules (journey_state), and what the chosen world
## brings anyway is not kept as the player's own.
static func own_rows(preset: String, ov: Dictionary) -> Dictionary:
	var base := world_rules(preset, {})
	var out := {}
	for k: Variant in ov:
		if not (base.has(k) and RealmRng.canonical_json(base[k]) == RealmRng.canonical_json(ov[k])):
			out[k] = ov[k]
	return out


## `next` with the schema's default for every rule `before` set and `next` leaves alone, so that models which keep the
## last value they were given (apply_knobs) go back to it when another journey is loaded into the same session.
static func with_resets(next: Dictionary, before: Dictionary) -> Dictionary:
	var out := next.duplicate(true)
	var defs := _knob_defs()
	for k: Variant in before:
		if not out.has(k) and (defs.get(String(k), {}) as Dictionary).has("default"):
			var kd: Dictionary = defs[String(k)]
			out[k] = _typed(String(kd.get("type", "")), kd["default"])
	return out


## JSON numbers are floats; whole-number rules are read as ints everywhere else.
static func _typed(ktype: String, v: Variant) -> Variant:
	if ktype == "int" and v is float:
		return int(v)
	if ktype == "int_range" and v is Array:
		return (v as Array).map(func(x: Variant) -> int: return int(x))
	return v.duplicate(true) if (v is Dictionary or v is Array) else v


## The overrides of the world scene `n` lives in: the nearest ancestor (or `n`) carrying META, or a `session`.
static func of_node(n: Node) -> Dictionary:
	var cur: Node = n
	while cur != null:
		if cur.has_meta(META):
			var m: Variant = cur.get_meta(META)
			return m as Dictionary if m is Dictionary else {}
		var sess: Variant = cur.get(&"session")
		if sess is Object and sess != null:
			var got := overrides_of(sess as Object)
			if not got.is_empty():
				return got
		cur = cur.get_parent()
	return {}


## RigActor hook: merges the journey's combat knobs into `actor.config` now when it is in a world, else once it
## enters one. Idempotent.
static func merge_combat(actor: Node) -> void:
	if actor == null:
		return
	if actor.is_inside_tree():
		_merge_combat_now(actor)
	elif not actor.tree_entered.is_connected(_merge_combat_now.bind(actor)):
		actor.tree_entered.connect(_merge_combat_now.bind(actor), CONNECT_ONE_SHOT)


static func _merge_combat_now(actor: Node) -> void:
	var ov := of_node(actor)
	if ov.is_empty():
		return
	var cfg: Variant = actor.get(&"config")
	if not (cfg is Dictionary):
		return
	for k: String in COMBAT_KEYS:
		if ov.has(k):
			(cfg as Dictionary)[k] = ov[k]


## The DensityDirector.configure dictionary for these overrides ({} when none apply).
static func director_cfg(ov: Dictionary) -> Dictionary:
	var out := {}
	for k: String in DIRECTOR_KEYS:
		if ov.has(k):
			out[DIRECTOR_KEYS[k]] = ov[k]
	if out.has("density"):
		out["density"] = float(out["density"])
	return out


## Applies the journey's quest knobs to a SituationDensityDirector. Returns configure()'s result ({"ok": true} when
## nothing applies).
static func apply_director(director: Object, ov: Dictionary) -> Dictionary:
	if director == null or ov.is_empty():
		return {"ok": true}
	if ov.has("quests.opening_hook"):
		director.set(&"opening_hook", bool(ov["quests.opening_hook"]))
	if ov.has("quests.arrival_director_days"):
		director.set(&"arrival_director_days", int(ov["quests.arrival_director_days"]))
	var cfg := director_cfg(ov)
	if cfg.is_empty():
		return {"ok": true}
	var res: Dictionary = director.call(&"configure", cfg)
	if not bool(res.get("ok", false)):
		push_warning("JourneyKnobs: the quest director refused the journey's knobs: %s" % String(res.get("error", "")))
	return res


## Writes the journey's magic / fire-response knobs into a ValleySpellCaster's `knobs`.
static func apply_caster(knobs: Dictionary, ov: Dictionary) -> void:
	for k: String in CASTER_KEYS:
		if ov.has(k):
			knobs[k] = ov[k]


## Sets the journey's progression knobs on ProgressionWorld (weapon_skills, companion_party, property_deeds).
## Returns {"ok": true} when nothing applies or all applied cleanly.
static func apply_progression(progression: Object, ov: Dictionary) -> Dictionary:
	if progression == null or ov.is_empty():
		return {"ok": true}
	var last_res: Dictionary = {"ok": true}
	var cfg := {}
	for k: String in SKILL_KEYS:
		if ov.has(k):
			cfg[SKILL_KEYS[k]] = float(ov[k])
	var ws: Variant = progression.get(&"weapon_skills")
	if not cfg.is_empty() and ws is Object and ws != null:
		last_res = (ws as Object).call(&"configure", cfg)
		if not bool(last_res.get("ok", false)):
			push_warning("JourneyKnobs: the weapon skills refused the journey's knobs: %s" % String(last_res.get("error", "")))
	if ov.has("player.companion_cap"):
		var cp: Variant = progression.get(&"companion_party")
		if cp is Object and cp != null:
			(cp as Object).set(&"companion_cap", clampi(int(ov["player.companion_cap"]), 0, 4))
	if ov.has("player.property_upkeep"):
		var pd: Variant = progression.get(&"property_deeds")
		if pd is Object and pd != null and (pd as Object).has_method(&"configure_upkeep"):
			var pr: Dictionary = (pd as Object).call(&"configure_upkeep", float(ov["player.property_upkeep"]))
			if not bool(pr.get("ok", false)):
				push_warning("JourneyKnobs: property_deeds refused player.property_upkeep: %s" % String(pr.get("error", "")))
				last_res = pr
	return last_res


## Sets the journey's Council / politics knobs on NotablesV2Sim. Returns configure()'s result.
static func apply_notables(notables: Object, ov: Dictionary) -> Dictionary:
	if notables == null or ov.is_empty():
		return {"ok": true}
	var cfg := {}
	for k: String in NOTABLES_KEYS:
		if ov.has(k):
			cfg[k] = ov[k]
	if cfg.is_empty():
		return {"ok": true}
	var res: Dictionary = notables.call(&"configure", cfg)
	if not bool(res.get("ok", false)):
		push_warning("JourneyKnobs: notables refused the journey's knobs: %s" % String(res.get("error", "")))
	return res


## The biome whose weather the valley lives under for world.climate ("" keeps the caller's own).
static func weather_biome(ov: Dictionary) -> String:
	if not ov.has("world.climate"):
		return ""
	return String(CLIMATE_WEATHER.get(String(ov["world.climate"]), DEFAULT_WEATHER_BIOME))


## Puts a WeatherClimateSim under the journey's climate (nothing when world.climate is not set). Returns the biome
## used ("" when unchanged).
static func apply_climate(weather_sim: Object, ov: Dictionary) -> String:
	var wb := weather_biome(ov)
	if weather_sim == null or wb == "" or String(weather_sim.get(&"biome_id")) == wb:
		return ""
	weather_sim.call(&"set_biome", wb)
	return wb


## Sets the New Journey's player-scope choices (combat style, gore, camera) as `slot`'s client prefs. Returns the
## pref keys written.
static func apply_player_prefs(prefs_store: Object, slot: int, ov: Dictionary) -> Array[String]:
	var wrote: Array[String] = []
	if prefs_store == null or ov.is_empty():
		return wrote
	for k: String in PLAYER_PREFS:
		if ov.has(k):
			var res: Dictionary = prefs_store.call(&"set_pref", slot, String(PLAYER_PREFS[k]), ov[k])
			if bool(res.get("ok", false)):
				wrote.append(String(PLAYER_PREFS[k]))
	return wrote


## The Chronicle `create_with` rule sets (key -> JSON text) for these overrides, typed by the schema. World-scope
## knobs only: player and machine knobs never enter the Chronicle.
static func chronicle_sets(ov: Dictionary) -> Dictionary:
	var sets := {}
	if ov.is_empty():
		return sets
	var defs := _knob_defs()
	var keys := ov.keys()
	keys.sort()
	for kv: Variant in keys:
		var k := String(kv)
		var kd: Dictionary = defs.get(k, {})
		if kd.is_empty() or String(kd.get("scope", "world")) != "world" or String(kd.get("type", "")) == "macro":
			continue
		sets[k] = _chronicle_text(String(kd.get("type", "")), ov[kv])      # packs' ids and all: CultureRegistry.told decides what the core gets
	return sets


static func _chronicle_text(ktype: String, val: Variant) -> String:
	match ktype:
		"int":
			return str(int(val))
		"int_range":
			if val is Array and (val as Array).size() == 2:
				return "[%d,%d]" % [int((val as Array)[0]), int((val as Array)[1])]
		"bool":
			return "true" if bool(val) else "false"
		"float":
			var s := "%.6f" % float(val)
			while s.ends_with("0") and not s.ends_with(".0"):
				s = s.substr(0, s.length() - 1)
			return s
	return JSON.stringify(val)


## Years of history the journey opens on: the menu's history.epoch_years, exactly as its row shows it. The menu starts
## that row at the established prologue (DEFAULT_PROLOGUE_YEARS) unless a preset sets it (Dark Age 150, ...), so an
## untouched journey keeps its 5 years. `schema_config` is the menu's M6SchemaConfig.
static func prologue_years(schema_config: Object) -> int:
	if schema_config == null:
		return DEFAULT_PROLOGUE_YEARS
	var v: Variant = schema_config.call(&"get_value", "history.epoch_years")
	if v == null:
		return DEFAULT_PROLOGUE_YEARS
	return clampi(int(v), 0, 300)


## A world whose rules say wars are frequent opens on one (cloud PR: in half the seeds of "A dozen feuding lords" the
## player's own realm was at peace). History runs on from one possible opening day to the next, WAR_WAIT_YEARS at most,
## until the realm of the town New Journey begins in is at war on that very day. A journey begins a few days before a
## holiday, up to a season away (JourneyStart.opening_start), and a war can end in that time: here the war outranks the
## fair and any day will do (`near` 0, which the menu hands on), unless the player set start.near_holiday_days himself.
## Where no such day comes, the journey begins on the first day any realm was at war, in the largest town of a realm that
## is (`home`; a big town is often a free city that keeps out of it), if that town has HOME_MIN_PEOPLE to fill the valley.
## Returns {waits, tick, own, near, home}: the opening day to begin on, `own` when the war is his realm's. When none was, `tick` is the
## first day on which any realm was at war (0: none), which lies behind: the caller grows the world again up to it.
const WAR_WAIT_YEARS := 8          # three left one feuding land in eight without a war of anybody's
const HOME_MIN_PEOPLE := 150


static func wait_for_war(ch: Object, schema_config: Object) -> Dictionary:
	var out := {"waits": 0, "tick": 0, "own": false, "near": -1, "home": 0}
	if ch == null or schema_config == null or not (String(schema_config.call(&"get_value", "politics.war_frequency")) in ["high", "constant"]):
		return out
	const Start := preload("res://scenes/valley/journey_start.gd")
	var mine: Dictionary = schema_config.call(&"get_user_overrides")
	var near := int(mine[Start.NEAR_HOLIDAY_KNOB]) if mine.has(Start.NEAR_HOLIDAY_KNOB) else 0
	out["near"] = near
	var last := int(ch.call(&"get_tick")) + WAR_WAIT_YEARS * 360 * 1440
	while int(ch.call(&"get_tick")) < last:
		var town := first_town(ch)
		var day := int(Start.opening_start(int(ch.call(&"get_tick")), _culture_of(ch, int(town.get("id", 0))), near)["day"]) * 1440
		if day > int(ch.call(&"get_tick")):
			ch.call(&"run_to_tick", day)
		town = first_town(ch)
		for r: Variant in ch.call(&"get_realms"):
			if not (r is Dictionary) or int((r as Dictionary).get("wars", 0)) <= 0 or not bool((r as Dictionary).get("alive", false)):
				continue
			if int((r as Dictionary).get("id", 0)) == int(town.get("owner", 0)):
				return {"waits": out["waits"], "tick": int(ch.call(&"get_tick")), "own": true, "near": near}
			if int(out["tick"]) == 0:
				var home := first_town(ch, true)
				if int(home.get("population", 0)) >= HOME_MIN_PEOPLE:
					out["tick"] = int(ch.call(&"get_tick"))
					out["home"] = int(home["id"])
		out["waits"] = int(out["waits"]) + 1
		ch.call(&"advance_days", maxi(near + 1, 15))          # past this holiday, to the next
	return out


## The town a new journey begins in unless the player picks another: the largest (SpawnPicker's roster order);
## `at_war`: the largest whose realm is at war.
static func first_town(ch: Object, at_war := false) -> Dictionary:
	var best := {}
	var fighting := {}
	for r: Variant in ch.call(&"get_realms") if at_war else []:
		if r is Dictionary and bool((r as Dictionary).get("alive", false)) and int((r as Dictionary).get("wars", 0)) > 0:
			fighting[int((r as Dictionary)["id"])] = true
	for t: Variant in ch.call(&"get_settlements"):
		if at_war and not (t is Dictionary and fighting.has(int((t as Dictionary).get("owner", 0)))):
			continue
		if t is Dictionary and (best.is_empty() or int((t as Dictionary).get("population", 0)) > int(best.get("population", 0))
				or (int((t as Dictionary).get("population", 0)) == int(best.get("population", 0)) and int((t as Dictionary)["id"]) < int(best["id"]))):
			best = t
	return best


## Where a journey begins in a world whose wild is at its worst (monsters.pressure very_high, whoever set it): not in the
## largest town, which a lucky founding made as large as an empire's (PLAY_3DAYS: 2,505 souls where "few hearths are left
## alight"), but in a small one that has people enough to fill the valley and of these the one where food is dearest. Not one
## that starves, burns or is besieged: want, not ruin. 0: this world's rules are others, or no town is of that size.
const HARD_HOME_MOST := 600


static func hard_home(ch: Object, schema_config: Object) -> int:
	if ch == null or schema_config == null or String(schema_config.call(&"get_value", "monsters.pressure")) != "very_high":
		return 0
	var best := 0
	var dearest := -1.0
	for t_v: Variant in ch.call(&"get_settlements"):
		if not (t_v is Dictionary):
			continue
		var t: Dictionary = t_v
		var n := int(t.get("population", 0))
		if n < HOME_MIN_PEOPLE or n > HARD_HOME_MOST or bool(t.get("famine", false)) or bool(t.get("besieged", false)) or bool(t.get("fire", false)):
			continue
		var dear := 0.0
		for g: Variant in (ch.call(&"get_settlement_prices", int(t["id"])) as Dictionary).get("goods", []):
			if g is Dictionary:
				dear += float((g as Dictionary).get("index_ratio", 1.0)) * float({"grain": 2.0, "meat_fish": 1.0}.get(String((g as Dictionary).get("theme_id", "")), 0.0))
		if dear > dearest or (is_equal_approx(dear, dearest) and int(t["id"]) < best):
			dearest = dear
			best = int(t["id"])
	return best


## The culture whose holidays set the opening day, as the valley will read it (ValleySession.settlement_culture).
## Whether the person `pid`, whose life the player takes up in `sid`, is still what he was chosen for on the day the journey would open,
## `near` days before a holiday: alive, the player, of the same rank. Asked of a copy of the world that runs ahead; `ch` stays where it is.
## The days between the choice and that day are lived by nobody: a crown of a war-beset realm was lost to a plot in them (seed 9 of The Old
## Empire), and its ruler arrived a noble. The journey then begins at once (MainMenu.launch_new_world).
static func holds_until_opening(ch: Object, sid: int, pid: int, near: int, schema_path: String) -> bool:
	if ch == null or pid == 0 or near <= 0 or not ch.has_method(&"save_snapshot"):
		return true
	const Start := preload("res://scenes/valley/journey_start.gd")
	var path := OS.get_user_data_dir().path_join("ahead_%d.tmp" % OS.get_process_id())
	var ahead: Object = ClassDB.instantiate(&"Chronicle")
	var ok := ahead != null and bool(ch.call(&"save_snapshot", path)) and bool(ahead.call(&"load_snapshot", path, schema_path))
	DirAccess.remove_absolute(path)
	if not ok:
		push_warning("JourneyKnobs: the days to the opening could not be looked into")
		return true
	var was := _rank_of(ch, pid)
	ahead.call(&"run_to_tick", int(Start.opening_start(int(ch.call(&"get_tick")), _culture_of(ch, sid), near)["tick"]))
	return _rank_of(ahead, pid) == was


## {who the first player is, alive, his role, the realm he leads}.
static func _rank_of(ch: Object, pid: int) -> Array:
	var role := ""
	for n: Dictionary in ch.call(&"get_notables", 0):
		if int(n["id"]) == pid:
			role = String(n.get("role", ""))
	var leads := 0
	for r: Dictionary in ch.call(&"get_realms"):
		if int(r.get("leader", 0)) == pid and bool(r.get("alive", false)):
			leads = int(r["id"])
	var is_he := (ch.call(&"players") as Array).any(func(p: Dictionary) -> bool: return int(p.get("person", 0)) == pid)
	return [is_he, bool((ch.call(&"plot_state", pid) as Dictionary).get("alive", false)), role, leads]


static func _culture_of(ch: Object, sid: int) -> String:
	var vm: Object = (load("res://scenes/valley/valley_map.gd") as GDScript).new()
	vm.call(&"build_from_chronicle", ch, sid)
	return String((vm.call(&"hamlet_by_settlement", sid) as Dictionary).get("culture", "hearthfolk"))


## True when the realm's rules ask to watch history first (history.start_mode = watch): New Journey then shows the
## History page before the origin page.
static func watches_history(schema_config: Object) -> bool:
	if schema_config == null:
		return false
	return String(schema_config.call(&"get_value", "history.start_mode")) == "watch"


## True when the menu's live Watch Mode world was not grown from the rules now chosen (the player changed a rule
## after the History page grew it), so the journey must grow it again.
static func watch_world_stale(watch_mode: Object, schema_config: Object) -> bool:
	if watch_mode == null or schema_config == null:
		return false
	var used: Variant = watch_mode.get(&"_overrides_sets")
	var want: Dictionary = schema_config.call(&"build_chronicle_sets")
	return not (used is Dictionary) or not _same_sets(used as Dictionary, want)


static func _same_sets(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	for k: Variant in a:
		if not b.has(k) or String(a[k]) != String(b[k]):
			return false
	return true


static func _knob_defs() -> Dictionary:
	if not _schema_cache.is_empty():
		return _schema_cache
	var s: Variant = _DataRoot.load_json("config/schema.json")
	if s is Dictionary:
		for kd: Variant in (s as Dictionary).get("knobs", []):
			if kd is Dictionary:
				_schema_cache[String((kd as Dictionary).get("key", ""))] = kd
	return _schema_cache
