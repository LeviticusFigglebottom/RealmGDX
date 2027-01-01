extends SceneTree
## QA's graded dungeon player, rows 5 and 6. The body of it is DB's own run_db_play.gd as it stands on cloud-db-play
## (driver only: none of DB's game changes), with QA's additions:
##   --native --slot=N --world=S   the dungeon the region itself put behind mouth N of journey seed S. Without --native
##                       the kind and size asked for are put behind the mouth (HARNESS: then the surface's name for the
##                       place is the OLD site's, and must not be held against the game)
##   --style=guard|parry|dodge|swing   how he answers a blow; what no guard holds is always dodged
##   every blow of a boss: its stroke, what it asks for, seconds from the first of the wind-up to the blow, the answer
##   --fp                in first person
##   --solve             HARNESS: a puzzle the interact key cannot work is worked by code, to see what lies behind it
##   --trace             prints each step of the bot's thinking with its time
## HARNESS in every run: he is set down 15 m from the mouth, and the proof bot's memory chooses where to go next.
## Prints PLAY_ROW {json} and PLAY_SITES (what lies behind each mouth of the region).

const QP := preload("res://tests/qa/qa_play_lib.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")

var p: QP
var bot: DelveBot
var sd: ValleySiteDungeons
var slot := 1
var frames_below := 0
var last_progress := 0
var _doing := ""
var style := "guard"               # --style=: "guard" waits behind his guard for the opening, "swing" strikes whenever nothing is on its way
var boss_log := {met = false, name = "", id = "", engaged_s = -1.0, ended_s = -1.0, fights = 0, blows = [], phases = 0, lines = [], hero_hp_end = 0.0}
var _boss_in := false
var trace := false
var _bare: Dictionary = {}
var _let_be: Dictionary = {}       # foe id -> frames_below until which he leaves it (he cannot get at it)
var out := {fights = 0, falls = 0, killed_by = [], found = [], no_words = 0, step_fallbacks = 0, lost_s = 0.0, prompts = {}, puzzles_seen = 0, secrets = 0,
	drinks = 0, swings = 0, guards = 0, way_out = false, out_by_mouth = false, moment = "", toasts = 0, ended = ""}


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")
	AudioServer.set_bus_mute(0, true)
	create_timer(40000.0, true, false, true).timeout.connect(func() -> void:
		print("PLAY_FAIL watchdog")
		quit(2))
	_run.call_deferred()


func _arg(n: String, def := "") -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n):
			return a.substr(n.length() + 3)
	return def


