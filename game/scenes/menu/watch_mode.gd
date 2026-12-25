class_name M6WatchMode
extends RefCounted

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const PlayerWordsT := preload("res://ui/kit/player_words.gd")
const Art := preload("res://ui/kit/ui_art.gd")
## Integrated M6 Live Watch Mode Engine, Map Modes (Political/Terrain/Provinces), Event Cards with
## `why()` Causal Trees & Procedural Voxel Postcards, and 3-Preset Story Differentiation Analyzer.
## Built on canonical Step 0 `DataRoot`, `RealmRng`, `MenuFormat`, and live `Chronicle` DLL.

const MAP_MODE_POLITICAL := 0
const MAP_MODE_TERRAIN := 1
const MAP_MODE_PROVINCES := 2
const MAP_MODE_LABELS := {
	0: "new_game.political",
	1: "new_game.terrain",
	2: "new_game.provinces",
}
const MAX_STEP_YEARS := 500
const MAX_STEP_DAYS := 180000
const MAX_SAFE_TICK := 4000000000000000000

var ch: Object = null
var active_preset_id: String = "old_empire"
var active_seed: int = 1
var map_mode: int = MAP_MODE_POLITICAL
var paused: bool = true
## How fast the watched history runs: days a second, 0 as fast as it goes (SPEEDS).
var speed_days: int = 30
## Days let pass by the watcher since the world was made (buttons and clock): a journey begun after that begins on this
## very day (MainMenu.launch_new_world), not on the next day before a holiday.
var watched_days: int = 0
var _owed := 0.0                       # days due and not yet lived, under one speed-second

const SPEEDS: Array[int] = [1, 7, 30, 360, 0]
const SPEED_LABELS := {1: "new_game.a_day_a_second", 7: "new_game.a_week_a_second", 30: "new_game.a_month_a_second", 360: "new_game.a_year_a_second", 0: "new_game.as_fast_as_it_goes"}
## Time the clock may take out of one frame, ms. A single day can take longer than this (a month's end); no second one
## is begun then.
const CLOCK_BUDGET_MS := 6.0

var _schema_path: String = ""
var _preset_path: String = ""
var _overrides_sets: Dictionary = {}
var _last_error: String = ""


static func _is_valid_preset_id(preset_id: String) -> bool:
	if preset_id.is_empty():
		return false
	var re := RegEx.new()
	re.compile("^[A-Za-z0-9_-]+$")
	return re.search(preset_id) != null


static func _is_live_chronicle(obj: Object) -> bool:
	if obj == null or not is_instance_valid(obj):
		return false
	if not ClassDB.class_exists("Chronicle") or not obj.is_class("Chronicle"):
		return false
	return not String(obj.state_hash()).is_empty()


func start_world(preset_id: String, seed: int, overrides_sets := {}, custom_schema_path := "", custom_preset_path := "") -> Dictionary:
	if not ClassDB.class_exists("Chronicle"):
		_last_error = ScreenWords.w("new_game.chronicle_gdextension_class_not")
		return {"ok": false, "error": _last_error}
	if seed < 0:
		_last_error = ScreenWords.w("new_game.seed_must_be_non_negative")
		return {"ok": false, "error": _last_error}
	if custom_preset_path.is_empty() and not _is_valid_preset_id(preset_id):
		_last_error = "invalid preset_id '%s'" % preset_id
		return {"ok": false, "error": _last_error}

	var sp := custom_schema_path if not custom_schema_path.is_empty() else DataRoot.schema_path()
	var pp := custom_preset_path if not custom_preset_path.is_empty() else DataRoot.preset_path(preset_id)
	if not FileAccess.file_exists(sp):
		_last_error = ScreenWords.w("new_game.schema_file_not_found", {"sp": sp})
		return {"ok": false, "error": _last_error}
	if not FileAccess.file_exists(pp):
		_last_error = ScreenWords.w("new_game.preset_file_not_found", {"pp": pp})
		return {"ok": false, "error": _last_error}

	var inst: Object = ClassDB.instantiate("Chronicle")
	inst.set_threads(4)
	# Lane M live cadence (SIM_CONTRACT §20.9): a New Journey adopts this world, so the live knobs are set here when
	# LiveCadence is on (they act only after a player joins; watching the history is unchanged).
	overrides_sets = LiveCadence.with_live_sets(overrides_sets)
	var tell := CultureRegistry.told(preset_id, overrides_sets, sp)
	var ok: bool = bool(inst.create_with(pp, seed, String(tell["schema"]), tell["sets"]))
	if not ok:
		_last_error = String(inst.get_error())
		return {"ok": false, "error": _last_error, "rule_report": String(inst.get_rule_report())}

	ch = inst
	CultureRegistry.begin(tell["plan"])        # the settlement picker names this world's peoples
	active_preset_id = preset_id
	active_seed = seed
	_schema_path = sp
	_preset_path = pp
	_overrides_sets = overrides_sets.duplicate(true)
	_last_error = ""
	watched_days = 0
	_owed = 0.0
	paused = true
	return {
		"ok": true,
		"error": "",
		"preset": preset_id,
		"seed": seed,
		"state_hash": String(ch.state_hash()),
		"rule_report": String(ch.get_rule_report()),
	}


func attach_chronicle(existing_ch: Object, preset_id := "custom", seed := 1) -> Dictionary:
	if existing_ch == null or not is_instance_valid(existing_ch):
		return {"ok": false, "error": "cannot attach null or invalid Chronicle"}
	if not ClassDB.class_exists("Chronicle") or not existing_ch.is_class("Chronicle"):
		return {"ok": false, "error": "object is not a Chronicle instance"}
	if String(existing_ch.state_hash()).is_empty():
		return {"ok": false, "error": "cannot attach uninitialized Chronicle world"}
	ch = existing_ch
	active_preset_id = preset_id
	active_seed = seed
	return {"ok": true, "error": ""}


func set_map_mode(mode: int) -> Dictionary:
	if mode != MAP_MODE_POLITICAL and mode != MAP_MODE_TERRAIN and mode != MAP_MODE_PROVINCES:
		return {"ok": false, "error": "invalid map mode %d (expected 0=Political, 1=Terrain, 2=Provinces)" % mode}
	map_mode = mode
	return {"ok": true, "error": "", "mode": map_mode, "label": ScreenWords.w(MAP_MODE_LABELS[map_mode])}


func set_paused(p: bool) -> void:
	paused = p
	_owed = 0.0


## The next speed of SPEEDS (after the fastest comes the slowest again).
func cycle_speed() -> int:
	speed_days = SPEEDS[(SPEEDS.find(speed_days) + 1) % SPEEDS.size()]
	_owed = 0.0
	return speed_days


## One frame of the running clock: whole days only, one at a time, so the history is the same whatever the speed, the
## frame rate or the budget (only how far it has come differs). What a slow frame could not do is not made up for beyond
## one second's worth. Returns the days lived.
func run_clock(delta: float, budget_ms: float = CLOCK_BUDGET_MS) -> int:
	if paused or not _is_live_chronicle(ch) or int(ch.get_tick()) > MAX_SAFE_TICK - MenuFormat.TICKS_PER_DAY * 400:
		return 0
	var due := MAX_STEP_DAYS
	if speed_days > 0:
		_owed = minf(_owed + maxf(delta, 0.0) * float(speed_days), maxf(1.0, float(speed_days)))
		due = floori(_owed)
	var t0 := Time.get_ticks_usec()
	var done := 0
	while done < due and (done == 0 or float(Time.get_ticks_usec() - t0) < budget_ms * 1000.0):
		ch.advance_days(1)
		done += 1
	if speed_days > 0:
		_owed -= float(done)
	watched_days += done
	return done


