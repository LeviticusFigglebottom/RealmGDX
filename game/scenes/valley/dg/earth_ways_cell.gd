class_name EarthWaysCell
extends RefCounted
## Out of the lock-up (ValleyLawLife's timber pen on open ground): with a spoon kept from the bowl, or a pick the watch
## did not take, a hole under the straw and the sill that comes up beyond the bars. The rows stand on the lock-up's own
## card (`dress`, `choose`: one line each in valley_law_life.gd). The hole is ValleyEarth's: how far it is, is counted in
## the ground, so it stays between sentences, and whoever digs there digs it on. A spell of work may be heard; the watch
## finds the empty cell on its morning round, wants him again with the hours he owes, and later lays the floor in stone.
## Nobody is shut in by this: the sentence runs whatever he does.

const HEAR := 1
const PACK := 2

var notice := ""


static func num(key: String) -> float:
	return EarthWays.num("cell", key)


func _law(lv: Node) -> ValleyLaw:
	return ValleyLaw.of(lv.get(&"session"))


## Where the hole goes: {at (the bars' foot), dir (from the gate straight back), out}. {} without a lock-up.
func line_of(lv: Node) -> Dictionary:
	var ll := ValleyLawLife.of(lv)
	var pl := ll.places(lv) if ll != null else {}
	if pl.is_empty():
		return {}
	var c: Vector3 = pl.cell
	var d: Vector3 = c - (pl.cell_door as Vector3)
	var dir := Vector3(d.x, 0.0, d.z).normalized()
	var at := c + dir * num("bars_m")
	at.y = EarthWaysEarth.base_y(lv, at.x, at.z)
	return {"at": at, "dir": dir, "out": c + dir * num("stand_out_m")}


func path(lv: Node) -> Array[Vector3i]:
	var g := line_of(lv)
	if g.is_empty():
		return []
	return EarthWaysEarth.in_ground(lv, EarthWaysEarth.under(g.at, g.dir, num("near_m"), num("far_m"), num("half_w_m"), num("depth_m"), num("roof_m"), 0.3))


func progress(lv: Node) -> float:
	return EarthWaysEarth.gone(lv, path(lv))


func paved(lv: Node) -> bool:
	return int(EarthWays.state(lv).part("cell").get("paved", 0)) == 1


## What he can dig with here: the pick the watch missed, else the spoon, else "".
func tool(lv: Node, slot: int) -> String:
	var ss := EarthWays.state(lv).of_slot(slot)
	if int(ss.get("no_pick", 0)) == 0 and EarthWays.tool_item(EarthWays.ledger(lv), slot, "pick") != null:
		return "pick"
	return "spoon" if int(ss.get("spoon", 0)) == 1 else ""


func hear_chance(lv: Node, slot: int) -> float:
	var t := tool(lv, slot)
	var night := EarthWays.in_hours(EarthWays.minute_of_day(lv), EarthWays.cfg("cell").get("night", []) as Array)
	return clampf(num("hear_night" if night else "hear_day") * float((EarthWays.cfg("tools").get(t, {}) as Dictionary).get("noise", 1.0)), 0.0, 1.0)


## ValleyLawLife.open_cell: the hole's facts and rows on the lock-up's card.
func dress(lv: Node, spec: Dictionary) -> void:
	if EarthWaysEarth.node(lv) == null:
		return
	var slot := EarthWays.slot_of(lv)
	var pr := progress(lv)
	var t := tool(lv, slot)
	var through := pr >= 0.999
	var fact := EarthWays.word("cell_hole_done") if through else (EarthWays.word("cell_hole_part") % roundi(pr * 100.0) if pr > 0.001 \
		else EarthWays.word("cell_hole_stone" if paved(lv) else "cell_hole_none"))
	(spec["facts"] as Array).append({"k": EarthWays.word("cell_card_hole"), "v": fact})
	var rows: Array = spec["choices"]
	if through:
		rows.append({"id": "earth_out", "text": EarthWays.word("cell_out"), "enabled": true, "hint": EarthWays.word("cell_out_hint")})
		if _law(lv).held_any(slot):
			rows.append({"id": "earth_out_pack", "text": EarthWays.word("cell_out_pack"), "enabled": true, "hint": EarthWays.word("cell_out_pack_hint")})
	elif t == "":
		rows.append({"id": "earth_spoon", "text": EarthWays.word("cell_keep_spoon"), "enabled": true, "hint": EarthWays.word("cell_keep_spoon_hint")})
	else:
		var hard := paved(lv) and t == "spoon"
		var night := EarthWays.in_hours(EarthWays.minute_of_day(lv), EarthWays.cfg("cell").get("night", []) as Array)
		var hint := EarthWays.word("cell_hint_stone") if hard else EarthWays.word("cell_hint_night" if night else "cell_hint_day")
		rows.append({"id": "earth_dig", "text": EarthWays.word("cell_dig") % t, "enabled": not hard, "hint": hint})
		if night:
			rows.append({"id": "earth_dig_night", "text": EarthWays.word("cell_dig_night"), "enabled": not hard, "hint": hint})
	if notice != "":
		spec["notice"] = {"title": EarthWays.word("cell_card_hole"), "text": notice}
		notice = ""


