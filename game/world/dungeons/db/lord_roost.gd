class_name LordRoost
extends LordEvent
## The dragon in the roost made for it (docs/cloud/db/LORDS_THREE.md): nobody stands before its fire; one stands behind something, for as
## long as that lasts.
##   it is not there; a shadow goes over; it lands between him and the way he came, and tells him to put back what he has in his hand
##     (once in a journey he may: it lets him go, and lives on)
##   breath: a fan he sees coming from the glow in its chest; a standing stone holds it off, glows after the first and breaks at the second
##   at two thirds it goes up: a shade on the floor, then fire along it, that stays; three hits bring it down
##   at one third it keeps to its hoard: it breathes at whoever stays off, and has its wound bare at every breath
##   hall {play "roost", arrival {near, shadow_s, lands_s, again_s}, offer_s, breath {warn_s, for_s, cone_deg, far_m, every_s, tick_s, hurt, open_s, near_m, stays_s, glow_hurt},
##         flight {passes, shade_s, mps, high_m, wide_m, hover_s, hits, fall_s}, guard {keep_m, every_s}}

const UP := 260.0                          # cells: out of everybody's sight

const LANDS_M := 4.0                     # so far from the middle her own body comes down at most
const LEAVES_S := 1.6                    # so long it is seen going up through the roof
var mode := "away"                       # away | shadow | lands | offer | leaves | ground | breath_in | breath_out | hover | shade | pass | gone
var _t := 0.0                            # when this mode ends
var _mid := Vector3.ZERO
var _next_breath := 0.0
var _tick_at := 0.0
var _passes := 0
var _line: Array = []                    # [from, to] of the pass
var _laid := 0.0
var _hits := 0
var _touched := false                    # its feet are on the floor (heard once)
var _offered := false
var _shade: MeshInstance3D = null


func _waits(saved: Dictionary) -> void:
	arriving = "still"
	_offered = saved.has("offered") or _offered_elsewhere()
	var rm: Dictionary = (live.built.rooms as Dictionary)[String(live.card.room)]
	_mid = Vector3(((rm.centre as Vector3i) - (live.built.get("origin", Vector3i.ZERO) as Vector3i)))
	_away(live.boss_rec())


func _goes_on(saved: Dictionary) -> void:
	_waits(saved)
	arriving = ""
	mode = "ground"
	var rec := live.boss_rec()
	rec["db_seated"] = false
	rec.erase("aloft")
	rec.cell = live.best.paths.roomy(_mid, live.best._wide(rec)) if live.best.paths != null else _mid
	_next_breath = live.best.sim_time + 4.0


func _away(rec: Dictionary) -> void:
	mode = "away" if mode != "gone" else "gone"
	_show(rec, "glide")
	rec["db_seated"] = true
	rec.cell = _mid + Vector3(0.0, UP, 0.0)
	rec["aloft"] = true


## Once in a journey, whichever roost it was in.
func _offered_elsewhere() -> bool:
	var save := live._save()
	if save == null:
		return false
	for id: Variant in save.site_ids():
		if LordEvent.read(save, String(id)).has("offered"):
			return true
	return false


func _own_tags() -> Array:
	return ["offered=1"] if _offered and LordEvent.read(live._save(), live.site_id).has("offered") or mode in ["offer", "leaves", "gone"] else []


# ------------------------------------------------------------------ it comes

func holds(who: Dictionary) -> bool:
	if arriving != "still":
		return false
	if mode == "gone" or not who.get("actor") is Node3D:
		return true
	var c := live.best.world_to_cell((who.actor as Node3D).global_position)
	return ((c - _mid) * Vector3(1, 0, 1)).length() * S > float((H.get("arrival", {}) as Dictionary).get("near", 5.0))


func begin(_who: Dictionary) -> void:
	if arriving != "still":
		return
	arriving = "comes"
	mode = "shadow"
	var A: Dictionary = H.get("arrival", {})
	_t = live.best.sim_time + float(A.get("again_s" if seen_before else "shadow_s", 1.6))
	live.boss_rec()["db_seated"] = true
	live.boss_rec().rise_anim_t = -1.0
	_show(live.boss_rec(), "glide")
	live._cue(0, "shadow_over")
	write()


