extends SceneTree
## Cloud DB play, item 1 (docs/cloud/db/PLAY.md): a site dungeon played from door to door by keys, one kind and size a
## run. New Journey by its buttons (QA's driver, game/tests/qa/qa_play_lib.gd), then W with the camera turned, the mouse
## buttons for blow and guard, Space's dodge, the quick item, and E only where the HUD shows words.
## What is not a player's: the kind and size asked for are put behind the region's first mouth (the region of one seed
## has three sites), he is set down fifteen metres from it, and where to go next is chosen by the proof bot's memory
## of rooms seen (DelveBot: nearest thing seen and not used, else the nearest room not seen). His hero is New Journey's
## own, at any tier.
##   godot --headless --fixed-fps 60 --path game --script res://world/dungeons/db/tools/run_db_play.gd -- \
##     --kind=crypt --size=den --tier=1 [--cap=<minutes played below, 25>] [--seed=11] [--style=guard|swing]
##   ... -- --place=bearers_fire [--whole]      a place SiteComposer laid out, where it stands in the journey (SiteMade), nothing put behind
##     its mouth and nobody set down before it: he asks Marta for rumours, walks out of the village by the roads with W, goes down,
##     through it to its lord, and out. --whole: his health is given back all the while (the way is asked, not the fight).
##   ... -- --site=site_12 --seed=1 [--whole]   the place behind that mouth of that world, as the journey has it; he is set down before the mouth.
## Prints one line PLAY_ROW {json}.

const QP := preload("res://tests/qa/qa_play_lib.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")

var p: QP
var bot: DelveBot
var sd: ValleySiteDungeons
var slot := 1
var frames_below := 0
var last_progress := 0
var _doing := ""
var whole := false                # --whole
var style := "guard"               # --style=: "guard" waits behind his guard for the opening, "swing" strikes whenever nothing is on its way
const SLOW_MS := 200
var _was := [0, 0]                 # when the last frame below was over, and what the proof bot had thought by then
var slow_game: Array = []          # the long frames with the bot's thinking taken off (ms)
var _ward_again := 0               # frames_below from which he looks for a way to the ward's stone or bowl again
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
		(spin as SpinBox).value = int(_arg("seed", "1")) if _arg("place") + _arg("site") != "" else 1      # (a place that stands in the journey is asked of the world named)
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


## What the proof bot has spent on its map and its ways so far (ms): that is the tool's and no player ever waits for it.
func _own_ms() -> int:
	return 0 if bot == null else int(bot.prof.get("refresh", 0)) + int(bot.prof.get("flood", 0))


func _step(n := 1) -> void:
	for _i in n:
		await p.frames(1)
		frames_below += 1
		var own := _own_ms()
		var took := Time.get_ticks_msec() - int(_was[0])
		if int(_was[0]) > 0 and took - (own - int(_was[1])) > SLOW_MS:
			slow_game.append(took - (own - int(_was[1])))
			print("PLAY_SLOW %d ms between two frames, %d of them this tool's own search for ways; %s" % [took, own - int(_was[1]), sd.room_at(slot, _me()) if sd != null else ""])
		_was = [Time.get_ticks_msec(), own]
		if whole and p.v.player_actor.downed_t < 0.0:
			p.v.player_actor.vitals.hp = p.v.player_actor.vitals.max_hp
		if frames_below % 600 == 0:
			print("PLAY_AT %.1f min (%d s of real time, frame %.0f ms, physics %.0f ms) level %d, %s, health %.0f, swings %d, falls %d" % [frames_below / 3600.0, Time.get_ticks_msec() / 1000,
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
				bot.level if bot != null else -1, sd.room_at(slot, _me()) if sd != null else "", p.v.player_actor.hp, int(out.swings), int(out.falls)])


