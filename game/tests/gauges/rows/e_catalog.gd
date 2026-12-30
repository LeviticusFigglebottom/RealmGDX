extends "res://tests/gauges/rows/e_base.gd"
## Every use point of Belorgard at ten in the morning: E, what opens, its rows; Esc. Nothing is chosen. (Finds where the others go.)
## A control that comes out red: a word nobody has (`zz_nothing`) must find nothing, or the search finds anything.


func play() -> void:
	await to_hour(float(opt.get("hour", "10")))
	await p.survey("ten in the morning")
	row("C0", p.find(["zz_nothing"]).is_empty(), "CONTROL: a word nobody has finds nothing")
	var ids: Array = p.points.keys()
	ids.sort()
	var seen := {}
	for id: String in ids:
		var q: Dictionary = p.points[id]
		var k := String(q.prompt)
		if seen.has(k) or (String(q.kind) == "person" and seen.size() > 400):
			continue
		seen[k] = true
		if hour() > 16.5 or hour() < 9.0:
			await to_hour(10.0)
		await p.visit([id])
	row("C1", seen.size() > 30, "use points opened", str(seen.size()))
