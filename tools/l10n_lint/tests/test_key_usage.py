"""Unit tests for tools/l10n_lint/key_usage.py (B9: every en_ui.json key used or allow-listed)."""
from __future__ import annotations

import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL_DIR = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(TOOL_DIR))
if TOOL_DIR not in sys.path:
    sys.path.insert(0, TOOL_DIR)

import key_usage as ku  # noqa: E402


def _tree(tmp, keys, gd, allow=None, test_gd=""):
    os.makedirs(os.path.join(tmp, "game/ui/strings"), exist_ok=True)
    os.makedirs(os.path.join(tmp, "game/ui/models/tests"), exist_ok=True)
    os.makedirs(os.path.join(tmp, "tools/l10n_lint"), exist_ok=True)
    with open(os.path.join(tmp, "game/ui/strings/en_ui.json"), "w") as fh:
        json.dump({"format": "realm-ui-strings/1", "strings": {k: "x" for k in keys}}, fh)
    with open(os.path.join(tmp, "game/ui/models/m.gd"), "w") as fh:
        fh.write(gd)
    with open(os.path.join(tmp, "game/ui/models/tests/t.gd"), "w") as fh:
        fh.write(test_gd)
    if allow is not None:
        with open(os.path.join(tmp, "tools/l10n_lint/key_usage_allow.json"), "w") as fh:
            json.dump(allow, fh)
    return str(tmp)


def _audit(root):
    return ku.audit(root, "game/ui/strings/en_ui.json", "tools/l10n_lint/key_usage_allow.json")


def test_repo_is_clean():
    summary, findings = _audit(REPO)
    assert findings == [], findings[:5]
    assert summary["keys"] >= 2000 and summary["dynamic"] > 0


def test_literal_and_runtime_patterns_count_as_used(tmp_path):
    gd = ('t("a.lit")\nt("b.kind.%s" % id)\nvar k := "c.ev." + kind\n'
          '_key_or_title("d.phase", p)\nfor k in s.keys_with_prefix("e."): pass\n')
    root = _tree(tmp_path, ["a.lit", "b.kind.declare_war_on", "c.ev.fire", "d.phase.full_moon", "e.x"], gd)
    summary, findings = _audit(root)
    assert findings == [], findings
    assert summary["literal"] == 1 and summary["dynamic"] == 4


def test_planted_unused_key_fails(tmp_path):
    root = _tree(tmp_path, ["a.lit", "z.nobody.reads.me"], 't("a.lit")\n')
    _summary, findings = _audit(root)
    assert [f["rule"] for f in findings] == ["K001"] and findings[0]["subject"] == "z.nobody.reads.me"


def test_key_read_only_by_a_test_is_unused(tmp_path):
    root = _tree(tmp_path, ["a.lit"], "", test_gd='t("a.lit")\n')
    _summary, findings = _audit(root)
    assert [f["rule"] for f in findings] == ["K001"]


def test_allow_list_needs_reason_and_must_shrink(tmp_path):
    allow = {"keys": {"q.unused": "port target", "a.lit": "stale: it is used", "gone.key": "removed", "r.noreason": ""},
             "prefixes": {"nomatch.": "x"}}
    root = _tree(tmp_path, ["a.lit", "q.unused", "r.noreason"], 't("a.lit")\n', allow)
    _summary, findings = _audit(root)
    got = sorted((f["rule"], f["subject"]) for f in findings)
    assert got == [("K002", "a.lit"), ("K002", "gone.key"), ("K002", "nomatch."), ("K002", "r.noreason")], got


def test_planted_key_asked_for_and_missing(tmp_path):
    root = _tree(tmp_path, ["a.lit"], 'x.text = ScreenWords.w("a.lit")\ny.text = ScreenWords.w("a.mispelt", {"n": 1})\n')
    _summary, findings = _audit(root)
    assert [(f["rule"], f["subject"]) for f in findings] == [("K003", "a.mispelt")]