## The place on the floor it lands on: between him and the way he came in, but not on him.
func _landing_place(who: Dictionary, rec: Dictionary) -> Vector3:
	var hero := live.best.world_to_cell((who.actor as Node3D).global_position) if who.get("actor") is Node3D else _mid
	var plan := live.plan
	var tree := SiteMission._tree(SiteMission.graph(plan), String((plan.levels[0] as Dictionary).entry))
	var door := SceneParts._door(plan, live.built, tree, String(live.card.room))
	if DbBossBook.body_of(plan) != "":           # the great body has air for its wings over the middle alone (test_lord_rooms LM5): there, and on the door's side of him if it can
		var on := ((door - _mid) * Vector3(1, 0, 1)).normalized()
		var best_c := _mid
		for k: float in [LANDS_M, 0.0, -LANDS_M]:
			var c := live.best.paths.roomy(_mid + on * k / S, live.best._wide(rec)) if live.best.paths != null else _mid
			if c.is_finite() and c.distance_to(_mid) * S <= LANDS_M + 0.5 and c.distance_to(hero) * S > float(rec.radius) + 1.5:
				return c
			if c.is_finite() and c.distance_to(hero) > best_c.distance_to(hero) and c.distance_to(_mid) * S <= LANDS_M + 0.5:
				best_c = c
		return best_c
	var to := (door - hero) * Vector3(1, 0, 1)
	var want := hero + to.normalized() * minf(to.length() * 0.6, 110.0)
	var at := live.best.paths.roomy(Vector3(want.x, _mid.y, want.z), live.best._wide(rec)) if live.best.paths != null else _mid
	return at if at.is_finite() and at.distance_to(hero) * S > 2.5 else live.best.paths.roomy(_mid, live.best._wide(rec))


func struck() -> void:
	if mode in ["hover", "shade", "pass"]:
		_hits += 1
		if _hits >= int((H.get("flight", {}) as Dictionary).get("hits", 3)):
			_comes_down(live.boss_rec(), {}, true)
	elif mode == "offer":
		_fights(live.boss_rec())
	elif mode in ["shadow", "lands"]:
		pass


func _fights(rec: Dictionary) -> void:
	live.points.erase("offer")
	arriving = ""
	mode = "ground"
	_show(rec, "")
	rec["db_seated"] = false
	rec.erase("aloft")
	_next_breath = live.best.sim_time + 2.0
	_say_hall("thief")


func used(_pid: String) -> String:
	var rec := live.boss_rec()
	mode = "leaves"
	_offered = true
	live.points.erase("offer")
	_t = live.best.sim_time + float((H.get("flight", {}) as Dictionary).get("up_s", 1.2)) + LEAVES_S
	_line = [rec.cell, rec.cell]
	rec["aloft"] = true
	rec["db_seated"] = true
	_show(rec, "up", float((H.get("flight", {}) as Dictionary).get("up_s", 1.2)))
	live.tells("leap.off")
	live._cue(0, "goes_up")
	write()
	return DbBossBook.line(live.card, "hall/offer_done")


# ------------------------------------------------------------------ the fight

