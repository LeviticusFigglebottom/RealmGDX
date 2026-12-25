class_name ValleyLawLife
extends RefCounted
## B2 cloud X, part 5 (docs/cloud/x/law.md): the law's places on the walked valley's interact key (a ValleyLife
## provider; the rules are ValleyLaw on the session).
##   - the lock-up: a guarded pen behind the road watch's checkpoint. Going quietly puts the body in it; the clock
##     serves the sentence ("wait an hour", "sit it out"), and the watch lets you out with your goods;
##   - the assize: by the assize waystone the magistrate hears a wanted player who gives themselves up (plead guilty
##     or not guilty; TrialSim, with the town's own witnesses);
##   - the fence: a hooded man behind the Sunken Flagon from dusk to before dawn (FENCE_FROM_MIN..FENCE_TO_MIN). He
##     buys stolen goods at his cut, sells a disguise and gives the syndicate's job (a parcel to the well's drop);
##     by day the alley is empty and you may wait there until dark. The alley is also where a bought disguise is put
##     on and taken off, by day or night.
## In a town of the country the same places are that town's own, by role (ValleyLawTowns, TownDuties' rows): the pen by its
## gaol or watch tower, the bench a row on the card of its courthouse, the alley behind its tavern (docs/cloud/x/roles.md).
## Per player slot (lv.local_slot); the bodies are drawn only with a display (headless keeps the rules alone).

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const CELL_R := 1.6            # the pen: the body is kept within this of its middle while serving
const CELL_REACH_M := 3.0
const COURT_REACH_M := 2.2
const COURT_HOLD_M := 4.0      # within this of the assize the watch lets a wanted player go before the court
const FENCE_REACH_M := 2.4
const DROP_REACH_M := 2.2
const FENCE_FROM_MIN := 19 * 60
const FENCE_TO_MIN := 5 * 60
const TICK_S := 0.5
const TAVERN_POS := Vector2(-23.0, -23.25)    # world/grammar/valley_site_plan.gd TAVERN_POS (the Flagon's hall)

var _card: InteractionCardPresenter = null
var _card_kind := ""
var _acc := 0.0
var _places: Dictionary = {}          # settlement id (0: the home valley) -> places
var _places_world := 0
var _towns: ValleyLawTowns = null
var _props: Node3D = null
var _props_sid := 0
var _fence_rig: Node3D = null
var _fence_anim: RefCounted = null
var _fence_look: RefCounted = null
var _t := 0.0
var last_spec: Dictionary = {}  # tests: the last card shown
var last_line := ""            # tests: the last thing the law said to the player
var last_wait: Dictionary = {}  # tests: the last wait in the alley (from minute, minutes advanced)


static func of(lv: Node) -> ValleyLawLife:
	var _qt := ValleyLife.QB()
	var _qr: ValleyLawLife = of_q79(lv)
	ValleyLife.QE("valley_law_life.of", _qt)
	return _qr


static func of_q79(lv: Node) -> ValleyLawLife:
	var vl := ValleyLife.of(lv)
	return vl.provider("law") as ValleyLawLife if vl != null else null


func law(lv: Node) -> ValleyLaw:
	var _qt := ValleyLife.QB()
	var _qr: ValleyLaw = law_q79(lv)
	ValleyLife.QE("valley_law_life.law", _qt)
	return _qr


func law_q79(lv: Node) -> ValleyLaw:
	var lw := ValleyLaw.of(lv.get(&"session")) if lv != null else null
	if lw != null:
		lw.towns = towns_of(lv)
	return lw


## The law's eyes and hands in the country's towns.
func towns_of(lv: Node) -> ValleyLawTowns:
	var _qt := ValleyLife.QB()
	var _qr: ValleyLawTowns = towns_of_q79(lv)
	ValleyLife.QE("valley_law_life.towns_of", _qt)
	return _qr


func towns_of_q79(lv: Node) -> ValleyLawTowns:
	if _towns == null or _towns._valley() != lv:
		_towns = ValleyLawTowns.new(lv)
	return _towns


# ------------------------------------------------------------------ places

