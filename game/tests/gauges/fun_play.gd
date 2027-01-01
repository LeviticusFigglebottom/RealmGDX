extends SceneTree
## Fun gauge, the players. One journey from New Journey by button clicks and keys, written down by fun_eyes.gd.
## tools/gauges/fun.py starts this and counts the journal; run it by hand only to look at one journey:
##   godot --headless --fixed-fps 60 --path game --script res://tests/gauges/fun_play.gd -- \
##       who=goal|wander preset=old_empire seed=11 days=2 out=/abs/journal.jsonl [plant=repeat|empty] [max_s=5400]
## goal    does what the goal line on the screen says, step by step: a story's or a village's line when it stands there, by the mark on
##         his compass and at the hour it names (follow_line), else the guided road's step; when a step will not be done after three
##         tries he looks round the town for an hour and tries again. After the road he takes a notice from the board and goes to
##         the mark on his map. Marta's inn at night.
## wander  says "I know these roads", never opens the journal, walks to one place after another (town first, then the
##         valley) and presses E on every prompt he has not tried; on a card he takes a choice he has not taken before.
## Both are honest men: no theft, bribe or raid; a fine is paid, a cell sat out.
## Neither draws from chance: a pick is hash(seed, how many picks before).
## plant=repeat shows him one and the same notice every eight seconds for ten minutes; plant=empty walks him up and down a field
## for ten minutes of play with nothing on the screen. Both are faults the gauge must name.

