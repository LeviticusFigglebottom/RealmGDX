class_name PieceKit
extends BedroomKit
## The furnishing kits' pieces, each told to the host as one piece (InteriorHost.open .. close, RoomPieces). They draw as before.


func _init(host_in: InteriorHost) -> void:
	super(host_in)


func wainscot(lo: Vector3i, hi: Vector3i, top: int) -> void:
	(b as InteriorHost).open(&"wainscot")
	super(lo, hi, top)
	(b as InteriorHost).close()


func panel(p: Vector3i, inward: Vector3i, u: int, y: int, floor_y: int, top: int) -> void:
	(b as InteriorHost).open(&"panel")
	super(p, inward, u, y, floor_y, top)
	(b as InteriorHost).close()


func cat(c: Vector3i, coat := &"fur") -> void:
	(b as InteriorHost).open(&"cat")
	super(c, coat)
	(b as InteriorHost).close()


func armchair(o: Vector3i) -> void:
	(b as InteriorHost).open(&"armchair")
	super(o)
	(b as InteriorHost).close()


func sword(base: Vector3i) -> void:
	(b as InteriorHost).open(&"sword")      # theme-lint: ok (a key: the kind of building or piece)
	super(base)
	(b as InteriorHost).close()


func axe(base: Vector3i) -> void:
	(b as InteriorHost).open(&"axe")
	super(base)
	(b as InteriorHost).close()


func shield(c: Vector3i, seed: int) -> void:
	(b as InteriorHost).open(&"shield")
	super(c, seed)
	(b as InteriorHost).close()


func crate(lo: Vector3i, size: Vector3i) -> void:
	(b as InteriorHost).open(&"crate")
	super(lo, size)
	(b as InteriorHost).close()


func barrel(base: Vector3i, r: int, h: int) -> void:
	(b as InteriorHost).open(&"barrel")
	super(base, r, h)
	(b as InteriorHost).close()


func sack(c: Vector3i, r: int) -> void:
	(b as InteriorHost).open(&"sack")
	super(c, r)
	(b as InteriorHost).close()


func armour(base: Vector3i) -> void:
	(b as InteriorHost).open(&"armour")      # theme-lint: ok (a key: the kind of building or piece)
	super(base)
	(b as InteriorHost).close()


func lantern(top: Vector3i, chain: int) -> void:
	(b as InteriorHost).open(&"lantern")
	super(top, chain)
	(b as InteriorHost).close()


func herbs(top: Vector3i, seed: int) -> void:
	(b as InteriorHost).open(&"herbs")
	super(top, seed)
	(b as InteriorHost).close()


func garlic(top: Vector3i) -> void:
	(b as InteriorHost).open(&"garlic")
	super(top)
	(b as InteriorHost).close()


func fish(top: Vector3i) -> void:
	(b as InteriorHost).open(&"fish")
	super(top)
	(b as InteriorHost).close()


func pot(top: Vector3i) -> void:
	(b as InteriorHost).open(&"pot")
	super(top)
	(b as InteriorHost).close()


func cage(top: Vector3i) -> void:
	(b as InteriorHost).open(&"cage")
	super(top)
	(b as InteriorHost).close()


func item(kind: StringName, o: Vector3i, a: Vector3i, d: Vector3i, seed: int) -> int:
	(b as InteriorHost).open(&"item")
	var r_out: int = super(kind, o, a, d, seed)
	(b as InteriorHost).close()
	return r_out


func bottle(o: Vector3i, a: Vector3i, d: Vector3i, h: int, colour: int) -> int:
	(b as InteriorHost).open(&"bottle")
	var r_out: int = super(o, a, d, h, colour)
	(b as InteriorHost).close()
	return r_out


func candle(p: Vector3i, h: int) -> void:
	(b as InteriorHost).open(&"candle")
	super(p, h)
	(b as InteriorHost).close()


