extends "res://tests/qa/pt15/qa_keep.gd"
## QA AUDIT_14: a save whose magic an older build had emptied, continued: is he told once what came back (SK's 45ad2aef66)? Nothing is pressed;
## each second for 40: a card of the magic, what waits to be told, held, in the saddle, every text on the screen that is new. root=<folder>
func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("root="):
			root_dir = s.trim_prefix("root=")
	p = PT.new(self, "told")
	(load("res://ui/kit/modal_card.gd") as GDScript).set(&"force", true)
	var la: RealmLauncher = FD.make_launcher(self, root_dir, "across")
	for _i in 8:
		await process_frame
	(la.menu_node.find_child("ContinueButton", true, false) as Button).pressed.emit()
	if not await wait_valley(la, 400000):
		print("[told] no world")
		quit(1)
		return
	p.j = {"ok": true, "launcher": la, "v": p.v, "tmp": root_dir}
	var c := SpellCraft.of(p.v.session)
	var was := {}
	for i in 40:
		var ml: Variant = ValleyLife.of(p.v).provider("magic")
		var all_: Array = []
		p._collect_text(root, all_)
		var news: Array = all_.filter(func(x: Variant) -> bool: return not was.has(str(x)))
		for x: Variant in news:
			was[str(x)] = true
		print("[told] +%d s | waits to be told %s | schools %s | card_hold %s held %s mounted %s modal %s | provider %s card %s | new on the screen: %s" % [i, str(c.mended), str(c.to_dict(0).get("schools")), p.v.card_hold(),
			p.v.world.is_held(p.v.player_actor), ValleyMounts.of(p.v).is_mounted(0), p.v._is_any_modal_open(), str(ml), str((ml as Object).call(&"card")) if ml is Object and (ml as Object).has_method(&"card") else "-", " | ".join(PackedStringArray(news)).left(500)])
		await p.idle(1.0)
	print("[told] errors %d %s" % [p.trap.count, str(p.trap.lines).left(500)])
	quit(0)
