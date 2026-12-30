extends SceneTree
## P68: goods are the only pay in the second theme's small world. Four days there by real key events from the Title
## (themes/tests/camp_drive.gd), and the word for coin is never seen.
##   P1  a wage: the clan's work is paid in hides and meat, and the button says so before
##   P2  a place to sleep (the inn): the first night is a guest's; after that a night costs the fire something the
##       sleeper carries; one night may be owed, then the furs are shut until the debt is paid in goods
##   P3  a rent: two hides buy a sleeping-place of one's own, and no night costs anything after
##   P4  a wrong and its penance (the fine): baskets taken from the racks are counted in the night; nobody trades; it is
##       put right in goods before Nira's lodge, and the ring trades again
##   P5  the default town's own law never comes: a deed it would hunt a man for opens no arrest card and names no fine
##   P6  no coin is ever in the purse, and of all texts drawn none holds a word for coin: prompts, cards, toasts and goal
##       lines of four days, the journal, the pack, the keys' page, the pause menu, its settings, and New Journey's own page
##       once the setting is chosen (which offers no life with a purse); the debt survives F5 and F9
##   Planted: a line with a coin in it is caught, and so is one word for coin put back into the ring's card; without the theme's list of offers the arrest card is back
##   godot --headless --path game --script res://themes/tests/test_camp_pay_e2e.gd   (exit = failures)

## What the default theme's calls speak of, and a clan of hunters has not.
const LATER := "(?i)\\b(ale|beer|wine|gates?|cards|candles?|bells?|temples?|priests?|kings?|queens?|swords?|iron|steel|carts?|horses?|bread|mill|shops?|streets?|tavern|guilds?|lords?|clerks?|windows?|wagons?|books?|plough|hay|buckets?|stables?|chimney|paper|ink|town|city|the watch|inn|sheep|goats?|cows?|hens?|pigs?|wheat|flour|loaf|saints?|gods?|chapel|crown|castle|towers?|lanterns?|lamps?|barrels?|cheese|captain|sergeant|knight|law|jail|tax|taxes|dungeon|wizard|thatch|dragon|house)\\b"

const U := preload("res://people/tests/t_util.gd")
const Drive := preload("res://themes/tests/camp_drive.gd")
const Words := preload("res://themes/tests/default_words.gd")
const HEARTH := "long_hearth"

var u: Object
var d: Drive
var _coin := RegEx.create_from_string("(?i)\\b(?:%s)\\b" % "|".join(Words.COIN))


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _has(good: String) -> int:
	return int(ThemeSitesLedger.of(d.v.session).carried(0, good))


func _flag(f: String) -> bool:
	return ThemeLife.has(d.v.session, 0, f)


func _last() -> Dictionary:
	return (d.v.get_node(ThemeSites.NODE_NAME) as ThemeSites).last_result


func _do(gid: String, what: String, site: String, ids: Array) -> bool:
	var r := await d.at_site(site, ids)
	u.check(bool(r.ok), "%s: %s" % [gid, what], [r, d.prompt(), d.at()])
	return bool(r.ok)


func _no_coin(when: String) -> void:
	u.check(d.v.session.surfaces.coin_of(0) == 0 and d.v.session.purse.coin(0) == 0, "P6: no coin %s" % when)


## Opens the card at `site` by key and reads the choice `id`: its words, "" when it is not there; the card stays open.
func _reads(site: String, id: String) -> String:
	await d.go_to(site)
	await d.open_here()
	return d.choice_text(id)


func _evening() -> void:
	await d.go_to(HEARTH)
	await d.open_here()
	if d.choice_ids().has("dusk"):          # read off the open card: dusk may fall while he walks there
		u.check(await d.pick("dusk"), "P2: sitting until dusk", d.choice_ids())
	await d.shut()


func _arrest_card(sec: float) -> bool:
	return await d.until(func() -> bool:
		var g: Dictionary = (d.v.session.deeds as Object).call(&"arrest_goal", 0)
		var a: ValleyResidents.Agent = d.v.ai_director.residents.agent(String(g.get("guard_key", ""))) if not g.is_empty() else null
		if a != null:
			a.pos = d.at() + Vector3(1.0, 0.0, 0.0)      # the guard is at his side: the default town's card opens at 3 m
		return d.v._deeds_presenter().is_card_open(), sec)


