extends SceneTree
## QA playtest 2, two repros. talk: does Esc close a conversation, before and after F5, and after F9? clock: F5, a night
## at the Flagon, F9: what is the hour? and F5, title, Continue: what is the hour? Run: ... pt_probe.gd -- what=talk|clock
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
var p: PT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func hours(what: String) -> void:
	var c := int(p.v.session.chronicle.call(&"get_tick"))
	print("   %s: sky %.2f h, Chronicle day %d %02d:%02d, purse %d, step %s" % [what, float(p.v.atmosphere_rig.get_hour()), c / 1440, (c % 1440) / 60, c % 60, p.purse(), ValleyOrientation.of(p.v).current_step_id()])


func near_folk() -> Vector3:
	var best := Vector3.INF
	var ai: Variant = p.v.ai_director
	var me := p.v.player_actor.global_position
	for k: String in ai.residents.by_key:
		var ag: Variant = ai.residents.by_key[k]
		if int(ag.phase) == 0 and (best == Vector3.INF or me.distance_to(ag.pos) < me.distance_to(best)):
			best = ag.pos
	return best


func open_talk() -> bool:
	for _t in 6:
		var at := near_folk()
		await p.go(at, 1.3)
		p.look_at(at)
		await p.frames(10)
		if p.hud_prompt().contains("Talk to"):
			print("   prompt: %s" % p.hud_prompt())
			await p.key("E")
			await p.idle(1.0)
			return ValleyTalk.of(p.v).is_open()
	return false


func esc_until_shut(what: String) -> void:
	for i in 5:
		await p.key("ESC")
		await p.idle(0.8)
		print("   %s, Esc %d: panel '%s', talk open %s, pause %s, modal %s" % [what, i + 1, p.panel(), str(ValleyTalk.of(p.v).is_open()), str(p.v.pause_menu.visible), str(p.v._is_any_modal_open())])
		if not p.v._is_any_modal_open():
			return


func raw9(on: bool) -> void:
	p.raw_key(KEY_9, on)


## Esc until the panel has gone; says how many it took, or that the pause arch came up over it.
func shut(what: String) -> void:
	var seen := ""
	for i in 3:
		await p.key("ESC")
		await p.idle(0.7)
		if p.v.pause_menu.visible:
			seen += " Esc %d: THE PAUSE MENU CAME UP (panel %s)" % [i + 1, p.panel()]
			await p.key("ESC")
			await p.idle(0.7)
		if not p.v._is_any_modal_open():
			print("   %s: shut after Esc %d%s" % [what, i + 1, seen])
			return
	print("   %s: STILL OPEN after 3 Esc%s" % [what, seen])
	for b: Button in root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and (b.text.containsn("farewell") or b.text.containsn("leave") or b.text.containsn("close")):
			b.pressed.emit()
			await p.idle(1.0)
			print("      its button '%s' clicked: modal %s" % [b.text, str(p.v._is_any_modal_open())])
			return