## Title, New Journey, the seed typed, Begin Journey: by the buttons (as QA's boot_clicks on claude/cloud-qa-play1).
func _new_journey(tag: String) -> bool:
	var tmp := OS.get_user_data_dir().path_join("dbplay_" + tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher: RealmLauncher = FD.make_launcher(self, tmp, tag)
	await _idle(4)
	var menu := launcher.menu_node
	var ng := menu.find_child("NewGameButton", true, false) as Button
	if ng == null:
		return false
	ng.pressed.emit()
	await _idle(3)
	var spin := menu.find_child("SeedSpin", true, false)
	if spin is SpinBox:
		(spin as SpinBox).value = int(_arg("world", "1"))
	await _idle(2)
	var qb := menu.find_child("WizardQuickBeginButton", true, false) as Button
	if qb == null:
		return false
	qb.pressed.emit()
	await _idle(8)
	for _i in 30:
		await physics_frame
	p.v = launcher.active_world as LivingValley
	if p.v == null or p.v.session == null:
		return false
	p.j = {"ok": true, "launcher": launcher, "v": p.v, "tmp": tmp}
	p.t0_tick = p.tick()
	await p.frames(90)
	return true


func _idle(n: int) -> void:
	for _i in n:
		await process_frame


func _me() -> Vector3:
	return p.v.player_actor.global_position


func _step(n := 1) -> void:
	for _i in n:
		await p.frames(1)
		frames_below += 1
		_watch_boss()
		if frames_below % 600 == 0:
			print("PLAY_AT %.1f min (%d s of real time, frame %.0f ms, physics %.0f ms) level %d, %s, health %.0f, swings %d, falls %d" % [frames_below / 3600.0, Time.get_ticks_msec() / 1000,
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
				bot.level if bot != null else -1, sd.room_at(slot, _me()) if sd != null else "", p.v.player_actor.hp, int(out.swings), int(out.falls)])


func _is(n: String) -> bool:
	return OS.get_cmdline_user_args().has("--" + n)


func _boss_live() -> DbBossLive:
	if sd == null:
		return null
	var b: Variant = sd.state(slot).get("boss", null)
	return b as DbBossLive if b is DbBossLive and is_instance_valid(b) else null


## Who the boss is, when the fight began and ended, what was said.
func _watch_boss() -> void:
	var bl := _boss_live()
	if bl == null or bl.fight == null:
		_boss_in = false
		return
	boss_log.phases = maxi(int(boss_log.phases), bl.fight.phase)
	if bl.engaged and not _boss_in and not bl.finished:
		_boss_in = true
		boss_log.met = true
		boss_log.fights = int(boss_log.fights) + 1
		boss_log.name = String(bl.card.name)
		boss_log.id = String(bl.card.id)
		boss_log.engaged_s = snappedf(frames_below / 60.0, 0.1)
		var rec := bl.boss_rec()
		if not rec.is_empty():
			boss_log["hp"] = roundi((rec.ai as MonsterAI).max_hp)
			boss_log["damage"] = float(((rec.ai as MonsterAI).species_data.get("stats", {}) as Dictionary).get("damage", 0.0))
	if bl.finished and float(boss_log.ended_s) < 0.0:
		boss_log.ended_s = snappedf(frames_below / 60.0, 0.1)
		boss_log.hero_hp_end = snappedf(p.v.player_actor.hp, 0.1)
		boss_log.lines = bl.lines.duplicate()


func _run() -> void:
	trace = _is("trace")
	style = _arg("style", "guard")
	slot = int(_arg("slot", "1"))
	var kind := _arg("kind", "crypt")
	var size := _arg("size", "den")
	var tier := int(_arg("tier", "1"))
	p = QP.new(self, "dbplay_%s_%s" % [kind, size])
	if not await _new_journey(kind + "_" + size):
		print("PLAY_FAIL boot")
		quit(1)
		return
	var vw: ValleyWorld = p.v.world
	vw.arrival_timeout_s = 280.0
	var ent := {}
	for e: Dictionary in vw.region.design.entrances if vw.region != null else []:
		if int(e["slot"]) == slot:
			ent = e
	if ent.is_empty():
		print("PLAY_FAIL no mouth")
		quit(1)
		return
	# the kind and size asked for, behind this mouth
	var roster: Dictionary = p.v.session.ensure_site_dungeon_roster(vw.region.design.plan)
	var sid := ""
	for id: Variant in (roster.slots_by_site_id as Dictionary).keys():
		if int(roster.slots_by_site_id[id]) == slot:
			sid = String(id)
	var sites: Array = []
	for e: Dictionary in vw.region.design.entrances:
		var s0 := int(e["slot"])
		var row := {slot = s0, surface = SettlementEntrances.place_name(p.v, e)}
		for id: Variant in (roster.slots_by_site_id as Dictionary).keys():
			if int(roster.slots_by_site_id[id]) == s0:
				var pl: Dictionary = (roster.plans_by_site_id as Dictionary).get(id, {})
				if not pl.is_empty():
					row.merge({site = String(id), kind = String(pl.get("kind", "")), size = SiteSize.band(pl), tier = int(pl.get("tier", 0)), danger = float(pl.get("danger", 0.0)),
						inside = SiteDungeonStory.title_name(pl, (roster.get("near_by_site_id", {}) as Dictionary).get(id, {})), boss = String(DbBossBook.pick(pl).get("id", "(none)"))})
		sites.append(row)
	print("PLAY_SITES " + JSON.stringify(sites))
	out["surface_name"] = SettlementEntrances.place_name(p.v, ent)
	if _is("list"):
		quit(0)
		return
	var rec := SiteDungeonRecord.from_dict({site_id = sid, seed = 7000 + int(_arg("seed", "11")) * 131, kind = kind, tier = tier, size = size})
	rec["size"] = size                         # (from_dict keeps no size; a record's own size wins: SiteSize.band_of)
	var plan := SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({})) if not _is("native") else (roster.plans_by_site_id as Dictionary)[sid] as Dictionary
	(roster.plans_by_site_id as Dictionary)[sid] = plan
	kind = String(plan.get("kind", kind))
	tier = int(plan.get("tier", tier))
	out["behind"] = "region's own" if _is("native") else "HARNESS"
	sd = vw.site_dungeons
	if sd != null and not _is("native"):
		sd._drain(slot)
		sd.unmount(slot)
	if _is("fp"):
		p.v.toggle_camera_view()                   # (what the view key does)
		out["view"] = "first person"
	# up to the mouth by W, down by E
	var m: Vector2 = ent["mouth"]
	var to_arch := ((ent["pos"] as Vector2) - m).normalized()
	var from := m - to_arch * 15.0
	if _is("road"):                            # AUDIT_10: from the nearest point of a road, by keys, as he would find it
		var rp := Vector2.INF
		for rid: String in vw.region.design.road_splines:
			for q: Vector2 in vw.region.design.road_splines[rid]:
				if rp == Vector2.INF or q.distance_to(m) < rp.distance_to(m):
					rp = q
		from = rp
		out["road_to_mouth_m"] = snappedf(rp.distance_to(m), 0.1)
	vw.teleport_player(p.v.player_actor, Vector3(from.x, vw.ground_y_at(from.x, from.y) + 0.4, from.y))
	var t0 := Time.get_ticks_msec()
	while vw.is_held(p.v.player_actor) and Time.get_ticks_msec() - t0 < 300000:
		await p.frames(1)
	if _is("road"):
		out["words_at_road"] = p.screen_text(300)
		out["road_left_m"] = snappedf(await p.seek(Vector3(m.x, 0.0, m.y), 2.0, 180.0), 0.1)
	var walked := await p.go(Vector3(m.x, 0.0, m.y), 1.0, false)
	out["to_mouth"] = walked
	p.look_at(Vector3((ent["pos"] as Vector2).x, 0.0, (ent["pos"] as Vector2).y))
	await p.frames(10)
	out["mouth_prompt"] = p.hud_prompt().replace("\n", " / ")
	await p.key("E")
	await _descend()
	sd = vw.site_dungeons
	if not p.v._in_dungeon or sd.state(slot).is_empty():
		out.ended = "no_way_in"
		_finish(kind, size, tier, plan)
		return
	out["inside_name"] = sd.title(slot)
	# the memory he chooses by
	var bw := DelveBotWorld.new()
	bw.session = p.v.session
	bw.site_dungeons = sd
	bw.region = RefCounted.new()
	var cfg := DelveBotRun.config()
	bot = DelveBot.new(bw, sid, "steady", cfg, {}, 5)
	bot.skill = (bot.skill as Dictionary).duplicate()      # QA: a thorough one: he opens, reads and searches all he sees
	for sk: String in ["loot", "search", "spot_traps", "read_clues"]:
		bot.skill[sk] = 1.0
	bot.skill["peek_dead_ends"] = 0.0
	bot.plan = plan
	bot.slot = slot
	bot.hero = p.v.player_actor
	var toasts0 := p.toasts.size()
	var items0 := p.items()
	var purse0 := p.purse()
	var cap := int(float(_arg("cap", "25")) * 3600.0)
	var refused := {}
	_enter()
	var hops := 0
	var again := 0
	var known_at := -1
	var idle_n := 0
	var idle_at := -1
	var unstuck := 0
	while frames_below < cap:
		# a turn of this loop that takes no frame is a decision that led nowhere: twenty in a row and he waits a moment
		idle_n = idle_n + 1 if frames_below == idle_at else 0
		idle_at = frames_below
		if idle_n > 20:
			print("PLAY_IDLE at %.1f min in %s: %s" % [frames_below / 3600.0, sd.room_at(slot, _me()), _doing])
			await _step(60)
		if _cleared():
			break
		if int(out.falls) >= 4:
			out.ended = "gave_up"
			break
		if not p.v._in_dungeon:
			if not await _back_in(ent):
				out.ended = "could_not_go_back"
				break
			continue
		if int(sd.state(slot).level) != bot.level:
			_enter()
		if await _fight():
			continue
		bot._dirty = true
		_tr("refresh at %s level %d" % [str(_me().snappedf(0.01)), bot.level])
		bot._refresh()
		_tr("refreshed: %d nodes, prof %s" % [bot._nodes.size(), str(bot.prof)])
		_see()
		var task := bot._next_task()
		_tr("task %s" % str(task.get("id", "-")))
		_doing = "task %s" % str(task.get("id", ""))
		if not task.is_empty() and int(refused.get(String(task.id), 0)) < 3:
			if String(task.kind) == "foe":
				await _walk(task)
				refused[String(task.id)] = int(refused.get(String(task.id), 0)) + 1
				continue
			if await _walk(task):
				await _use(String(task.id), String(task.kind))
			else:
				refused[String(task.id)] = int(refused.get(String(task.id), 0)) + 1
				if int(refused[String(task.id)]) >= 3:
					(bot.mem[bot.level].used as Dictionary)[String(task.id)] = true
					(bot.mem[bot.level].read as Dictionary)[String(task.id)] = true
			continue
		var room := bot._pick_room().get_slice("|", 0)      # ("room|the spot it was seen from")
		_doing = "room %s" % room
		if room != "":
			var here := bot._key_of(_me())
			var fl := bot._flood_from(here)
			var goal := here
			var bd := INF
			# into its middle, as the bot goes: the door alone shows a player little
			var cells: Array = bot._room_cells.get(room, [])
			var mid := Vector3i.ZERO
			for k: Vector3i in cells:
				mid += k
			mid /= maxi(cells.size(), 1)
			for k: Vector3i in cells:
				var dm := Vector3(k - mid).length()
				if (fl.dist as Dictionary).has(k) and dm < bd:
					bd = dm
					goal = k
			if not await _walk({goal = goal, fl = fl, id = room, kind = "room"}):
				refused[room] = int(refused.get(room, 0)) + 1
				if int(refused[room]) >= 3:
					(bot.mem[bot.level].visited as Dictionary)[room] = true
			else:
				_see()
				(bot.mem[bot.level].visited as Dictionary)[room] = true
			continue
		if await _seek_foe():
			continue
		# another level with work left; two stairs in a row that brought nothing new are enough
		var known := _known()
		hops = 0 if known > known_at else hops + 1
		known_at = known
		var link := bot._pick_link() if hops <= 2 + 2 * (plan.levels as Array).size() else ""
		_doing = "link %s" % link
		if link != "":
			var fl2 := bot._flood_from(bot._key_of(_me()))
			var g2 := bot._near_key((sd.state(slot).built.link_points as Dictionary)[link] as Vector3i, fl2)
			if await _walk({goal = g2, fl = fl2, id = link, kind = "link"}):
				await _use(link, "link")
				await _descend()
				_enter()
				continue
		if not _let_be.is_empty() and again < 4:      # those he let be are all that is left: he turns to them again
			again += 1
			_let_be.clear()
			bot._hunted.clear()
			hops = 0
			await _step(30)
			continue
		if bot._nodes.size() < 50 and unstuck < 8:             # his memory of the ground knows only the spot under him: two steps aside
			unstuck += 1
			var sd_way := _me() + Vector3(sin(unstuck * TAU / 8.0), 0.0, cos(unstuck * TAU / 8.0)) * 2.2
			await _keys_to(sd_way, 0.4)
			await _step(20)
			bot._dirty = true
			bot._refresh()
			_enter()
			hops = 0
			(out.get_or_add("stepped_aside", []) as Array).append("%s: %d nodes" % [str(_me().snappedf(0.01)), bot._nodes.size()])
			continue
		out.ended = "stood_not_knowing"
		var shut := SiteDungeonPlay.closed_blockers(bot.save, bot.site_id, sd.state(slot).built).keys()
		var unseen: Array = []
		for li in (plan.levels as Array).size():
			for rid: String in ((plan.levels[li] as Dictionary).rooms as Dictionary).keys():
				if not bot.mem.has(li) or not ((bot.mem[li] as Dictionary).visited as Dictionary).has(rid):
					unseen.append(rid)
		# can a person get off the spot he stands on? W and the jump, eight ways, a second and a half each
		var far: Array = []
		var at0 := _me()
		for q in 8:
			var o := _me()
			Input.action_press(&"move_forward")
			for k in 90:
				p.look_at(o + Vector3(sin(q * TAU / 8.0), 0.0, cos(q * TAU / 8.0)) * 6.0)
				if k % 30 == 10:
					Input.action_press(&"jump")
				elif k % 30 == 14:
					Input.action_release(&"jump")
				await _step()
			Input.action_release(&"move_forward")
			far.append(snappedf(_me().distance_to(o), 0.1))
		out["stood_at"] = "%s in %s, nodes known %d, W and jump eight ways: %s m" % [str(at0.snappedf(0.01)), sd.room_at(slot, at0), bot._nodes.size(), str(far)]
		out["left_shut"] = "level %d shut %s, unseen %s, reach %s, links %s, state %s" % [bot.level, str(shut), str(unseen), str(bot._walk.get("reached_points", [])), str(bot._walk.get("reached_links", [])), str(bot.save.site_state(bot.site_id))]
		out["left_standing"] = p.foes().map(func(f: Dictionary) -> String: return "%s %.0f m off" % [String(f.name), (f.pos as Vector3).distance_to(_me())])
		break
	if _cleared():
		out.ended = "cleared"
		await _leave(plan)
		var t0b := p.toasts.size()
		if out.out_by_mouth:                       # ten seconds in the open: does anyone or anything speak of it?
			await p.frames(600)
			out["said_outside"] = p.toasts.slice(t0b).map(func(x: Dictionary) -> String: return String(x.text))
	elif out.ended == "":
		out.ended = "time"
	for i in range(toasts0, p.toasts.size()):
		var tx := String((p.toasts[i] as Dictionary).text)
		if tx.begins_with("You take") and (out.found as Array).size() < 12:
			(out.found as Array).append(tx.left(160))
	out.toasts = p.toasts.size() - toasts0
	var items1 := p.items()
	var gained := {}
	for k: Variant in items1.keys():
		if int(items1[k]) > int(items0.get(k, 0)):
			gained[str(k)] = int(items1[k]) - int(items0.get(k, 0))
	out["gained"] = gained
	out["purse"] = [purse0, p.purse()]
	_finish(kind, size, tier, plan)