func step_years(years: int) -> Dictionary:
	if not _is_live_chronicle(ch):
		return {"ok": false, "error": "no active Chronicle world"}
	if years <= 0 or years > MAX_STEP_YEARS:
		return {"ok": false, "error": "years %d out of range [1, %d]" % [years, MAX_STEP_YEARS]}
	if int(ch.get_tick()) > MAX_SAFE_TICK - years * MenuFormat.TICKS_PER_YEAR:
		return {"ok": false, "error": "step_years would overflow simulation tick"}
	ch.run_years(years)
	return {"ok": true, "error": "", "year": int(ch.get_year()), "tick": int(ch.get_tick()), "state_hash": String(ch.state_hash())}


func step_days(days: int) -> Dictionary:
	if not _is_live_chronicle(ch):
		return {"ok": false, "error": "no active Chronicle world"}
	if days <= 0 or days > MAX_STEP_DAYS:
		return {"ok": false, "error": "days %d out of range [1, %d]" % [days, MAX_STEP_DAYS]}
	if int(ch.get_tick()) > MAX_SAFE_TICK - days * MenuFormat.TICKS_PER_DAY:
		return {"ok": false, "error": "step_days would overflow simulation tick"}
	ch.advance_days(days)
	return {"ok": true, "error": "", "year": int(ch.get_year()), "tick": int(ch.get_tick()), "state_hash": String(ch.state_hash())}


func render_map_snapshot(override_mode := -1) -> Dictionary:
	if not _is_live_chronicle(ch):
		return {"ok": false, "error": "no active Chronicle world"}
	var use_mode := map_mode if override_mode == -1 else override_mode
	if use_mode != MAP_MODE_POLITICAL and use_mode != MAP_MODE_TERRAIN and use_mode != MAP_MODE_PROVINCES:
		return {"ok": false, "error": "invalid map mode %d" % use_mode}
	var img: Image = ch.render_map(use_mode)
	if img == null or img.is_empty():
		return {"ok": false, "error": "Chronicle.render_map(%d) returned empty image" % use_mode}
	var data := img.get_data()
	var fp := MenuFormat.sha256_bytes(data)
	return {
		"ok": true,
		"error": "",
		"mode": use_mode,
		"label": ScreenWords.w(MAP_MODE_LABELS[use_mode]),
		"width": img.get_width(),
		"height": img.get_height(),
		"image": img,
		"texture": ImageTexture.create_from_image(img),
		"bytes": data,
		"fingerprint": fp,
	}


## Pulls live major Chronicle events with formatted dates, `why()` causal trees, and stylized biome/settlement postcards.
## (settlement id or 0, the Chronicle's word) -> the land there, "" while that is not known (JourneyPlaces.land_of).
var land_of := Callable()


func collect_event_cards(min_importance := 0.45, major_only := true, max_cards := 24) -> Array[Dictionary]:
	if not _is_live_chronicle(ch) or max_cards <= 0:
		return []
	var settlements_by_id := {}
	var provinces_by_id := {}
	var realms_by_id := {}
	for p: Dictionary in ch.get_provinces():
		provinces_by_id[int(p["id"])] = p
	for r: Dictionary in ch.get_realms():
		realms_by_id[int(r["id"])] = r
	for s: Dictionary in ch.get_settlements():
		settlements_by_id[int(s["id"])] = s

	var raw_events: Array = ch.events_since(0, min_importance, major_only)
	if raw_events.is_empty() and major_only:
		raw_events = ch.events_since(0, 0.25, false)

	var cards: Array[Dictionary] = []
	var start_idx := maxi(0, raw_events.size() - max_cards)
	for i in range(raw_events.size() - 1, start_idx - 1, -1):
		var ev: Dictionary = raw_events[i]
		var eid := int(ev.get("id", 0))
		var tick := int(ev.get("tick", 0))
		var raw_text := String(ev.get("text", ""))
		var parsed := MenuFormat.parse_event_line(raw_text, tick)
		var tag := String(parsed["tag"])
		var place_id := int(ev.get("place", 0))
		var place_name := ""
		var biome := "temperate_meadow"
		var tier := 1
		var realm_name := ""
		var realm_color := Color("#5f84b0")
		var on_fire := (tag == "FIRE" or tag == "BURNED" or tag == "SACK")

		if settlements_by_id.has(place_id):
			var st: Dictionary = settlements_by_id[place_id]
			place_name = String(st.get("name", ""))
			tier = int(st.get("tier", 1))
			on_fire = on_fire or bool(st.get("fire", false))
			var pid := int(st.get("province", 0))
			if provinces_by_id.has(pid):
				biome = String((provinces_by_id[pid] as Dictionary).get("biome", biome))
			var rid := int(st.get("owner", 0))
			if realms_by_id.has(rid):
				var rd: Dictionary = realms_by_id[rid]
				realm_name = String(rd.get("name", ""))
				realm_color = Color(rd.get("color", realm_color))
		elif provinces_by_id.has(place_id):
			var pr: Dictionary = provinces_by_id[place_id]
			place_name = String(pr.get("name", ""))
			biome = String(pr.get("biome", biome))
			var rid := int(pr.get("owner", 0))
			if realms_by_id.has(rid):
				var rd: Dictionary = realms_by_id[rid]
				realm_name = String(rd.get("name", ""))
				realm_color = Color(rd.get("color", realm_color))
		elif realms_by_id.has(place_id):
			var rd: Dictionary = realms_by_id[place_id]
			realm_name = String(rd.get("name", ""))
			place_name = realm_name
			realm_color = Color(rd.get("color", realm_color))

		if land_of.is_valid():
			biome = String(land_of.call(place_id if settlements_by_id.has(place_id) else 0, biome))
		var why_raw: Array = ch.why(eid)
		var why_lines: Array[String] = []
		var why_prose: Array[String] = []    # the same lines as a chronicler tells them (no "[Capture]", no "(pop 399)")
		for wl in why_raw:
			why_prose.append(_plain_history(ChronicleFormat.format_why_prose(String(wl))))
			var formatted := MenuFormat.format_why_line(String(wl))
			if not formatted.is_empty():
				why_lines.append(formatted)

		var why_struct: Array = ch.why_events(eid)
		var postcard_key := "%d:%s:%s:%d:%s" % [eid, biome, tag, tier, place_name]
		var postcard_img := render_voxel_postcard(biome, realm_color, tag, tier, on_fire, postcard_key)

		cards.append({
			"id": eid,
			"tick": tick,
			"date": MenuFormat.format_date_short(String(ev.get("date", "")), tick),
			"tag": tag,
			"tag_label": String(parsed["tag_label"]),
			"category": MenuFormat.event_category(tag),
			"headline": _plain_history(ChronicleFormat.prose(String(parsed.get("tag", "")), String(parsed["body"]))),
			"raw_text": raw_text,
			"importance": float(ev.get("importance", 0.0)),
			"place_id": place_id,
			"place_name": place_name,
			"biome": biome,
			"realm_name": realm_name,
			"realm_color": realm_color,
			"tier": tier,
			"why_lines": why_lines,
			"why_prose": why_prose,
			"why_events": why_struct,
			"postcard_image": postcard_img,
			"postcard_texture": ImageTexture.create_from_image(postcard_img),
		})
	return cards


