class_name ValleyNeeds
extends Node3D
## Lane N needs: `player.needs = full` in the walked valley (docs/cloud/n/reach/needs.md).
##
## FullNeedsDiseaseSim (game/livelihoods/full_needs_disease.gd, LivelihoodsSession.needs_disease) holds the player's
## hunger, thirst, fatigue, warmth and diseases and saves with the journey. This node is what makes them a part of
## walking Belorgard:
##   - the drain follows the game clock: every move the LivingClock makes (`chronicle_advanced`; 1 tick = 1 game
##     minute: its hourly steps, a night's sleep, time inside the Flagon) is drained in game hours, with the exertion
##     the player showed since the last move (sprinting, swimming, fighting) and the weather's warmth, rain and the
##     hearth. Moves of the Chronicle made by anyone else are left alone, as the clock itself leaves them;
##   - effects are felt and bounded: the hero's stamina regenerates slower (never below EFFECT_FLOOR of normal);
##     nothing here downs or kills (hunger, thirst and fatigue alone never do);
##   - a short readout joins the HUD's condition line only when a need matters (hud_parts);
##   - ways to meet them: the village well (clean water, free), the river at the cove (water, not clean: it can give
##     the ague), the Flagon's serving hatch beside its door (a hot meal and ale, or a room for the night: sleep runs
##     the clock to morning and rests you), the hearth (warmth, as before), and Matron Edyth Barrow, Belorgard's
##     healer, at her door or wherever she is about (remedies for what ails you);
##   - in any other town the healer is whoever TownDuties names for it: the row on that house's card opens the same card in
##     that keeper's and town's name (open_card's `here`, ValleyTownHouse), and a well on a town's square gives water too;
##   - Belorgard's fever (NeedsOutbreak): a bounded outbreak a day or two into the journey; a sick resident coughs
##     and can pass it on; the healer's draught for it costs more while it lasts; notices tell its start and end.
## With `player.needs` off or wet_cold this node does nothing: no drain, no prompts, no readout, no change to the
## hero's stamina, no outbreak (test_n_needs_e2e proves it). The one thing it does at every setting (cloud W, spec A13):
## a cooked meal acts for its hours (TableRules): the stamina's pace, the cold, the HUD's words with the time left, and a
## line when it has worn off.
##
## One node under LivingValley (`of()`), built from ValleyEconomyBinding.after_world_ready. Per player slot; its places
## are candidates of the valley's one interact pick (`interact_candidates`), which writes the HUD's words and takes
## the key for them.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const NODE_NAME := "ValleyNeeds"
const HEALER_KEY := "edyth_barrow"
const HEALER_HOME := "cottage_nw"
const REACH_M := 2.2
## The healer's offer before her talk (InteractPick bias) when the player is hurt or fevered: more than the pick's
## sticky STICKY_DEG and a fixed thing's FIXED_BONUS_DEG, far below PRIORITY_DEG (combat props stay first).
const HEALER_BIAS_DEG := 30.0
const SICK_NEAR_M := 3.0
const EFFECT_FLOOR := 0.5
const EFFECT_CEIL := 1.25
const MAX_STEP_H := 2.0
const SAMPLE_S := 0.25
const MEAL_PRICE := 8
const HATCH_SIDE_M := 3.2
const OUTBREAK_PRICE_MULT := 1.5
const CATCH_PROB := 0.45
## Remedies Matron Edyth sells (FullNeedsDiseaseSim.REMEDIES ids), price in the valley's money (copper).
const REMEDY_PRICES := {
	"willow_bark_tonic": 6,
	"hearth_broth_tincture": 6,
	"yarrow_poultice": 5,
	"silverleaf_draught": 10,
	"apothecary_purge": 18,
}
const SICK_LINES: Array[String] = [
	"valley.needs.cough_keep_back_friend_this",
	"valley.needs.the_healer_says_rest_and_her",
	"valley.needs.mind_yourself_near_me_im",
]
const L := {
	"prompt_well": "valley.needs.drink_from_the_well",
	"prompt_river": "valley.needs.drink_from_the_river_the_water",
	"prompt_hatch": "valley.needs.order_at_the_flagons_serving",
	"prompt_healer": "valley.needs.ask_the_healer_for_a_remedy",
	"prompt_healer_hurt": "valley.needs.the_healer_have_your_wounds",
	"talk_dress": "valley.needs.would_you_dress_my_wounds_d",
	"talk_remedy": "valley.needs.i_have_a_fever_have_you",
	"talk_dressed": "valley.needs.there_keep_it_clean_and_dry_and",
	"drank_well": "valley.needs.you_draw_a_bucket_and_drink",
	"drank_river": "valley.needs.you_cup_the_river_water_and",
	"hatch_title": "valley.needs.the_sunken_flagon",
	"hatch_sub": "valley.needs.the_serving_hatch",
	"hatch_body": "valley.needs.martas_girl_leans_out_of_the",
	"cold_on": "valley.needs.the_cold_gets_into_you_your",
	"cold_wet": "valley.needs.wet_and_cold_your_breath_comes",
	"cold_deep": "valley.needs.you_are_cold_to_the_bone_find",
	"cold_over": "valley.needs.you_are_warm_again",
	"meal": "valley.needs.a_hot_meal_and_a_mug_of_ale_s",
	"meal_hint": "valley.needs.fills_you_and_warms_you_for",
	"room": "valley.needs.take_a_room_and_sleep_till",
	"room_hint": "valley.needs.rest_warmth_and_the_night",
	"room_day": "valley.needs.rooms_are_let_from_dusk_18_00",
	"leave": "valley.land.leave",
	"ate": "valley.needs.you_eat_a_bowl_of_stew_by_the",
	"short": "valley.needs.your_purse_is_too_light_for",
	"healer_title": "valley.needs.healer_full_name",
	"healer_sub": "valley.needs.the_towns_healer",
	"healer_well": "valley.needs.you_look_hale_enough_to_me_come",
	"healer_sick": "valley.needs.let_me_look_at_you_aye_i_know",
	"healer_outbreak": "valley.needs.theres_a_fever_going_round_the",
	"healer_hurt": "valley.needs.sit_down_before_you_fall_down",
	"dress": "valley.needs.have_your_wounds_cleaned_and",
	"dress_hint": "valley.needs.back_on_your_feet_whole",
	"dressed": "valley.needs.the_healer_cleans_and_binds_your",
	"cured": "valley.needs.you_take_the_remedy_before_long",
	"buy_remedy": "%s (%s)",
	"broad_remedy": "valley.needs.s_for_anything_that_ails_you_s",
	"outbreak_start": "valley.needs.a_spotted_fever_is_going_round",
	"outbreak_end": "valley.needs.the_towns_fever_has_passed",
	"recovered": "valley.needs.s_is_up_and_about_again_after",
	"thirsty": "valley.needs.your_mouth_is_dry_find_water_a",
	"symptoms_seen": "valley.needs.you_feel_the_fever_coming_on_s",
}



## `text` with the healer's name as it is now (TownLives: Edyth may have died, and another taken the post).
func healer_said(text: String) -> String:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds_of_town()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd healer_said:112")
	return TownLives.renamed(dl.store.lives, HEALER_KEY, text) if dl != null and dl.store != null else text


func _healer_gone() -> bool:
	var zzt := Time.get_ticks_usec()
	var dl := _deeds_of_town()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _healer_gone:117")
	return dl != null and dl.store != null and (dl.store.lives.get("empty", {}) as Dictionary).has(HEALER_KEY)


func _deeds_of_town() -> ValleyDeeds:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _deeds_of_town:122")
	return s.deeds if s != null else null


var host: Node = null
var world: ValleyWorld = null
var visuals := true
var outbreak := NeedsOutbreak.new()
var last_prompt := ""
var last_toast := ""
var last_remark := ""
var last_exertion := 1.0
var drained_minutes := 0           # game minutes drained since build (all slots, for tests and perf notes)
var drain_steps := 0
var caught_from_resident := 0
var remarks_said := 0
var restored_echo: Dictionary = {}

var _points: Dictionary = {}       # id -> {pos: Vector3, kind: String}
var _pending_min := 0              # game minutes the living clock moved since the last drain
var _clock: Node = null
var _exert_sum: Dictionary = {}    # slot -> sum(exertion * dt)
var _exert_t: Dictionary = {}      # slot -> sum(dt)
var _work_min: Dictionary = {}     # slot -> game minutes of hard work since the last drain (lane N weave: note_work)
var _work_sum: Dictionary = {}     # slot -> sum(exertion * minutes) of that work
var _near_sick: Dictionary = {}    # slot -> true when near a sick resident since the last drain
var _base_regen: Dictionary = {}   # slot -> the hero's own stamina regen before we touched it
var _readout: Dictionary = {}      # slot -> last readout string
var _warned: Dictionary = {}       # "slot:kind" -> true
var _remark_cool: Dictionary = {}  # resident eid -> seconds
var _card: InteractionCardPresenter = null
var _card_slot := 0
var _card_kind := ""
var _there: Dictionary = {}        # the country town's house whose card is open (ValleyTownHouse.here_of); {}: the home valley's
var _wells: Array = []             # the wells of the country's towns
var _wells_of := 0                 # the country's plan they were read from
var _accum := 0.0
var _seen_load := 0
var _prompt_owned := false
var _last_day := -1
var meal_warmth := 0.0             # cloud W: what the meal adds to the local hero's insulation (LivingValley._process)
var _meal_tick: Dictionary = {}    # slot -> the game minute the meals were last run down to
var _meal_had: Dictionary = {}     # slot -> the meals acting at the last look, to tell when one has worn off
static var planted_idle_meal := false   # the planted fault of test_w_table_live: the meal is written down and does nothing