## A blow of his that landed: counted by whom it hit, with what it did.
func _landed(hit: Dictionary) -> void:
	var h: Dictionary = out.get_or_add("hits", {})
	var row: Array = h.get_or_add(String(hit.get("target_name", "")), [0, 0.0])
	row[0] = int(row[0]) + 1
	row[1] = snappedf(float(row[1]) + float(hit.get("damage", 0.0)), 0.1)


## A blow at him: how it was answered (blocked, parried, dodged, missed, hit, guard_break) and what it cost him.
func _struck(ev: Dictionary) -> void:
	var h: Dictionary = out.get_or_add("struck", {})
	var how := String(ev.get("result", "")) + ("+caught" if bool(ev.get("counter", false)) else "")
	var row: Array = h.get_or_add(how, [0, 0.0])
	row[0] = int(row[0]) + 1
	row[1] = snappedf(float(row[1]) + float(ev.get("hp_lost", 0.0)), 0.1)
	var bl := _boss_live()
	if bl != null and bl.boss_id == String(ev.get("attacker_id", "")) and bl.best != null:
		var brec := bl.boss_rec()
		var cur: Dictionary = bl._cur
		(boss_log.blows as Array).append([String(cur.get("stroke", "")) if String(cur.get("stroke", "")) != "" else (String(cur.get("sig", "")) if String(cur.get("sig", "")) != "" else "plain"),
			String(cur.get("read", "")), snappedf(bl.best.sim_time - float(brec.get("windup_at", bl.best.sim_time)), 0.01), how, snappedf(float(ev.get("hp_lost", 0.0)), 0.1), snappedf(float(brec.get("reel_t", 0.0)), 0.01)])
	if OS.get_environment("REALM_PLAY_BLOWS") == "1":
		var a := p.v.player_actor
		print("PLAY_BLOW %s %s lost %.0f, health %.0f, he: state %d, wind %.0f, guard %s" % [String(ev.get("attacker_name", "")), how, float(ev.get("hp_lost", 0.0)), a.hp, int(a.fsm.state), a.vitals.stamina, str(Input.is_action_pressed(&"block"))])