## Deterministically renders a stylized 96x64 voxel-style biome/settlement heraldic postcard `Image`.
## Pure integer math + canonical `RealmRng` hashing (zero unseeded RNG).
static func render_voxel_postcard(biome_name: String, realm_color: Color, tag: String, tier: int, on_fire: bool, seed_key: String) -> Image:
	const W := 96
	const H := 64
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var b_low := biome_name.to_lower()

	var sky_top := Color("#29476b")
	var sky_bot := Color("#6b92b5")
	var hill_col := Color("#3d5c48")
	var ground_col := Color("#537d46")
	var roof_col := Color("#8a5832")
	var wall_col := Color("#d8c8a8")

	if b_low.find("pine") != -1 or b_low.find("upland") != -1 or b_low.find("taiga") != -1 or b_low.find("alpine") != -1 or b_low.find("cold") != -1:
		sky_top = Color("#283c57")
		sky_bot = Color("#7d9bb5")
		hill_col = Color("#3b4f5e")
		ground_col = Color("#466957")
		roof_col = Color("#5a4a42")
	elif b_low.find("forest") != -1 or b_low.find("wood") != -1:
		sky_top = Color("#224056")
		sky_bot = Color("#618b7e")
		hill_col = Color("#274736")
		ground_col = Color("#39633c")
		roof_col = Color("#734c2c")
	elif b_low.find("wet") != -1 or b_low.find("fen") != -1 or b_low.find("lake") != -1 or b_low.find("marsh") != -1 or b_low.find("river") != -1:
		sky_top = Color("#2e4b59")
		sky_bot = Color("#7fa2a8")
		hill_col = Color("#3d5c5c")
		ground_col = Color("#497062")
		roof_col = Color("#695b3d")
	elif b_low.find("desert") != -1 or b_low.find("arid") != -1 or b_low.find("steppe") != -1 or b_low.find("dry") != -1 or b_low.find("badland") != -1:
		sky_top = Color("#385880")
		sky_bot = Color("#d9ad73")
		hill_col = Color("#9c6f44")
		ground_col = Color("#bf925a")
		roof_col = Color("#a86239")
		wall_col = Color("#e8d5b3")
	elif b_low.find("dark") != -1 or b_low.find("blight") != -1 or b_low.find("necro") != -1 or b_low.find("ash") != -1 or b_low.find("war") != -1:
		sky_top = Color("#231c2e")
		sky_bot = Color("#594054")
		hill_col = Color("#362b38")
		ground_col = Color("#473d40")
		roof_col = Color("#42363c")
		wall_col = Color("#9c928c")

	if on_fire or tag == "FIRE" or tag == "BURNED" or tag == "SACK":
		sky_top = sky_top.lerp(Color("#4d1d14"), 0.55)
		sky_bot = sky_bot.lerp(Color("#d96b27"), 0.55)
	elif tag == "WAR" or tag == "BATTLE" or tag == "CAPTURE" or tag == "RAID":
		sky_top = sky_top.lerp(Color("#402124"), 0.45)
		sky_bot = sky_bot.lerp(Color("#b55745"), 0.40)
	elif tag == "MUTINY" or tag == "PLOT" or tag == "CRISIS" or tag == "GALLOWS":
		sky_top = sky_top.lerp(Color("#2d1f47"), 0.45)
		sky_bot = sky_bot.lerp(Color("#7a5599"), 0.35)
	elif tag == "PLAGUE" or tag == "FAMINE" or tag == "DROUGHT":
		sky_top = sky_top.lerp(Color("#3b3e29"), 0.45)
		sky_bot = sky_bot.lerp(Color("#8c8754"), 0.40)
	elif tag == "PEACE" or tag == "CROWN" or tag == "GROWTH" or tag == "CHARTER":
		sky_bot = sky_bot.lerp(Color("#e8c87d"), 0.30)

	# 1. Sky gradient (stepped 4px voxel bands)
	for y in range(0, 42):
		var band_t := float((y / 4) * 4) / 40.0
		var col := sky_top.lerp(sky_bot, clampf(band_t, 0.0, 1.0))
		for x in range(W):
			img.set_pixel(x, y, col)

	# 2. Stepped voxel hill ridge
	var phase := MenuFormat.pick_index(seed_key + ":hill", 24)
	for bx in range(0, W, 4):
		var h_var := ((bx / 4 + phase) * 7) % 11
		var ridge_y := 32 + absi(h_var - 5) * 2
		for dx in range(4):
			for y in range(ridge_y, 46):
				img.set_pixel(bx + dx, y, hill_col if y > ridge_y else hill_col.lightened(0.14))

	# 3. Foreground voxel ground terrace
	for y in range(44, H):
		var shade := ground_col if (y % 4 != 0) else ground_col.darkened(0.08)
		for x in range(W):
			var tex_bump := ((x / 4 + y / 4) % 3 == 0)
			img.set_pixel(x, y, shade.lightened(0.05) if tex_bump else shade)

	# 4a. Realm banner on its pole, behind the roofs (drawn first: in front, the pole cut the middle house in two)
	var flag_x := 58
	_fill_rect(img, flag_x, 10, 2, 36, Color("#3a2c20"))
	_fill_rect(img, flag_x + 2, 10, 13, 8, realm_color.lightened(0.15))
	_fill_rect(img, flag_x + 4, 12, 9, 4, Color("#f7ebd0"))

	# 4. Voxel cottages / keep scaled by settlement tier
	var n_blds := clampi(2 + tier, 2, 5)
	for bi in range(n_blds):
		var bw := 12 + (MenuFormat.pick_index("%s:bw:%d" % [seed_key, bi], 3) * 2)
		var bh := 10 + (tier * 2 if bi == n_blds / 2 else MenuFormat.pick_index("%s:bh:%d" % [seed_key, bi], 6))
		var bx := 14 + bi * (68 / maxi(1, n_blds))
		bx = clampi(bx, 10, W - bw - 6)
		var by := 48 - bh
		_fill_rect(img, bx, by, bw, bh, wall_col)
		_fill_rect(img, bx, by, 2, bh, Color("#4f3824"))
		_fill_rect(img, bx + bw - 2, by, 2, bh, Color("#4f3824"))
		_fill_rect(img, bx, by + bh - 2, bw, 2, Color("#5c554c"))
		var roof_h := maxi(5, bw / 2)
		for ry in range(roof_h):
			var inset := ry
			var rx0 := bx - 1 + inset
			var rw := bw + 2 - inset * 2
			if rw <= 0:
				break
			_fill_rect(img, rx0, by - 1 - ry, rw, 1, roof_col.lightened(0.10 if ry == roof_h - 1 else 0.0))
		if bw >= 10 and bh >= 8:
			_fill_rect(img, bx + bw / 2 - 2, by + 3, 3, 3, Color("#ffcf6e"))
		if on_fire and (bi % 2 == 0):
			_fill_rect(img, bx + 2, by - 4, 4, 5, Color("#ff6d24"))
			_fill_rect(img, bx + 3, by - 7, 2, 4, Color("#ffe066"))

	# 6. Top-left heraldic shield badge
	_fill_rect(img, 4, 4, 14, 15, Color("#15120e"))
	_fill_rect(img, 5, 5, 12, 13, realm_color)
	_fill_rect(img, 5, 11, 12, 2, Color("#f3dfb4"))
	_fill_rect(img, 10, 5, 2, 13, Color("#f3dfb4"))

	# 7. Crisp 1px frame
	var frame := Color("#4f402e")
	for x in range(W):
		img.set_pixel(x, 0, frame)
		img.set_pixel(x, H - 1, frame)
	for y in range(H):
		img.set_pixel(0, y, frame)
		img.set_pixel(W - 1, y, frame)
	return img