static func of(p_host: Node) -> ValleyNeeds:
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd of:169")
	if n is ValleyNeeds:
		return n as ValleyNeeds
	zzt = LoadTrace.zz(zzt, "valley_needs.gd of:171")
	var nb := ValleyNeeds.new()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd of:172")
	nb.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_needs.gd of:173")
	nb.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_needs.gd of:174")
	p_host.add_child(nb)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd of:175")
	return nb


func _slot() -> int:
	var zzt := Time.get_ticks_usec()
	return int(host.get("local_slot")) if host != null else 0


func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get("session") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _session:184")
	return s as ValleySession if s is ValleySession else null


func _actor(slot: int) -> RigActor:
	var zzt := Time.get_ticks_usec()
	if host == null or slot != _slot():
		return null
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _actor:190")
	var a: Variant = host.get("player_actor")
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _actor:191")
	return a as RigActor if (a is RigActor and is_instance_valid(a)) else null


func _sim() -> FullNeedsDiseaseSim:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _sim:196")
	return s.livelihoods.needs_disease if (s != null and s.livelihoods != null) else null


## Lane N (QA audit 2, PLAY_1 B8): Matron Edyth dresses wounds in every journey, whatever `player.needs` says (the
## fighter at hp 30 in a default journey met only her talk). Her remedies and everything else here wait on active().
func healer_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _session() != null and host != null


## The healer and the town the home valley's words name: whoever stands in the people's store as its healer.
func home_names() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd home_names:208")
	var id := s.deeds.person_by_key(HEALER_KEY) if s != null and s.deeds != null else 0
	zzt = LoadTrace.zz(zzt, "valley_needs.gd home_names:209")
	var town := s.settlement_name(AwayTown.home_of(s)) if s != null else ""
	zzt = LoadTrace.zz(zzt, "valley_needs.gd home_names:210")
	var full := String((s.deeds.store as Object).call(&"display_name", id)) if id != 0 else ValleyTownHouse.word("healer", "nobody", {})
	zzt = LoadTrace.zz(zzt, "valley_needs.gd home_names:211")
	var parts := full.split(" ", false)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd home_names:212")
	return {"healer_full": full, "healer": " ".join(parts.slice(0, 2)) if parts.size() > 2 else full, "town": town}      # "Matron Edyth", of "Matron Edyth Barrow"


## The word `key`, in the name of the healer and the town that stand behind the open card (`home`: always the home valley's).
func say(key: String, home := false) -> String:
	var zzt := Time.get_ticks_usec()
	if not _there.is_empty() and not home:
		var w := ValleyTownHouse.word("healer", key, _there)
		return w if w != "" else ScreenWords.w(L[key], _there)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd say:220")
	return healer_said(ScreenWords.w(L[key], home_names()))      # Edyth may have died: whoever has her post