## How much of the place he knows and has done: rooms seen, packs slain, things opened.
func _known() -> int:
	var st := bot.save.site_state(bot.site_id)
	var n := 0
	for k: String in ["packs_slain", "rewards_looted", "locks_opened", "secrets_opened", "oneways_opened"]:
		n += (st.get(k, []) as Array).size()
	for lv: Variant in bot.mem.keys():
		n += ((bot.mem[lv] as Dictionary).visited as Dictionary).size()
	return n


func _cleared() -> bool:
	return int(bot.save.site_state(bot.site_id).get("cleared", 0)) == 1


func _enter() -> void:
	bot.level = int(sd.state(slot).level)
	var best: Variant = sd.state(slot).get("bestiary", null)
	if best is DungeonBestiary and not (best as DungeonBestiary).combat_hit.is_connected(_landed):
		(best as DungeonBestiary).combat_hit.connect(_landed)
		(best as DungeonBestiary).enemy_attack_resolved.connect(_struck)
	if not bot.mem.has(bot.level):
		bot.mem[bot.level] = {visited = {}, peeked = {}, used = {}, searched = {}, spotted = {}, read = {}, dead_ends = {}}
	bot._dirty = true
	bot._refresh()
	_see()


## The room he stands in is a room he has seen; what shows itself there he notices as the steady bot does.
func _see() -> void:
	var r := sd.room_at(slot, _me())
	if r != "" and (bot.mem[bot.level].visited as Dictionary).has(r):
		bot._cur_room = r
	if r == "" or (bot.mem[bot.level].visited as Dictionary).has(r):
		return
	bot._cur_room = ""
	bot._enter_room(r)
	last_progress = frames_below


func _descend() -> void:
	var t := Time.get_ticks_msec()
	await p.frames(2)
	while SiteDescent.is_waiting(p.v) and Time.get_ticks_msec() - t < 180000:
		await p.frames(1)
	await p.frames(20)


## Along the way to `task.goal` with W held. False when the keys could not bring him there. A fight on the way ends it.
func _walk(task: Dictionary) -> bool:
	var path: Array = bot._path_to(task.fl, task.goal)
	var defeats := int(p.v.get(&"_defeat_seq"))
	var i := 0
	while i < path.size():
		i = mini(i + 3, path.size())
		var to := bot._world_of(bot._nodes[path[i - 1]])
		if not await _keys_to(to, 0.45 if i == path.size() else 0.9):
			# he cut a corner: the same three steps again, one at a time; when that fails too, something stands in the way
			var fine := true
			for k in range(maxi(0, i - 4), i):
				if not await _keys_to(bot._world_of(bot._nodes[path[k]]), 0.3):
					fine = false
					break
			for side: float in [0.8, -0.8, 1.4, -1.4]:      # QA: round what he stands against (a pit prop held him for a minute)
				if fine:
					break
				var off := to - _me()
				off = Vector3(-off.z, 0.0, off.x).normalized() * side - Vector3(off.x, 0.0, off.z).normalized() * 0.3
				await _keys_to(_me() + off, 0.2)
				fine = await _keys_to(to, 0.45)
			if not fine:
				out["blocked"] = int(out.get("blocked", 0)) + 1
				return false
		if int(p.v.get(&"_defeat_seq")) != defeats or not p.v._in_dungeon:
			return false
		if not _leaving and _near_foe(9.0):      # (on his way out he passes whoever he let be)
			return String(task.kind) == "foe"
	return true


func _keys_to(to: Vector3, stop: float) -> bool:
	Input.action_press(&"move_forward")
	var best := INF
	var since := 0
	var jumped := false
	var ok := false
	for _i in 900:
		var d := Vector2(to.x - _me().x, to.z - _me().z).length()
		if d <= stop:
			ok = true
			break
		if d < best - 0.05:
			best = d
			since = 0
		since += 1
		# something waist-high in the way, a pit, a pool's rim: he jumps at it
		if since > 20 and p.v.player_actor.in_water:
			Input.action_press(&"jump")                # in the water the key is held against the bank (SwimController)
			jumped = true
		elif since > 20 and since % 24 == 0:
			Input.action_press(&"jump")
			jumped = true
		elif since % 24 == 3:
			Input.action_release(&"jump")
		if since > (240 if jumped and _me().y < to.y - 0.25 else 120) or not p.v._in_dungeon:
			break
		p.look_at(to)
		await _step()
	Input.action_release(&"move_forward")
	Input.action_release(&"jump")
	if jumped:
		out["jumps"] = int(out.get("jumps", 0)) + 1
		if ok:
			out["jumped_over"] = int(out.get("jumped_over", 0)) + 1
	if not ok:
		out.step_fallbacks = int(out.step_fallbacks) + 1
		if int(out.step_fallbacks) <= 12:
			var a := p.v.player_actor
			print("PLAY_STUCK in %s at %s, wants %s (%.2f m, %.2f up), on floor %s, wall %s, busy %s, water %s, %s" % [sd.room_at(slot, _me()), _me(), to, Vector2(to.x - _me().x, to.z - _me().z).length(),
				to.y - _me().y, str(a.is_on_floor()), str(a.is_on_wall()), str(a.fsm.is_busy()), str(a.in_water), _doing])
			_profile(to)
			var hits: Array = []
			for ci in a.get_slide_collision_count():
				var kc := a.get_slide_collision(ci)
				hits.append("%s %s" % [str((kc.get_collider() as Node).name) if kc.get_collider() is Node else "?", str(kc.get_normal().snapped(Vector3.ONE * 0.01))])
			var by: Array = []
			for f: Dictionary in p.foes():
				if (f.feet as Vector3).distance_to(_me()) < 4.0:
					by.append("%s %.1f m %s" % [String(f.name), (f.feet as Vector3).distance_to(_me()), String(f.get("state", ""))])
			print("PLAY_AGAINST %s; near him: %s" % [str(hits), str(by)])
	return ok


