extends SceneTree
## Cloud X (docs/cloud/x/OWN_LIFE.md, 6.1): what is open near a life in its first hour, asked of the running valley: on arrival, at
## seven the next morning, and at ten. A tool, NOT a CI test. The world and the way to begin come by the environment.
##   LIFE_PRESET=dark_age LIFE_SEED=2 LIFE_WAY=servant godot --headless --path game --script res://tests/life/count_matters.gd

const TD := preload("res://tests/townlife/town_drive.gd")
const LC := preload("res://tests/life/life_country.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	var preset := OS.get_environment("LIFE_PRESET")
	var way := OS.get_environment("LIFE_WAY")
	var c: RefCounted = LC.new()
	c.D = TD.new(self, "count_matters")
	var j: Dictionary = await c.D.boot(way, int(OS.get_environment("LIFE_SEED")), {"preset": preset})
	c.v = c.D.v
	if not bool(j.get("ok", false)):
		print("BOOT ", j)
		quit(1)
		return
	var orient := ValleyOrientation.of(c.v)
	orient.choose("skip")
	print("WHO ", JSON.stringify(orient.takeover_info()))
	await c.seconds(8.0)
	_row(c, "arrival")
	for h: float in [7.0, 10.0]:
		await c.pass_to_hour(h)
		await c.seconds(5.0)
		_row(c, "morning %d" % int(h))
	quit(await c.end("COUNT"))


func _row(c: RefCounted, when: String) -> void:
	var v: LivingValley = c.v
	var s: ValleySession = v.session
	var slot := int(v.local_slot)
	var t := TownMatters.of(s)
	var pleas: Array = PleaBook.of(s).runs(slot).values().map(func(r: Dictionary) -> String: return "%s:%s" % [r.get("scene", "?"), r.get("state", "?")])
	var notices: Array = s.quest_board.notices(slot).map(func(n: Dictionary) -> String: return "%s%s/%s/%s" % [n.source, "" if bool(n.local) else "(far)", n.get("days_remaining", "?"), n.title])
	var asks: Array = []
	var res := TownDuty._residents(v)
	if res != null:
		for giver: Dictionary in s.quest_board.errand_book().rows():
			var g := String(giver.get("giver", ""))
			if g != "" and not asks.has(g) and not s.quest_board.errand_book().offer_of(slot, g).is_empty():
				asks.append(g)
	if when == "morning 7":
		for n: Dictionary in s.quest_board.notices(slot):
			print("FULL ", JSON.stringify(n))
	var war := ValleyWarCampaign.of(v)
	print("ROW ", JSON.stringify({"preset": OS.get_environment("LIFE_PRESET"), "seed": OS.get_environment("LIFE_SEED"), "way": OS.get_environment("LIFE_WAY"), "when": when,
		"hour": snappedf(c.hour(), 0.1), "matter": String(t.cur.get("id", "")), "event": String(t.ev.get("id", "")), "could": (ValleyMatters.events(v) as Array).size(),
		"pleas": pleas, "notices": notices, "errand_givers": asks, "duty": String(TownDuty.record(v).get("boss", "")), "duty_task": str(TownDuty.record(v).get("task", {})),
		"war": war.pending() if war != null else [], "kin": String(TownKin.record(v).get("kind", ""))}))