func _run() -> void:
	style = _arg("style", "guard")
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
	var place := _arg("place")
	var at_site := _arg("site")                       # --site=site_12: the place that stands there in the world of --seed, as it is, from its mouth
	whole = OS.get_cmdline_user_args().has("--whole")
	var since := Time.get_ticks_msec()               # (on a slow machine the country is still being laid when the first frames are over)
	while vw.region != null and vw.region.design.entrances.is_empty() and Time.get_ticks_msec() - since < 240000:
		await p.frames(10)
	print("PLAY_MOUTHS after %d s: %s" % [(Time.get_ticks_msec() - since) / 1000, (vw.region.design.entrances.map(func(e: Dictionary) -> String: return "%s %s" % [e["plan_site"], e.get("made", "")]) if vw.region != null else "no country")])
	for e: Dictionary in vw.region.design.entrances if vw.region != null else []:
		if String(e["plan_site"]) == at_site if at_site != "" else (int(e["slot"]) == slot if place == "" else String(e.get("made", "")).contains(place)):
			ent = e
	if ent.is_empty():
		var d := vw.region.design if vw.region != null else null
		print("PLAY_FAIL no mouth: country number %s, plan's own %s, the switch %d, entrances %s" % ["-" if d == null else str(d.country_rev), "-" if d == null else str(d.plan.get("country_rev", "unsaid")),
			RegionSwitch.number(), [] if d == null else d.entrances.map(func(e: Dictionary) -> String: return "%s %s %s" % [e.get("slot"), e.get("poi"), e.get("made", "")])])
		quit(1)
		return
	if place != "":
		slot = int(ent["slot"])
		await _hear()
		if _arg("map") != "":                 # (in a window) what she said, and the light it left on his map, as pictures; no walk
			await p.frames(60)
			await p.key("M")
			await p.frames(90)
			await _picture("near")
			for b: Node in root.find_children("*", "Button", true, false):
				if (b as Button).is_visible_in_tree() and (b as Button).text.to_lower() == "whole country":
					(b as Button).pressed.emit()
			await p.frames(90)
			await _picture("map")
			p.finish()
			quit(0)
			return
	slot = int(ent["slot"])
	# the kind and size asked for, behind this mouth
	var roster: Dictionary = p.v.session.ensure_site_dungeon_roster(vw.region.design.plan)
	var sid := ""
	for id: Variant in (roster.slots_by_site_id as Dictionary).keys():
		if int(roster.slots_by_site_id[id]) == slot:
			sid = String(id)
	var plan: Dictionary = (roster.plans_by_site_id as Dictionary).get(sid, {})
	var rec := SiteDungeonRecord.from_dict({site_id = sid, seed = 7000 + int(_arg("seed", "11")) * 131, kind = kind, tier = tier, size = size})
	rec["size"] = size                         # (from_dict keeps no size; a record's own size wins: SiteSize.band_of)
	if place == "" and at_site == "":
		plan = SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))
		(roster.plans_by_site_id as Dictionary)[sid] = plan
		sd = vw.site_dungeons
		if sd != null:
			sd._drain(slot)
			sd.unmount(slot)
	# up to the mouth by W, down by E
	var m: Vector2 = ent["mouth"]
	var to_arch := ((ent["pos"] as Vector2) - m).normalized()
	if place == "":
		var from := m - to_arch * 15.0
		vw.teleport_player(p.v.player_actor, Vector3(from.x, vw.ground_y_at(from.x, from.y) + 0.4, from.y))
	else:
		await _by_road(vw.region.design, m)
	var t0 := Time.get_ticks_msec()
	while vw.is_held(p.v.player_actor) and Time.get_ticks_msec() - t0 < 300000:
		await p.frames(1)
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
	# the memory he chooses by
	var bw := DelveBotWorld.new()
	bw.session = p.v.session
	bw.site_dungeons = sd
	bw.region = RefCounted.new()
	var cfg := DelveBotRun.config()
	bot = DelveBot.new(bw, sid, "steady", cfg, {}, 5)
	bot.plan = plan
	bot.slot = slot
	bot.hero = p.v.player_actor
	var toasts0 := p.toasts.size()
	var cap := int(float(_arg("cap", "25")) * 3600.0)
	var refused := {}
	_enter()
	var hops := 0
	var again := 0
	var known_at := -1
	var idle_n := 0
	var idle_at := -1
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
		bot._refresh()
		_see()
		var task := bot._next_task()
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
		var room := bot._pick_room()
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
		out.ended = "stood_not_knowing"
		out["left_standing"] = p.foes().map(func(f: Dictionary) -> String: return "%s %.0f m off" % [String(f.name), (f.pos as Vector3).distance_to(_me())])
		break
	if _cleared():
		out.ended = "cleared"
		await _leave(plan)
	elif out.ended == "":
		out.ended = "time"
	for i in range(toasts0, p.toasts.size()):
		var tx := String((p.toasts[i] as Dictionary).text)
		if tx.begins_with("You take") and (out.found as Array).size() < 12:
			(out.found as Array).append(tx.left(160))
	out.toasts = p.toasts.size() - toasts0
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
			if not fine:
				out["blocked"] = int(out.get("blocked", 0)) + 1
				return false
		if int(p.v.get(&"_defeat_seq")) != defeats or not p.v._in_dungeon:
			return false
		if _near_foe(9.0):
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
		if p.v.hud_orchestrator != null and p.v.hud_orchestrator.is_dialogue_open():      # somebody has spoken to him on the way: he hears it out, and goes on
			Input.action_release(&"move_forward")
			Input.action_release(&"jump")
			await _hears_out()
			Input.action_press(&"move_forward")
			best = INF
			since = 0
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
	return ok


