extends RefCounted
## The one HUD layout authority (P4 ui lane, docs/prod/ui/README.md). Every HUD piece of every scene (the valley's
## ValleyHUD, the inn's InnHud, the WorldHudOrchestrator's onboarding card, toasts and calendar, the controls help,
## the caption pill) takes its rect from here, and only from here. The regions never overlap, at any aspect.
##
## The canvas is 900 du tall (canvas_items / keep_height) and its width follows the window. Regions live in the
## 16:9 HUD frame (UiMetrics.hud_frame: 32 du inside the canvas, held to 16:9 in the middle of wider screens), so a
## 21:9 window shows the same layout with more world at the sides. Three columns:
##
##   left (440 du)  the story side:  captions | story card | onboarding card | (captions of sounds) | vitals
##   centre         the world:       compass, place name and target bar | (crosshair) | feedback line | subtitle
##                                   pill | interact prompt
##   right (440 du) the systems side: clock | toasts | controls help | spell bar | weapons
##
##   +-----------+----------------------+-----------+
##   | captions  |  compass / banner    |  clock    |
##   |-----------|                      |-----------|
##   | story     |                      |  toasts   |
##   | card      |          +      +----+-----------|
##   |-----------|                 |  controls help |
##   | onboarding|  feedback       +----------------|
##   | card      |  subtitle            |-----------|    (the awareness eye: one line over the feedback)
##   |-----------|  prompt              |  spell    |
##   | vitals    |                      |  weapons  |
##   +-----------+----------------------+-----------+
##
## A control placed with `place()` carries meta `hud_region`; `audit_canvas()` walks a tree, takes every visible
## tagged control and reports any that leaves its region or overlaps another region's control. The frames tool and
## test_hud_layout.gd hold that number at 0.
## Stateless; no player singletons; every rect is a pure function of the canvas size.

const Metrics := preload("res://ui/kit/ui_metrics.gd")

const COLUMN_W := 460.0
## The controls help is wider than the right column: it reaches into the centre column's empty middle band
## (y 302..624, where the centre holds only world), so its two key-cap columns fit without crowding.
const HELP_W := 640.0
const GAP := 12.0

## Region ids.
const CAPTIONS := &"captions"
const STORY_CARD := &"story_card"
const ONBOARDING := &"onboarding"
const VITALS := &"vitals"
const COMPASS := &"compass"
const DIGEST := &"digest"
const FEEDBACK := &"feedback"
## The awareness eye (AwarenessEye): one line between the help's row and the feedback line, under the crosshair.
const AWARENESS := &"awareness"
const SUBTITLE := &"subtitle"
const PROMPT := &"prompt"
const CLOCK := &"clock"
const TOASTS := &"toasts"
const HELP := &"help"
const SPELL := &"spell"
const WEAPONS := &"weapons"
## A modal region: the conversation panel (S09). It covers the story side, the help and the onboarding card, so all of
## them stand aside while it is open; the vitals, weapons, spell bar and compass stay beside it. Not in ALL (modal).
const DIALOGUE := &"dialogue"
const DIALOGUE_MAX := Vector2(1100.0, 360.0)

## Captions of sounds ("[Hens cluck]"): lower left, on top of the bars. Not in ALL: it shares the onboarding card's row and
## stands on that card while one is up (sound_rect). Narrow on purpose: over the shoulder with the bow drawn, the hero's
## body begins 282 du from the left of the screen (test_caption_places).
const SOUND := &"sound"
const SOUND_W := 244.0

const ALL: Array[StringName] = [CAPTIONS, STORY_CARD, ONBOARDING, VITALS, COMPASS, DIGEST, AWARENESS, FEEDBACK, SUBTITLE, PROMPT,
	CLOCK, TOASTS, HELP, SPELL, WEAPONS]

## Frame-local rows (du from the frame's top; the frame is 836 du tall at every size). [y, height]
const _LEFT := {
	CAPTIONS: [0.0, 200.0],
	# The story card is a heading and a line or two (about 100 du); the orientation card needs a column-wide
	# paragraph, its hint and two choices (about 300 du at 460 wide), so the card row starts higher (round two).
	STORY_CARD: [212.0, 160.0],
	ONBOARDING: [384.0, 332.0],
	VITALS: [728.0, 108.0],
}
const _RIGHT := {
	CLOCK: [0.0, 104.0],
	TOASTS: [116.0, 184.0],      # two cards of two lines each
	HELP: [302.0, 322.0],
	# 84 du: the spell bar (two rows: substances, cast key caps) stays whole up to the largest HUD text scale.
	SPELL: [636.0, 84.0],
	WEAPONS: [728.0, 108.0],
}
const _CENTRE := {
	COMPASS: [0.0, 150.0],
	DIGEST: [162.0, 132.0],
	AWARENESS: [626.0, 36.0],
	FEEDBACK: [664.0, 52.0],
	SUBTITLE: [724.0, 52.0],
	PROMPT: [784.0, 52.0],
}