static func _fill_rect(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	var iw := img.get_width()
	var ih := img.get_height()
	for y in range(maxi(0, y0), mini(ih, y0 + h)):
		for x in range(maxi(0, x0), mini(iw, x0 + w)):
			img.set_pixel(x, y, col)


# ------------------------------------------------------------------ M6 3-Preset Story Differentiation Analyzer
static func compare_presets(preset_ids: Array = ["old_empire", "dark_age", "free_cities"], seed := 1, years := 40, custom_schema_path := "") -> Dictionary:
	if preset_ids.is_empty():
		return {"ok": false, "error": "preset_ids cannot be empty"}
	if seed < 0:
		return {"ok": false, "error": "seed must be non-negative"}
	if years < 0 or years > MAX_STEP_YEARS:
		return {"ok": false, "error": "years %d out of range [0, %d]" % [years, MAX_STEP_YEARS]}
	var worlds: Array[Dictionary] = []
	for pid_raw in preset_ids:
		var pid := String(pid_raw)
		var snap := simulate_preset_story(pid, seed, years, custom_schema_path)
		if not bool(snap["ok"]):
			return {"ok": false, "error": String(snap["error"]), "failed_preset": pid}
		worlds.append(snap)

	var pairwise: Array[Dictionary] = []
	var all_distinct := worlds.size() >= 2
	for i in range(worlds.size()):
		for j in range(i + 1, worlds.size()):
			var cmp := compare_two_stories(worlds[i], worlds[j])
			pairwise.append(cmp)
			if not bool(cmp["distinct_story"]):
				all_distinct = false

	return {
		"ok": true,
		"error": "",
		"seed": seed,
		"years": years,
		"worlds": worlds,
		"pairwise": pairwise,
		"all_distinct": all_distinct,
	}


static func simulate_preset_story(preset_id: String, seed := 1, years := 40, custom_schema_path := "") -> Dictionary:
	if years < 0 or years > MAX_STEP_YEARS:
		return {"ok": false, "error": "years %d out of range [0, %d]" % [years, MAX_STEP_YEARS]}
	var wm := new()
	var start := wm.start_world(preset_id, seed, {}, custom_schema_path)
	if not bool(start["ok"]):
		return start

	var init_hash := String(wm.ch.state_hash())
	var init_summary: Dictionary = wm.ch.get_summary()
	var realms_initial := int(init_summary.get("realms", 0))

	if years > 0:
		wm.ch.run_years(years)

	var final_hash := String(wm.ch.state_hash())
	var realms: Array = wm.ch.get_realms()
	var settlements: Array = wm.ch.get_settlements()
	var parties: Array = wm.ch.get_parties()

	var alive_realms: Array[Dictionary] = []
	var realm_names: Array[String] = []
	var largest_realm_name := ScreenWords.w("new_game.none")
	var largest_realm_st := 0
	for r in realms:
		var rd: Dictionary = r
		if bool(rd.get("alive", false)):
			alive_realms.append(rd)
			realm_names.append(String(rd.get("name", "")))
			var sc := int(rd.get("settlements", 0))
			if sc > largest_realm_st:
				largest_realm_st = sc
				largest_realm_name = String(rd.get("name", ""))

	var total_pop := 0
	var max_pop := 0
	var ruined_total := 0
	var famine_count := 0
	for s in settlements:
		var sd: Dictionary = s
		var pop := int(sd.get("population", 0))
		total_pop += pop
		max_pop = maxi(max_pop, pop)
		ruined_total += int(sd.get("ruined", 0))
		if bool(sd.get("famine", false)):
			famine_count += 1
	var avg_pop := float(total_pop) / float(maxi(1, settlements.size()))
	var largest_share := float(largest_realm_st) / float(maxi(1, settlements.size()))

	var armies := 0
	var caravans := 0
	for p in parties:
		var kind := String((p as Dictionary).get("kind", ""))
		if kind == "army":
			armies += 1
		elif kind == "caravan":
			caravans += 1

	var all_events: Array = wm.ch.events_since(0, 0.0, false)
	var major_events: Array = wm.ch.events_since(0, 0.45, true)
	var cats := {
		"war_battle": 0,
		"mutiny_plot": 0,
		"fire_disaster": 0,
		"famine_plague": 0,
		"diplomacy_peace": 0,
		"succession_crown": 0,
		"trade_growth": 0,
		"other": 0,
		"total_events": all_events.size(),
		"major_events": major_events.size(),
	}
	for ev in all_events:
		var parsed := MenuFormat.parse_event_line(String((ev as Dictionary).get("text", "")), int((ev as Dictionary).get("tick", 0)))
		var cat := MenuFormat.event_category(String(parsed["tag"]))
		cats[cat] = int(cats.get(cat, 0)) + 1

	var map_snap := wm.render_map_snapshot(MAP_MODE_POLITICAL)
	var top_cards := wm.collect_event_cards(0.45, true, 6)

	var preset_label := preset_id.replace("_", " ").capitalize()
	var pdata: Variant = DataRoot.load_json("config/presets/%s.json" % preset_id)
	if pdata is Dictionary:
		preset_label = String((pdata as Dictionary).get("label", preset_label))

	var arc := ScreenWords.w("new_game.realms_holds_towns_avg_pop_war", {"preset_label": preset_label, "realms_initial": realms_initial, "alive_realms": alive_realms.size(), "largest_realm_name": largest_realm_name, "round": int(round(largest_share * 100.0)), "settlements": settlements.size(), "round2": int(round(avg_pop)), "war_battle": int(cats["war_battle"]), "mutiny_plot": int(cats["mutiny_plot"]), "fire_disaster": int(cats["fire_disaster"]), "famine_plague": int(cats["famine_plague"]), "trade_growth": int(cats["trade_growth"])})

	return {
		"ok": true,
		"error": "",
		"preset_id": preset_id,
		"preset_label": preset_label,
		"seed": seed,
		"years": years,
		"initial_hash": init_hash,
		"state_hash": final_hash,
		"map_width": int(map_snap.get("width", 0)),
		"map_height": int(map_snap.get("height", 0)),
		"map_bytes": map_snap.get("bytes", PackedByteArray()),
		"map_fingerprint": String(map_snap.get("fingerprint", "")),
		"map_image": map_snap.get("image"),
		"map_texture": map_snap.get("texture"),
		"realms_initial": realms_initial,
		"realms_final": alive_realms.size(),
		"realms_total_ever": realms.size(),
		"largest_realm_name": largest_realm_name,
		"largest_realm_share": largest_share,
		"realm_names": realm_names,
		"settlement_count": settlements.size(),
		"total_population": total_pop,
		"avg_settlement_pop": avg_pop,
		"max_settlement_pop": max_pop,
		"ruined_buildings": ruined_total,
		"famine_settlements": famine_count,
		"active_armies": armies,
		"active_caravans": caravans,
		"event_profile": cats,
		"headline_arc": arc,
		"top_cards": top_cards,
	}


static func compare_two_stories(a: Dictionary, b: Dictionary) -> Dictionary:
	var hash_distinct := String(a.get("state_hash", "")) != String(b.get("state_hash", ""))
	var ba: PackedByteArray = a.get("map_bytes", PackedByteArray())
	var bb: PackedByteArray = b.get("map_bytes", PackedByteArray())
	var wa := int(a.get("map_width", 0))
	var ha := int(a.get("map_height", 0))
	var wb := int(b.get("map_width", 0))
	var hb := int(b.get("map_height", 0))

	var px_diff := 0
	var min_w := mini(wa, wb)
	var min_h := mini(ha, hb)
	var overlap_px := maxi(0, min_w) * maxi(0, min_h)
	var union_px := maxi(0, wa * ha + wb * hb - overlap_px)
	var total_px := maxi(1, union_px)
	var valid_a := wa > 0 and ha > 0 and ba.size() >= wa * ha * 4
	var valid_b := wb > 0 and hb > 0 and bb.size() >= wb * hb * 4
	if not valid_a or not valid_b:
		px_diff = total_px if (valid_a != valid_b) else 0
	elif wa != wb or ha != hb or ba.size() != bb.size():
		px_diff = union_px - overlap_px
		for y in range(min_h):
			for x in range(min_w):
				var ia := (y * wa + x) * 4
				var ib := (y * wb + x) * 4
				if ba[ia] != bb[ib] or ba[ia + 1] != bb[ib + 1] or ba[ia + 2] != bb[ib + 2]:
					px_diff += 1
	else:
		for i in range(0, wa * ha * 4, 4):
			if ba[i] != bb[i] or ba[i + 1] != bb[i + 1] or ba[i + 2] != bb[i + 2]:
				px_diff += 1

	var px_ratio := float(px_diff) / float(maxi(1, total_px))
	var ea: Dictionary = a.get("event_profile", {})
	var eb: Dictionary = b.get("event_profile", {})

	var realm_delta := absi(int(a.get("realms_final", 0)) - int(b.get("realms_final", 0)))
	var st_delta := absi(int(a.get("settlement_count", 0)) - int(b.get("settlement_count", 0)))
	var pop_delta := absi(int(a.get("total_population", 0)) - int(b.get("total_population", 0)))
	var share_delta := absf(float(a.get("largest_realm_share", 0.0)) - float(b.get("largest_realm_share", 0.0)))

	var ev_l1 := 0
	for k: String in ["war_battle", "mutiny_plot", "fire_disaster", "famine_plague", "diplomacy_peace", "succession_crown", "trade_growth"]:
		ev_l1 += absi(int(ea.get(k, 0)) - int(eb.get(k, 0)))

	var denom_pop := float(maxi(1, maxi(int(a.get("total_population", 1)), int(b.get("total_population", 1)))))
	var denom_st := float(maxi(1, maxi(int(a.get("settlement_count", 1)), int(b.get("settlement_count", 1)))))
	var denom_ev := float(maxi(1, maxi(int(ea.get("total_events", 1)), int(eb.get("total_events", 1)))))
	var profile_dist := (float(realm_delta) * 0.25) + share_delta + (float(st_delta) / denom_st) + (float(pop_delta) / denom_pop) + (float(ev_l1) / denom_ev)

	var distinct := hash_distinct and (px_diff > 0) and (profile_dist > 0.05)
	return {
		"a": String(a.get("preset_id", "")),
		"b": String(b.get("preset_id", "")),
		"hash_distinct": hash_distinct,
		"map_pixel_diff_count": px_diff,
		"map_pixel_diff_ratio": px_ratio,
		"realm_delta": realm_delta,
		"settlement_delta": st_delta,
		"pop_delta": pop_delta,
		"event_l1_delta": ev_l1,
		"profile_distance": profile_dist,
		"distinct_story": distinct,
	}


# ------------------------------------------------------------------ Watch Mode Interactive UI Builder
func build_watch_ui(parent: Control, comparison := {}, opts := {}) -> Dictionary:
	var map_px := int(opts.get("map_size_px", 340))
	var max_cards := int(opts.get("max_cards", 4))
	var on_jump_in: Variant = opts.get("on_jump_in", null)

	var root_vb := VBoxContainer.new()
	root_vb.name = "WatchModePanel"
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override(&"separation", 8)
	parent.add_child(root_vb)

	# 1. Watch Header + Timeline Controls + Map Mode Switcher
	var top_panel := _styled_panel(Color("#1a1410"), Color("#6e5a3b"), 9)
	root_vb.add_child(top_panel)
	var top_vb := VBoxContainer.new()
	top_vb.add_theme_constant_override(&"separation", 5)
	top_panel.add_child(top_vb)

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override(&"separation", 8)
	top_vb.add_child(hdr_row)
	var year_lbl := _make_label(ScreenWords.w("new_game.year_0"), 18, Color("#ece4d4"))
	hdr_row.add_child(year_lbl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(sp)

	var mode_btns := {}
	for m: int in [0, 1, 2]:
		var mb := Button.new()
		mb.text = ScreenWords.w(MAP_MODE_LABELS[m])
		mb.toggle_mode = true
		mb.button_pressed = (m == map_mode)
		mb.add_theme_font_size_override(&"font_size", 14)
		hdr_row.add_child(mb)
		mode_btns[m] = mb

	var summary_lbl := _make_label("", 14, Color("#c7bca7"))
	summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary_lbl.clip_text = true
	summary_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top_vb.add_child(summary_lbl)
	var ctrl_row := HBoxContainer.new()
	ctrl_row.add_theme_constant_override(&"separation", 6)
	top_vb.add_child(ctrl_row)
	var pass_lbl := _make_label(ScreenWords.w("new_game.let_time_pass"), 14, Color("#d4b47a"))
	pass_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctrl_row.add_child(pass_lbl)

	var pause_btn := Button.new()
	pause_btn.text = ScreenWords.w("new_game.time_stopped") if paused else ScreenWords.w("new_game.time_running")
	pause_btn.toggle_mode = true
	pause_btn.button_pressed = not paused
	pause_btn.add_theme_font_size_override(&"font_size", 14)
	ctrl_row.add_child(pause_btn)

	var speed_btn := Button.new()
	speed_btn.name = "WatchSpeedButton"
	speed_btn.text = ScreenWords.w(SPEED_LABELS[speed_days])
	speed_btn.tooltip_text = ScreenWords.w("new_game.how_fast_the_history_runs")
	speed_btn.add_theme_font_size_override(&"font_size", 14)
	ctrl_row.add_child(speed_btn)
	pause_btn.name = "WatchPauseButton"

	var step_btns := {}
	for yr_step: int in [1, 5, 10]:
		var sb := Button.new()
		sb.text = ScreenWords.w("new_game.year", {"yr_step": yr_step, "yr_step2": "" if yr_step == 1 else "s"})
		sb.tooltip_text = ScreenWords.w("new_game.let_pass", {"voicewords": VoiceWords.count(yr_step, "year")})
		sb.add_theme_font_size_override(&"font_size", 14)
		ctrl_row.add_child(sb)
		step_btns[yr_step] = sb

	var jump_btn: Button = null
	if on_jump_in is Callable and (on_jump_in as Callable).is_valid():
		jump_btn = Button.new()
		jump_btn.text = ScreenWords.w("new_game.begin_here")
		jump_btn.theme_type_variation = &"PrimaryButton"
		jump_btn.pressed.connect(func() -> void:
			set_paused(true)               # the journey begins on this very day
			(on_jump_in as Callable).call()
		)
		ctrl_row.add_child(jump_btn)

	# 2. Middle Split: Live Rendered Map (+ Overlay + Realm Legend) | Live Major Event Cards with Voxel Postcards!
	var mid := HBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override(&"separation", 10)
	root_vb.add_child(mid)

	var map_col := VBoxContainer.new()
	map_col.add_theme_constant_override(&"separation", 6)
	map_col.custom_minimum_size = Vector2(map_px + 14, 0)
	mid.add_child(map_col)

	var map_frame := _styled_panel(Color("#120e0b"), Color("#7d643d"), 6)
	map_col.add_child(map_frame)
	var map_holder := Control.new()
	map_holder.custom_minimum_size = Vector2(map_px, map_px)
	map_holder.clip_contents = true
	map_frame.add_child(map_holder)

	var map_rect := TextureRect.new()
	map_rect.position = Vector2.ZERO
	map_rect.size = Vector2(map_px, map_px)
	map_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_rect.stretch_mode = TextureRect.STRETCH_SCALE
	map_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	map_holder.add_child(map_rect)

	var overlay := Control.new()
	overlay.position = Vector2.ZERO
	overlay.size = Vector2(map_px, map_px)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.clip_contents = true
	map_holder.add_child(overlay)

	var legend_panel := _styled_panel(Color("#17120e"), Color("#4f402e"), 8)
	legend_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_col.add_child(legend_panel)
	var legend_vb := VBoxContainer.new()
	legend_vb.add_theme_constant_override(&"separation", 3)
	legend_panel.add_child(legend_vb)
	legend_vb.add_child(_make_label(ScreenWords.w("new_game.realms"), 11, Color("#d4b47a")))
	var legend_list := VBoxContainer.new()
	legend_list.add_theme_constant_override(&"separation", 2)
	legend_vb.add_child(legend_list)

	var cards_panel := _styled_panel(Color("#17120e"), Color("#4f402e"), 8)
	cards_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_child(cards_panel)
	var cards_outer := VBoxContainer.new()
	cards_outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_outer.add_theme_constant_override(&"separation", 6)
	cards_panel.add_child(cards_outer)
	cards_outer.add_child(_make_label(ScreenWords.w("new_game.what_has_happened_and_why"), 11, Color("#d4b47a")))
	var cards_scroll := ScrollContainer.new()
	cards_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cards_outer.add_child(cards_scroll)
	var cards_vb := VBoxContainer.new()
	cards_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_vb.add_theme_constant_override(&"separation", 6)
	cards_scroll.add_child(cards_vb)

	var cmp_box: Control = null
	if not comparison.is_empty() and bool(comparison.get("ok", false)):
		cmp_box = _build_comparison_strip(comparison)
		root_vb.add_child(cmp_box)

	var draw_cache := {
		"settlements": [],
		"parties": [],
		"realm_color": {},
		"world_vox": 1,
		"map_px": map_px,
	}
	overlay.draw.connect(func() -> void:
		_draw_map_overlay(overlay, draw_cache)
	)

	var handle := {
		"root": root_vb,
		"year_label": year_lbl,
		"summary_label": summary_lbl,
		"map_rect": map_rect,
		"overlay": overlay,
		"legend_list": legend_list,
		"cards_vb": cards_vb,
		"mode_btns": mode_btns,
		"step_btns": step_btns,
		"jump_btn": jump_btn,
		"pause_btn": pause_btn,
		"speed_btn": speed_btn,
		"draw_cache": draw_cache,
		"max_cards": max_cards,
	}

	for m: int in [0, 1, 2]:
		(mode_btns[m] as Button).pressed.connect(func() -> void:
			set_map_mode(m)
			refresh_watch_ui(handle)
		)
	pause_btn.toggled.connect(func(playing: bool) -> void:
		set_paused(not playing)
		pause_btn.text = "Time: Running" if playing else "Time: Stopped"
		if not playing:
			refresh_watch_ui(handle)      # stopped: everything on the page is of this very day
	)
	speed_btn.pressed.connect(func() -> void:
		speed_btn.text = ScreenWords.w(SPEED_LABELS[cycle_speed()])
	)
	var clock := WatchClock.new()
	clock.name = "WatchClock"
	clock.watch = self
	clock.handle = handle
	root_vb.add_child(clock)
	for yr_step: int in [1, 5, 10]:
		(step_btns[yr_step] as Button).pressed.connect(func() -> void:
			if bool(step_years(yr_step).get("ok", false)):
				watched_days += yr_step * 360
			refresh_watch_ui(handle)
		)

	refresh_watch_ui(handle)
	return handle


## Lets the history run while the page is on screen, and keeps the page up with it a piece a beat: towns and travellers
## every BEAT_S, the map, the realms and the cards in turn between them, so no frame draws all of it.
class WatchClock extends Node:
	const BEAT_S := 0.1
	var watch: M6WatchMode = null
	var handle: Dictionary = {}
	var days := 0                    # lived by this clock (tests)
	var longest_ms := 0.0            # the longest frame's work since the clock was made
	var _beat := 0.0
	var _turn := 0

	func _process(delta: float) -> void:
		if watch == null or watch.paused or handle.is_empty() or not (handle["root"] as Control).is_visible_in_tree():
			return
		var t0 := Time.get_ticks_usec()
		var n := watch.run_clock(delta)
		days += n
		_beat += delta
		if n > 0:
			watch.refresh_head(handle)
		if _beat >= BEAT_S:
			_beat = 0.0
			_turn = (_turn + 1) % 6
			match _turn:
				1: watch.refresh_map(handle)
				3: watch.refresh_realms(handle)
				5: watch.refresh_cards(handle)
				_: watch.refresh_places(handle)
		longest_ms = maxf(longest_ms, float(Time.get_ticks_usec() - t0) / 1000.0)


func refresh_watch_ui(handle: Dictionary) -> void:
	if not _is_live_chronicle(ch) or handle.is_empty():
		return
	refresh_map(handle)
	refresh_head(handle)
	refresh_realms(handle)
	refresh_places(handle)
	refresh_cards(handle)


func refresh_map(handle: Dictionary) -> void:
	var img: Image = ch.render_map(map_mode)
	if img != null and not img.is_empty():
		(handle["map_rect"] as TextureRect).texture = ImageTexture.create_from_image(img)
	var mode_btns: Dictionary = handle["mode_btns"]
	for m in mode_btns.keys():
		(mode_btns[m] as Button).set_pressed_no_signal(int(m) == map_mode)


func refresh_head(handle: Dictionary) -> void:
	(handle["year_label"] as Label).text = ScreenWords.w("new_game.the_realm_in_year", {"year": int(ch.get_year())}) if paused \
		else ScreenWords.w("new_game.the_realm_on", {"date": ChronicleFormat.format_calendar_tick(int(ch.get_tick()))})


func refresh_realms(handle: Dictionary) -> void:
	var summ: Dictionary = ch.get_summary()
	(handle["summary_label"] as Label).text = ScreenWords.w("new_game.souls_realms_settlements_things", {"population": MenuFormat.format_int_commas(int(summ.get("population", 0))), "realms": int(summ.get("realms", 0)), "settlements": int(summ.get("settlements", 0)), "events": int(summ.get("events", 0))})

	var realms: Array = ch.get_realms()
	var realm_color := {}
	var alive: Array[Dictionary] = []
	for r in realms:
		var rd: Dictionary = r
		realm_color[int(rd["id"])] = Color(rd["color"])
		if bool(rd.get("alive", false)):
			alive.append(rd)
	alive.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["population"]) > int(b["population"]))

	var legend_list: VBoxContainer = handle["legend_list"]
	for c in legend_list.get_children():
		c.queue_free()
	var max_leg := mini(alive.size(), 5)
	for i in range(max_leg):
		var rd: Dictionary = alive[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 6)
		var sw := ColorRect.new()
		sw.color = Color(rd["color"])
		sw.custom_minimum_size = Vector2(11, 11)
		row.add_child(sw)
		var txt := ScreenWords.w("new_game.towns_souls", {"name": MenuFormat.capitalize_first(String(rd["name"])), "settlements": int(rd["settlements"]), "population": MenuFormat.format_int_commas(int(rd["population"]))})
		var leg := _make_label(txt, 14, Color("#ece4d4"))
		leg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		leg.clip_text = true
		leg.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		leg.tooltip_text = txt
		leg.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(leg)
		legend_list.add_child(row)
	(handle["draw_cache"] as Dictionary)["realm_color"] = realm_color


