extends LordEvent
## The source of the blight: what he carried from house to house he still sets on the floor.
##   he kneels to it, and a pod stands where his hand was. It swells for some seconds, glows when it is ripe, and bursts
##   its burst asks nobody whose it is: the hero near it is hurt, and so is he, and he reels from it: that is when one strikes him
##   two good blows break it before its time, fire sooner; then it is nothing
##   in his last part he sets two, and looks less where he goes
## The pods are bodies of his hall (species blight_pod), sunk under the floor until he sets one: `spares` gives them before the bestiary is
## set up (ValleySiteDungeons._as_occupants).
##   hall {needs "any", play "blight", from, pod {n, every_s, kneel_s, ripens_s, glows_s, burst_m, hero, lord, reels_s}}; a phase's `pods`: so many at once

const POD := "blight_pod"
const STROKE := "sets_a_pod"
const DOWN_Y := 400.0                    # cells under the floor: out of everybody's reach
const LAMP := Color("a9d65e")
const HAND_AT := 0.66                    # of his kneeling: it stands from then on (data/creatures/boss_blight_source.json, `sets`)
const HAND := Vector3(0.188, 0.0, 1.125) # metres before his feet

var pods: Array = []                     # {id, state: "under" | "grows" | "ripe" | "bursts", until, at, lamp}
var kneels := -1.0                       # until when
var _hand_at := -1.0                     # when the pod leaves his hand
var _next := 0.0
var _second := false                     # of two he sets at once, the other is still owed
var hurt_n := 0                          # how often one has hurt a hero (a test asks)
static var planted_his_friend := false   # (test: his own pods do him nothing)


static func spares(plan: Dictionary, built: Dictionary) -> Array:
	var card := DbBossBook.card(plan)
	if String(((card.get("def", {}) as Dictionary).get("event", {}) as Dictionary).get("play", "")) != "blight":
		return []
	var rm: Dictionary = (built.rooms as Dictionary).get(String(card.room), {})
	if rm.is_empty():
		return []
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var mid: Vector3i = ((rm.lo as Vector3i) + (rm.hi as Vector3i)) / 2
	var out: Array = []
	for i in int((card.def.event.pod as Dictionary).get("n", 4)):
		out.append({id = "pod_%d" % i, uid = 9100 + i, species = POD, display_name = DbBossBook.line(card, "hall/pod"), room_id = String(card.room),
			matter = "", hoard = "", cell = Vector3i(mid.x - o.x, int(rm.floor_y) - o.y, mid.z - o.z), yaw = TAU * i / 4.0})
	return out


func lay(_saved: Dictionary, _drawn: bool) -> void:
	for rec: Dictionary in live.best.occupants:
		if String(rec.id).begins_with("pod_"):
			pods.append({id = String(rec.id), state = "under", until = 0.0, lamp = null})
			rec["db_seated"] = true
			rec["loot_rolled"] = true
			_sinks(rec)


func _waits(_saved: Dictionary) -> void:
	pass


func begin(_who: Dictionary) -> void:
	pass


func struck() -> void:
	pass


func _rec(p: Dictionary) -> Dictionary:
	return live.best.find(String(p.id))


func _sinks(rec: Dictionary) -> void:
	var c := rec.cell as Vector3
	if c.y > -DOWN_Y * 0.5:
		rec.cell = Vector3(c.x, c.y - DOWN_Y, c.z)
	rec.alive = true
	rec.corpse_t = -1.0
	rec.hurt_t = -1.0
	(rec.ai as MonsterAI).hp = (rec.ai as MonsterAI).max_hp
	_show(rec, "")


func _pod() -> Dictionary:
	return H.get("pod", {})


func standing() -> int:
	return pods.filter(func(p: Dictionary) -> bool: return String(p.state) in ["grows", "ripe"]).size()


func owes() -> bool:
	return super.owes() and not pods.is_empty()


