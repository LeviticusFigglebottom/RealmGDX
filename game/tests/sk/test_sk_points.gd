extends SceneTree
## Cloud SK (SPEC_LEDGER P02): the points a character earns are spent on the Character page (K), by keys, from New Journey.
## Seeded, said here: practice is given to the skill book until the hero has grown three levels (days of play), so one
## attribute point is his the way it always comes; blades stand at 25 so that a choice is open.
##   PT0  New Journey boots; practice brings an attribute point
##   PT1  K opens the page; its Growth section shows the points left, six attributes and what one more gives
##   PT2  by keys alone: Raise on Might; Might is one higher, the point is gone, every Raise button is shut and says why
##   PT3  felt: the same practice with a blade teaches more than before, and the limit is 20 higher (planted: Lore, not raised)
##   PT4  the open choice is taken by keys on the same page
##   PT5  quick save and quick load keep both
## Run: godot --headless --path game --script res://tests/sk/test_sk_points.gd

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
	print("sk_points: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 6 else 0)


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
		if absf(d.y) < 6.0 or way.count(String(f.name)) > 1:
			dirs.reverse()
		for a: StringName in dirs:
			await _key(a)
			if root.get_viewport().gui_get_focus_owner() != f:
				break
	print("INFO keys did not reach %s: %s" % [name_of, " > ".join(way)])
	return false


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_points", "blade")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("PT0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	v.enable_autosave = false
	var slot := v.local_slot
	var b := SkillBook.of(v.session)
	b.seed_slot(slot, {"levels": {"blade": 25}})
	var had := int(b.free_points(slot)["attr"])
	var n := 0
	while int(b.free_points(slot)["attr"]) <= had and n < 4000:
		b.practise(slot, "short", 6.0, "weapon_hit:short")
		n += 1
	var free := int(b.free_points(slot)["attr"])
	_gate("PT0", free == had + 1, "practice brings an attribute point", "%d -> %d after %d lessons, level %d" % [had, free, n, b.char_level(slot)])

	await _key(&"open_character")
	await J.frames(self, 20)
	var page := _page()
	var there := page != null and await _to("Waits") and await _to("Leaf_skills")
	var raises := page.find_children("Raise_*", "Button", true, false) if page != null else []
	var words := ""
	for l: Node in (page.find_children("*", "Label", true, false) if page != null else []):
		words += (l as Label).text + " | "
	_gate("PT1", there and raises.size() == 6 and raises.all(func(x: Button) -> bool: return not x.disabled) and words.to_lower().contains("one attribute point to spend" if free == 1 else "%d attribute points to spend" % free) and words.contains("20 levels further"),
		"K shows the points, six attributes and what one more gives", "%d buttons; %s" % [raises.size(), words.left(420)])
	if not there:
		await _end(j)
		return

	var a0 := b.attr(slot, "might")
	var lim0 := b.limit(slot, "blade")
	var rate0 := b.rate(slot, "blade")
	var lore0 := b.rate(slot, "medicine")
	while int(b.free_points(slot)["attr"]) > 0:
		if not await _to("Raise_might"):
			break
	raises = page.find_children("Raise_*", "Button", true, false)
	_gate("PT2", b.attr(slot, "might") == a0 + free and int(b.free_points(slot)["attr"]) == 0 and raises.is_empty(),
		"the point is spent on Might by keys, and nothing is offered any more", "Might %d -> %d, %d left; '%s'" % [a0, b.attr(slot, "might"), int(b.free_points(slot)["attr"]), page.get_status_message()])
	_gate("PT3", b.limit(slot, "blade") == mini(300, lim0 + 20 * free) and b.rate(slot, "blade") > rate0 * 1.1 and is_equal_approx(b.rate(slot, "medicine"), lore0),
		"a blade is learned faster and further; Lore is as it was", "limit %d -> %d, rate %.3f -> %.3f; Lore %.3f -> %.3f" % [lim0, b.limit(slot, "blade"), rate0, b.rate(slot, "blade"), lore0, b.rate(slot, "medicine")])

	var wait := b.pending(slot)
	var want: Dictionary = wait[0] if not wait.is_empty() else {}
	var picked := not want.is_empty() and await _to("Skill_%s" % want["skill"]) and await _to("Take_%d_b" % int(want["tier"]))
	_gate("PT4", picked and b.has_perk(slot, String(want.get("b", ""))), "the open choice is taken by keys", "%s: %s" % [want, page.get_status_message()])
	await _key(&"open_character")

	await _key(&"quick_save")
	b.state(slot)
	await _key(&"quick_load")
	await J.frames(self, 30)
	b = SkillBook.of(v.session)
	_gate("PT5", b.attr(slot, "might") == a0 + free and b.has_perk(slot, String(want.get("b", ""))) and int(b.free_points(slot)["attr"]) == 0, "a save keeps both",
		"Might %d, %d points" % [b.attr(slot, "might"), int(b.free_points(slot)["attr"])])
	await _end(j)
