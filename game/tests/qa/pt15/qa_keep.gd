extends "res://tests/qa/pt10/pu_across.gd"
## QA AUDIT_14, the lead's letter of 31 December (a load dropped the magic record): he owns, owes and has LEARNT, saves, the PROGRAM ENDS (part=make
## and part=go are two runs), Continue, compared, saved, title, Continue, compared once more; then he casts. As pu_across; besides, before he
## rides out: the licence bought at the board by its rows, grain and the map bought and something lifted at a stall (a bounty), one school and
## two shapes learnt (HARNESS: given, with the coin), two spells written.   root=<abs folder>
const SJ := preload("res://tests/sk/sk_magic_journey.gd")


func facts() -> Dictionary:
	var s := super()
	var c := SpellCraft.of(p.v.session)
	var d: Dictionary = c.to_dict(0)
	d.erase("now")
	for k: String in d:
		s["magic." + k] = str(d[k])
	s["spells"] = str(p.v.session.m9_spell_bridge.spellbook_of(0).map(func(r: Dictionary) -> String: return "%s %s" % [r["substance"], r["form"]]))
	s["bounty"] = ValleyLaw.of(p.v.session).bounty(0)
	s["items_named"] = str(p.items())
	s["skills"] = str(p.skills())
	return s


func pick(parts: Array) -> bool:
	for id: String in p.card_ids():
		for w0: String in parts:
			if id.contains(w0):
				await p.press_card(id)
				await p.idle(1.0)
				print("[keep] pressed '%s': %s" % [id, p.card_text().left(260)])
				return true
	print("[keep] no row %s among %s" % [str(parts), str(p.card_ids())])
	return false


func mount_home() -> void:
	SJ.grant(p.v, 40, 900, ["cold", "earth"], ["cone", "ward"])                  # HARNESS
	var b := ValleyDeeds.NOTICE_BOARD_POS
	await down(ground(Vector2(b.x + 1.2, b.z + 1.2)))
	await p.go(Vector3(b.x, 0, b.z), 1.6)
	p.look_at(Vector3(b.x, 0, b.z))
	await p.idle(0.6)
	print("[keep] at the board: '%s'" % p.hud_prompt())
	await p.key("E")
	await p.idle(1.2)
	if await pick(["laws"]):
		await pick(["licence"])
	await p.close_all()
	for o: Dictionary in p.v._deeds_presenter().observers():
		if str(o.id).contains("maelis") or str(o.id).contains("harl"):
			await p.go(o.pos, 1.6, true)
			p.look_at(o.pos)
			await p.idle(0.8)
			if p.hud_prompt().containsn("trade"):
				await p.key("E")
				await p.idle(1.0)
				await pick(["buy_grain"])
				await pick(["rumours:map"])
				await pick(["steal"])
				await p.close_all()
				break
	var c := SpellCraft.of(p.v.session)
	for w1: Array in [["heat", "cone"], ["cold", "ward"], ["earth", "ward"]]:
		print("[keep] written %s: %s" % [str(w1), str(c.write(0, w1[0], w1[1]))])
	await super.mount_home()


func carry_on() -> void:
	await super.carry_on()
	await p.close_all()
	var m := ValleyMounts.of(p.v)
	if m.is_mounted(0):
		await p.key("E")
		await p.idle(3.0)
	var st := await SJ.staff(self, p.v)
	var names: Array = p.v._valley_spells().spells_of(0).map(func(x: Variant) -> String: return String(x.name))
	SJ.fill(p.v)
	print("[keep] staff in hand %s; the spells he can turn to %s" % [st, str(names)])
	for r: Dictionary in p.v.session.m9_spell_bridge.spellbook_of(0):
		var nm := ValleyMagicLife.spell_name(r)
		var up := await SJ.ready(self, p.v, nm)
		SJ.fill(p.v)
		var cast := await SJ.cast(self, p.v)
		print("[keep] '%s' ready %s, cast %s %s" % [nm, up, str(cast.get("ok")), str(cast.get("why", ""))])
