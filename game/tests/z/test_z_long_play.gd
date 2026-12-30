extends SceneTree
## Cloud Z: a long play of the merged game. New Journey with every system on (ZJ: needs full, crafting deep; politics
## and economy living), then 30 days in Belorgard by player commands only: each morning a drink at the well and a
## forge shift at the smithy, the notice board and the wanted post read in turn, every night a room at the Sunken
## Flagon (the interact key by its door, under the rest's words), as often as the day needs. Every fifth day the quick-save key, then the quick-load
## key, and the game must come back as it was saved. Each day the walked valley is sampled with the P soak's own
## measures (tests/world/valley_soak.gd sample/save_sizes/check_bands) and the cost of a frame's logic is read.
##   LP1  thirty days pass by sleeping at the Flagon; every sleep moves the clock 1-14 hours (never none, never twice)
##   LP2  every quick save comes back as it was saved (purse, minute, needs, deed log, homes, the band, encounters)
##   LP3  one purse: never negative, and the HUD's purse is the session's purse
##   LP4  the P soak's bands hold over the 30 days (each band that a 30-day run without a fire can judge)
##   LP5  toasts do not pile up: no toast is replaced before it could be read, beyond TOAST_CUT_MAX in 30 days
##   LP6  a frame's logic does not grow: mean process time on the last days within LP6_GROWTH of the first days
##   LP10 the lists the save holds are capped (the market's journal and deed log, the rumours, the notice journal)
##   LP7  planted faults: a save that lost a copper, a town stuck in bliss (P band S1), a frame cost that doubles
## Writes its numbers to user://z_long_play.json (the PC compares the frame cost against trial-stage3 with
## res://tests/z/z_frame_cost.gd, which runs on both trees).
##
## Run: godot --headless --path game --script res://tests/z/test_z_long_play.gd   (about 25 min)

const LJ := preload("res://tests/life/life_journey.gd")
const ZJ := preload("res://tests/z/z_journey.gd")
const Soak := preload("res://tests/world/valley_soak.gd")

var DAYS := 30                # `-- --days=60` for a longer look
const RUN_MPS := 7.0          # the player runs between stops (the sprint pace), as LifeJourney walks
const SAVE_EVERY := 5
const TOAST_CUT_MAX := 6
const LP6_GROWTH := 1.5
const WELL := Vector3(-8.5, 0.0, 6.5)
const BOARD := Vector3(6.5, 0.0, -22.5)
const WANTED := Vector3(9.5, 0.0, -22.5)
const SQUARE := Vector3(-6.0, 0.0, -16.0)
## Bands a 30-day run without the fire cannot judge or that the P soak already reports open, with the reason.
const NOT_JUDGED := {
	"S6e": "open in the P soak: Belorgard's hamlet imports nothing (Chronicle economy)",
	"S8": "30 days sit inside the fill phase of the capped tables (notice journal 200, boards 32 a town, arrival queues 48 a town); LP10 checks every list the save holds is capped instead",
	"S10": "this player works the forge and reads the boards; it never talks to or helps a resident, so nobody holds an opinion of them (the P soak's player does, and holds S10)",
}

var checks := 0
var fails := 0
var v: LivingValley = null
var stuck_modal := 0        # a modal still open after the cancel key (a press that traps the player)
var shift_blocked := 0
var wrong_place := 0        # a press at the forge that took the player into the dungeon      # forge shifts that something else in view took the key from


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func tick() -> int:
	return int(v.session._current_chronicle_tick())


func purse() -> int:
	return int(v.session.surfaces.coin_of(v.local_slot))


## Whatever a press opened (a card, the talk panel, a screen) is closed again with the cancel key, as a player would.
func _close_card() -> void:
	for _i in 6:
		if not v._is_any_modal_open():
			break
		Input.parse_input_event(LJ.action_event(&"ui_cancel", true))
		await _frames(2)
		Input.parse_input_event(LJ.action_event(&"ui_cancel", false))
		await _frames(2)
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card != null and bool(card.call(&"is_open")):
		card.call(&"close")
	await _frames(1)
	if v._is_any_modal_open():
		stuck_modal += 1


