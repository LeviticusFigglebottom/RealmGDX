"""Shared helpers: build a fixture tree from fixtures/clean plus one case's patch."""
import json
import os
import shutil
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
FIXTURES = os.path.join(HERE, "fixtures")
CLEAN = os.path.join(FIXTURES, "clean")
CASES = os.path.join(FIXTURES, "cases")
sys.path.insert(0, TOOL)


def deep_merge(base, patch):
    """dicts merge key by key, None deletes a key, anything else replaces."""
    if not isinstance(base, dict) or not isinstance(patch, dict):
        return patch
    out = dict(base)
    for k, v in patch.items():
        if v is None:
            out.pop(k, None)
        else:
            out[k] = deep_merge(out.get(k), v)
    return out


def build_tree(dst, case=None):
    shutil.copytree(CLEAN, dst)
    case = case or {}
    for rel, patch in (case.get("patch") or {}).items():
        p = os.path.join(dst, rel)
        cur = {}
        if os.path.exists(p):
            with open(p, encoding="utf-8") as f:
                cur = json.load(f)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, "w", encoding="utf-8") as f:
            json.dump(deep_merge(cur, patch), f, indent=1)
    for rel, text in (case.get("raw") or {}).items():
        p = os.path.join(dst, rel)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, "w", encoding="utf-8") as f:
            f.write(text)
    return dst


def lint(tree, only=None):
    from lintlib import runner
    findings, _ = runner.run(os.path.join(tree, "data"), os.path.join(tree, "contract.md"),
                             os.path.join(tree, "schema.json"), only)
    return findings


def load_cases():
    out = []
    for name in sorted(os.listdir(CASES)):
        with open(os.path.join(CASES, name), encoding="utf-8") as f:
            spec = json.load(f)
        for c in spec["cases"]:
            out.append(pytest.param(spec["rule"], c, id=f"{spec['rule']}: {c['name']}"))
    return out


@pytest.fixture
def tree(tmp_path):
    return lambda case=None: build_tree(str(tmp_path / "t"), case)
