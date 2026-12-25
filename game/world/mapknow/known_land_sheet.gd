extends RefCounted
## Cloud U, the drawn map: the picture of the land itself, filled in cell by cell as the slot's fog lifts. One texel is
## MapKnowledge.CELL_M / SUB metres; a cell nobody has seen stays clear, so the page's bare vellum shows. Bounded: each
## call paints for at most `budget_us`, and a cell is painted once (until the ground itself is another one).

const SUB := 4
const SIDE := MapKnowledge.GRID * SUB

var image: Image = null
var texture: ImageTexture = null
var blank := Color.WHITE            # the page's tone
var painted := 0                    # cells painted since it was made (tests)
var _done := PackedByteArray()
var _queue := PackedInt32Array()
var _at := 0
var _ground_key := 0


func _init(p_blank := Color.WHITE) -> void:
	blank = p_blank
	reset()


func reset() -> void:
	image = Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	image.fill(Color(blank, 0.0))        # clear, in the page's own tone, so an edge has no dark rim
	texture = ImageTexture.create_from_image(image)
	_done = PackedByteArray()
	_done.resize(MapKnowledge.FOG_BYTES)
	_queue = PackedInt32Array()
	_at = 0


## Notes which seen cells still want painting. A ground of another key, or a fog that knows less than is painted (an
## older save), starts the sheet over.
func want(bits: PackedByteArray, ground_key: int) -> void:
	var less := ground_key != _ground_key
	for i in bits.size():
		if _done[i] & ~bits[i]:
			less = true
			break
	if less:
		reset()
		_ground_key = ground_key
	_queue = PackedInt32Array()
	_at = 0
	for i in bits.size():
		var fresh := bits[i] & ~_done[i]
		if fresh == 0:
			continue
		for k in 8:
			if (fresh >> k) & 1:
				_queue.append(i * 8 + k)


func pending() -> int:
	return _queue.size() - _at


func is_painted(x: float, z: float) -> bool:
	var c := MapKnowledge.cell_of(x, z)
	if not MapKnowledge.in_grid(c):
		return false
	var i := c.y * MapKnowledge.GRID + c.x
	return (_done[i >> 3] >> (i & 7)) & 1 == 1


## Paints waiting cells for at most budget_us (at least one). colour_at: (x, z) metres -> Color (alpha 0: nothing to
## draw there). True when something was painted.
func paint(colour_at: Callable, budget_us := 4000) -> bool:
	if pending() <= 0 or not colour_at.is_valid():
		return false
	var t0 := Time.get_ticks_usec()
	var step := MapKnowledge.CELL_M / SUB
	while _at < _queue.size():
		var i := _queue[_at]
		_at += 1
		@warning_ignore("integer_division")
		var cx := i % MapKnowledge.GRID
		@warning_ignore("integer_division")
		var cz := i / MapKnowledge.GRID
		for sz in SUB:
			for sx in SUB:
				var c: Color = colour_at.call(MapKnowledge.ORIGIN_M + cx * MapKnowledge.CELL_M + (sx + 0.5) * step, MapKnowledge.ORIGIN_M + cz * MapKnowledge.CELL_M + (sz + 0.5) * step)
				if c.a > 0.0:
					image.set_pixel(cx * SUB + sx, cz * SUB + sz, c)
		_done[i >> 3] = _done[i >> 3] | (1 << (i & 7))
		painted += 1
		if Time.get_ticks_usec() - t0 >= budget_us:
			break
	texture.update(image)
	return true
