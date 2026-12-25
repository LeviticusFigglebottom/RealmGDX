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
	var _qt := ValleyLife.QB()
	var _qr: String = healer_said_q61(text)
	ValleyLife.QE("valley_needs.healer_said", _qt)
	return _qr


func healer_said_q61(text: String) -> String:
	var dl := _deeds_of_town()
	return TownLives.renamed(dl.store.lives, HEALER_KEY, text) if dl != null and dl.store != null else text


func _healer_gone() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _healer_gone_q61()
	ValleyLife.QE("valley_needs._healer_gone", _qt)
	return _qr


func _healer_gone_q61() -> bool:
	var dl := _deeds_of_town()
	return dl != null and dl.store != null and (dl.store.lives.get("empty", {}) as Dictionary).has(HEALER_KEY)


func _deeds_of_town() -> ValleyDeeds:
	var _qt := ValleyLife.QB()
	var _qr: ValleyDeeds = _deeds_of_town_q61()
	ValleyLife.QE("valley_needs._deeds_of_town", _qt)
	return _qr


func _deeds_of_town_q61() -> ValleyDeeds:
	var s := _session()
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
	var _qt := ValleyLife.QB()
	var _qr: ValleyNeeds = of_q61(p_host)
	ValleyLife.QE("valley_needs.of", _qt)
	return _qr


static func of_q61(p_host: Node) -> ValleyNeeds:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleyNeeds:
		return n as ValleyNeeds
	var nb := ValleyNeeds.new()
	nb.name = NODE_NAME
	nb.host = p_host
	p_host.add_child(nb)
	return nb


func _slot() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q61()
	ValleyLife.QE("valley_needs._slot", _qt)
	return _qr


func _slot_q61() -> int:
	return int(host.get("local_slot")) if host != null else 0


func _session() -> ValleySession:
	var _qt := ValleyLife.QB()
	var _qr: ValleySession = _session_q61()
	ValleyLife.QE("valley_needs._session", _qt)
	return _qr


func _session_q61() -> ValleySession:
	var s: Variant = host.get("session") if host != null else null
	return s as ValleySession if s is ValleySession else null


func _actor(slot: int) -> RigActor:
	var _qt := ValleyLife.QB()
	var _qr: RigActor = _actor_q61(slot)
	ValleyLife.QE("valley_needs._actor", _qt)
	return _qr


func _actor_q61(slot: int) -> RigActor:
	if host == null or slot != _slot():
		return null
	var a: Variant = host.get("player_actor")
	return a as RigActor if (a is RigActor and is_instance_valid(a)) else null


func _sim() -> FullNeedsDiseaseSim:
	var _qt := ValleyLife.QB()
	var _qr: FullNeedsDiseaseSim = _sim_q61()
	ValleyLife.QE("valley_needs._sim", _qt)
	return _qr


func _sim_q61() -> FullNeedsDiseaseSim:
	var s := _session()
	return s.livelihoods.needs_disease if (s != null and s.livelihoods != null) else null


## Lane N (QA audit 2, PLAY_1 B8): Matron Edyth dresses wounds in every journey, whatever `player.needs` says (the
## fighter at hp 30 in a default journey met only her talk). Her remedies and everything else here wait on active().
func healer_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = healer_open_q61()
	ValleyLife.QE("valley_needs.healer_open", _qt)
	return _qr


func healer_open_q61() -> bool:
	return _session() != null and host != null


## The healer and the town the home valley's words name: whoever stands in the people's store as its healer.
func home_names() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = home_names_q61()
	ValleyLife.QE("valley_needs.home_names", _qt)
	return _qr


func home_names_q61() -> Dictionary:
	var s := _session()
	var id := s.deeds.person_by_key(HEALER_KEY) if s != null and s.deeds != null else 0
	var town := s.settlement_name(AwayTown.home_of(s)) if s != null else ""
	var full := String((s.deeds.store as Object).call(&"display_name", id)) if id != 0 else ValleyTownHouse.word("healer", "nobody", {})
	var parts := full.split(" ", false)
	return {"healer_full": full, "healer": " ".join(parts.slice(0, 2)) if parts.size() > 2 else full, "town": town}      # "Matron Edyth", of "Matron Edyth Barrow"


## The word `key`, in the name of the healer and the town that stand behind the open card (`home`: always the home valley's).
func say(key: String, home := false) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = say_q61(key, home)
	ValleyLife.QE("valley_needs.say", _qt)
	return _qr


func say_q61(key: String, home := false) -> String:
	if not _there.is_empty() and not home:
		var w := ValleyTownHouse.word("healer", key, _there)
		return w if w != "" else ScreenWords.w(L[key], _there)
	return healer_said(ScreenWords.w(L[key], home_names()))      # Edyth may have died: whoever has her post