## The 16:9 HUD frame for a canvas (du).
static func frame(canvas: Vector2) -> Rect2:
	return Metrics.hud_frame(canvas, false)


## A region's rect in canvas du. Unknown ids give an empty rect.
static func region(id: StringName, canvas: Vector2) -> Rect2:
	var f := frame(canvas)
	var r := region_local(id, f.size)
	if r.size == Vector2.ZERO:
		return r
	return Rect2(f.position + r.position, r.size)


## A region's rect inside a frame of `frame_size` (frame-local du), for HUDs that lay out inside their own frame node.
static func region_local(id: StringName, frame_size: Vector2) -> Rect2:
	var k := frame_size.y / 836.0 if frame_size.y > 0.0 else 1.0
	var col := floorf(minf(COLUMN_W, maxf(240.0, (frame_size.x - 2.0 * GAP) * 0.31)))
	if _LEFT.has(id):
		var row: Array = _LEFT[id]
		return Rect2(0.0, float(row[0]) * k, col, float(row[1]) * k)
	if _RIGHT.has(id):
		var row2: Array = _RIGHT[id]
		var w := col
		if id == HELP:
			w = minf(HELP_W, maxf(col, frame_size.x * 0.42))
		return Rect2(frame_size.x - w, float(row2[0]) * k, w, float(row2[1]) * k)
	if id == DIALOGUE:
		# Centred, up to 1100 x 360 du, its bottom 12 du above the spell slot (the vitals row stays clear).
		var bottom := (float(_RIGHT[SPELL][0]) - GAP) * k
		var dw := minf(DIALOGUE_MAX.x, frame_size.x)
		var dh := minf(DIALOGUE_MAX.y * k, bottom)
		return Rect2((frame_size.x - dw) * 0.5, bottom - dh, dw, dh)
	if _CENTRE.has(id):
		var row3: Array = _CENTRE[id]
		var x0 := col + GAP
		return Rect2(x0, float(row3[0]) * k, maxf(0.0, frame_size.x - 2.0 * x0), float(row3[1]) * k)
	return Rect2()


## The centre column's width (the widest a centred line may grow).
static func centre_width(canvas: Vector2) -> float:
	return region(PROMPT, canvas).size.x


## Where a sound caption of `size` stands: its lower left corner on the bars, or on whatever card stands there now.
static func sound_rect(size: Vector2, canvas: Vector2) -> Rect2:
	var bars := region(VITALS, canvas)
	var r := Rect2(bars.position.x, bars.position.y - GAP - size.y, size.x, size.y)
	for _i in 4:
		var c := card_under(r)
		if c.size == Vector2.ZERO:
			break
		r.position.y = c.position.y - GAP - size.y
	return r


## Every region for a canvas: id -> Rect2 (canvas du).
static func regions(canvas: Vector2) -> Dictionary:
	var out := {}
	for id: StringName in ALL:
		out[id] = region(id, canvas)
	return out


## Tags a control as belonging to a region (the audit reads the tag).
static func tag(c: Control, id: StringName) -> void:
	if c != null:
		c.set_meta(&"hud_region", id)


## Places a control inside a region of the canvas: it keeps its own minimum size (capped to the region) and is
## aligned in the region by `align` (0..1 per axis; (0,1) = bottom-left, (1,0) = top-right, (0.5,1) = bottom centre).
## The control's anchors are cleared so the position is absolute in its parent, which must sit at the canvas origin.
static func place(c: Control, id: StringName, canvas: Vector2, align: Vector2 = Vector2.ZERO, fill_w: bool = false) -> Rect2:
	if c == null:
		return Rect2()
	var r := region(id, canvas)
	tag(c, id)
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var ms := c.get_combined_minimum_size()
	# A cluster is never drawn smaller than it needs. One larger than its region (large text on a low screen) is placed by
	# its real size, so it grows into the world from the edge it stands on, never over that edge.
	var w := maxf(r.size.x, ms.x) if fill_w else maxf(ms.x, 1.0)
	var h := maxf(ms.y, 1.0)
	var pos := Vector2(r.position.x + (r.size.x - w) * align.x, r.position.y + (r.size.y - h) * align.y)
	c.position = pos.round()
	c.size = Vector2(w, h)
	c.rotation = 0.0
	return Rect2(c.position, c.size)