func refresh_places(handle: Dictionary) -> void:
	var draw_cache: Dictionary = handle["draw_cache"]
	draw_cache["settlements"] = ch.get_settlements()
	draw_cache["parties"] = ch.get_parties()
	draw_cache["world_vox"] = maxi(1, int(ch.world_size_vox()))
	(handle["overlay"] as Control).queue_redraw()


## The newest events as cards; built again only when there is a newer one.
func refresh_cards(handle: Dictionary) -> void:
	var newest: Array = ch.events_since(0, 0.45, true)
	var stamp := "%d|%d" % [ch.get_instance_id(), int((newest[-1] as Dictionary).get("id", 0)) if not newest.is_empty() else -int(ch.get_tick())]
	if String(handle.get("cards_stamp", "")) == stamp:
		return
	handle["cards_stamp"] = stamp
	var cards_vb: VBoxContainer = handle["cards_vb"]
	for c in cards_vb.get_children():
		c.queue_free()
	var cards := collect_event_cards(0.45, true, int(handle.get("max_cards", 4)))
	for card: Dictionary in cards:
		cards_vb.add_child(_build_event_card_widget(card))


func _build_event_card_widget(card: Dictionary) -> PanelContainer:
	var tag := String(card.get("tag", ""))
	var accent := _tag_accent(tag)
	var pnl := _styled_panel(Color("#1f1812"), accent.darkened(0.30), 7)
	pnl.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override(&"separation", 8)
	pnl.add_child(hb)

	var tr := TextureRect.new()
	tr.texture = card.get("postcard_texture")
	tr.custom_minimum_size = Vector2(96, 64)
	tr.size = Vector2(96, 64)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hb.add_child(tr)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override(&"separation", 2)
	hb.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 6)
	vb.add_child(top)
	top.add_child(_make_pill(String(card.get("tag_label", ScreenWords.w("new_game.event"))).capitalize(), accent.darkened(0.50), Color("#fff5e6")))
	top.add_child(_make_label(PlayerWordsT.dated(String(card.get("date", ""))), 11, Color("#c7bca7")))
	var place_s := String(card.get("place_name", ""))
	var biome_s := String(card.get("biome", "")).replace("_", " ").capitalize()
	if not place_s.is_empty():
		top.add_child(_make_label("at %s%s" % [place_s, ", " + biome_s.to_lower() if biome_s != "" else ""], 11, Color("#d4b47a")))

	vb.add_child(_make_label(String(card.get("headline", "")), 12, Color("#ece4d4"), true))

	var why_lines: Array = card.get("why_lines", [])
	var why_prose: Array = card.get("why_prose", why_lines)
	if why_lines.size() >= 2:
		vb.add_child(_make_label(_because(String(why_prose[1] if why_prose.size() >= 2 else why_lines[1])), 11, Color("#a9d0b4"), true))
	elif why_lines.size() == 1:
		vb.add_child(_make_label(ScreenWords.w("new_game.nothing_before_it_brought_this"), 11, Color("#b5aa98"), true))

	return pnl