func tick(rec: Dictionary, who: Dictionary, now: float) -> void:
	var dt := clampf(now - _was, 0.0, 0.2) if _was > 0.0 else 0.0
	_was = now
	pieces.tick(now, func(_id: String, _r: Array, _his: bool) -> Array: return [])
	if _show_till > 0.0 and now >= _show_till:
		_show(rec, "")
	if live.finished or rec.is_empty() or mode in ["away", "gone"]:
		return
	_foes_in_fire(now)
	if arriving == "" and mode != "offer":
		_keeps_on(rec)
		if _bled >= 99:                                    # it has had enough of blades: it breathes
			_bled = 0
			_next_breath = minf(_next_breath, now)
	_on_glowing(now)
	_shines(rec, now)
	match mode:
		"shadow":
			if now >= _t:
				mode = "lands"
				_t = now + float((H.get("arrival", {}) as Dictionary).get("lands_s", 1.4))
				_touched = false
				_line = [Vector3.ZERO, _landing_place(who, rec)]
				_show(rec, "land", _t - now)
				live._cue(0, "wings")
		"lands":
			var A: Dictionary = H.get("arrival", {})
			var whole := maxf(float(A.get("lands_s", 1.4)), 0.1)
			var k := clampf((now - (_t - whole)) / minf(float(A.get("touches_s", 0.8)), whole), 0.0, 1.0)      # its hind feet are down before the clip is over
			rec.cell = (_line[1] as Vector3) + Vector3(0.0, UP * (1.0 - k) * (1.0 - k), 0.0)
			_face_him(rec, who)
			if not _touched and (k >= 1.0 or now >= _t):
				_touched = true
				live.tells("fall.great", live.best.cell_to_world(_line[1] as Vector3) + Vector3(0.0, 0.5, 0.0))
			if now >= _t:
				rec.cell = _line[1]
				rec.erase("aloft")
				if _offered:
					_fights(rec)
				else:
					mode = "offer"
					_show(rec, "offer")
					_t = now + float(H.get("offer_s", 9.0))
					live.points["offer"] = {kind = "offer", follow = true}
					_say_hall("offer")
					write()
		"leaves":
			rec.cell = (_line[0] as Vector3) + Vector3(0.0, UP * pow(clampf(1.0 - (_t - now) / LEAVES_S, 0.0, 1.0), 2.0), 0.0)
			if now >= _t - LEAVES_S and clip_of(rec) == "up":
				_show(rec, "glide")
			if now >= _t:
				mode = "gone"
				arriving = "still"
				live.engaged = false
				_away(rec)
				rec.hurt_by_slot = -1
				rec.awake = false
		"offer":
			_face_him(rec, who)
			if now >= _t:
				_fights(rec)
		"ground":
			_ground(rec, who, now, dt)
		"breath_in":
			if now < _t - 0.5:
				_face_him(rec, who)                     # after him, until it lets go
			if now >= _t:
				mode = "breath_out"
				_t = now + float(_B().get("for_s", 2.5))
				_tick_at = now
				rec["breathes"] = {from = now, s = _t - now, far = _far(rec), deg = float(_B().get("cone_deg", 60.0)), stays = float(_B().get("stays_s", 4.0))}      # (what is seen is what burns)
				_show(rec, "breath_out", _t - now)
				live._cue(live.fight.phase, "breath")
		"breath_out":
			while _tick_at <= now and _tick_at < _t:
				_tick_at += float(_B().get("tick_s", 0.25))
				_burns(rec)
			if now >= _t:
				_breath_over(rec, now)
		"hover", "shade", "pass":
			_flies(rec, who, now, dt)


func _B() -> Dictionary:
	return H.get("breath", {}) as Dictionary


func _face_him(rec: Dictionary, who: Dictionary) -> void:
	if who.get("actor") is Node3D:
		live.best._face(rec, (who.actor as Node3D).global_position)
		rec["blow_yaw"] = float(rec.yaw)


