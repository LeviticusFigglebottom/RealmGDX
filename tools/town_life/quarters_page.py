"""The tables of docs/cloud/ct/BUILDINGS.md, made of the data the game reads (lands/quarters.json, towns/fronts.json, towns/kinds): between the
page's markers `<!-- quarters:NAME -->` and `<!-- /quarters -->`.
    python3 -I -B tools/town_life/quarters_page.py [--check]      (--check: 1 when the page is not what the data say)"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
THEME = ROOT / "data/themes/fantasy"
PAGE = ROOT / "docs/cloud/ct/BUILDINGS.md"


def load(rel: str):
    return json.loads((THEME / rel).read_text(encoding="utf-8"))


def w(t: str) -> str:
    return t.replace("_", " ")


def must(rows) -> str:
    return "; ".join(" or ".join(w(t) for t in r) for r in rows) or "homes alone"


def tables() -> dict[str, str]:
    d, fronts = load("lands/quarters.json"), load("towns/fronts.json")
    kinds = {p.stem: json.loads(p.read_text(encoding="utf-8")) for p in sorted((THEME / "towns/kinds").glob("*.json"))}
    out = ["| Quarter | What for | Round what | MUST | MAY | Homes | Where | Seen from the way in |", "| --- | --- | --- | --- | --- | --- | --- | --- |"]
    for qid, q in d["quarters"].items():
        rich = "; ".join(f"{'poor' if k == '0' else 'wealth ' + k}: {', '.join(w(t) for t in v)}" for k, v in q["wealth"].items())
        out.append(f"| **{q['label']}** (`{qid}`; {', '.join(q['sizes'])}) | {q['purpose']} | {', '.join(dict.fromkeys(w(c) for c in q['common']))} | {must(q['must'])} | {', '.join(w(t) for t in q['may'])}"
                   + (f". {rich}" if rich else "") + f" | {round(q['homes'] * 100)} % | {q['where']} | {q['seen']} |")
    t = {"quarters": "\n".join(out)}
    out = ["| Size | Quarters | Always | By its niche | Also, by wealth and seed | Its core has besides | Outlying hamlets |", "| --- | --- | --- | --- | --- | --- | --- |"]
    for s in ("hamlet", "village", "town", "city", "seat"):
        r = d["sizes"][s]
        n = r["quarters"] if isinstance(r["quarters"], int) else f"{r['quarters'][0]} to {r['quarters'][1]}"
        out.append(f"| {s}{', %d to %d houses' % tuple(r['houses']) if 'houses' in r else ''} | {n} | {', '.join(w(x) for x in r['always']) or '-'} | {r['niche']} work quarter | {', '.join(w(x) for x in r['some']) or '-'} | {must(r['must']) if r.get('must') else '-'} | {'%d to %d, of %d to %d houses' % (*r['outlying'], *r['outlying_houses']) if r.get('outlying') else '-'} |")
    t["sizes"] = "\n".join(out)
    out = ["| People | Its own quarter | Its must-houses | Elsewhere otherwise |", "| --- | --- | --- | --- |"]
    for p, r in d["peoples"].items():
        c = r["clan"]
        other = []
        for qid, q in r.items():
            if qid != "clan":
                bits = ([f"{must(q['must'])}"] if "must" in q else []) + ([f"also {', '.join(w(x) for x in q['may+'])}"] if "may+" in q else []) + ([q["note"]] if "note" in q else [])
                other.append(f"**{q.get('label', w(qid))}**: {', '.join(bits)}")
        out.append(f"| **{w(p)}** | {c.get('label', '')}: round {', '.join(w(x) for x in c.get('common', d['quarters']['clan']['common']))} | {must(c['must'])}{'; may: ' + ', '.join(w(x) for x in c['may+']) if 'may+' in c else ''} | {'. '.join(other) or '-'} |")
    t["peoples"] = "\n".join(out)
    out = ["| Quarter | Wanted |", "| --- | --- |"]
    out += [f"| {q['label']} | {'; '.join(q['wants'])} |" for q in d["quarters"].values() if q.get("wants")]
    t["wants"] = "\n".join(out)
    out = ["| Niche or trade | Work quarters |", "| --- | --- |"] + [f"| {n} | {', '.join(d['quarters'][q]['label'] for q in v)} |" for n, v in d["niches"].items()]
    t["niches"] = "\n".join(out)
    out = ["| Business | Its house | Quarters | Sign | Front |", "| --- | --- | --- | --- | --- |"]
    own = load("towns/town_life.json").get("own_house_kinds", [])
    for k in load("towns/town_life.json")["kinds_order"]:
        v, f = kinds[k], fronts["kinds"].get(k, {})
        home = "only its own" if k in own or not v.get("frontage", True) else "its own, else a home with its front"
        out.append(f"| {w(k)} | {', '.join(w(x) for x in v['types'][:3])} ({home}) | {', '.join(w(q) for q, r in d['quarters'].items() if k in r['kinds'])} | {w(f.get('sign', 'itself')).replace('sign ', '')} | {w(f.get('front', '-')).replace('front ', '')} |")
    t["businesses"] = "\n".join(out)
    return t


def page(text: str) -> str:
    for name, body in tables().items():
        text = re.sub(rf"(<!-- quarters:{name} -->\n).*?(<!-- /quarters -->)", lambda m, b=body: m.group(1) + b + "\n" + m.group(2), text, flags=re.S)
    return text


if __name__ == "__main__":
    was = PAGE.read_text(encoding="utf-8")
    now = page(was)
    if "--check" in sys.argv:
        print("quarters_page: up to date" if was == now else "quarters_page: BUILDINGS.md is not what the data say (run it without --check)")
        sys.exit(int(was != now))
    PAGE.write_text(now, encoding="utf-8")
    print("quarters_page: written")