## History for the player: a census count in brackets ("(pop 399)") and any stray "[Tag]" go; the words stay.
static func _plain_history(s: String) -> String:
	var re := RegEx.new()
	re.compile("\\s*\\((?:pop|population)\\s*[0-9,]+\\)")
	var out := re.sub(s, "", true)
	var tag := RegEx.new()
	tag.compile("\\[[A-Za-z _]+\\]\\s*")
	return tag.sub(out, "", true).strip_edges()


## "Y1 M11 — The Empire of Zanilstead takes Wilaemere" -> "Because in Y1 M11, the Empire of Zanilstead takes
## Wilaemere." (the line keeps its own verb; only a leading article loses its capital).
static func _because(line: String) -> String:
	var parts := line.split(" — ", false, 1)
	var body := String(parts[parts.size() - 1]).strip_edges()
	for art: String in [ScreenWords.w("new_game.the"), "A ", ScreenWords.w("new_game.an")]:
		if body.begins_with(art):
			body = art.to_lower() + body.substr(art.length())       # names keep their capitals
			break
	if not body.ends_with("."):
		body += "."
	return (ScreenWords.w("new_game.because_in", {"playerwordst": PlayerWordsT.dated(String(parts[0]).strip_edges()), "body": body})) if parts.size() > 1 else ScreenWords.w("new_game.because") + body


