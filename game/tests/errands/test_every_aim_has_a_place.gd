extends SceneTree
## No aim without a place (QA AUDIT_15: "Find out why the Lamplit Howe has gone dark." had no mark and no word where the Howe is). In the walked
## valley he takes down every notice that hangs there, day after day, and says yes to everybody: whatever he then has in hand has a mark on the
## compass, or the goal line has a reason why there is none just now (they sleep, no stall is open, the day has not come, no road is open).
##   AP1  every open task of six days has its place or its reason; each kind once in the printout
##   AP2  planted: a task whose place nobody knows is found out
##   AP3  an aim whose mark lies outside the town names a way, a town or the place by its name
##   godot --headless --path game --script res://tests/errands/test_every_aim_has_a_place.gd -- [seed=1] [preset=old_empire]      (about four minutes)

const Play := preload("res://tests/stories/story_play_lib.gd")
const Goal := preload("res://quests/quest_goal.gd")
const Where := preload("res://quests/quest_where.gd")
const TOWN_M := 110.0

var fails := 0
var checks := 0
var p: Play


func _ok(id: String, ok: bool, what: String, more: Variant = "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(more).left(2500)])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


## "" when the task `e` has its mark or its reason; else what is wrong.
func _fault(e: Dictionary) -> String:
	return "" if not Goal.place(p.v, 0, e).is_empty() or Where.why_none(p.v, 0, e) != "" else "no mark and no reason"


func _go() -> void:
	var o := {"seed": "1", "preset": "old_empire"}
	for a: String in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	p = Play.new(self, "aims")
	if not await p.boot(int(o.seed), "", KEY_1, true, String(o.preset)):
		_ok("AP1", false, "New Journey")
		quit(1)
		return
	var ql := p.v.session.quest_log
	var bd := p.v.session.quest_board
	var seen := {}
	var bad := {}
	var far_mute := {}
	for d in 6:
		for n: Dictionary in bd.notices(0):
			if not bool(n["accepted"]):
				bd.accept(0, String(n["quest_id"]))
		var book := bd.errand_book()
		for r: Dictionary in book.asked_rows():
			book.take_asked(0, String(r["id"]))
		await p.idle(2.0)
		for e: Dictionary in ql.get_entries(0, "active"):
			var qid := String(e["quest_id"])
			var k := "%s | %s" % [String(e.get("quest_kind", "")) if String(e.get("quest_kind", "")) != "" else qid.get_slice(":", 0), String(e.get("title", ""))]
			var at := Goal.place(p.v, 0, e)
			var why := Where.why_none(p.v, 0, e)
			if not seen.has(k):
				seen[k] = true
				print("  day %d  %s | %s | %s" % [d, k, String(e.get("objective", "")), str((at["pos"] as Vector3).round()) if at.has("pos") else "no mark: %s" % why])
			if _fault(e) != "":
				bad[k] = [String(e.get("objective", "")), d]
			if at.has("pos") and Vector2((at["pos"] as Vector3).x, (at["pos"] as Vector3).z).length() > TOWN_M:
				var said := String(e.get("objective", ""))
				var named: bool = ["north", "south", "east", "west", "road", "trail", "hill", "stones", "terraces", "bridge"].any(func(w: String) -> bool: return said.to_lower().contains(w)) \
					or SettlementTalk.crowd_of(p.v).towns.any(func(t: SettlementCrowd.Town) -> bool: return said.contains(String(t.rec["name"])))
				if not named:
					far_mute[k] = said
		p.v.living_clock.advance_minutes(1440)
		p.v.living_clock.flush_jobs()
		await p.frames(20)
	_ok("AP1", bad.is_empty() and seen.size() >= 10, "%d tasks, each with its mark or its reason" % seen.size(), bad)
	_ok("AP3", far_mute.is_empty(), "an aim out of town says where", far_mute)
	ql.accept_quest(0, {"quest_id": "planted_dark", "quest_kind": "planted", "surfaces": {"title": "The dark hill", "objective": "Find out why the hill has gone dark."}}, 0)
	_ok("AP2", _fault(ql.get_entry(0, "planted_dark")) != "", "planted: an aim nobody knows the place of is found out")
	print("SUMMARY %d/%d" % [checks - fails, checks])
	await p.finish()
	quit(1 if fails > 0 else 0)
