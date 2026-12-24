extends "res://tests/qa2/qa_play_drawnin.gd"
## QA, row 12, second look: he slept one night, somebody names a quarrel; from then on he asks what it is about, presses
## every further thing a talk offers about it before anything else, follows the goal line and the map's new marks, and
## goes on for QA_DAYS days: what is it about, who stands where, what could he do, what came of it. Still blind.
var about := ["what is it between", "between", "torwald", "maelis", "side", "right of it", "watch's pay", "hearing", "stand with", "speak for", "council", "matter", "tell them", "agree"]


func rank(b: Button) -> int:
	var t := b.text.to_lower()
	for i in about.size():
		if t.contains(about[i]):
			return i
	return 99


func chase(said: String) -> bool:
	var any := false
	var done := {}
	for i in 8:
		var bs := buttons().filter(func(b: Button) -> bool: return not done.has(b.text) and rank(b) < 99 and not ["court", "steal", "lift", "buy"].any(func(w: String) -> bool: return b.text.containsn(w)))
		if bs.is_empty():
			break
		bs.sort_custom(func(a: Button, b: Button) -> bool: return rank(a) < rank(b))
		var pick: Button = bs[0]
		done[pick.text] = true
		any = true
		print("[drawn]    he says: %s" % pick.text.replace("\n", " ").left(200))
		pick.pressed.emit()
		for _i in 45:
			await process_frame
		hear(said)
		print("[drawn]       now offered: %s" % str(buttons().map(func(b: Button) -> String: return b.text.replace("\n", " ").left(90))).left(900))
	return any


func _run() -> void:
	p = QP.new(self, "quarrel")
	if not bool((await p.boot("sandbox")).get("ok", false)):
		quit(1)
		return
	await p.frames(30)
	await p.sleep_flagon()
	for day in int(OS.get_environment("QA_DAYS")) if OS.has_environment("QA_DAYS") else 3:
		print("[drawn] ==== day %d, %s" % [day + 2, p.clock()])
		p.points.clear()
		await p.survey("day %d" % (day + 2))
		var asked := 0
		for pt: Dictionary in p.points.values():
			if p.hour() > 19.0 or asked > 9:
				break
			var id := String(pt.id)
			var pr := String(pt.prompt).to_lower()
			if not (id.begins_with("talk:") or ["hearing", "torwald", "maelis", "quarrel", "matter", "crowd", "gather"].any(func(w: String) -> bool: return pr.contains(w) or id.contains(w))):
				continue
			if not await p.go_to_point(pt):
				continue
			asked += 1
			await p.press(&"interact")
			await p.frames(20)
			hear(String(pt.prompt))
			if not await chase(String(pt.prompt)):
				print("[drawn]    %s: nothing about it" % pt.prompt)
			await p.close_all()
			hear("after " + String(pt.prompt))
		await p.sleep_flagon()
		hear("the morning")
	print("[drawn] END %s: %d different sentences" % [p.clock(), heard.size()])
	quit(0)
