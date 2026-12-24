class_name WorldSetupModel
extends UiPanelModel
## Full Production-Slice New Journey, Watch Mode & Adopt-Notable Model, headless (Phase B Skeleton).
##
## Binds to `M6WatchMode` + live `Chronicle` + `data/config/presets/*.json` + `CreatorRules`, giving any
## Title / World Setup screen one authoritative pure-data skeleton with ZERO Controls:
##   preset_cards()              all 6 Chronicle presets from data/config/presets/*.json, chosen marked.
##   select_preset(id)           picks preset; loads its overrides.
##   set_seed(seed_val)          sets world seed (>= 0).
##   set_override(key, val)      validates & stores a custom world rule override against data/config/schema.json.
##   start_world()               generates the live Chronicle via M6WatchMode with active preset + seed + overrides.
##   step_years(y) / step_days(d) advances the watched history (kingdoms rise & fall live).
##   watch_summary()             current year, date, map mode, standing/fallen realms, recent major event cards.
##   settlement_cards()          living Chronicle settlements sorted by id (chosen start marked, pop, realm).
##   choose_settlement(sid)      sets starting settlement_id & clears incompatible adopt_person.
##   notable_cards(sid_filter)   living Chronicle notables (filtered to starting town or whole world) to adopt.
##   choose_custom_hero(disc)    switches play mode to custom hero + CreatorRules discipline.
##   choose_adopt_notable(pid)   switches play mode to adopting an existing living Chronicle notable.
##   build_boot_opts()           returns the exact validated Dictionary for `ValleySession.boot(opts)`.

const FORMAT := "realm-world-setup-model/1"
const PRESET_ORDER: Array[String] = [
	"old_empire",  # theme-lint: ok (Chronicle config preset id)
	"shattered_provinces",
	"frontier_colonies",
	"free_cities",
	"dark_age",
	"daggerfall_classic",
]

var watch: M6WatchMode = null
var preset_id: String = "old_empire"  # theme-lint: ok (Chronicle config preset id)
var world_seed: int = 1
var theme_id: String = DataPacks.DEFAULT_THEME
var overrides: Dictionary = {}
var jump_in_year: int = 2
var start_place: String = "hub"
var settlement_id: int = 0
var play_mode: String = "custom"          # "custom" | "adopt"
var discipline: String = ""
var adopt_person_id: int = 0
var _schema_by_key: Dictionary = {}


func _init(p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_slot, p_strings)
	watch = M6WatchMode.new()
	discipline = CreatorRules.DEFAULT_DISCIPLINE
	_load_schema_index()


func _load_schema_index() -> void:
	_schema_by_key.clear()
	var sch: Variant = DataRoot.load_json("config/schema.json")
	if sch is Dictionary:
		for kb_v: Variant in (sch as Dictionary).get("knobs", []):
			if kb_v is Dictionary and (kb_v as Dictionary).has("key"):
				_schema_by_key[String((kb_v as Dictionary)["key"])] = kb_v


# ------------------------------------------------------------------ presets & rules

func preset_cards() -> Array:
	var out: Array = []
	for pid: String in Array(PRESET_ORDER) + PackPresets.ids().filter(func(m: String) -> bool: return PackPresets.fault(m) == ""):
		var doc: Variant = DataRoot.load_json("config/presets/%s.json" % pid)
		if not (doc is Dictionary):
			continue
		var d: Dictionary = doc
		var sel := pid == preset_id
		var lines: Array = []
		var pitch := String(d.get("pitch", ""))
		if pitch != "":
			lines.append(pitch)
		if bool(d.get("is_default", false)):
			lines.append(t("setup.preset.default_note"))
		var c := card(
			"preset.%s" % pid,
			String(d.get("label", pid.capitalize())),
			lines,
			status("active", "setup.preset.chosen") if sel else status("idle", "setup.preset.available"),
			true
		)
		c["preset_id"] = pid
		c["selected"] = sel
		out.append(c)
	return out


func select_preset(pid: String) -> bool:
	if not (pid in PRESET_ORDER):
		return false
	preset_id = pid
	return true