## A talk that somebody else began: what stands on it is printed as the screen shows it, and it is closed by the key a player closes it with.
func _hears_out() -> void:
	await _step(30)
	var o := p.v.hud_orchestrator
	var page: Variant = o.get(&"_connected_dialogue")
	var words: Array = []
	if page is Node and is_instance_valid(page):
		for n: Node in (page as Node).find_children("*", "Control", true, false):
			if (n as Control).is_visible_in_tree() and (n is Label or n is RichTextLabel or n is Button) and String(n.get(&"text")).strip_edges() != "":
				words.append(String(n.get(&"text")).strip_edges().left(240).replace("\n", " "))
	var left := await p.close_all()
	out["spoken_to"] = int(out.get("spoken_to", 0)) + 1
	print("PLAY_SPOKEN_TO at %s: %s | closed by the key: %s" % [_me(), str(words), str(left != 99 and not o.is_dialogue_open())])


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
		if id.begins_with("thing:") and id.ends_with("/key0"):      # the key of a lock on another level: he remembers the lock, and goes back to it
			var pid := id.substr(6).get_slice("/", 0)
			var st := sd.puzzle_stage(slot)
			var home := int(SiteLive.puzzle_of(bot.plan, pid).get("level", -1))
			var has: Array = st.state_of(pid).get("v", []) if st != null else []
			if not has.is_empty() and int(has[0]) != 0 and bot.mem.has(home):
				(bot.mem[home].read as Dictionary).erase("puzzle:" + pid)
				(bot.mem[home] as Dictionary).erase("seen_all_at")
			print("PLAY_KEY of %s, its lock on level %d: %s" % [pid, home, "in his hand" if not has.is_empty() and int(has[0]) != 0 else "not taken"])
		if id.begins_with("puzzle:"):
			out.puzzles_seen = int(out.puzzles_seen) + 1
			if _arg("place") + _arg("site") != "":      # (a place asked for by name is played by one who works its riddles out)
				await _riddle(id.substr(7))
			for _k in 14 if _arg("place") + _arg("site") == "" else 0:                          # the key alone: look, then strike it where it can be forced
				if bot.save.is_puzzle_solved(bot.site_id, id.substr(7)) or p.hud_prompt() == "":
					break
				await p.key("E")
				await _step(6)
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
		if n < 3 and not (fl.dist as Dictionary).has(g):          # (a lord on his seat sits above the floor: to the foot of it)
			var near := 2.5 * 16.0 / DelveBot.CO
			var seat := g
			for q: Vector3i in fl.dist:
				var off := Vector2(q.x - seat.x, q.z - seat.z).length()
				if off < near and absi(q.y - seat.y) * DelveBot.CY <= 24:
					near = off
					g = q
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
				if left < 0.4:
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
			if bool(threat.get("heavy", false)):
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
		elif coming or (style == "guard" and not (String(tgt.get("state", "")) in ["recover", "staggered"]) and waited < 150):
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


