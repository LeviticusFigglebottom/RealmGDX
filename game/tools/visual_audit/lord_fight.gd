extends "res://tools/visual_audit/dungeon_kind_frames.gd"
## A lord's fight played whole in the living valley, by the game's own keys (Input actions: move, dodge, guard, attack), in a hall laid
## out for him (LordPieces) and entered as every site dungeon is. He who plays sees a sign a third of a second late, steps out of the
## line of what no guard holds, guards the rest, strikes when the lord stands open, and keeps a pillar behind him. Pictures by the
## hero's own camera: at every new thing the lord does, and one every `every` seconds. The log tells the fight move by move.
##   godot --path game --script res://tools/visual_audit/lord_fight.gd -- out=<dir> [kinds=cave,lair] [tier=2] [secs=150] [every=3] [baked=0] [view=tp]
const PLAYS := {"cave": "pillar_troll", "mine": "pillar_troll", "lair": "pillar_troll"}
const SEES_S := 0.32

var _t := 0.0
var _shot := 0
var _luck := RandomNumberGenerator.new()
var _held: Array[StringName] = []
var _tally := {}                         # "<phase> <sign>" -> {came, answered, hit_seen, hit_unseen, for}
var _phases: Array = []                  # [phase, from]
var _charges := {ran = 0, into_pillar = 0, behind = 0}


func _row(phase: int, sg: String) -> Dictionary:
	var k := "phase %d %s" % [phase, "charge" if sg.begins_with("charge") else sg]
	if not _tally.has(k):
		_tally[k] = {came = 0, answered = 0, hit_seen = 0, hit_unseen = 0, hurt = 0.0}
	return _tally[k]


## A place of `kind` with room for him, his four pillars in it: {} when no plan of forty has such a hall.
static func hall_of(kind: String, site_id: String, tier: int, biome: String, from := 0) -> Dictionary:
	for s in range(from, from + 40):
		var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = site_id, seed = 4131 + 131 * s, kind = kind, tier = tier, biome = biome}), DungeonRoster.resolve_knobs({}))
		var pk := DbBossBook.boss_pack(p)
		if pk.is_empty():
			continue
		pk["species"] = "cave_troll"
		if String(DbBossBook.pick(p).get("id", "")) != "pillar_troll":
			continue
		var r: Dictionary = p.levels[int(pk.level)].rooms[String(pk.room)]
		var d: Vector3i = (r.hi as Vector3i) - (r.lo as Vector3i)
		if mini(d.x, d.z) < 300:
			continue
		(p.occupants as Dictionary).packs = [pk]
		pk["escort"] = [0, 0]
		p.mission.boss["lord"] = {pieces = LordPieces.square(r, 144)}
		if LordPieces.violations(p).is_empty():
			p.digest = SiteDungeonPlanner.digest(p)
			print("FIGHT hall: %s, seed %d, %s, room %s of %.1f x %.1f m, %.1f high" % [kind, 4131 + 131 * s, biome, r.id, d.x / 16.0, d.z / 16.0, d.y / 16.0])
			return p
	print("FIGHT no hall for him in forty places of kind %s, tier %d" % [kind, tier])
	return {}


func _keys(now: Array[StringName]) -> void:
	for k: StringName in _held:
		if not now.has(k):
			Input.action_release(k)
	for k: StringName in now:
		if not _held.has(k):
			Input.action_press(k)
	_held = now


const STONE_M := 1.9                    # from the middle of a falling stone, his own width with it
var _roofs: Dictionary = {}              # a fall's key (LordPieces.falls) -> {since, seen, down}: the shade and the grit under a roof that is coming down


func _in_roof(f: Dictionary, best: DungeonBestiary, at: Vector3, more: float) -> bool:
	var c := best.world_to_cell(at)
	var lo: Vector2i = f.roof[0]
	var hi: Vector2i = f.roof[1]
	return c.x > lo.x - more and c.x < hi.x + more and c.z > lo.y - more and c.z < hi.y + more