## A puzzle whose things stand in the room (country's tree, 24 December): when the clues are read he does what they say: up to the
## thing by keys, looks at it, reads the words, E. The order is the puzzle's own way (SitePuzzleHands.way_from), what a player who has
## understood the clue would do. Every pair of words and answer is written down.
func _by_hand(pid: String) -> void:
	var st := sd.puzzle_stage(slot)
	if st == null or not st.has_puzzle(pid):
		return
	var pz := SiteLive.puzzle_of(bot.plan, pid)
	var log: Array = out.get_or_add("by_hand", [])
	if not bool(bot.call(&"_clues_known", pz)):
		log.append("%s: its clues are not all read yet" % String(pz.get("family", "")))
		_again[pid] = int(_again.get(pid, 0)) + 1
		if int(_again[pid]) <= 3:                  # AUDIT_11: he came back for ever; after three times he leaves it, and it is written down why
			((bot.mem[bot.level] as Dictionary).read as Dictionary).erase("puzzle:" + pid)
		else:
			var told: Array = bot.save.slot_state(bot.pslot, bot.site_id).get("clues_read", [])
			var fl := bot._flood_from(bot._key_of(_me()))
			for c: Dictionary in pz.get("clues", []):
				var room := String(c.get("room", ""))
				var n := 0
				for k: Vector3i in bot._room_cells.get(room, []):
					n += int((fl.dist as Dictionary).has(k))
				print("PLAY_CLUE %s in %s (%s): room %s, level %s, he has been there %s, floor of it he can get to from here %d of %d cells; clue %s; read so far %s" % [pid, String(pz.get("room", "")), pz.family,
					room, str(c.get("level", "?")), str(((bot.mem[bot.level] as Dictionary).visited as Dictionary).has(room)), n, (bot._room_cells.get(room, []) as Array).size(), str(c).left(300), str(told)])
		return
	var s := st.state_of(pid)
	for step: Array in SitePuzzleHands.way_from(pz, s):
		var id := String(step[0])
		var at := st.thing_at(pid, id)
		if at == Vector3.INF:
			log.append("%s is not there" % id)
			return
		var done := false
		for a in 8:                                           # from the side he stands on first, then round it
			var side := (_me() - at) * Vector3(1, 0, 1)
			var ang := atan2(side.x, side.z) + a * TAU / 8.0
			if step[1] != Vector2.ZERO:
				ang = atan2((step[1] as Vector2).x, (step[1] as Vector2).y)
			await _keys_to(at + Vector3(sin(ang), 0, cos(ang)) * 0.9, 0.35)
			p.look_at(at)
			await _step(8)
			var words := p.hud_prompt()
			if _me().distance_to(at) < 2.2 and words != "" and String(sd.nearest_use(slot, _me(), 0, false, (at - _me()) * Vector3(1, 0, 1)).get("id", "")) == "h|%s/%s" % [pid, id]:
				var n := p.toasts.size()
				await p.key("E")
				await _step(20)
				log.append("%s: '%s' -> %s" % [id, words.get_slice("\n", 0).left(70), str(p.toasts.slice(n).map(func(x: Dictionary) -> String: return String(x.text).left(160)))])
				done = true
				break
		if not done:
			log.append("%s: NO WORDS for it from eight sides, he stands %.1f m off, HUD '%s'" % [id, _me().distance_to(at), p.hud_prompt()])
			return
		if bot.save.is_puzzle_solved(bot.site_id, pid):
			log.append("%s solved by hand" % String(pz.get("family", "")))
			return


## The ground before him toward `to`, a hand's breadth at a time: floor heights over his feet, the water, how he moves.
func _profile(to: Vector3) -> void:
	var a := p.v.player_actor
	var dir := Vector3(to.x - _me().x, 0.0, to.z - _me().z).normalized()
	var space := a.get_world_3d().direct_space_state
	var row: Array[String] = []
	for i in range(-4, 17):
		var at := _me() + dir * 0.1 * i
		var q := PhysicsRayQueryParameters3D.create(at + Vector3(0.0, 1.9, 0.0), at + Vector3(0.0, -2.0, 0.0))
		q.exclude = [a.get_rid()]
		var hit := space.intersect_ray(q)
		row.append("%.2f" % ((hit.position as Vector3).y - _me().y) if not hit.is_empty() else "-")
	var wy: float = a.swim_controller.query_water_y(_me()) if a.swim_controller != null else -INF
	print("PLAY_GROUND ahead, 0.1 m each from 0.4 behind: %s; water %.2f over his feet, swimming %s, speed %s, hero %.2f wide" % [" ".join(row), wy - _me().y, str(a.is_swimming), str(a.velocity.snapped(Vector3.ONE * 0.01)), RigActor.RADIUS * 2.0])


