extends SceneTree
## QA, the rows of SLICE_PLAN: a tour of every use point in town. shard=k of=n: every n-th point is his. He walks there,
## presses E, reads the card, and presses every button on it once (each opened anew), except the wicked ones and those
## that carry him away. For each press: what it cost and gave (hour, purse, pack, skills, journal) and what he was told.
## coin=N puts N coppers in his purse first (HARNESS), so that a dear thing can be tried.
##   ... --script res://tests/qa2/qa_play_tour.gd -- shard=0 of=3 coin=2000
const QP := preload("res://tests/qa2/qa_play_common.gd")
const LIB := preload("res://tests/qa/qa_play_lib.gd")
const WICKED := ["steal", "burn", "rob", "fight", "attack", "raid", "threat", "arson", "march", "declare", "travel:", "trip:", "depart", "descend", "poach", "lift", "sabot", "duel", "wait_hour", "wait_dusk", "wait_dark", "lynch"]
var p: QP
var lib: LIB


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func arg(k: String, d: String) -> String:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with(k + "="):
			return s.trim_prefix(k + "=")
	return d


func now() -> Dictionary:
	return {"t": p.tick(), "s": p.state(), "items": lib.items(), "skills": lib.skills()}


func change(a: Dictionary, b: Dictionary) -> String:
	var out: Array = []
	if int(b.t) != int(a.t):
		out.append("%+d min" % (int(b.t) - int(a.t)))
	var d := p.delta(a.s, b.s)
	if d != "":
		out.append(d)
	var it := LIB._dict_diff(a["items"], b["items"])
	if it != "":
		out.append("pack{" + it.left(160) + "}")
	var sk := LIB._dict_diff(a.skills, b.skills)
	if sk != "":
		out.append("skill{" + sk.left(120) + "}")
	return "; ".join(out) if not out.is_empty() else "NOTHING CHANGED"


func _run() -> void:
	p = QP.new(self, "tour")
	var b: Dictionary = await p.boot(arg("way", "sandbox"))
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	lib = LIB.new(self, "tourlib")
	lib.v = p.v
	await p.frames(60)
	var coin := int(arg("coin", "0"))
	if coin > 0:
		p.v.session.surfaces.credit_coin(p.v.local_slot, coin)
		p.v.session.purse.reconcile(p.v.local_slot)
		print("[tour] HARNESS purse: %d" % p.purse())
	await p.survey("arrival")
	var ids: Array = p.points.keys()
	ids.sort()
	var k := int(arg("shard", "0"))
	var n := int(arg("of", "1"))
	for i in ids.size():
		if i % n != k or String(ids[i]) == "door:flagon":
			continue
		var pt: Dictionary = p.points[ids[i]]
		await p.close_all()
		if not await p.go_to_point(pt):
			print("TOUR|%s|gone|he is not where he was, or another word stands there: '%s'" % [ids[i], p.hud_prompt()])
			continue
		var a := now()
		var words := p.v.interact_prompt()
		await p.press(&"interact")
		await p.frames(10)
		var c := p.read_card()
		if c.is_empty():
			var told0 := p.new_toasts()
			var o: Array = []
			if p.modal_state() != "":
				p.visible_text(p.v.hud_orchestrator, o)
			print("TOUR|%s|%s|E|%s|opens '%s'|%s|told %s" % [ids[i], p.clock(), words, p.modal_state(), change(a, now()), str(told0)])
			continue
		var chs: Array = c.choices
		print("TOUR|%s|%s|E|%s|card '%s': %s|%s" % [ids[i], p.clock(), words, c.title, String(c.body).replace("\n", " ").left(220), c.notice])
		for ch: Dictionary in chs:
			var id := String(ch.id)
			var low := (id + " " + String(ch.text)).to_lower()
			if not bool(ch.on):
				print("  OFF|%s|%s|%s" % [id, ch.text, ch.hint])
				continue
			if low.contains("leave") or low.contains("farewell") or id == "back" or WICKED.any(func(w: String) -> bool: return low.contains(w)):
				print("  LEFT|%s|%s|%s" % [id, ch.text, ch.hint])
				continue
			if not p.card_open() or not (p.read_card().get("choices", []) as Array).any(func(x: Dictionary) -> bool: return String(x.id) == id):
				await p.close_all()
				if not await p.go_to_point(pt):
					print("  LOST|%s|the place no longer answers" % id)
					break
				await p.press(&"interact")
				await p.frames(10)
			p.new_toasts()
			var a1 := now()
			var got := await p.click_choice([id])
			await p.frames(12)
			var c2 := p.read_card()
			print("  PRESS|%s|%s|%s|%s|%s|then '%s' %s|told %s" % [id, ch.text, String(ch.hint).left(110), "" if got == id else "CLICKED " + got, change(a1, now()), str(c2.get("title", p.modal_state())), String(c2.get("notice", "")).left(220), str(p.new_toasts())])
			if c2.is_empty() or String(c2.get("title", "")) != String(c.title):
				await p.close_all()
	print("TOUR DONE %s purse %d" % [p.clock(), p.purse()])
	quit(0)