func set_seed(seed_val: int) -> bool:
	if seed_val < 0:
		return false
	world_seed = seed_val
	return true


func set_theme(p_theme_id: String) -> void:
	theme_id = ThemeData.normalize(p_theme_id)


func set_override(key: String, value: Variant) -> Dictionary:
	if not _schema_by_key.has(key):
		return {"ok": false, "error": error_message("unknown key %s" % key)}
	var kb: Dictionary = _schema_by_key[key]
	var ktype := String(kb.get("type", ""))
	if ktype == "enum":
		var opts: Array = kb.get("options", [])
		if not (String(value) in opts):
			return {"ok": false, "error": error_message("invalid option %s" % str(value))}
		overrides[key] = String(value)
	elif ktype == "bool":
		overrides[key] = bool(value)
	elif ktype == "int":
		var iv := int(value)
		var rng: Array = kb.get("range", [])
		if rng.size() == 2:
			iv = clampi(iv, int(rng[0]), int(rng[1]))
		overrides[key] = iv
	elif ktype == "float":
		var fv := float(value)
		var rng2: Array = kb.get("range", [])
		if rng2.size() == 2:
			fv = clampf(fv, float(rng2[0]), float(rng2[1]))
		overrides[key] = fv
	else:
		overrides[key] = value
	if key == "start.place":
		start_place = String(overrides[key])
	return {"ok": true, "key": key, "value": overrides[key]}


func clear_override(key: String) -> void:
	overrides.erase(key)


# ------------------------------------------------------------------ live watch mode

func start_world() -> Dictionary:
	var ov_sets := {}
	for k: Variant in overrides.keys():
		ov_sets[String(k)] = overrides[k]
	var r := watch.start_world(preset_id, world_seed, ov_sets)
	if bool(r.get("ok", false)):
		settlement_id = 0
		adopt_person_id = 0
		if jump_in_year > 0 and watch.ch != null and int(watch.ch.call(&"get_year")) < jump_in_year:
			watch.step_years(jump_in_year)
		var setls := settlement_cards()
		if not setls.is_empty():
			settlement_id = int((setls[0] as Dictionary).get("settlement_id", 0))
	return r


func step_years(years: int) -> Dictionary:
	var r := watch.step_years(years)
	if bool(r.get("ok", false)):
		jump_in_year = int(r.get("year", jump_in_year))
		_reconcile_adopt_still_alive()
	return r


func step_days(days: int) -> Dictionary:
	var r := watch.step_days(days)
	if bool(r.get("ok", false)):
		jump_in_year = int(r.get("year", jump_in_year))
		_reconcile_adopt_still_alive()
	return r


func set_map_mode(mode: int) -> Dictionary:
	return watch.set_map_mode(mode)


func set_paused(p: bool) -> void:
	watch.set_paused(p)


func is_world_ready() -> bool:
	return watch != null and M6WatchMode._is_live_chronicle(watch.ch)


func watch_summary() -> Dictionary:
	if not is_world_ready():
		return {
			"ready": false,
			"card": card("watch.summary", t("setup.watch.title"), [t("setup.needs_world")],
				status("idle", "setup.watch.not_started"), false, t("setup.needs_world")),
			"realms": [],
			"events": [],
		}
	var ch: Object = watch.ch
	var year := int(ch.call(&"get_year"))
	var date_s := String(ch.call(&"get_date"))
	var realms: Array = ch.call(&"get_realms")
	var setls: Array = ch.call(&"get_settlements")
	var alive_realms := 0
	var realm_cards: Array = []
	for rv: Variant in realms:
		if not (rv is Dictionary):
			continue
		var r: Dictionary = rv
		var alive := bool(r.get("alive", true))
		if alive:
			alive_realms += 1
		var rc := card(
			"realm.%d" % int(r.get("id", 0)),
			String(r.get("name", "")),
			[],
			status("active", "setup.watch.realm_standing") if alive else status("idle", "setup.watch.realm_fallen"),
			alive
		)
		rc["realm_id"] = int(r.get("id", 0))
		rc["alive"] = alive
		realm_cards.append(rc)
	var st := status("info", "setup.watch.paused") if watch.paused else status("active", "setup.watch.running")
	var summary_card := card(
		"watch.summary",
		t("setup.watch.title"),
		[
			t("setup.watch.year_summary", {"year": year, "date": date_s}),
			tp("setup.watch.realms_alive", alive_realms),
			tp("setup.watch.settlements", setls.size()),
		],
		st,
		true
	)
	var events := watch.collect_event_cards(0.45, true, 12)
	return {
		"ready": true,
		"year": year,
		"date": date_s,
		"map_mode": watch.map_mode,
		"state_hash": String(ch.call(&"state_hash")),
		"card": summary_card,
		"realms": realm_cards,
		"events": events,
	}