## E where the HUD shows words, and what came of it is his to find; no words, no key.
func _use(id: String, kind: String) -> void:
	await _step(6)
	var words := p.hud_prompt()
	if words == "":
		# round the spot, as a player does who expects something here
		for a in 6:
			var o := _me() + Vector3(sin(a * TAU / 6.0), 0.0, cos(a * TAU / 6.0)) * 0.5
			await _keys_to(o, 0.15)
			words = p.hud_prompt()
			if words != "":
				break
	var m: Dictionary = bot.mem[bot.level]
	if words == "":
		out.no_words = int(out.no_words) + 1
		(out.prompts as Dictionary)["(none) " + id.get_slice(":", 0)] = int((out.prompts as Dictionary).get("(none) " + id.get_slice(":", 0), 0)) + 1
		(m.used as Dictionary)[id] = true
		(m.read as Dictionary)[id] = true
		return
	(out.prompts as Dictionary)[words.get_slice("\n", 0).left(60)] = int((out.prompts as Dictionary).get(words.get_slice("\n", 0).left(60), 0)) + 1
	await p.key("E")
	await _step(8)
	if kind == "s":
		(m.read as Dictionary)[id] = true
		if id.begins_with("puzzle:"):
			out.puzzles_seen = int(out.puzzles_seen) + 1
			await _by_hand(id.substr(7))
			for _k in (0 if sd.puzzle_stage(slot) != null and sd.puzzle_stage(slot).has_puzzle(id.substr(7)) else 14):                          # the key alone: look, then strike it where it can be forced
				if bot.save.is_puzzle_solved(bot.site_id, id.substr(7)) or p.hud_prompt() == "":
					break
				await p.key("E")
				await _step(6)
			var pid := id.substr(7)
			var pz := SiteLive.puzzle_of(bot.plan, pid)
			var gave := bot.save.is_puzzle_solved(bot.site_id, pid)
			(out.get_or_add("puzzle_log", []) as Array).append("%s: %s" % [String(pz.get("family", "")), "gave to the key" if gave else "the key does nothing more"])
			if not gave and _is("solve"):          # HARNESS: worked by code, for no key of a player's does it
				for act: Variant in SitePuzzleSolver.solve(pz).get("path", []):
					sd.use_s_point(slot, id, p.v.local_slot, String(act))
					await _step(10)
				(out.puzzle_log as Array).append("HARNESS solved it: %s" % str(bot.save.is_puzzle_solved(bot.site_id, pid)))
	elif kind == "point":
		(m.used as Dictionary)[id] = true
		if id.begins_with("secret:"):
			out.secrets = int(out.secrets) + 1
	if p.panel() != "":
		await p.close_all()
	last_progress = frames_below


func _near_foe(r: float) -> bool:
	for f: Dictionary in p.foes():
		if bool(f.get("aggro", false)) and (f.pos as Vector3).distance_to(_me()) < r and frames_below >= int(_let_be.get(String(f.id), 0)):
			return true
	return false


## The nearest foe left on this level, when nothing else is left to do.
func _seek_foe() -> bool:
	var fl := bot._flood_from(bot._key_of(_me()))
	for f: Dictionary in p.foes():
		var g := bot._key_of(f.feet as Vector3)
		var n := int(bot._hunted.get(String(f.id), 0))
		if n < 3 and (fl.dist as Dictionary).has(g):
			bot._hunted[String(f.id)] = n + 1
			await _walk({goal = g, fl = fl, id = String(f.id), kind = "foe"})
			return true
	return false


