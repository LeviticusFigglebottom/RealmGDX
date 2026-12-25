extends SceneTree
## VISION P3: ready-made characters. Every one in people/data/creator/pregens.json is built from parts a player can
## choose (face preset, one option per lifepath stage, a discipline), validates clean, and the creator's
## "Ready-made characters" row takes one whole and shows its summary; the journey's background then carries it.
## Run: godot --headless --path game --script res://people/creator/tests/test_creator_pregens.gd

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


## True when one of the card's labels carries `words`.
func _card_says(card: Button, words: String) -> bool:
	return card.find_children("*", "Label", true, false).any(func(l: Node) -> bool: return (l as Label).text.contains(words))


func _gate(gid: String, cond: bool, title: String, detail: Variant = "") -> void:
	var line := "[%s] %s%s" % [gid, title, ("" if str(detail) == "" else " -- " + str(detail))]
	if cond:
		_passed += 1
		print("  [PASS] " + line)
	else:
		_failed += 1
		printerr("  [FAIL] " + line)


func _frames(n: int = 2) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	var pg := CreatorRules.pregens()
	_gate("PG01", pg.size() >= 6, "at least six ready-made characters", pg.size())
	var bad: Array[String] = []
	var ids := {}
	var names := {}
	var drives := {}
	var discs := {}
	for p_v: Variant in pg:
		var p: Dictionary = p_v
		var pid := String(p.get("id", ""))
		if pid == "" or ids.has(pid):
			bad.append("id '%s' missing or repeated" % pid)
		ids[pid] = true
		names[String(p.get("name", ""))] = true
		for k: String in ["name", "title", "pitch"]:
			if String(p.get(k, "")).strip_edges() == "":
				bad.append("%s: no %s" % [pid, k])
		if HeroLook.preset(String(p.get("face", ""))).is_empty():
			bad.append("%s: unknown face '%s'" % [pid, String(p.get("face", ""))])
		var lp: Dictionary = p.get("lifepath", {}) if p.get("lifepath") is Dictionary else {}
		for sid: String in CreatorRules.stage_ids():
			var o := CreatorRules.option(String(lp.get(sid, "")))
			if o.is_empty() or String(o.get("stage", "")) != sid:
				bad.append("%s: lifepath.%s unknown '%s'" % [pid, sid, String(lp.get(sid, ""))])
		drives[String(lp.get("drive", ""))] = true
		discs[String(p.get("discipline", ""))] = true
		var c := CreatorRules.pregen_creator(pid)
		var errs := CreatorRules.validate(c)
		if c.is_empty() or not errs.is_empty():
			bad.append("%s: %s" % [pid, str(errs)])
	_gate("PG02", bad.is_empty(), "each is made of real parts and validates clean", str(bad))
	_gate("PG03", names.size() == pg.size(), "every name differs", names.size())
	_gate("PG04", discs.size() == CreatorRules.discipline_ids().size(), "every discipline is offered by at least one", str(discs.keys()))
	_gate("PG05", drives.size() >= 4, "they want different things (four or more drives)", str(drives.keys()))
	_gate("PG06", CreatorRules.pregen_creator("no_such_one").is_empty(), "an unknown id gives nothing")

	var cc := CharacterCreator.new()
	root.add_child(cc)
	await _frames()
	cc.open(4242, ["Aldwyn Marsh"])
	await _frames()
	var row := cc.find_child("PregenRow", true, false)
	_gate("PG07", row != null and row.get_child_count() == pg.size(), "the Look page opens with a row of ready-made characters", (row.get_child_count() if row else -1))
	var btn := cc.find_child("Pregen_sellsword", true, false) as Button
	_gate("PG08", btn != null and _card_says(btn, "Hale Corrow") and _card_says(btn, "The Sellsword") and _card_says(btn, "Raised behind a march fort"), "each card names the character, who they are and what drives them")
	if btn != null:
		btn.pressed.emit()
	await _frames()
	var r := cc.result()
	var want := CreatorRules.pregen_creator("sellsword")
	_gate("PG09", cc.page == "summary" and r.name == "Hale Corrow" and r.digest == want.digest, "pressing one takes it whole and shows its summary", "%s %s" % [cc.page, r.name])
	cc.set_page("lifepath")
	cc.choose_discipline("bow")
	_gate("PG10", cc.result().discipline == "bow" and cc.result().name == "Hale Corrow", "the player can still change any part after")
	var bg := CreatorJourney.background_with_creator({"id": "bg_x", "archetype": "wanderer"}, want)
	_gate("PG11", String(bg.get("character_name", "")) == "Hale Corrow" and bg.has("starting_coin"), "the journey's background carries the ready-made character's name and purse", str(bg))
	cc.queue_free()
	await _frames()
	print("test_creator_pregens: %d/%d PASS" % [_passed, _passed + _failed])
	quit(1 if _failed > 0 else 0)
