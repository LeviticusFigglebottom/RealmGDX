class_name EarthLode
extends RefCounted
## Lane DG (docs/cloud/dg/EARTH.md): a body of ore somebody can find, follow and work out. A few steep sheets that lie
## side by side, thickest in the middle, bent a little and broken by barren pockets, with stained stone round them. Where
## a sheet comes to the day the turf and the earth over it are gone, so the stripe can be seen from the grass.
##
## A pure function of its row in data/ai/earth.json, the place and the world's seed: nothing of it is saved. Set up once
## on the main thread (`make`), never changed after; workers read it.

const HELD := 0.8                      # the share of a sheet that is ore (measured: test_earth_ground)
const STAIN_CELLS := 1.6               # stained stone beside a sheet, in cells

var id := ""
var ore := EarthStrata.ORE_RED
var c := Vector3.ZERO                  # the middle, in cells
var strike := Vector3.RIGHT            # level, along the outcrop
var dip := Vector3.DOWN                # down the sheet
var nrm := Vector3.BACK                # through it
var half_l := 20.0                     # half length along the strike, cells
var half_d := 14.0                     # half depth down the dip
var half_t := 1.4                      # half thickness of a sheet at its middle
var sheets := 2
var gap := 6.0                         # between sheets, middle to middle
var s := 1
var reach := 24.0                      # no cell farther than this from the middle is of the lode


static func make(p_id: String, p_ore: int, middle: Vector3, strike_deg: float, dip_deg: float, row: Dictionary, p_seed: int) -> EarthLode:
	var l := EarthLode.new()
	l.id = p_id
	l.ore = p_ore
	l.c = middle
	var a: float = deg_to_rad(strike_deg)
	var b: float = deg_to_rad(dip_deg)
	l.strike = Vector3(cos(a), 0.0, sin(a))
	var side := Vector3(-sin(a), 0.0, cos(a))
	l.dip = side * cos(b) + Vector3.DOWN * sin(b)
	l.nrm = l.strike.cross(l.dip).normalized()
	l.half_l = float(row.get("half_long", 20.0))
	l.half_d = float(row.get("half_deep", 14.0))
	l.half_t = float(row.get("half_thick", 1.4))
	l.sheets = int(row.get("sheets", 2))
	l.gap = float(row.get("gap", 6.0))
	l.s = p_seed
	l.reach = Vector2(maxf(l.half_l, l.half_d) * 1.1, l.half_t + float(l.sheets) * l.gap * 0.5 + 5.0).length()
	return l


## What the lode makes of a cell: 0 nothing, 1 stained stone, 2 ore.
func at(cx: int, cy: int, cz: int) -> int:
	var q := Vector3(float(cx) + 0.5 - c.x, float(cy) + 0.5 - c.y, float(cz) + 0.5 - c.z)
	if q.length_squared() > reach * reach:
		return 0
	var a: float = q.dot(strike)
	var b: float = q.dot(dip)
	var e: float = 1.0 - (a / half_l) * (a / half_l) - (b / half_d) * (b / half_d)
	if e <= -0.15:
		return 0
	var h: float = q.dot(nrm) + (EarthStrata.noise3(a / 11.0, b / 11.0, 0.5, s + 401) - 0.5) * 7.0
	var near: float = 1.0e9
	var which: int = 0
	for k in sheets:
		var d: float = absf(h - (float(k) - float(sheets - 1) * 0.5) * gap)
		if d < near:
			near = d
			which = k
	var half: float = half_t * sqrt(maxf(e, 0.0)) if e > 0.0 else 0.0
	if near < half and EarthStrata.noise3(a / 5.0, b / 5.0, float(which) * 3.0, s + 433) > 0.36:
		return 2
	return 1 if near < half + STAIN_CELLS else 0


## About how many cells of ore it holds, by its measures (flat lenses, a tenth of them barren pockets).
func holds() -> float:
	return float(sheets) * PI * half_l * half_d * half_t * 2.0 * (2.0 / 3.0) * HELD


## Plots (8 m) the lode can lie in.
func plots() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for z in range(floori(c.z - reach) >> 5, (floori(c.z + reach) >> 5) + 1):
		for x in range(floori(c.x - reach) >> 5, (floori(c.x + reach) >> 5) + 1):
			out.append(Vector2i(x, z))
	return out