## True when `slot` has something for the healer: hurt (a dressing to pay for) or a fever they can feel.
func wants_healer(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if not healer_open():
		return false
	zzt = LoadTrace.zz(zzt, "valley_needs.gd wants_healer:227")
	if dressing_price(slot) > 0:
		return true
	zzt = LoadTrace.zz(zzt, "valley_needs.gd wants_healer:229")
	return active() and not _shown_diseases(_state(slot)).is_empty()


## True only for a `player.needs = full` journey with its livelihoods up: everything here waits on this.
func active() -> bool:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd active:235")
	return s != null and s.player_needs_mode == FullNeedsDiseaseSim.MODE_FULL and s.livelihoods != null and s.chronicle != null


func _tick_now() -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _tick_now:240")
	return int(s.chronicle.call(&"get_tick")) if (s != null and s.chronicle != null) else 0


# ------------------------------------------------------------------ building

## Finds the well, the cove, the Flagon's hatch and the healer's door on `p_world`, wires the save capture and puts
## back what the last load restored. Cheap and idempotent; nothing is drawn (the places are the world's own).
func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	var zzt := Time.get_ticks_usec()
	if p_world == null or p_world.landscape == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_needs.gd build:250")
	world = p_world
	zzt = LoadTrace.zz(zzt, "valley_needs.gd build:251")
	visuals = p_visuals
	zzt = LoadTrace.zz(zzt, "valley_needs.gd build:252")
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd build:253")
	var ad := ValleyNeedsSave.adapter_of(sess) if sess != null else null
	zzt = LoadTrace.zz(zzt, "valley_needs.gd build:254")
	if ad != null:
		ad.capture_shared = Callable(self, &"capture_shared")
		if ad.load_seq != _seen_load:
			_seen_load = ad.load_seq
			apply_restored(ad.take_restored())
	zzt = LoadTrace.zz(zzt, "valley_needs.gd build:259")
	_pending_min = 0          # a load or a new world: drain from now, never across the jump
	zzt = LoadTrace.zz(zzt, "valley_needs.gd build:260")
	_meal_tick.clear()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd build:261")
	_meal_had.clear()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd build:262")
	if sess != null and sess.m9_world != null:
		TableRules.stamp_all(sess.m9_world.item_ledger, _slot(), _tick_now())   # cloud W: an older journey's dishes keep from now
	zzt = LoadTrace.zz(zzt, "valley_needs.gd build:264")
	var lc: Variant = host.get("living_clock") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_needs.gd build:265")
	if lc is Node and is_instance_valid(lc) and (lc as Node).has_signal(&"chronicle_advanced"):
		if _clock != null and is_instance_valid(_clock) and _clock != lc and _clock.is_connected(&"chronicle_advanced", _on_clock_advanced):
			_clock.disconnect(&"chronicle_advanced", _on_clock_advanced)
		_clock = lc as Node
		if not _clock.is_connected(&"chronicle_advanced", _on_clock_advanced):
			_clock.connect(&"chronicle_advanced", _on_clock_advanced)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd build:271")
	_exert_sum.clear()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd build:272")
	_exert_t.clear()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd build:273")
	_work_min.clear()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd build:274")
	_work_sum.clear()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd build:275")
	_place_points()


func _place_points() -> void:
	var zzt := Time.get_ticks_usec()
	_points.clear()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _place_points:280")
	var lm: Variant = world.landscape.get(&"landmarks")
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _place_points:281")
	if lm is Dictionary and (lm as Dictionary).has("village_well"):
		_points["well"] = {"pos": (lm as Dictionary)["village_well"] as Vector3, "kind": "well"}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _place_points:283")
	if world.anchors.has("cove_shore"):
		_points["river"] = {"pos": world.world_pos(Vector3(world.anchors["cove_shore"])), "kind": "river"}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _place_points:285")
	var door := FlagonDoor.of(host) if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _place_points:286")
	var e: Dictionary = door.entry() if door != null else {}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _place_points:287")
	if not e.is_empty():
		var od: Vector3 = e["out_dir"]
		var side := Vector3(-od.z, 0.0, od.x).normalized()
		_points["hatch"] = {"pos": (e["outside"] as Vector3) + side * HATCH_SIDE_M, "kind": "hatch"}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _place_points:291")
	var res := _residents()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _place_points:292")
	if res != null and res.places != null:
		var h: Dictionary = res.places.home(HEALER_HOME)
		if h.has("door") and h.has("out"):
			# 2 m out: clear of the cottage's door step (test_z_belorgard_fit FIT2 keeps 1.5 m), within reach from it.
			_points["healer_door"] = {"pos": res.places.ground((h["door"] as Vector2) + (h["out"] as Vector2) * 2.0), "kind": "healer"}


func point(id: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return (_points.get(id, {}) as Dictionary).get("pos", Vector3.INF)


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	var sess := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _exit_tree:305")
	var ad := ValleyNeedsSave.adapter_of(sess) if sess != null else null
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _exit_tree:306")
	if ad != null:
		ad.capture_shared = Callable()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _exit_tree:308")
	_restore_regen_all()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _exit_tree:309")
	if _clock != null and is_instance_valid(_clock) and _clock.is_connected(&"chronicle_advanced", _on_clock_advanced):
		_clock.disconnect(&"chronicle_advanced", _on_clock_advanced)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _exit_tree:311")
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _exit_tree:313")
	_clear_prompt()


# ------------------------------------------------------------------ the clock

func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_meal_accum += dt
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _process:320")
	if _meal_accum >= SAMPLE_S:
		_meal_accum = 0.0
		_run_meals(_slot())
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _process:323")
	_cold_words(_slot())
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _process:324")
	if not active():
		_accum += dt
		if _accum >= SAMPLE_S:                  # full needs off: the cold (lane N), a shrine's blessing (cloud CT) and a meal (_run_meals) move the hero's wind
			_accum = 0.0
			var hero := _actor(_slot())
			if hero != null:
				_apply_effects(_slot(), hero)
		return
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _process:332")
	var slot := _slot()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _process:333")
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _process:334")
	if a == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _process:336")
	_sample_exertion(slot, a, dt)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _process:337")
	if _pending_min > 0:
		drain_to_now(slot, false)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _process:339")
	_accum += dt
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _process:340")
	if _accum < SAMPLE_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _process:342")
	_accum = 0.0
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _process:343")
	_watch_outbreak(slot, a)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _process:344")
	_apply_effects(slot, a)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _process:345")
	_sync_readout(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _process:346")
	_sync_prompt()


var _meal_accum := 0.0


## Cloud W: the meals' own clock at every needs setting: with the needs full they run down with the drain, else by the
## game minutes gone since the last look. Then what they do is made felt, and the end of one is told.
func _run_meals(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var sim := _sim()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _run_meals:356")
	if sim == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _run_meals:358")
	var now := _tick_now()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _run_meals:359")
	var from := int(_meal_tick.get(slot, now))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _run_meals:360")
	_meal_tick[slot] = now
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _run_meals:361")
	if not active():
		sim.tick_meals(slot, float(now - from) / 60.0)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _run_meals:363")
	var m := sim.meal_bonus(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _run_meals:364")
	var had: Array = _meal_had.get(slot, [])
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _run_meals:365")
	var have: Array = (m["rows"] as Array).map(func(b: Dictionary) -> String: return String(b.get("label", "")))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _run_meals:366")
	_meal_had[slot] = have
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _run_meals:367")
	if not had.is_empty() and have.is_empty():
		_toast(TableRules.word("ended_queasy") if String(had[0]) == TableRules.word("queasy") else TableRules.word("ended", {"label": String(had[0])}))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _run_meals:369")
	meal_warmth = 0.0 if planted_idle_meal else clampf(float(m["warmth"]), 0.0, 0.5)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _run_meals:370")
	if not active():
		var a := _actor(slot)
		if a != null:
			_apply_effects(slot, a)
		_sync_readout(slot)


## ValleyGear, when a dish has been eaten: it acts from this moment.
func after_meal(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var sim := _sim()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd after_meal:380")
	if sim == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_needs.gd after_meal:382")
	if active():
		drain_to_now(slot, false)
		sim.tick_hours(slot, 0.0, _env(slot, 1.0))     # no time: only the pace is told anew
		_after_drain(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd after_meal:386")
	_run_meals(slot)


## The meals' words for the HUD's condition line: "Well fed and warm (5 hours)".
func _meal_parts(slot: int) -> PackedStringArray:
	var zzt := Time.get_ticks_usec()
	var out := PackedStringArray()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _meal_parts:392")
	var sim := _sim()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _meal_parts:393")
	if sim != null:
		for b: Dictionary in sim.meal_bonus(slot)["rows"]:
			out.append(TableRules.hud_words(b))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _meal_parts:396")
	return out


## How hard the player is working right now: 0.7 idle, 1 walking, 2 sprinting or fighting, 2.2 swimming.
func exertion_now(slot: int, a: RigActor) -> float:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd exertion_now:402")
	var sst: Dictionary = s.swim.state_of(slot) if (s != null and s.swim != null) else {}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd exertion_now:403")
	if bool(sst.get("swimming", false)):
		return 2.2
	zzt = LoadTrace.zz(zzt, "valley_needs.gd exertion_now:405")
	if ValleyWeave.rowing(host, slot, a):  # lane N weave: pulling the oars is work
		return ValleyWeave.row_exertion()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd exertion_now:407")
	var fighting := a.fsm != null and a.fsm.is_attack()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd exertion_now:408")
	var ce: Variant = host.get("combat_encounters")
	zzt = LoadTrace.zz(zzt, "valley_needs.gd exertion_now:409")
	if ce != null and is_instance_valid(ce) and (ce as Object).has_method(&"is_player_in_combat"):
		fighting = fighting or bool((ce as Object).call(&"is_player_in_combat", slot))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd exertion_now:411")
	var speed := Vector2(a.velocity.x, a.velocity.z).length()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd exertion_now:412")
	if fighting or (a.sprint and speed > 2.0):
		return 2.0
	zzt = LoadTrace.zz(zzt, "valley_needs.gd exertion_now:414")
	return 1.0 if speed > 0.4 else 0.7


func _sample_exertion(slot: int, a: RigActor, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var e := exertion_now(slot, a)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _sample_exertion:419")
	_exert_sum[slot] = float(_exert_sum.get(slot, 0.0)) + e * dt
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _sample_exertion:420")
	_exert_t[slot] = float(_exert_t.get(slot, 0.0)) + dt


func _env(slot: int, exertion: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _env:425")
	var in_dungeon := bool(host.get("_in_dungeon")) if host != null else false
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _env:426")
	var amb := 8.0 if in_dungeon else ValleyOpenSky.thirst_c(host, WeatherActs.air_c(s))      # cloud WE: shade eases thirst
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _env:427")
	var rain := 0.0
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _env:428")
	if not in_dungeon and s.weather_sim != null and (s.weather_sim.weather_state in ["rain", "storm"]):
		rain = clampf(float(s.weather_sim.precipitation_bps) / 10000.0, 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _env:430")
	var sst: Dictionary = s.swim.state_of(slot) if s.swim != null else {}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _env:431")
	var near_h := false
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _env:432")
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _env:433")
	if a != null and world != null and not in_dungeon:
		near_h = a.global_position.distance_to(ValleyGround.on_ground(world, ValleyWorld.SWIM_HEARTH_VOX)) < 4.5
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _env:435")
	if ValleyHouseInside.sheltered(host) and slot == _slot():      # V118: under his own roof, by his own fire
		rain = 0.0
		near_h = near_h or ValleyHouseInside.by_fire(host)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _env:438")
	return {
		"exertion": exertion,
		"ambient_temp_c": amb,
		"rain": rain,
		"insulation": ValleyWeRoads.insulation_of(host, slot),      # cloud WE: his clothes keep off the cold
		"in_water": bool(sst.get("in_water", false)),
		"submersion": float(sst.get("submersion", 0.0)),
		"near_hearth": near_h,
		"hearth_strength": 1.5 if near_h else 0.0,
		"biome_id": "underdeep" if in_dungeon else WeatherActs.land(s),      # cloud WE: the land he stands in (a fen's ague)
		"wet_cold_dt_sec": 0.0,        # NeedsSim's wet and cold are stepped by the frame (LivingValley._process)
		"tick": _tick_now(),
		"settlement_id": maxi(1, s.active_settlement_id),
	}


## LivingClock.chronicle_advanced: the game minutes it moved wait for the next drain (only with needs full).
func _on_clock_advanced(from_tick: int, to_tick: int, _days: int) -> void:
	var zzt := Time.get_ticks_usec()
	if active() and to_tick > from_tick:
		_pending_min += to_tick - from_tick


## Drains `slot`'s needs by the game minutes the living clock moved since the last drain, in steps of at most
## MAX_STEP_H game hours. `resting`: the time was spent asleep (exertion 0.4, whatever was sampled).
func drain_to_now(slot: int, resting: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sim := _sim()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:464")
	if sim == null or not active():
		return {"ok": false, "minutes": 0}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:466")
	var now := _tick_now()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:467")
	var minutes := _pending_min
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:468")
	_pending_min = 0
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:469")
	if minutes <= 0:
		return {"ok": true, "minutes": 0}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:471")
	var t := float(_exert_t.get(slot, 0.0))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:472")
	var ex := (float(_exert_sum.get(slot, 0.0)) / t) if t > 0.001 else 1.0
	# lane N weave: the game minutes spent at hard work on the land count at that work's exertion
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:474")
	var wk := ValleyWeave.blend_exertion(ex, minutes, float(_work_min.get(slot, 0.0)), float(_work_sum.get(slot, 0.0)))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:475")
	ex = wk[0]
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:476")
	_work_min[slot] = wk[1]
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:477")
	_work_sum[slot] = wk[2]
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:478")
	if resting:
		ex = 0.4
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:480")
	last_exertion = ex
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:481")
	_exert_sum[slot] = 0.0
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:482")
	_exert_t[slot] = 0.0
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:483")
	var env := ValleySickness.chill_env(host, _env(slot, ex), resting, minutes)      # cloud WE: the winter fever
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:484")
	var left := float(minutes) / 60.0
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:485")
	while left > 0.0001:
		var h := minf(left, MAX_STEP_H)
		sim.tick_hours(slot, h, env)
		left -= h
		drain_steps += 1
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:490")
	drained_minutes += minutes
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:491")
	if bool(_near_sick.get(slot, false)) and outbreak.is_active():
		_near_sick[slot] = false
		var r := sim.expose_slot(slot, NeedsOutbreak.DISEASE_ID, catch_prob_for(LoreSk.book(_session()), slot), now, int(env["settlement_id"]))
		if bool(r.get("contracted", false)):
			caught_from_resident += 1
			outbreak.caught_by[str(slot)] = int(outbreak.caught_by.get(str(slot), 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:497")
	_after_drain(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drain_to_now:498")
	return {"ok": true, "minutes": minutes, "exertion": ex}


## Lane N weave: `minutes` of the game clock were spent at work as hard as `exertion` (tilling, harvesting, quarrying,
## hunting: ValleyWeave hears the land's work); the next drain counts those minutes at that exertion.
func note_work(slot: int, exertion: float, minutes: float) -> void:
	var zzt := Time.get_ticks_usec()
	if not active() or minutes <= 0.0:
		return
	zzt = LoadTrace.zz(zzt, "valley_needs.gd note_work:506")
	_work_min[slot] = float(_work_min.get(slot, 0.0)) + minutes
	zzt = LoadTrace.zz(zzt, "valley_needs.gd note_work:507")
	_work_sum[slot] = float(_work_sum.get(slot, 0.0)) + exertion * minutes


func _after_drain(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var st := _state(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _after_drain:512")
	var thirst := float(st.get("thirst", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _after_drain:513")
	var k := "%d:thirst" % slot
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _after_drain:514")
	if thirst >= 70.0 and not _warned.has(k):
		_warned[k] = true
		_toast(ScreenWords.w(L["thirsty"]))
	elif thirst < 40.0:
		_warned.erase(k)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _after_drain:519")
	for did: String in _shown_diseases(st):
		var dk := "%d:dis:%s" % [slot, did]
		if not _warned.has(dk):
			_warned[dk] = true
			_toast(ScreenWords.put(ScreenWords.w(L["symptoms_seen"]), [String(FullNeedsDiseaseSim.DISEASES[did]["name"])]))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _after_drain:524")
	var day := _tick_now() / 1440
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _after_drain:525")
	if day != _last_day:
		_last_day = day
		_advance_outbreak(day)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _after_drain:528")
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _after_drain:529")
	if a != null:
		_apply_effects(slot, a)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _after_drain:531")
	_sync_readout(slot)


## cloud SK: the chance to catch Belorgard's fever from a sick resident, with the slot's medicine.catch_mult.
static func catch_prob_for(b: SkillBook, slot: int) -> float:
	var zzt := Time.get_ticks_usec()
	return CATCH_PROB * LoreSk.fx(b, slot, "medicine.catch_mult", 1.0)


## cloud SK: the stamina pace the needs leave, with the slot's medicine.sick_slow_mult: only the share of a slowdown
## below normal is eased (a pace at or above normal is unchanged).
static func pace_for(b: SkillBook, slot: int, mult: float) -> float:
	var zzt := Time.get_ticks_usec()
	if mult >= 1.0:
		return mult
	zzt = LoadTrace.zz(zzt, "valley_needs.gd pace_for:544")
	return 1.0 - (1.0 - mult) * LoreSk.fx(b, slot, "medicine.sick_slow_mult", 1.0)


## cloud SK: Matron Edyth's price to a slot that knows the craft (medicine.remedy_price_mult), at least 1.
static func price_for(b: SkillBook, slot: int, base: int) -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(1, int(round(float(base) * LoreSk.fx(b, slot, "medicine.remedy_price_mult", 1.0)))) if base > 0 else base


## cloud SK: the remedy a night's sleep works on the slot's own felt sickness (medicine.night_cure), "" when none:
## the gentlest remedy Edyth sells that the sickness answers to is what the sleeper knows to take.
static func night_cure_for(b: SkillBook, slot: int, shown: Array[String]) -> String:
	var zzt := Time.get_ticks_usec()
	if shown.is_empty() or LoreSk.fx(b, slot, "medicine.night_cure", 0.0) < 0.5:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_needs.gd night_cure_for:557")
	for rid: Variant in (FullNeedsDiseaseSim.DISEASES[shown[0]]["remedies"] as Array):
		if REMEDY_PRICES.has(String(rid)) and String(rid) != "apothecary_purge":
			return String(rid)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd night_cure_for:560")
	return ""


func _state(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sim := _sim()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _state:565")
	return sim.state_of(slot) if sim != null else {}


## The diseases the player can tell they have (incubating ones are not felt yet), sorted.
static func _shown_diseases(st: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _shown_diseases:571")
	var dis: Dictionary = st.get("diseases", {})
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _shown_diseases:572")
	for k: Variant in dis.keys():
		var stg := String((dis[k] as Dictionary).get("stage", ""))
		if stg == "symptomatic" or stg == "acute":
			out.append(String(k))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _shown_diseases:576")
	out.sort()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _shown_diseases:577")
	return out


# ------------------------------------------------------------------ the cold (needs = wet_cold, the default, and full)

const BODY_TAU_S := 110.0        ## a body cools or warms over about an hour and a half of the valley's day
const STILL_INSULATION := 0.15   ## what a man's clothes keep off standing still
const WALK_INSULATION := 0.3     ## and on the move
const WORK_INSULATION := 0.42    ## running, fighting, swimming, at the oars
const CHILLED := 35.0            ## the HUD's "Chilled"
const FROZEN := 65.0

## Planted fault for the tests: the cold is shown and does nothing (the rule as it was with needs = wet_cold).
static var planted_cold_idle := false

var _cold_said: Dictionary = {}      # slot -> 0 warm | 1 chilled | 2 frozen: what he was last told


## LivingValley's per-frame wet and cold: the body's own pace, and the warmth of moving.
static func body_env(valley: Node, slot: int, env: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	env["body_tau_s"] = BODY_TAU_S
	zzt = LoadTrace.zz(zzt, "valley_needs.gd body_env:598")
	var n := valley.get_node_or_null(NODE_NAME) if valley != null else null
	zzt = LoadTrace.zz(zzt, "valley_needs.gd body_env:599")
	var a: RigActor = (n as ValleyNeeds)._actor(slot) if n is ValleyNeeds else null
	zzt = LoadTrace.zz(zzt, "valley_needs.gd body_env:600")
	var e := (n as ValleyNeeds).exertion_now(slot, a) if a != null else 0.7
	# On top of what he wears (cloud WE) and a hot meal (cloud W); a caller who names neither has a man in plain clothes.
	zzt = LoadTrace.zz(zzt, "valley_needs.gd body_env:602")
	env["insulation"] = float(env.get("insulation", STILL_INSULATION)) + (WORK_INSULATION if e >= 2.0 else (WALK_INSULATION if e >= 1.0 else STILL_INSULATION)) - STILL_INSULATION
	zzt = LoadTrace.zz(zzt, "valley_needs.gd body_env:603")
	return env


func _cold_of(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _cold_of:608")
	return s.needs.state_of(slot) if s != null and s.needs != null else {}


## With needs = wet_cold a chilled hero gets his breath back more slowly (with full it is in the needs' own pace).
func _cold_mult(slot: int) -> float:
	var zzt := Time.get_ticks_usec()
	var st := _cold_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _cold_mult:614")
	return clampf(float(st.get("stamina_regen_mult", 1.0)), EFFECT_FLOOR, 1.0) if float(st.get("cold", 0.0)) >= CHILLED and not planted_cold_idle else 1.0


## Told once as it comes on, once if it goes further, once when he is warm again.
func _cold_words(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var st := _cold_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _cold_words:620")
	if st.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _cold_words:622")
	var c := float(st.get("cold", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _cold_words:623")
	var was := int(_cold_said.get(slot, 0))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _cold_words:624")
	var now := was
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _cold_words:625")
	if c >= FROZEN:
		now = 2
	elif c >= CHILLED and c < FROZEN - 10.0:
		now = 1
	elif c < CHILLED - 15.0:
		now = 0
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _cold_words:631")
	if now == was:
		return
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _cold_words:633")
	_cold_said[slot] = now
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _cold_words:634")
	if now == 0:
		_toast(ScreenWords.w(L["cold_over"]))
	elif now > was:
		_toast(ScreenWords.w(L["cold_wet" if float(st.get("wetness", 0.0)) >= 45.0 else ("cold_deep" if now == 2 else "cold_on")]))


# ------------------------------------------------------------------ effects and readout

## The hero's stamina regenerates at the needs' pace (FullNeedsDiseaseSim.stamina_regen_mult), bounded to
## [EFFECT_FLOOR, EFFECT_CEIL] of the hero's own rate, times a shrine's blessing while one runs (TownBlessing, cloud CT;
## it holds in every needs mode). Untouched when the pace is normal.
func _apply_effects(slot: int, a: RigActor) -> void:
	var zzt := Time.get_ticks_usec()
	if a.vitals == null:
		return
	# Without full needs: the cold (lane N) and a meal (cloud W) each have their part; with them it is in the needs' own pace.
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _apply_effects:649")
	var pace := pace_for(LoreSk.book(_session()), slot, float(_state(slot).get("stamina_regen_mult", 1.0))) if active() \
		else _cold_mult(slot) * (1.0 + (0.0 if planted_idle_meal else float(_sim().meal_bonus(slot)["stamina"]) if _sim() != null else 0.0))   # cloud SK, cloud W
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _apply_effects:651")
	var mult := clampf(pace, EFFECT_FLOOR, EFFECT_CEIL)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _apply_effects:652")
	mult *= TownBlessing.stamina_mult(host, slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _apply_effects:653")
	if is_equal_approx(mult, 1.0):
		_restore_regen(slot)
		return
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _apply_effects:656")
	if not _base_regen.has(slot):
		_base_regen[slot] = a.vitals.regen_per_s
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _apply_effects:658")
	a.vitals.regen_per_s = float(_base_regen[slot]) * mult


func _restore_regen(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if not _base_regen.has(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _restore_regen:664")
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _restore_regen:665")
	if a != null and a.vitals != null:
		a.vitals.regen_per_s = float(_base_regen[slot])
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _restore_regen:667")
	_base_regen.erase(slot)


func _restore_regen_all() -> void:
	var zzt := Time.get_ticks_usec()
	for s: Variant in _base_regen.keys():
		_restore_regen(int(s))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _restore_regen_all:673")
	_base_regen.clear()


## The words the HUD's condition line adds for `slot` (empty unless a need matters, and always empty unless the
## journey's needs are full). LivingValley's HUD calls this with its valley node.
static func hud_parts(valley: Node, slot: int) -> PackedStringArray:
	var zzt := Time.get_ticks_usec()
	var out := PackedStringArray()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd hud_parts:680")
	if valley == null or not is_instance_valid(valley):
		return out
	zzt = LoadTrace.zz(zzt, "valley_needs.gd hud_parts:682")
	var n := valley.get_node_or_null(NODE_NAME)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd hud_parts:683")
	if not (n is ValleyNeeds):
		return out
	zzt = LoadTrace.zz(zzt, "valley_needs.gd hud_parts:685")
	return (n as ValleyNeeds).readout_parts(slot)


func readout_parts(slot: int) -> PackedStringArray:
	var zzt := Time.get_ticks_usec()
	var out := _meal_parts(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd readout_parts:690")
	if not active():
		return out
	zzt = LoadTrace.zz(zzt, "valley_needs.gd readout_parts:692")
	var st := _state(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd readout_parts:693")
	for id: String in felt(st):
		out.append(ScreenWords.w("valley.needs." + id))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd readout_parts:695")
	out.append_array(PackedStringArray(felt_sicknesses(st)))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd readout_parts:696")
	return out


## Which needs are felt in a FullNeedsDiseaseSim state, as ids (the HUD's line above and the character page say them).
static func felt(st: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_needs.gd felt:702")
	var hunger := float(st.get("hunger", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd felt:703")
	var thirst := float(st.get("thirst", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd felt:704")
	var fatigue := float(st.get("fatigue", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd felt:705")
	if hunger >= 70.0:
		out.append("famished")
	elif hunger >= 45.0:
		out.append("hungry")
	zzt = LoadTrace.zz(zzt, "valley_needs.gd felt:709")
	if thirst >= 70.0:
		out.append("parched")
	elif thirst >= 45.0:
		out.append("thirsty")
	zzt = LoadTrace.zz(zzt, "valley_needs.gd felt:713")
	if fatigue >= 75.0:
		out.append("exhausted")
	elif fatigue >= 50.0:
		out.append("weary")
	zzt = LoadTrace.zz(zzt, "valley_needs.gd felt:717")
	return out


## The names of the sicknesses he can tell he has.
static func felt_sicknesses(st: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_needs.gd felt_sicknesses:723")
	for did: String in _shown_diseases(st):
		out.append(String(FullNeedsDiseaseSim.DISEASES[did]["name"]))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd felt_sicknesses:725")
	return out


func readout(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	return " · ".join(readout_parts(slot))


func _sync_readout(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var r := readout(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _sync_readout:734")
	if String(_readout.get(slot, "")) != r:
		_readout[slot] = r
		_poke_hud()


func _poke_hud() -> void:
	var zzt := Time.get_ticks_usec()
	if host != null and "_hud_last_sig" in host:
		host.set(&"_hud_last_sig", "")


# ------------------------------------------------------------------ Belorgard's fever

func _residents() -> ValleyResidents:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = host.get("ai_director") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _residents:748")
	if ai is AiDirector and (ai as AiDirector).residents != null and is_instance_valid((ai as AiDirector).residents):
		return (ai as AiDirector).residents
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _residents:750")
	return null


func _world_seed() -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _world_seed:755")
	return s.world_seed if s != null else 1


func _advance_outbreak(day: int) -> void:
	var zzt := Time.get_ticks_usec()
	if outbreak.phase == "none":
		outbreak.plan(_world_seed(), day)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _advance_outbreak:761")
	var keys: Array = []
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _advance_outbreak:762")
	var res := _residents()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _advance_outbreak:763")
	if res != null:
		for a: ValleyResidents.Agent in res.agents:
			if a.age == "adult" and a.key != HEALER_KEY and a.key != "":
				keys.append(a.key)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _advance_outbreak:767")
	for ev: String in outbreak.advance(day, keys, _world_seed()):
		if ev == "started":
			_notice(say("outbreak_start", true))
		elif ev == "ended":
			_notice(say("outbreak_end", true))
		elif ev.begins_with("recovered:"):
			var who := ev.substr(10)
			var ag: ValleyResidents.Agent = res.by_key.get(who) if res != null else null
			_notice(ScreenWords.put(ScreenWords.w(L["recovered"]), [ag.speaker if ag != null and ag.speaker != "" else who.capitalize()]))


## While the fever lasts: a sick resident out of doors near the player coughs a line now and then, and being near
## one marks the player for an exposure draw at the next drain.
func _watch_outbreak(slot: int, a: RigActor) -> void:
	var zzt := Time.get_ticks_usec()
	if not outbreak.is_active():
		return
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _watch_outbreak:783")
	var res := _residents()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _watch_outbreak:784")
	if res == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _watch_outbreak:786")
	for key: String in outbreak.sick_keys():
		var ag: ValleyResidents.Agent = res.by_key.get(key)
		if ag == null or (ag.phase != ValleyResidents.PH_AT and ag.phase != ValleyResidents.PH_WALK):
			continue
		var d := Vector2(ag.pos.x - a.global_position.x, ag.pos.z - a.global_position.z).length()
		var cool := maxf(0.0, float(_remark_cool.get(ag.eid, 0.0)) - SAMPLE_S)
		_remark_cool[ag.eid] = cool
		if d <= SICK_NEAR_M:
			_near_sick[slot] = true
			if cool <= 0.0:
				_remark_cool[ag.eid] = 20.0
				var line := healer_said(ScreenWords.w(SICK_LINES[posmod(ag.eid + remarks_said, SICK_LINES.size())], home_names()))
				remarks_said += 1
				last_remark = "%s: %s" % [ag.speaker, line]
				if res.gate != null:
					res.gate.say(ag.speaker, line, {"speaker_pos": ag.pos, "listener_pos": a.global_position,
						"listener_forward": Vector3(sin(a.face_yaw), 0.0, cos(a.face_yaw)), "priority": AmbientBarkGate.PRIORITY_BARK})


func is_resident_sick(key: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return outbreak.is_sick(key)


func remedy_price(remedy_id: String, slot := -1) -> int:
	var zzt := Time.get_ticks_usec()
	var base := price_for(LoreSk.book(_session()), slot, maxi(int(REMEDY_PRICES.get(remedy_id, 0)), _shelf_price(remedy_id)))   # cloud SK
	zzt = LoadTrace.zz(zzt, "valley_needs.gd remedy_price:811")
	if _fever_here() and remedy_id in ["silverleaf_draught", "apothecary_purge"]:
		return int(ceil(float(base) * OUTBREAK_PRICE_MULT))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd remedy_price:813")
	return base


## Is a fever going round the town whose healer is asked?
func _fever_here() -> bool:
	var zzt := Time.get_ticks_usec()
	if _there.is_empty():
		return outbreak.is_active()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _fever_here:820")
	var tl := ValleyLife.of(host).provider("townlife") as TownLife
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _fever_here:821")
	return tl != null and "plague" in tl.crises_at(host, String(_there["sid"]))


## What the house asks for that remedy on its own shelf today, 0 where it stocks none: nobody undersells himself by a card.
func _shelf_price(remedy_id: String) -> int:
	var zzt := Time.get_ticks_usec()
	var tl := ValleyLife.of(host).provider("townlife") as TownLife if not _there.is_empty() else null
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _shelf_price:827")
	var b := tl.business(host, String(_there["bid"])) if tl != null else {}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _shelf_price:828")
	if b.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _shelf_price:830")
	var crises := tl.crises_at(host, String(b["sid"]))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _shelf_price:831")
	for r: Dictionary in TownModel.rows_of(b, crises):
		if String((r.get("use", {}) as Dictionary).get("cure", "")) == remedy_id:
			return tl.row_price(host, b, r, crises, int(tl.state_of(host, b).get("friend", 0)), [])
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _shelf_price:834")
	return 0


func capture_shared() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {} if outbreak.phase == "none" else outbreak.to_dict()


func apply_restored(d: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	outbreak = NeedsOutbreak.new()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd apply_restored:843")
	_last_day = -1
	zzt = LoadTrace.zz(zzt, "valley_needs.gd apply_restored:844")
	if not d.is_empty():
		outbreak.from_dict(d)
		_last_day = _tick_now() / 1440
	zzt = LoadTrace.zz(zzt, "valley_needs.gd apply_restored:847")
	restored_echo = d.duplicate(true)


# ------------------------------------------------------------------ the places

## Tests only (test_n_wading_e2e, the planted fault): the drink out of the water at one's feet wins the pick again.
static var planted_wading_wins := false


## The needs' places as candidates of the valley's one pick (LivingValley.interact_candidates; kind "needs", ref the
## place's kind: well, river, hatch, healer). Lane N (QA audit 1 round 2): the needs used to read the interact key and
## write the HUD prompt themselves with their own chooser, so the HUD could say "Talk to Pip Marsh" while E opened the
## healer's card. Now one pick decides the words and the act, as for lane N's land places.
func interact_candidates(pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_needs.gd interact_candidates:862")
	if host == null or not healer_open() or bool(host.get("_in_dungeon")):
		return out
	zzt = LoadTrace.zz(zzt, "valley_needs.gd interact_candidates:864")
	var full := active()
	# Lane N (QA audit 2, PLAY_1 B8): the hurt (or the fevered) come to the healer, and her offer comes before her
	# talk where both are in reach: her door's point and Edyth herself say "the healer: dress your wounds" (ref
	# healer_hurt) and win the pick by HEALER_BIAS_DEG.
	zzt = LoadTrace.zz(zzt, "valley_needs.gd interact_candidates:868")
	var ref_h := "healer_hurt" if wants_healer(_slot()) else "healer"
	zzt = LoadTrace.zz(zzt, "valley_needs.gd interact_candidates:869")
	var bias := HEALER_BIAS_DEG if ref_h == "healer_hurt" else 0.0
	zzt = LoadTrace.zz(zzt, "valley_needs.gd interact_candidates:870")
	for id: String in _points.keys():
		var pt: Dictionary = _points[id]
		if not full and String(pt["kind"]) != "healer":
			continue     # needs not full: only the healer (she dresses wounds in every journey)
		if String(pt["kind"]) == "healer" and _healer_gone():
			continue     # nobody has the post today
		var at: Vector3 = pt["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() > REACH_M + 0.5:
			continue
		var c := {"id": "needs:" + id, "kind": "needs", "ref": String(pt["kind"]), "pos": Vector3(at.x, pos.y, at.z), "reach": REACH_M, "fixed": true}
		if String(pt["kind"]) == "healer":
			c["ref"] = ref_h
			c["bias_deg"] = bias
		out.append(c)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd interact_candidates:884")
	var res := _residents()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd interact_candidates:885")
	var ed: ValleyResidents.Agent = res.by_key.get(HEALER_KEY) if res != null else null
	zzt = LoadTrace.zz(zzt, "valley_needs.gd interact_candidates:886")
	if ed != null and (ed.phase == ValleyResidents.PH_AT or ed.phase == ValleyResidents.PH_WALK) \
			and Vector2(ed.pos.x - pos.x, ed.pos.z - pos.z).length() <= REACH_M + 0.5:
		out.append({"id": "needs:healer", "kind": "needs", "ref": ref_h, "pos": Vector3(ed.pos.x, pos.y, ed.pos.z), "reach": REACH_M, "fixed": false,
			"bias_deg": bias})
	zzt = LoadTrace.zz(zzt, "valley_needs.gd interact_candidates:890")
	if not full:
		return out
	zzt = LoadTrace.zz(zzt, "valley_needs.gd interact_candidates:892")
	for w: Vector3 in _country_wells():
		if Vector2(w.x - pos.x, w.z - pos.z).length() <= REACH_M + 0.5:
			out.append({"id": "needs:town_well", "kind": "needs", "ref": "well", "pos": Vector3(w.x, pos.y, w.z), "reach": REACH_M + 0.5, "fixed": true})
	zzt = LoadTrace.zz(zzt, "valley_needs.gd interact_candidates:895")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd interact_candidates:896")
	if s != null and s.swim != null and bool(s.swim.state_of(_slot()).get("in_water", false)):
		out.append({"id": "needs:wading", "kind": "needs", "ref": "river", "pos": pos, "reach": REACH_M, "fixed": true,
			"bias_deg": 0.0 if planted_wading_wins else -InteractPick.PRIORITY_DEG})     # the water is all around: anything that stands in it goes first
	zzt = LoadTrace.zz(zzt, "valley_needs.gd interact_candidates:899")
	return out


func _country_wells() -> Array:
	var zzt := Time.get_ticks_usec()
	var d := SettlementServices.design_of(host)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _country_wells:904")
	var id := d.get_instance_id() if d != null else 0
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _country_wells:905")
	if id != _wells_of:
		_wells_of = id
		_wells = ValleyTownHouse.wells(host)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _country_wells:908")
	return _wells


## What the interact key reaches from where `slot` stands, when the valley's pick is one of ours:
## {"id", "kind" (well, river, hatch, healer), "pos", ...} or {}.
func interact_target(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if host == null or slot != _slot() or not active() or not host.has_method(&"interact_target"):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd interact_target:916")
	var t := ValleyKeyGate.valley_pick(host)      # the frame's one pick, shared (asking anew costs the whole list again)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd interact_target:917")
	if String(t.get("kind", "")) != "needs":
		return {}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd interact_target:919")
	var out := t.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd interact_target:920")
	out["kind"] = String(t.get("ref", ""))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd interact_target:921")
	return out


func prompt_of(kind: String) -> String:
	var zzt := Time.get_ticks_usec()
	match kind:
		"well":
			return "[@interact] %s" % ScreenWords.w(L["prompt_well"])
		"river":
			return "[@interact] %s" % ScreenWords.w(L["prompt_river"])
		"hatch":
			return "[@interact] %s" % ScreenWords.w(L["prompt_hatch"])
		"healer":
			return "[@interact] %s" % say("prompt_healer", true)
		"healer_hurt":
			return "[@interact] %s" % say("prompt_healer_hurt", true)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd prompt_of:936")
	return ""


func prompt_for(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	return healer_said(prompt_of(String(interact_target(slot).get("kind", ""))))


## The valley's key on a candidate of ours (LivingValley.use_interact_target).
func interact(t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return _use(_slot(), String(t.get("ref", "")))


func try_interact(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return _use(slot, String(interact_target(slot).get("kind", "")))


func _use(slot: int, kind: String) -> bool:
	var zzt := Time.get_ticks_usec()
	match kind:
		"well":
			drink(slot, true, RealmLawLife.at_well(host, slot))      # cloud U laws: a water right asks its copper
			return true
		"river":
			drink(slot, false)
			return true
		"hatch":
			open_card(slot, "hatch")
			return true
		"healer", "healer_hurt":
			open_card(slot, "healer")
			return true
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _use:966")
	return false


## Water: the well is clean; the river is not (FullNeedsDiseaseSim may give the ague).
func drink(slot: int, clean: bool, law_line := "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drink:972")
	if s == null or not active():
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drink:974")
	drain_to_now(slot, false)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drink:975")
	var r := s.submit_sim_command(slot, &"needs_consume", {"kind": "water", "amount": 60.0 if clean else 50.0, "tainted": not clean})
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drink:976")
	_toast((ScreenWords.w(L["drank_well"]) if clean else ScreenWords.w(L["drank_river"])) + (" " + law_line if law_line != "" else ""))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drink:977")
	_after_drain(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd drink:978")
	return r


func _charge(slot: int, price: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _charge:983")
	if s == null or s.surfaces == null or not s.surfaces.has_player(slot):
		return false
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _charge:985")
	if s.purse != null:
		s.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _charge:987")
	if s.surfaces.coin_of(slot) < price:
		return false
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _charge:989")
	s.surfaces.credit_coin(slot, -price)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _charge:990")
	if s.purse != null:
		s.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _charge:992")
	var deeds: Variant = s.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _charge:993")
	if deeds != null and (deeds as Object).has_method(&"reconcile_purse"):
		(deeds as Object).call(&"reconcile_purse", slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _charge:995")
	return true


func buy_meal(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd buy_meal:1000")
	if s == null or not active():
		return {"ok": false, "error": "inactive"}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd buy_meal:1002")
	if not _charge(slot, MEAL_PRICE):
		return {"ok": false, "error": "short", "line": say("short")}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd buy_meal:1004")
	return {"ok": eat_meal(slot), "paid": MEAL_PRICE, "line": say("ate")}


## A hot meal and something to drink, whoever cooked it. True when it was eaten (needs are on).
func eat_meal(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd eat_meal:1010")
	if s == null or not active():
		return false
	zzt = LoadTrace.zz(zzt, "valley_needs.gd eat_meal:1012")
	drain_to_now(slot, false)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd eat_meal:1013")
	var r := s.submit_sim_command(slot, &"needs_consume", {"kind": "food", "nutrition": 70.0,
		"cooked_buff": {"id": "hearty_stew", "label": ScreenWords.w("valley.needs.hearty_stew"), "stamina_bonus": 0.10, "warmth_bonus": 0.15, "remaining_hours": 6.0, "slot": TableRules.MEAL}})
	zzt = LoadTrace.zz(zzt, "valley_needs.gd eat_meal:1015")
	s.submit_sim_command(slot, &"needs_consume", {"kind": "drink", "amount": 40.0})
	zzt = LoadTrace.zz(zzt, "valley_needs.gd eat_meal:1016")
	_after_drain(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd eat_meal:1017")
	return bool(r.get("ok", false))


## LivingValley.action_rest_tavern's hook: when the rest went through (the surfaces' rest count grew), the night is
## drained as sleep and then the sleep rests the player (FullNeedsDiseaseSim.sleep_rest, warm and dry by the fire).
## `hours`: of sleep (a broken night's parts give theirs, ValleyWaking).
func after_sleep(slot: int, rest_count_before: int, hours := 8.0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd after_sleep:1025")
	if s == null or not active():
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd after_sleep:1027")
	var ps: Dictionary = s.surfaces.player_state(slot) if s.surfaces.has_player(slot) else {}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd after_sleep:1028")
	if int(ps.get("rest_count", 0)) <= rest_count_before:
		return {"ok": false, "reason": ScreenWords.w("valley.needs.no_rest")}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd after_sleep:1030")
	var d := drain_to_now(slot, true)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd after_sleep:1031")
	var r := s.submit_sim_command(slot, &"needs_rest", {"hours": hours, "bed_quality": 1.2, "near_hearth": true})
	# cloud SK: medicine.night_cure: the sleeper doses their own felt sickness (night_cure_for), free.
	zzt = LoadTrace.zz(zzt, "valley_needs.gd after_sleep:1033")
	var self_rem := night_cure_for(LoreSk.book(s), slot, _shown_diseases(_state(slot)))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd after_sleep:1034")
	if self_rem != "":
		var cr := s.submit_sim_command(slot, &"cure_disease", {"remedy_id": self_rem})
		for did: Variant in (cr.get("result", {}) as Dictionary).get("cured", []):
			_warned.erase("%d:dis:%s" % [slot, String(did)])
	zzt = LoadTrace.zz(zzt, "valley_needs.gd after_sleep:1038")
	_after_drain(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd after_sleep:1039")
	return {"ok": bool(r.get("ok", false)), "slept_min": int(d.get("minutes", 0))}


## Cloud MQ: days lived along with others (a march, a night in their tent: ValleyStories.go_along). They fed him what they
## had and he slept as they did: the last night is drained as sleep, then he has eaten, drunk and rested, none of it well.
func lived_along(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd lived_along:1046")
	if s == null or not active():
		return
	zzt = LoadTrace.zz(zzt, "valley_needs.gd lived_along:1048")
	_pending_min = mini(_pending_min, 8 * 60)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd lived_along:1049")
	drain_to_now(slot, true)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd lived_along:1050")
	s.submit_sim_command(slot, &"needs_consume", {"kind": "food", "nutrition": 60.0})
	zzt = LoadTrace.zz(zzt, "valley_needs.gd lived_along:1051")
	s.submit_sim_command(slot, &"needs_consume", {"kind": "drink", "amount": 60.0})
	zzt = LoadTrace.zz(zzt, "valley_needs.gd lived_along:1052")
	s.submit_sim_command(slot, &"needs_rest", {"hours": 8.0, "bed_quality": 0.7, "near_hearth": false})
	zzt = LoadTrace.zz(zzt, "valley_needs.gd lived_along:1053")
	_after_drain(slot)


func buy_remedy(slot: int, remedy_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd buy_remedy:1058")
	if s == null or not active() or not REMEDY_PRICES.has(remedy_id):
		return {"ok": false, "error": "unavailable"}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd buy_remedy:1060")
	var price := remedy_price(remedy_id, slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd buy_remedy:1061")
	if not _charge(slot, price):
		return {"ok": false, "error": "short", "line": say("short")}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd buy_remedy:1063")
	drain_to_now(slot, false)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd buy_remedy:1064")
	var r := s.submit_sim_command(slot, &"cure_disease", {"remedy_id": remedy_id})
	zzt = LoadTrace.zz(zzt, "valley_needs.gd buy_remedy:1065")
	if not bool(r.get("ok", false)):
		s.surfaces.credit_coin(slot, price)     # nothing it could cure: Edyth gives the money back
		if s.purse != null:
			s.purse.reconcile(slot)
		return {"ok": false, "error": String(r.get("error", "")), "line": say("healer_well")}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd buy_remedy:1070")
	for did: Variant in (r.get("result", {}) as Dictionary).get("cured", []):
		_warned.erase("%d:dis:%s" % [slot, String(did)])
	zzt = LoadTrace.zz(zzt, "valley_needs.gd buy_remedy:1072")
	_after_drain(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd buy_remedy:1073")
	return {"ok": true, "paid": price, "line": say("cured"), "cured": (r.get("result", {}) as Dictionary).get("cured", [])}


## Lane N (QA audit 1 round 2: "You look hale enough to me" at hp 25 of 100, no buttons): what the healer asks to
## clean and dress `slot`'s wounds, 0 when the body is whole. A copper for every DRESS_HP_PER_CP missing, at least
## DRESS_MIN_CP; half an hour of the clock (DRESS_MIN).
const DRESS_HP_PER_CP := 5.0
const DRESS_MIN_CP := 3
const DRESS_MIN := 30


func _vitals(slot: int) -> Object:
	var zzt := Time.get_ticks_usec()
	var a := _actor(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _vitals:1086")
	return a.get(&"vitals") as Object if a != null and a.get(&"vitals") is Object else null


func dressing_price(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var vit := _vitals(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd dressing_price:1091")
	if vit == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_needs.gd dressing_price:1093")
	var missing := float(vit.get(&"max_hp")) - float(vit.get(&"hp"))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd dressing_price:1094")
	if missing < 1.0:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_needs.gd dressing_price:1096")
	return maxi(DRESS_MIN_CP, int(ceil(missing / DRESS_HP_PER_CP)))


## Cleans and dresses the wounds: paid, half an hour passes, the body (and the purse's record of it) whole again.
func dress_wounds(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var price := dressing_price(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd dress_wounds:1102")
	if price <= 0:
		return {"ok": false, "error": "whole", "line": say("healer_well")}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd dress_wounds:1104")
	if not _charge(slot, price):
		return {"ok": false, "error": "short", "line": say("short")}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd dress_wounds:1106")
	if host != null:
		ValleyLand.of(host).pass_time(DRESS_MIN)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd dress_wounds:1108")
	var vit := _vitals(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd dress_wounds:1109")
	vit.set(&"hp", float(vit.get(&"max_hp")))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd dress_wounds:1110")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd dress_wounds:1111")
	if s != null and s.surfaces != null and s.surfaces.has_player(slot):
		s.surfaces.set_hp(slot, int(s.surfaces.player_state(slot).get("max_hp", 100)))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd dress_wounds:1113")
	return {"ok": true, "paid": price, "line": say("dressed")}


# ------------------------------------------------------------------ her talk

## ValleyTalk._decorate's hook (lane N, QA audit 2, PLAY_1 B8): talking with Matron Edyth while hurt or fevered, her
## menu offers what the healer does ("Would you dress my wounds? (N copper, half an hour)"; with needs full and a fever
## felt, "I have a fever..." opens her card). Not in a sub-menu of another system's (a "family:back" row).
func decorate_talk(talk: ResidentTalk, resp: Dictionary, npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if npc == 0 or bool(resp.get("closed", false)) or not healer_open() or _talk_key(talk, npc) != HEALER_KEY:
		return resp
	zzt = LoadTrace.zz(zzt, "valley_needs.gd decorate_talk:1124")
	var menu: Array = resp.get("menu", [])
	zzt = LoadTrace.zz(zzt, "valley_needs.gd decorate_talk:1125")
	for r: Variant in menu:
		var rid := String((r as Dictionary).get("id", ""))
		if rid == "family:back" or rid.begins_with("needs:"):
			return resp
	zzt = LoadTrace.zz(zzt, "valley_needs.gd decorate_talk:1129")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "valley_needs.gd decorate_talk:1130")
	var slot := talk.player_slot
	zzt = LoadTrace.zz(zzt, "valley_needs.gd decorate_talk:1131")
	var dp := dressing_price(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd decorate_talk:1132")
	if dp > 0:
		rows.append({"id": "needs:dress", "label": ScreenWords.put(ScreenWords.w(L["talk_dress"]), [dp])})
	zzt = LoadTrace.zz(zzt, "valley_needs.gd decorate_talk:1134")
	if active() and not _shown_diseases(_state(slot)).is_empty():
		rows.append({"id": "needs:remedy", "label": ScreenWords.w(L["talk_remedy"])})
	zzt = LoadTrace.zz(zzt, "valley_needs.gd decorate_talk:1136")
	if rows.is_empty():
		return resp
	zzt = LoadTrace.zz(zzt, "valley_needs.gd decorate_talk:1138")
	var m := menu.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd decorate_talk:1139")
	var at := 0     # first: what she is for, before small talk
	zzt = LoadTrace.zz(zzt, "valley_needs.gd decorate_talk:1140")
	for row: Dictionary in rows:
		m.insert(at, row)
		at += 1
	zzt = LoadTrace.zz(zzt, "valley_needs.gd decorate_talk:1143")
	resp["menu"] = m
	zzt = LoadTrace.zz(zzt, "valley_needs.gd decorate_talk:1144")
	return resp


static func _talk_key(talk: ResidentTalk, npc: int) -> String:
	var zzt := Time.get_ticks_usec()
	if talk.has_method(&"_resident_key"):
		return String(talk.call(&"_resident_key", npc))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _talk_key:1150")
	return talk.talking_key


## ValleyTalk._scene_choice's hook: the "needs:*" rows. {} when not ours.
func talk_choice(talk: ResidentTalk, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var npc := talk.talking
	zzt = LoadTrace.zz(zzt, "valley_needs.gd talk_choice:1156")
	var slot := talk.player_slot
	zzt = LoadTrace.zz(zzt, "valley_needs.gd talk_choice:1157")
	if npc == 0 or not choice.begins_with("needs:"):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd talk_choice:1159")
	_there = {}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd talk_choice:1160")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd talk_choice:1161")
	var deeds: Variant = s.get(&"deeds") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_needs.gd talk_choice:1162")
	var store: Object = (deeds as Object).call(&"ensure") if deeds != null else null
	zzt = LoadTrace.zz(zzt, "valley_needs.gd talk_choice:1163")
	var pid := int(talk.call(&"_player_person"))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd talk_choice:1164")
	var speaker := String(store.call(&"display_name", npc)) if store != null else say("healer_title", true)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd talk_choice:1165")
	if choice == "needs:remedy":
		_card_from_talk.call_deferred(talk, slot)
		return {"npc": npc, "player": pid, "speaker": speaker, "lines": [], "menu": [], "closed": true, "outcome": "healer"}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd talk_choice:1168")
	if choice != "needs:dress":
		return {}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd talk_choice:1170")
	var r := dress_wounds(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd talk_choice:1171")
	var lines: Array = []
	zzt = LoadTrace.zz(zzt, "valley_needs.gd talk_choice:1172")
	if bool(r.get("ok", false)):
		lines.append({"who": npc, "text": ScreenWords.w(L["healer_hurt"]), "kind": "needs"})
		lines.append({"who": npc, "text": ScreenWords.w(L["talk_dressed"]), "kind": "needs"})
		_toast(String(r.get("line", "")))
	else:
		lines.append({"who": npc, "text": String(r.get("line", ScreenWords.w(L["short"]))), "kind": "needs"})
	zzt = LoadTrace.zz(zzt, "valley_needs.gd talk_choice:1178")
	var menu: Array = []
	zzt = LoadTrace.zz(zzt, "valley_needs.gd talk_choice:1179")
	var svc: Object = (deeds as Object).get(&"dialogue") if deeds != null else null
	zzt = LoadTrace.zz(zzt, "valley_needs.gd talk_choice:1180")
	if svc != null and store != null:
		var c: Dictionary = ResidentTalk.Ctx.build(store, npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
		var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
		menu = svc.call(&"_menu", pid, npc, c, sess)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd talk_choice:1184")
	var out := {"npc": npc, "player": pid, "speaker": speaker, "lines": lines, "menu": menu, "closed": false, "outcome": "dressed" if bool(r.get("ok", false)) else ""}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd talk_choice:1185")
	return decorate_talk(talk, out, npc)


func _card_from_talk(talk: ResidentTalk, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	if talk != null and is_instance_valid(talk) and talk.is_open():
		talk.close()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _card_from_talk:1191")
	open_card(slot, "healer")


# ------------------------------------------------------------------ the cards

## `here`: the country town's house it stands for (ValleyTownHouse.here_of); {}: the home valley's own.
func open_card(slot: int, kind: String, here: Dictionary = {}) -> void:
	var zzt := Time.get_ticks_usec()
	_card_slot = slot
	zzt = LoadTrace.zz(zzt, "valley_needs.gd open_card:1199")
	_card_kind = kind
	zzt = LoadTrace.zz(zzt, "valley_needs.gd open_card:1200")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "NeedsCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd open_card:1206")
	_card.bind(host.get("hud_orchestrator"), slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd open_card:1207")
	_there = here
	zzt = LoadTrace.zz(zzt, "valley_needs.gd open_card:1208")
	_present_card({})
	zzt = LoadTrace.zz(zzt, "valley_needs.gd open_card:1209")
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func card_open_kind() -> String:
	var zzt := Time.get_ticks_usec()
	return _card_kind if (_card != null and is_instance_valid(_card) and bool(_card.get(&"_open"))) else ""


func card_choices(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_needs.gd card_choices:1219")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd card_choices:1220")
	var have := s.surfaces.coin_of(slot) if (s != null and s.surfaces.has_player(slot)) else 0
	zzt = LoadTrace.zz(zzt, "valley_needs.gd card_choices:1221")
	if _card_kind == "hatch":
		out.append({"id": "meal", "text": ScreenWords.put(ScreenWords.w(L["meal"]), [VoiceWords.money(MEAL_PRICE)]), "hint": ScreenWords.w(L["meal_hint"]), "enabled": have >= MEAL_PRICE})
		var night := host == null or ValleyOrientation.may_sleep(host)   # lane N time: rooms by night (QA audit 1 item 8)
		out.append({"id": "room", "text": ScreenWords.w(L["room"]), "hint": ScreenWords.w(L["room_hint"]) if night else ScreenWords.w(L["room_day"]), "enabled": night})
	elif _card_kind == "healer":
		var st := _state(slot)
		var shown := _shown_diseases(st)
		for did: String in shown:
			for rid: Variant in (FullNeedsDiseaseSim.DISEASES[did]["remedies"] as Array):
				var rem := String(rid)
				if REMEDY_PRICES.has(rem) and rem != "apothecary_purge":
					var p := remedy_price(rem, slot)
					out.append({"id": "rem:" + rem, "text": ScreenWords.w(L["buy_remedy"]) % [String(FullNeedsDiseaseSim.REMEDIES[rem]["name"]), VoiceWords.money(p)],
						"hint": String(FullNeedsDiseaseSim.DISEASES[did]["name"]), "enabled": have >= p})
		if not shown.is_empty():
			var pp := remedy_price("apothecary_purge", slot)
			out.append({"id": "rem:apothecary_purge", "text": ScreenWords.put(ScreenWords.w(L["broad_remedy"]), [String(FullNeedsDiseaseSim.REMEDIES["apothecary_purge"]["name"]), VoiceWords.money(pp)]),
				"hint": "", "enabled": have >= pp})
		var dp := dressing_price(slot)
		if dp > 0:     # lane N (QA audit 1 round 2): she sees to the hurt too, not only the fevered
			out.append({"id": "dress", "text": ScreenWords.put(ScreenWords.w(L["dress"]), [dp]), "hint": ScreenWords.w(L["dress_hint"]), "enabled": have >= dp})
		out.append_array(ValleyMagicLife.healer_rows(host, HEALER_KEY))     # cloud SK: she teaches too, and this card may have the key before her talk
		out.append_array(ValleyTeachers.healer_rows(host, HEALER_KEY))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd card_choices:1244")
	out.append({"id": "leave", "text": ScreenWords.w(L["leave"]), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_needs.gd card_choices:1245")
	return out


func _present_card(notice: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := _card_slot
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _present_card:1250")
	var spec := {"notice": notice, "choices": card_choices(slot), "show_hints": true}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _present_card:1251")
	if _card_kind == "hatch":
		spec["title"] = ScreenWords.w(L["hatch_title"])
		spec["subtitle"] = ScreenWords.w(L["hatch_sub"])
		spec["body"] = ScreenWords.w(L["hatch_body"])
	else:
		spec["title"] = say("healer_title")
		spec["subtitle"] = say("healer_sub")
		var sick := not _shown_diseases(_state(slot)).is_empty()
		var body := say("healer_sick" if sick else ("healer_hurt" if dressing_price(slot) > 0 else "healer_well"))
		spec["body"] = body + (say("healer_outbreak") if _fever_here() else "")
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _present_card:1261")
	_card.present(spec)


## The card's buttons call this (and tests, as a player choosing).
func choose(slot: int, choice_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if choice_id == "meal":
		return buy_meal(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd choose:1268")
	if choice_id == "room":
		if host != null and not ValleyOrientation.may_sleep(host):
			return {"ok": false, "error": "not_night", "line": ScreenWords.w(L["room_day"])}
		if host != null and host.has_method(&"action_rest_tavern"):
			var why := ValleyRest.fight_refusal(host, slot)
			if why != "":
				return {"ok": false, "error": "fight", "line": why}
			return {"ok": true, "rest": host.call(&"action_rest_tavern")}
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd choose:1277")
	if choice_id.begins_with("rem:"):
		return buy_remedy(slot, choice_id.substr(4))
	zzt = LoadTrace.zz(zzt, "valley_needs.gd choose:1279")
	if choice_id == "dress":
		return dress_wounds(slot)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd choose:1281")
	return {"ok": false}


func _on_card_choice(choice_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	if choice_id == "leave" or choice_id == "":
		_there = {}
		_card.dismiss()
		return
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _on_card_choice:1289")
	if choice_id == "room":
		_card.dismiss()
		choose(_card_slot, choice_id)
		return
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _on_card_choice:1293")
	if choice_id == ValleyMagicLife.ASK:
		_card.dismiss()
		ValleyMagicLife.open_tutor.call_deferred(host)
		return
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _on_card_choice:1297")
	if choice_id.begins_with(ValleyTeachers.ASK):
		_card.dismiss()
		ValleyTeachers.open_lesson.call_deferred(host, HEALER_KEY, choice_id.trim_prefix(ValleyTeachers.ASK))
		return
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _on_card_choice:1301")
	var out := choose(_card_slot, choice_id)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _on_card_choice:1302")
	_present_card({"title": ScreenWords.w(L["hatch_title"]) if _card_kind == "hatch" else say("healer_title"), "text": String(out.get("line", ""))})


func _on_card_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	_there = {}
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _on_card_dismissed:1307")
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


# ------------------------------------------------------------------ prompt, toasts, notices

func _sync_prompt() -> void:
	var zzt := Time.get_ticks_usec()
	last_prompt = prompt_for(_slot())     # the HUD shows it through the valley's one pick (interact_prompt)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _sync_prompt:1315")
	if _prompt_owned:
		_clear_prompt()


func _clear_prompt() -> void:
	var zzt := Time.get_ticks_usec()
	if not _prompt_owned:
		return
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _clear_prompt:1322")
	_prompt_owned = false
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _clear_prompt:1323")
	var h: Variant = host.get("hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _clear_prompt:1324")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"clear_prompt"):
		(h as Object).call(&"clear_prompt")


func _toast(line: String) -> void:
	var zzt := Time.get_ticks_usec()
	if line == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _toast:1331")
	last_toast = line
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _toast:1332")
	var h: Variant = host.get("hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _toast:1333")
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


var notices_sent: Array[String] = []


func _notice(text: String) -> void:
	var zzt := Time.get_ticks_usec()
	notices_sent.append(text)
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _notice:1342")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _notice:1343")
	var tick := _tick_now()
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _notice:1344")
	if s != null and s.notice_feed != null:
		for sl: int in s.notice_feed.slot_ids():
			s.notice_feed.push_event(sl, "event.FeastSickness", {"tick": tick, "settlement_id": maxi(1, s.active_settlement_id),
				"text": text, "is_actor": false, "in_settlement": true, "now_ms": tick * 4000})
	zzt = LoadTrace.zz(zzt, "valley_needs.gd _notice:1348")
	_toast(text)
