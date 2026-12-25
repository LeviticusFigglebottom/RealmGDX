class_name ValleySiteRain
extends RefCounted
## Rain on a burning building (cloud WE, docs/cloud/we/fire.md). WeatherClimateSim.apply_to_matter_sim walks every
## cell of a region from GDScript, seconds for one cottage. Here a few hundred drops a step fall only where it burns:
## each picks a burning brick (the sim's own fire lights) and a column of it, and lands on the topmost cell under the
## sky. What burns there is put out through the thickness of the thatch, and a little water stands on it (it soaks in, or
## goes up as steam). Under a roof nothing falls: what burns in the rooms burns on.
##
## One per site, run right after its MatterSim step by whichever thread stepped it (ValleySpellCaster). The drops are
## hashed from the region's tick: one step schedule gives one burn, on the worker or off it.

const DROPS := 256               # drops a step at damp 1.0; the most this may cost
const BRICKS := 48               # burning bricks looked at (strongest first)
const BURNING_C := 260.0         # hotter than thatch (200) and wood (250) take fire at
const HOT_C := 110.0
const DEEP := 7                  # cells the wet goes down through what burns: the thickness of a thatch
const FRESH_TICKS := 900         # the sky's view of the building is read anew this often (rubble, earth raised by a spell)

var put_out := 0                 # burning cells put out so far
var _top := PackedInt32Array()   # column -> the row the sky sees, + 1 (0: not looked at yet)
var _read_at := -FRESH_TICKS


## Rain at strength `damp` (WeatherActs.damp01) for one step. Returns the burning cells it put out.
func fall(r: MatterRegion, damp: float) -> int:
	var zzt := Time.get_ticks_usec()
	if damp <= 0.0:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd fall:28")
	var sim: Object = r.sim
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd fall:29")
	var lights: Array = sim.get_lights(BRICKS)
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd fall:30")
	if lights.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd fall:32")
	var sz := r.size
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd fall:33")
	if r.tick - _read_at >= FRESH_TICKS or _top.size() != sz.x * sz.z:
		_read_at = r.tick
		_top.resize(sz.x * sz.z)
		_top.fill(0)
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd fall:37")
	var water := int(r.ids.get("water", 0))
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd fall:38")
	var n := lights.size()
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd fall:39")
	var xs := PackedInt32Array()
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd fall:40")
	var zs := PackedInt32Array()
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd fall:41")
	for l: Dictionary in lights:
		var p: Vector3 = l["pos"]
		xs.append((int(p.x) & ~15) - 4)
		zs.append((int(p.z) & ~15) - 4)
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd fall:45")
	var out := 0
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd fall:46")
	var h := RealmRng.splitmix64(r.tick * 7919 + 17)
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd fall:47")
	for k in ceili(damp * DROPS):
		if k & 1:
			h = h >> 32                          # one draw feeds two drops
		else:
			h = RealmRng.splitmix64(h ^ (k * 0x9E37 + r.tick))
		var b := (h & 0xff) % n
		var x := xs[b] + ((h >> 8) & 0xff) % 24  # the brick and a little round it: fire creeps over its edge
		var z := zs[b] + ((h >> 16) & 0xff) % 24
		if x < 0 or z < 0 or x >= sz.x or z >= sz.z:
			continue
		var y := _sky_row(r, x, z)
		if y < 0:
			continue
		var wet := false
		for d in DEEP:
			var c := Vector3i(x, y - d, z)
			if c.y < 0:
				break
			var t: float = sim.get_temperature(c)
			if t < HOT_C:
				if d == 1:
					break                        # cold right through its face: nothing to do here
				continue
			var m: int = sim.get_cell(c)
			if m == 0 or r.phase_of[m] > MatterRegion.PHASE_POWDER:
				break                            # the room under the roof: no rain comes in there
			wet = true
			if t >= BURNING_C and r.fuel_of[m] > 0.0:
				# Put out: the cell set anew is cold and unlit (by way of air, so its hot shade goes too). Its blame stays.
				sim.set_op_blame(sim.get_blame(c))
				sim.set_cell(c, 0, false)
				sim.set_cell(c, m, false)
				out += 1
		if wet and y + 1 < sz.y and water > 0:
			sim.set_op_blame(0)
			sim.set_cell(Vector3i(x, y + 1, z), water, false)
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd fall:83")
	sim.set_op_blame(0)
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd fall:84")
	put_out += out
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd fall:85")
	return out


## The row of column (x, z) the sky sees, -1 when it is empty to the bottom. What burns away only lowers it.
func _sky_row(r: MatterRegion, x: int, z: int) -> int:
	var zzt := Time.get_ticks_usec()
	var i := z * r.size.x + x
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd _sky_row:91")
	var y := _top[i] - 1 if _top[i] > 0 else r.size.y - 1
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd _sky_row:92")
	while y >= 0:
		var m: int = r.sim.get_cell(Vector3i(x, y, z))
		if m != 0 and r.phase_of[m] <= MatterRegion.PHASE_POWDER:
			break
		y -= 1
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd _sky_row:97")
	_top[i] = y + 1
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd _sky_row:98")
	return y


## The roof over a local point (metres), from the sky down: the cell, or y -1 when that column is open ground.
static func roof_cell(r: MatterRegion, local: Vector3, above_m := 1.6) -> Vector3i:
	var zzt := Time.get_ticks_usec()
	var c := r.cell_of(local)
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd roof_cell:104")
	if c.x < 0 or c.z < 0 or c.x >= r.size.x or c.z >= r.size.z:
		return Vector3i(c.x, -1, c.z)
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd roof_cell:106")
	var ground := r.cell_of(Vector3(local.x, above_m, local.z)).y
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd roof_cell:107")
	for y in range(r.size.y - 1, maxi(0, ground), -1):
		var m: int = r.sim.get_cell(Vector3i(c.x, y, c.z))
		if m != 0 and r.phase_of[m] == MatterRegion.PHASE_SOLID:
			return Vector3i(c.x, y, c.z)
	zzt = LoadTrace.zz(zzt, "valley_site_rain.gd roof_cell:111")
	return Vector3i(c.x, -1, c.z)