## Fights whoever has come for him by mouse and guard: guards a tell he sees, dodges the colour no guard holds, strikes
## when nobody's blow is on its way, drinks when he is low. True when there was a fight.
func _fight() -> bool:
	if not _near_foe(9.0):
		return false
	out.fights = int(out.fights) + 1
	var a := p.v.player_actor
	var defeats := int(p.v.get(&"_defeat_seq"))
	var guard := false
	var quiet := 0
	var start := frames_below
	var swings0 := int(out.swings)
	var last_foe := ""
	var tried_drink := 0
	var near_best := INF
	var stuck_n := 0
	var waited := 0
	while frames_below - start < 60 * 150:
		if a.downed_t >= 0.0 or int(p.v.get(&"_defeat_seq")) != defeats or not p.v._in_dungeon:
			break
		var tgt := {}
		var td := INF
		var threat := {}
		var coming := false                        # somebody near has begun a blow: no swing is started into it
		for f: Dictionary in p.foes():
			if not bool(f.get("aggro", false)) or frames_below < int(_let_be.get(String(f.id), 0)):
				continue
			var d := (f.feet as Vector3).distance_to(a.global_position)
			if d < td:
				td = d
				tgt = f
			if DungeonBestiary.telegraph_shown(f) and d < 5.0:
				var left := float(f.windup_sec) * (1.0 - float(f.windup_frac))
				if left < (0.4 if style in ["guard", "swing"] else (0.1 if style == "parry" and not bool(f.get("heavy", false)) else 0.25)):
					threat = f
				elif left < 0.85 and d < 3.5:
					coming = true
		if tgt.is_empty() or td > 14.0:
			quiet += 1
			if quiet > 30:
				break
			await _step()
			continue
		quiet = 0
		last_foe = String(tgt.name)
		# a gaze about to land: he turns his back to it (as the words on the HUD say)
		var stare := {}
		for f: Dictionary in p.foes():
			if float(f.get("gaze_s", 0.0)) > 0.0 and float(f.gaze_s) < 0.6:
				stare = f
		if not stare.is_empty():
			Input.action_release(&"move_forward")
			p.look_at(a.global_position * 2.0 - (stare.feet as Vector3))
			Input.action_press(&"move_forward")          # (the body turns where it walks)
			await _step(2)
			Input.action_release(&"move_forward")
			out.gazes = int(out.get("gazes", 0)) + 1
			continue
		if threat.is_empty() and await _break_ward():
			continue
		if not threat.is_empty():
			Input.action_release(&"move_forward")
			p.look_at(threat.feet as Vector3)
			if bool(threat.get("heavy", false)) or style == "dodge":
				Input.action_release(&"block")
				guard = false
				Input.action_press(&"dodge")
				await _step(2)
				Input.action_release(&"dodge")
				await _step(14)
			elif not guard:
				Input.action_press(&"block")
				guard = true
				out.guards = int(out.guards) + 1
			await _step()
			continue
		if guard and (style != "guard" or td > 4.0):
			Input.action_release(&"block")
			guard = false
		if a.hp < a.max_hp * 0.35 and tried_drink < 2 and int(out.drinks) < 40:      # two tries with nothing left are enough
			Input.action_release(&"move_forward")
			var h0 := a.hp
			for down: bool in [true, false]:
				var ev := InputEventAction.new()          # (the scene hears the key as an event, not as a state)
				ev.action = &"use_quick_item"
				ev.pressed = down
				Input.parse_input_event(ev)
				await _step(2)
			await _step(40)
			tried_drink += 1
			if a.hp > h0 + 1.0:
				out.drinks = int(out.drinks) + 1
				tried_drink = 0
		p.look_at(tgt.feet as Vector3)
		if td > 1.7 + float(tgt.get("radius", 0.4)) * 0.5:
			# straight at him; when that brings him no nearer (a tomb between them), round it by the way he knows
			stuck_n = 0 if td < near_best - 0.05 else stuck_n + 1
			near_best = minf(near_best, td) if stuck_n > 0 else td
			if stuck_n > 45:
				stuck_n = 0
				near_best = INF
				Input.action_release(&"move_forward")
				bot._dirty = true
				bot._refresh()
				var fl := bot._flood_from(bot._key_of(_me()))
				var g := bot._key_of(tgt.feet as Vector3)
				if not (fl.dist as Dictionary).has(g):
					out["out_of_reach"] = int(out.get("out_of_reach", 0)) + 1
					_let_be[String(tgt.id)] = frames_below + 1800
					break                                   # nobody he can get at: on with the place
				var path: Array = bot._path_to(fl, g)
				for i in range(3, mini(path.size(), 13), 3):
					if not await _keys_to(bot._world_of(bot._nodes[path[i - 1]]), 0.7):
						break
				continue
			Input.action_press(&"move_forward")
			await _step()
		elif coming or (style != "swing" and not (String(tgt.get("state", "")) in ["recover", "staggered"]) and waited < 150):
			# guard first: he stands behind it until the foe has struck and stands open (or for two and a half seconds)
			Input.action_release(&"move_forward")
			if style == "guard" and not guard:
				Input.action_press(&"block")
				guard = true
				out.guards = int(out.guards) + 1
			waited += 1
			await _step()
		else:
			Input.action_release(&"move_forward")
			if guard:
				Input.action_release(&"block")
				guard = false
				await _step(2)
			waited = 0
			await p.click_left(3)
			frames_below += 4
			out.swings = int(out.swings) + 1
			var bk := "bare|" + String(tgt.id)                    # blows since this foe last lost health
			if float(tgt.hp) < float(_bare.get(bk + "|hp", INF)):
				_bare[bk] = 0
			_bare[bk] = int(_bare.get(bk, 0)) + 1
			_bare[bk + "|hp"] = float(tgt.hp)
			if int(_bare[bk]) >= 14:
				var why: Array = []
				for lift: float in [0.4, 1.0, 1.6]:
					var q := PhysicsRayQueryParameters3D.create(a.global_position + Vector3(0, lift, 0), (tgt.feet as Vector3) + Vector3(0, lift, 0))
					q.exclude = [a.get_rid()]
					var hit := a.get_world_3d().direct_space_state.intersect_ray(q)
					why.append("%.1f m up: %s" % [lift, "nothing" if hit.is_empty() else "%s/%s at %.2f m" % [(hit.collider as Node).get_parent().name, (hit.collider as Node).name, (hit.position as Vector3).distance_to(q.from)]])
				var line := "%s, %.2f m off, state %s, %.0f of %.0f: 14 blows and no harm done; between them %s; he at %s, it at %s; HUD '%s'" % [String(tgt.name), td, str(tgt.state), float(tgt.hp), float(tgt.max_hp), str(why), str(a.global_position.snappedf(0.01)), str((tgt.feet as Vector3).snappedf(0.01)), p.hud_prompt().get_slice("\n", 0)]
				print("PLAY_NOHARM " + line)
				(out.get_or_add("no_harm", []) as Array).append(line)
				_let_be[String(tgt.id)] = frames_below + 3600
				_bare[bk] = 0
				break
			if int(out.swings) % 25 == 0:
				print("PLAY_SWING %d at %s %.2f m (%.2f up), health %.0f of %.0f, state %s, he: busy %s, wind %.0f, in water %s; landed %s" % [int(out.swings), String(tgt.name), td, (tgt.feet as Vector3).y - a.global_position.y,
					float(tgt.hp), float(tgt.max_hp), str(tgt.state), str(a.fsm.is_busy()), a.vitals.stamina, str(a.get("in_water")), str(out.get("hits", {}))])
			await _step(10)
	Input.action_release(&"move_forward")
	Input.action_release(&"block")
	if int(out.swings) == swings0 and frames_below - start > 300:      # five seconds without a blow: he lets them be
		for f: Dictionary in p.foes():
			if (f.pos as Vector3).distance_to(_me()) < 14.0:
				_let_be[String(f.id)] = frames_below + 1800
	if a.downed_t >= 0.0 or int(p.v.get(&"_defeat_seq")) != defeats:
		out.falls = int(out.falls) + 1
		(out.killed_by as Array).append(last_foe)
		var t := 0
		while (a.downed_t >= 0.0 or p.v._in_dungeon) and t < 3600:
			await p.frames(1)
			t += 1
		await p.frames(60)
	last_progress = frames_below
	return true


## A boss behind his ward: the nearest stone that holds it, by W and E. True when he went for one.
func _break_ward() -> bool:
	var bl := bot.boss_live()
	if bl == null or bl.fight == null or not bl.fight.warded or not bl.engaged or bl.finished:
		return false
	var fl := bot._flood_from(bot._key_of(_me()))
	var goal := Vector3i(-999, -999, -999)
	var bd := INF
	var pts: Dictionary = bl.use_points()
	for id: String in pts.keys():
		if not id.begins_with("anchor:"):
			continue
		var g := bot._key_of(pts[id] as Vector3)
		if (fl.dist as Dictionary).has(g) and float(fl.dist[g]) < bd:
			bd = float(fl.dist[g])
			goal = g
	if goal.x == -999:
		return false
	var path: Array = bot._path_to(fl, goal)
	var i := 0
	while i < path.size():
		i = mini(i + 3, path.size())
		if not await _keys_to(bot._world_of(bot._nodes[path[i - 1]]), 0.45 if i == path.size() else 0.9):
			return false
	await _step(3)
	if p.hud_prompt() == "":
		return false
	(out.prompts as Dictionary)["(ward)"] = int((out.prompts as Dictionary).get("(ward)", 0)) + 1
	await p.key("E")
	await _step(4)
	return true


## After a fall he walks back to the mouth he woke by and goes in again.
func _back_in(ent: Dictionary) -> bool:
	var m: Vector2 = ent["mouth"]
	if p.v._is_any_modal_open():
		await p.close_all()
	if Vector2(_me().x, _me().z).distance_to(m) > 60.0:
		print("PLAY_OUTSIDE woke %.0f m from the mouth" % Vector2(_me().x, _me().z).distance_to(m))
		return false
	var t0 := Time.get_ticks_msec()
	while p.v.world.is_held(p.v.player_actor) and Time.get_ticks_msec() - t0 < 300000:      # (the veil is up: he waits)
		await p.frames(1)
	await p.go(Vector3(m.x, 0.0, m.y), 1.0, false)
	p.look_at(Vector3((ent["pos"] as Vector2).x, 0.0, (ent["pos"] as Vector2).y))
	await p.frames(10)
	await p.key("E")
	await _descend()
	if not p.v._in_dungeon:
		print("PLAY_OUTSIDE %.1f m from the mouth, held %s, words '%s', panel '%s', waiting %s" % [Vector2(_me().x, _me().z).distance_to(m), str(p.v.world.is_held(p.v.player_actor)),
			p.hud_prompt().replace("\n", " / "), p.panel(), str(SiteDescent.is_waiting(p.v))])
		return false
	_enter()
	bot._hunted.clear()                        # he looks for them all again
	bot._tries.clear()
	return true


