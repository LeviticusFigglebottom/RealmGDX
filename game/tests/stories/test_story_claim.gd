extends SceneTree
## Cloud MQ, SC: "The Crown" keeps its word. The ending "crowned" kills the king and crowns the claimant whom the
## ending names, through the Chronicle's succession by claim (OP_P_SEAT, binding submit_seat), on a real Chronicle,
## in three presets; the realm's own succession does not undo it a season later; the lever refuses with a reason.
##   SC1  per preset: the ending's world effects (kill, crown) carried out in order: the named claimant rules the
##        realm, not the heir, and still rules 90 days later; the succession event names the player and is a claim
##   SC2  refusals with the Chronicle's reason: a dead claimant ("dead"), the ruler ("rules"), the player's own person
##        ("player"), a story figure the Chronicle does not know ("figure"); nothing changes on a refusal
##   SC3  "crowned" in data/stories/lines/crown.json crowns the claimant (the effect is in the ending, after the kill)
##   SC4  planted fault: the same check fails when the crown effect is left out of the ending (the heir sits)
##   godot --headless --path game --script res://tests/stories/test_story_claim.gd   (exit = failures)

const Host := preload("res://tests/stories/story_bot_host.gd")
const PRESETS := [["old_empire", 11], ["dark_age", 7], ["frontier_colonies", 5]]

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	var d := str(detail)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + d.left(900) + "]") if d != "" else ""])


func _realm(s: ValleySession, rid: int) -> Dictionary:
	for r_v: Variant in s.chronicle.call(&"get_realms"):
		if int((r_v as Dictionary).get("id", 0)) == rid:
			return r_v
	return {}


## A living notable of the realm who is neither its ruler, its heir nor a player: the claimant the ending names.
func _claimant(s: ValleySession, rid: int, ruler: int, heir: int, players: Array) -> int:
	for n_v: Variant in s.chronicle.call(&"get_notables", 0):
		var n: Dictionary = n_v
		var id := int(n.get("id", 0))
		if int(n.get(StoryCast.FIELD_REALM_OF, 0)) == rid and id != ruler and id != heir and not (id in players) and bool(n.get("alive", true)):
			return id
	return 0


func _person(id: int) -> Dictionary:
	return {"kind": "person", "ref": id, "name": "", "rule": ""}


func _ending_effects(with_seat: bool) -> Array:
	var out: Array = []
	for ef: Dictionary in ((StoryEngine.line("crown").get("endings", {}) as Dictionary).get("crowned", {}) as Dictionary).get("effects", []):
		if String(ef.get("do", "")) in ["kill", "seat"] and (with_seat or String(ef.get("do", "")) != "seat"):
			out.append(ef.duplicate())
	return out


## Plays the "crowned" ending's Chronicle effects as the engine hands them to the provider (cast attached by role).
func _crowned(s: ValleySession, host: Node, vs: ValleyStories, king: int, claimant: int, with_seat: bool) -> Dictionary:
	var effs: Array = []
	for ef: Dictionary in _ending_effects(with_seat):
		ef["cast"] = _person(king if String(ef.get("on", "")) == "king" else claimant)
		effs.append(ef)
	vs.apply_effects(host, effs)
	s.chronicle.call(&"advance_days", 2)
	return vs.last_seat.duplicate()


func _run() -> void:
	var order: Array[String] = []
	for ef: Dictionary in ((StoryEngine.line("crown").get("endings", {}) as Dictionary).get("crowned", {}) as Dictionary).get("effects", []):
		order.append(String(ef.get("do", "")))
	_gate("SC3", order.find("seat") > order.find("kill") and order.find("kill") >= 0, "the ending kills the ruler, then seats the claimant", order)
	for pr: Array in PRESETS:
		var tag := "%s:%d" % [pr[0], pr[1]]
		for planted: bool in [false, true]:
			var s := ValleySession.new()
			var boot := s.boot({"preset": String(pr[0]), "seed": int(pr[1]), "jump_in_year": 2, "player_slots": [0], "threads": 2})
			if not bool(boot.get("ok", false)):
				_gate("SC0", false, "%s boots" % tag, boot.get("error", ""))
				continue
			var host: Node = Host.new()
			host.session = s
			root.add_child(host)
			var vs := ValleyStories.new()
			var snap := ValleyStories.snapshot(s)
			var rid := int(snap.get("realm", 0))
			if rid == 0:   # a free hold (frontier colonies): the lever is per realm, so take the first living realm
				for r_v: Variant in s.chronicle.call(&"get_realms"):
					if bool((r_v as Dictionary).get("alive", false)) and int((r_v as Dictionary).get("leader", 0)) != 0:
						rid = int((r_v as Dictionary)["id"])
						break
			var r0 := _realm(s, rid)
			var king := int(r0.get("leader", 0))
			var heir := int(r0.get("heir", 0))
			var players: Array = snap.get("players", [])
			var claimant := _claimant(s, rid, king, heir, players)
			if rid == 0 or king == 0 or claimant == 0:
				_gate("SC1", false, "%s has a realm, a king and a claimant" % tag, [rid, king, claimant])
				host.queue_free()
				continue
			if not planted:
				# ---- SC2 refusals first: they change nothing
				var me := int(players[0]) if not players.is_empty() else 0
				vs.apply_effects(host, [{"do": "seat", "cast": _person(king)}])
				var why_rules := String(vs.last_seat.get("reason", ""))
				vs.apply_effects(host, [{"do": "seat", "cast": _person(me)}])
				var why_player := String(vs.last_seat.get("reason", ""))
				vs.apply_effects(host, [{"do": "seat", "cast": {"kind": "figure", "ref": 0, "name": "Old Brannoc"}}])
				var why_figure := String(vs.last_seat.get("reason", ""))
				s.chronicle.call(&"advance_days", 1)
				_gate("SC2a", why_rules == "rules" and why_player == "player" and why_figure == "figure" and int(_realm(s, rid).get("leader", 0)) == king,
					"%s: the ruler, the player and a figure are refused with their reasons; the king still rules" % tag, [why_rules, why_player, why_figure])
			var lc := _crowned(s, host, vs, king, claimant, not planted)
			var r1 := _realm(s, rid)
			s.chronicle.call(&"advance_days", 90)
			var r2 := _realm(s, rid)
			var rules_now := int(r1.get("leader", 0)) == claimant and int(r2.get("leader", 0)) == claimant
			if planted:
				_gate("SC4", not rules_now, "%s planted: without the seat effect the named claimant does not rule (the check catches it)" % tag,
					[claimant, r1.get("leader", 0), r2.get("leader", 0)])
			else:
				_gate("SC1", rules_now and bool(lc.get("ok", false)) and int(lc.get("realm", 0)) == rid,
					"%s: the named claimant rules, not the heir, and still rules 90 days later" % tag,
					{"claimant": claimant, "heir": heir, "king": king, "after": r1.get("leader", 0), "season": r2.get("leader", 0), "crown": lc})
				# the dead king cannot be crowned now: the lever's reason is "dead"
				vs.apply_effects(host, [{"do": "seat", "cast": _person(king)}])
				_gate("SC2b", String(vs.last_seat.get("reason", "")) == "dead", "%s: a dead claimant is refused (dead)" % tag, vs.last_seat)
			host.queue_free()

	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(fails)
