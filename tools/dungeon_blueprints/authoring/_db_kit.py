"""Shared by the authoring scripts of the twelve kinds cloud DB added (docs/cloud/db/KINDS.md): a kind's programme
and its room blueprints written as short room specs, so every blueprint keeps the play-space rules by construction.

A room spec names its purposes and plan roles, whether it is a fight room, a size preset and its furniture:
  wall   props that take the first free wall slot ("at": "wall"; BLUEPRINTS.md section 4): clutter never in a doorway;
  floor  flat props (no blocking) at a point, a pool, a circle, a floor of bones;
  centre blocking props at a point, only in rooms that are not fight rooms (a table, an altar, a nest).
In a fight or boss room a blocking wall prop deeper than the clear disc leaves room for comes only once the room is
stretched far enough ("min_side" = clear square + twice its depth, the same rule lair.py's fit_wall_adds keeps), so
the clear square (B04, B10) and the clear disc (B11) hold at every size. Patrol points, loot spots and sight lines
are placed where the walk (B05) reaches them. The JSON is the shipped data; the script is its source.
"""
import glob, json, math, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
BASE = os.path.join(HERE, "..", "..", "..", "data", "themes", "fantasy", "dungeons")

SIZES = {
    "room": ([9, 14], [9, 14], [3.5, 5.0]),      # a fight room: the generator's 9 to 11.75 m box, stretched
    "hall": ([9, 16], [9, 16], [4.0, 6.0]),
    "boss": ([13, 18], [13, 18], [4.5, 6.0]),
    "small": ([6, 10], [6, 10], [3.0, 4.0]),     # a side room, a cache, a key room that is not fought in
    "narrow": ([5, 8], [8, 12], [3.0, 3.8]),     # a secret way, a crawl
    "store": ([8, 12], [8, 12], [3.0, 4.5]),     # a hoard or store with big heaps in it, not fought in
}
TIGHT = {"small", "narrow"}
THROUGH = {"entrance", "room", "hall", "junction", "set_piece", "stair_up", "stair_down"}
CLEAR = {"fight": 8.0, "boss": 12.0}


def _vocab(extra, own):
    v = {}
    for p in [os.path.join(BASE, "props.json")] + sorted(glob.glob(os.path.join(BASE, "blueprints", "*.json"))):
        if os.path.basename(p) == own + ".json":
            continue   # this kind's own file (being written now): its props are `extra`
        with open(p, encoding="utf-8") as f:
            v.update(json.load(f).get("props", {}))
    v.update(extra)
    return v


def _wall(pid, **kw):
    d = {"prop": pid, "at": "wall"}
    d.update(kw)
    return d