func _ground(rec: Dictionary, who: Dictionary, now: float, dt: float) -> void:
	if _holds_his_hall(rec, who, now, dt):
		return
	var G: Dictionary = H.get("guard", {})
	var keeps := bool(live.fight.phase_row().get("keeps", false))
	var free := float(rec.hold_t) <= 0.0 and float(rec.reel_t) <= 0.0 and (rec.ai as MonsterAI).state != &"telegraph"
	if keeps and who.get("actor") is Node3D:                # on its hoard: it does not come after him
		var off := ((live.best.world_to_cell((who.actor as Node3D).global_position) - _mid) * Vector3(1, 0, 1)).length() * S
		var sits := off > float(G.get("keep_m", 6.0))
		if free or bool(rec.get("db_seated", false)):
			rec["db_seated"] = sits
			if sits:
				var home := live.best.paths.roomy(_mid, live.best._wide(rec))
				if home.is_finite() and home.distance_to(rec.cell as Vector3) > 6.0:
					rec.cell = (rec.cell as Vector3).move_toward(home, dt * 2.4 / S)
				_face_him(rec, who)
	_comes_to_it(rec, who, now)
	if free and now >= _next_breath and who.get("actor") is Node3D:
		rec["db_seated"] = true
		mode = "breath_in"
		_wind_up(rec, "breath", now)
		rec.hold_t = float(_B().get("warn_s", 1.8)) + (float((live.fight.R.get("known", {}) as Dictionary).get("tell_extra_s", 0.0)) if live.known(int(who.get("slot", 0))) else 0.0)
		rec.windup_s = rec.hold_t
		_t = now + float(rec.hold_t)
		_show(rec, "breath_in", float(rec.hold_t))


## Its breath asks for no room.
func _own_now(_rec: Dictionary, _who: Dictionary, now: float) -> bool:
	_next_breath = minf(_next_breath, now)
	return false


## Is `c` in the fan of the breath now on its way or coming (cells)?
func in_fan(rec: Dictionary, c: Vector3, more_deg := 0.0) -> bool:
	var to := (c - (rec.cell as Vector3)) * Vector3(1, 0, 1)
	var d := to.length() * S
	if d > _far(rec) or d < float(rec.radius) + float(_B().get("near_m", 0.6)):
		return false                                       # (under its neck the fire goes over him)
	return absf(angle_difference(float(rec.yaw), atan2(to.x, to.z))) <= deg_to_rad(float(_B().get("cone_deg", 60.0)) * 0.5 + more_deg)


## How far it reaches, from the middle of the beast: so much beyond its breast, whatever its size.
func _far(rec: Dictionary) -> float:
	return float(_B().get("far_m", 13.0)) + float(rec.radius)


## The floor glows where the fire lay, for `stays_s` more: whoever steps on it burns, whoever is behind a stone stands on cool ground.
var _glows: Dictionary = {}              # {cell, yaw, radius, until}
var _glow_at := 0.0

func _on_glowing(now: float) -> void:
	if _glows.is_empty() or now < _glow_at:
		return
	if now >= float(_glows.until):
		_glows = {}
		return
	_glow_at = now + 0.5
	for row: Dictionary in live.best._rows:
		var a := row.get("actor") as RigActor
		if a == null or not is_instance_valid(a) or bool(row.get("untouchable", false)) or a.is_down():
			continue
		var c := live.best.world_to_cell(a.global_position)
		if in_fan(_glows, c) and absf(c.y - _mid.y) < 12.0 and not live.best.wall_between(_glows.cell as Vector3, c):
			live._hurt(a, float(_B().get("glow_hurt", 3.0)), "room/fire_hurt")


func _burns(rec: Dictionary) -> void:
	for row: Dictionary in live.best._rows:
		var a := row.get("actor") as RigActor
		if a == null or not is_instance_valid(a) or bool(row.get("untouchable", false)) or a.is_down():
			continue
		var c := live.best.world_to_cell(a.global_position)
		if in_fan(rec, c) and not live.best.wall_between(rec.cell as Vector3, c):
			live._hurt(a, float(_B().get("hurt", 7.0)), "room/fire_hurt")
	for o: Dictionary in live.best.occupants:
		if o != rec and bool(o.alive) and not bool(o.get("db_held", false)) and in_fan(rec, o.cell as Vector3) and not live.best.wall_between(rec.cell as Vector3, o.cell as Vector3):
			live.best._damage_occupant(o, float(_B().get("hurt", 7.0)), "heat", 0, Vector3.UP, 0, "room")


