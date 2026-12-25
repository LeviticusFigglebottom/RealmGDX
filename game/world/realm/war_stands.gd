class_name WarStands
extends RefCounted
## "How the war stands" (cloud U, the lead's slice plan: war from below and from above as one whole a player understands):
## one card for a ruler, a soldier of the host and a bystander alike, read at the map table and from the recruiting serjeant.
## It says who fights whom, where the hosts are, how the battles went, who stands beside us, and then what is open to THIS
## player now and where he does it. Pure reads (ValleyWarCampaign.read_world, DirectiveDesk, ValleyService); no draws.

const WARS_SHOWN := 2


static func _w(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return ValleyWarCampaign.words("stands." + key)


## {title, subtitle, body, facts} for `slot`.
static func spec(c: ValleyWarCampaign, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var serving := service_realm(c, slot)
	zzt = LoadTrace.zz(zzt, "war_stands.gd spec:18")
	var w := c.read_world(serving)
	zzt = LoadTrace.zz(zzt, "war_stands.gd spec:19")
	var out := {"title": _w("title"), "subtitle": String(w.get("realm_name", "")), "body": "", "facts": []}
	zzt = LoadTrace.zz(zzt, "war_stands.gd spec:20")
	if w.is_empty():
		out["body"] = _w("no_realm")
		return out
	zzt = LoadTrace.zz(zzt, "war_stands.gd spec:23")
	var rules := c._rules(slot, int(w.realm))
	zzt = LoadTrace.zz(zzt, "war_stands.gd spec:24")
	var lines: Array = []
	zzt = LoadTrace.zz(zzt, "war_stands.gd spec:25")
	var wars: Array = w.wars
	zzt = LoadTrace.zz(zzt, "war_stands.gd spec:26")
	if wars.is_empty():
		lines.append(RealmWatch._sentence_case(_w("peace") % String(w.realm_name)))
	zzt = LoadTrace.zz(zzt, "war_stands.gd spec:28")
	for war: Dictionary in wars.slice(0, WARS_SHOWN):
		lines.append(war_line(c, w, war))
	zzt = LoadTrace.zz(zzt, "war_stands.gd spec:30")
	if wars.size() > WARS_SHOWN:
		lines.append(_w("more") % (wars.size() - WARS_SHOWN))
	zzt = LoadTrace.zz(zzt, "war_stands.gd spec:32")
	var open := open_to(c, slot, w, rules, serving)
	zzt = LoadTrace.zz(zzt, "war_stands.gd spec:33")
	if not open.is_empty():
		lines.append(_w("open"))
		lines.append_array(open)
	zzt = LoadTrace.zz(zzt, "war_stands.gd spec:36")
	out["body"] = "\n".join(PackedStringArray(lines))
	zzt = LoadTrace.zz(zzt, "war_stands.gd spec:37")
	var ours: Dictionary = (w.armies as Dictionary).get(int(w.army), {})
	zzt = LoadTrace.zz(zzt, "war_stands.gd spec:38")
	out["facts"] = [{"k": _w("fact.host"), "v": _w("men") % int(ours.get("troops", 0)) if not ours.is_empty() else _w("no_host")},
		{"k": _w("fact.wars"), "v": str(wars.size())}]
	zzt = LoadTrace.zz(zzt, "war_stands.gd spec:40")
	return out


static func service_realm(c: ValleyWarCampaign, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var st := ValleyService.of(c.host).state(slot)
	zzt = LoadTrace.zz(zzt, "war_stands.gd service_realm:45")
	return int(st.get("realm", 0)) if String(st.get("status", "")) == ServiceTerms.SERVING else 0


static func war_line(c: ValleyWarCampaign, w: Dictionary, war: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var days := maxi(0, c._now() - int(war.since)) / 1440
	zzt = LoadTrace.zz(zzt, "war_stands.gd war_line:50")
	var out := _w("war") % [String(war.enemy_name), days, int(war.won), int(war.lost)]
	zzt = LoadTrace.zz(zzt, "war_stands.gd war_line:51")
	if int((war.row as Dictionary).get("declared_by", 0)) == int(war.enemy):
		out += ValleyWarCampaign._after(ValleyWarCampaign.why_war(war.row))
	zzt = LoadTrace.zz(zzt, "war_stands.gd war_line:53")
	out += " " + host_line(c, w, int(w.army), true) + " " + host_line(c, w, int(war.enemy_army), false)
	zzt = LoadTrace.zz(zzt, "war_stands.gd war_line:54")
	return out


## Where a host is and what it does: at a town's walls, on the road to one, or at home.
static func host_line(c: ValleyWarCampaign, w: Dictionary, army: int, ours: bool) -> String:
	var zzt := Time.get_ticks_usec()
	var a: Dictionary = (w.armies as Dictionary).get(army, {})
	zzt = LoadTrace.zz(zzt, "war_stands.gd host_line:60")
	var side := "ours" if ours else "theirs"
	zzt = LoadTrace.zz(zzt, "war_stands.gd host_line:61")
	if a.is_empty():
		return _w(side + ".none")
	zzt = LoadTrace.zz(zzt, "war_stands.gd host_line:63")
	var men := int(a.get("troops", 0))
	zzt = LoadTrace.zz(zzt, "war_stands.gd host_line:64")
	for t: Dictionary in (w.setl as Dictionary).values():
		if int(t.get("besieger", 0)) == army:
			return _w(side + ".siege") % [men, String(t.name), roundi(float(t.get("siege_progress", 0.0)) * 100.0)]
	zzt = LoadTrace.zz(zzt, "war_stands.gd host_line:67")
	var home: Dictionary = (w.setl as Dictionary).get(int(a.get("home", 0)), {})
	zzt = LoadTrace.zz(zzt, "war_stands.gd host_line:68")
	if not home.is_empty() and c._dist_m(a, home) <= 60.0:
		return _w(side + ".home") % [men, String(home.name)]
	zzt = LoadTrace.zz(zzt, "war_stands.gd host_line:70")
	var goal: Dictionary = (w.setl as Dictionary).get(int(a.get("goal", 0)), {})
	zzt = LoadTrace.zz(zzt, "war_stands.gd host_line:71")
	return _w(side + ".road") % [men, String(goal.name)] if not goal.is_empty() else _w(side + ".field") % men


## What this player can do now, and where: a line each, at most four.
static func open_to(c: ValleyWarCampaign, slot: int, w: Dictionary, rules: bool, serving: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "war_stands.gd open_to:77")
	var s := c._session()
	zzt = LoadTrace.zz(zzt, "war_stands.gd open_to:78")
	var here := int(s.get(&"active_settlement_id"))
	zzt = LoadTrace.zz(zzt, "war_stands.gd open_to:79")
	if ValleySiege.of(c.host).is_besieged():
		out.append(_w("do.lines"))
	zzt = LoadTrace.zz(zzt, "war_stands.gd open_to:81")
	if rules:
		var desk := c._desk()
		var siege: Dictionary = {}
		for t: Dictionary in (w.setl as Dictionary).values():
			if int(t.id) != here and int(t.get("besieger", 0)) != 0 and (int(t.besieger) == int(w.army) or int(t.get("owner", 0)) == int(w.realm)):
				siege = t
		if not siege.is_empty():
			out.append(_w("do.ride") % String(siege.name))
		if desk != null:
			if desk.terms_options(slot).any(func(o: Dictionary) -> bool: return bool(o.get("enabled", false)) and not String(o.id).begins_with("terms_recall")):
				out.append(_w("do.terms"))
			for k: Dictionary in desk.calls(slot):
				out.append(_w("do.call") % [String(k.partner_name), String(k.threat_name), ValleyWarCampaign.when(int(k.until), c._now())])
			var lg := desk.league_options(slot).filter(func(o: Dictionary) -> bool: return String(o.id).begins_with(DirectiveDesk.LEAGUE_ID))
			for o: Dictionary in lg:
				if not (o.get("bound", []) as Array).is_empty():
					out.append(_w("do.league_stands") % [String(o.realm_name), DirectiveDesk.answer_men(o.bound)])
				elif bool(o.enabled):
					out.append(_w("do.league") % String(o.realm_name))
				if out.size() >= 4:
					break
		out.append(_w("do.march") if not (w.wars as Array).is_empty() else _w("do.declare"))
	elif serving != 0:
		out.append(_w("do.serving"))
	else:
		out.append(_w("do.enlist"))
	zzt = LoadTrace.zz(zzt, "war_stands.gd open_to:107")
	return out.slice(0, 4)