class Kind:
    def __init__(self, kind, built_for, factions, age_add="rubble", fragile=(), burnable=(), soakable=(), wild_origin=""):
        self.kind = kind
        self.built_for = built_for
        self.wild_origin = wild_origin    # how a place no hands made came to be, told instead of who built it
        self.factions = factions          # {faction: [wall props they bring]}
        self.age_add = age_add
        self.fragile = list(fragile)
        self.burnable = list(burnable)
        self.soakable = list(soakable)
        self.props = {}
        self.rooms = []
        self.prog = {}
        self.near_pairs = []
        self.far_pairs = []
        self.reuse_map = {}

    def prop(self, pid, size, blocks=True, cover="", light=False, climb=False):
        self.props[pid] = {"size": size, "blocks": blocks, "cover": cover, "light": light, "climb": climb}

    def near(self, *pairs):
        self.near_pairs += [list(p) for p in pairs]

    def far(self, *pairs):
        self.far_pairs += [list(p) for p in pairs]

    def reuse(self, faction, mapping):
        self.reuse_map[faction] = mapping

    def room(self, id, purposes, roles, doc, size="room", fight=None, wall=(), floor=(), centre=(), lights=(),
             count=(0, 2), zone="any", required=False, loot="cache", clue="mark", variant=None, extra_occ=None,
             ambush="corner"):
        boss = "boss" in roles
        if fight is None:
            fight = boss or (size not in TIGHT and size != "store"
                             and bool(set(roles) & {"room", "entrance", "hall", "set_piece", "stair_up", "stair_down", "junction"}))
        w, d, h = SIZES[size]
        ents = [{"side": "s", "at": 0.5, "w": 4.0 if boss else 3.0, "main": True}]
        if set(roles) & THROUGH:
            ents.append({"side": "n", "at": 0.5, "w": 2.4})
            ents.append({"side": "e", "at": 0.6, "w": 2.0, "optional": True})
        else:
            ents.append({"side": "n", "at": 0.3, "w": 1.6, "optional": True})
        props = [_wall(p) if isinstance(p, str) else dict(p) for p in wall]
        props += [{"prop": p, "at": list(at)} for p, at in floor]
        props += [{"prop": p, "at": list(at), "facing": "s"} for p, at in centre]
        if fight:
            patrol = [[0.5, 0.7], [0.5, 0.3], [0.3, 0.5], [0.7, 0.5]]
            loot_at = [0.5, 0.3]
        elif size in TIGHT or size == "store":
            patrol = [[0.5, 0.7], [0.5, 0.45]]
            loot_at = [0.5, 0.55]
        else:
            patrol = [[0.5, 0.7], [0.3, 0.62], [0.7, 0.62]]
            loot_at = [0.5, 0.62]
        loots = [] if set(roles) <= {"junction", "stair_up", "stair_down"} else [{"at": loot_at, "kind": loot}]
        lt = [{"at": list(at), "kind": k, "h": hh} for k, at, hh in lights]
        occ = {}
        for fac, adds in self.factions.items():
            occ[fac] = {"add": [_wall(p) for p in adds]}
        for fac, blk in (extra_occ or {}).items():
            occ[fac] = blk
        change = {
            "age": {"remove": [p for p in self.fragile], "add": [_wall(self.age_add)]},
            "flood": {"water": 0.4, "remove": [p for p in self.soakable]},
            "fire": {"char": True, "remove": [p for p in self.burnable]},
            "occupant": occ,
        }
        variants = [{"id": "kept", "weight": 3}]
        if variant:
            vid, blk = variant
            v = {"id": vid, "weight": 1}
            if blk.get("remove"):
                v["remove"] = list(blk["remove"])
            v["add"] = [_wall(p) if isinstance(p, str) else dict(p) for p in blk.get("add", [])]
            variants.append(v)
        else:
            variants.append({"id": "fallen", "weight": 1, "add": [_wall(self.age_add)]})
        bp = {"id": id, "kinds": [self.kind], "purposes": list(purposes), "roles": list(roles), "fight": bool(fight),
              "size": {"w": list(w), "d": list(d), "h": list(h)}, "mirror": True, "turn": True, "stretch": 1.2,
              "entrances": ents, "props": props, "lights": lt, "sight": [[[0.5, 1.0], [0.5, 0.05]]],
              "cover": [], "patrol": patrol, "ambush": [{"at": [0.12, 0.12], "kind": ambush}], "loot": loots,
              "clue_spots": [{"at": [0.95, 0.5], "kind": clue}], "change": change, "variants": variants, "doc": doc}
        self.rooms.append(bp)
        for p in purposes:
            if p not in self.prog:
                self.prog[p] = {"purpose": p, "count": list(count), "zone": zone, "roles": list(roles)}
                if required:
                    self.prog[p]["required"] = True

    def _fit(self, vocab):
        """min_side on blocking wall props of fight and boss rooms, the clear square and disc kept at every size; a
        blocking prop given a point in a fight room goes to a wall slot instead (the middle stays clear)."""
        for bp in self.rooms:
            boss = "boss" in bp["roles"]
            if not (bp["fight"] or boss):
                continue
            for p in bp["props"]:
                if p.get("at") != "wall" and vocab[p["prop"]]["blocks"]:
                    p["at"] = "wall"
                    p.pop("facing", None)
            clear = CLEAR["boss" if boss else "fight"]
            lists = [bp["props"]] + [v.get("add", []) for v in bp["variants"]]
            for k, c in bp["change"].items():
                if k == "occupant":
                    lists += [blk.get("add", []) for blk in c.values()]
                elif isinstance(c, dict):
                    lists.append(c.get("add", []))
            for lst in lists:
                for p in lst:
                    rec = vocab[p["prop"]]
                    if p.get("at") != "wall" or "min_side" in p or not p.get("blocks", rec["blocks"]):
                        continue
                    depth = math.ceil(float(rec["size"][1]) * 4.0 - 1e-6) / 4.0
                    side = clear + 2.0 * depth
                    if side > min(bp["size"]["w"][0], bp["size"]["d"][0]):
                        p["min_side"] = side

    def emit(self):
        vocab = _vocab(self.props, self.kind)
        for bp in self.rooms:
            bp["change"] = json.loads(json.dumps(bp["change"]))
        self._fit(vocab)
        doc = {"format": "realm-dungeon-blueprints", "schema_version": 1, "kind": self.kind, "props": self.props,
               "programme": {"built_for": self.built_for, **({"wild_origin": self.wild_origin} if self.wild_origin else {}), "rooms": list(self.prog.values()),
                             "near": self.near_pairs, "far": self.far_pairs, "reuse": self.reuse_map},
               "blueprints": self.rooms}
        json.dump(doc, sys.stdout, indent=1)
        print()