func _breath_over(rec: Dictionary, now: float) -> void:
	rec.erase("breathes")
	_glows = {cell = rec.cell, yaw = rec.yaw, radius = rec.radius, until = now + float(_B().get("stays_s", 4.0))}
	_saw("breath")
	_glow_at = now + 0.8                      # (he has time to see where he stands)
	for id: String in pieces.standing():
		if in_fan(rec, _middle(id), 6.0) and pieces.happens(id, "breath"):
			var st := String(pieces.state[id])
			_say_hall("stone_down" if st == LordPieces.DOWN else "stone_glows")
			live._cue(live.fight.phase, "piece_" + st, _piece_world(id))
	mode = "ground"
	rec["db_seated"] = false
	rec.hold_t = 0.0
	rec.reel_t = float(_B().get("open_s", 2.0))
	_show(rec, "open", 0.0, float(rec.reel_t))
	rec.reel_kind = "recover"
	_next_breath = now + float((H.get("guard", {}) as Dictionary).get("every_s", 4.5) if bool(live.fight.phase_row().get("keeps", false)) else _B().get("every_s", 8.0))
	write()


func phase_began(rec: Dictionary) -> void:
	_landing = ""
	_new_part(rec)
	if mode in ["breath_in", "breath_out"]:
		mode = "ground"
		rec["db_seated"] = false
		rec.erase("breathes")
		_show(rec, "")
	if bool(live.fight.phase_row().get("flies", false)):
		var F: Dictionary = H.get("flight", {})
		_passes = int(F.get("passes", 2))
		_hits = 0
		rec["aloft"] = true
		rec["db_seated"] = true
		rec.reel_t = 0.0
		rec.hold_t = 0.0
		mode = "hover"
		_t = live.best.sim_time + float(F.get("hover_s", 2.2))
		_show(rec, "up", float(F.get("up_s", 1.2)))
		live.tells("leap.off")
		live._cue(live.fight.phase, "goes_up")
	elif mode in ["hover", "shade", "pass"]:
		_comes_down(rec, {}, true)


## Up, then along a line through where he stands: its shade first, the fire after it.
func _flies(rec: Dictionary, who: Dictionary, now: float, dt: float) -> void:
	var F: Dictionary = H.get("flight", {})
	var high := float(F.get("high_own_m" if DbBossBook.body_of(live.plan) != "" else "high_m", 4.5)) / S      # (her own body lifts itself in the clip)
	match mode:
		"hover":
			rec.cell = (rec.cell as Vector3).move_toward(_mid + Vector3(0.0, high, 0.0), dt * 8.0 / S)
			_face_him(rec, who)
			if clip_of(rec) == "up" and now >= float(rec.show.from) + float(rec.show.s):
				_show(rec, "glide")
			if now < _t:
				return
			if _passes <= 0 or not who.get("actor") is Node3D:
				_comes_down(rec, who, false)
				return
			var hero := live.best.world_to_cell((who.actor as Node3D).global_position)
			var rm: Dictionary = (live.built.rooms as Dictionary)[String(live.card.room)]
			var o: Vector3i = live.built.get("origin", Vector3i.ZERO)
			var lo := Vector3((rm.lo as Vector3i) - o)
			var hi := Vector3((rm.hi as Vector3i) - o)
			var along_x := (hi.x - lo.x >= hi.z - lo.z) == (_passes % 2 == 0)
			_line = [Vector3(lo.x + 12.0, _mid.y, hero.z), Vector3(hi.x - 12.0, _mid.y, hero.z)] if along_x else [Vector3(hero.x, _mid.y, lo.z + 12.0), Vector3(hero.x, _mid.y, hi.z - 12.0)]
			mode = "shade"
			_t = now + float(F.get("shade_s", 1.5))
			rec["flies"] = {from = _line[0], to = _line[1]}
			_draw_shade()
			live._cue(live.fight.phase, "wings")
		"shade":
			rec.cell = (rec.cell as Vector3).move_toward((_line[0] as Vector3) + Vector3(0.0, high, 0.0), dt * 14.0 / S)
			if now >= _t:
				mode = "pass"
				_laid = 0.0
				rec.cell = (_line[0] as Vector3) + Vector3(0.0, high, 0.0)
				var d := (_line[1] as Vector3) - (_line[0] as Vector3)
				rec.yaw = atan2(d.x, d.z)
				live._cue(live.fight.phase, "breath")
		"pass":
			var end := (_line[1] as Vector3) + Vector3(0.0, high, 0.0)
			rec.cell = (rec.cell as Vector3).move_toward(end, dt * float(F.get("mps", 15.0)) / S)
			var gone := ((rec.cell as Vector3) - (_line[0] as Vector3)) * Vector3(1, 0, 1)
			while _laid <= gone.length():
				var c := (_line[0] as Vector3) + gone.normalized() * _laid
				_laid += float(F.get("wide_m", 1.9)) / S
				if live.best.paths == null or live.best.paths.stand(c) >= 0:
					live.hazards.append({kind = "fire", at = live.best.cell_to_world(c), lands = now, until = now + float(F.get("burns_s", 600.0)), hit = false})
			if (rec.cell as Vector3).distance_to(end) < 1.0:
				_passes -= 1
				_saw("pass")
				mode = "hover"
				_t = now + float(F.get("hover_s", 2.2))
				_drop_shade()


