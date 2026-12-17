class_name WorldParking
extends RefCounted
## P1 perf: a world kept whole while the player is through a door (the valley while they are in the Sunken Flagon).
## Rebuilding the valley on the way back out took 17-19 s (the owner's "lagged really long ... entering tavern");
## a parked valley comes back in well under a second, exactly as it was left.
##
## Parking keeps the world in the tree (its _exit_tree hooks tear things down for good, so it is never removed) and
## makes it inert: nothing processes (process_mode DISABLED; nodes that would run anyway are disabled too), nothing
## draws (the 3D root hidden, its canvas layers and loose canvas items hidden), nothing collides (collision objects
## leave the physics space when disabled: CollisionObject3D.disable_mode REMOVE), no navigation region is used, no
## camera or listener is current, its WorldEnvironment leaves the tree (one environment per viewport), and its nodes
## leave their groups (the next scene's group lookups, e.g. "rig_actors", never see the parked actors). `unpark`
## restores all of it. No RNG, no state change in the world's own data.

const STATE_META := &"world_parking_state"


static func is_parked(w: Node) -> bool:
	return w != null and is_instance_valid(w) and w.has_meta(STATE_META)


## Makes `w` inert (see the class notes). Returns the time it took in ms.
static func park(w: Node) -> int:
	var t0 := Time.get_ticks_usec()
	if w == null or not is_instance_valid(w) or is_parked(w):
		return 0
	var st := {
		"process_mode": w.process_mode,
		"visible": (w as Node3D).visible if w is Node3D else true,
		"modes": [], "groups": [], "canvas": [], "envs": [], "cams": [], "listeners": [], "nav": [],
	}
	var stack: Array[Node] = [w]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		for g: StringName in n.get_groups():
			if not String(g).begins_with("_"):
				(st["groups"] as Array).append([n, g])
		if n != w and (n.process_mode == Node.PROCESS_MODE_ALWAYS or n.process_mode == Node.PROCESS_MODE_WHEN_PAUSED or n.process_mode == Node.PROCESS_MODE_PAUSABLE):
			(st["modes"] as Array).append([n, n.process_mode])
		if n is CanvasLayer:
			(st["canvas"] as Array).append([n, (n as CanvasLayer).visible])
		elif n is CanvasItem and not (n.get_parent() is CanvasItem) and not (n.get_parent() is CanvasLayer):
			(st["canvas"] as Array).append([n, (n as CanvasItem).visible])
		if n is WorldEnvironment:
			(st["envs"] as Array).append([n, n.get_parent(), n.get_index()])
		elif n is Camera3D and (n as Camera3D).current:
			(st["cams"] as Array).append(n)
		elif n is AudioListener3D and (n as AudioListener3D).is_current():
			(st["listeners"] as Array).append(n)
		elif n is NavigationRegion3D and (n as NavigationRegion3D).enabled:
			(st["nav"] as Array).append(n)
	for e: Array in st["groups"]:
		(e[0] as Node).remove_from_group(e[1])
	for e: Array in st["modes"]:
		(e[0] as Node).process_mode = Node.PROCESS_MODE_DISABLED
	w.process_mode = Node.PROCESS_MODE_DISABLED
	for e: Array in st["canvas"]:
		e[0].set(&"visible", false)
	for c: Camera3D in st["cams"]:
		c.current = false
	for l: AudioListener3D in st["listeners"]:
		l.clear_current()
	for r: NavigationRegion3D in st["nav"]:
		r.enabled = false
	for e: Array in st["envs"]:
		(e[1] as Node).remove_child(e[0])
	if w is Node3D:
		(w as Node3D).visible = false
	w.set_meta(STATE_META, st)
	return (Time.get_ticks_usec() - t0) / 1000


## Brings a parked `w` back as it was. Returns the time it took in ms.
static func unpark(w: Node) -> int:
	var t0 := Time.get_ticks_usec()
	if not is_parked(w):
		return 0
	var st: Dictionary = w.get_meta(STATE_META)
	w.remove_meta(STATE_META)
	var envs: Array = st["envs"]
	for i in range(envs.size() - 1, -1, -1):
		var e: Array = envs[i]
		if is_instance_valid(e[0]) and is_instance_valid(e[1]):
			(e[1] as Node).add_child(e[0])
			(e[1] as Node).move_child(e[0], mini(int(e[2]), (e[1] as Node).get_child_count() - 1))
	if w is Node3D:
		(w as Node3D).visible = bool(st["visible"])
	for e: Array in st["groups"]:
		if is_instance_valid(e[0]):
			(e[0] as Node).add_to_group(e[1])
	for e: Array in st["canvas"]:
		if is_instance_valid(e[0]):
			e[0].set(&"visible", bool(e[1]))
	for r: NavigationRegion3D in st["nav"]:
		if is_instance_valid(r):
			r.enabled = true
	w.process_mode = int(st["process_mode"]) as Node.ProcessMode
	for e: Array in st["modes"]:
		if is_instance_valid(e[0]):
			(e[0] as Node).process_mode = int(e[1]) as Node.ProcessMode
	for c: Camera3D in st["cams"]:
		if is_instance_valid(c):
			c.make_current()
	for l: AudioListener3D in st["listeners"]:
		if is_instance_valid(l):
			l.make_current()
	return (Time.get_ticks_usec() - t0) / 1000


## A parked world about to be freed: its detached WorldEnvironment nodes go back under their parents so they are
## freed with it (no orphan nodes). Nothing else is restored.
static func discard(w: Node) -> void:
	if not is_parked(w):
		return
	var st: Dictionary = w.get_meta(STATE_META)
	w.remove_meta(STATE_META)
	for e: Array in st["envs"]:
		if not is_instance_valid(e[0]):
			continue
		if is_instance_valid(e[1]) and not (e[1] as Node).is_queued_for_deletion():
			(e[1] as Node).add_child(e[0])
		else:
			(e[0] as Node).free()