func tick(rec: Dictionary, who: Dictionary, now: float) -> void:
	_was = now
	for p: Dictionary in pods:
		_ripens(p, now)
	if live.finished:
		return
	_keeps_on(rec)
	_lets_go(rec, who, kneels > 0.0)
	if kneels > 0.0:
		_kneels_on(rec, now)
		return
	if who.is_empty() or not _between(rec):
		return
	if _next <= 0.0:
		_next = now + 3.0
	if now >= _next and standing() < int(live.fight.phase_row().get("pods", 1)) or _comes_to_it(rec, who, now):
		if not _forced:
			_kneels(rec, now)


func _own_now(rec: Dictionary, who: Dictionary, now: float) -> bool:
	if String(live.fight.phase_row().get("own", "")) != STROKE:
		return super._own_now(rec, who, now)
	if kneels <= 0.0 and standing() < pods.size():
		_kneels(rec, now)
	return false


func _kneels(rec: Dictionary, now: float) -> void:
	if kneels > 0.0 or not pods.any(func(p: Dictionary) -> bool: return p.state == "under"):
		return
	_leaves_it(rec)
	var s := float(_pod().get("kneel_s", 2.2))
	kneels = now + s
	_hand_at = now + s * HAND_AT
	rec["db_seated"] = true
	_show(rec, "plant", s, s)
	_say_hall("sets")
	live._cue(live.fight.phase, "sets_pod")


func _kneels_on(rec: Dictionary, now: float) -> void:
	if String(rec.reel_kind) == "staggered" and float(rec.reel_t) > 0.0:      # struck off his knee: what had not left his hand is not there
		_rises(rec, now)
		return
	if _hand_at > 0.0 and now >= _hand_at:
		_hand_at = -1.0
		_sets(rec, now)
		_saw(STROKE)
	if now >= kneels:
		_rises(rec, now)


func _rises(rec: Dictionary, now: float) -> void:
	kneels = -1.0
	_hand_at = -1.0
	_second = not _second and int(live.fight.phase_row().get("pods", 1)) > 1
	_next = now + (0.4 if _second else float(_pod().get("every_s", 9.0)))
	rec["db_seated"] = false
	_show(rec, "")


func _sets(rec: Dictionary, now: float) -> void:
	for p: Dictionary in pods:
		if p.state != "under":
			continue
		var r := _rec(p)
		var at := (rec.cell as Vector3) + Basis(Vector3.UP, float(rec.yaw)) * HAND * float(rec.size_k) / S
		_sinks(r)
		r.cell = Vector3(at.x, (rec.cell as Vector3).y, at.z)
		r.home = r.cell
		p.state = "grows"
		p.until = now + float(_pod().get("ripens_s", 5.0))
		_show(r, "grow", 0.6)
		p["swells"] = now + 0.6
		return


func _ripens(p: Dictionary, now: float) -> void:
	if p.state == "under":
		return
	var r := _rec(p)
	if p.state != "bursts" and not bool(r.alive):          # broken before its time
		p.state = "bursts"
		p.until = now + 1.2
		_lamp(p, 0.0)
		live._cue(live.fight.phase, "pod_broken")
	match String(p.state):
		"grows":
			if float(p.get("swells", -1.0)) > 0.0 and now >= float(p.swells):
				p["swells"] = -1.0
				_show(r, "swell", float(p.until) - now)
				_sounds("pod.swells", r)
			if live.finished:
				_away(p, r)
			elif now >= float(p.until):
				p.state = "ripe"
				p.until = now + float(_pod().get("glows_s", 1.1))
				_show(r, "ripe")
				_lamp(p, 1.0)
				var b := live._bridge()
				if b != null and p.get("lamp") != null:
					b.deed_loop("pod.ripe", p.lamp as Node)      # (it goes with the light)
				live._cue(live.fight.phase, "pod_ripe")
		"ripe":
			_lamp(p, 1.0 + 0.6 * sin(now * 18.0))
			if live.finished:
				_away(p, r)
			elif now >= float(p.until):
				_bursts(p, r, now)
		"bursts":
			if now >= float(p.until):
				_away(p, r)


