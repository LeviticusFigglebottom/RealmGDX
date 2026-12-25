class_name RegionGrid
extends RefCounted
## The region's coordinate contract (docs/slice/b1/PAGING.md). World space is one frame, in metres, with Belorgard's
## crossroads at the origin. Nothing is ever stored or simulated in page-local coordinates.
##   page   512 m, index (px, pz), centred on (512 px, 512 pz): the unit of design, of the cell field and of its cache.
##          Page (0, 0) is Belorgard, [-256, 256)^2.
##   block  128 m, 4 x 4 to a page: the unit that streams (ground mesh, flora, water, collision).
##   tile   64 m, 2 x 2 to a block: the unit of the field's arrays and of ground cover.
##   cell   0.25 m. Global cell 0 starts at world -256; page cell = global cell - 2048 * page.

const PAGE_M := 512.0
const HALF := 256.0
const BLOCK_M := 128.0
const BLOCKS := 4
const CELLS := 2048


static func page_at(x: float, z: float) -> Vector2i:
	return Vector2i(int(floor((x + HALF) / PAGE_M)), int(floor((z + HALF) / PAGE_M)))


static func page_rect(p: Vector2i) -> Rect2:
	return Rect2(float(p.x) * PAGE_M - HALF, float(p.y) * PAGE_M - HALF, PAGE_M, PAGE_M)


static func block_rect(p: Vector2i, b: Vector2i) -> Rect2:
	return Rect2(page_rect(p).position + Vector2(b) * BLOCK_M, Vector2(BLOCK_M, BLOCK_M))


## Horizontal distance (m) from a point to a rectangle; 0 inside.
static func rect_distance(r: Rect2, x: float, z: float) -> float:
	var dx := maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
	var dz := maxf(maxf(r.position.y - z, z - r.end.y), 0.0)
	return sqrt(dx * dx + dz * dz)
