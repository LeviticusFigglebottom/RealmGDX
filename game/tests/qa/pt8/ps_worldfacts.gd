extends "res://tests/qa/pt6/pq_folk.gd"
## QA AUDIT_8: what the Chronicle holds on the first day of a world (living realms, their governments and shares, the town's lord),
## beside what the card in New Journey promises. preset=<id> seed=N
func _run() -> void:
	p = PT.new(self, "facts")
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	var ch: Object = p.v.session.chronicle
	var all: Array = ch.call(&"get_realms")
	var t := 0
	for r: Dictionary in all:
		if bool(r.get("alive", false)):
			t += int(r.get("settlements", 0))
	for r: Dictionary in all:
		if bool(r.get("alive", false)) and int(r.get("settlements", 0)) > 0:
			print("[facts] %s | %s | %d settlements of %d" % [r.get("name"), r.get("government"), int(r.settlements), t])
	print("[facts] what the people's words are chosen by: %s" % str(TownWorld.of_session(p.v.session)))
	quit(0)