const QuestGoal := preload("res://quests/quest_goal.gd")
const Reader := preload("res://tests/errands/screen_reader.gd")
const EYES := preload("res://tests/gauges/fun_eyes.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
## QA's walks: the first-timer's town round (qa_play_firsttimer.gd TOWN), the explorer's and fighter's places (PLAY_1.md).
const TOWN := [Vector3(-8.5, 0, 6.5), Vector3(-6, 0, -18), Vector3(6.5, 0, -20.5), Vector3(-20, 0, -14), Vector3(-22, 0, 9),
	Vector3(21.75, 0, 18), Vector3(31, 0, 12), Vector3(29, 0, -11.75), Vector3(0, 0, -40), Vector3(-40, 0, -5), Vector3(45, 0, 20), Vector3(10, 0, 30)]
const VALLEY := [Vector3(-51, 0, 0), Vector3(-95, 0, 15), Vector3(-147, 0, 48), Vector3(-140, 0, 98), Vector3(-68, 0, 148), Vector3(-31, 0, 143),
	Vector3(44, 0, 91), Vector3(116, 0, 132), Vector3(133, 0, 135), Vector3(132, 0, 95), Vector3(117, 0, 47), Vector3(97, 0, -15), Vector3(-70, 0, -150), Vector3(16, 0, -144)]
const NOT_A_CHOICE := ["leave", "close", "cancel", "farewell", "back", "later", "no", "sleep", "wait"]     # bed has its own time
const CRIMES := ["steal", "lift", "pick", "rob", "raid", "resist", "bribe", "threaten", "burn", "fire", "attack", "kill"]      # neither of the two is a rogue

var p: EYES
var opt := {"who": "goal", "preset": "old_empire", "seed": "11", "days": "2", "out": "", "plant": "", "max_s": "5400"}
var picks := 0
var taken := {}
var tries := {}
var bouts := 0
var met := {}
var line_tries := {}                   # goal line -> how often he went where it sends him
var under_line := {}                   # goal line -> {row id: how often he took it while the line said so}
var line_rest := {}                    # goal line -> let be until this played minute
var spot_i := 0
var _thefts := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a: String in OS.get_cmdline_user_args():
		if a.contains("="):
			opt[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	_run.call_deferred()


func pick(n: int) -> int:
	picks += 1
	return posmod(hash([int(opt.seed), String(opt.who), picks]), maxi(1, n))


func done() -> bool:
	return p.played_min() >= int(opt.days) * 1440 or p.sim_s > float(opt.max_s)


func boot() -> bool:
	var tmp := OS.get_user_data_dir().path_join("fun")
	DirAccess.make_dir_recursive_absolute(tmp)
	var la: RealmLauncher = FD.make_launcher(self, tmp, "fun")
	await p.wait_frames(4)
	var menu := la.menu_node
	(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
	await p.wait_frames(3)
	var card := menu.find_child("RealmCard_" + String(opt.preset), true, false)
	if card is Button:
		(card as Button).pressed.emit()
	elif card != null:
		for b: Node in card.find_children("*", "Button", true, false):
			(b as Button).pressed.emit()
			break
	else:
		print("FUN: no card for the world %s" % opt.preset)
		return false
	await p.wait_frames(3)
	(menu.find_child("SeedSpin", true, false) as SpinBox).value = int(opt.seed)
	await p.wait_frames(3)
	if menu.schema_config.active_preset_id != String(opt.preset):
		print("FUN: the click chose %s, not %s" % [menu.schema_config.active_preset_id, opt.preset])
		return false
	(menu.find_child("WizardQuickBeginButton", true, false) as Button).pressed.emit()
	await p.wait_frames(40)
	p.v = la.active_world as LivingValley
	if p.v == null or p.v.session == null:
		print("FUN: no valley after Begin Journey")
		return false
	p.j = {"ok": true, "launcher": la, "v": p.v, "tmp": tmp}
	p.t0_tick = p.tick()
	return true


func _run() -> void:
	p = EYES.new(self, "fun")
	var wall := Time.get_ticks_msec()
	p.open_journal(String(opt.out), {"who": opt.who, "preset": opt.preset, "seed": int(opt.seed), "days": int(opt.days), "plant": opt.plant})
	if not await boot():
		quit(2)
		return
	p.ev("begin", {"clock": p.clock_str(), "wall_boot_s": (Time.get_ticks_msec() - wall) / 1000})
	await p.pass_s(2.0)
	await road_choice()
	var last := -1
	var still := 0
	if String(opt.plant) != "":
		await plant(String(opt.plant))
	while not done():
		await up()
		if p.v._in_dungeon:
			await below()
		elif night():
			await sleep_now()
		elif String(opt.who) == "goal":
			await goal_step()
		else:
			await wander_step()
		still = still + 1 if int(p.sim_s) == last else 0        # a turn that took no time would never end
		last = int(p.sim_s)
		if still > 5:
			await p.pass_s(5.0)
	p.close_span()
	p.note_state()
	p.ev("end", {"clock": p.clock_str(), "wall_s": (Time.get_ticks_msec() - wall) / 1000, "how": p.how, "errors": p.trap.count, "error_lines": p.trap.lines.slice(0, 8),
		"words_read": p.words_read, "hp": roundi(p.v.player_actor.hp), "purse": p.purse(), "talks": met.size(), "real_steps": p.stuck_spots.size()})
	print("FUN END %s after %.0f s of play, %.0f s on the wall, errors %d" % [p.clock_str(), p.sim_s, (Time.get_ticks_msec() - wall) / 1000.0, p.trap.count])
	quit(0)


func night() -> bool:
	var h := p.v.atmosphere_rig.get_hour()
	return h >= 21.5 or h < 5.0


## Up again after a fall, and nothing left open.
func up() -> void:
	var g := 0
	while p.in_valley() and (p.v.player_actor.is_down() or ValleyPassage.is_running(p.v)) and g < 3600:
		g += 1
		await process_frame
	if p.v._is_any_modal_open():
		await cards(3)
		await p.close_all()


## The card a journey opens with ("Would you be shown the valley?"): the first man says yes, the second no.
func road_choice() -> void:
	await p.pass_s(2.0)
	ValleyOrientation.of(p.v).ask_road_choice()       # a build with a window asks this by itself (ValleyArrival._process); headless it does not
	await p.wait_frames(20)
	if not ValleyOrientation.is_asking(p.v):
		p.ev("road_choice", {"asked": false})
		return
	var root_n: Control = ValleyOrientation.of(p.v)._choice
	var bs := root_n.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.disabled)
	var rows: Array = bs.map(func(b: Button) -> Dictionary: return {"id": String(b.name), "text": b.text if b.text != "" else p.panel_words(b), "on": true})
	p.ev("offer", {"kind": "card", "title": "the arrival card", "opts": rows})
	await p.read(p.panel_words(root_n))
	await p.pass_s(1.5)
	var want: Button = bs[0]
	for b: Button in bs:
		var t := (b.text + p.panel_words(b)).to_lower()
		if (String(opt.who) == "goal") == (t.contains("show me") or t.contains("walk in")):
			want = b
			break
	p.last_press = p.sim_s
	p.ev("press", {"key": "click", "prompt": "the arrival card: " + p.panel_words(want).replace("\n", " ").left(80)})
	want.pressed.emit()
	await p.wait_frames(30)
	p.ev("road_choice", {"asked": true, "took": p.panel_words(want).left(60) if is_instance_valid(want) else "", "step": step(), "left_open": ValleyOrientation.is_asking(p.v)})


func step() -> String:
	return ValleyOrientation.of(p.v).current_step_id()


# ------------------------------------------------------------------ what a hand does with a prompt, a card, a talk

## E on the prompt that shows, then whatever opens.
func use() -> void:
	var pr := p.hud_prompt()
	if pr == "":
		return
	p.tried_prompts[pr] = p.played_min()
	var n0 := p.toasts.size()
	var place := p.v._in_dungeon
	p.note_state()
	var s0 := str(p._st)
	await p.key("E")
	await p.settle()
	if not p.in_valley():
		if in_inn_now():
			await inn()
		return
	p.note_state()
	var ans: bool = p.v._is_any_modal_open() or str(p._st) != s0 or p.toasts.size() > n0 or p.v._in_dungeon != place
	p.ev("used", {"prompt": pr, "answered": ans})
	await p.wait_frames(20)
	await cards(3)
	await p.close_all()
	await p.wait_frames(10)


func cards(depth: int) -> void:
	for _d in depth:
		if not p.in_valley():
			return
		var tk := ValleyTalk.of(p.v)
		if tk.is_open():
			await talk(tk.panel)
			return
		var vt := SettlementTalk.of(p.v)
		if vt != null and vt.is_open():
			await village_talk()
			return
		var got := p.open_cards()
		if got.is_empty():
			if p.v.hud_orchestrator.is_notice_board_open():
				await board()
			elif p.panel() != "":
				await p.read(p.screen_text(4000))
			return
		var c: Dictionary = got[0]
		p._offer("card", String(c.title), c.choices)
		await p.read("\n".join(PackedStringArray([c.title, c.body, c.notice])) + "\n" + "\n".join(PackedStringArray((c.choices as Array).map(func(x: Dictionary) -> String: return String(x.get("text", ""))))))
		await p.pass_s(1.0)                    # a second to make up his mind
		var id := choose_on(c)
		if id == "":
			return
		await p.click_choice(c, id)


## What he is about, in the words he has read: the goal line and the journal's page of what it speaks of. "" on the guided road.
func about() -> String:
	if not p.in_valley():
		return ""
	var e := QuestGoal.tracked(p.v, p.v.local_slot)
	return "" if e.is_empty() or String(e.get("quest_id", "")).begins_with("orient_") else "%s %s %s" % [p.goal(), e.get("title", ""), e.get("objective", "")]


## The acts of the town's businesses that are a thief's, or that the law may answer: the town's own data says which.
func thefts() -> Dictionary:
	if _thefts.is_empty():
		for kid: String in TownCatalog.kind_ids():
			var k := TownCatalog.kind(kid)
			for role: String in TownCatalog.ACT_ROLES:
				var acts: Array = k[role] if k.get(role) is Array else [k.get(role, {})]
				for a: Variant in acts:
					if a is Dictionary and (role == "thief" or JSON.stringify(a).contains('"law"')):
						_thefts["act:" + String((a as Dictionary).get("id", ""))] = true
	return _thefts


## Which button: never the way out; one not taken before if there is one.
func choose_on(c: Dictionary) -> String:
	for x: Dictionary in c.choices:
		if String(x.get("id", "")) in ["wait_out", "arrest:pay"] and bool(x.get("enabled", true)):
			return String(x["id"])                 # in the lock-up he sits it out; a fine he pays
	var open_: Array = []
	for x: Dictionary in c.choices:
		var id := String(x.get("id", ""))
		if bool(x.get("enabled", true)) and not NOT_A_CHOICE.any(func(w: String) -> bool: return id == w or id.begins_with(w + "_")) \
				and not CRIMES.any(func(w: String) -> bool: return id.contains(w)) and not thefts().has(id):
			open_.append(id)
	if String(opt.who) == "goal" and about() != "":               # he looks for the row that has to do with what the line asks (S32)
		var r := Reader.choose((c.choices as Array).filter(func(x: Dictionary) -> bool: return open_.has(String(x.get("id", "")))).map(func(x: Dictionary) -> Array:
			return [String(x["id"]), String(x.get("text", "")) + " " + String(x.get("hint", ""))]), about(), under_line.get_or_add(p.goal(), {}))
		if int(r[1]) > 0:
			var id0 := String(r[0][0])
			under_line[p.goal()][id0] = int(under_line[p.goal()].get(id0, 0)) + 1
			return id0
	var fresh := open_.filter(func(id: String) -> bool: return not taken.has(String(c.title) + id))
	if fresh.is_empty():
		return ""
	var id2: String = fresh[0] if String(opt.who) == "goal" else fresh[pick(fresh.size())]
	taken[String(c.title) + id2] = true
	return id2


## A talk: three things asked (the goal's man: the work and the rumours first; the wanderer: whatever comes), then goodbye.
func talk(pn: DialoguePanel) -> void:
	met[pn.npc] = int(met.get(pn.npc, 0)) + 1
	await p.read(pn.speech_text())
	var said := {}
	for n in 3:
		if not is_instance_valid(pn) or not pn.visible or pn._menu.is_empty():
			break
		var ids: Array = pn._menu.map(func(m: Dictionary) -> String: return String(m.id)).filter(func(id: String) -> bool: return id != "farewell" and not said.has(id) and not CRIMES.any(func(w: String) -> bool: return id.contains(w)))
		if ids.has("arrest:pay"):
			ids = ["arrest:pay"]
		elif ids.has("arrest:jail"):
			ids = ["arrest:jail"]
		if ids.is_empty():
			break
		var want := ""
		if String(opt.who) == "goal":
			for w: String in ["maud:earn", "hook:accept", "topic:work", "topic:rumours", "topic:town", "topic:your_deeds"]:
				if ids.has(w) and want == "":
					want = w
			if about() != "":                        # what the line asks goes before the news
				var r := Reader.choose(pn._menu.filter(func(m: Dictionary) -> bool: return ids.has(String(m.id))).map(func(m: Dictionary) -> Array: return [String(m.id), String(m.label)]), about(), {})
				if int(r[1]) > 0:
					want = String(r[0][0])
		if want == "":
			want = ids[pick(ids.size())]
		said[want] = true
		var at := -1
		for i in pn._menu.size():
			if String(pn._menu[i].id) == want:
				at = i
		p.last_press = p.sim_s
		p.ev("press", {"key": "click", "prompt": "talk: " + String(pn._menu[at].label)})
		if p.in_valley():
			p.note_state()
		var s0 := str(p._st)
		pn._pick(String(pn._menu[at].id), String(pn._menu[at].label))
		await p.wait_frames(20)
		if p.in_valley():
			p.note_state()
		p.ev("outcome", {"card": "talk", "id": want, "label": "", "changed": str(p._st) != s0, "clock": 0, "said": ""})
		if is_instance_valid(pn) and pn.visible:
			if p.in_inn:                       # in the valley the talk itself tells the journal; in the inn's room nobody does
				p.ev("line", {"who": "", "text": pn.speech_text(), "via": "talk"})
				p._offer("talk", "talk with Marta", pn._menu)
			await p.read(pn.speech_text())
	await p.pass_s(0.5)


## The notice board: every notice read; the goal's man takes the first that can be taken.
func board() -> void:
	var bs := root.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.disabled and b.text.strip_edges() != "")
	p._offer("board", "the notice board", bs.map(func(b: Button) -> Dictionary: return {"id": String(b.name) + b.text, "text": b.text.replace("\n", " ")}))
	await p.read(p.panel_words(root))
	for b: Button in bs:
		var t := b.text.to_lower()
		if t.contains("take") or t.contains("accept"):
			p.last_press = p.sim_s
			p.ev("press", {"key": "click", "prompt": "the notice board: " + b.text.left(80)})
			b.pressed.emit()
			await p.wait_frames(20)
			break


# ------------------------------------------------------------------ the night, the inn, below ground, a fight

func sleep_now() -> void:
	p.doing = "to bed"
	var e := FlagonDoor.of(p.v).entry()
	var d: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	await p.go(d + od * 2.0, 0.6)
	for k in 8:
		p.look_at(d + od * (10.0 if k % 2 == 0 else -1.0))
		await p.wait_frames(5)
		if p.hud_prompt().containsn("rest"):
			break
		var a := TAU * float(k) / 8.0
		await p.walk_keys(d + od * 2.2 + Vector3(sin(a), 0, cos(a)) * 1.2, 0.4, 3.0)
	if p.hud_prompt().containsn("rest"):
		await p.key("E")
		await p.wait_frames(20)
		for c: Dictionary in p.open_cards():
			p._offer("card", String(c.title), c.choices)
			await p.read(String(c.title) + "\n" + String(c.body))
			for want: String in ["sleep", "wait_dusk", "wait_hour"]:
				if (c.choices as Array).any(func(x: Dictionary) -> bool: return String(x.get("id", "")) == want and bool(x.get("enabled", true))):
					await p.click_choice(c, want)
					break
			break
		await p.close_all()
	if night():                                   # no bed: he waits for the light where he stands
		p.ev("no_bed", {"hud": p.hud_prompt()})
		await wait_card(["wait_dawn", "wait_hour"])


## N, the wait page.
func wait_card(want: Array) -> void:
	await p.key("N")
	await p.wait_frames(15)
	for c: Dictionary in p.open_cards():
		p._offer("wait", String(c.title), c.choices)
		for w: String in want:
			if (c.choices as Array).any(func(x: Dictionary) -> bool: return String(x.get("id", "")) == w and bool(x.get("enabled", true))):
				await p.click_choice(c, w)
				await p.close_all()
				return
	await p.close_all()
	await p.pass_s(20.0)


func in_inn_now() -> bool:
	return (p.j.launcher as RealmLauncher).active_scene_id == "inn"


## Inside the Sunken Flagon: Marta by keys, her talk, half a minute by the fire, and out at the door. His ears are open.
func inn() -> void:
	p.in_inn = true
	p.doing = "in the inn"
	var la: RealmLauncher = p.j.launcher
	var sc := la.active_world
	var g := 0
	while (sc == null or sc.get(&"bubble") == null or sc.get(&"pc") == null) and g < 3000:
		g += 1
		await process_frame
		sc = la.active_world
	await p.wait_frames(120)
	var b: Variant = sc.bubble
	b.bark_shown.connect(func(sid: int, tx: String, _pri: int, _at: Vector3) -> void: p.ev("line", {"who": String(b.store.first_name(sid)), "text": tx, "via": "in the inn"}))
	p.ev("place", {"text": "The Sunken Flagon"})
	var pc: PlayerController = sc.pc
	var marta: RigActor = b.npcs.get(b.store.person_by_key(&"marta"))
	if marta != null and marta.is_present():
		await inn_walk(pc, marta, Vector3.ZERO, 1.8, 40.0)
		var tm := marta.global_position - pc.actor.global_position
		pc.cam_yaw = atan2(-tm.x, -tm.z)
		await p.wait_frames(8)
		await p.key("E")
		await p.wait_frames(25)
		var pn: Variant = sc.panel
		if pn is DialoguePanel and (pn as DialoguePanel).visible:
			p.ev("line", {"who": "Marta", "text": (pn as DialoguePanel).speech_text(), "via": "talk"})
			p._offer("talk", "talk with Marta", (pn as DialoguePanel)._menu)
			await talk(pn as DialoguePanel)
			if la.active_scene_id == "inn" and is_instance_valid(pn) and (pn as DialoguePanel).visible:
				await p.key("ESC")
				await p.wait_frames(10)
		else:
			p.ev("inn_no_talk", {"m": roundi(tm.length())})
	await p.pass_s(20.0)
	if la.active_scene_id == "inn":
		await inn_walk(pc, null, (b.spawn_at as Vector3) + Vector3(0, 0, -3), 0.8, 25.0)
	if la.active_scene_id == "inn":
		await p.key("E")
		await p.wait_frames(90)
	if la.active_scene_id == "inn":                  # the harness opens the door: shown as "helped"
		p.helped = true
		p.ev("helped", {"m": 0, "at": "the inn", "to": "out", "on": "the driver found no way out by keys"})
		la.leave_interior_veiled({})
	g = 0
	while not (la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done) and g < 6000:
		g += 1
		await process_frame
	p.helped = false
	p.in_inn = false
	p.v = la.active_world as LivingValley
	p.j["v"] = p.v
	await p.wait_frames(60)


func inn_walk(pc: PlayerController, who: RigActor, at: Vector3, stop: float, max_s: float) -> void:
	var end := p.sim_s + max_s
	var off := 0.0
	var best := INF
	var best_t := p.sim_s
	Input.action_press(&"move_forward")
	while p.sim_s < end and in_inn_now() and is_instance_valid(pc):
		var to := (who.global_position if who != null else at) - pc.actor.global_position
		var dd := Vector2(to.x, to.z).length()
		if dd < stop:
			break
		if dd < best - 0.3:
			best = dd
			best_t = p.sim_s
			off = 0.0
		elif p.sim_s - best_t > 1.2:
			off = {0.0: 60.0, 60.0: -60.0, -60.0: 110.0, 110.0: -110.0, -110.0: 0.0}[off]
			best = dd + 1.0
			best_t = p.sim_s
		var dir := Vector2(to.x, to.z).rotated(deg_to_rad(off))
		pc.cam_yaw = atan2(-dir.x, -dir.y)
		await physics_frame
	Input.action_release(&"move_forward")


## Below ground: he fights what is near, looks into four directions, and climbs out.
func below() -> void:
	p.doing = "below ground"
	var here := p.v.player_actor.global_position
	for k in 4:
		if not p.v._in_dungeon or p.v.player_actor.is_down():
			return
		if p._foe_on_him() or not p.nearest_foe(6.0).is_empty():     # one that only stands there farther off does not keep him from looking round
			await p.duel("guard", 60.0, "below ground", 14.0)
			continue
		var a := TAU * float(k) / 4.0
		await p.walk_keys(here + Vector3(sin(a), 0, cos(a)) * 7.0, 1.0, 5.0)
		if p.fresh_prompt() != "" and not p.hud_prompt().containsn("climb") and not p.hud_prompt().containsn("leave"):
			await use()
	await p.walk_keys(here, 1.2, 12.0)
	await p.key("E")
	await p.settle()
	await cards(1)
	await p.close_all()
	if p.v._in_dungeon:
		tries["below"] = int(tries.get("below", 0)) + 1
		if int(tries["below"]) > 4:
			tries["below"] = 0
			p.helped = true
			p.ev("helped", {"m": 0, "at": p.place(), "to": "out of the barrow", "on": "E did not take him up in five tries"})
			p.v.action_toggle_dungeon()
			await p.settle()
			p.helped = false


## On the way a foe has seen him: he fights, with his guard up. (The wanderer strikes about him.)
func trouble() -> bool:
	if not p.foe_stops():
		return false
	var r: Dictionary = await p.duel("guard" if String(opt.who) == "goal" else "mash", 60.0, "on the way", 18.0)
	if int(r.swings) == 0 and int(r.kills) == 0 and int(r.hurt_times) == 0:
		p.let_be_until = p.sim_s + 60.0          # nobody came to blows: he goes on his way
	p.ev("fight", {"downed": r.downed, "hp0": r.hp0, "hp1": r.hp1, "kills": r.kills, "secs": r.secs})
	return true


## To a place with open eyes: a fresh prompt on the way is used.
func stroll(to: Vector3, stop := 2.0) -> void:
	p.stop_on_prompt = true
	if not p.doing.begins_with("goal"):
		p.doing = "walking to (%d,%d)" % [roundi(to.x), roundi(to.z)]
	for _i in 6:
		if done() or p.v._in_dungeon or night():
			break
		var via := await p.go(to, stop)
		if not p.in_valley():
			if in_inn_now():
				await inn()
			break
		if await trouble():
			await up()
			continue
		if p.fresh_prompt() != "":
			p.stop_on_prompt = false
			await use()
			p.stop_on_prompt = true
			if not p.in_valley() or p.v._in_dungeon:
				break
		elif not via.contains("stopped") and not via.contains("interrupted"):
			break
		await up()
	p.stop_on_prompt = false


# ------------------------------------------------------------------ the two kinds of people

func wander_step() -> void:
	var spots := TOWN if p.played_min() % 1440 < 180 or spot_i < 8 else VALLEY
	spot_i += 1
	var to: Vector3 = spots[pick(spots.size())]
	p.doing = "wandering to (%d,%d)" % [roundi(to.x), roundi(to.z)]
	await stroll(to)
	if p.in_valley() and not done():
		await p.pass_s(3.0)                      # he looks about


## The goal line when it speaks of something else than the guided road's step: he does what it says. To the mark on his compass, at the
## hour the line names, E, and what is asked of him there. Three tries at one line, then it rests for three hours. false: not his line.
func follow_line() -> bool:
	var g := p.goal()
	var e := QuestGoal.tracked(p.v, p.v.local_slot)
	if e.is_empty() or String(e.get("quest_id", "")).begins_with("orient_") or QuestGoal.goal(p.v, p.v.local_slot).is_empty():
		return false
	var said := String(e["quest_id"]) + g.get_slice(",", 0)
	if int(line_tries.get(said, 0)) >= 3:
		if p.played_min() < int(line_rest.get(said, 0)):
			return false
		line_tries.erase(said)
	if not Reader.now_fits(g, p.v.atmosphere_rig.get_hour()):
		p.doing = "goal line: waits for its hour"
		await wait_card(["wait_hour"])
		return true
	line_tries[said] = int(line_tries.get(said, 0)) + 1
	line_rest[said] = p.played_min() + 180
	p.doing = "goal line: " + g.left(60)
	for _i in 14:                                   # a village lies some hundred metres off: by legs, and whatever stops him is answered
		var to: Vector3 = QuestGoal.goal(p.v, p.v.local_slot).get("pos", Vector3.INF)
		if not to.is_finite() or done() or night() or p.v._in_dungeon:
			return true
		var here := p.v.player_actor.global_position
		var left := Vector2(to.x - here.x, to.z - here.z).length()
		if left <= 2.2:
			break
		await p.go(to if left < 120.0 else here + (to - here) / left * 100.0, 1.6)
		if await trouble() or p.v._is_any_modal_open():
			await up()
	var at: Vector3 = QuestGoal.goal(p.v, p.v.local_slot).get("pos", Vector3.INF)
	if at.is_finite() and p.in_valley():
		p.look_at(at)
		await p.wait_frames(30)
	if p.hud_prompt() != "":
		await use()
	p.ev("followed", {"line": g, "then": p.goal()})
	return true


## A talk in a village: whatever the errand has to ask or to say there, then goodbye.
func village_talk() -> void:
	var tk := SettlementTalk.of(p.v)
	var pn: DialoguePanel = tk.panel
	var said := {}
	await p.read(pn.speech_text())
	for _n in 4:
		if not tk.is_open():
			return
		var ids: Array = pn._menu.map(func(m: Dictionary) -> String: return String(m.id)).filter(func(id: String) -> bool: return id.begins_with("hamlet:") and not said.has(id))
		if ids.is_empty():
			break
		said[ids[0]] = true
		var label := ""
		for m: Dictionary in pn._menu:
			if String(m.id) == String(ids[0]):
				label = String(m.label)
		p.last_press = p.sim_s
		p.ev("press", {"key": "click", "prompt": "talk: " + label})
		pn._pick(String(ids[0]), label)
		await p.wait_frames(20)
		if is_instance_valid(pn) and pn.visible:
			await p.read(pn.speech_text())
	if tk.is_open():
		tk.close()


func goal_step() -> void:
	if await follow_line():
		return
	var s := step()
	p.doing = "goal: " + (s if s != "" else p.goal())
	var n := int(tries.get(s, 0)) + 1
	tries[s] = n
	if n > 3 and s != "":
		if n % 4 == 0:
			p.ev("goal_stuck", {"step": s, "goal": p.goal(), "tries": n})
		for _k in 4:                               # not to be done now: an hour round the town
			if done() or night():
				return
			await stroll(TOWN[pick(TOWN.size())])
		tries[s] = 1
		return
	var e := FlagonDoor.of(p.v).entry()
	var d: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	match s:
		"arrival", "welcome":
			await p.go(d + od * 6.0, 1.0)
			await p.walk_keys(d + od * 1.1, 0.3, 8.0)
			p.look_at(d)
			await p.wait_frames(10)
			if p.in_valley() and p.hud_prompt().containsn("enter"):
				await use()
			elif p.in_valley():
				await p.walk_keys(d - od * 1.0, 0.2, 6.0)
				await p.settle()
			if in_inn_now():
				await inn()
		"rest":
			await sleep_now()
			await p.pass_s(1.5)
			if step() == "rest" and p.v.atmosphere_rig.get_hour() < 21.0 and p.v.atmosphere_rig.get_hour() > 7.0:
				await stroll(TOWN[pick(TOWN.size())])
		"errand":
			await market()
			await p.go(Vector3(ValleyDeeds.NOTICE_BOARD_POS.x, 0, ValleyDeeds.NOTICE_BOARD_POS.z), 1.6)
			await use()
		"yard":
			await lessons()
		"road":
			var crag: Vector3 = p.v.world.watchtower_pos
			await p.go(Vector3(crag.x, 0, crag.z), 8.0)
			var r: Dictionary = await p.duel("guard", 90.0, "the crag (start)", 45.0)
			p.ev("fight", {"downed": r.downed, "hp0": r.hp0, "hp1": r.hp1, "kills": r.kills, "secs": r.secs})
		"stable":
			await p.go(ValleyMounts.of(p.v).stable_anchor(), 1.5)
			await use()
		"barrow":
			var b: Vector3 = p.v.world.barrow_pos
			await p.go(b, 2.5)
			await p.pass_s(2.0)
			if step() == "barrow" and p.hud_prompt().containsn("go down"):
				await use()
		_:
			await free_goal()


## The road is behind him (or was never taken): the board, then the marks on his map, nearest first.
func free_goal() -> void:
	var pins := p.v._map_world_pins().filter(func(x: Dictionary) -> bool: return not taken.has("pin" + String(x.label)))
	if pins.is_empty() or int(tries.get("board", -999)) + 720 < p.played_min():
		tries["board"] = p.played_min()
		await p.go(Vector3(ValleyDeeds.NOTICE_BOARD_POS.x, 0, ValleyDeeds.NOTICE_BOARD_POS.z), 1.6)
		await use()
		await stroll(TOWN[pick(TOWN.size())])
		return
	var here := p.v.player_actor.global_position
	var best: Dictionary = pins[0]
	var bd := INF
	for x: Dictionary in pins:
		var at := (x.pos as Vector2) * 2000.0 - Vector2(1000, 1000)
		if at.distance_to(Vector2(here.x, here.z)) < bd:
			bd = at.distance_to(Vector2(here.x, here.z))
			best = x
	taken["pin" + String(best.label)] = true
	var to := (best.pos as Vector2) * 2000.0 - Vector2(1000, 1000)
	p.doing = "goal: the mark '%s'" % best.label
	if bd > 500.0:
		p.ev("too_far", {"mark": best.label, "m": roundi(bd)})
		return
	await stroll(Vector3(to.x, 0, to.y), 1.8)        # as near as one stands to speak: a word is offered from 2.6 m, and at 3 he never saw it
	if p.in_valley() and not p.v._in_dungeon and p.v.player_actor.global_position.distance_to(Vector3(to.x, p.v.player_actor.global_position.y, to.y)) < 4.0:
		p.look_at(Vector3(to.x, p.v.player_actor.global_position.y, to.y))
		await p.wait_frames(20)
		if p.fresh_prompt() != "":
			await use()


func market() -> void:
	if p.v.atmosphere_rig.get_hour() < 8.5:
		await wait_card(["wait_hour"])
	for o: Dictionary in p.v._deeds_presenter().observers():
		if ValleyPeople.stall_keeper_near(p.v.session.deeds.ensure(), [o], o.pos, 1.0) == 0:
			continue
		await p.go(o.pos, 1.8)
		if p.hud_prompt().containsn("trade"):
			p.last_press = p.sim_s
			await p.key("E")
			await p.wait_frames(20)
			for c: Dictionary in p.open_cards():
				p._offer("card", String(c.title), c.choices)
				await p.read(String(c.title) + "\n" + String(c.body))
				await p.click_choice(c, "buy_grain")
				break
			await p.close_all()
			return


## Ser Aldric's yard, as QA's guided day does it (pt_day.gd): guard and parry bouts, heavy blows, then bow and staff.
func lessons() -> void:
	var pg: Dictionary = ValleyOrientation.of(p.v).line().state(0).get("progress", {})
	for bout in 4:
		if step() != "yard" or done() or night():
			return
		pg = ValleyOrientation.of(p.v).line().state(0).get("progress", {})
		if int(pg.get("guard", 0)) >= 2 and int(pg.get("parry", 0)) >= 2:
			break
		var at: Dictionary = p.v.combat_encounters.get_target_status("duelist_ser_aldric")
		await p.go(at.get("pos", Vector3(34, 0, 16)), 1.8)
		for near: float in [1.8, 1.4, 1.1, 1.8, 1.4]:             # up to him until the words offer the bout ("Talk to" is another thing)
			at = p.v.combat_encounters.get_target_status(EYES.ALDRIC)
			await p.walk_keys(at.get("pos", Vector3(34, 0, 16)), near, 3.0)
			p.look_at(at.get("pos", Vector3(34, 0, 16)))
			await p.wait_frames(20)
			if p.hud_prompt().containsn("spar"):
				break
		p.ev("to_aldric", {"hud": p.hud_prompt(), "m": snappedf(p.v.player_actor.global_position.distance_to(at.pos), 0.1)})
		await use()
		await p.pass_s(0.5)
		if not p.bout_on():                             # he talked and there was no bout: something else first
			continue
		bouts += 1
		if bouts % 3 == 2:
			for _k in 3:
				p.look_at(p.v.combat_encounters.get_target_status("duelist_ser_aldric").pos)
				await hold(0.8)
		var r: Dictionary = await p.duel("guard" if bouts % 2 == 1 else "parry", 185.0, "Ser Aldric (start)", 14.0)      # to the bout's own end (SPAR_MAX_S)
		p.ev("fight", {"downed": r.downed, "hp0": r.hp0, "hp1": r.hp1, "kills": r.kills, "secs": r.secs, "spar": true})
		p.ev("lessons", {"done": ValleyOrientation.of(p.v).line().state(0).get("progress", {})})
		await up()
	pg = ValleyOrientation.of(p.v).line().state(0).get("progress", {})
	if step() == "yard" and int(pg.get("heavy", 0)) < 1:       # the heavy blow, at the straw man: he keeps still
		var post := Vector3(31.4, 0, 13.3)
		await p.go(post, 1.6)
		for _k in 3:
			p.look_at(post)
			await p.wait_frames(8)
			await hold(0.8)
			await p.wait_frames(40)
	await p.go(Vector3(26.5, 0, 13.4), 0.5)
	var hits: Array = []                             # what his shots met, for the journal
	var on_hit := func(h: Dictionary) -> void: hits.append("%s %s" % [h.get("source", "?"), h.get("target_id", "?")])
	p.v.combat_encounters.combat_hit.connect(on_hit)
	for want: String in ["recurve_bow", "spell_staff"]:
		var q := 0
		while p.v._active_archetype() != want and q < 6:
			await p.key("Q")
			await p.wait_frames(40)
			q += 1
		for _k in 4:
			if step() != "yard":
				break
			await aim(Vector3(31.4, 3.85, 13.3))
			await hold(1.3)
			await p.wait_frames(80)
			p.ev("shot", {"want": want, "hand": p.v._active_archetype(), "from": str(p.v.player_actor.global_position.snapped(Vector3.ONE * 0.1)), "hits": hits.duplicate()})
			hits.clear()
	p.v.combat_encounters.combat_hit.disconnect(on_hit)
	p.ev("lessons", {"done": ValleyOrientation.of(p.v).line().state(0).get("progress", {})})
	for _k in 6:
		if p.v._active_archetype().contains("sword"):
			break
		await p.key("Q")
		await p.wait_frames(40)


func hold(sec: float) -> void:
	p.last_swing = p.sim_s + sec
	p.mouse(MOUSE_BUTTON_LEFT, true)
	await p.wait_frames(int(sec * 60.0))
	p.mouse(MOUSE_BUTTON_LEFT, false)
	await p.wait_frames(20)


func aim(at: Vector3) -> void:
	p.look_at(at)
	for _k in 4:
		var ray := p.v._player_aim_ray()
		var to: Vector3 = at - (ray["origin"] as Vector3)
		var f := (ray["forward"] as Vector3).normalized()
		p.v.player_ctrl.cam_pitch += atan2(to.y, Vector2(to.x, to.z).length()) - asin(clampf(f.y, -1.0, 1.0))
		p.v.player_ctrl.cam_yaw += wrapf(atan2(-to.x, -to.z) - atan2(-f.x, -f.z), -PI, PI)
		await p.wait_frames(4)


# ------------------------------------------------------------------ the planted faults

func plant(what: String) -> void:
	p.ev("plant", {"what": what})
	if what == "repeat":
		var end := p.sim_s + 600.0
		while p.sim_s < end:
			p.v.hud.show_toast("The planted crier says the same thing again.", 3.0)
			await p.pass_s(8.0)
	elif what == "empty":
		await p.go(Vector3(60, 0, -60), 3.0)
		p.v.hud.visible = false                 # nothing on the screen for him; the world goes on
		var end2 := p.sim_s + 600.0
		while p.sim_s < end2:
			await p.walk_keys(p.v.player_actor.global_position + Vector3(0, 0, 12.0 if int(p.sim_s / 12.0) % 2 == 0 else -12.0), 1.0, 5.0)
		p.v.hud.visible = true