static func _build_comparison_strip(comparison: Dictionary) -> PanelContainer:
	var pnl := _styled_panel(Color("#17120e"), Color("#6e5a3b"), 8)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	pnl.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override(&"separation", 8)
	vb.add_child(hdr)
	hdr.add_child(_make_label(ScreenWords.w("new_game.how_the_stories_compare_seed", {"seed": int(comparison["seed"]), "years": VoiceWords.count(int(comparison["years"]), "year")}), 12, Color("#d4b47a")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	var ok_all := bool(comparison.get("all_distinct", false))
	hdr.add_child(_make_pill(ScreenWords.w("new_game.n_3_distinct_stories") if ok_all else ScreenWords.w("new_game.overlap_detected"), Color("#26593a") if ok_all else Color("#872424"), Color("#f2fff6")))

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override(&"separation", 8)
	vb.add_child(row)

	for w in comparison.get("worlds", []):
		var wd: Dictionary = w
		var ep: Dictionary = wd.get("event_profile", {})
		var card := _styled_panel(Color("#1f1812"), Color("#4f402e"), 6)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(card)

		var chb := HBoxContainer.new()
		chb.add_theme_constant_override(&"separation", 6)
		card.add_child(chb)

		var thumb := TextureRect.new()
		thumb.texture = wd.get("map_texture")
		thumb.custom_minimum_size = Vector2(56, 56)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_SCALE
		thumb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		chb.add_child(thumb)

		var cvb := VBoxContainer.new()
		cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cvb.add_theme_constant_override(&"separation", 1)
		chb.add_child(cvb)
		cvb.add_child(_make_label("%s  [%s]" % [String(wd["preset_label"]), String(wd["state_hash"]).substr(0, 10)], 11, Color("#ece4d4")))
		cvb.add_child(_make_label(ScreenWords.w("new_game.realms_towns_pop", {"realms_initial": int(wd["realms_initial"]), "realms_final": int(wd["realms_final"]), "settlement_count": int(wd["settlement_count"]), "total_population": MenuFormat.format_int_commas(int(wd["total_population"]))}), 10, Color("#c7bca7")))
		cvb.add_child(_make_label(ScreenWords.w("new_game.war_mutiny_plot_fire_famine", {"war_battle": int(ep.get("war_battle", 0)), "mutiny_plot": int(ep.get("mutiny_plot", 0)), "fire_disaster": int(ep.get("fire_disaster", 0)), "famine_plague": int(ep.get("famine_plague", 0)), "trade_growth": int(ep.get("trade_growth", 0))}), 10, Color("#a9d0b4")))
		cvb.add_child(_make_label(ScreenWords.w("new_game.lead_share", {"largest_realm_name": MenuFormat.capitalize_first(String(wd["largest_realm_name"])), "largest_realm_share": int(round(float(wd["largest_realm_share"]) * 100.0))}), 10, Color("#d4b47a")))

	return pnl


static func _draw_map_overlay(overlay: Control, cache: Dictionary) -> void:
	var map_px: float = float(cache.get("map_px", 340))
	var world_vox: float = float(maxi(1, int(cache.get("world_vox", 1))))
	var realm_color: Dictionary = cache.get("realm_color", {})
	var font := overlay.get_theme_font(&"font", &"Label")

	for p in cache.get("parties", []):
		var pd: Dictionary = p
		var pos := Vector2(float(pd["x"]) / world_vox * map_px, float(pd["z"]) / world_vox * map_px)
		var c: Color = realm_color.get(int(pd["owner"]), Color.GRAY)
		if String(pd.get("kind", "")) == "army":
			var r := 3.5 + sqrt(float(pd.get("troops", 1))) * 0.18
			overlay.draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -r), pos + Vector2(r, r), pos + Vector2(-r, r)]), Color(0.08, 0.08, 0.1))
			overlay.draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -r + 1.5), pos + Vector2(r - 1.5, r - 1), pos + Vector2(-r + 1.5, r - 1)]), c.lightened(0.25))
		elif bool(pd.get("moving", false)):
			overlay.draw_circle(pos, 1.8, Color(0.98, 0.90, 0.62, 0.9))

	var placed_labels: Array[Rect2] = []
	var settlements: Array = cache.get("settlements", []).duplicate()
	settlements.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["population"]) > int(b["population"]))

	for s in settlements:
		var sd: Dictionary = s
		var pos := Vector2(float(sd["x"]) / world_vox * map_px, float(sd["z"]) / world_vox * map_px)
		var r := 2.2 + sqrt(float(sd.get("population", 1))) * 0.12
		var c: Color = realm_color.get(int(sd["owner"]), Color(0.65, 0.65, 0.7))
		overlay.draw_circle(pos, r + 1.4, Color(0.05, 0.05, 0.08))
		overlay.draw_circle(pos, r, c.lightened(0.35))
		if bool(sd.get("fire", false)):
			overlay.draw_circle(pos, r * 0.6, Color(1.0, 0.45, 0.12))
		elif bool(sd.get("famine", false)):
			overlay.draw_arc(pos, r + 2.5, 0.0, TAU, 18, Color(0.95, 0.85, 0.25), 1.4)
		if bool(sd.get("besieged", false)):
			overlay.draw_arc(pos, r + 4.2, 0.0, TAU, 18, Color(1.0, 0.25, 0.25), 1.8)

		var max_labels := 5 if map_px < 240.0 else 10
		if placed_labels.size() < max_labels and (int(sd.get("tier", 0)) >= 2 or placed_labels.size() < mini(max_labels, 6)):
			var sname := String(sd.get("name", ""))
			var sz := font.get_string_size(sname, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
			var at := pos + Vector2(r + 4.0, 3.5)
			if at.x + sz.x > map_px - 4.0:
				at.x = pos.x - r - 4.0 - sz.x
			at.x = clampf(at.x, 4.0, maxf(4.0, map_px - sz.x - 4.0))
			at.y = clampf(at.y, 14.0, map_px - 5.0)
			var rect := Rect2(at.x - 4.0, at.y - 12.0, sz.x + 8.0, 16.0)
			var overlaps := false
			for prev: Rect2 in placed_labels:
				if prev.intersects(rect):
					overlaps = true
					break
			if not overlaps:
				placed_labels.append(rect)
				overlay.draw_string(font, at + Vector2(1, 1), sname, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0, 0, 0, 0.90))
				overlay.draw_string(font, at, sname, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.96))


