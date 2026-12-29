extends "res://tests/qa/pt2/pt_firsthour.gd"
## QA, SP's rows of 10:55 UTC on cloud-z-next4. seed 11.
##   part=marta   V130: a night, then in the morning in at the Flagon's door and a bed asked of Marta: the clock before and after
##   part=walk    V198: from the market to the Flagon, up to everything that stands there with words, E on each, before and
##                after a quick save and load: which systems came up, at what minute
##   part=forge   P23: iron and timber bought at the forge's own card, "Forge", what the pack's card says of its maker
##   part=bread   G056: the granary burnt (by its card), a night, then three people asked everything: who speaks of bread?

func say(t: String) -> void:
	print("[n4] %s %s" % [p.clock_str(), t])


func told(n0: int) -> String:
	return str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text)))


func _run() -> void:
	var part := ""
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("part="):
			part = s.trim_prefix("part=")
	p = PT.new(self, "n4_" + part)
	if not await p.boot_clicks("", 11):
		quit(1)
		return
	match part:
		"marta": await marta()
		"walk": await walk()
		"forge": await forge()
		"bread": await bread()
	print("errors %d %s" % [p.trap.count, str(p.trap.lines).left(400)])
	quit(0)


func marta() -> void:
	for _k in 3:
		ValleyOrientation.sleep_until_morning(p.v)        # HARNESS: the night before (eight hours each, whatever the hour)
		await p.idle(3.0)
		if float(p.v.atmosphere_rig.get_hour()) > 6.5 and float(p.v.atmosphere_rig.get_hour()) < 12.0:
			break
	say("the morning, day tick %d" % p.tick())
	var t0 := p.tick()
	var c0 := p.purse()
	var la: RealmLauncher = p.j["launcher"]
	var e := FlagonDoor.of(p.v).entry()
	await p.go((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 1.2, 0.5)
	p.look_at(e["door"])
	await p.idle(0.4)
	say("at the door: '%s'" % p.hud_prompt())
	await p.key("E")
	var t := Time.get_ticks_msec()
	while la.active_scene_id != "inn" and Time.get_ticks_msec() - t < 60000:
		await process_frame
	say_inside(la, "in: '%s'" % la.active_scene_id)
	if la.active_scene_id == "inn":
		await inn(la)
	t = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 90000 and not (la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done):
		await process_frame
	p.v = la.active_world as LivingValley
	await p.frames(90)
	say("outside again: %d minutes since the morning, purse %d -> %d" % [p.tick() - t0, c0, p.purse()])


func say_inside(_la: RealmLauncher, t: String) -> void:
	print("[n4] " + t)


func walk() -> void:
	var said := {}
	for r in 2:
		say("round %d" % (r + 1))
		for at: Vector3 in [Vector3(10, 0, -17), Vector3(2, 0, -20), Vector3(-4, 0, -18), Vector3(-10, 0, -18), Vector3(-13, 0, -14), Vector3(-17, 0, -17), Vector3(-20, 0, -15), Vector3(-22, 0, -17)]:
			await p.go(at, 1.2)
			for a in 6:                               # looks round, as somebody who is curious
				p.look_at(p.v.player_actor.global_position + Vector3(sin(a * TAU / 6.0), 0, cos(a * TAU / 6.0)) * 3.0)
				await p.idle(0.35)
				var h := p.hud_prompt()
				if h != "" and not said.has(h):
					said[h] = p.clock_str()
					var n0 := p.toasts.size()
					await p.key("E")
					await p.idle(0.6)
					say("'%s' at %s -> card '%s' %s; told %s" % [h, p.place(), p.card_text().replace("\n", " ").left(140), p.panel(), told(n0).left(200)])
					await p.close_all()
		if r == 0:
			say("%s, %s" % [await p.save_key(), await p.load_key()])
			await p.idle(2.0)
			said.clear()


func forge() -> void:
	var g: ValleyGear = p.v.valley_gear
	var at: Variant = ValleyCraftStations.anchor_of(p.v, "forge")
	await p.go(at, 0.8)
	p.look_at((at as Vector3) + Vector3(2, 0, 0.5))
	await p.idle(0.5)
	p.v.session.surfaces.credit_coin(0, 1500)             # HARNESS: iron is dear for a newcomer
	p.v.session.purse.reconcile(0)
	say("at the forge: '%s'" % p.hud_prompt())
	await p.key("E")
	await p.idle(0.8)
	say("the card: %s %s" % [p.card_text().replace("\n", " ").left(500), str(p.card_ids())])
	for _i in 6:
		if not p.card_ids().has("buy"):
			break
		var ok := await p.press_card("buy")
		await p.idle(0.4)
		print("[n4]   buy: %s, purse %d, the card %s" % [str(ok), p.purse(), p.card_text().replace("\n", " ").left(200)])
	for ch: Button in root.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.is_visible_in_tree()):
		print("[n4]   on the card: %s" % ch.text.replace("\n", " / ").left(140))
	var before: Array = g.ledger().list_items(0).map(func(i: ItemModel) -> int: return i.item_id)
	for m: String in ["make", "mode:standard", "cycle:recipe", "cycle:recipe", "make"]:
		var t0 := p.tick()
		var n0 := p.toasts.size()
		var c0 := p.purse()
		print("[n4]   press %s: %s, clock +%d, purse %d -> %d, told %s; the card %s" % [m, str(await p.press_card(m)), p.tick() - t0, c0, p.purse(), told(n0).left(300), p.card_text().replace("\n", " ").left(400)])
		await p.idle(1.5)
	for i: ItemModel in g.ledger().list_items(0):
		if not before.has(i.item_id):
			say("made: '%s' (%s), maker '%s'" % [i.display_name, i.base_id, i.maker_name])
	await p.close_all()
	await p.key("I")
	await p.idle(1.0)
	var tips := {}
	for _k in 8:
		var hit: Button = null
		for b: Button in root.find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and not tips.has(b.tooltip_text) and ["knife", "blade", "sword", "nail"].any(func(w: String) -> bool: return b.tooltip_text.containsn(w)):
				hit = b
				break
		if hit == null:
			break
		tips[hit.tooltip_text] = true
		var name := hit.tooltip_text.replace("\n", " ").left(80)
		hit.pressed.emit()
		if is_instance_valid(hit):
			hit.grab_focus()
		await p.idle(0.4)
		var w := p.screen_text(6000)
		var k := w.findn("made by")
		print("[n4]   the pack, '%s': %s" % [name, w.substr(maxi(0, k - 40), 160).replace("\n", " ") if k >= 0 else "no maker told"])
	await p.close_all()


