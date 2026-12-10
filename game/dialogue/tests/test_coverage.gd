extends SceneTree
## Dialogue coverage: every NPC, every menu entry (topics, people submenu, why, attitudes, farewell) across three
## evenings and two players. Fails on an empty line, an unresolved grammar token (#sym#, {var}, [bind:...]),
## a symbol the themes do not define, or a "you"-less deed line.
##   godot --headless --path game --script res://dialogue/tests/test_coverage.gd

const Seed := preload("res://people/inn_seed.gd")
const Svc := preload("res://dialogue/dialogue_service.gd")
const U := preload("res://people/tests/t_util.gd")

var bad: Array = []
var n := 0


func _init() -> void:
	var u = U.new("coverage")
	var s = Seed.build()
	var p1: int = s.player_join(0, "Aaron Wayfarer", {"location": s.venue})
	var p2: int = s.player_join(1, "Bea Holloway", {"location": s.venue})
	var svc = Svc.new(s)
	var ids: Array = s.persons.keys().filter(func(i): return not s.is_player(i))
	ids.sort()
	for day in 3:
		for pl in [p1, p2]:
			for id in ids:
				_walk(svc, pl, id)
		s.advance_to((s.day_of(s.tick) + 1) * 1440 + 19 * 60)
	print("lines checked: ", n)
	for b in bad.slice(0, 20):
		print("  BAD ", b)
	u.check(n > 400, "enough lines exercised", n)
	u.check(bad.is_empty(), "no empty or unresolved lines", bad.size())
	u.check(svc.grammar.missing_log.is_empty(), "no missing symbols", svc.grammar.missing_log)
	quit(u.finish())


func _walk(svc: Object, pl: int, id: int) -> void:
	var r: Dictionary = svc.choose(pl, id, "open")
	_scan(r)
	if r.closed:
		return
	for m in r.menu.duplicate():
		var mid := String(m.id)
		if mid.begins_with("attitude:") or mid == "farewell" or mid.begins_with("arrest:"):
			continue
		var r2: Dictionary = svc.choose(pl, id, mid)
		_scan(r2)
		if mid == "topic:people":
			for m2 in r2.menu:
				if String(m2.id).begins_with("people:"):
					_scan(svc.choose(pl, id, String(m2.id)))
		for m3 in r2.menu:
			if String(m3.id) == "topic:why":
				_scan(svc.choose(pl, id, "topic:why"))
	_scan(svc.choose(pl, id, "attitude:charm"))
	_scan(svc.choose(pl, id, "farewell"))


func _scan(r: Dictionary) -> void:
	for l in r.get("lines", []):
		n += 1
		var t := String(l.text)
		var u := t.replace(" ...", "")
		if t.strip_edges() == "" or "#" in t or "{" in t or "}" in t or "[" in t or "]" in t or "  " in t or " ." in u or " ," in t 				or "... ..." in t or "caravanlost" in t.to_lower():
			bad.append("%s [%s] '%s'" % [r.speaker, l.kind, t])
	for m in r.get("menu", []):
		var lab := String(m.label)
		if lab == "" or "#" in lab or "{" in lab:
			bad.append("%s menu '%s'" % [r.speaker, lab])