static func _tag_accent(tag: String) -> Color:
	match MenuFormat.event_category(tag):
		"war_battle": return Color("#d96b59")
		"mutiny_plot": return Color("#b584e0")
		"fire_disaster": return Color("#e68d39")
		"famine_plague": return Color("#cca849")
		"diplomacy_peace": return Color("#64b882")
		"succession_crown": return Color("#d9ba5e")
		"trade_growth": return Color("#6eb2d9")
		_: return Color("#9c8f7a")


## Kit recess (no flat boxes); `tint` colours it for status pills.
static func _recess_box(pad_x: float, pad_y: float, tint: Color = Color.WHITE) -> StyleBox:
	return Art.slice("menu_gilt/recess", {"content": Vector4(pad_x, pad_y, pad_x, pad_y), "modulate": tint})


static func _pill_tint(bg: Color) -> Color:
	return Color.WHITE.lerp(bg.lightened(0.35), 0.8)


static func _styled_panel(bg: Color, bdr: Color, pad: int) -> PanelContainer:
	var p := PanelContainer.new()
	# bg/bdr are kept in the signature for callers; the kit recess is the ground.
	p.add_theme_stylebox_override(&"panel", _recess_box(maxf(8.0, float(pad)), maxf(6.0, float(pad))))
	return p


static func _make_pill(txt: String, bg: Color, fg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override(&"panel", _recess_box(8.0, 3.0, _pill_tint(bg)))
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override(&"font_size", 14)
	l.add_theme_color_override(&"font_color", fg)
	p.add_child(l)
	return p


static func _make_label(txt: String, sz: int, col: Color, wrap := false) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override(&"font_size", maxi(16 if wrap else 14, sz))
	l.add_theme_color_override(&"font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