func bread() -> void:
	for burnt in 2:
		var heard: Array = []
		var asked := 0
		for key: String in ["orin_forge", "marta_quillfeather", "harl_tenpenny", "odile_vane", "wendel_marsh", "lyra_fenwick", "garren_pike"]:
			var by: Dictionary = p.v.ai_director.residents.by_key
			if asked >= 4 or not by.has(key) or int(by[key].phase) != 0:
				continue
			await p.go(by[key].pos, 1.3)
			p.look_at(by[key].pos)
			await p.idle(0.4)
			if not p.hud_prompt().containsn("talk to"):
				continue
			await p.key("E")
			await p.idle(0.8)
			asked += 1
			var seen := {}
			for _k in 12:
				var pick: Button = null
				for b: Button in root.find_children("*", "Button", true, false):
					if b.is_visible_in_tree() and not b.disabled and not seen.has(b.text) and b.text.strip_edges() != "" and not ["farewell", "leave", "court", "threat", "bribe", "charm", "attack", "steal"].any(func(w: String) -> bool: return b.text.containsn(w)):
						pick = b
						break
				if pick == null:
					break
				seen[pick.text] = true
				var tx := pick.text
				pick.pressed.emit()
				await p.idle(0.5)
				var w := p.screen_text(5000)
				for word: String in ["bread", "grain", "granary", "flour", "hungry", "hunger", "dear", "loaf", "harvest"]:
					var k := w.findn(word)
					if k >= 0:
						var line := "%s to '%s': ...%s..." % [key, tx.left(40), w.substr(maxi(0, k - 70), 170).replace("\n", " ")]
						if not heard.has(line):
							heard.append(line)
						break
			say("%s was offered %s" % [key, str(seen.keys())])
			await p.close_all()
		say("%s: grain costs %d; %d asked; of bread and grain: %s" % ["after the fire" if burnt == 1 else "before", p.v.session.surfaces.buy_price(&"grain"), asked, "\n      ".join(heard)])
		if burnt == 1:
			break
		var gr: Vector3 = Vector3(24, 0, -20)
		await p.go(gr, 1.4)
		for a in 8:
			p.look_at(p.v.player_actor.global_position + Vector3(sin(a * TAU / 8.0), 0, cos(a * TAU / 8.0)) * 3.0)
			await p.idle(0.3)
			if p.hud_prompt().containsn("granary"):
				break
		await p.key("E")
		await p.idle(0.6)
		say("the granary: '%s' %s" % [p.hud_prompt(), str(p.card_ids())])
		for id: String in p.card_ids():
			if id.contains("burn"):
				await p.press_card(id)
		await p.idle(1.0)
		await p.close_all()
		ValleyOrientation.sleep_until_morning(p.v)        # HARNESS: the night
		await p.idle(3.0)