## ValleyLawLife's card chose `id`. True when it was one of ours.
func choose(lv: Node, id: String) -> bool:
	if not id.begins_with("earth_"):
		return false
	var slot := EarthWays.slot_of(lv)
	var ew := EarthWays.of(lv)
	var ll := ValleyLawLife.of(lv)
	if not _law(lv).serving(slot):
		return true
	var line := ""
	match id:
		"earth_spoon":
			EarthWays.state(lv).of_slot(slot)["spoon"] = 1
			line = EarthWays.word("cell_spoon_kept")
		"earth_dig":
			line = String(dig_spell(lv, slot).line)
		"earth_dig_night":
			line = _dig_night(lv, slot)
		"earth_out":
			go_out(lv, slot, false)
			return true
		"earth_out_pack":
			go_out(lv, slot, true)
			return true
	ew._keep(line)
	if _law(lv).serving(slot) and _law(lv).minutes_left(slot) > 0:
		notice = line
		ll.open_cell(lv)
	else:
		ew.say(lv, line, slot)
	return true


## One spell of work: the time goes by, he may be heard, and if not the hole is further on. {line, heard, progress}
func dig_spell(lv: Node, slot: int) -> Dictionary:
	var t := tool(lv, slot)
	if t == "" or (paved(lv) and t == "spoon"):
		return {"line": EarthWays.word("cell_hint_stone"), "heard": false, "progress": progress(lv)}
	var p := hear_chance(lv, slot)
	ValleyLawLife.pass_minutes(lv, int(num("spell_min")))
	if EarthWays.draw(lv, slot, HEAR, p):
		return {"line": _caught(lv, slot, t), "heard": true, "progress": progress(lv)}
	var cells := path(lv)
	var left: Array[Vector3i] = []
	for c: Vector3i in cells:
		if EarthWaysEarth.solid(lv, c):
			left.append(c)
	var strength := float((EarthWays.cfg("tools").get(t, {}) as Dictionary).get("power", 1.0)) / (2.0 if paved(lv) else 1.0)
	var n := maxi(1, ceili(float(cells.size()) / maxf(1.0, num("spells")) * strength))
	EarthWaysEarth.dig(lv, -1, left.slice(0, n), EarthWays.earth_tool(t))
	var pr := progress(lv)
	return {"line": EarthWays.word("cell_through" if pr >= 0.999 else "cell_dug"), "heard": false, "progress": pr}


func _dig_night(lv: Node, slot: int) -> String:
	var hours: Array = EarthWays.cfg("cell").get("night", [])
	for _i in 12:
		var r := dig_spell(lv, slot)
		if bool(r.heard) or float(r.progress) >= 0.999 or _law(lv).minutes_left(slot) <= 0:
			return String(r.line)
		if not EarthWays.in_hours(EarthWays.minute_of_day(lv), hours):
			break
	return EarthWays.word("cell_dug_night")


## Heard at it: the tool goes, some hours are added, and part of the hole is stamped in.
func _caught(lv: Node, slot: int, t: String) -> String:
	var ss := EarthWays.state(lv).of_slot(slot)
	if t == "spoon":
		ss["spoon"] = 0
	else:
		ss["no_pick"] = 1
	_law(lv).add_hours(slot, int(num("caught_hours")), int(num("max_left_hours")))
	var cells := path(lv)
	var open: Array[Vector3i] = []
	for c: Vector3i in cells:
		if not EarthWaysEarth.solid(lv, c):
			open.append(c)
	open.reverse()
	EarthWays.of(lv).close_ground(lv, open.slice(0, ceili(open.size() * num("stamp_back"))), EarthWaysEarth.MAT_EARTH)
	return EarthWays.word("cell_heard") % ValleyLawLife._hours(_law(lv).minutes_left(slot)) + EarthWays.word("cell_heard_" + t)