## The shortest way out from under what he sees coming down on him, and the seconds it still gives him: a roof (LordPieces.falls), or a
## single stone with its shade (DbBossLive.hazards). [ZERO, INF]: nothing over him, or he has not seen it.
func _out_from_under(bl: DbBossLive, best: DungeonBestiary, at: Vector3) -> Array:
	var sees := float(_args.get("sees", str(SEES_S)))
	var c := best.world_to_cell(at)
	for f: Dictionary in bl.event.pieces.falls:
		var known: Dictionary = _roofs.get(f.key, {})
		if known.is_empty() or not bool(known.seen) or _t < float(known.since) + sees or not _in_roof(f, best, at, 8.0):
			continue
		var lo: Vector2i = f.roof[0]
		var hi: Vector2i = f.roof[1]
		var ways := [Vector3(lo.x - 12.0 - c.x, 0, 0), Vector3(hi.x + 12.0 - c.x, 0, 0), Vector3(0, 0, lo.y - 12.0 - c.z), Vector3(0, 0, hi.y + 12.0 - c.z)]
		ways.sort_custom(func(p: Vector3, q: Vector3) -> bool: return p.length() < q.length())
		for w: Vector3 in ways:
			if not best.wall_between(c, c + w):
				return [w / 16.0, float(f.at) - best.sim_time]
		return [(ways[0] as Vector3) / 16.0, float(f.at) - best.sim_time]
	var out := Vector3.ZERO
	var left := INF
	for h: Dictionary in bl.hazards:
		if String(h.kind) != "collapse" or bool(h.hit):
			continue
		if not h.has("bot_seen"):
			h["bot_seen"] = _t + sees if _luck.randf() >= float(_args.get("misses", "0")) else INF
		var off := (at - (h.at as Vector3)) * Vector3(1, 0, 1)
		if _t >= float(h.bot_seen) and off.length() < STONE_M:
			out += (off.normalized() if off.length() > 0.05 else Vector3.RIGHT) * (STONE_M - off.length())
			left = minf(left, float(h.lands) - best.sim_time)
	return [out, left]


## The movement keys that take him along `to` as his camera stands.
func _towards(to: Vector3) -> Array[StringName]:
	var out: Array[StringName] = []
	if to.length() < 0.05:
		return out
	var yaw := float(_lv.player_ctrl.get("cam_yaw"))
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	var n := to.normalized()
	if n.dot(fwd) > 0.38:
		out.append(&"move_forward")
	elif n.dot(fwd) < -0.38:
		out.append(&"move_back")
	if n.dot(right) > 0.38:
		out.append(&"move_right")
	elif n.dot(right) < -0.38:
		out.append(&"move_left")
	return out


