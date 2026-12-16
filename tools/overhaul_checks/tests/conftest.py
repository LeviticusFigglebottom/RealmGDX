"""Shared pytest setup for the overhaul_checks tool tests.

The tool tests build their own fixture repos and probe folders, so the switches a CI job or a PC run sets
for the real gates (tools/ci/overhaul_checks_ci.sh, run_probes.sh) must not reach them: a set
OVERHAUL_PROBE_DIR made run_checks.main() read the real probe output and turned the NEEDS_PC rows these
tests expect into PASS/FAIL. Every test starts with the variables unset; a test that wants one sets it
with monkeypatch.
"""
from __future__ import annotations

import pytest

GATE_ENV = ("OVERHAUL_PROBE_DIR", "OVERHAUL_CHECKS_STRICT", "OVERHAUL_CHECKS_REQUIRE_PROBES",
            "OVERHAUL_CHECKS_REPORT_ONLY")


@pytest.fixture(autouse=True)
def _isolate_gate_env(monkeypatch):
    for name in GATE_ENV:
        monkeypatch.delenv(name, raising=False)