## A boss behind his ward: the nearest stone that holds it, or in his dark the bowl whose turn it is (the smallest that is cold, LordBowls),
## by W and E. True when he went for one. The ways are looked for only when there is something to go to, and not again at once: asked in
## every frame of a lord's dark they cost a third of a second each, and it was the tool, not the game (QA, 30 December).
func _break_ward() -> bool:
	var bl := bot.boss_live()
	if bl == null or bl.fight == null or not bl.fight.warded or not bl.engaged or bl.finished:
		return false
	var pts: Dictionary = bl.use_points()
	var ids: Array = pts.keys().filter(func(k: String) -> bool: return k.begins_with("anchor:"))
	if ids.is_empty():
		ids = pts.keys().filter(func(k: String) -> bool: return k.begins_with("bowl:"))
		ids.sort_custom(func(x: String, y: String) -> bool: return int(x.get_slice(":", 1)) < int(y.get_slice(":", 1)))
		ids = ids.slice(0, 1)
	if ids.is_empty() or frames_below < _ward_again:
		return false
	_ward_again = frames_below + 45
	var fl := bot._flood_from(bot._key_of(_me()))
	var goal := Vector3i(-999, -999, -999)
	var bd := INF
	for id: String in ids:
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
func _leave(plan: Dictionary) -> void:
	var t0 := frames_below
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
	out["size"] = SiteSize.band(plan)          # the size that was built
	out["tier"] = tier
	out["levels"] = (plan.levels as Array).size()
	out["rooms"] = "%d/%d" % [seen, rooms]
	out["minutes"] = snappedf(frames_below / 3600.0, 0.1)
	slow_game.sort()
	out["slow_frames"] = {n = slow_game.size(), worst_ms = slow_game.back() if not slow_game.is_empty() else 0}
	out["errors"] = p.trap.count
	out["error_lines"] = p.trap.lines.slice(0, 3)
	print("PLAY_ROW " + JSON.stringify(out))
	p.finish()
	quit(0)


# ------------------------------------------------------------------ a composed place, from the village (--place)

## Up to Marta by the keys, and "Rumours?" as often as she has something new: what she said, and the marks it left on his map.
func _hear() -> void:
	const MARTA := "marta_quillfeather"
	var a: ValleyResidents.Agent = p.v.ai_director.residents.agent(MARTA)
	var book := RumourBook.of(p.v.session)
	if a != null:
		for _try in 6:                          # she goes about her work
			out["to_marta"] = await p.go(a.pos, 1.3, false)
			if Vector2(a.pos.x - _me().x, a.pos.z - _me().z).length() < 1.8:
				break
		p.look_at(a.pos)
		await p.frames(4)
		await p.key("E")
		await p.frames(6)
		var talk := ValleyTalk.of(p.v)
		if talk.is_open() and talk.panel != null:
			for b: Button in talk.panel.choice_buttons():
				if String(b.get_meta(&"choice_id", "")) == "topic:rumours" and not b.disabled:
					b.pressed.emit()
					break
			await p.frames(6)
			if _arg("map") != "":
				await p.frames(30)
				await _picture("said")
		await p.close_all()
	out["told"] = book.open_rumours(p.v.local_slot).map(func(r: Dictionary) -> String: return "%s | %s | %s" % [r["text"], r["way"], r["subject"]])
	print("PLAY_TOLD %s" % str(out["told"]))