## Of the texts `drawn`, those with a word for coin ({text: words}).
func _coin_words(drawn: Dictionary) -> Dictionary:
	var out := {}
	for t: String in drawn:
		var hit := _coin.search(t)
		if hit != null:
			out[t.left(140)] = hit.get_string()
	return out


## Every line of the grammar's barks ({text: symbol}).
func _called(symbols: Dictionary) -> Dictionary:
	var out := {}
	for s: Variant in symbols:
		if String(s).begins_with("bark."):
			for f: Dictionary in symbols[s]:
				out[String(f.t)] = s
	return out


## Every page a player can open here, by its key, read and shut again.
func _pages() -> void:
	for k: Key in [KEY_J, KEY_I, KEY_F1, KEY_ESCAPE]:
		await d.tap(k)
		await d.frames(10)
		u.check(d.v.hud.is_help_visible() if k == KEY_F1 else d.v._is_any_modal_open(), "P6: a page opens with %s" % OS.get_keycode_string(k))
		d.look()
		if k == KEY_ESCAPE and await d.press_named(d.v.pause_menu, "SettingsMenuButton"):
			await d.frames(10)
			d.look()
		if k == KEY_F1:                      # the first keys, then all of them, then none
			for _i in 3:
				if d.v.hud.is_help_visible():
					await d.tap(k)
					await d.frames(4)
					d.look()
		await d.shut()
	u.check(not d.v.hud.is_help_visible() and not d.v._is_any_modal_open(), "P6: and every one shuts")
	var help: Array = preload("res://ui/hud/controls_help.gd").entries_for(&"valley", d.v)
	var dead: Array = help.filter(func(r: Array) -> bool: return (r[0] as Array).any(func(a: Variant) -> bool: return String(a) != "look" and not String(a).begins_with("look") and not ThemeTown.answers_key(String(a))))
	u.check(help.size() > 12 and dead.is_empty() and not help.any(func(r: Array) -> bool: return String(r[1]).containsn("map") or String(r[1]).containsn("spell")),
		"P6: the key page names %d things, and every key of them answers here" % help.size(), [dead, help.map(func(r: Array) -> String: return String(r[1]))])


