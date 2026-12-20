"""Tests for tools/mod_lint/scaffold_pack.py (M13 Modding SDK pack scaffolder)."""
from __future__ import annotations

import json
import os
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL_DIR = os.path.dirname(HERE)
if TOOL_DIR not in sys.path:
    sys.path.insert(0, TOOL_DIR)

import mod_lint as ml  # noqa: E402
import scaffold_pack as sp  # noqa: E402


@pytest.mark.parametrize("kind", ["wildlife", "biome", "theme", "rules", "all"])
def test_scaffold_passes_mod_lint_strict(tmp_path, kind):
    pid = f"sdk_{kind}_pack"
    pack_dir = sp.scaffold(
        out_dir=str(tmp_path),
        pack_id=pid,
        name=f"SDK {kind} Pack",
        kind=kind,
        priority=150,
        enable=True,
    )
    assert os.path.isfile(os.path.join(pack_dir, "pack.json"))
    rc = ml.main([pack_dir, "--strict", "--no-datalint"])
    assert rc == 0, f"mod_lint --strict failed for kind={kind}"

    enabled = json.load(open(tmp_path / "enabled.json", encoding="utf-8"))
    assert pid in enabled["enabled"]


def test_scaffold_all_passes_full_datalint(tmp_path):
    pack_dir = sp.scaffold(
        out_dir=str(tmp_path),
        pack_id="sdk_full_check",
        name="SDK Full Check",
        kind="all",
        priority=200,
    )
    rc = ml.main([pack_dir, "--strict"])
    assert rc == 0


def test_scaffold_rejects_invalid_inputs(tmp_path):
    with pytest.raises(ValueError):
        sp.scaffold(str(tmp_path), "Bad-ID!", "Bad")
    with pytest.raises(ValueError):
        sp.scaffold(str(tmp_path), "good_id", "Bad Ver", version="1.0")
    with pytest.raises(ValueError):
        sp.scaffold(str(tmp_path), "good_id", "Bad Prio", priority=9999)