func _comes_down(rec: Dictionary, _who: Dictionary, hurt: bool) -> void:
	_drop_shade()
	_let_off = _let_off or String(live.fight.phase_row().get("own", "")) == "pass"      # (it flies once in a fight: brought down, it has shown what it had)
	_show(rec, "")
	rec.erase("aloft")
	rec.erase("flies")
	mode = "ground"
	rec["db_seated"] = false
	var at := live.best.paths.roomy(Vector3((rec.cell as Vector3).x, _mid.y, (rec.cell as Vector3).z) if hurt else _mid, live.best._wide(rec))
	rec.cell = at if at.is_finite() else _mid
	rec.reel_t = float((H.get("flight", {}) as Dictionary).get("fall_s", 3.0)) if hurt else 0.8
	rec.reel_kind = "staggered" if hurt else "recover"
	if hurt:
		live.turns_until = -1.0                # (a fall ends whatever face it was turning)
	_next_breath = live.best.sim_time + (5.0 if hurt else 3.0)
	_say_hall("falls" if hurt else "lands")
	live._cue(live.fight.phase, "falls" if hurt else "lands")


## Its fire is light: it grows in its throat while it draws breath, and fills the hall while it breathes (drawn places only).
var _glow: OmniLight3D = null

func glow_at(now: float) -> float:
	var left := _t - now
	match mode:
		"breath_in":
			return clampf(1.0 - left / maxf(float(_B().get("warn_s", 1.8)), 0.1), 0.0, 1.0) * 0.45
		"breath_out", "pass":
			return 1.0 if mode == "pass" else clampf(left / (maxf(float(_B().get("for_s", 2.5)), 0.1) / 3.0), 0.0, 1.0)      # it dies in the last third
	return 0.0


func _shines(rec: Dictionary, now: float) -> void:
	if not pieces._drawn:
		return
	var k := 0.0 if mode == "breath_out" and bool(_body(rec).fire) else glow_at(now)      # (a body with a fire of its own lights the hall by it)
	if k <= 0.0:
		if _glow != null:
			_glow.visible = false
		return
	if _glow == null:
		_glow = OmniLight3D.new()
		_glow.light_color = Color(1.0, 0.55, 0.22)          # theme-lint: ok (fire)
		_glow.omni_range = 16.0
		_glow.shadow_enabled = false
		pieces.add_child(_glow)
	_glow.visible = true
	_glow.light_energy = k * (5.0 + 0.6 * sin(now * 23.0))
	var ahead := Vector3(sin(float(rec.yaw)), 0.0, cos(float(rec.yaw))) * (float(rec.radius) + (3.0 if mode == "breath_out" else 0.6)) / S
	pieces._place(_glow, (rec.cell as Vector3) + ahead + Vector3(0.0, 1.8 / S, 0.0))


## What lies burning burns its own as well.
var _foes_at := 0.0

