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
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd of:48")
	return vl.provider("law") as ValleyLawLife if vl != null else null


func law(lv: Node) -> ValleyLaw:
	var zzt := Time.get_ticks_usec()
	var lw := ValleyLaw.of(lv.get(&"session")) if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd law:53")
	if lw != null:
		lw.towns = towns_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd law:55")
	return lw


## The law's eyes and hands in the country's towns.
func towns_of(lv: Node) -> ValleyLawTowns:
	var zzt := Time.get_ticks_usec()
	if _towns == null or _towns._valley() != lv:
		_towns = ValleyLawTowns.new(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd towns_of:62")
	return _towns


# ------------------------------------------------------------------ places

## Where the law's places stand for the player: {cell, cell_door, court, fence, drop} (Vector3, on the ground), {sid, town} in
## a town of the country. Those of the town that locked him up while he serves, else of the town he stands in, else the
## home valley's.
func places(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var world: Variant = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd places:72")
	if world == null or not is_instance_valid(world):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd places:74")
	if _places_world != (world as Object).get_instance_id():
		_places_world = (world as Object).get_instance_id()
		_places.clear()
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd places:77")
	var lw := law(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd places:78")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd places:79")
	var sid := 0
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd places:80")
	if lw != null:
		sid = int(lw.sentence(slot).get("sid", 0)) if lw.serving(slot) else lw.here_sid()
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd places:82")
	if not _places.has(sid):
		var pl := home_places(lv) if sid == 0 else towns_of(lv).places(sid)
		if pl.is_empty():
			return home_places(lv)           # a town that is not in this world (its country left out)
		_places[sid] = pl
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd places:87")
	return _places[sid]


## The home valley's own, where its site plan and its stones have them (TownDuties.at answers from here for the home town).
func home_places(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var world: Variant = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd home_places:93")
	if world == null or not is_instance_valid(world):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd home_places:95")
	var out := {}
	# The lock-up stands behind the road watch's checkpoint (its use point faces the road).
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd home_places:97")
	var cp: Variant = ValleyGroundedProps.use_point_of(lv, "road_patrol")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd home_places:98")
	var gp := ValleyGroundedProps.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd home_places:99")
	var rec: Dictionary = gp.placed.get("road_patrol", {}) if gp != null else {}
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd home_places:100")
	if cp is Vector3 and not rec.is_empty():
		var at: Vector3 = rec["pos"]
		var away := Vector2(at.x - (cp as Vector3).x, at.z - (cp as Vector3).z)
		away = away.normalized() if away.length() > 0.1 else Vector2(0.0, -1.0)
		out["cell"] = _ground(lv, Vector2(at.x, at.z) + away * 4.7)
		out["cell_door"] = _ground(lv, Vector2(at.x, at.z) + away * 4.7 + Vector2(-away.y, away.x) * 3.0)
	else:
		out["cell"] = _ground(lv, Vector2(52.0, -14.0))
		out["cell_door"] = _ground(lv, Vector2(55.0, -14.0))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd home_places:109")
	var stone: Variant = ValleyWaystoneStones.stone_of(lv, "assize_exchequer_pillar")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd home_places:110")
	var sp := Vector2((stone as Vector3).x, (stone as Vector3).z) if stone is Vector3 else Vector2(4.8, -12.0)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd home_places:111")
	out["court"] = _ground(lv, sp + Vector2(-3.5, 0.0))
	# Behind the Flagon: the far side of the hall from its door.
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd home_places:113")
	var door: Vector3 = (world as Object).call(&"world_pos", Vector3((world as Object).get(&"anchors").tavern_door))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd home_places:114")
	var back := TAVERN_POS - Vector2(door.x, door.z)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd home_places:115")
	back = back.normalized() if back.length() > 0.1 else Vector2(-1.0, -1.0).normalized()
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd home_places:116")
	out["fence"] = _ground(lv, TAVERN_POS + back * 7.5)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd home_places:117")
	var res: Object = _residents(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd home_places:118")
	var pl: Variant = res.get(&"places") if res != null else null
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd home_places:119")
	if pl != null and (pl as Object).call(&"has_anchor", "well", "stand"):
		var w: Vector2 = (pl as Object).call(&"anchor", "well", "stand", 0)
		out["drop"] = _ground(lv, w)
	else:
		out["drop"] = _ground(lv, Vector2(-8.5, 6.5))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd home_places:124")
	return out


static func _ground(lv: Node, p: Vector2) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var world: Object = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _ground:129")
	return Vector3(p.x, float(world.get(&"landscape").call(&"ground_y_at", p.x, p.y)), p.y)


static func _residents(lv: Node) -> Object:
	var zzt := Time.get_ticks_usec()
	var d: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _residents:134")
	if d == null or not is_instance_valid(d):
		return null
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _residents:136")
	return d.get(&"residents")


func minute_of_day(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var res := _residents(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd minute_of_day:141")
	var clock: Variant = res.get(&"clock") if res != null else null
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd minute_of_day:142")
	if clock != null:
		return int((clock as Object).call(&"minute_of_day"))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd minute_of_day:144")
	var lw := law(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd minute_of_day:145")
	return posmod(lw.now_tick(), 1440) if lw != null else 12 * 60


func fence_here(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var m := minute_of_day(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd fence_here:150")
	return m >= FENCE_FROM_MIN or m < FENCE_TO_MIN


static func _flat(a: Vector3, b: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	return Vector2(a.x - b.x, a.z - b.z).length()


# ------------------------------------------------------------------ the interact key (ValleyLife provider)

## Who serves a sentence has only the cell to turn to (ValleyLife.room_of): no stall, shop or horse market beside the pen.
func holds_player(lv: Node, _pos: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	var lw := law(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd holds_player:162")
	return lw != null and lw.serving(int(lv.get(&"local_slot")))


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var lw := law(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd interact_candidates:167")
	var pl := places(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd interact_candidates:168")
	if lw == null or pl.is_empty():
		return []
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd interact_candidates:170")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd interact_candidates:171")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd interact_candidates:172")
	if lw.serving(slot):
		# In the cell only the cell answers the key.
		return [{"id": "law:cell", "pos": Vector3(pl.cell.x, pos.y, pl.cell.z), "reach": CELL_REACH_M, "fixed": true, "what": "cell"}]
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd interact_candidates:175")
	if lw.owed_hours(slot) > 0 and _flat(pl.cell_door, pos) <= 6.0:       # cloud SK magic: back of his own will
		out.append({"id": "law:back", "pos": Vector3(pl.cell_door.x, pos.y, pl.cell_door.z), "reach": COURT_REACH_M, "fixed": true, "what": "back"})
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd interact_candidates:177")
	for k: String in (["court", "fence"] if int(pl.get("sid", 0)) == 0 else ["fence"]):     # elsewhere the court is a row on its house's card
		var at: Vector3 = pl[k]
		if _flat(at, pos) <= 6.0:
			out.append({"id": "law:" + k, "pos": Vector3(at.x, pos.y, at.z), "reach": COURT_REACH_M if k == "court" else FENCE_REACH_M,
				"fixed": true, "what": k})
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd interact_candidates:182")
	if String(lw.job(slot).get("stage", "")) == "carry" and _flat(pl.drop, pos) <= 6.0:
		out.append({"id": "law:drop", "pos": Vector3(pl.drop.x, pos.y, pl.drop.z), "reach": DROP_REACH_M, "fixed": true, "what": "drop"})
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd interact_candidates:184")
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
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
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd interact_prompt:199")
	return ""


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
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
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd use_interact_target:217")
	return true


# ------------------------------------------------------------------ cards

func _ensure_card(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var orch: Variant = lv.get(&"hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _ensure_card:224")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "LawCardPresenter"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
		_card.dismissed.connect(func() -> void: _card_kind = "")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _ensure_card:230")
	_card.bind(orch if orch != null and is_instance_valid(orch) else null, int(lv.get(&"local_slot")))


func _present(lv: Node, kind: String, spec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_card_kind = kind
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _present:235")
	last_spec = spec
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _present:236")
	_ensure_card(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _present:237")
	spec["show_hints"] = true
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _present:238")
	if not spec.has("realm_material"):
		spec["realm_material"] = "forge_iron"
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _present:240")
	return _card.present(spec)


func close_card() -> void:
	var zzt := Time.get_ticks_usec()
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd close_card:246")
	_card_kind = ""


func card_kind() -> String:
	var zzt := Time.get_ticks_usec()
	return _card_kind if _card != null and is_instance_valid(_card) and _card.is_open() else ""


func _say(lv: Node, line: String) -> void:
	var zzt := Time.get_ticks_usec()
	if line == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _say:256")
	last_line = line
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _say:257")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _say:258")
	if hud != null and is_instance_valid(hud) and hud.has_method(&"show_toast"):
		hud.call(&"show_toast", line)


static func _hours(m: int) -> String:
	var zzt := Time.get_ticks_usec()
	var h := int(ceil(float(m) / 60.0))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _hours:264")
	return VoiceWords.count(h, "hour")


func open_cell(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lw := law(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_cell:269")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_cell:270")
	var left := lw.minutes_left(slot)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_cell:271")
	var sn := lw.sentence(slot)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_cell:272")
	var held: Dictionary = sn.get("held_inv", {})
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_cell:273")
	var held_n := lw.held_count(slot)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_cell:274")
	for g: Variant in held.keys():
		held_n += int(held[g])
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_cell:276")
	var pl := places(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_cell:277")
	var town := int(pl.get("sid", 0)) != 0
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_cell:278")
	var why := String(sn.get("reason", ScreenWords.w("valley.law_life.locked_up")))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_cell:279")
	var spec := {"title": ScreenWords.w("valley.law_life.the_lock_up"), "subtitle": "%s, %s" % [pl.cell_house, pl.town] if town else ScreenWords.w("valley.law_life.the_road_watchs_checkpoint"),
		"body": ScreenWords.w("valley.law_life.stout_posts_and_a_barred_gate_wall" if town else "valley.law_life.stout_posts_and_a_barred_gate_a", {"reason": why}),
		"facts": [{"k": ScreenWords.w("valley.law_life.time_left"), "v": _hours(left)}, {"k": ScreenWords.w("valley.law_life.held_by_the_watch"), "v": ScreenWords.w("valley.law_life.from_your_pack", {"count": VoiceWords.count(held_n, "thing")})}],
		"choices": [
			{"id": "wait_hour", "text": ScreenWords.w("valley.law_life.wait_an_hour"), "enabled": left > 0, "hint": ScreenWords.w("valley.law_life.the_day_goes_on_outside_the")},
			{"id": "wait_out", "text": ScreenWords.w("valley.law_life.sit_out_the_rest", {"hours": _hours(left)}), "enabled": left > 0, "hint": ScreenWords.w("valley.law_life.sleep_on_the_straw_until_the")},
		]}
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_cell:286")
	PrisonBars.on_cell_card(lv, slot, spec)           # cloud SK magic: a prisoner who knows rot
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_cell:287")
	PlotLife.on_cell_card(lv, slot, spec)             # cloud U plot: a plotter's sentence and its ways out
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_cell:288")
	var ew := EarthWays.of(lv)   # lane DG ways: the hole under the straw
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_cell:289")
	if ew != null:
		ew.cell.dress(lv, spec)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_cell:291")
	return _present(lv, "cell", spec)


func open_court(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lw := law(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_court:296")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_court:297")
	lw.sync_warrant(slot)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_court:298")
	lw.charge_known(slot)            # the clerk's sheet is whole before you plead: you confess to what you read here
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_court:299")
	var charges := lw.charges_here(slot)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_court:300")
	var judge := lw.magistrate()
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_court:301")
	var facts: Array = [{"k": ScreenWords.w("valley.law_life.bounty_on_you"), "v": VoiceWords.money(lw.bounty(slot))}]
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_court:302")
	var pl := places(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_court:303")
	var body := ScreenWords.w("valley.law_life.the_assize_sits_under_the", {"judge": String(judge.name)}) if int(pl.get("sid", 0)) == 0 \
		else ScreenWords.w("valley.law_life.the_court_of_sits_at", {"town": pl.town, "house": pl.court_house, "judge": String(judge.name)})
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_court:305")
	var choices: Array = []
	# What is posted on your name (a bailiff's fine, a loan in default: ValleySurfaces' fines, mirrored into the one
	# wanted record) is paid here too (QA round 2: a default nobody collected).
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_court:308")
	var posted := lw.posted_fines(slot)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_court:309")
	if posted > 0:
		facts.append({"k": ScreenWords.w("valley.law_life.posted_on_your_name"), "v": "%d %s" % [posted, ValleyLaw.COIN_WORD]})
		choices.append({"id": "pay_posted", "text": ScreenWords.w("valley.law_life.pay_what_is_posted_on_your_name", {"posted": int(posted), "coin_word": ValleyLaw.COIN_WORD}),
			"enabled": lw.purse(slot) >= posted, "hint": ScreenWords.w("valley.law_life.the_clerk_takes_it_and_strikes")})
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_court:313")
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
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_court:329")
	choices.append_array(ValleyNightLife.of(lv).court_choices(lv))      # somebody he saw in the night (cloud X night)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_court:330")
	MagicLaw.on_court_card(lv, slot, facts, choices)   # cloud SK magic: the casting licence
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_court:331")
	return _present(lv, "court", {"title": ScreenWords.w("valley.law_life.the_assize"), "subtitle": ScreenWords.w("valley.law_life.s_court", {"session": lw.here_name()}), "body": body, "facts": facts,
		"choices": choices, "realm_material": "manuscript"})


## Play review item 28: what the court decided is said on the court's own card (its notice), where the player is
## looking when they plead, not only in a toast that a crowd's shouts can bury. One button puts the card away.
func open_verdict(lv: Node, title: String, line: String, jailed: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if line == "":
		return {}
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_verdict:340")
	var lw := law(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_verdict:341")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_verdict:342")
	return _present(lv, "verdict", {"title": ScreenWords.w("valley.law_life.the_assize"), "subtitle": ScreenWords.w("valley.law_life.s_court", {"session": lw.here_name()}),
		"body": ScreenWords.w("valley.law_life.puts_down_the_pen", {"lw": String(lw.magistrate().name)}),
		"notice": {"title": title, "text": line},
		"facts": [{"k": ScreenWords.w("valley.law_life.bounty_on_you"), "v": "%d %s" % [lw.bounty(slot), ValleyLaw.COIN_WORD]},
			{"k": ScreenWords.w("valley.road_encounters.your_purse"), "v": "%d %s" % [lw.purse(slot), ValleyLaw.COIN_WORD]}],
		"choices": [{"id": "leave", "text": ScreenWords.w("valley.law_life.go_with_the_guard") if jailed else ScreenWords.w("valley.law_life.leave_the_court"), "enabled": true,
			"hint": ScreenWords.w("valley.law_life.the_cells_gate_shuts_behind_you") if jailed else ScreenWords.w("valley.law_life.the_assize_turns_to_its_next")}],
		"realm_material": "manuscript"})


func open_fence(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lw := law(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_fence:354")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_fence:355")
	var house := String(places(lv).get("fence_house", ""))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_fence:356")
	if not fence_here(lv):
		var ch: Array = [{"id": "wait_dark", "text": ScreenWords.w("valley.law_life.wait_in_the_alley_until_dark"), "enabled": true, "hint": ScreenWords.w("valley.law_life.the_hours_pass_in_the_shadow_of")}]
		ch.append_array(_disguise_rows(lw, slot))
		return _present(lv, "alley", {"title": ScreenWords.w("valley.law_life.behind_the_flagon") if house == "" else ScreenWords.w("valley.law_life.behind_the_house", {"house": house}), "subtitle": ScreenWords.w("valley.law_life.a_back_alley"),
			"body": ScreenWords.w("valley.law_life.barrels_a_rain_butt_and_a_shut"),
			"choices": ch})
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_fence:362")
	var goods := lw.stolen_goods(slot)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_fence:363")
	var owned := bool(lw.slot_state(slot).get("disguise_owned", false))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_fence:364")
	var job := lw.job(slot)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_fence:365")
	var choices: Array = [
		{"id": "fence_sell", "text": ScreenWords.w("valley.law_life.sell_him_your_stolen_goods", {"goods": goods.size()}), "enabled": not goods.is_empty(),
			"hint": (ScreenWords.w("valley.law_life.he_offers_for_the_lot", {"money": VoiceWords.money(lw.fence_quote(slot))})) if not goods.is_empty() else ScreenWords.w("valley.law_life.you_carry_nothing_he_would_want")},
	]
	# Laundering (LIFE_GAPS 6): the model was whole and his card had no row for it.
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_fence:370")
	var lj := lw.launder_jobs(slot)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_fence:371")
	if int(lj.ready) > 0:
		choices.append({"id": "launder_collect", "text": ScreenWords.w("valley.law_life.take_back_what_he_has_cleaned", {"lj": int(lj.ready)}), "enabled": true,
			"hint": ScreenWords.w("valley.law_life.no_mark_on_it_now_an_honest")})
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_fence:374")
	var lq := lw.launder_quote(slot)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_fence:375")
	if not lq.is_empty():
		var can := lw.purse(slot) >= int(lq.fee)
		choices.append({"id": "launder", "text": ScreenWords.w("valley.law_life.have_him_take_the_mark_off_one", {"money": VoiceWords.money(int(lq.fee))}), "enabled": can,
			"hint": (ScreenWords.w("valley.law_life.he_needs_then_an_honest_stall", {"hours": _hours(int(lq.minutes))})) if can else ScreenWords.w("valley.law_life.you_have", {"money": VoiceWords.money(lw.purse(slot))})})
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_fence:379")
	choices.append_array(ValleyHorseDealings.of(lv).fence_rows(lv, slot))   # cloud WE: a horse that is not his
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_fence:380")
	choices.append_array(ValleyHuntingLaw.of(lv).quiet_rows(lv, slot))      # cloud WE: game nobody asks about
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_fence:381")
	if not owned:
		choices.append({"id": "buy_disguise", "text": ScreenWords.w("valley.law_life.buy_a_hood_and_coat", {"money": VoiceWords.money(ValleyLaw.DISGUISE_PRICE_CP)}), "enabled": true,
			"hint": ScreenWords.w("valley.law_life.in_it_nobody_farther_than_an")})
	else:
		choices.append_array(_disguise_rows(lw, slot))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_fence:386")
	var pk := ValleyThiefLife.pick_offer(lv, slot)      # cloud X stealth: picks for the locks of others
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_fence:387")
	if not pk.is_empty():
		choices.append(pk)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_fence:389")
	if job.is_empty():
		choices.append({"id": "take_job", "text": ScreenWords.w("valley.law_life.ask_for_work"), "enabled": true, "hint": ScreenWords.w("valley.law_life.the_nightmarket_cutpurses_pay")})
	elif String(job.get("stage", "")) == "delivered":
		choices.append({"id": "collect_job", "text": ScreenWords.w("valley.law_life.tell_him_the_parcel_is_at_the"), "enabled": true, "hint": ScreenWords.w("valley.law_life.waiting", {"money": VoiceWords.money(int(job.reward))})})
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_fence:393")
	var h := lw.heat()
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd open_fence:394")
	return _present(lv, "fence", {"title": ScreenWords.w("valley.law_life.the_hooded_man"), "subtitle": ScreenWords.w("valley.law_life.behind_the_sunken_flagon") if house == "" else ScreenWords.w("valley.law_life.behind_the_house", {"house": house}),
		"body": ScreenWords.w("valley.law_life.a_man_in_a_dark_hood_leans_by"),
		"facts": [{"k": ScreenWords.w("valley.road_encounters.your_purse"), "v": VoiceWords.money(lw.purse(slot))},
			{"k": ScreenWords.w("valley.law_life.watch_on_the_street"), "v": "quiet" if h < 0.4 else ("wary" if h < 0.7 else "everywhere")}]
			+ ([{"k": ScreenWords.w("valley.law_life.on_his_bench"), "v": ScreenWords.w("valley.law_life.of_yours", {"count": VoiceWords.count(int(lj.working), "ware")})}] if int(lj.working) > 0 else []),
		"choices": choices})


## The alley is where a bought disguise goes on and comes off, by day or night.
static func _disguise_rows(lw: ValleyLaw, slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	if not bool(lw.slot_state(slot).get("disguise_owned", false)):
		return []
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _disguise_rows:406")
	if lw.disguised(slot):
		return [{"id": "take_off", "text": ScreenWords.w("valley.law_life.take_off_the_hood_and_coat"), "enabled": true, "hint": ScreenWords.w("valley.law_life.your_own_face_again")}]
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _disguise_rows:408")
	return [{"id": "put_on", "text": ScreenWords.w("valley.law_life.put_on_your_hood_and_coat"), "enabled": true, "hint": ScreenWords.w("valley.law_life.a_face_in_a_crowd_only_someone")}]


func _on_choice(id: String, lv_ref: WeakRef) -> void:
	var zzt := Time.get_ticks_usec()
	var lv: Node = lv_ref.get_ref() as Node
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _on_choice:413")
	if lv == null or not is_instance_valid(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _on_choice:415")
	var lw := law(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _on_choice:416")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _on_choice:417")
	var kind := _card_kind
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _on_choice:418")
	close_card()
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _on_choice:419")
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
	var zzt := Time.get_ticks_usec()
	var q := lw.launder_quote(slot)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _launder:514")
	var r := lw.launder_start(slot)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _launder:515")
	if bool(r.get("ok", false)):
		return {"ok": true, "line": ScreenWords.w("valley.law_life.you_pay_give_me_bring_nobody", {"fee_cp": VoiceWords.money(int(r.get("fee_cp", 0))), "minutes": _hours(int(q.get("minutes", 60)))})}
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _launder:517")
	if String(r.get("error", "")) == "fence_lockdown_high_heat":
		return {"ok": false, "line": ScreenWords.w("valley.law_life.too_many_eyes_on_us_this_week")}
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _launder:519")
	return {"ok": false, "line": ScreenWords.w("valley.law_life.not_tonight")}


## `pass_minutes`, then `then`: at once, or, where long hours pass behind the loading card (ValleyOrientation.pass_then),
## when they have passed.
static func pass_hours(lv: Node, minutes: int, then: Callable, title := ValleyOrientation.WAIT_TITLE, line := ValleyOrientation.WAIT_LINE) -> void:
	var zzt := Time.get_ticks_usec()
	if not ValleyOrientation.behind_card(lv):
		pass_minutes(lv, minutes)
		then.call()
		return
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd pass_hours:529")
	ValleyOrientation.pass_then(lv, minutes, title, line, func() -> void:
		var d: Variant = (lv.get(&"session") as Object).get(&"deeds")
		if d != null:
			(d as Object).call(&"sync")
		then.call())


## Lets the game clock run `minutes` on by the one way time is passed on purpose (ValleyOrientation.pass_minutes). It
## had a copy of its own that counted from the Chronicle's tick: the sky's lead over it (up to an hour) was lost at every
## wait, and after a few the watch and the town stood hours apart. Returns the minutes the Chronicle moved.
static func pass_minutes(lv: Node, minutes: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd pass_minutes:541")
	if s == null or minutes <= 0:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd pass_minutes:543")
	var r := ValleyOrientation.pass_minutes(lv, minutes)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd pass_minutes:544")
	var d: Variant = s.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd pass_minutes:545")
	if d != null:
		(d as Object).call(&"sync")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd pass_minutes:547")
	return int(r.get("to_tick", 0)) - int(r.get("from_tick", 0))


# ------------------------------------------------------------------ the cell, every frame

func _place_in_cell(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var pl := places(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _place_in_cell:554")
	var a: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _place_in_cell:555")
	var world: Variant = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _place_in_cell:556")
	if pl.is_empty() or not (a is Node3D) or world == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _place_in_cell:558")
	(world as Object).call(&"teleport_player", a, (pl.cell as Vector3) + Vector3(0.0, 0.1, 0.0))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _place_in_cell:559")
	(a as Object).set(&"velocity", Vector3.ZERO)


## Out through the gap: beside the gate, on the ground a freed man is set down on.
func _leave_by_bars(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var pl := places(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _leave_by_bars:565")
	var a: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _leave_by_bars:566")
	if a is Node3D and not pl.is_empty():
		(lv.get(&"world") as Object).call(&"teleport_player", a, (pl.cell_door as Vector3) + Vector3(0.0, 0.1, 0.0))
		(a as Object).set(&"velocity", Vector3.ZERO)


func _check_release(lv: Node, force := false) -> void:
	var zzt := Time.get_ticks_usec()
	var lw := law(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _check_release:573")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _check_release:574")
	var r := lw.release(slot, force)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _check_release:575")
	if r.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _check_release:577")
	var pl := places(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _check_release:578")
	var a: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _check_release:579")
	if a is Node3D and not pl.is_empty():
		(lv.get(&"world") as Object).call(&"teleport_player", a, (pl.cell_door as Vector3) + Vector3(0.0, 0.1, 0.0))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _check_release:581")
	var n := int(r.get("items_back", 0))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _check_release:582")
	for g: Variant in (r.get("held_inv", {}) as Dictionary).keys():
		n += int(r.held_inv[g])
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _check_release:584")
	if n == 0:
		_say(lv, ScreenWords.w("valley.law_life.the_guard_unlocks_the_gate_time") if int(r.get("items_kept", 0)) == 0
			else ScreenWords.w("valley.law_life.the_guard_unlocks_the_gate_time_2"))
	else:
		_say(lv, ScreenWords.w("valley.law_life.the_guard_unlocks_the_gate_time_3", {"count": VoiceWords.count(n, "thing")}))


func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var lw := law(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd on_valley_tick:593")
	if lw == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd on_valley_tick:595")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd on_valley_tick:596")
	_t += dt
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd on_valley_tick:597")
	lw.raise_hue(slot)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd on_valley_tick:598")
	if lv.has_method(&"set_hands_stowed"):
		lv.call(&"set_hands_stowed", &"lockup", lw.serving(slot))   # lane N cards (review item 29): no sword in the cell
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd on_valley_tick:600")
	if lw.serving(slot):
		var a: Variant = lv.get(&"player_actor")
		var pl := places(lv)
		if a is Node3D and not pl.is_empty() and _flat((a as Node3D).global_position, pl.cell) > CELL_R:
			_place_in_cell(lv)     # the gate is locked (the ways out before the time: rot on the bars, PrisonBars; under them, EarthWaysCell)
		if lw.minutes_left(slot) <= 0:
			_check_release(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd on_valley_tick:607")
	_draw(lv, dt)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd on_valley_tick:608")
	_acc += dt
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd on_valley_tick:609")
	if _acc < TICK_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd on_valley_tick:611")
	_acc = 0.0
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd on_valley_tick:612")
	if lw.blaze_burning(slot):
		var pr: Object = lv.call(&"_deeds_presenter") if lv.has_method(&"_deeds_presenter") else null
		var body: Variant = lv.get(&"player_actor")
		if pr != null and body is Node3D:
			var saw := lw.watch_blaze(slot, TICK_S, (body as Node3D).global_position, pr.call(&"observers", true), Callable(pr, &"_los"))
			if not saw.is_empty():
				_say(lv, ScreenWords.w("valley.law_life.sees_you_by_the_light_of_the", {"lw": String(lw.store().call(&"first_name", int(saw[0])))}))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd on_valley_tick:619")
	lw.decay(slot)                 # first: a crime that comes out after days away does not wear off for the days before it did
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd on_valley_tick:620")
	lw.charge_known_live(slot)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd on_valley_tick:621")
	lw.carry_warrant(slot)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd on_valley_tick:622")
	lw.sync_warrant(slot)


# ------------------------------------------------------------------ bodies (with a display only)

func _draw(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if DisplayServer.get_name() == "headless":
		return
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _draw:630")
	var pl := places(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _draw:631")
	if pl.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _draw:633")
	if _props != null and is_instance_valid(_props) and _props_sid != int(pl.get("sid", 0)):
		_props.queue_free()                                    # another town: its own pen and its own alley
		_props = null
		_fence_rig = null
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _draw:637")
	if _props == null or not is_instance_valid(_props):
		_props_sid = int(pl.get("sid", 0))
		_props = Node3D.new()
		_props.name = "ValleyLawProps"
		lv.add_child(_props)
		_props.add_child(_pen(pl.cell as Vector3, pl.cell_door as Vector3))
		if StandIns.shown() and _props_sid == 0:                                   # the clerk of the assize waits by the stone
			var clerk := StandIns.make(lv, "AssizeClerk")
			clerk.person("clerk", {"role": &"official", "wealth": &"wealthy", "sex": &"m"}, pl.court as Vector3, StandIns.yaw_to(pl.court, Vector3((pl.court as Vector3).x, 0.0, 0.0)), &"idle_look", &"ledger")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _draw:646")
	PrisonBars.draw_marks(lv, _props, places(lv))         # cloud SK magic: the bars that rot has eaten lie before the gate
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _draw:647")
	var here := fence_here(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _draw:648")
	if here and (_fence_rig == null or not is_instance_valid(_fence_rig)):
		_build_fence(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _draw:650")
	if _fence_rig != null and is_instance_valid(_fence_rig):
		_fence_rig.visible = here
		if here and _fence_anim != null:
			var pose: Dictionary = _fence_anim.call(&"evaluate", dt)
			ResidentPoses.apply(pose, &"idle_look", _t, float(_fence_rig.get(&"leg_drop_m")))
			_fence_rig.call(&"set_pose", pose)


## The lock-up: a barred timber cage (tools/ai_props/aip_places.py), its gate toward `door`.
static func _pen(at: Vector3, door: Vector3) -> Node3D:
	var zzt := Time.get_ticks_usec()
	var mi := AiVoxelModels.make("lockup", true)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _pen:661")
	if mi == null:
		return Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _pen:663")
	mi.name = "LockUp"
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _pen:664")
	mi.position = at
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _pen:665")
	mi.rotation.y = atan2(door.x - at.x, door.z - at.z)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _pen:666")
	PropSolids.on(mi, "lockup")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _pen:667")
	return mi


func _build_fence(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var d: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:672")
	var rigs: Variant = d.get(&"rigs") if d != null and is_instance_valid(d) else null
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:673")
	if not (rigs is CrowdRigFactory):
		return
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:675")
	var rf := rigs as CrowdRigFactory
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:676")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:677")
	var ws := int(s.get(&"world_seed")) if s != null else 1
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:678")
	var look := {person_seed = ws * 4099 + 77, lineage_seed = 78, culture = &"hearthfolk", role = &"commoner", wealth = &"poor",
		sex = &"m", age_band = &"adult"}
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:680")
	if not rf.is_requested("law:fence"):
		rf.request("law:fence", look, {culture = &"hearthfolk", wealth = &"poor", variety = 1.0, gore = "off"})
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:682")
	var got := rf.take("law:fence", RigBake.material(), null)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:683")
	if got.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:685")
	var rig := got["rig"] as CrowdRig
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:686")
	if rig == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:688")
	rig.name = "LawFence"
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:689")
	_props.add_child(rig)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:690")
	var pl := places(lv)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:691")
	rig.position = pl.fence
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:692")
	var door: Vector3 = pl.drop if _props_sid != 0 else (lv.get(&"world") as Object).call(&"world_pos", Vector3((lv.get(&"world") as Object).get(&"anchors").tavern_door))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:693")
	rig.rotation.y = atan2(door.x - (pl.fence as Vector3).x, door.z - (pl.fence as Vector3).z)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:694")
	rig.hold(&"weapon_r", AiProps.make_prop(&"lantern"))
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:695")
	_fence_rig = rig
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:696")
	_fence_look = got.get("look")
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:697")
	var style := ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:698")
	var anim := RigAnimator.new(style).fit(rig)
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:699")
	anim.on_floor = true
	zzt = LoadTrace.zz(zzt, "valley_law_life.gd _build_fence:700")
	_fence_anim = anim