func half_timber(lo: Vector3i, hi: Vector3i, from_y: int, to_y: int, rail: int, bay := 36) -> void:
	(b as InteriorHost).open(&"half_timber")
	super(lo, hi, from_y, to_y, rail, bay)
	(b as InteriorHost).close()


func door(base: Vector3i, n: Vector3i, w: int, h: int, depth: int, number := 0, style := &"guest", locked := false, open := false) -> void:
	(b as InteriorHost).open(&"door")
	super(base, n, w, h, depth, number, style, locked, open)
	(b as InteriorHost).close()


func table(o: Vector3i, len: int, width: int, top_h: int) -> void:
	(b as InteriorHost).open(&"table")
	super(o, len, width, top_h)
	(b as InteriorHost).close()


func bench(o: Vector3i, len: int) -> void:
	(b as InteriorHost).open(&"bench")
	super(o, len)
	(b as InteriorHost).close()


func round_table(c: Vector3i, r: int, top_h: int) -> void:
	(b as InteriorHost).open(&"round_table")
	super(c, r, top_h)
	(b as InteriorHost).close()


func stool(c: Vector3i) -> void:
	(b as InteriorHost).open(&"stool")
	super(c)
	(b as InteriorHost).close()


func plate(p: Vector3i, food: StringName, seed: int) -> void:
	(b as InteriorHost).open(&"plate")
	super(p, food, seed)
	(b as InteriorHost).close()


func mug(p: Vector3i, foam := true) -> void:
	(b as InteriorHost).open(&"mug")
	super(p, foam)
	(b as InteriorHost).close()


func chain(top: Vector3i, length: int, shackle := false) -> void:
	(b as InteriorHost).open(&"chain")
	super(top, length, shackle)
	(b as InteriorHost).close()


func cold_lantern(top: Vector3i, chain_len: int) -> void:
	(b as InteriorHost).open(&"cold_lantern")
	super(top, chain_len)
	(b as InteriorHost).close()


func rat(p: Vector3i, facing: Vector3i) -> void:
	(b as InteriorHost).open(&"rat")
	super(p, facing)
	(b as InteriorHost).close()


func keg(c: Vector3i) -> void:
	(b as InteriorHost).open(&"keg")
	super(c)
	(b as InteriorHost).close()