## True when `slot` has something for the healer: hurt (a dressing to pay for) or a fever they can feel.
func wants_healer(slot: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = wants_healer_q61(slot)
	ValleyLife.QE("valley_needs.wants_healer", _qt)
	return _qr


func wants_healer_q61(slot: int) -> bool:
	if not healer_open():
		return false
	if dressing_price(slot) > 0:
		return true
	return active() and not _shown_diseases(_state(slot)).is_empty()


## True only for a `player.needs = full` journey with its livelihoods up: everything here waits on this.
func active() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = active_q61()
	ValleyLife.QE("valley_needs.active", _qt)
	return _qr


func active_q61() -> bool:
	var s := _session()
	return s != null and s.player_needs_mode == FullNeedsDiseaseSim.MODE_FULL and s.livelihoods != null and s.chronicle != null


func _tick_now() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _tick_now_q61()
	ValleyLife.QE("valley_needs._tick_now", _qt)
	return _qr


func _tick_now_q61() -> int:
	var s := _session()
	return int(s.chronicle.call(&"get_tick")) if (s != null and s.chronicle != null) else 0


# ------------------------------------------------------------------ building

## Finds the well, the cove, the Flagon's hatch and the healer's door on `p_world`, wires the save capture and puts
## back what the last load restored. Cheap and idempotent; nothing is drawn (the places are the world's own).
func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	var _qt := ValleyLife.QB()
	build_q61(p_world, p_visuals)
	ValleyLife.QE("valley_needs.build", _qt)


func build_q61(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	if p_world == null or p_world.landscape == null:
		return
	world = p_world
	visuals = p_visuals
	var sess := _session()
	var ad := ValleyNeedsSave.adapter_of(sess) if sess != null else null
	if ad != null:
		ad.capture_shared = Callable(self, &"capture_shared")
		if ad.load_seq != _seen_load:
			_seen_load = ad.load_seq
			apply_restored(ad.take_restored())
	_pending_min = 0          # a load or a new world: drain from now, never across the jump
	_meal_tick.clear()
	_meal_had.clear()
	if sess != null and sess.m9_world != null:
		TableRules.stamp_all(sess.m9_world.item_ledger, _slot(), _tick_now())   # cloud W: an older journey's dishes keep from now
	var lc: Variant = host.get("living_clock") if host != null else null
	if lc is Node and is_instance_valid(lc) and (lc as Node).has_signal(&"chronicle_advanced"):
		if _clock != null and is_instance_valid(_clock) and _clock != lc and _clock.is_connected(&"chronicle_advanced", _on_clock_advanced):
			_clock.disconnect(&"chronicle_advanced", _on_clock_advanced)
		_clock = lc as Node
		if not _clock.is_connected(&"chronicle_advanced", _on_clock_advanced):
			_clock.connect(&"chronicle_advanced", _on_clock_advanced)
	_exert_sum.clear()
	_exert_t.clear()
	_work_min.clear()
	_work_sum.clear()
	_place_points()


func _place_points() -> void:
	var _qt := ValleyLife.QB()
	_place_points_q61()
	ValleyLife.QE("valley_needs._place_points", _qt)


func _place_points_q61() -> void:
	_points.clear()
	var lm: Variant = world.landscape.get(&"landmarks")
	if lm is Dictionary and (lm as Dictionary).has("village_well"):
		_points["well"] = {"pos": (lm as Dictionary)["village_well"] as Vector3, "kind": "well"}
	if world.anchors.has("cove_shore"):
		_points["river"] = {"pos": world.world_pos(Vector3(world.anchors["cove_shore"])), "kind": "river"}
	var door := FlagonDoor.of(host) if host != null else null
	var e: Dictionary = door.entry() if door != null else {}
	if not e.is_empty():
		var od: Vector3 = e["out_dir"]
		var side := Vector3(-od.z, 0.0, od.x).normalized()
		_points["hatch"] = {"pos": (e["outside"] as Vector3) + side * HATCH_SIDE_M, "kind": "hatch"}
	var res := _residents()
	if res != null and res.places != null:
		var h: Dictionary = res.places.home(HEALER_HOME)
		if h.has("door") and h.has("out"):
			# 2 m out: clear of the cottage's door step (test_z_belorgard_fit FIT2 keeps 1.5 m), within reach from it.
			_points["healer_door"] = {"pos": res.places.ground((h["door"] as Vector2) + (h["out"] as Vector2) * 2.0), "kind": "healer"}


func point(id: String) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = point_q61(id)
	ValleyLife.QE("valley_needs.point", _qt)
	return _qr


func point_q61(id: String) -> Vector3:
	return (_points.get(id, {}) as Dictionary).get("pos", Vector3.INF)


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q61()
	ValleyLife.QE("valley_needs._exit_tree", _qt)


func _exit_tree_q61() -> void:
	var sess := _session()
	var ad := ValleyNeedsSave.adapter_of(sess) if sess != null else null
	if ad != null:
		ad.capture_shared = Callable()
	_restore_regen_all()
	if _clock != null and is_instance_valid(_clock) and _clock.is_connected(&"chronicle_advanced", _on_clock_advanced):
		_clock.disconnect(&"chronicle_advanced", _on_clock_advanced)
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_clear_prompt()


# ------------------------------------------------------------------ the clock

func _process(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_process_q61(dt)
	ValleyLife.QE("valley_needs._process", _qt)


func _process_q61(dt: float) -> void:
	_meal_accum += dt
	if _meal_accum >= SAMPLE_S:
		_meal_accum = 0.0
		_run_meals(_slot())
	_cold_words(_slot())
	if not active():
		_accum += dt
		if _accum >= SAMPLE_S:                  # full needs off: the cold (lane N), a shrine's blessing (cloud CT) and a meal (_run_meals) move the hero's wind
			_accum = 0.0
			var hero := _actor(_slot())
			if hero != null:
				_apply_effects(_slot(), hero)
		return
	var slot := _slot()
	var a := _actor(slot)
	if a == null:
		return
	_sample_exertion(slot, a, dt)
	if _pending_min > 0:
		drain_to_now(slot, false)
	_accum += dt
	if _accum < SAMPLE_S:
		return
	_accum = 0.0
	_watch_outbreak(slot, a)
	_apply_effects(slot, a)
	_sync_readout(slot)
	_sync_prompt()


var _meal_accum := 0.0


## Cloud W: the meals' own clock at every needs setting: with the needs full they run down with the drain, else by the
## game minutes gone since the last look. Then what they do is made felt, and the end of one is told.
func _run_meals(slot: int) -> void:
	var _qt := ValleyLife.QB()
	_run_meals_q61(slot)
	ValleyLife.QE("valley_needs._run_meals", _qt)


func _run_meals_q61(slot: int) -> void:
	var sim := _sim()
	if sim == null:
		return
	var now := _tick_now()
	var from := int(_meal_tick.get(slot, now))
	_meal_tick[slot] = now
	if not active():
		sim.tick_meals(slot, float(now - from) / 60.0)
	var m := sim.meal_bonus(slot)
	var had: Array = _meal_had.get(slot, [])
	var have: Array = (m["rows"] as Array).map(func(b: Dictionary) -> String: return String(b.get("label", "")))
	_meal_had[slot] = have
	if not had.is_empty() and have.is_empty():
		_toast(TableRules.word("ended_queasy") if String(had[0]) == TableRules.word("queasy") else TableRules.word("ended", {"label": String(had[0])}))
	meal_warmth = 0.0 if planted_idle_meal else clampf(float(m["warmth"]), 0.0, 0.5)
	if not active():
		var a := _actor(slot)
		if a != null:
			_apply_effects(slot, a)
		_sync_readout(slot)


## ValleyGear, when a dish has been eaten: it acts from this moment.
func after_meal(slot: int) -> void:
	var _qt := ValleyLife.QB()
	after_meal_q61(slot)
	ValleyLife.QE("valley_needs.after_meal", _qt)


func after_meal_q61(slot: int) -> void:
	var sim := _sim()
	if sim == null:
		return
	if active():
		drain_to_now(slot, false)
		sim.tick_hours(slot, 0.0, _env(slot, 1.0))     # no time: only the pace is told anew
		_after_drain(slot)
	_run_meals(slot)


## The meals' words for the HUD's condition line: "Well fed and warm (5 hours)".
func _meal_parts(slot: int) -> PackedStringArray:
	var _qt := ValleyLife.QB()
	var _qr: PackedStringArray = _meal_parts_q61(slot)
	ValleyLife.QE("valley_needs._meal_parts", _qt)
	return _qr


func _meal_parts_q61(slot: int) -> PackedStringArray:
	var out := PackedStringArray()
	var sim := _sim()
	if sim != null:
		for b: Dictionary in sim.meal_bonus(slot)["rows"]:
			out.append(TableRules.hud_words(b))
	return out


## How hard the player is working right now: 0.7 idle, 1 walking, 2 sprinting or fighting, 2.2 swimming.
func exertion_now(slot: int, a: RigActor) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = exertion_now_q61(slot, a)
	ValleyLife.QE("valley_needs.exertion_now", _qt)
	return _qr


func exertion_now_q61(slot: int, a: RigActor) -> float:
	var s := _session()
	var sst: Dictionary = s.swim.state_of(slot) if (s != null and s.swim != null) else {}
	if bool(sst.get("swimming", false)):
		return 2.2
	if ValleyWeave.rowing(host, slot, a):  # lane N weave: pulling the oars is work
		return ValleyWeave.row_exertion()
	var fighting := a.fsm != null and a.fsm.is_attack()
	var ce: Variant = host.get("combat_encounters")
	if ce != null and is_instance_valid(ce) and (ce as Object).has_method(&"is_player_in_combat"):
		fighting = fighting or bool((ce as Object).call(&"is_player_in_combat", slot))
	var speed := Vector2(a.velocity.x, a.velocity.z).length()
	if fighting or (a.sprint and speed > 2.0):
		return 2.0
	return 1.0 if speed > 0.4 else 0.7


func _sample_exertion(slot: int, a: RigActor, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_sample_exertion_q61(slot, a, dt)
	ValleyLife.QE("valley_needs._sample_exertion", _qt)


func _sample_exertion_q61(slot: int, a: RigActor, dt: float) -> void:
	var e := exertion_now(slot, a)
	_exert_sum[slot] = float(_exert_sum.get(slot, 0.0)) + e * dt
	_exert_t[slot] = float(_exert_t.get(slot, 0.0)) + dt


func _env(slot: int, exertion: float) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _env_q61(slot, exertion)
	ValleyLife.QE("valley_needs._env", _qt)
	return _qr


func _env_q61(slot: int, exertion: float) -> Dictionary:
	var s := _session()
	var in_dungeon := bool(host.get("_in_dungeon")) if host != null else false
	var amb := 8.0 if in_dungeon else ValleyOpenSky.thirst_c(host, WeatherActs.air_c(s))      # cloud WE: shade eases thirst
	var rain := 0.0
	if not in_dungeon and s.weather_sim != null and (s.weather_sim.weather_state in ["rain", "storm"]):
		rain = clampf(float(s.weather_sim.precipitation_bps) / 10000.0, 0.0, 1.0)
	var sst: Dictionary = s.swim.state_of(slot) if s.swim != null else {}
	var near_h := false
	var a := _actor(slot)
	if a != null and world != null and not in_dungeon:
		near_h = a.global_position.distance_to(ValleyGround.on_ground(world, ValleyWorld.SWIM_HEARTH_VOX)) < 4.5
	if ValleyHouseInside.sheltered(host) and slot == _slot():      # V118: under his own roof, by his own fire
		rain = 0.0
		near_h = near_h or ValleyHouseInside.by_fire(host)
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
	var _qt := ValleyLife.QB()
	_on_clock_advanced_q61(from_tick, to_tick, _days)
	ValleyLife.QE("valley_needs._on_clock_advanced", _qt)


func _on_clock_advanced_q61(from_tick: int, to_tick: int, _days: int) -> void:
	if active() and to_tick > from_tick:
		_pending_min += to_tick - from_tick


## Drains `slot`'s needs by the game minutes the living clock moved since the last drain, in steps of at most
## MAX_STEP_H game hours. `resting`: the time was spent asleep (exertion 0.4, whatever was sampled).
func drain_to_now(slot: int, resting: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = drain_to_now_q61(slot, resting)
	ValleyLife.QE("valley_needs.drain_to_now", _qt)
	return _qr


func drain_to_now_q61(slot: int, resting: bool) -> Dictionary:
	var sim := _sim()
	if sim == null or not active():
		return {"ok": false, "minutes": 0}
	var now := _tick_now()
	var minutes := _pending_min
	_pending_min = 0
	if minutes <= 0:
		return {"ok": true, "minutes": 0}
	var t := float(_exert_t.get(slot, 0.0))
	var ex := (float(_exert_sum.get(slot, 0.0)) / t) if t > 0.001 else 1.0
	# lane N weave: the game minutes spent at hard work on the land count at that work's exertion
	var wk := ValleyWeave.blend_exertion(ex, minutes, float(_work_min.get(slot, 0.0)), float(_work_sum.get(slot, 0.0)))
	ex = wk[0]
	_work_min[slot] = wk[1]
	_work_sum[slot] = wk[2]
	if resting:
		ex = 0.4
	last_exertion = ex
	_exert_sum[slot] = 0.0
	_exert_t[slot] = 0.0
	var env := ValleySickness.chill_env(host, _env(slot, ex), resting, minutes)      # cloud WE: the winter fever
	var left := float(minutes) / 60.0
	while left > 0.0001:
		var h := minf(left, MAX_STEP_H)
		sim.tick_hours(slot, h, env)
		left -= h
		drain_steps += 1
	drained_minutes += minutes
	if bool(_near_sick.get(slot, false)) and outbreak.is_active():
		_near_sick[slot] = false
		var r := sim.expose_slot(slot, NeedsOutbreak.DISEASE_ID, catch_prob_for(LoreSk.book(_session()), slot), now, int(env["settlement_id"]))
		if bool(r.get("contracted", false)):
			caught_from_resident += 1
			outbreak.caught_by[str(slot)] = int(outbreak.caught_by.get(str(slot), 0)) + 1
	_after_drain(slot)
	return {"ok": true, "minutes": minutes, "exertion": ex}


## Lane N weave: `minutes` of the game clock were spent at work as hard as `exertion` (tilling, harvesting, quarrying,
## hunting: ValleyWeave hears the land's work); the next drain counts those minutes at that exertion.
func note_work(slot: int, exertion: float, minutes: float) -> void:
	var _qt := ValleyLife.QB()
	note_work_q61(slot, exertion, minutes)
	ValleyLife.QE("valley_needs.note_work", _qt)


func note_work_q61(slot: int, exertion: float, minutes: float) -> void:
	if not active() or minutes <= 0.0:
		return
	_work_min[slot] = float(_work_min.get(slot, 0.0)) + minutes
	_work_sum[slot] = float(_work_sum.get(slot, 0.0)) + exertion * minutes


func _after_drain(slot: int) -> void:
	var _qt := ValleyLife.QB()
	_after_drain_q61(slot)
	ValleyLife.QE("valley_needs._after_drain", _qt)


func _after_drain_q61(slot: int) -> void:
	var st := _state(slot)
	var thirst := float(st.get("thirst", 0.0))
	var k := "%d:thirst" % slot
	if thirst >= 70.0 and not _warned.has(k):
		_warned[k] = true
		_toast(ScreenWords.w(L["thirsty"]))
	elif thirst < 40.0:
		_warned.erase(k)
	for did: String in _shown_diseases(st):
		var dk := "%d:dis:%s" % [slot, did]
		if not _warned.has(dk):
			_warned[dk] = true
			_toast(ScreenWords.put(ScreenWords.w(L["symptoms_seen"]), [String(FullNeedsDiseaseSim.DISEASES[did]["name"])]))
	var day := _tick_now() / 1440
	if day != _last_day:
		_last_day = day
		_advance_outbreak(day)
	var a := _actor(slot)
	if a != null:
		_apply_effects(slot, a)
	_sync_readout(slot)


## cloud SK: the chance to catch Belorgard's fever from a sick resident, with the slot's medicine.catch_mult.
static func catch_prob_for(b: SkillBook, slot: int) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = catch_prob_for_q61(b, slot)
	ValleyLife.QE("valley_needs.catch_prob_for", _qt)
	return _qr


static func catch_prob_for_q61(b: SkillBook, slot: int) -> float:
	return CATCH_PROB * LoreSk.fx(b, slot, "medicine.catch_mult", 1.0)


## cloud SK: the stamina pace the needs leave, with the slot's medicine.sick_slow_mult: only the share of a slowdown
## below normal is eased (a pace at or above normal is unchanged).
static func pace_for(b: SkillBook, slot: int, mult: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = pace_for_q61(b, slot, mult)
	ValleyLife.QE("valley_needs.pace_for", _qt)
	return _qr


static func pace_for_q61(b: SkillBook, slot: int, mult: float) -> float:
	if mult >= 1.0:
		return mult
	return 1.0 - (1.0 - mult) * LoreSk.fx(b, slot, "medicine.sick_slow_mult", 1.0)


## cloud SK: Matron Edyth's price to a slot that knows the craft (medicine.remedy_price_mult), at least 1.
static func price_for(b: SkillBook, slot: int, base: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = price_for_q61(b, slot, base)
	ValleyLife.QE("valley_needs.price_for", _qt)
	return _qr


static func price_for_q61(b: SkillBook, slot: int, base: int) -> int:
	return maxi(1, int(round(float(base) * LoreSk.fx(b, slot, "medicine.remedy_price_mult", 1.0)))) if base > 0 else base


## cloud SK: the remedy a night's sleep works on the slot's own felt sickness (medicine.night_cure), "" when none:
## the gentlest remedy Edyth sells that the sickness answers to is what the sleeper knows to take.
static func night_cure_for(b: SkillBook, slot: int, shown: Array[String]) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = night_cure_for_q61(b, slot, shown)
	ValleyLife.QE("valley_needs.night_cure_for", _qt)
	return _qr


static func night_cure_for_q61(b: SkillBook, slot: int, shown: Array[String]) -> String:
	if shown.is_empty() or LoreSk.fx(b, slot, "medicine.night_cure", 0.0) < 0.5:
		return ""
	for rid: Variant in (FullNeedsDiseaseSim.DISEASES[shown[0]]["remedies"] as Array):
		if REMEDY_PRICES.has(String(rid)) and String(rid) != "apothecary_purge":
			return String(rid)
	return ""


func _state(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _state_q61(slot)
	ValleyLife.QE("valley_needs._state", _qt)
	return _qr


func _state_q61(slot: int) -> Dictionary:
	var sim := _sim()
	return sim.state_of(slot) if sim != null else {}


## The diseases the player can tell they have (incubating ones are not felt yet), sorted.
static func _shown_diseases(st: Dictionary) -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = _shown_diseases_q61(st)
	ValleyLife.QE("valley_needs._shown_diseases", _qt)
	return _qr


static func _shown_diseases_q61(st: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var dis: Dictionary = st.get("diseases", {})
	for k: Variant in dis.keys():
		var stg := String((dis[k] as Dictionary).get("stage", ""))
		if stg == "symptomatic" or stg == "acute":
			out.append(String(k))
	out.sort()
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
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = body_env_q61(valley, slot, env)
	ValleyLife.QE("valley_needs.body_env", _qt)
	return _qr


static func body_env_q61(valley: Node, slot: int, env: Dictionary) -> Dictionary:
	env["body_tau_s"] = BODY_TAU_S
	var n := valley.get_node_or_null(NODE_NAME) if valley != null else null
	var a: RigActor = (n as ValleyNeeds)._actor(slot) if n is ValleyNeeds else null
	var e := (n as ValleyNeeds).exertion_now(slot, a) if a != null else 0.7
	# On top of what he wears (cloud WE) and a hot meal (cloud W); a caller who names neither has a man in plain clothes.
	env["insulation"] = float(env.get("insulation", STILL_INSULATION)) + (WORK_INSULATION if e >= 2.0 else (WALK_INSULATION if e >= 1.0 else STILL_INSULATION)) - STILL_INSULATION
	return env


func _cold_of(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _cold_of_q61(slot)
	ValleyLife.QE("valley_needs._cold_of", _qt)
	return _qr


func _cold_of_q61(slot: int) -> Dictionary:
	var s := _session()
	return s.needs.state_of(slot) if s != null and s.needs != null else {}


## With needs = wet_cold a chilled hero gets his breath back more slowly (with full it is in the needs' own pace).
func _cold_mult(slot: int) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _cold_mult_q61(slot)
	ValleyLife.QE("valley_needs._cold_mult", _qt)
	return _qr


func _cold_mult_q61(slot: int) -> float:
	var st := _cold_of(slot)
	return clampf(float(st.get("stamina_regen_mult", 1.0)), EFFECT_FLOOR, 1.0) if float(st.get("cold", 0.0)) >= CHILLED and not planted_cold_idle else 1.0


## Told once as it comes on, once if it goes further, once when he is warm again.
func _cold_words(slot: int) -> void:
	var _qt := ValleyLife.QB()
	_cold_words_q61(slot)
	ValleyLife.QE("valley_needs._cold_words", _qt)


func _cold_words_q61(slot: int) -> void:
	var st := _cold_of(slot)
	if st.is_empty():
		return
	var c := float(st.get("cold", 0.0))
	var was := int(_cold_said.get(slot, 0))
	var now := was
	if c >= FROZEN:
		now = 2
	elif c >= CHILLED and c < FROZEN - 10.0:
		now = 1
	elif c < CHILLED - 15.0:
		now = 0
	if now == was:
		return
	_cold_said[slot] = now
	if now == 0:
		_toast(ScreenWords.w(L["cold_over"]))
	elif now > was:
		_toast(ScreenWords.w(L["cold_wet" if float(st.get("wetness", 0.0)) >= 45.0 else ("cold_deep" if now == 2 else "cold_on")]))


# ------------------------------------------------------------------ effects and readout

## The hero's stamina regenerates at the needs' pace (FullNeedsDiseaseSim.stamina_regen_mult), bounded to
## [EFFECT_FLOOR, EFFECT_CEIL] of the hero's own rate, times a shrine's blessing while one runs (TownBlessing, cloud CT;
## it holds in every needs mode). Untouched when the pace is normal.
func _apply_effects(slot: int, a: RigActor) -> void:
	var _qt := ValleyLife.QB()
	_apply_effects_q61(slot, a)
	ValleyLife.QE("valley_needs._apply_effects", _qt)


func _apply_effects_q61(slot: int, a: RigActor) -> void:
	if a.vitals == null:
		return
	# Without full needs: the cold (lane N) and a meal (cloud W) each have their part; with them it is in the needs' own pace.
	var pace := pace_for(LoreSk.book(_session()), slot, float(_state(slot).get("stamina_regen_mult", 1.0))) if active() \
		else _cold_mult(slot) * (1.0 + (0.0 if planted_idle_meal else float(_sim().meal_bonus(slot)["stamina"]) if _sim() != null else 0.0))   # cloud SK, cloud W
	var mult := clampf(pace, EFFECT_FLOOR, EFFECT_CEIL)
	mult *= TownBlessing.stamina_mult(host, slot)
	if is_equal_approx(mult, 1.0):
		_restore_regen(slot)
		return
	if not _base_regen.has(slot):
		_base_regen[slot] = a.vitals.regen_per_s
	a.vitals.regen_per_s = float(_base_regen[slot]) * mult


func _restore_regen(slot: int) -> void:
	var _qt := ValleyLife.QB()
	_restore_regen_q61(slot)
	ValleyLife.QE("valley_needs._restore_regen", _qt)


func _restore_regen_q61(slot: int) -> void:
	if not _base_regen.has(slot):
		return
	var a := _actor(slot)
	if a != null and a.vitals != null:
		a.vitals.regen_per_s = float(_base_regen[slot])
	_base_regen.erase(slot)


func _restore_regen_all() -> void:
	var _qt := ValleyLife.QB()
	_restore_regen_all_q61()
	ValleyLife.QE("valley_needs._restore_regen_all", _qt)


func _restore_regen_all_q61() -> void:
	for s: Variant in _base_regen.keys():
		_restore_regen(int(s))
	_base_regen.clear()


## The words the HUD's condition line adds for `slot` (empty unless a need matters, and always empty unless the
## journey's needs are full). LivingValley's HUD calls this with its valley node.
static func hud_parts(valley: Node, slot: int) -> PackedStringArray:
	var _qt := ValleyLife.QB()
	var _qr: PackedStringArray = hud_parts_q61(valley, slot)
	ValleyLife.QE("valley_needs.hud_parts", _qt)
	return _qr


static func hud_parts_q61(valley: Node, slot: int) -> PackedStringArray:
	var out := PackedStringArray()
	if valley == null or not is_instance_valid(valley):
		return out
	var n := valley.get_node_or_null(NODE_NAME)
	if not (n is ValleyNeeds):
		return out
	return (n as ValleyNeeds).readout_parts(slot)


func readout_parts(slot: int) -> PackedStringArray:
	var _qt := ValleyLife.QB()
	var _qr: PackedStringArray = readout_parts_q61(slot)
	ValleyLife.QE("valley_needs.readout_parts", _qt)
	return _qr


func readout_parts_q61(slot: int) -> PackedStringArray:
	var out := _meal_parts(slot)
	if not active():
		return out
	var st := _state(slot)
	for id: String in felt(st):
		out.append(ScreenWords.w("valley.needs." + id))
	out.append_array(PackedStringArray(felt_sicknesses(st)))
	return out


## Which needs are felt in a FullNeedsDiseaseSim state, as ids (the HUD's line above and the character page say them).
static func felt(st: Dictionary) -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = felt_q61(st)
	ValleyLife.QE("valley_needs.felt", _qt)
	return _qr


static func felt_q61(st: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var hunger := float(st.get("hunger", 0.0))
	var thirst := float(st.get("thirst", 0.0))
	var fatigue := float(st.get("fatigue", 0.0))
	if hunger >= 70.0:
		out.append("famished")
	elif hunger >= 45.0:
		out.append("hungry")
	if thirst >= 70.0:
		out.append("parched")
	elif thirst >= 45.0:
		out.append("thirsty")
	if fatigue >= 75.0:
		out.append("exhausted")
	elif fatigue >= 50.0:
		out.append("weary")
	return out


## The names of the sicknesses he can tell he has.
static func felt_sicknesses(st: Dictionary) -> Array[String]:
	var _qt := ValleyLife.QB()
	var _qr: Array[String] = felt_sicknesses_q61(st)
	ValleyLife.QE("valley_needs.felt_sicknesses", _qt)
	return _qr


static func felt_sicknesses_q61(st: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for did: String in _shown_diseases(st):
		out.append(String(FullNeedsDiseaseSim.DISEASES[did]["name"]))
	return out


func readout(slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = readout_q61(slot)
	ValleyLife.QE("valley_needs.readout", _qt)
	return _qr


func readout_q61(slot: int) -> String:
	return " · ".join(readout_parts(slot))


func _sync_readout(slot: int) -> void:
	var _qt := ValleyLife.QB()
	_sync_readout_q61(slot)
	ValleyLife.QE("valley_needs._sync_readout", _qt)


func _sync_readout_q61(slot: int) -> void:
	var r := readout(slot)
	if String(_readout.get(slot, "")) != r:
		_readout[slot] = r
		_poke_hud()


func _poke_hud() -> void:
	var _qt := ValleyLife.QB()
	_poke_hud_q61()
	ValleyLife.QE("valley_needs._poke_hud", _qt)


func _poke_hud_q61() -> void:
	if host != null and "_hud_last_sig" in host:
		host.set(&"_hud_last_sig", "")


# ------------------------------------------------------------------ Belorgard's fever

func _residents() -> ValleyResidents:
	var _qt := ValleyLife.QB()
	var _qr: ValleyResidents = _residents_q61()
	ValleyLife.QE("valley_needs._residents", _qt)
	return _qr


func _residents_q61() -> ValleyResidents:
	var ai: Variant = host.get("ai_director") if host != null else null
	if ai is AiDirector and (ai as AiDirector).residents != null and is_instance_valid((ai as AiDirector).residents):
		return (ai as AiDirector).residents
	return null


func _world_seed() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _world_seed_q61()
	ValleyLife.QE("valley_needs._world_seed", _qt)
	return _qr


func _world_seed_q61() -> int:
	var s := _session()
	return s.world_seed if s != null else 1


func _advance_outbreak(day: int) -> void:
	var _qt := ValleyLife.QB()
	_advance_outbreak_q61(day)
	ValleyLife.QE("valley_needs._advance_outbreak", _qt)


func _advance_outbreak_q61(day: int) -> void:
	if outbreak.phase == "none":
		outbreak.plan(_world_seed(), day)
	var keys: Array = []
	var res := _residents()
	if res != null:
		for a: ValleyResidents.Agent in res.agents:
			if a.age == "adult" and a.key != HEALER_KEY and a.key != "":
				keys.append(a.key)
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
	var _qt := ValleyLife.QB()
	_watch_outbreak_q61(slot, a)
	ValleyLife.QE("valley_needs._watch_outbreak", _qt)


func _watch_outbreak_q61(slot: int, a: RigActor) -> void:
	if not outbreak.is_active():
		return
	var res := _residents()
	if res == null:
		return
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
	var _qt := ValleyLife.QB()
	var _qr: bool = is_resident_sick_q61(key)
	ValleyLife.QE("valley_needs.is_resident_sick", _qt)
	return _qr


func is_resident_sick_q61(key: String) -> bool:
	return outbreak.is_sick(key)


func remedy_price(remedy_id: String, slot := -1) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = remedy_price_q61(remedy_id, slot)
	ValleyLife.QE("valley_needs.remedy_price", _qt)
	return _qr


func remedy_price_q61(remedy_id: String, slot := -1) -> int:
	var base := price_for(LoreSk.book(_session()), slot, maxi(int(REMEDY_PRICES.get(remedy_id, 0)), _shelf_price(remedy_id)))   # cloud SK
	if _fever_here() and remedy_id in ["silverleaf_draught", "apothecary_purge"]:
		return int(ceil(float(base) * OUTBREAK_PRICE_MULT))
	return base


## Is a fever going round the town whose healer is asked?
func _fever_here() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _fever_here_q61()
	ValleyLife.QE("valley_needs._fever_here", _qt)
	return _qr


func _fever_here_q61() -> bool:
	if _there.is_empty():
		return outbreak.is_active()
	var tl := ValleyLife.of(host).provider("townlife") as TownLife
	return tl != null and "plague" in tl.crises_at(host, String(_there["sid"]))


## What the house asks for that remedy on its own shelf today, 0 where it stocks none: nobody undersells himself by a card.
func _shelf_price(remedy_id: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _shelf_price_q61(remedy_id)
	ValleyLife.QE("valley_needs._shelf_price", _qt)
	return _qr


func _shelf_price_q61(remedy_id: String) -> int:
	var tl := ValleyLife.of(host).provider("townlife") as TownLife if not _there.is_empty() else null
	var b := tl.business(host, String(_there["bid"])) if tl != null else {}
	if b.is_empty():
		return 0
	var crises := tl.crises_at(host, String(b["sid"]))
	for r: Dictionary in TownModel.rows_of(b, crises):
		if String((r.get("use", {}) as Dictionary).get("cure", "")) == remedy_id:
			return tl.row_price(host, b, r, crises, int(tl.state_of(host, b).get("friend", 0)), [])
	return 0


func capture_shared() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = capture_shared_q61()
	ValleyLife.QE("valley_needs.capture_shared", _qt)
	return _qr


func capture_shared_q61() -> Dictionary:
	return {} if outbreak.phase == "none" else outbreak.to_dict()


func apply_restored(d: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	apply_restored_q61(d)
	ValleyLife.QE("valley_needs.apply_restored", _qt)


func apply_restored_q61(d: Dictionary) -> void:
	outbreak = NeedsOutbreak.new()
	_last_day = -1
	if not d.is_empty():
		outbreak.from_dict(d)
		_last_day = _tick_now() / 1440
	restored_echo = d.duplicate(true)


# ------------------------------------------------------------------ the places

## Tests only (test_n_wading_e2e, the planted fault): the drink out of the water at one's feet wins the pick again.
static var planted_wading_wins := false


## The needs' places as candidates of the valley's one pick (LivingValley.interact_candidates; kind "needs", ref the
## place's kind: well, river, hatch, healer). Lane N (QA audit 1 round 2): the needs used to read the interact key and
## write the HUD prompt themselves with their own chooser, so the HUD could say "Talk to Pip Marsh" while E opened the
## healer's card. Now one pick decides the words and the act, as for lane N's land places.
func interact_candidates(pos: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q61(pos)
	ValleyLife.QE("valley_needs.interact_candidates", _qt)
	return _qr


func interact_candidates_q61(pos: Vector3) -> Array:
	var out: Array = []
	if host == null or not healer_open() or bool(host.get("_in_dungeon")):
		return out
	var full := active()
	# Lane N (QA audit 2, PLAY_1 B8): the hurt (or the fevered) come to the healer, and her offer comes before her
	# talk where both are in reach: her door's point and Edyth herself say "the healer: dress your wounds" (ref
	# healer_hurt) and win the pick by HEALER_BIAS_DEG.
	var ref_h := "healer_hurt" if wants_healer(_slot()) else "healer"
	var bias := HEALER_BIAS_DEG if ref_h == "healer_hurt" else 0.0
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
	var res := _residents()
	var ed: ValleyResidents.Agent = res.by_key.get(HEALER_KEY) if res != null else null
	if ed != null and (ed.phase == ValleyResidents.PH_AT or ed.phase == ValleyResidents.PH_WALK) \
			and Vector2(ed.pos.x - pos.x, ed.pos.z - pos.z).length() <= REACH_M + 0.5:
		out.append({"id": "needs:healer", "kind": "needs", "ref": ref_h, "pos": Vector3(ed.pos.x, pos.y, ed.pos.z), "reach": REACH_M, "fixed": false,
			"bias_deg": bias})
	if not full:
		return out
	for w: Vector3 in _country_wells():
		if Vector2(w.x - pos.x, w.z - pos.z).length() <= REACH_M + 0.5:
			out.append({"id": "needs:town_well", "kind": "needs", "ref": "well", "pos": Vector3(w.x, pos.y, w.z), "reach": REACH_M + 0.5, "fixed": true})
	var s := _session()
	if s != null and s.swim != null and bool(s.swim.state_of(_slot()).get("in_water", false)):
		out.append({"id": "needs:wading", "kind": "needs", "ref": "river", "pos": pos, "reach": REACH_M, "fixed": true,
			"bias_deg": 0.0 if planted_wading_wins else -InteractPick.PRIORITY_DEG})     # the water is all around: anything that stands in it goes first
	return out


func _country_wells() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _country_wells_q61()
	ValleyLife.QE("valley_needs._country_wells", _qt)
	return _qr


func _country_wells_q61() -> Array:
	var d := SettlementServices.design_of(host)
	var id := d.get_instance_id() if d != null else 0
	if id != _wells_of:
		_wells_of = id
		_wells = ValleyTownHouse.wells(host)
	return _wells


## What the interact key reaches from where `slot` stands, when the valley's pick is one of ours:
## {"id", "kind" (well, river, hatch, healer), "pos", ...} or {}.
func interact_target(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = interact_target_q61(slot)
	ValleyLife.QE("valley_needs.interact_target", _qt)
	return _qr


func interact_target_q61(slot: int) -> Dictionary:
	if host == null or slot != _slot() or not active() or not host.has_method(&"interact_target"):
		return {}
	var t := ValleyKeyGate.valley_pick(host)      # the frame's one pick, shared (asking anew costs the whole list again)
	if String(t.get("kind", "")) != "needs":
		return {}
	var out := t.duplicate()
	out["kind"] = String(t.get("ref", ""))
	return out


func prompt_of(kind: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = prompt_of_q61(kind)
	ValleyLife.QE("valley_needs.prompt_of", _qt)
	return _qr


func prompt_of_q61(kind: String) -> String:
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
	return ""


func prompt_for(slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = prompt_for_q61(slot)
	ValleyLife.QE("valley_needs.prompt_for", _qt)
	return _qr


func prompt_for_q61(slot: int) -> String:
	return healer_said(prompt_of(String(interact_target(slot).get("kind", ""))))


## The valley's key on a candidate of ours (LivingValley.use_interact_target).
func interact(t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = interact_q61(t)
	ValleyLife.QE("valley_needs.interact", _qt)
	return _qr


func interact_q61(t: Dictionary) -> bool:
	return _use(_slot(), String(t.get("ref", "")))


func try_interact(slot: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = try_interact_q61(slot)
	ValleyLife.QE("valley_needs.try_interact", _qt)
	return _qr


func try_interact_q61(slot: int) -> bool:
	return _use(slot, String(interact_target(slot).get("kind", "")))


func _use(slot: int, kind: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _use_q61(slot, kind)
	ValleyLife.QE("valley_needs._use", _qt)
	return _qr


func _use_q61(slot: int, kind: String) -> bool:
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
	return false


## Water: the well is clean; the river is not (FullNeedsDiseaseSim may give the ague).
func drink(slot: int, clean: bool, law_line := "") -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = drink_q61(slot, clean, law_line)
	ValleyLife.QE("valley_needs.drink", _qt)
	return _qr


func drink_q61(slot: int, clean: bool, law_line := "") -> Dictionary:
	var s := _session()
	if s == null or not active():
		return {"ok": false}
	drain_to_now(slot, false)
	var r := s.submit_sim_command(slot, &"needs_consume", {"kind": "water", "amount": 60.0 if clean else 50.0, "tainted": not clean})
	_toast((ScreenWords.w(L["drank_well"]) if clean else ScreenWords.w(L["drank_river"])) + (" " + law_line if law_line != "" else ""))
	_after_drain(slot)
	return r


func _charge(slot: int, price: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _charge_q61(slot, price)
	ValleyLife.QE("valley_needs._charge", _qt)
	return _qr


func _charge_q61(slot: int, price: int) -> bool:
	var s := _session()
	if s == null or s.surfaces == null or not s.surfaces.has_player(slot):
		return false
	if s.purse != null:
		s.purse.reconcile(slot)
	if s.surfaces.coin_of(slot) < price:
		return false
	s.surfaces.credit_coin(slot, -price)
	if s.purse != null:
		s.purse.reconcile(slot)
	var deeds: Variant = s.get(&"deeds")
	if deeds != null and (deeds as Object).has_method(&"reconcile_purse"):
		(deeds as Object).call(&"reconcile_purse", slot)
	return true


func buy_meal(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = buy_meal_q61(slot)
	ValleyLife.QE("valley_needs.buy_meal", _qt)
	return _qr


func buy_meal_q61(slot: int) -> Dictionary:
	var s := _session()
	if s == null or not active():
		return {"ok": false, "error": "inactive"}
	if not _charge(slot, MEAL_PRICE):
		return {"ok": false, "error": "short", "line": say("short")}
	return {"ok": eat_meal(slot), "paid": MEAL_PRICE, "line": say("ate")}


## A hot meal and something to drink, whoever cooked it. True when it was eaten (needs are on).
func eat_meal(slot: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = eat_meal_q61(slot)
	ValleyLife.QE("valley_needs.eat_meal", _qt)
	return _qr


func eat_meal_q61(slot: int) -> bool:
	var s := _session()
	if s == null or not active():
		return false
	drain_to_now(slot, false)
	var r := s.submit_sim_command(slot, &"needs_consume", {"kind": "food", "nutrition": 70.0,
		"cooked_buff": {"id": "hearty_stew", "label": ScreenWords.w("valley.needs.hearty_stew"), "stamina_bonus": 0.10, "warmth_bonus": 0.15, "remaining_hours": 6.0, "slot": TableRules.MEAL}})
	s.submit_sim_command(slot, &"needs_consume", {"kind": "drink", "amount": 40.0})
	_after_drain(slot)
	return bool(r.get("ok", false))


## LivingValley.action_rest_tavern's hook: when the rest went through (the surfaces' rest count grew), the night is
## drained as sleep and then the sleep rests the player (FullNeedsDiseaseSim.sleep_rest, warm and dry by the fire).
## `hours`: of sleep (a broken night's parts give theirs, ValleyWaking).
func after_sleep(slot: int, rest_count_before: int, hours := 8.0) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = after_sleep_q61(slot, rest_count_before, hours)
	ValleyLife.QE("valley_needs.after_sleep", _qt)
	return _qr


func after_sleep_q61(slot: int, rest_count_before: int, hours := 8.0) -> Dictionary:
	var s := _session()
	if s == null or not active():
		return {"ok": false}
	var ps: Dictionary = s.surfaces.player_state(slot) if s.surfaces.has_player(slot) else {}
	if int(ps.get("rest_count", 0)) <= rest_count_before:
		return {"ok": false, "reason": ScreenWords.w("valley.needs.no_rest")}
	var d := drain_to_now(slot, true)
	var r := s.submit_sim_command(slot, &"needs_rest", {"hours": hours, "bed_quality": 1.2, "near_hearth": true})
	# cloud SK: medicine.night_cure: the sleeper doses their own felt sickness (night_cure_for), free.
	var self_rem := night_cure_for(LoreSk.book(s), slot, _shown_diseases(_state(slot)))
	if self_rem != "":
		var cr := s.submit_sim_command(slot, &"cure_disease", {"remedy_id": self_rem})
		for did: Variant in (cr.get("result", {}) as Dictionary).get("cured", []):
			_warned.erase("%d:dis:%s" % [slot, String(did)])
	_after_drain(slot)
	return {"ok": bool(r.get("ok", false)), "slept_min": int(d.get("minutes", 0))}


## Cloud MQ: days lived along with others (a march, a night in their tent: ValleyStories.go_along). They fed him what they
## had and he slept as they did: the last night is drained as sleep, then he has eaten, drunk and rested, none of it well.
func lived_along(slot: int) -> void:
	var _qt := ValleyLife.QB()
	lived_along_q61(slot)
	ValleyLife.QE("valley_needs.lived_along", _qt)


func lived_along_q61(slot: int) -> void:
	var s := _session()
	if s == null or not active():
		return
	_pending_min = mini(_pending_min, 8 * 60)
	drain_to_now(slot, true)
	s.submit_sim_command(slot, &"needs_consume", {"kind": "food", "nutrition": 60.0})
	s.submit_sim_command(slot, &"needs_consume", {"kind": "drink", "amount": 60.0})
	s.submit_sim_command(slot, &"needs_rest", {"hours": 8.0, "bed_quality": 0.7, "near_hearth": false})
	_after_drain(slot)


func buy_remedy(slot: int, remedy_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = buy_remedy_q61(slot, remedy_id)
	ValleyLife.QE("valley_needs.buy_remedy", _qt)
	return _qr


func buy_remedy_q61(slot: int, remedy_id: String) -> Dictionary:
	var s := _session()
	if s == null or not active() or not REMEDY_PRICES.has(remedy_id):
		return {"ok": false, "error": "unavailable"}
	var price := remedy_price(remedy_id, slot)
	if not _charge(slot, price):
		return {"ok": false, "error": "short", "line": say("short")}
	drain_to_now(slot, false)
	var r := s.submit_sim_command(slot, &"cure_disease", {"remedy_id": remedy_id})
	if not bool(r.get("ok", false)):
		s.surfaces.credit_coin(slot, price)     # nothing it could cure: Edyth gives the money back
		if s.purse != null:
			s.purse.reconcile(slot)
		return {"ok": false, "error": String(r.get("error", "")), "line": say("healer_well")}
	for did: Variant in (r.get("result", {}) as Dictionary).get("cured", []):
		_warned.erase("%d:dis:%s" % [slot, String(did)])
	_after_drain(slot)
	return {"ok": true, "paid": price, "line": say("cured"), "cured": (r.get("result", {}) as Dictionary).get("cured", [])}


## Lane N (QA audit 1 round 2: "You look hale enough to me" at hp 25 of 100, no buttons): what the healer asks to
## clean and dress `slot`'s wounds, 0 when the body is whole. A copper for every DRESS_HP_PER_CP missing, at least
## DRESS_MIN_CP; half an hour of the clock (DRESS_MIN).
const DRESS_HP_PER_CP := 5.0
const DRESS_MIN_CP := 3
const DRESS_MIN := 30


func _vitals(slot: int) -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _vitals_q61(slot)
	ValleyLife.QE("valley_needs._vitals", _qt)
	return _qr


func _vitals_q61(slot: int) -> Object:
	var a := _actor(slot)
	return a.get(&"vitals") as Object if a != null and a.get(&"vitals") is Object else null


func dressing_price(slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = dressing_price_q61(slot)
	ValleyLife.QE("valley_needs.dressing_price", _qt)
	return _qr


func dressing_price_q61(slot: int) -> int:
	var vit := _vitals(slot)
	if vit == null:
		return 0
	var missing := float(vit.get(&"max_hp")) - float(vit.get(&"hp"))
	if missing < 1.0:
		return 0
	return maxi(DRESS_MIN_CP, int(ceil(missing / DRESS_HP_PER_CP)))


## Cleans and dresses the wounds: paid, half an hour passes, the body (and the purse's record of it) whole again.
func dress_wounds(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = dress_wounds_q61(slot)
	ValleyLife.QE("valley_needs.dress_wounds", _qt)
	return _qr


func dress_wounds_q61(slot: int) -> Dictionary:
	var price := dressing_price(slot)
	if price <= 0:
		return {"ok": false, "error": "whole", "line": say("healer_well")}
	if not _charge(slot, price):
		return {"ok": false, "error": "short", "line": say("short")}
	if host != null:
		ValleyLand.of(host).pass_time(DRESS_MIN)
	var vit := _vitals(slot)
	vit.set(&"hp", float(vit.get(&"max_hp")))
	var s := _session()
	if s != null and s.surfaces != null and s.surfaces.has_player(slot):
		s.surfaces.set_hp(slot, int(s.surfaces.player_state(slot).get("max_hp", 100)))
	return {"ok": true, "paid": price, "line": say("dressed")}


# ------------------------------------------------------------------ her talk

## ValleyTalk._decorate's hook (lane N, QA audit 2, PLAY_1 B8): talking with Matron Edyth while hurt or fevered, her
## menu offers what the healer does ("Would you dress my wounds? (N copper, half an hour)"; with needs full and a fever
## felt, "I have a fever..." opens her card). Not in a sub-menu of another system's (a "family:back" row).
func decorate_talk(talk: ResidentTalk, resp: Dictionary, npc: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = decorate_talk_q61(talk, resp, npc)
	ValleyLife.QE("valley_needs.decorate_talk", _qt)
	return _qr


func decorate_talk_q61(talk: ResidentTalk, resp: Dictionary, npc: int) -> Dictionary:
	if npc == 0 or bool(resp.get("closed", false)) or not healer_open() or _talk_key(talk, npc) != HEALER_KEY:
		return resp
	var menu: Array = resp.get("menu", [])
	for r: Variant in menu:
		var rid := String((r as Dictionary).get("id", ""))
		if rid == "family:back" or rid.begins_with("needs:"):
			return resp
	var rows: Array = []
	var slot := talk.player_slot
	var dp := dressing_price(slot)
	if dp > 0:
		rows.append({"id": "needs:dress", "label": ScreenWords.put(ScreenWords.w(L["talk_dress"]), [dp])})
	if active() and not _shown_diseases(_state(slot)).is_empty():
		rows.append({"id": "needs:remedy", "label": ScreenWords.w(L["talk_remedy"])})
	if rows.is_empty():
		return resp
	var m := menu.duplicate()
	var at := 0     # first: what she is for, before small talk
	for row: Dictionary in rows:
		m.insert(at, row)
		at += 1
	resp["menu"] = m
	return resp


static func _talk_key(talk: ResidentTalk, npc: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _talk_key_q61(talk, npc)
	ValleyLife.QE("valley_needs._talk_key", _qt)
	return _qr


static func _talk_key_q61(talk: ResidentTalk, npc: int) -> String:
	if talk.has_method(&"_resident_key"):
		return String(talk.call(&"_resident_key", npc))
	return talk.talking_key


## ValleyTalk._scene_choice's hook: the "needs:*" rows. {} when not ours.
func talk_choice(talk: ResidentTalk, choice: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = talk_choice_q61(talk, choice)
	ValleyLife.QE("valley_needs.talk_choice", _qt)
	return _qr


func talk_choice_q61(talk: ResidentTalk, choice: String) -> Dictionary:
	var npc := talk.talking
	var slot := talk.player_slot
	if npc == 0 or not choice.begins_with("needs:"):
		return {}
	_there = {}
	var s := _session()
	var deeds: Variant = s.get(&"deeds") if s != null else null
	var store: Object = (deeds as Object).call(&"ensure") if deeds != null else null
	var pid := int(talk.call(&"_player_person"))
	var speaker := String(store.call(&"display_name", npc)) if store != null else say("healer_title", true)
	if choice == "needs:remedy":
		_card_from_talk.call_deferred(talk, slot)
		return {"npc": npc, "player": pid, "speaker": speaker, "lines": [], "menu": [], "closed": true, "outcome": "healer"}
	if choice != "needs:dress":
		return {}
	var r := dress_wounds(slot)
	var lines: Array = []
	if bool(r.get("ok", false)):
		lines.append({"who": npc, "text": ScreenWords.w(L["healer_hurt"]), "kind": "needs"})
		lines.append({"who": npc, "text": ScreenWords.w(L["talk_dressed"]), "kind": "needs"})
		_toast(String(r.get("line", "")))
	else:
		lines.append({"who": npc, "text": String(r.get("line", ScreenWords.w(L["short"]))), "kind": "needs"})
	var menu: Array = []
	var svc: Object = (deeds as Object).get(&"dialogue") if deeds != null else null
	if svc != null and store != null:
		var c: Dictionary = ResidentTalk.Ctx.build(store, npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
		var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
		menu = svc.call(&"_menu", pid, npc, c, sess)
	var out := {"npc": npc, "player": pid, "speaker": speaker, "lines": lines, "menu": menu, "closed": false, "outcome": "dressed" if bool(r.get("ok", false)) else ""}
	return decorate_talk(talk, out, npc)


func _card_from_talk(talk: ResidentTalk, slot: int) -> void:
	var _qt := ValleyLife.QB()
	_card_from_talk_q61(talk, slot)
	ValleyLife.QE("valley_needs._card_from_talk", _qt)


func _card_from_talk_q61(talk: ResidentTalk, slot: int) -> void:
	if talk != null and is_instance_valid(talk) and talk.is_open():
		talk.close()
	open_card(slot, "healer")


# ------------------------------------------------------------------ the cards

## `here`: the country town's house it stands for (ValleyTownHouse.here_of); {}: the home valley's own.
func open_card(slot: int, kind: String, here: Dictionary = {}) -> void:
	var _qt := ValleyLife.QB()
	open_card_q61(slot, kind, here)
	ValleyLife.QE("valley_needs.open_card", _qt)


func open_card_q61(slot: int, kind: String, here: Dictionary = {}) -> void:
	_card_slot = slot
	_card_kind = kind
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "NeedsCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	_card.bind(host.get("hud_orchestrator"), slot)
	_there = here
	_present_card({})
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func card_open_kind() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = card_open_kind_q61()
	ValleyLife.QE("valley_needs.card_open_kind", _qt)
	return _qr


func card_open_kind_q61() -> String:
	return _card_kind if (_card != null and is_instance_valid(_card) and bool(_card.get(&"_open"))) else ""


func card_choices(slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = card_choices_q61(slot)
	ValleyLife.QE("valley_needs.card_choices", _qt)
	return _qr


func card_choices_q61(slot: int) -> Array:
	var out: Array = []
	var s := _session()
	var have := s.surfaces.coin_of(slot) if (s != null and s.surfaces.has_player(slot)) else 0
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
	out.append({"id": "leave", "text": ScreenWords.w(L["leave"]), "hint": "", "enabled": true})
	return out


func _present_card(notice: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_present_card_q61(notice)
	ValleyLife.QE("valley_needs._present_card", _qt)


func _present_card_q61(notice: Dictionary) -> void:
	var slot := _card_slot
	var spec := {"notice": notice, "choices": card_choices(slot), "show_hints": true}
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
	_card.present(spec)


## The card's buttons call this (and tests, as a player choosing).
func choose(slot: int, choice_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q61(slot, choice_id)
	ValleyLife.QE("valley_needs.choose", _qt)
	return _qr


func choose_q61(slot: int, choice_id: String) -> Dictionary:
	if choice_id == "meal":
		return buy_meal(slot)
	if choice_id == "room":
		if host != null and not ValleyOrientation.may_sleep(host):
			return {"ok": false, "error": "not_night", "line": ScreenWords.w(L["room_day"])}
		if host != null and host.has_method(&"action_rest_tavern"):
			var why := ValleyRest.fight_refusal(host, slot)
			if why != "":
				return {"ok": false, "error": "fight", "line": why}
			return {"ok": true, "rest": host.call(&"action_rest_tavern")}
		return {"ok": false}
	if choice_id.begins_with("rem:"):
		return buy_remedy(slot, choice_id.substr(4))
	if choice_id == "dress":
		return dress_wounds(slot)
	return {"ok": false}


func _on_card_choice(choice_id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_card_choice_q61(choice_id)
	ValleyLife.QE("valley_needs._on_card_choice", _qt)


func _on_card_choice_q61(choice_id: String) -> void:
	if choice_id == "leave" or choice_id == "":
		_there = {}
		_card.dismiss()
		return
	if choice_id == "room":
		_card.dismiss()
		choose(_card_slot, choice_id)
		return
	if choice_id == ValleyMagicLife.ASK:
		_card.dismiss()
		ValleyMagicLife.open_tutor.call_deferred(host)
		return
	if choice_id.begins_with(ValleyTeachers.ASK):
		_card.dismiss()
		ValleyTeachers.open_lesson.call_deferred(host, HEALER_KEY, choice_id.trim_prefix(ValleyTeachers.ASK))
		return
	var out := choose(_card_slot, choice_id)
	_present_card({"title": ScreenWords.w(L["hatch_title"]) if _card_kind == "hatch" else say("healer_title"), "text": String(out.get("line", ""))})


func _on_card_dismissed() -> void:
	var _qt := ValleyLife.QB()
	_on_card_dismissed_q61()
	ValleyLife.QE("valley_needs._on_card_dismissed", _qt)


func _on_card_dismissed_q61() -> void:
	_there = {}
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


# ------------------------------------------------------------------ prompt, toasts, notices

func _sync_prompt() -> void:
	var _qt := ValleyLife.QB()
	_sync_prompt_q61()
	ValleyLife.QE("valley_needs._sync_prompt", _qt)


func _sync_prompt_q61() -> void:
	last_prompt = prompt_for(_slot())     # the HUD shows it through the valley's one pick (interact_prompt)
	if _prompt_owned:
		_clear_prompt()


func _clear_prompt() -> void:
	var _qt := ValleyLife.QB()
	_clear_prompt_q61()
	ValleyLife.QE("valley_needs._clear_prompt", _qt)


func _clear_prompt_q61() -> void:
	if not _prompt_owned:
		return
	_prompt_owned = false
	var h: Variant = host.get("hud") if host != null else null
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"clear_prompt"):
		(h as Object).call(&"clear_prompt")


func _toast(line: String) -> void:
	var _qt := ValleyLife.QB()
	_toast_q61(line)
	ValleyLife.QE("valley_needs._toast", _qt)


func _toast_q61(line: String) -> void:
	if line == "":
		return
	last_toast = line
	var h: Variant = host.get("hud") if host != null else null
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


var notices_sent: Array[String] = []


func _notice(text: String) -> void:
	var _qt := ValleyLife.QB()
	_notice_q61(text)
	ValleyLife.QE("valley_needs._notice", _qt)


func _notice_q61(text: String) -> void:
	notices_sent.append(text)
	var s := _session()
	var tick := _tick_now()
	if s != null and s.notice_feed != null:
		for sl: int in s.notice_feed.slot_ids():
			s.notice_feed.push_event(sl, "event.FeastSickness", {"tick": tick, "settlement_id": maxi(1, s.active_settlement_id),
				"text": text, "is_actor": false, "in_settlement": true, "now_ms": tick * 4000})
	_toast(text)