func _go() -> void:
	u = U.new("camp_pay_e2e")
	d = Drive.new(self)
	var theme_id := ""
	for id: String in ThemeRegistry.data_theme_ids():
		if ThemeRegistry.has_world(id) and id != ThemeData.DEFAULT_ID:
			theme_id = id
	var words := Words.new(theme_id)
	u.check(words.terms.has("coin") and words.terms.has("purse"), "the words for coin are looked for")
	var r := await d.new_journey(theme_id, "camppay", "9")
	u.check(bool(r.ok), "New Journey by keys", r)
	if not bool(r.ok):
		quit(u.finish())
		return
	var page_bad := _coin_words(d.page_seen)
	u.check(d.page_seen.size() > 20 and page_bad.is_empty(), "P6: New Journey's page under the setting (%d texts) speaks of no coin" % d.page_seen.size(), page_bad)
	var sc: M6SchemaConfig = d.launcher.menu_node.schema_config
	var rules := func() -> Dictionary:
		var said := {}
		for k: String in sc.offered_keys():
			said[sc.rule_label(k) + ": " + M6SchemaConfig._player_doc(String(sc.get_knob_def(k).get("doc", "")))] = true
		return said
	var here: Dictionary = rules.call()
	sc.theme_id = ThemeData.DEFAULT_ID
	var there: Dictionary = rules.call()
	sc.theme_id = theme_id
	u.check(here.size() > 15 and _coin_words(here).is_empty(), "P6: of the %d rules it offers none is about coin" % here.size(), _coin_words(here))
	u.check(there.size() > here.size() and not _coin_words(there).is_empty(), "planted: the default setting's own list has such rules (%d)" % (there.size() - here.size()))
	d.seen.clear()
	d.read_card()
	_no_coin("at the start")

	# day 1: a wage in goods, a wrong, a guest's night
	await _do("P1", "the work is taken", "bone_lodge", ["take:bare_racks"])
	await _do("P1", "three baskets", "fish_weir", ["gather", "gather", "gather"])
	var hides := _has("mammoth_hide")
	var meat := _has("smoked_meat")
	await _do("P1", "and hung", "racks_bare", ["end:hang"])
	u.check(_has("mammoth_hide") == hides + 1 and _has("smoked_meat") == meat + 2, "P1: the wage is a hide and two bundles of meat")
	await d.until(func() -> bool: return bool(d.site("racks_hung").get("on", false)), 5.0)
	await _do("P4", "two baskets go under the cloak", "racks_hung", ["act:rob"])
	u.check(_flag("robbed_racks") and _has("river_fish") == 2, "P4: he carries what is not his")
	await _evening()
	await _do("P2", "the first night", HEARTH, ["sleep"])
	u.check((_last().get("paid", {"-": 1}) as Dictionary).is_empty() and _has("river_fish") == 2, "P2: a guest's night costs nothing")

	await _pages()

	# day 2: the wrong is known, and put right in goods
	await d.until(func() -> bool: return d.v.hud.goal_text().contains("Nira"), 5.0)
	u.check(d.v.hud.goal_text().contains("counted"), "P4: in the morning everybody knows: %s" % d.v.hud.goal_text())
	await d.go_to("barter_ring")
	await d.open_here()
	u.check(d.choice_ids().filter(func(i: String) -> bool: return i.begins_with("barter:")).is_empty(), "P4: nobody trades with him", d.choice_ids())
	await d.shut()
	hides = _has("mammoth_hide")
	await _do("P4", "he owns up, and lays two hides down", "bone_lodge", ["take:make_good", "end:lay_hides"])
	u.check(_flag("made_good") and _has("mammoth_hide") == hides - 2, "P4: the penance was two hides")
	u.check((await _reads("barter_ring", "barter:1")) != "", "P4: and the ring trades with him again", d.choice_ids())
	await d.shut()
	_no_coin("after the penance")
	await _evening()
	var row := await _reads(HEARTH, "sleep")
	u.check(row.contains("1 fish basket"), "P2: the second night has its price in goods: %s" % row)
	await d.shut()
	await _do("P2", "it is paid and slept", HEARTH, ["sleep"])
	u.check(_has("river_fish") == 1, "P2: a basket went to the fire", _last())

	# day 3: nothing left to give (the test empties the pack of all the fire takes): a night on trust
	for g: String in ["river_fish", "peat_charcoal", "bone_poles", "smoked_meat", "flint"]:
		ThemeSitesLedger.of(d.v.session).take_good(0, g, float(_has(g)))
	await _evening()
	await _do("P2", "with nothing to give he sleeps on trust", HEARTH, ["sleep"])
	u.check(_flag("owes_fire"), "P2: and owes the fire")
	await d.tap(KEY_F5)
	await d.frames(30)
	ThemeLife.unmark(d.v.session, 0, "owes_fire")
	await d.tap(KEY_F9)
	await d.until(func() -> bool: return _flag("owes_fire"), 60.0)
	await d.frames(20)
	u.check(_flag("owes_fire") and _flag("made_good"), "P6: F5 and F9 keep what is owed and what was put right")

	# day 4: the debt is paid in fish, and two hides buy a place
	await _evening()
	await d.go_to(HEARTH)
	await d.open_here()
	u.check(d.choice_ids().has("sleep (shut)") and d.choice_ids().has("act:settle_fire (shut)"), "P2: the furs are shut to one who owes", d.choice_ids())
	await d.shut()
	await _do("P2", "one basket from the weir", "fish_weir", ["gather"])
	await _do("P2", "settles it", HEARTH, ["act:settle_fire"])
	u.check(not _flag("owes_fire") and _has("river_fish") == 0, "P2: the debt is gone, and the basket")
	hides = _has("mammoth_hide")
	await _do("P3", "two hides for a place of his own", HEARTH, ["act:keep_place"])
	u.check(_flag("place_kept") and _has("mammoth_hide") == hides - 2, "P3: the rent was two hides", hides)
	await _do("P3", "the night in it", HEARTH, ["sleep"])
	u.check((_last().get("paid", {"-": 1}) as Dictionary).is_empty() and not _flag("owes_fire"), "P3: his own place costs him nothing more")

	await _pages()

	# P5: what the default town's law would come for
	var dl: Object = d.v.session.deeds
	var rec: Dictionary = {}
	for k: String in ["ser_aldric", "rowan_ash", "odile_vane", "torwald_reed", "garren_pike", "dain_copper"]:      # before people who see it
		var a: ValleyResidents.Agent = d.v.ai_director.residents.agent(k)
		if a == null or a.phase != ValleyResidents.PH_AT or not (dl.call(&"arrest_goal", 0) as Dictionary).is_empty():
			continue
		await d.walk(a.pos, 1.7, 60.0)
		for _i in 3:
			rec = dl.call(&"record", 0, &"Assault", {"victim_key": k, "pos": d.at(), "observers": d.v._deeds_presenter().observers()})
			await d.frames(40)
	u.check(not (await _arrest_card(6.0)), "P5: no arrest card opens in the camp", [rec, dl.call(&"arrest_goal", 0)])

	# P6
	_no_coin("after four days")
	var bad := {}
	for t: String in d.seen:
		if not words.found_in(t).is_empty():
			bad[t.left(140)] = words.found_in(t)
	u.check(bad.is_empty(), "P6: %d different texts drawn, none names coin or the default town" % d.seen.size(), bad)
	var symbols: Dictionary = dl.dialogue.grammar.get(&"symbols")
	var called := _called(symbols)
	u.check(called.size() > 300 and _coin_words(called).is_empty(), "P6: of %d lines that may be called across the camp none names coin, drawn or not" % called.size(), _coin_words(called))
	var later := RegEx.create_from_string(LATER)
	var of_later := func(lines: Dictionary) -> Array: return lines.keys().filter(func(t: String) -> bool: return later.search(t) != null and not t.begins_with("#"))
	u.check((of_later.call(called) as Array).is_empty(), "P6: nor a thing these people have not: a gate, a tavern, a god, a king, a bell", of_later.call(called))
	(symbols["bark.idle.any"] as Array).append({"t": "Gate's shut. Are you a knight?", "when": []})
	u.check((of_later.call(_called(symbols)) as Array).size() == 1, "planted: a knight at a gate is found")
	(symbols["bark.idle.any"] as Array).pop_back()
	(symbols["bark.idle.any"] as Array).append({"t": "Spare a penny?", "when": []})
	u.check(_coin_words(_called(symbols)).size() == 1, "planted: one coin word put back among them is found")
	(symbols["bark.idle.any"] as Array).pop_back()
	var hid := _coin_words(ThemeWording.overlaid)
	for s: String in hid:
		print("DEBT: the names-and-nouns overlay put right '%s'" % s.replace("\n", " / "))
	u.check(hid.values().all(func(w: String) -> bool: return w.to_lower() == "purse") and hid.size() <= 3, "P6: under the overlay there is no coin word but the HUD's purse", hid)
	if not (dl.call(&"arrest_goal", 0) as Dictionary).is_empty():
		var list: Variant = ThemeTown.doc()["offers"]
		ThemeTown.doc().erase("offers")
		u.check(await _arrest_card(20.0), "planted: without the theme's list the arrest card is back")
		ThemeTown.doc()["offers"] = list
		await d.shut()
	else:
		u.check(false, "planted: the deed gave the default law nothing to come for, so P5 proves nothing", rec)
	var ring_words: Dictionary = ThemeSitesLedger.exchange_rule()["words"]
	var own_word: String = ring_words["you_carry"]
	ring_words["you_carry"] = "Your coin"
	d.seen.clear()
	await d.go_to("barter_ring")
	await d.open_here()
	d.look()
	await d.shut()
	ring_words["you_carry"] = own_word
	u.check(not _coin_words(d.seen).is_empty(), "planted: one coin word put back on the ring's card is caught", d.seen.keys())
	d.v.hud.show_toast("That will be two coppers from your purse.")
	ThemeWording.forget()
	await d.frames(4)
	d.seen.clear()
	d.look()
	u.check(d.seen.keys().any(func(t: String) -> bool: return words.found_in(t).size() >= 2), "planted: a line with coin in it is caught", d.seen.keys())
	print("%d key presses" % d.keys)
	quit(u.finish())