## The one thing left on the boss's body, by W and E.
func _take_trophy() -> void:
	var bl := bot.boss_live()
	if bl == null or not bl.use_points().has("trophy"):
		return
	bot._dirty = true
	bot._refresh()
	var at: Vector3 = bl.use_points()["trophy"]
	var fl := bot._flood_from(bot._key_of(_me()))
	var g := Vector3i(-999, -999, -999)
	var bd := INF
	for k: Vector3i in (fl.dist as Dictionary).keys():
		var d := bot._world_of(bot._nodes[k]).distance_to(at)
		if d < bd:
			bd = d
			g = k
	if bd > 1.0 or not await _walk({goal = g, fl = fl, id = "trophy", kind = "point"}):
		out["trophy"] = "could not get to it (%.1f m)" % bd
		return
	await _step(6)
	var words := p.hud_prompt()
	if words != "":
		await p.key("E")
		await _step(30)
	out["trophy"] = words if not bl.use_points().has("trophy") else "still there after: " + words


## After the clear: the kind's way out from the boss room if he can reach it, then out by the mouth.
var _leaving := false
var _again := {}


func _leave(plan: Dictionary) -> void:
	var t0 := frames_below
	_leaving = true
	if sd.state(slot).is_empty() or not p.v._in_dungeon:
		out.out_by_mouth = not p.v._in_dungeon
		return
	await _take_trophy()
	var lid := String(((plan.get("mission", {}) as Dictionary).get("way_out", {}) as Dictionary).get("link", ""))
	bot._dirty = true
	bot._refresh()
	var lps: Dictionary = (sd.state(slot).built as Dictionary).get("link_points", {})
	if lid != "" and lps.has(lid) and not sd.link_target(slot, lid).is_empty():
		var fl := bot._flood_from(bot._key_of(_me()))
		var g := bot._near_key(lps[lid] as Vector3i, fl)
		if g != Vector3i(-999, -999, -999) and await _walk({goal = g, fl = fl, id = lid, kind = "link"}):
			await _step(6)
			out["way_out_prompt"] = p.hud_prompt()
			await p.key("E")
			await _descend()
			out.way_out = int(sd.state(slot).level) == 0
			_enter()
	for _up in 6:                              # AUDIT_10: up again by the stairs he came down by, level by level, by W and E
		if sd.state(slot).is_empty() or not p.v._in_dungeon or int(sd.state(slot).level) == 0:
			break
		var lv_was := int(sd.state(slot).level)
		bot._dirty = true
		bot._refresh()
		var pts: Dictionary = (sd.state(slot).built as Dictionary).get("link_points", {})
		var went := false
		for id: Variant in pts:
			var tg: Dictionary = sd.link_target(slot, String(id))
			var f3 := bot._flood_from(bot._key_of(_me()))
			var g3 := bot._near_key(pts[id] as Vector3i, f3)
			print("PLAY_LEAVE level %d, link %s -> %s, reached %s" % [lv_was, id, str(tg).left(160), str(g3 != Vector3i(-999, -999, -999))])
			if g3 == Vector3i(-999, -999, -999) or not await _walk({goal = g3, fl = f3, id = String(id), kind = "link"}):
				continue
			await _step(6)
			var w3 := p.hud_prompt()
			await p.key("E")
			await _descend()
			print("PLAY_LEAVE '%s' -> level %s, in the dungeon %s" % [w3, str(sd.state(slot).get("level", "?")), str(p.v._in_dungeon)])
			if not p.v._in_dungeon:
				out.out_by_mouth = true
				return
			_enter()
			if int(sd.state(slot).level) < lv_was:
				went = true
				break
		if not went:
			break
	bot._dirty = true
	bot._refresh()
	var fl2 := bot._flood_from(bot._key_of(_me()))
	# the reached spot nearest to where the mouth set him down
	var mouth := sd.entry_world(slot)
	var g2 := bot._key_of(mouth)
	var gd := INF
	for k: Vector3i in (fl2.dist as Dictionary).keys():
		var dm := bot._world_of(bot._nodes[k]).distance_to(mouth)
		if dm < gd:
			gd = dm
			g2 = k
	if gd < 3.0 and await _walk({goal = g2, fl = fl2, id = "mouth", kind = "room"}):
		await _step(6)
		out["mouth_out_prompt"] = p.hud_prompt()
		await p.key("E")
		await p.frames(60)
	out.out_by_mouth = not p.v._in_dungeon
	out["out_s"] = roundi((frames_below - t0) / 60.0)


func _finish(kind: String, size: String, tier: int, plan: Dictionary) -> void:
	var rooms := 0
	var seen := 0
	for L: Dictionary in plan.levels:
		rooms += (L.rooms as Dictionary).size()
	if bot != null:
		for lv: Variant in bot.mem.keys():
			seen += ((bot.mem[lv] as Dictionary).visited as Dictionary).size()
		var st: Dictionary = bot.save.site_state(bot.site_id)
		out["boss_slain"] = int(st.get("boss_slain", 0)) == 1
		out["secrets_opened"] = (st.get("secrets_opened", []) as Array).size()
		out["puzzles_solved"] = (st.get("puzzles_solved", []) as Array).size() if st.get("puzzles_solved") is Array else 0
	out["kind"] = kind
	out["style"] = style
	out["world"] = int(_arg("world", "1"))
	out["slot"] = slot
	out["boss"] = boss_log
	out["defeat"] = str(p.v.get(&"last_defeat")).left(300)
	out["size"] = SiteSize.band(plan)          # the size that was built
	out["tier"] = tier
	out["levels"] = (plan.levels as Array).size()
	out["rooms"] = "%d/%d" % [seen, rooms]
	out["minutes"] = snappedf(frames_below / 3600.0, 0.1)
	out["errors"] = p.trap.count
	out["error_lines"] = p.trap.lines.slice(0, 3)
	print("PLAY_ROW " + JSON.stringify(out))
	p.finish()
	quit(0)


func _tr(t: String) -> void:
	if trace:
		print("[%d ms, frame %d] %s" % [Time.get_ticks_msec(), frames_below, t])
