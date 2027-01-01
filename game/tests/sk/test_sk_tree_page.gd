extends SceneTree
## Cloud SK (SPEC_LEDGER V122): the twenty skills and their trees on the Character page (K), by keys, from New Journey.
## Seeded, said here: practice is given to the skill book until the hero has grown a level (days of play), so one focus
## point is his the way it always comes; blades stand at 55: the start chose the first tier itself, the second is open, eight are to come.
##   TP0  New Journey boots; practice brings a focus point
##   TP1  K, Skills: six attributes, twenty skills with level and limit; no old card (0 to 100) is left on the page
##   TP2  Blades opened by keys: ten tiers; the open one with two buttons and both perks' words, the next one unfolded,
##        the others one line each
##   TP3  a focus point put on it by keys: the limit is 30 higher and the page says so (planted: another skill has not moved)
##   TP4  the open choice taken by keys; its tier is folded and names the perk; the keys are still on it
##   TP5  a far tier unfolds under the key and says what both perks do, and folds again
##   TP6  a skill pressed on the overview opens its tree; quick save and quick load keep the focus and the perk
## Run: godot --headless --path game --script res://tests/sk/test_sk_tree_page.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("sk_tree_page: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 7 else 0)


func _key(action: StringName) -> void:
	await J.press(self, action)
	await J.frames(self, 4)


func _page() -> CharacterScreen:
	for n: Node in root.find_children("CharacterScreen", "", true, false):
		if n is CharacterScreen and (n as CharacterScreen).is_visible_in_tree():
			return n
	return null


## Walks the focus to the page's button by the arrow keys (nearer each step) and presses it. False when they never reach it.
func _to(name_of: String) -> bool:
	var way: Array = []
	for _i in 60:
		var f := root.get_viewport().gui_get_focus_owner()
		var page := _page()
		var goal := (page.find_child(name_of, true, false) if not name_of.begins_with("Leaf_") else root.find_child(name_of, true, false)) as Control if page != null else null
		if goal == null:
			break
		if f == goal:
			await _key(&"ui_accept")
			return true
		if f == null:
			await _key(&"ui_down")
			way.append("none")
			if root.get_viewport().gui_get_focus_owner() == null:
				break
			continue
		way.append(String(f.name))
		var d := goal.get_global_rect().get_center() - f.get_global_rect().get_center()
		var dirs: Array[StringName] = [&"ui_down" if d.y > 0.0 else &"ui_up", &"ui_right" if d.x > 0.0 else &"ui_left"]
		if (absf(d.y) < absf(d.x)) != (way.count(String(f.name)) > 1):      # the longer way first; the other when it led nowhere
			dirs.reverse()
		for a: StringName in dirs:
			await _key(a)
			if root.get_viewport().gui_get_focus_owner() != f:
				break
	print("INFO keys did not reach %s: %s" % [name_of, " > ".join(way)])
	return false


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_tree_page", "blade")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("TP0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	v.enable_autosave = false
	var slot := v.local_slot
	var b := SkillBook.of(v.session)
	b.seed_slot(slot, {"levels": {"blade": 55}})
	var had := int(b.free_points(slot)["focus"])
	var n := 0
	while int(b.free_points(slot)["focus"]) <= had and n < 4000:
		b.practise(slot, "short", 6.0, "weapon_hit:short")
		n += 1
	var free := int(b.free_points(slot)["focus"])
	_gate("TP0", free == had + 1, "practice brings a focus point", "%d -> %d" % [had, free])

	await _key(&"open_character")
	await J.frames(self, 20)
	var page := _page()
	var there := page != null and await _to("Leaf_skills")
	if not there:
		_gate("TP1", false, "K, Skills by keys")
		await _end(j)
		return
	var first := page.find_children("Skill_*", "Button", true, false)
	var used := first.all(func(x: Button) -> bool: return b.level(slot, String(x.name).trim_prefix("Skill_")) > 0) and first.size() < 20
	used = used and await _to("Untried")
	var rows := page.find_children("Skill_*", "Button", true, false)
	var said := _words()
	_gate("TP1", used and rows.size() == 20 and not said.contains("/100") and not said.contains("Dummy") \
		and b.attribute_ids().all(func(a: String) -> bool: return said.contains("%s %d" % [b.word("attributes", a), b.attr(slot, a)])), "the skills he has used first, all twenty unfolded, six attributes beneath", "%d rows; %s" % [rows.size(), said.left(260)])

	var opened := await _to("Skill_blade")
	var tiers := page.find_children("Tier_*", "Button", true, false)
	var pr := b.pair("blade", 2)
	var nx := b.pair("blade", 3)
	var far := b.pair("blade", 5)
	said = _words()
	_gate("TP2", opened and tiers.size() == 10 and page.find_children("Take_*", "Button", true, false).size() == 2 and _says(b, pr) and _says(b, nx) and not said.contains(b.word("perks", far[0], "doc")),
		"ten tiers, the open one to choose from", "%s" % [tiers.map(func(x: Button) -> String: return x.text)])

	var lim := b.limit(slot, "blade")
	var other := b.limit(slot, "medicine")
	var put := await _to("Focus_add")
	_gate("TP3", put and int(b.free_points(slot)["focus"]) == free - 1 and b.limit(slot, "blade") == mini(300, lim + 30) and b.limit(slot, "medicine") == other and _words().contains("of a limit of %d" % b.limit(slot, "blade")),
		"a focus point put on it by keys", "limit %d -> %d; '%s'" % [lim, b.limit(slot, "blade"), page.get_status_message()])

	var took := await _to("Take_2_b")
	var at := root.get_viewport().gui_get_focus_owner()
	_gate("TP4", took and b.chosen(slot, "blade", 2) == String(pr[1]) and at != null and String(at.name) == "Tier_2" and (at as Button).text.contains(b.word("perks", pr[1])) and page.find_children("Take_*", "Button", true, false).is_empty(),
		"the open choice is taken by keys", "%s; keys on %s" % [b.chosen(slot, "blade", 2), at])

	var un := await _to("Tier_5")
	var unfolded := un and _says(b, far)
	await _key(&"ui_accept")
	_gate("TP5", unfolded and not _says(b, far), "a far tier unfolds and folds under the key")

	await _to("Leaf_you")
	var over := await _to("Skill_blade")
	var med := page.get_active_tab() == &"skills" and _words().contains(b.word("skills", "blade", "doc"))
	await _key(&"open_character")
	await _key(&"quick_save")
	await _key(&"quick_load")
	await J.frames(self, 30)
	b = SkillBook.of(v.session)
	_gate("TP6", over and med and b.chosen(slot, "blade", 2) == String(pr[1]) and b.limit(slot, "blade") == mini(300, lim + 30), "the first leaf opens a tree; a save keeps focus and perk",
		"%s %s %s %d" % [over, med, b.chosen(slot, "blade", 2), b.limit(slot, "blade")])
	await _end(j)


func _words() -> String:
	var out := ""
	for l: Node in _page().find_children("*", "", true, false):
		if (l is Label or l is Button) and (l as Control).is_visible_in_tree():
			out += String(l.get("text")) + " | "
	return out


func _says(b: SkillBook, pair: Array) -> bool:
	var said := _words()
	return pair.all(func(p: Variant) -> bool: return said.contains(b.word("perks", String(p), "doc")))