func skeleton(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	(b as InteriorHost).open(&"skeleton")
	super(o, a, d)
	(b as InteriorHost).close()


func bed(o: Vector3i, a: Vector3i, d: Vector3i, w: int, length: int, cover: StringName, seed: int, lift := 0, posts := true) -> int:
	(b as InteriorHost).open(&"bed")
	var r_out: int = super(o, a, d, w, length, cover, seed, lift, posts)
	(b as InteriorHost).close()
	return r_out


func cover_sheet(o: Vector3i, a: Vector3i, d: Vector3i, i0: int, i1: int, j0: int, j1: int, top: int, cover: StringName, seed: int) -> void:
	(b as InteriorHost).open(&"cover_sheet")
	super(o, a, d, i0, i1, j0, j1, top, cover, seed)
	(b as InteriorHost).close()


func four_poster(o: Vector3i, a: Vector3i, d: Vector3i, w: int, length: int, seed: int) -> void:
	(b as InteriorHost).open(&"four_poster")
	super(o, a, d, w, length, seed)
	(b as InteriorHost).close()


func bunk(o: Vector3i, a: Vector3i, d: Vector3i, w: int, length: int, seed: int) -> int:
	(b as InteriorHost).open(&"bunk")
	var r_out: int = super(o, a, d, w, length, seed)
	(b as InteriorHost).close()
	return r_out


func sleeper(o: Vector3i, a: Vector3i, d: Vector3i, w: int, length: int, top: int, hair: StringName) -> void:
	(b as InteriorHost).open(&"sleeper")
	super(o, a, d, w, length, top, hair)
	(b as InteriorHost).close()


func washstand(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	(b as InteriorHost).open(&"washstand")
	super(o, a, d)
	(b as InteriorHost).close()


func wardrobe(o: Vector3i, a: Vector3i, d: Vector3i, ajar: bool, seed: int) -> void:
	(b as InteriorHost).open(&"wardrobe")
	super(o, a, d, ajar, seed)
	(b as InteriorHost).close()


func chest(o: Vector3i, a: Vector3i, d: Vector3i, open_loot: bool) -> void:
	(b as InteriorHost).open(&"chest")
	super(o, a, d, open_loot)
	(b as InteriorHost).close()


func desk(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	(b as InteriorHost).open(&"desk")
	super(o, a, d)
	(b as InteriorHost).close()


func chair(o: Vector3i, a: Vector3i, d: Vector3i, facing_viewer: bool) -> void:
	(b as InteriorHost).open(&"chair")
	super(o, a, d, facing_viewer)
	(b as InteriorHost).close()


func bathtub(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	(b as InteriorHost).open(&"bathtub")
	super(o, a, d)
	(b as InteriorHost).close()


func screen(o: Vector3i, a: Vector3i, d: Vector3i, panel_w: int) -> void:
	(b as InteriorHost).open(&"screen")
	super(o, a, d, panel_w)
	(b as InteriorHost).close()


func mirror(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	(b as InteriorHost).open(&"mirror")
	super(o, a, d)
	(b as InteriorHost).close()


func bearskin(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	(b as InteriorHost).open(&"bearskin")
	super(o, a, d)
	(b as InteriorHost).close()


func peg_rail(o: Vector3i, a: Vector3i, d: Vector3i, length: int, seed: int) -> void:
	(b as InteriorHost).open(&"peg_rail")
	super(o, a, d, length, seed)
	(b as InteriorHost).close()


func wall_map(o: Vector3i, a: Vector3i, d: Vector3i, w: int, h: int, seed: int) -> void:
	(b as InteriorHost).open(&"wall_map")
	super(o, a, d, w, h, seed)
	(b as InteriorHost).close()


func tapestry(o: Vector3i, a: Vector3i, d: Vector3i, w: int, h: int) -> void:
	(b as InteriorHost).open(&"tapestry")
	super(o, a, d, w, h)
	(b as InteriorHost).close()


func target(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	(b as InteriorHost).open(&"target")
	super(o, a, d)
	(b as InteriorHost).close()


func mouse_hole(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	(b as InteriorHost).open(&"mouse_hole")
	super(o, a, d)
	(b as InteriorHost).close()


func cobweb(o: Vector3i, a: Vector3i, d: Vector3i, size: int) -> void:
	(b as InteriorHost).open(&"cobweb")
	super(o, a, d, size)
	(b as InteriorHost).close()


func laundry(p0: Vector3i, p1: Vector3i, seed: int) -> void:
	(b as InteriorHost).open(&"laundry")
	super(p0, p1, seed)
	(b as InteriorHost).close()


func backpack(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	(b as InteriorHost).open(&"backpack")
	super(o, a, d)
	(b as InteriorHost).close()


func bedroll(o: Vector3i, a: Vector3i, d: Vector3i, seed: int) -> void:
	(b as InteriorHost).open(&"bedroll")
	super(o, a, d, seed)
	(b as InteriorHost).close()


func boots(o: Vector3i, a: Vector3i, d: Vector3i, fallen: bool) -> void:
	(b as InteriorHost).open(&"boots")
	super(o, a, d, fallen)
	(b as InteriorHost).close()


func chamber_pot(p: Vector3i) -> void:
	(b as InteriorHost).open(&"chamber_pot")
	super(p)
	(b as InteriorHost).close()


func candelabra(p: Vector3i) -> void:
	(b as InteriorHost).open(&"candelabra")
	super(p)
	(b as InteriorHost).close()


func rag_rug(c: Vector3i, rx: int, rz: int) -> void:
	(b as InteriorHost).open(&"rag_rug")
	super(c, rx, rz)
	(b as InteriorHost).close()