## Where the law's places stand for the player: {cell, cell_door, court, fence, drop} (Vector3, on the ground), {sid, town} in
## a town of the country. Those of the town that locked him up while he serves, else of the town he stands in, else the
## home valley's.
func places(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = places_q79(lv)
	ValleyLife.QE("valley_law_life.places", _qt)
	return _qr


func places_q79(lv: Node) -> Dictionary:
	var world: Variant = lv.get(&"world")
	if world == null or not is_instance_valid(world):
		return {}
	if _places_world != (world as Object).get_instance_id():
		_places_world = (world as Object).get_instance_id()
		_places.clear()
	var lw := law(lv)
	var slot := int(lv.get(&"local_slot"))
	var sid := 0
	if lw != null:
		sid = int(lw.sentence(slot).get("sid", 0)) if lw.serving(slot) else lw.here_sid()
	if not _places.has(sid):
		var pl := home_places(lv) if sid == 0 else towns_of(lv).places(sid)
		if pl.is_empty():
			return home_places(lv)           # a town that is not in this world (its country left out)
		_places[sid] = pl
	return _places[sid]


## The home valley's own, where its site plan and its stones have them (TownDuties.at answers from here for the home town).
func home_places(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = home_places_q79(lv)
	ValleyLife.QE("valley_law_life.home_places", _qt)
	return _qr


func home_places_q79(lv: Node) -> Dictionary:
	var world: Variant = lv.get(&"world")
	if world == null or not is_instance_valid(world):
		return {}
	var out := {}
	# The lock-up stands behind the road watch's checkpoint (its use point faces the road).
	var cp: Variant = ValleyGroundedProps.use_point_of(lv, "road_patrol")
	var gp := ValleyGroundedProps.of(lv)
	var rec: Dictionary = gp.placed.get("road_patrol", {}) if gp != null else {}
	if cp is Vector3 and not rec.is_empty():
		var at: Vector3 = rec["pos"]
		var away := Vector2(at.x - (cp as Vector3).x, at.z - (cp as Vector3).z)
		away = away.normalized() if away.length() > 0.1 else Vector2(0.0, -1.0)
		out["cell"] = _ground(lv, Vector2(at.x, at.z) + away * 4.7)
		out["cell_door"] = _ground(lv, Vector2(at.x, at.z) + away * 4.7 + Vector2(-away.y, away.x) * 3.0)
	else:
		out["cell"] = _ground(lv, Vector2(52.0, -14.0))
		out["cell_door"] = _ground(lv, Vector2(55.0, -14.0))
	var stone: Variant = ValleyWaystoneStones.stone_of(lv, "assize_exchequer_pillar")
	var sp := Vector2((stone as Vector3).x, (stone as Vector3).z) if stone is Vector3 else Vector2(4.8, -12.0)
	out["court"] = _ground(lv, sp + Vector2(-3.5, 0.0))
	# Behind the Flagon: the far side of the hall from its door.
	var door: Vector3 = (world as Object).call(&"world_pos", Vector3((world as Object).get(&"anchors").tavern_door))
	var back := TAVERN_POS - Vector2(door.x, door.z)
	back = back.normalized() if back.length() > 0.1 else Vector2(-1.0, -1.0).normalized()
	out["fence"] = _ground(lv, TAVERN_POS + back * 7.5)
	var res: Object = _residents(lv)
	var pl: Variant = res.get(&"places") if res != null else null
	if pl != null and (pl as Object).call(&"has_anchor", "well", "stand"):
		var w: Vector2 = (pl as Object).call(&"anchor", "well", "stand", 0)
		out["drop"] = _ground(lv, w)
	else:
		out["drop"] = _ground(lv, Vector2(-8.5, 6.5))
	return out


static func _ground(lv: Node, p: Vector2) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _ground_q79(lv, p)
	ValleyLife.QE("valley_law_life._ground", _qt)
	return _qr


static func _ground_q79(lv: Node, p: Vector2) -> Vector3:
	var world: Object = lv.get(&"world")
	return Vector3(p.x, float(world.get(&"landscape").call(&"ground_y_at", p.x, p.y)), p.y)


static func _residents(lv: Node) -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _residents_q79(lv)
	ValleyLife.QE("valley_law_life._residents", _qt)
	return _qr


static func _residents_q79(lv: Node) -> Object:
	var d: Variant = lv.get(&"ai_director")
	if d == null or not is_instance_valid(d):
		return null
	return d.get(&"residents")


func minute_of_day(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = minute_of_day_q79(lv)
	ValleyLife.QE("valley_law_life.minute_of_day", _qt)
	return _qr


func minute_of_day_q79(lv: Node) -> int:
	var res := _residents(lv)
	var clock: Variant = res.get(&"clock") if res != null else null
	if clock != null:
		return int((clock as Object).call(&"minute_of_day"))
	var lw := law(lv)
	return posmod(lw.now_tick(), 1440) if lw != null else 12 * 60


func fence_here(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = fence_here_q79(lv)
	ValleyLife.QE("valley_law_life.fence_here", _qt)
	return _qr


func fence_here_q79(lv: Node) -> bool:
	var m := minute_of_day(lv)
	return m >= FENCE_FROM_MIN or m < FENCE_TO_MIN


static func _flat(a: Vector3, b: Vector3) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _flat_q79(a, b)
	ValleyLife.QE("valley_law_life._flat", _qt)
	return _qr


static func _flat_q79(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# ------------------------------------------------------------------ the interact key (ValleyLife provider)

## Who serves a sentence has only the cell to turn to (ValleyLife.room_of): no stall, shop or horse market beside the pen.
func holds_player(lv: Node, _pos: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = holds_player_q79(lv, _pos)
	ValleyLife.QE("valley_law_life.holds_player", _qt)
	return _qr


func holds_player_q79(lv: Node, _pos: Vector3) -> bool:
	var lw := law(lv)
	return lw != null and lw.serving(int(lv.get(&"local_slot")))


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q79(lv, pos, _fwd)
	ValleyLife.QE("valley_law_life.interact_candidates", _qt)
	return _qr


func interact_candidates_q79(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var lw := law(lv)
	var pl := places(lv)
	if lw == null or pl.is_empty():
		return []
	var slot := int(lv.get(&"local_slot"))
	var out: Array = []
	if lw.serving(slot):
		# In the cell only the cell answers the key.
		return [{"id": "law:cell", "pos": Vector3(pl.cell.x, pos.y, pl.cell.z), "reach": CELL_REACH_M, "fixed": true, "what": "cell"}]
	if lw.owed_hours(slot) > 0 and _flat(pl.cell_door, pos) <= 6.0:       # cloud SK magic: back of his own will
		out.append({"id": "law:back", "pos": Vector3(pl.cell_door.x, pos.y, pl.cell_door.z), "reach": COURT_REACH_M, "fixed": true, "what": "back"})
	for k: String in (["court", "fence"] if int(pl.get("sid", 0)) == 0 else ["fence"]):     # elsewhere the court is a row on its house's card
		var at: Vector3 = pl[k]
		if _flat(at, pos) <= 6.0:
			out.append({"id": "law:" + k, "pos": Vector3(at.x, pos.y, at.z), "reach": COURT_REACH_M if k == "court" else FENCE_REACH_M,
				"fixed": true, "what": k})
	if String(lw.job(slot).get("stage", "")) == "carry" and _flat(pl.drop, pos) <= 6.0:
		out.append({"id": "law:drop", "pos": Vector3(pl.drop.x, pos.y, pl.drop.z), "reach": DROP_REACH_M, "fixed": true, "what": "drop"})
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q79(lv, t)
	ValleyLife.QE("valley_law_life.interact_prompt", _qt)
	return _qr


func interact_prompt_q79(lv: Node, t: Dictionary) -> String:
	match String(t.get("what", "")):
		"cell":
			return ScreenWords.raw("valley.law_life.call_the_guard_at_the_lock_up")   # lane N cards (review item 30): say what E does
		"court":
			return ScreenWords.raw("valley.law_life.go_before_the_assize")
		"back":
			return "[@interact] " + PrisonBars.word("back_prompt")
		"fence":
			return ScreenWords.raw("valley.law_life.speak_to_the_hooded_man") if fence_here(lv) else ScreenWords.raw("valley.law_life.look_down_the_alley")
		"drop":
			return ScreenWords.raw("valley.law_life.leave_the_parcel")
	return ""


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q79(lv, t)
	ValleyLife.QE("valley_law_life.use_interact_target", _qt)
	return _qr


func use_interact_target_q79(lv: Node, t: Dictionary) -> bool:
	match String(t.get("what", "")):
		"cell":
			open_cell(lv)
		"court":
			open_court(lv)
		"back":
			_present(lv, "back", PrisonBars.back_card(law(lv).owed_hours(int(lv.get(&"local_slot")))))
		"fence":
			open_fence(lv)
		"drop":
			var r := law(lv).drop_parcel(int(lv.get(&"local_slot")))
			_say(lv, String(r.get("line", "")))
		_:
			return false
	return true


# ------------------------------------------------------------------ cards

func _ensure_card(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_ensure_card_q79(lv)
	ValleyLife.QE("valley_law_life._ensure_card", _qt)


func _ensure_card_q79(lv: Node) -> void:
	var orch: Variant = lv.get(&"hud_orchestrator")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "LawCardPresenter"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
		_card.dismissed.connect(func() -> void: _card_kind = "")
	_card.bind(orch if orch != null and is_instance_valid(orch) else null, int(lv.get(&"local_slot")))


func _present(lv: Node, kind: String, spec: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _present_q79(lv, kind, spec)
	ValleyLife.QE("valley_law_life._present", _qt)
	return _qr


func _present_q79(lv: Node, kind: String, spec: Dictionary) -> Dictionary:
	_card_kind = kind
	last_spec = spec
	_ensure_card(lv)
	spec["show_hints"] = true
	if not spec.has("realm_material"):
		spec["realm_material"] = "forge_iron"
	return _card.present(spec)


func close_card() -> void:
	var _qt := ValleyLife.QB()
	close_card_q79()
	ValleyLife.QE("valley_law_life.close_card", _qt)


func close_card_q79() -> void:
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_card_kind = ""


func card_kind() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = card_kind_q79()
	ValleyLife.QE("valley_law_life.card_kind", _qt)
	return _qr


func card_kind_q79() -> String:
	return _card_kind if _card != null and is_instance_valid(_card) and _card.is_open() else ""


func _say(lv: Node, line: String) -> void:
	var _qt := ValleyLife.QB()
	_say_q79(lv, line)
	ValleyLife.QE("valley_law_life._say", _qt)


func _say_q79(lv: Node, line: String) -> void:
	if line == "":
		return
	last_line = line
	var hud: Variant = lv.get(&"hud")
	if hud != null and is_instance_valid(hud) and hud.has_method(&"show_toast"):
		hud.call(&"show_toast", line)


static func _hours(m: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _hours_q79(m)
	ValleyLife.QE("valley_law_life._hours", _qt)
	return _qr


static func _hours_q79(m: int) -> String:
	var h := int(ceil(float(m) / 60.0))
	return VoiceWords.count(h, "hour")


func open_cell(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_cell_q79(lv)
	ValleyLife.QE("valley_law_life.open_cell", _qt)
	return _qr


func open_cell_q79(lv: Node) -> Dictionary:
	var lw := law(lv)
	var slot := int(lv.get(&"local_slot"))
	var left := lw.minutes_left(slot)
	var sn := lw.sentence(slot)
	var held: Dictionary = sn.get("held_inv", {})
	var held_n := lw.held_count(slot)
	for g: Variant in held.keys():
		held_n += int(held[g])
	var pl := places(lv)
	var town := int(pl.get("sid", 0)) != 0
	var why := String(sn.get("reason", ScreenWords.w("valley.law_life.locked_up")))
	var spec := {"title": ScreenWords.w("valley.law_life.the_lock_up"), "subtitle": "%s, %s" % [pl.cell_house, pl.town] if town else ScreenWords.w("valley.law_life.the_road_watchs_checkpoint"),
		"body": ScreenWords.w("valley.law_life.stout_posts_and_a_barred_gate_wall" if town else "valley.law_life.stout_posts_and_a_barred_gate_a", {"reason": why}),
		"facts": [{"k": ScreenWords.w("valley.law_life.time_left"), "v": _hours(left)}, {"k": ScreenWords.w("valley.law_life.held_by_the_watch"), "v": ScreenWords.w("valley.law_life.from_your_pack", {"count": VoiceWords.count(held_n, "thing")})}],
		"choices": [
			{"id": "wait_hour", "text": ScreenWords.w("valley.law_life.wait_an_hour"), "enabled": left > 0, "hint": ScreenWords.w("valley.law_life.the_day_goes_on_outside_the")},
			{"id": "wait_out", "text": ScreenWords.w("valley.law_life.sit_out_the_rest", {"hours": _hours(left)}), "enabled": left > 0, "hint": ScreenWords.w("valley.law_life.sleep_on_the_straw_until_the")},
		]}
	PrisonBars.on_cell_card(lv, slot, spec)           # cloud SK magic: a prisoner who knows rot
	PlotLife.on_cell_card(lv, slot, spec)             # cloud U plot: a plotter's sentence and its ways out
	var ew := EarthWays.of(lv)   # lane DG ways: the hole under the straw
	if ew != null:
		ew.cell.dress(lv, spec)
	return _present(lv, "cell", spec)


func open_court(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_court_q79(lv)
	ValleyLife.QE("valley_law_life.open_court", _qt)
	return _qr


func open_court_q79(lv: Node) -> Dictionary:
	var lw := law(lv)
	var slot := int(lv.get(&"local_slot"))
	lw.sync_warrant(slot)
	lw.charge_known(slot)            # the clerk's sheet is whole before you plead: you confess to what you read here
	var charges := lw.charges_here(slot)
	var judge := lw.magistrate()
	var facts: Array = [{"k": ScreenWords.w("valley.law_life.bounty_on_you"), "v": VoiceWords.money(lw.bounty(slot))}]
	var pl := places(lv)
	var body := ScreenWords.w("valley.law_life.the_assize_sits_under_the", {"judge": String(judge.name)}) if int(pl.get("sid", 0)) == 0 \
		else ScreenWords.w("valley.law_life.the_court_of_sits_at", {"town": pl.town, "house": pl.court_house, "judge": String(judge.name)})
	var choices: Array = []
	# What is posted on your name (a bailiff's fine, a loan in default: ValleySurfaces' fines, mirrored into the one
	# wanted record) is paid here too (QA round 2: a default nobody collected).
	var posted := lw.posted_fines(slot)
	if posted > 0:
		facts.append({"k": ScreenWords.w("valley.law_life.posted_on_your_name"), "v": "%d %s" % [posted, ValleyLaw.COIN_WORD]})
		choices.append({"id": "pay_posted", "text": ScreenWords.w("valley.law_life.pay_what_is_posted_on_your_name", {"posted": int(posted), "coin_word": ValleyLaw.COIN_WORD}),
			"enabled": lw.purse(slot) >= posted, "hint": ScreenWords.w("valley.law_life.the_clerk_takes_it_and_strikes")})
	if charges.is_empty():
		body += ScreenWords.w("valley.law_life.the_clerk_finds_no_charge")
	else:
		var wit := lw.court_witnesses(slot)
		var saw := wit.filter(func(w: Dictionary) -> bool: return int(w.hops) == 0).size()
		var kinds: Array = charges.map(func(c: Dictionary) -> String: return lw.charge_line(c))
		facts.append({"k": ScreenWords.w("valley.law_life.charges"), "v": ", ".join(kinds)})
		facts.append({"k": ScreenWords.w("valley.law_life.witnesses"), "v": ScreenWords.w("valley.law_life.saw_it_heard_it_said", {"saw": int(saw), "wit": int(wit.size() - saw)})})
		var quiet := lw.silent_witnesses(slot)
		if quiet > 0:
			facts.append({"k": ScreenWords.w("valley.law_life.will_not_speak"), "v": ScreenWords.wp("valley.law_life.who_know", quiet, {"others": VoiceWords.count(quiet, "other")})})
		choices += [
			{"id": "plead_guilty", "text": ScreenWords.w("valley.law_life.plead_guilty"), "enabled": true, "hint": ScreenWords.w("valley.law_life.the_court_is_gentler_with_the")},
			{"id": "plead_not_guilty", "text": ScreenWords.w("valley.law_life.plead_not_guilty"), "enabled": true, "hint": ScreenWords.w("valley.law_life.the_witnesses_are_heard_if_they")},
		]
		choices.append_array(ValleyHuntingLaw.of(lv).court_rows(lv, slot))   # cloud WE: the village was hungry
	choices.append_array(ValleyNightLife.of(lv).court_choices(lv))      # somebody he saw in the night (cloud X night)
	MagicLaw.on_court_card(lv, slot, facts, choices)   # cloud SK magic: the casting licence
	return _present(lv, "court", {"title": ScreenWords.w("valley.law_life.the_assize"), "subtitle": ScreenWords.w("valley.law_life.s_court", {"session": lw.here_name()}), "body": body, "facts": facts,
		"choices": choices, "realm_material": "manuscript"})


## Play review item 28: what the court decided is said on the court's own card (its notice), where the player is
## looking when they plead, not only in a toast that a crowd's shouts can bury. One button puts the card away.
func open_verdict(lv: Node, title: String, line: String, jailed: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_verdict_q79(lv, title, line, jailed)
	ValleyLife.QE("valley_law_life.open_verdict", _qt)
	return _qr


func open_verdict_q79(lv: Node, title: String, line: String, jailed: bool) -> Dictionary:
	if line == "":
		return {}
	var lw := law(lv)
	var slot := int(lv.get(&"local_slot"))
	return _present(lv, "verdict", {"title": ScreenWords.w("valley.law_life.the_assize"), "subtitle": ScreenWords.w("valley.law_life.s_court", {"session": lw.here_name()}),
		"body": ScreenWords.w("valley.law_life.puts_down_the_pen", {"lw": String(lw.magistrate().name)}),
		"notice": {"title": title, "text": line},
		"facts": [{"k": ScreenWords.w("valley.law_life.bounty_on_you"), "v": "%d %s" % [lw.bounty(slot), ValleyLaw.COIN_WORD]},
			{"k": ScreenWords.w("valley.road_encounters.your_purse"), "v": "%d %s" % [lw.purse(slot), ValleyLaw.COIN_WORD]}],
		"choices": [{"id": "leave", "text": ScreenWords.w("valley.law_life.go_with_the_guard") if jailed else ScreenWords.w("valley.law_life.leave_the_court"), "enabled": true,
			"hint": ScreenWords.w("valley.law_life.the_cells_gate_shuts_behind_you") if jailed else ScreenWords.w("valley.law_life.the_assize_turns_to_its_next")}],
		"realm_material": "manuscript"})


func open_fence(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_fence_q79(lv)
	ValleyLife.QE("valley_law_life.open_fence", _qt)
	return _qr


func open_fence_q79(lv: Node) -> Dictionary:
	var lw := law(lv)
	var slot := int(lv.get(&"local_slot"))
	var house := String(places(lv).get("fence_house", ""))
	if not fence_here(lv):
		var ch: Array = [{"id": "wait_dark", "text": ScreenWords.w("valley.law_life.wait_in_the_alley_until_dark"), "enabled": true, "hint": ScreenWords.w("valley.law_life.the_hours_pass_in_the_shadow_of")}]
		ch.append_array(_disguise_rows(lw, slot))
		return _present(lv, "alley", {"title": ScreenWords.w("valley.law_life.behind_the_flagon") if house == "" else ScreenWords.w("valley.law_life.behind_the_house", {"house": house}), "subtitle": ScreenWords.w("valley.law_life.a_back_alley"),
			"body": ScreenWords.w("valley.law_life.barrels_a_rain_butt_and_a_shut"),
			"choices": ch})
	var goods := lw.stolen_goods(slot)
	var owned := bool(lw.slot_state(slot).get("disguise_owned", false))
	var job := lw.job(slot)
	var choices: Array = [
		{"id": "fence_sell", "text": ScreenWords.w("valley.law_life.sell_him_your_stolen_goods", {"goods": goods.size()}), "enabled": not goods.is_empty(),
			"hint": (ScreenWords.w("valley.law_life.he_offers_for_the_lot", {"money": VoiceWords.money(lw.fence_quote(slot))})) if not goods.is_empty() else ScreenWords.w("valley.law_life.you_carry_nothing_he_would_want")},
	]
	# Laundering (LIFE_GAPS 6): the model was whole and his card had no row for it.
	var lj := lw.launder_jobs(slot)
	if int(lj.ready) > 0:
		choices.append({"id": "launder_collect", "text": ScreenWords.w("valley.law_life.take_back_what_he_has_cleaned", {"lj": int(lj.ready)}), "enabled": true,
			"hint": ScreenWords.w("valley.law_life.no_mark_on_it_now_an_honest")})
	var lq := lw.launder_quote(slot)
	if not lq.is_empty():
		var can := lw.purse(slot) >= int(lq.fee)
		choices.append({"id": "launder", "text": ScreenWords.w("valley.law_life.have_him_take_the_mark_off_one", {"money": VoiceWords.money(int(lq.fee))}), "enabled": can,
			"hint": (ScreenWords.w("valley.law_life.he_needs_then_an_honest_stall", {"hours": _hours(int(lq.minutes))})) if can else ScreenWords.w("valley.law_life.you_have", {"money": VoiceWords.money(lw.purse(slot))})})
	choices.append_array(ValleyHorseDealings.of(lv).fence_rows(lv, slot))   # cloud WE: a horse that is not his
	choices.append_array(ValleyHuntingLaw.of(lv).quiet_rows(lv, slot))      # cloud WE: game nobody asks about
	if not owned:
		choices.append({"id": "buy_disguise", "text": ScreenWords.w("valley.law_life.buy_a_hood_and_coat", {"money": VoiceWords.money(ValleyLaw.DISGUISE_PRICE_CP)}), "enabled": true,
			"hint": ScreenWords.w("valley.law_life.in_it_nobody_farther_than_an")})
	else:
		choices.append_array(_disguise_rows(lw, slot))
	var pk := ValleyThiefLife.pick_offer(lv, slot)      # cloud X stealth: picks for the locks of others
	if not pk.is_empty():
		choices.append(pk)
	if job.is_empty():
		choices.append({"id": "take_job", "text": ScreenWords.w("valley.law_life.ask_for_work"), "enabled": true, "hint": ScreenWords.w("valley.law_life.the_nightmarket_cutpurses_pay")})
	elif String(job.get("stage", "")) == "delivered":
		choices.append({"id": "collect_job", "text": ScreenWords.w("valley.law_life.tell_him_the_parcel_is_at_the"), "enabled": true, "hint": ScreenWords.w("valley.law_life.waiting", {"money": VoiceWords.money(int(job.reward))})})
	var h := lw.heat()
	return _present(lv, "fence", {"title": ScreenWords.w("valley.law_life.the_hooded_man"), "subtitle": ScreenWords.w("valley.law_life.behind_the_sunken_flagon") if house == "" else ScreenWords.w("valley.law_life.behind_the_house", {"house": house}),
		"body": ScreenWords.w("valley.law_life.a_man_in_a_dark_hood_leans_by"),
		"facts": [{"k": ScreenWords.w("valley.road_encounters.your_purse"), "v": VoiceWords.money(lw.purse(slot))},
			{"k": ScreenWords.w("valley.law_life.watch_on_the_street"), "v": "quiet" if h < 0.4 else ("wary" if h < 0.7 else "everywhere")}]
			+ ([{"k": ScreenWords.w("valley.law_life.on_his_bench"), "v": ScreenWords.w("valley.law_life.of_yours", {"count": VoiceWords.count(int(lj.working), "ware")})}] if int(lj.working) > 0 else []),
		"choices": choices})


## The alley is where a bought disguise goes on and comes off, by day or night.
static func _disguise_rows(lw: ValleyLaw, slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _disguise_rows_q79(lw, slot)
	ValleyLife.QE("valley_law_life._disguise_rows", _qt)
	return _qr


static func _disguise_rows_q79(lw: ValleyLaw, slot: int) -> Array:
	if not bool(lw.slot_state(slot).get("disguise_owned", false)):
		return []
	if lw.disguised(slot):
		return [{"id": "take_off", "text": ScreenWords.w("valley.law_life.take_off_the_hood_and_coat"), "enabled": true, "hint": ScreenWords.w("valley.law_life.your_own_face_again")}]
	return [{"id": "put_on", "text": ScreenWords.w("valley.law_life.put_on_your_hood_and_coat"), "enabled": true, "hint": ScreenWords.w("valley.law_life.a_face_in_a_crowd_only_someone")}]


func _on_choice(id: String, lv_ref: WeakRef) -> void:
	var _qt := ValleyLife.QB()
	_on_choice_q79(id, lv_ref)
	ValleyLife.QE("valley_law_life._on_choice", _qt)


func _on_choice_q79(id: String, lv_ref: WeakRef) -> void:
	var lv: Node = lv_ref.get_ref() as Node
	if lv == null or not is_instance_valid(lv):
		return
	var lw := law(lv)
	var slot := int(lv.get(&"local_slot"))
	var kind := _card_kind
	close_card()
	match kind:
		"back":
			if bool(lw.give_up(slot).get("ok", false)):
				_place_in_cell(lv)
		"cell":
			if id.begins_with(PlotLife.CELL_PREFIX):
				PlotLife.of(lv).cell_answer(lv, slot, id)
				return
			if id == PrisonBars.CHOICE:
				var pb := PrisonBars.lay(lv, slot)
				_say(lv, String(pb.line))
				if bool(pb.out):
					_leave_by_bars(lv)
				elif lw.serving(slot) and lw.minutes_left(slot) > 0:
					open_cell(lv)
				return
			var ew := EarthWays.of(lv)   # lane DG ways: the hole under the straw
			if ew != null and ew.cell.choose(lv, id):
				return
			var lm := lw.minutes_left(slot)
			pass_hours(lv, 60 if id == "wait_hour" else int(ceil(float(lm) / 60.0)) * 60, func() -> void:
				if id == "wait_hour" and lw.serving(slot) and lw.minutes_left(slot) > 0:
					_say(lv, ScreenWords.w("valley.law_life.an_hour_passes_left", {"hours": _hours(lw.minutes_left(slot))}))
				_check_release(lv, id == "wait_out"))      # sat out: the sentence is over (no stale "hours left")
		"court":
			if id == "buy_licence":        # cloud SK magic
				_say(lv, String(MagicLaw.buy_licence(lv, slot)["line"]))
				return
			if id == "pay_posted":
				var pl := String(lw.pay_posted(slot).get("line", ""))
				_say(lv, pl)
				open_verdict(lv, ScreenWords.w("valley.law_life.the_clerks_roll"), pl, false)
				return
			if id == "report_night":
				open_verdict(lv, ScreenWords.w("valley.law_life.the_clerks_roll"), ValleyNightLife.of(lv).report_at_court(lv), false)
				return
			if id == "plead_hunger":
				var hl := ValleyHuntingLaw.of(lv).plead_hunger(lv, slot)      # cloud WE
				_say(lv, hl)
				open_verdict(lv, ScreenWords.w("valley.law_life.the_verdict"), hl, false)
				return
			var r := lw.stand_trial(slot, id == "plead_guilty")
			_say(lv, String(r.get("line", "")))
			var held := bool(r.get("ok", false)) and lw.serving(slot)
			var jailed := held and (String(r.get("verdict", "")) != "stocks_pillory" or int(lw.sentence(slot).get("hours", 0)) > ValleyLaw.STOCKS_H)
			if jailed:
				_place_in_cell(lv)
			elif held:
				# The stocks stand by the court: the hours pass here and now, and you walk away from them.
				pass_hours(lv, lw.minutes_left(slot), func() -> void:
					lw.release(slot, true)
					open_verdict(lv, ScreenWords.w("valley.law_life.the_verdict"), String(r.get("line", "")), false))
				return
			open_verdict(lv, ScreenWords.w("valley.law_life.the_verdict"), String(r.get("line", "")), jailed)
		"verdict":
			pass                                        # read: the card is put away
		"alley", "fence":
			if id == "wait_dark":
				var m := minute_of_day(lv)
				var t0 := lw.now_tick()
				pass_hours(lv, posmod(FENCE_FROM_MIN + 15 - m, 1440), func() -> void:
					last_wait = {"from_min": m, "advanced": lw.now_tick() - t0, "chronicle_min": posmod(lw.now_tick(), 1440)}
					_say(lv, ScreenWords.w("valley.law_life.dusk_settles_over_the_alley_a")))
				return
			var r2: Dictionary = {}
			match id:
				"fence_sell":
					r2 = lw.fence_sell(slot)
				"launder":
					r2 = _launder(lw, slot)
				"launder_collect":
					var back := int(lw.launder_collect(slot).get("back", 0))
					r2 = {"line": ScreenWords.w("valley.law_life.he_hands_over_wrapped_in", {"count": VoiceWords.count(back, "ware")})}
				"buy_disguise":
					r2 = lw.buy_disguise(slot)
				"put_on":
					r2 = lw.put_on_disguise(slot)
				"take_off":
					r2 = lw.take_off_disguise(slot)
				"buy_picks":
					r2 = ValleyThiefLife.buy_picks(lv, slot)
				"take_job":
					r2 = lw.take_job(slot)
				"collect_job":
					r2 = lw.collect_job(slot)
				"we_game":
					r2 = ValleyHuntingLaw.of(lv).sell_quietly(lv, slot)
				_:
					if id.begins_with("horse_sell:"):
						r2 = ValleyHorseDealings.of(lv).fence_sell(lv, slot, id.trim_prefix("horse_sell:"))
			_say(lv, String(r2.get("line", "")))


func _launder(lw: ValleyLaw, slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _launder_q79(lw, slot)
	ValleyLife.QE("valley_law_life._launder", _qt)
	return _qr


func _launder_q79(lw: ValleyLaw, slot: int) -> Dictionary:
	var q := lw.launder_quote(slot)
	var r := lw.launder_start(slot)
	if bool(r.get("ok", false)):
		return {"ok": true, "line": ScreenWords.w("valley.law_life.you_pay_give_me_bring_nobody", {"fee_cp": VoiceWords.money(int(r.get("fee_cp", 0))), "minutes": _hours(int(q.get("minutes", 60)))})}
	if String(r.get("error", "")) == "fence_lockdown_high_heat":
		return {"ok": false, "line": ScreenWords.w("valley.law_life.too_many_eyes_on_us_this_week")}
	return {"ok": false, "line": ScreenWords.w("valley.law_life.not_tonight")}


## `pass_minutes`, then `then`: at once, or, where long hours pass behind the loading card (ValleyOrientation.pass_then),
## when they have passed.
static func pass_hours(lv: Node, minutes: int, then: Callable, title := ValleyOrientation.WAIT_TITLE, line := ValleyOrientation.WAIT_LINE) -> void:
	var _qt := ValleyLife.QB()
	pass_hours_q79(lv, minutes, then, title, line)
	ValleyLife.QE("valley_law_life.pass_hours", _qt)


static func pass_hours_q79(lv: Node, minutes: int, then: Callable, title := ValleyOrientation.WAIT_TITLE, line := ValleyOrientation.WAIT_LINE) -> void:
	if not ValleyOrientation.behind_card(lv):
		pass_minutes(lv, minutes)
		then.call()
		return
	ValleyOrientation.pass_then(lv, minutes, title, line, func() -> void:
		var d: Variant = (lv.get(&"session") as Object).get(&"deeds")
		if d != null:
			(d as Object).call(&"sync")
		then.call())


## Lets the game clock run `minutes` on by the one way time is passed on purpose (ValleyOrientation.pass_minutes). It
## had a copy of its own that counted from the Chronicle's tick: the sky's lead over it (up to an hour) was lost at every
## wait, and after a few the watch and the town stood hours apart. Returns the minutes the Chronicle moved.
static func pass_minutes(lv: Node, minutes: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = pass_minutes_q79(lv, minutes)
	ValleyLife.QE("valley_law_life.pass_minutes", _qt)
	return _qr


static func pass_minutes_q79(lv: Node, minutes: int) -> int:
	var s: Object = lv.get(&"session")
	if s == null or minutes <= 0:
		return 0
	var r := ValleyOrientation.pass_minutes(lv, minutes)
	var d: Variant = s.get(&"deeds")
	if d != null:
		(d as Object).call(&"sync")
	return int(r.get("to_tick", 0)) - int(r.get("from_tick", 0))


# ------------------------------------------------------------------ the cell, every frame

func _place_in_cell(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_place_in_cell_q79(lv)
	ValleyLife.QE("valley_law_life._place_in_cell", _qt)


func _place_in_cell_q79(lv: Node) -> void:
	var pl := places(lv)
	var a: Variant = lv.get(&"player_actor")
	var world: Variant = lv.get(&"world")
	if pl.is_empty() or not (a is Node3D) or world == null:
		return
	(world as Object).call(&"teleport_player", a, (pl.cell as Vector3) + Vector3(0.0, 0.1, 0.0))
	(a as Object).set(&"velocity", Vector3.ZERO)


## Out through the gap: beside the gate, on the ground a freed man is set down on.
func _leave_by_bars(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_leave_by_bars_q79(lv)
	ValleyLife.QE("valley_law_life._leave_by_bars", _qt)


func _leave_by_bars_q79(lv: Node) -> void:
	var pl := places(lv)
	var a: Variant = lv.get(&"player_actor")
	if a is Node3D and not pl.is_empty():
		(lv.get(&"world") as Object).call(&"teleport_player", a, (pl.cell_door as Vector3) + Vector3(0.0, 0.1, 0.0))
		(a as Object).set(&"velocity", Vector3.ZERO)


func _check_release(lv: Node, force := false) -> void:
	var _qt := ValleyLife.QB()
	_check_release_q79(lv, force)
	ValleyLife.QE("valley_law_life._check_release", _qt)


func _check_release_q79(lv: Node, force := false) -> void:
	var lw := law(lv)
	var slot := int(lv.get(&"local_slot"))
	var r := lw.release(slot, force)
	if r.is_empty():
		return
	var pl := places(lv)
	var a: Variant = lv.get(&"player_actor")
	if a is Node3D and not pl.is_empty():
		(lv.get(&"world") as Object).call(&"teleport_player", a, (pl.cell_door as Vector3) + Vector3(0.0, 0.1, 0.0))
	var n := int(r.get("items_back", 0))
	for g: Variant in (r.get("held_inv", {}) as Dictionary).keys():
		n += int(r.held_inv[g])
	if n == 0:
		_say(lv, ScreenWords.w("valley.law_life.the_guard_unlocks_the_gate_time") if int(r.get("items_kept", 0)) == 0
			else ScreenWords.w("valley.law_life.the_guard_unlocks_the_gate_time_2"))
	else:
		_say(lv, ScreenWords.w("valley.law_life.the_guard_unlocks_the_gate_time_3", {"count": VoiceWords.count(n, "thing")}))


func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q79(lv, dt)
	ValleyLife.QE("valley_law_life.on_valley_tick", _qt)


func on_valley_tick_q79(lv: Node, dt: float) -> void:
	var lw := law(lv)
	if lw == null:
		return
	var slot := int(lv.get(&"local_slot"))
	_t += dt
	lw.raise_hue(slot)
	if lv.has_method(&"set_hands_stowed"):
		lv.call(&"set_hands_stowed", &"lockup", lw.serving(slot))   # lane N cards (review item 29): no sword in the cell
	if lw.serving(slot):
		var a: Variant = lv.get(&"player_actor")
		var pl := places(lv)
		if a is Node3D and not pl.is_empty() and _flat((a as Node3D).global_position, pl.cell) > CELL_R:
			_place_in_cell(lv)     # the gate is locked (the ways out before the time: rot on the bars, PrisonBars; under them, EarthWaysCell)
		if lw.minutes_left(slot) <= 0:
			_check_release(lv)
	_draw(lv, dt)
	_acc += dt
	if _acc < TICK_S:
		return
	_acc = 0.0
	if lw.blaze_burning(slot):
		var pr: Object = lv.call(&"_deeds_presenter") if lv.has_method(&"_deeds_presenter") else null
		var body: Variant = lv.get(&"player_actor")
		if pr != null and body is Node3D:
			var saw := lw.watch_blaze(slot, TICK_S, (body as Node3D).global_position, pr.call(&"observers", true), Callable(pr, &"_los"))
			if not saw.is_empty():
				_say(lv, ScreenWords.w("valley.law_life.sees_you_by_the_light_of_the", {"lw": String(lw.store().call(&"first_name", int(saw[0])))}))
	lw.decay(slot)                 # first: a crime that comes out after days away does not wear off for the days before it did
	lw.charge_known_live(slot)
	lw.carry_warrant(slot)
	lw.sync_warrant(slot)


# ------------------------------------------------------------------ bodies (with a display only)

func _draw(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_draw_q79(lv, dt)
	ValleyLife.QE("valley_law_life._draw", _qt)


func _draw_q79(lv: Node, dt: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var pl := places(lv)
	if pl.is_empty():
		return
	if _props != null and is_instance_valid(_props) and _props_sid != int(pl.get("sid", 0)):
		_props.queue_free()                                    # another town: its own pen and its own alley
		_props = null
		_fence_rig = null
	if _props == null or not is_instance_valid(_props):
		_props_sid = int(pl.get("sid", 0))
		_props = Node3D.new()
		_props.name = "ValleyLawProps"
		lv.add_child(_props)
		_props.add_child(_pen(pl.cell as Vector3, pl.cell_door as Vector3))
		if StandIns.shown() and _props_sid == 0:                                   # the clerk of the assize waits by the stone
			var clerk := StandIns.make(lv, "AssizeClerk")
			clerk.person("clerk", {"role": &"official", "wealth": &"wealthy", "sex": &"m"}, pl.court as Vector3, StandIns.yaw_to(pl.court, Vector3((pl.court as Vector3).x, 0.0, 0.0)), &"idle_look", &"ledger")
	PrisonBars.draw_marks(lv, _props, places(lv))         # cloud SK magic: the bars that rot has eaten lie before the gate
	var here := fence_here(lv)
	if here and (_fence_rig == null or not is_instance_valid(_fence_rig)):
		_build_fence(lv)
	if _fence_rig != null and is_instance_valid(_fence_rig):
		_fence_rig.visible = here
		if here and _fence_anim != null:
			var pose: Dictionary = _fence_anim.call(&"evaluate", dt)
			ResidentPoses.apply(pose, &"idle_look", _t, float(_fence_rig.get(&"leg_drop_m")))
			_fence_rig.call(&"set_pose", pose)


## The lock-up: a barred timber cage (tools/ai_props/aip_places.py), its gate toward `door`.
static func _pen(at: Vector3, door: Vector3) -> Node3D:
	var _qt := ValleyLife.QB()
	var _qr: Node3D = _pen_q79(at, door)
	ValleyLife.QE("valley_law_life._pen", _qt)
	return _qr


static func _pen_q79(at: Vector3, door: Vector3) -> Node3D:
	var mi := AiVoxelModels.make("lockup", true)
	if mi == null:
		return Node3D.new()
	mi.name = "LockUp"
	mi.position = at
	mi.rotation.y = atan2(door.x - at.x, door.z - at.z)
	PropSolids.on(mi, "lockup")
	return mi


func _build_fence(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_build_fence_q79(lv)
	ValleyLife.QE("valley_law_life._build_fence", _qt)


func _build_fence_q79(lv: Node) -> void:
	var d: Variant = lv.get(&"ai_director")
	var rigs: Variant = d.get(&"rigs") if d != null and is_instance_valid(d) else null
	if not (rigs is CrowdRigFactory):
		return
	var rf := rigs as CrowdRigFactory
	var s: Object = lv.get(&"session")
	var ws := int(s.get(&"world_seed")) if s != null else 1
	var look := {person_seed = ws * 4099 + 77, lineage_seed = 78, culture = &"hearthfolk", role = &"commoner", wealth = &"poor",
		sex = &"m", age_band = &"adult"}
	if not rf.is_requested("law:fence"):
		rf.request("law:fence", look, {culture = &"hearthfolk", wealth = &"poor", variety = 1.0, gore = "off"})
	var got := rf.take("law:fence", RigBake.material(), null)
	if got.is_empty():
		return
	var rig := got["rig"] as CrowdRig
	if rig == null:
		return
	rig.name = "LawFence"
	_props.add_child(rig)
	var pl := places(lv)
	rig.position = pl.fence
	var door: Vector3 = pl.drop if _props_sid != 0 else (lv.get(&"world") as Object).call(&"world_pos", Vector3((lv.get(&"world") as Object).get(&"anchors").tavern_door))
	rig.rotation.y = atan2(door.x - (pl.fence as Vector3).x, door.z - (pl.fence as Vector3).z)
	rig.hold(&"weapon_r", AiProps.make_prop(&"lantern"))
	_fence_rig = rig
	_fence_look = got.get("look")
	var style := ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	var anim := RigAnimator.new(style).fit(rig)
	anim.on_floor = true
	_fence_anim = anim
