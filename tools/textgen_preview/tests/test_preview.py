import json

import preview
from conftest import FIXTURE_DATA


def run(seed=1):
    return preview.build_summary(FIXTURE_DATA, seed, names=200, lines=60)


def msgs(summary):
    return [i["msg"] for i in summary["names"]["issues"] + summary["dialogue"]["issues"]]


def test_deterministic_summary():
    a = json.dumps(run(1), sort_keys=True)
    b = json.dumps(run(1), sort_keys=True)
    c = json.dumps(run(2), sort_keys=True)
    assert a == b
    assert a != c


def test_name_report_contents():
    s = run()
    tf = s["names"]["cultures"]["testfolk"]["rules"]
    assert tf["given_m"]["n"] == 200 and tf["given_m"]["unique"] == 7
    assert tf["given_m"]["collisions_per_1000"] == round((200 - 7) * 1000 / 200, 1)
    assert tf["full_name"]["most_repeated"][0]["text"].count(" of ") == 1  # "~of" particle stays lower case
    assert "_index" not in s["names"]["cultures"]
    m = msgs(s)
    assert any("`<nope>`" in x for x in m)
    assert any("terminal `Nuur` always matches forbid `uu`" in x for x in m)
    assert any("samples.given_f" in x and "Zelda" in x for x in m)
    assert not any("samples.given_m" in x and "testfolk" in str(x) for x in m)


def test_dialogue_report_contents():
    s = run()
    d = s["dialogue"]
    assert set(d["topics"]) == {"greeting", "threat", "barks"}  # missing topic files are skipped with a warning
    m = msgs(s)
    assert any("topic `haggle`: no grammar file" in x for x in m)
    assert any("unknown symbol `#nowhere#`" in x for x in m)
    floor = {r["symbol"]: r for r in d["floor"]["rows"]}
    assert floor["bark.taunt"]["ok"] is False and floor["bark.taunt"]["forms"] == 3
    assert floor["bark.idle.any"]["ok"] is True
    assert any(x.startswith("fragment floor: 3 of") and "`bark.taunt` 3/8" in x for x in m)
    assert all(0 < p["unique_ratio"] <= 1 for t in d["topics"].values() for p in t["profiles"].values())


def test_cli_writes_report(tmp_path):
    out = tmp_path / "r.md"
    rc = preview.main(["--data", FIXTURE_DATA, "--seed", "3", "--names", "50", "--lines", "20", "--out", str(out)])
    assert rc == 0
    md = out.read_text(encoding="utf-8")
    assert md.startswith("# Textgen preview") and "## Names" in md and "## Dialogue" in md
    data = json.loads((tmp_path / "r.json").read_text(encoding="utf-8"))
    assert data["meta"]["seed"] == 3
    assert preview.main(["--data", FIXTURE_DATA, "--names", "10", "--lines", "5", "--out", str(out), "--strict"]) == 1


def test_report_independent_of_hash_seed(tmp_path):
    import os, subprocess, sys
    script = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "preview.py")
    outs = []
    for h in ("1", "2"):
        out = tmp_path / f"r{h}.md"
        env = dict(os.environ, PYTHONHASHSEED=h)
        subprocess.run([sys.executable, script, "--data", FIXTURE_DATA, "--seed", "5", "--names", "80",
                        "--lines", "30", "--out", str(out)], check=True, env=env, capture_output=True)
        outs.append(out.read_text(encoding="utf-8"))
    assert outs[0] == outs[1]


def test_greeting_includes_greet_open_root_even_when_not_in_topics(tmp_path):
    (tmp_path / "dialogue").mkdir(parents=True)
    (tmp_path / "themes" / "fantasy" / "dialogue").mkdir(parents=True)
    (tmp_path / "dialogue" / "topics.json").write_text(
        json.dumps({"conversation_flow": {"open": ["greet"], "busy_states": [{"symbol": "greet.busy_fire"}]},
                    "topics": [{"id": "farewell", "symbols": {"line": "farewell.line"}}]}),
        encoding="utf-8",
    )
    (tmp_path / "dialogue" / "voice.json").write_text(json.dumps({}), encoding="utf-8")
    (tmp_path / "themes" / "fantasy" / "dialogue" / "greeting.json").write_text(
        json.dumps({"symbols": {
            "greet.open": [{"t": "#greet.busy_fire#", "w": 1, "when": ["settlement.fire.active"]}, "#greet.generic#"],
            "greet.generic": ["Morning.", "Afternoon.", "Evening.", "Hello."],
            "greet.busy_fire": ["Fire!"],
            "farewell.line": ["Goodbye."],
        }}),
        encoding="utf-8",
    )
    s = preview.build_summary(str(tmp_path), seed=1, names=10, lines=40, topics=["greeting"], do_names=False)
    roots = s["dialogue"]["topics"]["greeting"]["roots"]
    assert roots == ["greet.open", "greet.busy_fire", "farewell.line"]
    # Existing fixture already names greet.open in topics.json: must not duplicate it
    sf = run(1)
    assert sf["dialogue"]["topics"]["greeting"]["roots"].count("greet.open") == 1