## Out of the village and along the roads to `to`: the shortest way over their points, W held, the camera on the next one.
func _by_road(design: RegionDesign, to: Vector2) -> void:
	var pts: Array[Vector2] = []
	var cells := {}
	for i in design._sax.size():
		var a := Vector2(design._sax[i], design._saz[i])
		var b := Vector2(design._sbx[i], design._sbz[i])
		var n := maxi(1, ceili(a.distance_to(b) / 4.0))
		for k in n + 1:
			var q := a.lerp(b, float(k) / n)
			var c := Vector2i((q / 5.0).floor())
			if not cells.has(c):
				cells[c] = []
			(cells[c] as Array).append(pts.size())
			pts.append(q)
	var here := Vector2(_me().x, _me().z)
	var first := 0
	var last := 0
	for i in pts.size():
		if pts[i].distance_squared_to(here) < pts[first].distance_squared_to(here):
			first = i
		if pts[i].distance_squared_to(to) < pts[last].distance_squared_to(to):
			last = i
	var star := AStar2D.new()
	for i in pts.size():
		star.add_point(i, pts[i])
	for i in pts.size():
		var c := Vector2i((pts[i] / 5.0).floor())
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for j: int in cells.get(c + Vector2i(dx, dz), []):
					if j > i and pts[i].distance_to(pts[j]) < 5.0:
						star.connect_points(i, j)
	var way := star.get_point_path(first, last)
	var t0 := p.tick()
	var how := {}
	var m := 0.0
	var i := 0
	while i < way.size():
		i = mini(i + 3, way.size())
		var q := way[i - 1]
		m += Vector2(_me().x, _me().z).distance_to(q)
		var got := (await p.go(Vector3(q.x, 0.0, q.y), 2.0, true)).get_slice("(", 0)
		how[got] = int(how.get(got, 0)) + 1
		if p.v._is_any_modal_open():
			await p.close_all()
	out["road"] = {points = way.size(), metres = roundi(m), how = how, left_m = roundi(Vector2(_me().x, _me().z).distance_to(to)), minutes = p.tick() - t0}
	print("PLAY_ROAD %s" % str(out["road"]))


## A riddle worked thing by thing by who has understood it: to where the key means that thing and no other, a look, and E.
func _riddle(pid: String) -> void:
	if p.panel() != "":                       # (what he read stands before him: put away first)
		await p.close_all()
	var pz := SiteLive.puzzle_of(bot.plan, pid)
	var st := sd.puzzle_stage(slot)
	if st == null or not st.has_puzzle(pid):
		return
	for _k in 60:
		var s := st.state_of(pid)
		if bool(s.solved):
			break
		var way := SitePuzzleHands.way_from(pz, s)
		if way.is_empty() and String(pz.model) == "push":
			way = [["winch0", Vector2.ZERO]]
		if way.is_empty() or not await _hand(pid, String(way[0][0]), way[0][1]):
			print("PLAY_RIDDLE %s %s stands at %s" % [pid, String(pz.family), str(way.slice(0, 2))])
			break
	print("PLAY_RIDDLE %s %s solved %s" % [pid, String(pz.family), str(st.state_of(pid).solved)])


func _hand(pid: String, id: String, side: Vector2) -> bool:
	var st := sd.puzzle_stage(slot)
	if id.begins_with("plate"):
		return await _keys_to(st.thing_at(pid, id), 0.2)
	var full := "%s/%s" % [pid, id]
	var pts := st.points()
	if not pts.has(full):
		return false
	var at: Vector3 = pts[full]
	bot._dirty = true
	bot._refresh()
	var fl := bot._flood_from(bot._key_of(_me()))
	var near: Array = []
	for k: Vector3i in (fl.dist as Dictionary).keys():
		var off := bot._world_of(bot._nodes[k]) - at
		if absf(off.y) > 1.2:
			continue
		off.y = 0.0
		if off.length() < SitePuzzleStage.REACH_M - 0.3 and (side == Vector2.ZERO or Vector2(off.x, off.z).normalized().dot(side) > 0.85):
			near.append([absf(off.length() - 0.75) + 0.01 * float((fl.dist as Dictionary)[k]), k])
	near.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]) or float(x[0]) == float(y[0]) and str(x[1]) < str(y[1]))
	var tried := 0
	for row: Array in near:
		var w := bot._world_of(bot._nodes[row[1]])
		var look := (at - w) * Vector3(1, 0, 1)
		if String(sd.nearest_use(slot, w, p.v.local_slot, false, look).get("id", "")) != "h|" + full:
			continue
		tried += 1
		if tried > 4:
			break
		if not await _walk({goal = row[1], fl = fl, id = full, kind = "thing"}):
			return await _fight()
		p.look_at(at)
		await _step(6)
		if p.hud_prompt() == "":
			continue
		var was := str(st.state_of(pid))
		await p.key("E")
		await _step(12)
		if str(st.state_of(pid)) != was:
			return true
	return false


func _picture(n: String) -> void:
	await p.frames(3)
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_jpg(_arg("map").path_join("marta_%s.jpg" % n), 0.9)
