"""Loads the overhaul check modules under unique names (no conftest.py, so this suite never clashes with
the other tools' test suites)."""
from __future__ import annotations

import importlib.util
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(TOOL))
if TOOL not in sys.path:
    sys.path.insert(0, TOOL)


def load(name: str):
    key = f"overhaul_checks_{name}_under_test"
    if key in sys.modules:
        return sys.modules[key]
    spec = importlib.util.spec_from_file_location(key, os.path.join(TOOL, f"{name}.py"))
    assert spec is not None and spec.loader is not None
    mod = importlib.util.module_from_spec(spec)
    sys.modules[key] = mod
    spec.loader.exec_module(mod)
    return mod


def config() -> dict:
    with open(os.path.join(TOOL, "config.json"), encoding="utf-8") as f:
        return json.load(f)


def write(root, rel: str, text: str) -> str:
    p = os.path.join(str(root), rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w", encoding="utf-8") as f:
        f.write(text)
    return p