## Walk up to `at` and press the interact key; whatever card it opened is read and closed again.
func _use(at: Vector3, stop := 1.2) -> String:
	await _run_to(at, stop)
	await _frames(1)
	var pick := String(v.interact_target().get("id", ""))
	await LJ.press(self, v, &"interact")
	await _frames(2)
	await _close_card()
	return pick


## The body along the ground to `to` at RUN_MPS, one physics frame a step (LifeJourney.walk_to at a run).
func _run_to(to: Vector3, stop_short := 1.2) -> void:
	var from := v.player_actor.global_position
	var flat := Vector2(to.x - from.x, to.z - from.z)
	var d := maxf(0.0, flat.length() - stop_short)
	var dir := flat.normalized() if flat.length() > 0.001 else Vector2.ZERO
	var n := maxi(1, ceili(d / (RUN_MPS / float(Engine.physics_ticks_per_second))))
	for i in range(1, n + 1):
		var f := d * float(i) / n
		LJ.stand(v, Vector3(from.x + dir.x * f, 0.0, from.z + dir.y * f), to)
		await physics_frame
	LJ.face(v, to)
	await physics_frame


## A forge shift: the day's labour at the smithy, a few steps back from the forge (as test_life_law does).
func _shift() -> int:
	var p0 := purse()
	await _run_to(v.world.smithy_pos, 4.5)
	if not v.interact_target().is_empty():
		# The smith (or another use) in view takes the key; the shift is the forge's own work, so look at the yard.
		var at := v.player_actor.global_position
		LJ.face(v, at + (at - v.world.smithy_pos))
		await _frames(1)
		if not v.interact_target().is_empty():
			shift_blocked += 1
	await LJ.press(self, v, &"interact")
	await _frames(2)
	if v._in_dungeon:
		wrong_place += 1                           # the press meant for the forge went somewhere else
		await LJ.press(self, v, &"interact")
		await _frames(4)
	LJ.take_shift(v)                               # the smith asks first
	await _frames(4)
	await _close_card()
	return purse() - p0


## A night at the Flagon: by its door where the HUD offers the rest, the interact key.
func _rest() -> int:
	var rate := int(v.session.surfaces.room_rate(&"sunken_flagon"))
	for _i in 8:
		if purse() >= rate:
			break
		await _shift()
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	for dist: float in [2.0, 1.5, 2.6, 1.0]:      # under the rest's words: no words, no act (QA audit 1 item 3)
		await _run_to(door + od * dist, 0.0)
		LJ.face(v, door + od * (dist + 4.0))
		await _frames(2)
		if v.hud.prompt_text().containsn("Rest at the tavern"):
			break
	if FlagonDoor.of(v).own_hall():      # a journey of the town's own hall: the bed is asked for at the bar
		await LJ.stand_for_rest(self, v)
	await LJ.press(self, v, &"interact")
	await LJ.wait_to_night(self, v)    # a room is let from dusk: the hours in the common room are no part of the night (LP1)
	var t0 := tick()
	await LJ.answer_inn(self, v)   # lane N time: the Flagon asks first
	await _frames(4)
	return tick() - t0


## What a quick save must keep.
func snapshot() -> Dictionary:
	var s := v.session
	var slot := v.local_slot
	var needs: Dictionary = {}
	if s.livelihoods != null and s.livelihoods.get(&"needs_disease") != null:
		var st: Dictionary = s.livelihoods.needs_disease.state_of(slot)
		for k: String in ["hunger", "thirst", "fatigue"]:
			if st.has(k):
				needs[k] = snappedf(float(st[k]), 0.1)
	var vh := ValleyHomes.of(s)
	var homes: Dictionary = vh.to_dict(slot) if vh != null else {}
	var wb := WarBandSave.band_of(s)
	var band: Dictionary = wb.slot_to_dict(slot) if wb != null else {}
	return {"purse": purse(), "minute": tick(), "needs": needs, "deeds": (s.deeds.log as Array).size() if s.deeds != null else -1,
		"homes": str(homes).md5_text(), "band": str(band).md5_text(),
		"encounters": int(WildEncounterLog.of(s).slot(slot).get("seq", 0)) if WildEncounterLog.of(s) != null else -1}