## Audits every visible tagged control under `root_node` (canvas coordinates, as drawn).
## Returns {overlaps, outside, showing: [region ids], pairs: [...], strays: [...]}.
static func audit_canvas(root_node: Node, canvas: Vector2 = Vector2.ZERO) -> Dictionary:
	if canvas == Vector2.ZERO:
		var vp := root_node.get_viewport() if root_node != null else null
		canvas = Metrics.canvas_size(vp)
	var items: Array = []
	_collect(root_node, items)
	var regs := regions(canvas)
	var pairs: Array = []
	var strays: Array = []
	var showing := {}
	for it: Dictionary in items:
		showing[it.region] = true
		var reg: Rect2 = regs.get(it.region, Rect2())
		var rr: Rect2 = it.rect
		if reg.size != Vector2.ZERO and not reg.grow(1.5).encloses(rr):
			strays.append("%s %s leaves its region %s: %s" % [it.region, it.path, str(reg), str(rr)])
	for i in items.size():
		for j in range(i + 1, items.size()):
			var a: Dictionary = items[i]
			var b: Dictionary = items[j]
			if a.region == b.region:
				continue
			var ra: Rect2 = a.rect
			var rb: Rect2 = b.rect
			if ra.grow(-0.5).intersects(rb.grow(-0.5)):
				pairs.append("%s (%s) x %s (%s)" % [a.region, a.path, b.region, b.path])
	return {"overlaps": pairs.size(), "outside": strays.size(), "showing": showing.keys(), "pairs": pairs,
		"strays": strays, "items": items.size()}


static func _collect(n: Node, out: Array) -> void:
	if n is CanvasLayer and not (n as CanvasLayer).visible:
		return
	if n is Control:
		var c := n as Control
		if not c.is_visible_in_tree():
			return
		if c.has_meta(&"hud_region") and c.modulate.a > 0.02 and c.self_modulate.a > 0.02:
			var r := c.get_global_rect()
			if r.size.x > 1.0 and r.size.y > 1.0:
				out.append({"region": StringName(c.get_meta(&"hud_region")), "rect": r, "path": String(c.name)})
	for ch in n.get_children():
		_collect(ch, out)


## A deeper fill drawn under a HUD card's words (after its wash, before its children), so a card in the left
## or right column reads over a bright sign, a sky or snow. Used by the controls help and the onboarding card.
const DEEPEN_COLOR := Color(0.035, 0.028, 0.022, 0.5)


## HUD cards that floating world text (3D barks) must not cross: every deepened card (help, onboarding, story).
static var _cards: Array = []
## How far a prompt of several rows stands up out of its band now (ValleyHUD._fit_prompt): who speaks above it steps up by as much.
static var prompt_over := 0.0


static func deepen(c: Control, inset: float = 6.0) -> void:
	if c == null or c.has_meta(&"hud_deepened"):
		return
	c.set_meta(&"hud_deepened", true)
	_cards.append(weakref(c))
	c.draw.connect(func() -> void:
		var r := Rect2(Vector2(inset, inset), c.size - Vector2(inset, inset) * 2.0)
		if r.size.x > 0.0 and r.size.y > 0.0:
			var sb := StyleBoxFlat.new()
			sb.bg_color = DEEPEN_COLOR
			sb.set_corner_radius_all(6)
			c.draw_style_box(sb, r))


## True when a screen box (viewport 2D units) crosses a visible HUD card. A 3D bark that would be drawn over the
## help, the onboarding card or the story card stands back while it does (its words are in the caption log).
static func covers_card(box: Rect2) -> bool:
	return card_under(box).size != Vector2.ZERO


## The first visible HUD card that `box` crosses, an empty rect when none.
static func card_under(box: Rect2) -> Rect2:
	if box.size == Vector2.ZERO:
		return Rect2()
	var keep: Array = []
	var hit := Rect2()
	for w: WeakRef in _cards:
		var c := w.get_ref() as Control
		if c == null:
			continue
		keep.append(w)
		if hit.size == Vector2.ZERO and c.is_inside_tree() and c.is_visible_in_tree() and c.get_global_rect().intersects(box):
			hit = c.get_global_rect()
	_cards = keep
	return hit
