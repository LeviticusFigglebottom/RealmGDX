extends SceneTree
## A house fire runs the same course whatever the machine: the same cottage, the same cast, played at different frame
## rates on the live path (the worker). The engine's own pattern: 60 physics ticks a second, handed out in lumps, one lump
## to a drawn frame; the worker is waited for between frames, never inside one.
##   FC1  at 20 and at 100 frames a second the fire is as old and has taken the same after as much play
##   FC2  planted: with one step a frame at most (as it was) the fire at 20 frames a second lags behind
##   FC3  on the slowest rung of the ladder it burns slower, and at the same age it has taken the same (the lookers-on
##        stand 22 m off: outside that rung's smaller focus)
##   FC4  a watcher 75 m off: a burning house goes on burning, one that does not burn sleeps
## godot --headless --path game --script res://scenes/valley/tests/test_fire_course.gd [-- secs=40]

const Rig := preload("res://scenes/valley/tests/valley_magic_rig.gd")
const ACTOR := 77

var _p := 0
var _f := 0
var reg: MatterRegistry
var data: MagicData


func _initialize() -> void:
	_go.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _go() -> void:
	var secs := 40.0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("secs="):
			secs = float(a.trim_prefix("secs="))
	reg = MatterRegistry.new().load_all()
	data = MagicData.new().load_all()
	var f20 := _burn(20, secs, "full", 0)
	var f100 := _burn(100, secs, "full", 0)
	_ok("FC1", absi(f20.ticks - f100.ticks) <= 6 and absi(f20.lost - f100.lost) <= 1 and f100.lost >= 3,
		"after %.0f s of play: %d steps and %d%% gone at 20 frames a second, %d and %d%% at 100" % [secs, f20.ticks, f20.lost, f100.ticks, f100.lost])
	var old := _burn(20, secs, "full", 0, 1)
	_ok("FC2", old.ticks < f100.ticks * 0.8, "planted: one step a frame at most: %d steps, %d%% gone" % [old.ticks, old.lost])
	var slow := _burn(20, secs * 4.0, "overload", f20.ticks, 0, 22.0)
	var fast := _burn(100, secs * 4.0, "full", f20.ticks, 0, 22.0)
	_ok("FC3", slow.play > fast.play * 1.5 and absi(slow.lost - fast.lost) <= 1 and fast.lost >= 3,
		"at an age of %d steps: %d%% gone on the slowest rung (%.0f s of play), %d%% on the full one (%.0f s)" % [f20.ticks, slow.lost, slow.play, fast.lost, fast.play])
	var far := _burn(60, 20.0, "full", 0, 0, 75.0)
	var cold := _burn(60, 3.0, "full", 0, 0, 75.0, false)
	_ok("FC4", far.ticks >= 590 and cold.ticks == 0, "watched from 75 m: the burning house steps %d times in 20 s, one that does not burn %d" % [far.ticks, cold.ticks])
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)


## Plays `secs` of play (or up to `until` steps of the fire) at `fps`; the numbers are the fire's, after it was lit.
func _burn(fps: int, secs: float, rung: String, until: int, batch := 0, stand := 4.0, light := true) -> Dictionary:
	var r: RefCounted = Rig.new()
	r.setup({}, reg, data)
	var c: ValleySpellCaster = r.caster
	c.async_step = true
	c.ladder_frozen = true
	root.add_child(c)
	c.set_physics_process(false)
	if batch > 0:
		c.max_batch = batch
	r.player(0, ACTOR, r.yard(1.5, 4.0))
	c.select_spell(0, 0)
	if light:
		r.cast_at(0, r.door_low_world())
		for k in 200:                       # lit the same way in every run: step by step
			c.step_async_once()
	c.ladder.force(rung)
	c.players[0].getter = func() -> Vector3: return r.site.xf.origin + Vector3(0.0, 0.0, stand)
	var site: ValleyMatterSite = r.site
	var from: int = site.region.tick
	var play := 0.0
	var ticks_due := 0.0
	while play < secs and (until == 0 or site.region.tick - from < until):
		play += 1.0 / fps
		ticks_due += 60.0 / fps
		while ticks_due >= 0.999:
			ticks_due -= 1.0
			c.tick(1.0 / 60.0)
		while c.step_in_flight() and not WorkerThreadPool.is_task_completed(int(c._job.task)):
			OS.delay_usec(200)
	c.join_step()
	var fp: Dictionary = site.watch.footprints[site.footprint_name]
	var left := site.region.count_box(fp.from, fp.to, int(fp.stride))
	var out := {ticks = site.region.tick - from, play = play, lost = clampi(roundi(100.0 - 100.0 * float(left.solid) / maxf(1.0, float(fp.base_solid))), 0, 100)}
	print("    %d fps, rung %s, batch %d, from %.0f m: %s" % [fps, rung, c.max_batch, stand, out])
	root.remove_child(c)
	r.free_all()
	return out