# ------------------------------------------------------------------ settlements & notables

func settlement_cards(limit: int = 24) -> Array:
	var out: Array = []
	if not is_world_ready():
		return out
	var realms_by_id := {}
	for rv: Variant in watch.ch.call(&"get_realms"):
		if rv is Dictionary:
			realms_by_id[int((rv as Dictionary).get("id", 0))] = String((rv as Dictionary).get("name", ""))
	var setls: Array = (watch.ch.call(&"get_settlements") as Array).duplicate()
	setls.sort_custom(func(a: Variant, b: Variant) -> bool:
		return int((a as Dictionary).get("id", 0)) < int((b as Dictionary).get("id", 0)))
	for sv: Variant in setls:
		if out.size() >= limit:
			break
		if not (sv is Dictionary):
			continue
		var s: Dictionary = sv
		var sid := int(s.get("id", 0))
		if sid <= 0:
			continue
		var sel := sid == settlement_id
		var rname := String(realms_by_id.get(int(s.get("owner", s.get("realm", 0))), ""))
		var lines: Array = [t("setup.place.pop_line", {"pop": int(s.get("pop", 0))})]
		if rname != "":
			lines.append(t("setup.place.realm_line", {"realm": rname}))
		var c := card(
			"start.%d" % sid,
			String(s.get("name", "")),
			lines,
			status("active", "setup.place.chosen") if sel else status("idle", "setup.place.available"),
			true
		)
		c["settlement_id"] = sid
		c["selected"] = sel
		c["culture_id"] = String(s.get("culture_id", ""))
		out.append(c)
	return out


func choose_settlement(sid: int) -> bool:
	if not is_world_ready() or sid <= 0:
		return false
	for sv: Variant in watch.ch.call(&"get_settlements"):
		if sv is Dictionary and int((sv as Dictionary).get("id", 0)) == sid:
			settlement_id = sid
			_reconcile_adopt_still_alive()
			return true
	return false


func notable_cards(only_chosen_settlement: bool = false, limit: int = 24) -> Array:
	var out: Array = []
	if not is_world_ready():
		return out
	var raw: Array = (watch.ch.call(&"get_notables", 0) as Array).duplicate()
	raw.sort_custom(func(a: Variant, b: Variant) -> bool:
		return int((a as Dictionary).get("id", 0)) < int((b as Dictionary).get("id", 0)))
	for nv: Variant in raw:
		if out.size() >= limit:
			break
		if not (nv is Dictionary):
			continue
		var n: Dictionary = nv
		var pid := int(n.get("id", 0))
		var res_sid := int(n.get("residence", 0))
		if pid <= 0:
			continue
		if only_chosen_settlement and settlement_id > 0 and res_sid != settlement_id:
			continue
		var sel := play_mode == "adopt" and adopt_person_id == pid
		var role_s := String(n.get("role", "notable"))
		var age_i := int(n.get("age", 25))
		var lines: Array = [t("setup.notable.age_role", {"role": role_s, "age": age_i})]
		var top_traits := _top_trait_words(n.get("traits", {}))
		if top_traits != "":
			lines.append(t("setup.notable.traits_line", {"traits": top_traits}))
		var c := card(
			"notable.%d" % pid,
			String(n.get("name", "")),
			lines,
			status("active", "setup.notable.chosen") if sel else status("idle", "setup.notable.available"),
			true
		)
		c["person_id"] = pid
		c["residence"] = res_sid
		c["selected"] = sel
		out.append(c)
	return out