static func diff(a: Dictionary, b: Dictionary) -> String:
	var out: Array = []
	for k: String in a:
		if str(a[k]) != str(b.get(k)):
			out.append("%s %s -> %s" % [k, str(a[k]), str(b.get(k))])
	return "; ".join(out)


func _save_load() -> String:
	await LJ.press(self, v, &"quick_save")
	await _frames(3)
	var before := snapshot()
	await LJ.press(self, v, &"quick_load")
	await _frames(8)
	return diff(before, snapshot())


## The middle one of `n` frames' process times (ms), standing in the market square: what a frame costs. One frame that writes a
## save or waits for the machine is a hitch, which other tests judge; in the mean of 120 one such day read as 462 ms.
func _frame_cost(n := 120) -> float:
	await _run_to(SQUARE, 0.5)
	await _frames(10)
	var all: Array[float] = []
	for _i in n:
		await process_frame
		all.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	all.sort()
	return all[all.size() >> 1]


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--days="):
			DAYS = maxi(10, int(a.trim_prefix("--days=")))
	var j: Dictionary = await ZJ.begin(self, "z_long")
	v = j.get("v")
	_gate("LP0", bool(j.get("ok", false)), "New Journey with every system on", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		await _end(j)
		return
	await _frames(60)
	var s := v.session
	var dl: ValleyDeeds = s.deeds
	dl.ensure()
	var st: Object = dl.store
	var max_id0 := 0
	for id_v: Variant in st.persons.keys():
		max_id0 = maxi(max_id0, int(id_v))
	var residents0 := Soak._residents(st).size()
	var samples: Array = []
	var saves: Array = []
	var nights: Array = []
	var roundtrips: Array = []
	var costs: Array = []
	var earned := 0
	var min_purse := purse()
	var hud_mismatch := ""
	var notices_max := 0
	# Calendar days, not rests: a room sleeps till first light, or eight hours when taken in the day, and the walked
	# valley's own clock barely moves in a headless frame, so the player sleeps as often as the day needs.
	var day0 := int(tick() / 1440)
	var day := 0
	var guard := 0
	var rounds_day := -1
	while day < DAYS and guard < DAYS * 4:
		guard += 1
		var slept := await _rest()
		nights.append(slept)
		var now_day := int(tick() / 1440) - day0
		_trace(now_day, "rest %d min" % slept)
		var m := posmod(tick(), 1440)
		if m < 6 * 60 or m >= 20 * 60 or now_day == rounds_day:
			continue                                   # a night still, or the day's round already done: sleep on
		rounds_day = now_day
		await _use(WELL)
		earned += await _shift()
		await _use(BOARD if now_day % 2 == 0 else WANTED)
		_trace(now_day, "day's round")
		if now_day <= day:
			continue
		day = now_day
		costs.append(await _frame_cost())
		dl = s.deeds
		samples.append(Soak.sample(s, dl, day, max_id0, residents0))
		if day % 10 == 0:
			saves.append(Soak.save_sizes(s, dl, day))
			var sv: Dictionary = saves[-1]
			print("  save at day %d: people %d (log %s) notices %d quest_log %d store %d extended %d surfaces %d, static memory %.1f MB, objects %d" % [day,
				int(sv.people_json), str(sv.parts), int(sv.notices), int(sv.quest_log), int(sv.store_snapshot), int(sv.extended),
				int(sv.surfaces_json), float(sv.static_mem) / 1048576.0, int(sv.objects)])
			_ext_breakdown(s)
		min_purse = mini(min_purse, purse())
		var nf: NoticeFeed = s.notice_feed
		if nf != null:
			notices_max = maxi(notices_max, nf.get_pending_toasts(v.local_slot).size())
		if v.hud != null and v.hud.has_method(&"shown_purse") and int(v.hud.call(&"shown_purse")) != purse():
			hud_mismatch = "day %d hud %d purse %d" % [day, int(v.hud.call(&"shown_purse")), purse()]
		if day % SAVE_EVERY == 0:
			roundtrips.append(await _save_load())
		if day % 5 == 0:
			print("  day %d: purse %d (earned %d), %d sleeps, frame %.2f ms, toasts %d cut %d, static memory %.2f MB" % [day, purse(), earned,
				nights.size(), float(costs[-1]), int(v.hud.toasts_shown), int(v.hud.toasts_cut), float(OS.get_static_memory_usage()) / 1048576.0])
	var sane := nights.all(func(n: int) -> bool: return n >= 60 and n <= 14 * 60)
	_gate("LP1", day >= DAYS and sane and roundtrips.size() == DAYS / SAVE_EVERY, "thirty days pass; every sleep moves the clock (1-14 h), never none, never a day too many",
		"days %d, sleeps %s" % [day, str(nights)])
	var bad_rt := roundtrips.filter(func(d: String) -> bool: return d != "")
	_gate("LP2", not roundtrips.is_empty() and bad_rt.is_empty(), "every quick save comes back as saved (%d of %d)" % [roundtrips.size() - bad_rt.size(), roundtrips.size()], " | ".join(bad_rt))
	_gate("LP9", wrong_place == 0, "a press at the forge works the forge, never the dungeon's old portal", "%d" % wrong_place)
	_gate("LP8", stuck_modal == 0, "every card and panel a press opened closes again with the cancel key", "stuck %d, shifts blocked %d" % [stuck_modal, shift_blocked])
	_gate("LP3", min_purse >= 0 and hud_mismatch == "", "one purse, never negative (low %d, earned %d at the forge)" % [min_purse, earned], hud_mismatch)
	var run_r := {"samples": samples, "fire_day": -1, "saves": saves, "days": DAYS, "player": true}
	var res: Array = Soak.check_bands(run_r)
	var missed: Array = []
	for c: Dictionary in res:
		print("   band %s %s %s" % [String(c.id), "ok" if bool(c.ok) else "MISS", String(c.get("detail", ""))])
		if not bool(c.ok) and not NOT_JUDGED.has(String(c.id)):
			missed.append(String(c.id))
	_gate("LP4", not res.is_empty() and missed.is_empty(), "the P soak's bands hold over %d days (%d bands)" % [DAYS, res.size()], str(missed))
	# LP10: every list the slot's save holds is capped, and a planted overflow stays at its cap.
	var surf := s.surfaces
	var pj: Array = surf.player_state(v.local_slot).get("journal", [])
	var nf2: NoticeFeed = s.notice_feed
	var caps_ok := pj.size() <= ValleySurfaces.JOURNAL_KEEP and surf.deeds_log.size() <= ValleySurfaces.DEEDS_LOG_KEEP \
		and (nf2 == null or nf2.get_journal(v.local_slot).size() <= 200) and s.quest_log.get_rumors(v.local_slot).size() <= PlayerQuestLog.RUMORS_KEEP
	for i in ValleySurfaces.JOURNAL_KEEP + 50:
		surf.submit(v.local_slot, &"add_journal", {"kind": &"note", "title": "Z overflow %d" % i, "body": ""})
	surf.flush()
	var pj2: Array = surf.player_state(v.local_slot).get("journal", [])
	_gate("LP10", caps_ok and pj2.size() == ValleySurfaces.JOURNAL_KEEP, "the save's lists are capped (journal %d, deeds %d, rumours %d); %d more journal lines stay at %d" % [pj.size(),
		surf.deeds_log.size(), s.quest_log.get_rumors(v.local_slot).size(), ValleySurfaces.JOURNAL_KEEP + 50, pj2.size()])
	var hud := v.hud
	_gate("LP5", hud.toasts_cut <= TOAST_CUT_MAX, "toasts do not pile up: %d of %d replaced before they could be read (max %d), %d stacked; notices pending at most %d" % [hud.toasts_cut, hud.toasts_shown, TOAST_CUT_MAX, hud.toasts_stacked, notices_max],
		" | ".join(hud.toasts_cut_lines.slice(0, 8)))
	var first := _mean(costs.slice(0, 5))
	var last := _mean(costs.slice(costs.size() - 5))
	_gate("LP6", last <= first * LP6_GROWTH + 0.5, "a frame's logic does not grow: days 1-5 %.2f ms, days 26-30 %.2f ms" % [first, last])
	# LP7 planted faults
	var a := snapshot()
	var b := a.duplicate()
	b["purse"] = int(b["purse"]) - 1
	var planted_s1 := _plant_s1(run_r)
	var s1_caught := false
	for c: Dictionary in Soak.check_bands(planted_s1):
		if String(c.id) == "S1" and not bool(c.ok):
			s1_caught = true
	var doubled := costs.map(func(x: float) -> float: return x)
	var first5 := _mean(costs.slice(0, 5))
	for i in range(doubled.size() - 5, doubled.size()):
		doubled[i] = first5 * 2.0 + 1.0                # the last days cost twice the first (load on the machine aside)
	var grow_caught := _mean(doubled.slice(doubled.size() - 5)) > _mean(doubled.slice(0, 5)) * LP6_GROWTH + 0.5
	await LJ.walk_to(self, v, BOARD, 1.2)
	await LJ.press(self, v, &"interact")
	await _frames(2)
	var modal_seen := v._is_any_modal_open()       # the board's card left open is what LP8 counts
	await _close_card()
	var cut0 := hud.toasts_cut
	ValleyHUD.planted_no_stack = true              # planted: an unread toast erased, as before cloud Z
	hud.show_toast("Z planted toast one.")
	hud.show_toast("Z planted toast two.")
	ValleyHUD.planted_no_stack = false
	var toast_caught := hud.toasts_cut > cut0
	_gate("LP7", diff(a, b) != "" and s1_caught and grow_caught and modal_seen and toast_caught, "planted faults: a copper lost in a save, a town stuck in bliss, a frame cost that doubles, a card left open, a toast erased unread",
		"save=%s s1=%s growth=%s open card seen=%s toast cut=%s" % [diff(a, b) != "", s1_caught, grow_caught, modal_seen, toast_caught])
	var out := {"days": DAYS, "nights": nights, "frame_ms": costs, "toasts": {"shown": hud.toasts_shown, "cut": hud.toasts_cut, "lines": hud.toasts_cut_lines},
		"earned": earned, "bands": res, "roundtrips": roundtrips}
	var f := FileAccess.open("user://z_long_play.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(out, " ", false))
	print("   frame ms by day: " + ", ".join(costs.map(func(x: float) -> String: return "%.2f" % x)))
	await _end(j)


## The extended save's subsystems by size (which lane's part of the save grows).
func _ext_breakdown(s: ValleySession) -> void:
	var ext: Variant = preload("res://scenes/valley/valley_extended_save.gd").snapshot_all(s)
	if not (ext is Dictionary):
		return
	var rows: Array = []
	for k: Variant in (ext as Dictionary).keys():
		rows.append([var_to_bytes((ext as Dictionary)[k]).size(), String(k)])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	print("    extended by part: " + ", ".join(rows.slice(0, 8).map(func(r: Array) -> String: return "%s %d" % [r[1], r[0]])))


func _trace(day: int, what: String) -> void:
	if day <= 2 or OS.get_environment("Z_TRACE") != "":
		print("    [d%d %s] at %s, minute %d, purse %d, modal %s" % [day, what, str(v.player_actor.global_position), posmod(tick(), 1440), purse(), str(v._is_any_modal_open())])


static func _plant_s1(r: Dictionary) -> Dictionary:
	var c: Dictionary = r.duplicate(true)
	for x: Dictionary in c.samples:
		x["mood_mean"] = 75.0
	return c


static func _mean(a: Array) -> float:
	if a.is_empty():
		return 0.0
	var t := 0.0
	for x: Variant in a:
		t += float(x)
	return t / float(a.size())


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("Z LONG PLAY: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