func _run() -> void:
	p = PT.new(self, "probe")
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	if OS.get_cmdline_user_args().has("what=health"):
		await p.idle(50.0)
		p.v.player_actor.vitals.hp = 23.0        # HARNESS: hurt
		hours("hurt, hp %.0f, before F5" % p.v.player_actor.hp)
		await p.save_key()
		await p.load_key()
		hours("after F9, hp %.0f" % p.v.player_actor.hp)
	elif OS.get_cmdline_user_args().has("what=afterload"):
		for phase: String in ["before any load", "after F9", "after title and Continue"]:
			if phase == "after F9":
				var sv: String = await p.save_key()
				var ld: String = await p.load_key()
				print("== F5 %s, F9 %s" % [sv, ld])
			elif phase == "after title and Continue":
				var la2: RealmLauncher = p.j.launcher
				la2.return_to_menu()
				for _i in 30:
					await process_frame
				(la2.menu_node.find_child("ContinueButton", true, false) as Button).pressed.emit()
				var t2 := Time.get_ticks_msec()
				while Time.get_ticks_msec() - t2 < 90000 and not (la2.active_world is LivingValley and (la2.active_world as LivingValley)._ready_done):
					await process_frame
				p.v = la2.active_world as LivingValley
			await p.idle(2.0)
			print("== %s" % phase)
			for k: String in ["I", "J", "K", "L", "M"]:
				await p.key(k)
				await p.idle(0.7)
				var was := p.panel()
				await shut("key %s (%s)" % [k, was])
			var board := ValleyDeeds.NOTICE_BOARD_POS
			await p.go(Vector3(board.x, 0, board.z), 1.6)
			await p.key("E")
			await p.idle(0.7)
			await shut("the notice board (%s)" % p.panel())
			await p.go(ValleyMounts.of(p.v).stable_anchor(), 1.5)
			await p.key("E")
			await p.idle(0.7)
			await shut("the stable's card (%s)" % p.panel())
			if await open_talk():
				await shut("a talk")
			if await open_talk():
				for n9 in 4:
					raw9(true)
					await p.frames(3)
					raw9(false)
					await p.idle(1.5)
					print("   a talk, key 9 (Farewell) press %d: talk open %s" % [n9 + 1, str(ValleyTalk.of(p.v).is_open())])
					if not ValleyTalk.of(p.v).is_open():
						break
				if p.v._is_any_modal_open():
					await shut("the talk after the 9s")
	elif OS.get_cmdline_user_args().has("what=talkload"):
		if OS.get_cmdline_user_args().has("view"):
			await p.key("V")
			await p.idle(0.5)
		if not OS.get_cmdline_user_args().has("noload"):
			print("   ", await p.save_key())
			print("   ", await p.load_key())
		await p.idle(3.0)
		for n in 2:
			print("TALK after a load, %d: opened %s" % [n + 1, str(await open_talk())])
			await esc_until_shut("talk %d" % (n + 1))
			if p.v._is_any_modal_open():
				var tk := ValleyTalk.of(p.v)
				var bs: Array = root.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.disabled)
				print("   buttons on the screen: %s" % str(bs.map(func(b: Button) -> String: return b.text)))
				var ts := root.find_children("*", "ValleyTalk", true, false)
				print("   ValleyTalk nodes in the tree: %d, focus %s, paused %s" % [ts.size(), str(root.gui_get_focus_owner()), str(paused)])
				for b: Button in bs:
					if b.text.containsn("farewell"):
						b.pressed.emit()
						await p.idle(1.0)
						print("   Farewell clicked: talk open %s, panel '%s', modal %s" % [str(tk.is_open()), p.panel(), str(p.v._is_any_modal_open())])
						break
			var from := p.v.player_actor.global_position
			await p.walk_keys(from + Vector3(0, 0, 4), 0.8, 3.0)
			print("   can walk: %.1f m" % from.distance_to(p.v.player_actor.global_position))
	elif OS.get_cmdline_user_args().has("what=talk"):
		for keys: Array in [[], ["F5"], ["F9"], ["F5", "F9"]]:
			print("TALK, then %s" % str(keys))
			print("   opened %s" % str(await open_talk()))
			for k: String in keys:
				await p.key(k)
				await p.idle(1.0)
				print("   after %s: panel '%s' toasts %s" % [k, p.panel(), str(p.toasts.slice(-1))])
			await esc_until_shut(str(keys))
			await p.idle(1.0)
	else:
		await p.idle(50.0)
		hours("before F5")
		print("   ", await p.save_key())
		hours("after F5")
		var e := FlagonDoor.of(p.v).entry()
		await p.go((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 4.0, 0.8)
		await p.key("E")
		await p.idle(3.0)
		hours("after the night")
		print("   ", await p.load_key())
		hours("after F9")
		var la: RealmLauncher = p.j.launcher
		print("   ", await p.save_key())
		await p.idle(25.0)
		hours("F5, then 25 s of play, at leaving")
		la.return_to_menu()
		for _i in 30:
			await process_frame
		(la.menu_node.find_child("ContinueButton", true, false) as Button).pressed.emit()
		var t := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < 90000 and not (la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done):
			await process_frame
		p.v = la.active_world as LivingValley
		await p.idle(0.5)
		hours("after Continue")
	print("errors %d %s" % [p.trap.count, str(p.trap.lines)])
	quit(0)