## Under the bars. `pack`: he takes what the watch holds, and may be heard at the peg.
func go_out(lv: Node, slot: int, pack: bool) -> Dictionary:
	if progress(lv) < 0.999 or not _law(lv).serving(slot):
		return {"ok": false}
	var lw := _law(lv)
	var owed := lw.minutes_left(slot)
	var heard := pack and EarthWays.draw(lv, slot, PACK, num("pack_hear"))
	var now := EarthWays.tick_of(lv)
	lw.dig_out(slot, pack)
	var ss := EarthWays.state(lv).of_slot(slot)
	ss["spoon"] = 0
	ss["no_pick"] = 0
	ss["gone"] = {"tick": now, "owed": owed, "round": now if heard else now + posmod(int(num("round_hour")) * 60 - EarthWays.minute_of_day(lv), 1440), "found": 0}
	var out: Vector3 = line_of(lv).out
	out.y = EarthWaysEarth.ground_y(lv, out.x, out.z)
	var a: Variant = lv.get(&"player_actor")
	if a is Node3D:
		(lv.get(&"world") as Object).call(&"teleport_player", a, out + Vector3(0.0, 0.1, 0.0))
		(a as Object).set(&"velocity", Vector3.ZERO)
	EarthWays.journal(lv, slot, EarthWays.word("cell_journal_title"), EarthWays.word("cell_journal"))
	EarthWays.of(lv).say(lv, EarthWays.word("cell_free_heard" if heard else ("cell_free_pack" if pack else "cell_free")), slot)
	return {"ok": true, "heard": heard, "owed": owed}


# ------------------------------------------------------------------ the frame

func tick(lv: Node, slot: int, ew: EarthWays) -> void:
	var zzt := Time.get_ticks_usec()
	var st := EarthWays.state(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_cell.gd tick:208")
	var ss := st.of_slot(slot)
	zzt = LoadTrace.zz(zzt, "earth_ways_cell.gd tick:209")
	var gone: Dictionary = ss.get("gone", {})
	zzt = LoadTrace.zz(zzt, "earth_ways_cell.gd tick:210")
	var lw := _law(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_cell.gd tick:211")
	if lw == null:
		return
	zzt = LoadTrace.zz(zzt, "earth_ways_cell.gd tick:213")
	var now := EarthWays.tick_of(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_cell.gd tick:214")
	if int(ss.get("no_pick", 0)) == 1 and not lw.serving(slot):
		ss["no_pick"] = 0                      # let out: his pick comes off the bars with his other things
	zzt = LoadTrace.zz(zzt, "earth_ways_cell.gd tick:216")
	if not gone.is_empty() and lw.serving(slot):
		# taken again: the hours he owes are in the new sentence already (ValleyLaw.start_sentence)
		ss["gone"] = {}
	elif not gone.is_empty() and int(gone.get("found", 0)) == 0 and now >= int(gone.get("round", 0)):
		gone["found"] = 1
		var c := st.part("cell")
		c["found"] = 1
		c["found_tick"] = now
		var ll := ValleyLawLife.of(lv)
		lw.charge_break(slot, ll.places(lv).cell)
		ew.say(lv, EarthWays.word("cell_found"), slot)
	zzt = LoadTrace.zz(zzt, "earth_ways_cell.gd tick:227")
	var cs := st.part("cell")
	zzt = LoadTrace.zz(zzt, "earth_ways_cell.gd tick:228")
	if int(cs.get("found", 0)) == 1 and int(cs.get("paved", 0)) == 0 and now >= int(cs.get("found_tick", 0)) + int(num("pave_days")) * 1440 and not lw.serving(slot):
		var a: Variant = lv.get(&"player_actor")
		var g := line_of(lv)
		if a is Node3D and not g.is_empty() and ((a as Node3D).global_position - (g.at as Vector3)).length() > 12.0:
			EarthWays.of(lv).close_ground(lv, path(lv), EarthWaysEarth.MAT_STONE)
			cs["paved"] = 1
			ew.say(lv, EarthWays.word("cell_paved"), slot)
