class_name LordFall
extends RefCounted
## Cloud DB: what his hall does when a lord is slain, each in his own way (bosses.json `fall`; docs/cloud/db/LORDS.md "The fall").
##   people  "fall": those who came at his word drop with him. "run": they make for the way out and are gone once nobody sees them; one
##           who is struck on the way turns and fights. "": he had none.
##   dark    the lights of the hall sink for a breath and come back
##   glow    a light rises from him and goes
## DbBossLive begins it with his last blow and asks for a tick each frame after. It gives nothing and takes nothing: his pack was slain
## with him (ValleySiteDungeons._on_site_hit), whatever becomes of his people.

const DARK_S := 2.4
const DARK_K := 0.25
const GLOW_S := 5.0
const GLOW_ENERGY := 2.6
const GLOW_RANGE_M := 9.0
const RUN_MPS := 3.6
const GONE_M := 7.0              # so far from every hero one who runs is gone when a wall is between them ...
const FAR_M := 24.0              # ... and so far without one
const STUCK_S := 2.5             # who gets no further turns at bay
const S := 1.0 / 16.0

static var planted := ""         # tests only: "stay", his people do as before (they come out to fight for a dead master)

var live: DbBossLive
var row: Dictionary = {}
var runs := {}                   # id -> {way, i, at, since}
var fell: Array[String] = []
var _t0 := 0.0
var _was := 0.0
var _dark := false
var _glow: OmniLight3D = null


static func make(of_live: DbBossLive) -> LordFall:
	var f := LordFall.new()
	f.live = of_live
	f.row = (of_live.card.get("def", {}) as Dictionary).get("fall", {})
	return f


## He lies. `ids`: who came at his word. Returns how many of them it concerned.
func begin(rec: Dictionary, ids: Array[String]) -> int:
	_t0 = live.best.sim_time
	_was = _t0
	var n := 0
	var how := String(row.get("people", "")) if planted != "stay" else ""
	for id: String in ids:
		var a := live.best.find(id)
		if a.is_empty() or not bool(a.alive) or how == "":
			continue
		var way := PackedVector3Array()
		if how == "run":
			way = live.best.paths.way(Vector3(a.cell), _out(), live.best._wide(a)) if live.best.paths != null else way
			if way.is_empty():
				continue                      # no way out: he stays and fights
		n += 1
		a.erase("db_held")
		a.reel_t = 0.0
		a.hold_t = 0.0
		a.special = ""
		if how == "fall":
			a.alive = false
			a.corpse_t = 0.0
			a.bones_broken = true
			a.rise_at = -1.0
			fell.append(id)
		else:
			a["db_leaves"] = true
			runs[id] = {way = way, i = 0, at = Vector3(a.cell), since = _t0, hp = (a.ai as MonsterAI).hp}
	if bool(row.get("dark", false)):
		_dark = true
		live._lights_down(DARK_K)
	var tint := String(row.get("glow", ""))
	if tint != "" and live.is_inside_tree() and not rec.is_empty():
		_glow = OmniLight3D.new()
		_glow.name = "LordFallGlow"
		_glow.light_color = Color.html(tint)
		_glow.omni_range = GLOW_RANGE_M
		_glow.light_energy = 0.0
		_glow.shadow_enabled = false
		live.add_child(_glow)
		_glow.global_position = live.best.cell_to_world(rec.cell) + Vector3(0.0, 1.0, 0.0)
	return n


## The way his people know out of here: where one comes in, or up.
func _out() -> Vector3:
	return Vector3(((live.built.get("entrance_pos", Vector3i.ZERO) as Vector3i) - (live.built.get("origin", Vector3i.ZERO) as Vector3i)))


func done() -> bool:
	return runs.is_empty() and not _dark and _glow == null


func tick(now: float) -> void:
	var dt := clampf(now - _was, 0.0, 0.2)
	_was = now
	if _dark and now - _t0 >= DARK_S:
		_dark = false
		live._lights_back()
	if _glow != null:
		var k := (now - _t0) / GLOW_S
		if k >= 1.0:
			_glow.queue_free()
			_glow = null
		else:
			_glow.light_energy = GLOW_ENERGY * minf(k / 0.12, 1.0) * (1.0 - smoothstep(0.35, 1.0, k))
			_glow.position.y += dt * 0.35
	if dt <= 0.0:
		return
	for id: String in runs.keys():
		_run(id, runs[id], now, dt)


func _run(id: String, r: Dictionary, now: float, dt: float) -> void:
	var a := live.best.find(id)
	if a.is_empty() or not bool(a.alive):
		runs.erase(id)
		return
	if (a.ai as MonsterAI).hp < float(r.hp):
		_turns(id, a)
		return
	live.best._along(a, r, RUN_MPS * maxf(1.0, float(a.pace)) * dt * DungeonBestiary.AI_HZ)
	var me := Vector3(a.cell)
	if me.distance_to(r.at as Vector3) * S > 0.5:
		r.at = me
		r.since = now
	var near := INF
	var seen := false
	for p: Dictionary in live.best._rows:
		var act := p.get("actor") as RigActor
		if act == null or not is_instance_valid(act):
			continue
		var d := act.global_position.distance_to(live.best.cell_to_world(a.cell))
		near = minf(near, d)
		seen = seen or not live.best.wall_between(live.best.world_to_cell(act.global_position), me)
	if near > FAR_M or (near > GONE_M and not seen) or me.distance_to(_out()) * S < 1.5:
		a.erase("db_leaves")
		a.alive = false
		a.rise_at = -1.0
		a.corpse_t = SitePostsLive.GONE_T
		runs.erase(id)
	elif now - float(r.since) > STUCK_S:
		_turns(id, a)


## Struck, or with nowhere to go: he fights after all.
func _turns(id: String, a: Dictionary) -> void:
	a.erase("db_leaves")
	runs.erase(id)