func _bursts(p: Dictionary, r: Dictionary, now: float) -> void:
	p.state = "bursts"
	p.until = now + 0.6
	_lamp(p, 0.0)
	_show(r, "burst", 0.6)
	_sounds("pod.bursts", r)
	live._cue(live.fight.phase, "pod_bursts")
	var P := _pod()
	var wide := float(P.get("burst_m", 2.2))
	var at := live.best.cell_to_world(r.cell as Vector3)
	for row: Dictionary in live.best._rows:
		var a := row.get("actor") as RigActor
		if a != null and is_instance_valid(a) and not bool(row.get("untouchable", false)) and not a.is_down() and (a.global_position - at).length() <= wide \
				and not live.best.wall_between(r.cell as Vector3, live.best.world_to_cell(a.global_position)):
			live._hurt(a, float(P.get("hero", 18.0)), "hall/burst")
			hurt_n += 1
	var him := live.boss_rec()
	if planted_his_friend or not bool(him.get("alive", false)) or live.best.cell_to_world(him.cell as Vector3).distance_to(at) > wide + float(him.radius):
		return
	_rises(him, now)
	var ai := him.ai as MonsterAI
	live.best._damage_occupant(him, minf(ai.max_hp * float(P.get("lord", 0.06)), maxf(0.0, ai.hp - 1.0)), "crush", maxi(0, int(him.get("hurt_by_slot", 0))), Vector3.DOWN, 90, "room")
	him.hold_t = 0.0
	him.reel_t = float(P.get("reels_s", 2.4))
	him.reel_kind = "staggered"
	_held_until = now + float(him.reel_t)          # (the hero's own doing: it pays down to the part's end)
	_say_hall("his_own")
	live._cue(live.fight.phase, "pod_hits_him")


## Heard where the pod stands, not where the lord is.
func _sounds(when: String, r: Dictionary) -> void:
	var b := live._bridge()
	if b != null:
		b.deed(when, live.best.cell_to_world(r.cell as Vector3) + Vector3.UP * 0.6)


func _away(p: Dictionary, r: Dictionary) -> void:
	p.state = "under"
	_lamp(p, 0.0)
	_sinks(r)


func _lamp(p: Dictionary, k: float) -> void:
	var l := p.get("lamp") as OmniLight3D
	if k <= 0.0:
		if l != null:
			l.queue_free()
		p["lamp"] = null
		return
	if l == null:
		l = OmniLight3D.new()
		l.light_color = LAMP
		l.omni_range = 3.2
		l.shadow_enabled = false
		l.top_level = true
		live.add_child(l)
		l.global_position = live.best.cell_to_world(_rec(p).cell as Vector3) + Vector3.UP * 0.5
		p["lamp"] = l
	l.light_energy = 1.4 * k


func phase_began(rec: Dictionary) -> void:
	_landing = ""
	_forced = false
	_rises(rec, live.best.sim_time)
	_next = live.best.sim_time + 3.0
	_new_part(rec)


func starts_at_once() -> bool:
	return false


func guard_k() -> float:
	return 1.0


func ended(rec: Dictionary) -> void:
	kneels = -1.0
	rec["db_seated"] = false
	_show(rec, "")


## Where a man who knows him goes: past the pod, so that it stands between them as it ripens; and out of its reach when it glows.
func cover(me: Vector3, _by_pieces := true) -> Vector3:
	var him := live.boss_rec()
	var wide := float(_pod().get("burst_m", 2.2)) / S + 10.0
	for p: Dictionary in pods:
		if not String(p.state) in ["grows", "ripe"]:
			continue
		var c := _rec(p).cell as Vector3
		var left := float(p.until) - live.best.sim_time + (float(_pod().get("glows_s", 1.1)) if p.state == "grows" else 0.0)
		if left < 1.3 and me.distance_to(c) < wide:
			var off := (me - c) * Vector3(1, 0, 1)
			return c + (off.normalized() if off.length() > 2.0 else Vector3(1, 0, 0)) * (wide + 6.0)
		if left < 3.2 and left >= 1.3:
			return c + ((c - (him.cell as Vector3)) * Vector3(1, 0, 1)).normalized() * (wide + 4.0)
	return Vector3.INF