func _foes_in_fire(now: float) -> void:
	if now < _foes_at:
		return
	_foes_at = now + 0.5
	for h: Dictionary in live.hazards:
		if String(h.kind) != "fire" or now < float(h.lands):
			continue
		for o: Dictionary in live.best.occupants:
			if String(o.id) != live.boss_id and bool(o.alive) and not bool(o.get("db_held", false)) and DbBossLive._flat(live.best.cell_to_world(o.cell as Vector3), h.at as Vector3) <= 1.2:
				live.best._damage_occupant(o, 5.0, "heat", 0, Vector3.UP, 0, "room")


func _draw_shade() -> void:
	_drop_shade()
	if not pieces._drawn:
		return
	_shade = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	var d := (_line[1] as Vector3) - (_line[0] as Vector3)
	pm.size = Vector2(maxf(absf(d.x), 40.0), maxf(absf(d.z), 40.0)) * S
	_shade.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.02, 0.02, 0.03, 0.5)          # theme-lint: ok (a shadow)
	_shade.material_override = m
	pieces.add_child(_shade)
	pieces._place(_shade, ((_line[0] as Vector3) + (_line[1] as Vector3)) * 0.5 + Vector3(0.0, 0.6, 0.0))


func _drop_shade() -> void:
	if _shade != null and is_instance_valid(_shade):
		_shade.queue_free()
	_shade = null


func at_stone() -> bool:
	return mode != "ground"


func ended(rec: Dictionary) -> void:
	_drop_shade()
	if _glow != null:
		_glow.visible = false
	rec.erase("aloft")
	rec.erase("breathes")
	_show(rec, "lie_down", float(H.get("lies_down_s", 8.0)), -1.0, true)
	rec["db_seated"] = false
	if (rec.cell as Vector3).y > _mid.y + 20.0:               # shot out of the air: it lies on the floor
		rec.cell = Vector3((rec.cell as Vector3).x, _mid.y, (rec.cell as Vector3).z)
	live.points.erase("offer")
	_say_hall("goes_out")
	write()


# ------------------------------------------------------------------ where to stand

func cover(me: Vector3, by_pieces := true) -> Vector3:
	var rec := live.boss_rec()
	var by := me
	if mode in ["breath_in", "breath_out"] and in_fan(rec, me, 8.0) and not live.best.wall_between(rec.cell as Vector3, me):
		by = Vector3.INF
		for id: String in pieces.standing() if by_pieces else []:
			var m := _middle(id)
			var c := m + ((m - (rec.cell as Vector3)) * Vector3(1, 0, 1)).normalized() * 22.0
			if live.best.paths.room_at(Vector3(c.x, _mid.y, c.z)) and (not by.is_finite() or c.distance_to(me) < by.distance_to(me)):
				by = Vector3(c.x, _mid.y, c.z)
		var aside := (me - (rec.cell as Vector3)) * Vector3(1, 0, 1)      # or round to its flank, when that is nearer
		for turn: float in [0.7, -0.7, 1.2, -1.2]:
			var c2 := (rec.cell as Vector3) + aside.rotated(Vector3.UP, turn)
			if not in_fan(rec, c2, 6.0) and live.best.paths.room_at(c2) and (not by.is_finite() or c2.distance_to(me) < by.distance_to(me)):
				by = c2
	elif mode in ["shade", "pass"] and _line.size() == 2:
		var d := ((_line[1] as Vector3) - (_line[0] as Vector3)).normalized()
		var off := (me - (_line[0] as Vector3)) * Vector3(1, 0, 1)
		var beside := off - d * off.dot(d)
		if beside.length() < 34.0:
			var n := beside.normalized() if beside.length() > 1.0 else Vector3(d.z, 0, -d.x)
			for sgn: float in [1.0, -1.0]:
				var c3 := me + n * sgn * (44.0 - beside.length() * sgn)
				if live.best.paths.room_at(c3):
					by = c3
					break
	return by if by.is_finite() and by.distance_to(me) > 3.0 else Vector3.INF