func choose_custom_hero(disc_id: String = "") -> bool:
	var use_d := disc_id if disc_id != "" else discipline
	if CreatorRules.discipline(use_d).is_empty():
		return false
	play_mode = "custom"
	discipline = use_d
	adopt_person_id = 0
	return true


func choose_adopt_notable(person_id: int) -> bool:
	if not is_world_ready() or person_id <= 0:
		return false
	for nv: Variant in watch.ch.call(&"get_notables", 0):
		if nv is Dictionary and int((nv as Dictionary).get("id", 0)) == person_id:
			play_mode = "adopt"
			adopt_person_id = person_id
			var res_sid := int((nv as Dictionary).get("residence", 0))
			if res_sid > 0:
				settlement_id = res_sid
			return true
	return false


func mode_cards() -> Array:
	var c_custom := card(
		"mode.custom",
		t("setup.mode.custom_title"),
		[t("setup.mode.custom_body")],
		status("active", "journey.chosen") if play_mode == "custom" else status("idle", "journey.not_chosen"),
		true
	)
	c_custom["mode"] = "custom"
	var c_adopt := card(
		"mode.adopt",
		t("setup.mode.adopt_title"),
		[t("setup.mode.adopt_body")],
		status("active", "journey.chosen") if play_mode == "adopt" else status("idle", "journey.not_chosen"),
		is_world_ready()
	)
	c_adopt["mode"] = "adopt"
	return [c_custom, c_adopt]


## Builds the exact validated Dictionary ready for `ValleySession.boot(opts)`.
func build_boot_opts() -> Dictionary:
	var out := {
		"seed": world_seed,
		"preset": preset_id,
		"theme_id": theme_id,
		"jump_in_year": jump_in_year,
		"config_overrides": overrides.duplicate(true),
		"player_slots": [player_slot],
		"opening_start": true,
	}
	if settlement_id > 0:
		out["settlement_id"] = settlement_id
	if play_mode == "adopt" and adopt_person_id > 0:
		out["adopt_person"] = adopt_person_id
	else:
		out["creators"] = {player_slot: {"discipline": discipline}}
	if is_world_ready():
		out["chronicle"] = watch.ch
		out["chronicle_state_hash"] = String(watch.ch.call(&"state_hash"))
	return out


func snapshot() -> Dictionary:
	return {
		"format": FORMAT,
		"slot": player_slot,
		"preset_id": preset_id,
		"seed": world_seed,
		"theme_id": theme_id,
		"jump_in_year": jump_in_year,
		"start_place": start_place,
		"settlement_id": settlement_id,
		"play_mode": play_mode,
		"discipline": discipline,
		"adopt_person_id": adopt_person_id,
		"ready": is_world_ready(),
		"status": status("ready", "setup.ready") if is_world_ready() else status("idle", "setup.needs_world"),
		"presets": preset_cards(),
		"modes": mode_cards(),
		"watch": watch_summary(),
	}


func _reconcile_adopt_still_alive() -> void:
	if play_mode != "adopt" or adopt_person_id <= 0 or not is_world_ready():
		return
	for nv: Variant in watch.ch.call(&"get_notables", 0):
		if nv is Dictionary and int((nv as Dictionary).get("id", 0)) == adopt_person_id:
			return
	adopt_person_id = 0
	play_mode = "custom"


static func _top_trait_words(traits_v: Variant) -> String:
	if not (traits_v is Dictionary):
		return ""
	var pairs: Array = []
	for k: Variant in (traits_v as Dictionary).keys():
		var val := int((traits_v as Dictionary)[k])
		if abs(val) >= 35:
			pairs.append([abs(val), String(k)])
	pairs.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[0]) != int(b[0]):
			return int(a[0]) > int(b[0])
		return String(a[1]) < String(b[1]))
	var words: Array[String] = []
	for p: Array in pairs.slice(0, 2):
		words.append(String(p[1]))
	return ", ".join(words)