func _photo(nm: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_shot += 1
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%03d_%05.1f_%s.jpg" % [_out, _shot, _t, nm], 0.88)


func _kind(kind: String) -> void:
	CreatureLibrary.use_baked = String(_args.get("baked", "1")) != "0"
	var sd := _lv.world.site_dungeons
	var sid := _sid()
	var plan := hall_of(kind, sid, int(_args.get("tier", "2")), String(_args.get("biome", HOME.get(kind, "mixed_forest"))), int(_args.get("from", "0")))
	_luck.seed = int(_args.get("from", "0")) + 7
	if plan.is_empty():
		return
	(_lv.session.site_dungeon_roster.plans_by_site_id as Dictionary)[sid] = plan
	var pk := DbBossBook.boss_pack(plan)
	sd.unmount(SLOT)
	if sd.mount(SLOT, _lv.world.get(&"_dungeon_root"), ValleyWorld.dungeon_origin(SLOT) - ValleyWorld.dungeon_origin(0), int(pk.level)) == null:
		print("FIGHT the level does not stand")
		return
	var st := sd.state(SLOT)
	var b: Dictionary = st.built
	var best: DungeonBestiary = st.bestiary
	var bl := st.boss as DbBossLive if st.get("boss") is DbBossLive else null
	if bl == null:
		var found := _lv.find_children("*", "DbBossLive", true, false)
		bl = found[0] as DbBossLive if not found.is_empty() else null
	if bl == null or bl.event == null:
		print("FIGHT nobody runs his hall: %s" % [bl])
		return
	bl.said.connect(func(x: String) -> void: print("  %5.1f SAYS %s" % [_t, x]))
	var a := _lv.player_actor
	var pc := _lv.player_ctrl
	_lv.call("action_equip_weapon_in_slot", 1, "arming_sword", "steel", "heater_shield")
	_lv.call("action_select_weapon_slot", 1)
	var rec := bl.boss_rec()
	var his := best.cell_to_world(rec.cell as Vector3)
	# in by the edge of the hall farthest from him
	var rm: Dictionary = b.rooms[String(pk.room)]
	var start := Vector3.ZERO
	var far := -1.0
	var org := b.get("origin", Vector3i.ZERO) as Vector3i
	for c_v: Variant in bl.reach:                    # only where one can really come to stand: a cave's walls stand well inside its room's box
		var c := (c_v as Vector3i) + org
		if c.x < rm.lo.x + 16 or c.x > rm.hi.x - 16 or c.z < rm.lo.z + 16 or c.z > rm.hi.z - 16:
			continue
		var w := sd._stand_world(SLOT, c)
		if w.distance_to(his) > far:
			far = w.distance_to(his)
			start = w
	if far < 0.0:
		print("FIGHT nowhere to stand in his hall")
		return
	_lv.world.teleport_player(a, start + Vector3(0, 0.15, 0))
	if _lv.has_method(&"apply_site_mood"):
		_lv.call(&"apply_site_mood")
	pc.enter_interior(_lv.world.dungeon_view)
	pc.set_view(StringName(String(_args.get("view", "tp"))))
	pc.cam_yaw = wrapf(atan2(his.x - start.x, his.z - start.z) + PI, -PI, PI)
	await _frames(40)
	print("FIGHT begins: he stands %.1f m off, health %.0f, the hero %.0f; a second thing hung on him: %s" % [far, (rec.ai as MonsterAI).hp, a.vitals.hp, bl._worn != null])
	await _fight(bl, best, a, pc)
	_keys([])
	if not is_instance_valid(bl):
		print("FIGHT the hero lost it after %.0f s; phases began %s; charges %s" % [_t, _phases, _charges])
		for k: String in _tally:
			print("FIGHT tally %s: %s" % [k, _tally[k]])
		return
	print("FIGHT phases began %s; charges %s" % [_phases, _charges])
	for k: String in _tally:
		print("FIGHT tally %s: %s" % [k, _tally[k]])
	print("FIGHT ends after %.0f s: lord %.0f%%, alive %s, finished %s; hero %.0f; pillars %s; %d pictures" % [_t, 100.0 * (rec.ai as MonsterAI).hp / maxf((rec.ai as MonsterAI).max_hp, 1.0), rec.alive, bl.finished, a.vitals.hp, bl.event.pieces.state, _shot])


func _fight(bl: DbBossLive, best: DungeonBestiary, a: RigActor, pc: PlayerController) -> void:
	var secs := float(_args.get("secs", "150"))
	var every := float(_args.get("every", "3"))
	var ev := bl.event
	var t0 := Engine.get_physics_frames()
	var was_sign := ""
	var sign_at := -9.0
	var clip_was := ""
	var due: Array = []
	var next_photo := 0.0
	var swung := -9.0
	var dodged := -9.0
	var side := 1.0
	var over := -1.0
	var hp_was := a.vitals.hp
	var last := ""                       # the sign the next hurt belongs to, till `last_till`
	var last_till := -1.0
	var last_seen := false
	var last_hit := true
	var last_row: Dictionary = {}
	var phase_was := -1
	var tearing := false
	var misses := false
	var stood_at := a.global_position
	var stood_t := 0.0
	var round_till := -1.0
	var round_side := 1.0
	var pillars_was := str(ev.pieces.state)
	var his_was := (bl.boss_rec().ai as MonsterAI).hp
	var told := -1.0
	while _t < secs and (over < 0.0 or _t < over + 9.0):
		if not is_instance_valid(bl) or not is_instance_valid(best) or bl.boss_rec().is_empty():      # the hero fell: he is carried out and the level is gone
			print("  %5.1f THE HERO is lost, the lord keeps %.0f" % [_t, his_was])
			break
		var rec := bl.boss_rec()
		var ai := rec.ai as MonsterAI
		var his := best.cell_to_world(rec.cell as Vector3)
		var to := (his - a.global_position) * Vector3(1, 0, 1)
		var off := to.length()
		var dir := to.normalized()
		pc.cam_yaw = lerp_angle(pc.cam_yaw, wrapf(atan2(dir.x, dir.z) + PI, -PI, PI), 0.14)
		pc.cam_pitch = lerpf(pc.cam_pitch, -0.12, 0.1)
		if _args.has("trace") and _t >= told + 1.0:
			told = _t
			print("  %5.1f TRACE %.1f m off, hold %.2f, reel %.2f %s, awake %s, arriving %s, charging %s, tearing %s, stroke %s, turns_until %.1f, sim %.1f, owes %s, his %s, mine %s" % [_t, off, float(rec.hold_t),
				float(rec.reel_t), rec.reel_kind, rec.awake, ev.arriving, ev.charging, not ev._tearing.is_empty(), bl._cur.get("stroke", ""), bl.turns_until, best.sim_time, ev.owes(), his.snapped(Vector3.ONE * 0.1),
				a.global_position.snapped(Vector3.ONE * 0.1)])
		# what he sees of him: a stroke wound up, a scraping foot, a run
		var sg := ""
		if ev.charging != "":
			sg = "charge_" + ev.charging
		elif float(rec.hold_t) > 0.0 and String(bl._cur.get("stroke", "")) != "":
			sg = String(bl._cur.stroke)
		var before := was_sign
		if sg != was_sign:
			was_sign = sg
			sign_at = _t
			misses = sg != "" and _luck.randf() < float(_args.get("misses", "0"))
			if sg != "":
				side = -side
		var seen := sg if _t > sign_at + float(_args.get("sees", str(SEES_S))) and not misses else ""
		if int(bl.fight.phase) != phase_was:
			phase_was = int(bl.fight.phase)
			_phases.append([phase_was, _t])
		if (not ev._tearing.is_empty()) != tearing:
			tearing = not tearing
			print("  %5.1f TEARING %s, in hand %s" % [_t, "begins" if tearing else "done", rec.get("in_hand", "")])
			if tearing:
				due.append([_t + 1.0, "tearing"])
				due.append([_t + 2.5, "tearing"])
		if str(ev.pieces.state) != pillars_was:
			if before == "charge_run" or sg == "charge_run":
				_charges.into_pillar += 1
			pillars_was = str(ev.pieces.state)
			print("  %5.1f PILLARS %s" % [_t, ev.pieces.state])
			due.append([_t + 0.1, "pillar"])
		for f: Dictionary in ev.pieces.falls:                    # a roof is on its way: whether he has it in his eye is settled once
			if bool(f.his) or best.sim_time < float(f.from):      # (his own stone falls on him alone; of the others one sees each when its shadow is there)
				continue
			if not _roofs.has(f.key):
				_roofs[f.key] = {since = _t, seen = _luck.randf() >= float(_args.get("misses", "0")), under = false}
				print("  %5.1f A ROOF breaks over %s, down in %.1f s, the hero %s" % [_t, f.key, float(f.at) - best.sim_time, "under it" if _in_roof(f, best, a.global_position, 0.0) else "clear of it"])
		var goes_on := sg.begins_with("charge") and before.begins_with("charge")
		if sg == "charge_run" and before != sg:
			_charges.ran += 1
			for id: String in ev.pieces.standing():
				var m := (best.cell_to_world(ev._middle(id)) - his) * Vector3(1, 0, 1)
				if m.dot(dir) > 0.0 and m.length() < off + 4.0 and (m - dir * m.dot(dir)).length() < 1.8:
					_charges.behind += 1             # a pillar on the line between them or just behind the hero
					break
		if sg != "" and sg != before and not goes_on:
			if not last_row.is_empty() and not last_hit:
				last_row.answered += 1
			last_row = _row(phase_was, sg)
			last_row.came += 1
			last = sg
			last_hit = false
		if sg != "":
			last_till = _t + 0.7
			last_seen = seen != ""
		var flee := _out_from_under(bl, best, a.global_position)
		var under: Vector3 = flee[0]
		var open := float(rec.reel_t) > 0.0 and sg == ""
		var keys: Array[StringName] = []
		var out_of_line := Vector3(dir.z, 0.0, -dir.x) * side
		if a.is_down() or bl.finished or not bool(rec.alive):
			if over < 0.0:
				over = _t
				due.append([_t + 0.2, "over"])
				due.append([_t + 2.0, "over"])
				due.append([_t + 4.5, "over"])
				due.append([_t + 8.0, "over"])
			if bl.finished and off < 4.0:
				keys = _towards(-to)
		elif under != Vector3.ZERO and not seen in ["fists", "club", "charge_run"]:
			keys = _towards(under)
			if under.length() > 2.4 * float(flee[1]):              # a walk does not get him out of it: he runs, and at the last he rolls
				keys.append(&"sprint")
			if float(flee[1]) < 0.5 and under.length() < 3.0 and _t > dodged + 0.9:
				dodged = _t
				keys.append(&"dodge")
		elif seen in ["fists", "club", "charge_scrape", "charge_run"]:
			var lands := float(rec.hold_t)
			keys = _towards(out_of_line - dir * 0.2)
			if (lands < 0.42 and seen != "charge_scrape" and off < 6.5) and _t > dodged + 0.9:
				dodged = _t
				keys.append(&"dodge")
		elif seen == "swing":
			keys = _towards(-to)
			keys.append(&"block")
		elif off > (3.6 if open else 3.0) and not bool(ev.arriving != ""):
			# not open: he waits with a pillar at his back
			var goal := to
			if not open and int(bl.fight.phase) < 2:
				var near := INF
				for id: String in ev.pieces.standing():
					var m := best.cell_to_world(ev._middle(id))
					var spot := m + ((his - m) * Vector3(1, 0, 1)).normalized() * 1.5
					if spot.distance_to(a.global_position) < near:
						near = spot.distance_to(a.global_position)
						goal = (spot - a.global_position) * Vector3(1, 0, 1)
				if near < 0.5:
					goal = Vector3.ZERO
			keys = _towards(goal)
		elif ev.arriving != "":
			keys = _towards(to) if ev.arriving == "still" else ([] as Array[StringName])
		else:
			var close := float(rec.radius) + 1.25
			if off > close:
				keys = _towards(to)
			if off < close + 0.5 and _t > swung + (0.55 if open else 0.8):
				swung = _t
				keys.append(&"attack")
		# something stands in his way: he goes round it for a moment
		if _t > stood_t + 0.7:
			if keys.has(&"move_forward") and a.global_position.distance_to(stood_at) < 0.35 and _t > round_till:
				round_till = _t + 1.1
				round_side = -round_side if _t < round_till + 3.0 and _luck.randf() < 0.3 else round_side
			stood_at = a.global_position
			stood_t = _t
		if _t < round_till and seen == "" and off > 3.5:
			keys = _towards(Vector3(dir.z, 0.0, -dir.x) * round_side + dir * 0.45)
		_keys(keys)
		await physics_frame
		_t = float(Engine.get_physics_frames() - t0) / float(Engine.physics_ticks_per_second)
		# the log and the pictures
		if ai.hp < his_was - 0.5:
			print("  %5.1f he is hit for %.0f, %.0f%% left" % [_t, his_was - ai.hp, 100.0 * ai.hp / ai.max_hp])
		his_was = ai.hp
		if a.vitals.hp < hp_was - 0.5:
			var by_roof := false
			for id_v: Variant in _roofs:
				by_roof = by_roof or not bool(_roofs[id_v].get("down", false)) and not ev.pieces.falls.any(func(f: Dictionary) -> bool: return f.key == id_v)
			if by_roof:
				_row(phase_was, "roof").hit_unseen += 1
			elif last_row.is_empty() or _t > last_till:
				_row(phase_was, "no_sign").hit_unseen += 1
			else:
				last_row["hit_seen" if last_seen else "hit_unseen"] += 1
				last_row.hurt += hp_was - a.vitals.hp
				last_hit = true
			print("  %5.1f THE HERO is hit for %.0f, %.0f left (%s)" % [_t, hp_was - a.vitals.hp, a.vitals.hp, sg])
			due.append([_t + 0.05, "hero_hit"])
		hp_was = a.vitals.hp
		for id_v: Variant in _roofs:
			if not ev.pieces.falls.any(func(f: Dictionary) -> bool: return f.key == id_v):
				_roofs[id_v]["down"] = true
		var clip := String(rec.get("clip", ""))
		if clip != clip_was:
			clip_was = clip
			print("  %5.1f %s  %.1f m off, phase %d, sign %s, pillars %s" % [_t, clip, off, bl.fight.phase, sg, ev.pieces.state.values()])
			if not clip in ["walk", "run", "stand", "hurt"]:
				due.append([_t + (0.45 if clip in ["rear", "rear2", "rear_c", "rear2_c", "scrape", "rise", "tear"] else 0.12), clip])
		if _t >= next_photo:
			next_photo = _t + every
			due.append([_t, "every"])
		for q: Array in due.duplicate():
			if _t >= float(q[0]):
				due.erase(q)
				await _photo(String(q[1]))
	if not last_row.is_empty() and not last_hit:
		last_row.answered += 1
